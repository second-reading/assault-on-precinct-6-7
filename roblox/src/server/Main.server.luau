-- Assault on Precinct 6-7: server. Builds the level, runs the waves,
-- drives the goons and resolves every punch.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Shared = ReplicatedStorage:WaitForChild("Precinct67")
local Config = require(Shared:WaitForChild("Config"))
local Level = require(script.Parent:WaitForChild("Level"))
local Rig = require(script.Parent:WaitForChild("Rig"))

----------------------------------------------------------------------
-- SETUP
----------------------------------------------------------------------
for _, g in { "NPC", "Props" } do
	pcall(function()
		PhysicsService:RegisterCollisionGroup(g)
	end)
end
PhysicsService:CollisionGroupSetCollidable("NPC", "Props", false)
PhysicsService:CollisionGroupSetCollidable("Props", "Props", false)
Players.RespawnTime = 4

local function remote(name)
	local r = Instance.new("RemoteEvent")
	r.Name = name
	r.Parent = Shared
	return r
end
local Action = remote("Action")
local Select = remote("Select")
local Fx = remote("Fx")
local State = Instance.new("Folder")
State.Name = "State"
State.Parent = Shared
local BossRef = Instance.new("ObjectValue")
BossRef.Name = "Boss"
BossRef.Parent = State

Level.build()
local Goons = Instance.new("Folder")
Goons.Name = "Goons"
Goons.Parent = workspace
local PropsFolder = Instance.new("Folder")
PropsFolder.Name = "Breakables"
PropsFolder.Parent = workspace
local PickupFolder = Instance.new("Folder")
PickupFolder.Name = "Pickups"
PickupFolder.Parent = workspace

local gates = {}
for i, w in Config.WAVES do
	gates[i] = Level.buildGate(w.gate)
end

local rng = Random.new()
local M = Config.MOVES
local round = 1
local roundId = 0
local checkpointX = 14
local enemies = {} -- [model] = state table
local pickups = {} -- [core] = { base = Vector3, t0 = number }
local P = {} -- [player] = per-player combat state

State:SetAttribute("Round", 1)
State:SetAttribute("Zone", 0)
State:SetAttribute("ZoneCount", #Config.WAVES)
State:SetAttribute("Phase", "wait")

----------------------------------------------------------------------
-- HELPERS
----------------------------------------------------------------------
local function now()
	return os.clock()
end

local function setAct(model, act)
	local t = workspace:GetServerTimeNow()
	model:SetAttribute("Act", act)
	model:SetAttribute("ActT", t)
	return t
end

-- Clear an act later, unless something newer has replaced it.
local function clearActAfter(model, delay, stamp, nextAct)
	task.delay(delay, function()
		if model.Parent and model:GetAttribute("ActT") == stamp then
			setAct(model, nextAct or "")
		end
	end)
end

local function playSound(parent, id, speed, volume)
	if not id or id == "" or not parent then
		return nil
	end
	local s = Instance.new("Sound")
	s.SoundId = id
	s.PlaybackSpeed = speed or 1
	s.Volume = volume or 0.7
	s.RollOffMaxDistance = 160
	s.Parent = parent
	s:Play()
	Debris:AddItem(s, 4)
	return s
end

local function pop(pos, text, color)
	Fx:FireAllClients("pop", pos, text, color or "d4ef00")
end

local function banner(text, dur, color)
	Fx:FireAllClients("banner", text, dur or 2.5, color or "d4ef00")
end

local function addScore(plr, n)
	local ls = plr and plr:FindFirstChild("leaderstats")
	if ls then
		ls.Score.Value += n
	end
end

local function shove(hrp, vel, dur)
	local att = hrp:FindFirstChild("ShoveAtt")
	if not att then
		att = Instance.new("Attachment")
		att.Name = "ShoveAtt"
		att.Parent = hrp
	end
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.MaxForce = 1e6
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.xAxis
	lv.SecondaryTangentAxis = Vector3.zAxis
	lv.PlaneVelocity = Vector2.new(vel.X, vel.Z)
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = hrp
	Debris:AddItem(lv, dur)
end

local function face(hrp, pos)
	local p = hrp.Position
	local look = Vector3.new(pos.X, p.Y, pos.Z)
	if (look - p).Magnitude > 0.2 then
		hrp.CFrame = CFrame.lookAt(p, look)
	end
end

local function liveChars()
	local out = {}
	for _, plr in Players:GetPlayers() do
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		-- players still reading the briefing are left alone
		if hum and hrp and hum.Health > 0 and plr:GetAttribute("Officer") then
			table.insert(out, { plr = plr, char = char, hum = hum, hrp = hrp })
		end
	end
	return out
end

local function leadX()
	local x = -math.huge
	for _, c in liveChars() do
		x = math.max(x, c.hrp.Position.X)
	end
	return x
end

local function aliveEnemies()
	local n = 0
	for _, s in enemies do
		if s.state ~= "dead" then
			n += 1
		end
	end
	return n
end

local function speech(model, text, dur)
	local head = model:FindFirstChild("Head")
	if not head then
		return
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(260, 70)
	bb.StudsOffset = Vector3.new(0, 4.5, 0)
	bb.AlwaysOnTop = true
	bb.Parent = head
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundColor3 = Color3.new(1, 1, 1)
	t.TextColor3 = Color3.new(0, 0, 0)
	t.Font = Enum.Font.Arcade
	t.TextScaled = true
	t.Text = text
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.2, 0)
	corner.Parent = t
	t.Parent = bb
	Debris:AddItem(bb, dur or 3)
end

----------------------------------------------------------------------
-- PLAYERS
----------------------------------------------------------------------
local function officerOf(plr)
	local key = plr:GetAttribute("Officer")
	return Config.OFFICERS[key] and key or "Sutton"
end

local function baseWalk(plr)
	return Config.OFFICERS[officerOf(plr)].walk
end

local function setMobility(plr, factor, dur)
	local d = P[plr]
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not d or not hum then
		return
	end
	d.token += 1
	local token = d.token
	hum.WalkSpeed = baseWalk(plr) * factor
	if factor == 0 then
		hum.JumpHeight = 0
	end
	task.delay(dur, function()
		if d.token == token and hum.Parent then
			hum.WalkSpeed = baseWalk(plr)
			hum.JumpHeight = 7.2
		end
	end)
end

local function dress(plr)
	local char = plr.Character
	if char and plr:GetAttribute("Officer") then
		Rig.applyOfficer(char, officerOf(plr))
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = baseWalk(plr)
		end
	end
end

local function onCharacter(plr, char)
	local d = P[plr]
	if d then
		d.combo, d.readyAt, d.stunUntil = 0, 0, 0
		d.invulnUntil = now() + 2
	end
	local hrp = char:WaitForChild("HumanoidRootPart", 10)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hrp or not hum then
		return
	end
	hum.WalkSpeed = baseWalk(plr)
	hum.UseJumpPower = false
	hum.JumpHeight = 7.2
	task.wait()
	char:PivotTo(CFrame.new(checkpointX, 4, rng:NextNumber(-4, 12)) * CFrame.Angles(0, -math.pi / 2, 0))
	local ff = Instance.new("ForceField")
	ff.Visible = true
	ff.Parent = char
	Debris:AddItem(ff, 2)
end

Players.PlayerAdded:Connect(function(plr)
	P[plr] = { combo = 0, lastPunch = 0, readyAt = 0, stunUntil = 0, invulnUntil = 0, token = 0 }
	local ls = Instance.new("Folder")
	ls.Name = "leaderstats"
	local score = Instance.new("IntValue")
	score.Name = "Score"
	score.Parent = ls
	local busted = Instance.new("IntValue")
	busted.Name = "Busted"
	busted.Parent = ls
	ls.Parent = plr
	plr.CharacterAdded:Connect(function(char)
		onCharacter(plr, char)
	end)
	plr.CharacterAppearanceLoaded:Connect(function()
		dress(plr)
	end)
	if plr.Character then
		task.spawn(onCharacter, plr, plr.Character)
	end
end)

Players.PlayerRemoving:Connect(function(plr)
	P[plr] = nil
end)

Select.OnServerEvent:Connect(function(plr, key)
	if typeof(key) ~= "string" or not Config.OFFICERS[key] then
		return
	end
	plr:SetAttribute("Officer", key)
	if plr.Character and plr:HasAppearanceLoaded() then
		dress(plr)
	end
end)

local function hitPlayer(char, dmg, knock, fromPos)
	local plr = Players:GetPlayerFromCharacter(char)
	local d = plr and P[plr]
	local hum = char:FindFirstChildOfClass("Humanoid")
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not d or not hum or not hrp or hum.Health <= 0 then
		return
	end
	local t = now()
	if t < d.invulnUntil or char:FindFirstChildOfClass("ForceField") then
		return
	end
	hum:TakeDamage(dmg * (1 + 0.2 * (round - 1)))
	Fx:FireAllClients("hit", hrp.Position + Vector3.new(0, 1, 0), false)
	local dir = math.sign(hrp.Position.X - fromPos.X)
	if dir == 0 then
		dir = 1
	end
	if knock then
		d.invulnUntil = t + 2.4
		d.stunUntil = t + 1.4
		setMobility(plr, 0, 1.4)
		local stamp = setAct(char, "down")
		shove(hrp, Vector3.new(dir * 26, 0, 0), 0.2)
		task.delay(1, function()
			if char.Parent and char:GetAttribute("ActT") == stamp then
				clearActAfter(char, 0.4, setAct(char, "getup"))
			end
		end)
	else
		d.invulnUntil = t + 0.35
		d.stunUntil = t + 0.3
		setMobility(plr, 0, 0.3)
		clearActAfter(char, 0.3, setAct(char, "hurt"))
		shove(hrp, Vector3.new(dir * 8, 0, 0), 0.1)
	end
end

----------------------------------------------------------------------
-- ENEMIES
----------------------------------------------------------------------
local onBossDefeated -- set below

local function setState(s, state, dur, act)
	s.state = state
	s.t = dur or 0
	if act then
		setAct(s.model, act)
	end
end

local function spawnEnemy(kind, x, z)
	local def = Config.TYPES[kind]
	local model, b = Rig.buildGoon(kind, rng)
	local facing = (x > leadX()) and math.pi / 2 or -math.pi / 2
	model:PivotTo(CFrame.new(x, 3 * def.scale + 0.2, z) * CFrame.Angles(0, facing, 0))
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") then
			p.CollisionGroup = "NPC"
		end
	end
	local hpMul = 1 + 0.3 * (round - 1)
	if def.boss then
		hpMul *= 1 + 0.5 * math.max(0, #Players:GetPlayers() - 1)
	end
	local hp = math.floor(def.hp * hpMul)
	b.hum.MaxHealth = hp
	b.hum.Health = hp
	b.hum.WalkSpeed = def.walk
	model:SetAttribute("NPC", true)
	model:SetAttribute("Kind", kind)
	model.Parent = Goons
	pcall(function()
		b.hrp:SetNetworkOwner(nil)
	end)
	local voice
	if Config.SIX_SEVEN_SOUND_ID ~= "" then
		voice = Instance.new("Sound")
		voice.Name = "SixSeven"
		voice.SoundId = Config.SIX_SEVEN_SOUND_ID
		voice.PlaybackSpeed = Config.SIX_SEVEN_SPEED
		voice.RollOffMaxDistance = 180
		voice.Volume = 1
		voice.Parent = b.head
	end
	local s = {
		model = model,
		kind = kind,
		def = def,
		hum = b.hum,
		hrp = b.hrp,
		head = b.head,
		voice = voice,
		hp = hp,
		maxHp = hp,
		state = "approach",
		t = 0,
		cool = rng:NextNumber(0.5, 1.2),
		side = (x > leadX()) and 1 or -1,
		hoverZ = rng:NextNumber(-6, 6),
		nextTaunt = now() + rng:NextNumber(2, 5),
		nextMove = 0,
		nextThink = 0,
		invulnUntil = 0,
		engaged = false,
		summons = 0,
	}
	enemies[model] = s
	setAct(model, "")
	if def.boss then
		BossRef.Value = model
	end
	return s
end

local tauntingNow = 0

local function endTaunt(s)
	if s.tauntBubble then
		s.tauntBubble:Destroy()
		s.tauntBubble = nil
	end
	if s.voice then
		s.voice:Stop()
	end
	if s.taunting then
		s.taunting = false
		tauntingNow -= 1
	end
end

local function startTaunt(s)
	s.taunting = true
	tauntingNow += 1
	s.hum:MoveTo(s.hrp.Position)
	setState(s, "taunt", 1.6, "taunt")
	if s.voice then
		s.voice.TimePosition = 0
		s.voice:Play()
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(110, 44)
	bb.StudsOffset = Vector3.new(0, 3.2, 0)
	bb.AlwaysOnTop = true
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = "6-7!"
	t.TextColor3 = Config.PINK
	t.TextStrokeTransparency = 0
	t.Font = Enum.Font.Arcade
	t.TextScaled = true
	t.Parent = bb
	bb.Parent = s.head
	s.tauntBubble = bb
end

local function killEnemy(s, plr, dir)
	endTaunt(s)
	setState(s, "dead", 0, "dead")
	s.hum.WalkSpeed = 0
	s.hum.Health = 0.01
	shove(s.hrp, Vector3.new(dir * 30, 0, 0), 0.25)
	local score = s.def.score
	addScore(plr, score)
	pop(s.hrp.Position + Vector3.new(0, 3, 0), "+" .. score)
	playSound(s.head, Config.SFX.ko, 1, 0.6)
	if s.def.boss then
		BossRef.Value = nil
		task.spawn(onBossDefeated, plr)
	end
	task.delay(1.2, function()
		for i = 1, 8 do
			for _, p in s.model:GetDescendants() do
				if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
					p.Transparency = (i % 2 == 0) and 0 or 1
				end
			end
			task.wait(0.08)
		end
		enemies[s.model] = nil
		s.model:Destroy()
	end)
end

local function summon(boss)
	speech(boss.model, Config.BOSS_SUMMON, 3)
	banner(Config.BOSS_SUMMON, 2.5, "ff3f8e")
	for _, side in { -1, 1 } do
		local x = math.clamp(boss.hrp.Position.X + side * 26, 8, Config.STAGE_LEN - 4)
		spawnEnemy(side < 0 and "hoodie" or "tracky", x, rng:NextNumber(-8, 14))
	end
end

local function hitEnemy(s, dmg, knock, plr, dir, special)
	local t = now()
	if s.state == "dead" or s.state == "down" or t < s.invulnUntil then
		return
	end
	local busted = s.state == "taunt"
	endTaunt(s)
	if busted then
		knock = true
		dmg *= 1.5
		addScore(plr, Config.BUST_BONUS)
		local ls = plr:FindFirstChild("leaderstats")
		if ls then
			ls.Busted.Value += 1
		end
		pop(s.hrp.Position + Vector3.new(0, 4, 0), "BUSTED! +" .. Config.BUST_BONUS, "ff3f8e")
	end
	s.hp -= dmg
	s.hum.Health = math.max(s.hp, 0.01)
	addScore(plr, 10)
	Fx:FireClient(plr, "target", s.model)
	Fx:FireAllClients("hit", s.hrp.Position + Vector3.new(0, 1.5 * s.def.scale, 0), knock)
	if s.hp <= 0 then
		killEnemy(s, plr, dir)
		return
	end
	if s.def.boss then
		local frac = s.hp / s.maxHp
		if (s.summons == 0 and frac < 0.66) or (s.summons == 1 and frac < 0.33) then
			s.summons += 1
			task.spawn(summon, s)
		end
		knock = special and knock
	end
	if knock then
		setState(s, "down", 1.3, "down")
		s.hum.WalkSpeed = 0
		s.hum:MoveTo(s.hrp.Position)
		shove(s.hrp, Vector3.new(dir * 28, 0, 0), 0.2)
	elseif s.def.heavy and s.state == "windup" then
		-- heavies shrug off jabs mid-swing
		return
	else
		setState(s, "hurt", 0.35, "hurt")
		s.hum.WalkSpeed = 0
		shove(s.hrp, Vector3.new(dir * 9, 0, 0), 0.1)
	end
end

----------------------------------------------------------------------
-- PROPS AND PICKUPS
----------------------------------------------------------------------
local function spawnPickup(kind, pos)
	local m, core = Level.buildPickup(PickupFolder, kind, Vector3.new(pos.X, 1.8, pos.Z))
	pickups[core] = { base = core.Position, t0 = now(), kind = kind }
	local taken = false
	core.Touched:Connect(function(hit)
		if taken then
			return
		end
		local char = hit:FindFirstAncestorOfClass("Model")
		local plr = char and Players:GetPlayerFromCharacter(char)
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not plr or not hum or hum.Health <= 0 then
			return
		end
		taken = true
		local def = Config.PICKUPS[kind]
		if def.hp then
			hum.Health = math.min(hum.MaxHealth, hum.Health + def.hp)
		end
		if def.score then
			addScore(plr, def.score)
		end
		pop(core.Position + Vector3.new(0, 2, 0), def.label .. (def.score and (" +" .. def.score) or ""), "d4ef00")
		playSound(char:FindFirstChild("HumanoidRootPart"), Config.SFX.pickup, 1, 0.6)
		pickups[core] = nil
		m:Destroy()
	end)
end

local function hitProp(m, plr)
	if m:GetAttribute("Broken") then
		return
	end
	local hp = (m:GetAttribute("HP") or 1) - 1
	m:SetAttribute("HP", hp)
	local main = m.PrimaryPart
	Fx:FireAllClients("hit", main.Position, false)
	if hp > 0 then
		return
	end
	m:SetAttribute("Broken", true)
	addScore(plr, 100)
	local pos = main.Position
	for i = 1, 6 do
		local bit = Instance.new("Part")
		bit.Size = Vector3.new(0.6, 0.6, 0.6) * rng:NextNumber(0.6, 1.4)
		bit.Color = main.Color
		bit.Material = main.Material
		bit.CFrame = CFrame.new(pos + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(0, 1.5), rng:NextNumber(-1, 1)))
		bit.CollisionGroup = "Props"
		bit.Parent = workspace
		bit.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-14, 14), rng:NextNumber(14, 26), rng:NextNumber(-8, 8))
		Debris:AddItem(bit, 1.6)
	end
	local drop = m:GetAttribute("Drop")
	m:Destroy()
	if drop then
		spawnPickup(drop, pos)
	end
end

local function resetProps()
	PropsFolder:ClearAllChildren()
	PickupFolder:ClearAllChildren()
	table.clear(pickups)
	for _, pr in Config.PROPS do
		local m = Level.buildProp(PropsFolder, pr.kind, pr.x, pr.z)
		m:SetAttribute("Drop", pr.drop)
	end
end

----------------------------------------------------------------------
-- PLAYER ATTACKS
----------------------------------------------------------------------
local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Include
overlap.FilterDescendantsInstances = { Goons, PropsFolder }

local function ownerModel(part)
	local m = part
	while m and m.Parent ~= Goons and m.Parent ~= PropsFolder do
		m = m.Parent
	end
	return m
end

local function strike(plr, parts, dmg, knock, special, already)
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	already = already or {}
	for _, p in parts do
		local m = ownerModel(p)
		if m and not already[m] then
			already[m] = true
			if m.Parent == Goons then
				local s = enemies[m]
				if s then
					local dir = math.sign(s.hrp.Position.X - hrp.Position.X)
					hitEnemy(s, dmg, knock, plr, dir == 0 and 1 or dir, special)
				end
			else
				hitProp(m, plr)
			end
		end
	end
	return already
end

local function strikeFront(plr, range, dmg, knock, already)
	local hrp = plr.Character and plr.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return already
	end
	local cf = hrp.CFrame * CFrame.new(0, 0, -(range / 2 + 0.6))
	local parts = workspace:GetPartBoundsInBox(cf, Vector3.new(6, 8, range + 1.2), overlap)
	return strike(plr, parts, dmg, knock, false, already)
end

Action.OnServerEvent:Connect(function(plr, action)
	if typeof(action) ~= "string" then
		return
	end
	local d = P[plr]
	local char = plr.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not d or not hum or not hrp or hum.Health <= 0 then
		return
	end
	local t = now()
	if t < d.stunUntil or t < d.readyAt then
		return
	end
	local off = Config.OFFICERS[officerOf(plr)]
	if action == "punch" then
		d.combo = (t - d.lastPunch < Config.COMBO_WINDOW and d.combo < 3) and d.combo + 1 or 1
		d.lastPunch = t
		local mv = d.combo == 3 and M.punch3 or M.punch
		local cool = mv.cool / off.atkSpd
		d.readyAt = t + cool
		setAct(char, "punch" .. d.combo)
		setMobility(plr, 0.25, cool)
		playSound(hrp, Config.SFX.whoosh, 1.1 + d.combo * 0.08, 0.35)
		local finisher = d.combo == 3
		task.delay(0.08, function()
			strikeFront(plr, mv.range, mv.dmg * off.dmg, finisher)
		end)
	elseif action == "kick" then
		local airborne = hum.FloorMaterial == Enum.Material.Air
		local mv = airborne and M.jumpkick or M.kick
		local cool = mv.cool / off.atkSpd
		d.readyAt = t + cool
		d.combo = 0
		setAct(char, airborne and "jumpkick" or "kick")
		if not airborne then
			setMobility(plr, 0.2, cool)
		end
		playSound(hrp, Config.SFX.heavy, 1, 0.4)
		task.spawn(function()
			local hitSet
			for _, delay in (airborne and { 0.05, 0.12, 0.12 } or { 0.15 }) do
				task.wait(delay)
				hitSet = strikeFront(plr, mv.range, mv.dmg * off.dmg, true, hitSet)
			end
		end)
	elseif action == "special" then
		local mv = M.special
		if hum.Health <= mv.cost + 1 then
			return
		end
		d.readyAt = t + mv.cool
		d.invulnUntil = math.max(d.invulnUntil, t + 0.6)
		hum.Health -= mv.cost
		setAct(char, "special")
		setMobility(plr, 0, 0.5)
		playSound(hrp, Config.SFX.heavy, 0.8, 0.6)
		task.delay(0.12, function()
			local parts = workspace:GetPartBoundsInRadius(hrp.Position, mv.radius, overlap)
			strike(plr, parts, mv.dmg * off.dmg, true, true)
		end)
	end
end)

----------------------------------------------------------------------
-- GOON BRAIN
----------------------------------------------------------------------
local function assignTargets()
	local chars = liveChars()
	local limit = round >= 2 and 3 or 2
	local byTarget = {}
	for _, s in enemies do
		if s.state ~= "dead" then
			local best, bd = nil, math.huge
			for _, c in chars do
				local dist = (c.hrp.Position - s.hrp.Position).Magnitude
				-- stick with the current target unless someone is much closer
				if s.target == c.char then
					dist -= 15
				end
				if dist < bd then
					best, bd = c, dist
				end
			end
			s.target = best and best.char or nil
			s.targetHrp = best and best.hrp or nil
			s.engaged = false
			if best then
				byTarget[best.char] = byTarget[best.char] or {}
				table.insert(byTarget[best.char], { s = s, d = bd })
			end
		end
	end
	for _, list in byTarget do
		table.sort(list, function(a, b)
			if a.s.def.boss ~= b.s.def.boss then
				return a.s.def.boss == true
			end
			return a.d < b.d
		end)
		for i, e in list do
			e.s.engaged = i <= limit
		end
	end
end

local function think(s, t)
	local thrp = s.targetHrp
	if not thrp or not thrp.Parent then
		if t > s.nextMove then
			s.hum:MoveTo(s.hrp.Position)
			s.nextMove = t + 0.5
		end
		return
	end
	local pos, tp = s.hrp.Position, thrp.Position
	local dx, dz = tp.X - pos.X, tp.Z - pos.Z
	if math.abs(dx) > 2 then
		s.side = dx > 0 and -1 or 1
	end
	local reach = s.def.reach
	-- the 6-7 itch
	if not s.def.boss and t > s.nextTaunt and tauntingNow < 1 then
		s.nextTaunt = t + rng:NextNumber(4, 8)
		if not s.engaged or rng:NextNumber() < 0.25 then
			startTaunt(s)
			return
		end
	end
	if s.engaged then
		if math.abs(dx) <= reach + 0.6 and math.abs(dz) < 2.4 then
			face(s.hrp, tp)
			if t > s.nextMove then
				s.hum:MoveTo(pos)
				s.nextMove = t + 0.2
			end
			if s.cool <= 0 then
				local act = s.def.boss and "bwindup" or (s.def.kick and rng:NextNumber() < 0.5) and "kwindup" or "windup"
				s.useKick = act == "kwindup"
				setState(s, "windup", s.def.windup, act)
			end
		elseif t > s.nextMove then
			local goal = Vector3.new(tp.X + s.side * reach * 0.8, pos.Y, math.clamp(tp.Z, Config.PLAY_BACK_Z + 1, Config.FRONT_Z - 1))
			s.hum:MoveTo(goal)
			s.nextMove = t + 0.15
		end
	elseif t > s.nextMove then
		-- hang back, circling, waiting for a turn
		local goal = Vector3.new(tp.X + s.side * 13, pos.Y, math.clamp(tp.Z + s.hoverZ, Config.PLAY_BACK_Z + 1, Config.FRONT_Z - 1))
		if (goal - pos).Magnitude > 3 then
			s.hum:MoveTo(goal)
		else
			s.hum:MoveTo(pos)
			face(s.hrp, tp)
		end
		s.nextMove = t + 0.3
		if rng:NextNumber() < 0.05 then
			s.hoverZ = rng:NextNumber(-7, 7)
		end
	end
end

local function attack(s)
	local act = s.def.boss and "battack" or s.useKick and "kattack" or "attack"
	setState(s, "recover", 0.45, act)
	local thrp = s.targetHrp
	if not thrp or not thrp.Parent then
		return
	end
	local off = thrp.Position - s.hrp.Position
	local flat = Vector3.new(off.X, 0, off.Z)
	local reach = s.def.reach * 1.25
	if flat.Magnitude <= reach and (flat.Magnitude < 1 or s.hrp.CFrame.LookVector:Dot(flat.Unit) > 0.2) then
		local knock = s.def.heavy or (s.useKick and rng:NextNumber() < 0.35)
		hitPlayer(s.target, s.def.dmg, knock, s.hrp.Position)
	end
end

local lastAssign = 0
RunService.Heartbeat:Connect(function(dt)
	local t = now()
	if t - lastAssign > 0.4 then
		lastAssign = t
		assignTargets()
	end
	for model, s in enemies do
		if not model.Parent then
			enemies[model] = nil
			continue
		end
		s.t -= dt
		s.cool -= dt
		local st = s.state
		if st == "dead" then
			continue
		elseif st == "down" then
			if s.t <= 0 then
				setState(s, "getup", 0.45, "getup")
				s.invulnUntil = t + 0.7
			end
		elseif st == "getup" or st == "hurt" or st == "recover" then
			if s.t <= 0 then
				s.hum.WalkSpeed = s.def.walk
				if st == "recover" then
					s.cool = rng:NextNumber(0.5, 1.3) / (1 + 0.15 * (round - 1))
				end
				setState(s, "approach", 0, "")
			end
		elseif st == "taunt" then
			if s.t <= 0 then
				endTaunt(s)
				setState(s, "approach", 0, "")
			end
		elseif st == "windup" then
			if s.targetHrp and s.targetHrp.Parent then
				face(s.hrp, s.targetHrp.Position)
			end
			if s.t <= 0 then
				attack(s)
			end
		else
			think(s, t)
		end
	end
	-- spin and bob the pickups
	for core, pk in pickups do
		if core.Parent then
			local a = (t - pk.t0) * 2
			core.CFrame = CFrame.new(pk.base + Vector3.new(0, math.sin(a * 1.5) * 0.25, 0)) * CFrame.Angles(0, a, 0)
		else
			pickups[core] = nil
		end
	end
end)

----------------------------------------------------------------------
-- WAVES AND ROUNDS
----------------------------------------------------------------------
local function waitUntil(fn, id)
	while not fn() do
		if roundId ~= id or #Players:GetPlayers() == 0 then
			return false
		end
		task.wait(0.2)
	end
	return roundId == id
end

local function clearEnemies()
	for model, s in enemies do
		endTaunt(s)
		model:Destroy()
	end
	table.clear(enemies)
	tauntingNow = 0
	BossRef.Value = nil
end

local function runWave(i, w, id)
	if not waitUntil(function()
		return leadX() >= w.trigger
	end, id) then
		return false
	end
	gates[i](true)
	State:SetAttribute("Zone", i)
	State:SetAttribute("Phase", "fight")
	local extra = math.clamp(#liveChars() - 1, 0, 3)
	for gi, group in w.groups do
		local list = table.clone(group)
		for k = 1, extra do
			table.insert(list, (k % 2 == 1) and "hoodie" or "tracky")
		end
		if round >= 2 and not w.boss then
			table.insert(list, "hoodie")
		end
		for j, kind in list do
			local fromFront = (j % 2 == 1) or w.boss
			local x = fromFront and (w.gate - 6) or math.max(w.trigger - 34, 6)
			local z = rng:NextNumber(Config.PLAY_BACK_Z + 2, Config.FRONT_Z - 3)
			local s = spawnEnemy(kind, x, z)
			if s.def.boss then
				speech(s.model, Config.BOSS_INTRO, 4)
				banner("SILLY SAUSAGE", 3, "ff3f8e")
			end
			task.wait(0.4)
		end
		local last = gi == #w.groups
		if not waitUntil(function()
			return aliveEnemies() <= (last and 0 or 1)
		end, id) then
			return false
		end
	end
	gates[i](false)
	checkpointX = w.trigger
	if not w.boss then
		State:SetAttribute("Phase", "go")
		banner("GO!", 1.5)
	end
	return true
end

local bossDown = false
onBossDefeated = function(plr)
	bossDown = true
	banner("SILLY SAUSAGE IS IN CUSTODY!", 3, "ff3f8e")
end

local function resetRound()
	roundId += 1
	clearEnemies()
	resetProps()
	for _, set in gates do
		set(false)
	end
	checkpointX = 14
	bossDown = false
	State:SetAttribute("Round", round)
	State:SetAttribute("Zone", 0)
	State:SetAttribute("Phase", "fight")
end

task.spawn(function()
	resetProps()
	while true do
		if #Players:GetPlayers() == 0 then
			round = 1
			State:SetAttribute("Phase", "wait")
			Players.PlayerAdded:Wait()
		end
		-- wait for someone to finish the briefing and pick an officer
		while true do
			local ready = false
			for _, plr in Players:GetPlayers() do
				if plr:GetAttribute("Officer") then
					ready = true
				end
			end
			if ready then
				break
			end
			task.wait(0.5)
		end
		resetRound()
		local id = roundId
		banner(round == 1 and "ROUND 1\nTHE PRECINCT" or ("ROUND " .. round .. "\nNIGHT SHIFT"), 3)
		local ok = true
		for i, w in Config.WAVES do
			if not runWave(i, w, id) then
				ok = false
				break
			end
		end
		if ok and bossDown then
			State:SetAttribute("Phase", "clear")
			task.wait(2.5)
			banner("PRECINCT SECURED!\n+5000 EACH", 5)
			for _, plr in Players:GetPlayers() do
				addScore(plr, 5000)
			end
			task.wait(8)
			round += 1
			checkpointX = 14
			for _, c in liveChars() do
				c.char:PivotTo(CFrame.new(14, 4, rng:NextNumber(-4, 12)) * CFrame.Angles(0, -math.pi / 2, 0))
			end
		else
			round = 1
		end
	end
end)

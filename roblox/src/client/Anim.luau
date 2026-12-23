-- Procedural animation. The server tags each character with an "Act"
-- attribute and a server timestamp; every client poses the joints from
-- that, so nothing has to be uploaded to Roblox as an animation asset.
-- Works on the R6 goons and on players' own R6 or R15 avatars.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Anim = {}

local I = CFrame.identity
local function A(x, y, z)
	return CFrame.Angles(x or 0, y or 0, z or 0)
end

local cache = setmetatable({}, { __mode = "k" })

local function joints(model)
	local j = cache[model]
	if j and j.root and j.root.Parent then
		return j
	end
	local hrp = model:FindFirstChild("HumanoidRootPart")
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hrp or not hum then
		return nil
	end
	local function find(partName, jointName)
		local p = model:FindFirstChild(partName)
		return p and p:FindFirstChild(jointName)
	end
	if hum.RigType == Enum.HumanoidRigType.R6 then
		j = {
			r6 = true,
			root = hrp:FindFirstChild("RootJoint"),
			rs = find("Torso", "Right Shoulder"),
			ls = find("Torso", "Left Shoulder"),
			rh = find("Torso", "Right Hip"),
			lh = find("Torso", "Left Hip"),
		}
	else
		j = {
			r6 = false,
			root = find("LowerTorso", "Root"),
			rs = find("RightUpperArm", "RightShoulder"),
			ls = find("LeftUpperArm", "LeftShoulder"),
			rh = find("RightUpperLeg", "RightHip"),
			lh = find("LeftUpperLeg", "LeftHip"),
			re = find("RightLowerArm", "RightElbow"),
			le = find("LeftLowerArm", "LeftElbow"),
			rk = find("RightLowerLeg", "RightKnee"),
			lk = find("LeftLowerLeg", "LeftKnee"),
		}
	end
	if not j.root then
		return nil
	end
	j.hrp = hrp
	j.hum = hum
	cache[model] = j
	return j
end

-- Rotate a limb about its joint, with R given in the parent part's axes:
-- A(+a) swings an arm or leg forward, A(0,0,+a) swings it out to the right.
local function rot(m, R)
	if m then
		local q = m.C0.Rotation
		m.Transform = q:Inverse() * R * q
	end
end

-- Move the whole body relative to the root part.
local function body(j, D)
	local m = j.root
	m.Transform = m.C0:Inverse() * D * m.C0
end

local function drop(j)
	if j.r6 then
		return j.hrp.Size.Y * 1.25
	end
	return j.hrp.Size.Y / 2 + j.hum.HipHeight - 0.45
end

-- 0 -> 1 over `rise`, hold until `hold`, back to 0 by `stop`.
local function env(t, rise, hold, stop)
	if t < rise then
		return t / rise
	elseif t < hold then
		return 1
	elseif t < stop then
		return 1 - (t - hold) / (stop - hold)
	end
	return 0
end

local DUR = {
	punch1 = 0.24,
	punch2 = 0.24,
	punch3 = 0.34,
	kick = 0.42,
	jumpkick = 0.5,
	special = 0.6,
	attack = 0.3,
	kattack = 0.36,
	battack = 0.45,
}

local function lying(j, k, flail)
	body(j, CFrame.new(0, -drop(j) * k, 0) * A(1.5 * k, 0, 0))
	rot(j.rs, A(0.4 * k, 0, 1.2 * k + flail))
	rot(j.ls, A(0.4 * k, 0, -1.2 * k - flail))
	rot(j.rh, A(0, 0, 0.25 * k))
	rot(j.lh, A(0, 0, -0.25 * k))
end

-- Returns false when the act has finished (so players fall back to the
-- default Roblox animations).
local function pose(j, act, t, clock)
	if act == "punch1" or act == "punch2" then
		local k = env(t, 0.05, 0.12, 0.24)
		local right = act == "punch1"
		rot(right and j.rs or j.ls, A(1.6 * k, 0, 0))
		rot(right and j.ls or j.rs, A(0.7, 0, 0))
		rot(right and j.re or j.le, I)
		rot(right and j.le or j.re, A(1.4, 0, 0))
		body(j, A(0, (right and 0.3 or -0.3) * k, 0))
	elseif act == "punch3" then
		local k = env(t, 0.06, 0.18, 0.34)
		rot(j.rs, A(2.3 * k, 0, 0))
		rot(j.re, I)
		rot(j.ls, A(0.5, 0, 0))
		body(j, A(0.12 * k, 0.45 * k, 0))
	elseif act == "kick" then
		local k = env(t, 0.08, 0.26, 0.42)
		rot(j.rh, A(1.5 * k, 0, 0))
		rot(j.rk, I)
		rot(j.lh, A(-0.15 * k, 0, 0))
		rot(j.rs, A(0.4, 0, 0.3))
		rot(j.ls, A(0.4, 0, -0.3))
		body(j, A(0.25 * k, 0, 0))
	elseif act == "jumpkick" then
		local k = env(t, 0.06, 0.4, 0.5)
		rot(j.rh, A(1.6 * k, 0, 0))
		rot(j.rk, I)
		rot(j.lh, A(-0.4 * k, 0, 0))
		rot(j.lk, A(-1.2 * k, 0, 0))
		rot(j.rs, A(0, 0, 1.1 * k))
		rot(j.ls, A(0, 0, -1.1 * k))
		body(j, A(0.2 * k, 0, 0))
	elseif act == "special" then
		local k = env(t, 0.06, 0.5, 0.6)
		rot(j.rs, A(0, 0, 1.5 * k))
		rot(j.ls, A(0, 0, -1.5 * k))
		rot(j.re, I)
		rot(j.le, I)
		body(j, A(0, math.min(t, 0.5) * 26, 0))
	elseif act == "windup" then
		rot(j.rs, A(-0.8, 0, 0))
		rot(j.ls, A(0.7, 0, 0))
		body(j, A(0.08, -0.3, 0))
	elseif act == "attack" then
		local k = env(t, 0.04, 0.16, 0.3)
		rot(j.rs, A(1.7 * k, 0, 0))
		rot(j.ls, A(0.5, 0, 0))
		body(j, A(-0.1 * k, 0.3 * k, 0))
	elseif act == "kwindup" then
		rot(j.rh, A(-0.6, 0, 0))
		rot(j.rs, A(0.3, 0, 0.3))
		rot(j.ls, A(0.3, 0, -0.3))
		body(j, A(-0.06, 0, 0))
	elseif act == "kattack" then
		local k = env(t, 0.05, 0.22, 0.36)
		rot(j.rh, A(1.5 * k, 0, 0))
		rot(j.lh, A(-0.1 * k, 0, 0))
		body(j, A(0.22 * k, 0, 0))
	elseif act == "bwindup" then
		rot(j.rs, A(2.9, 0, 0.2))
		rot(j.ls, A(2.9, 0, -0.2))
		body(j, A(0.15, 0, 0))
	elseif act == "battack" then
		local k = env(t, 0.05, 0.3, 0.45)
		rot(j.rs, A(2.9 - 1.9 * k, 0, 0.2))
		rot(j.ls, A(2.9 - 1.9 * k, 0, -0.2))
		body(j, A(0.15 - 0.4 * k, 0, 0))
	elseif act == "hurt" then
		rot(j.rs, A(-0.4, 0, 0.3))
		rot(j.ls, A(-0.4, 0, -0.3))
		body(j, A(0.3, 0, 0))
	elseif act == "down" or act == "dead" then
		lying(j, math.min(t / 0.18, 1), 0)
	elseif act == "getup" then
		lying(j, 1 - math.min(t / 0.4, 1), 0)
	elseif act == "taunt" then
		-- the 6-7: palms up, hands see-sawing
		local b = math.sin(t * 16) * 0.38
		if j.r6 then
			rot(j.rs, A(1.35 + b, 0, 0.1))
			rot(j.ls, A(1.35 - b, 0, -0.1))
		else
			rot(j.rs, A(0.35 + b * 0.5, 0, 0.1))
			rot(j.ls, A(0.35 - b * 0.5, 0, -0.1))
			rot(j.re, A(1.25 + b, 0, 0))
			rot(j.le, A(1.25 - b, 0, 0))
		end
		body(j, A(0, 0, math.sin(t * 8) * 0.05))
	else
		return false
	end
	if DUR[act] and t > DUR[act] then
		return false
	end
	return true
end

local function npcLocomotion(j, clock)
	local v = j.hrp.AssemblyLinearVelocity
	local speed = Vector3.new(v.X, 0, v.Z).Magnitude
	if speed > 1 then
		local s = math.sin(clock * (4 + speed * 0.35))
		rot(j.rs, A(0.7 * s, 0, 0))
		rot(j.ls, A(-0.7 * s, 0, 0))
		rot(j.rh, A(-0.7 * s, 0, 0))
		rot(j.lh, A(0.7 * s, 0, 0))
	else
		-- fists-up stance, bobbing
		local b = math.sin(clock * 4) * 0.06
		rot(j.rs, A(0.55 + b, 0, 0))
		rot(j.ls, A(0.65 - b, 0, 0))
		rot(j.rh, A(0, 0, 0.1))
		rot(j.lh, A(0, 0, -0.1))
		body(j, CFrame.new(0, b * 0.5, 0))
	end
end

local function resetNpc(j)
	for _, k in { "root", "rs", "ls", "rh", "lh" } do
		if j[k] then
			j[k].Transform = I
		end
	end
end

local function step(goons, camPos)
	local serverNow = workspace:GetServerTimeNow()
	local clock = os.clock()
	local function handle(model, npc)
		local act = model:GetAttribute("Act")
		local j = joints(model)
		if not j then
			return
		end
		if camPos and (j.hrp.Position - camPos).Magnitude > 220 then
			return
		end
		if npc then
			resetNpc(j)
		end
		local posed = false
		if act and act ~= "" then
			local t = serverNow - (model:GetAttribute("ActT") or serverNow)
			posed = pose(j, act, math.max(t, 0), clock)
		end
		if npc and not posed then
			npcLocomotion(j, clock + (j.hrp.Position.X % 7))
		end
	end
	for _, m in goons:GetChildren() do
		handle(m, true)
	end
	for _, plr in Players:GetPlayers() do
		if plr.Character then
			handle(plr.Character, false)
		end
	end
end

function Anim.start(goons)
	-- Stepped runs after the Animator has written its poses for the frame,
	-- so these overrides win.
	RunService.Stepped:Connect(function()
		local cam = workspace.CurrentCamera
		step(goons, cam and cam.CFrame.Position)
	end)
end

return Anim

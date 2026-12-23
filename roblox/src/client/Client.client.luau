-- Assault on Precinct 6-7: client. Title, story card, officer select,
-- HUD, the side-on brawler camera and the controls.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")

local Shared = ReplicatedStorage:WaitForChild("Precinct67")
local Config = require(Shared:WaitForChild("Config"))
local Action = Shared:WaitForChild("Action")
local Select = Shared:WaitForChild("Select")
local Fx = Shared:WaitForChild("Fx")
local State = Shared:WaitForChild("State")
local BossRef = State:WaitForChild("Boss")
local Anim = require(script.Parent:WaitForChild("Anim"))

local lp = Players.LocalPlayer
local cam = workspace.CurrentCamera
local FONT = Enum.Font.Arcade
local YELLOW, PINK, CYAN = Config.YELLOW, Config.PINK, Config.CYAN
local WHITE = Color3.new(1, 1, 1)

Anim.start(workspace:WaitForChild("Goons"))

----------------------------------------------------------------------
-- UI HELPERS
----------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "Precinct67"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = lp:WaitForChild("PlayerGui")

local function frame(parent, pos, size, color, transparency)
	local f = Instance.new("Frame")
	f.Position = pos
	f.Size = size
	f.BackgroundColor3 = color or Color3.new(0, 0, 0)
	f.BackgroundTransparency = transparency or 0
	f.BorderSizePixel = 0
	f.Parent = parent
	return f
end

local function text(parent, str, pos, size, color, opts)
	opts = opts or {}
	local t = Instance.new(opts.button and "TextButton" or "TextLabel")
	t.Position = pos
	t.Size = size
	t.BackgroundTransparency = 1
	t.Text = str
	t.TextColor3 = color or WHITE
	t.Font = FONT
	t.TextScaled = opts.scaled ~= false
	t.TextSize = opts.textSize or 24
	t.TextWrapped = true
	t.RichText = opts.rich or false
	t.TextXAlignment = opts.align or Enum.TextXAlignment.Center
	t.TextYAlignment = opts.valign or Enum.TextYAlignment.Center
	if opts.stroke then
		t.TextStrokeTransparency = 0
		t.TextStrokeColor3 = Color3.new(0, 0, 0)
	end
	if opts.button then
		t.AutoButtonColor = false
	end
	t.Parent = parent
	return t
end

local function maxSize(t, px)
	local c = Instance.new("UITextSizeConstraint")
	c.MaxTextSize = px
	c.Parent = t
end

----------------------------------------------------------------------
-- HUD
----------------------------------------------------------------------
local hud = frame(gui, UDim2.new(), UDim2.fromScale(1, 1), nil, 1)
hud.Visible = false

local p1 = frame(hud, UDim2.new(0, 16, 0, 12), UDim2.new(0, 330, 0, 74), Color3.new(0, 0, 0), 0.45)
local nameLbl = text(p1, "PC SUTTON", UDim2.new(0, 10, 0, 6), UDim2.new(0.6, 0, 0, 20), YELLOW, { align = Enum.TextXAlignment.Left })
local scoreLbl = text(p1, "000000", UDim2.new(0.55, 0, 0, 6), UDim2.new(0.43, 0, 0, 20), WHITE, { align = Enum.TextXAlignment.Right })
local hpBack = frame(p1, UDim2.new(0, 10, 0, 32), UDim2.new(1, -20, 0, 14), Color3.fromHex("3a0d0d"))
local hpFill = frame(hpBack, UDim2.new(), UDim2.fromScale(1, 1), YELLOW)
local bustLbl = text(p1, "6-7s BUSTED: 0", UDim2.new(0, 10, 0, 50), UDim2.new(1, -20, 0, 16), PINK, { align = Enum.TextXAlignment.Left })

local zoneLbl = text(hud, "ROUND 1 - ZONE 1/8", UDim2.new(0.5, -160, 0, 12), UDim2.new(0, 320, 0, 20), WHITE, { stroke = true })

local tgt = frame(hud, UDim2.new(0.5, -160, 0, 38), UDim2.new(0, 320, 0, 34), Color3.new(0, 0, 0), 1)
local tgtName = text(tgt, "", UDim2.new(), UDim2.new(1, 0, 0, 16), WHITE, { stroke = true })
local tgtBack = frame(tgt, UDim2.new(0, 0, 0, 20), UDim2.new(1, 0, 0, 10), Color3.fromHex("3a0d0d"))
local tgtFill = frame(tgtBack, UDim2.new(), UDim2.fromScale(1, 1), Color3.fromHex("ff8a2a"))

local bossBar = frame(hud, UDim2.new(0.5, -260, 1, -70), UDim2.new(0, 520, 0, 44), Color3.new(0, 0, 0), 0.45)
text(bossBar, "SILLY SAUSAGE", UDim2.new(0, 8, 0, 4), UDim2.new(1, -16, 0, 16), PINK)
local bossBack = frame(bossBar, UDim2.new(0, 8, 0, 24), UDim2.new(1, -16, 0, 12), Color3.fromHex("3a0d0d"))
local bossFill = frame(bossBack, UDim2.new(), UDim2.fromScale(1, 1), PINK)
bossBar.Visible = false

local goLbl = text(hud, "GO >", UDim2.new(1, -170, 0.42, 0), UDim2.new(0, 150, 0, 54), YELLOW, { stroke = true })
goLbl.Visible = false

local bannerLbl = text(gui, "", UDim2.new(0.1, 0, 0.26, 0), UDim2.new(0.8, 0, 0.2, 0), YELLOW, { stroke = true })
bannerLbl.ZIndex = 5
maxSize(bannerLbl, 64)
bannerLbl.Visible = false

local hint = text(hud, "", UDim2.new(0, 16, 1, -30), UDim2.new(0.6, 0, 0, 18), WHITE, { stroke = true, align = Enum.TextXAlignment.Left })
hint.TextTransparency = 0.2

local function updateHint()
	local t = UserInputService:GetLastInputType()
	if t == Enum.UserInputType.Touch then
		hint.Text = ""
	elseif t.Name:find("Gamepad") then
		hint.Text = "X PUNCH   B KICK   Y SPECIAL   A JUMP"
	else
		hint.Text = "J/CLICK PUNCH   K/R-CLICK KICK   L/F SPECIAL   SPACE JUMP   C CAMERA"
	end
end
UserInputService.LastInputTypeChanged:Connect(updateHint)
updateHint()

----------------------------------------------------------------------
-- FX FROM THE SERVER
----------------------------------------------------------------------
local fxFolder = Instance.new("Folder")
fxFolder.Name = "P67Fx"
fxFolder.Parent = workspace.CurrentCamera

local function anchorAt(pos)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.new(0.1, 0.1, 0.1)
	p.CFrame = CFrame.new(pos)
	p.Parent = fxFolder
	return p
end

local bannerToken = 0
local targetModel, targetUntil = nil, 0

Fx.OnClientEvent:Connect(function(kind, a, b, c)
	if kind == "pop" then
		local p = anchorAt(a)
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(220, 36)
		bb.AlwaysOnTop = true
		bb.Parent = p
		local t = text(bb, b, UDim2.new(), UDim2.fromScale(1, 1), Color3.fromHex(c), { stroke = true })
		TweenService:Create(bb, TweenInfo.new(1), { StudsOffset = Vector3.new(0, 3, 0) }):Play()
		TweenService:Create(t, TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.delay(1, function()
			p:Destroy()
		end)
	elseif kind == "hit" then
		-- impact star
		local size = b and 3.2 or 2
		for i = 0, 1 do
			local s = Instance.new("Part")
			s.Anchored = true
			s.CanCollide = false
			s.CanQuery = false
			s.CanTouch = false
			s.Material = Enum.Material.Neon
			s.Color = b and YELLOW or WHITE
			s.Size = Vector3.new(size, 0.35, 0.35)
			s.CFrame = CFrame.lookAt(a, cam.CFrame.Position) * CFrame.Angles(0, 0, math.pi / 4 + i * math.pi / 2)
			s.Parent = fxFolder
			TweenService:Create(s, TweenInfo.new(0.16), { Size = Vector3.new(size * 1.4, 0.05, 0.05), Transparency = 1 }):Play()
			task.delay(0.17, function()
				s:Destroy()
			end)
		end
	elseif kind == "banner" then
		bannerToken += 1
		local token = bannerToken
		bannerLbl.Text = a
		bannerLbl.TextColor3 = Color3.fromHex(c)
		bannerLbl.TextTransparency = 0
		bannerLbl.TextStrokeTransparency = 0
		bannerLbl.Visible = true
		task.delay(b, function()
			if token == bannerToken then
				local tw = TweenService:Create(bannerLbl, TweenInfo.new(0.4), { TextTransparency = 1, TextStrokeTransparency = 1 })
				tw:Play()
				tw.Completed:Wait()
				if token == bannerToken then
					bannerLbl.Visible = false
				end
			end
		end)
	elseif kind == "target" then
		targetModel = a
		targetUntil = os.clock() + 3
	end
end)

----------------------------------------------------------------------
-- CAMERA
----------------------------------------------------------------------
local playing = false
local sideCam = true
local camX = 40

RunService:BindToRenderStep("P67Camera", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if not playing then
		-- slow pan along the front of the station behind the menus
		cam.CameraType = Enum.CameraType.Scriptable
		local x = 60 + math.sin(os.clock() * 0.1) * 40
		cam.CFrame = CFrame.lookAt(Vector3.new(x, 16, 46), Vector3.new(x + 10, 9, -15))
		return
	end
	if not sideCam then
		return
	end
	local char = lp.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then
		return
	end
	cam.CameraType = Enum.CameraType.Scriptable
	cam.FieldOfView = 50
	local want = math.clamp(hrp.Position.X, 36, Config.STAGE_LEN - 36)
	camX += (want - camX) * math.min(1, dt * 6)
	cam.CFrame = CFrame.lookAt(Vector3.new(camX, 21, 49), Vector3.new(camX, 3, -2))
end)

----------------------------------------------------------------------
-- CONTROLS
----------------------------------------------------------------------
local function bindControls()
	local function act(name)
		return function(_, state)
			if state == Enum.UserInputState.Begin then
				Action:FireServer(name)
			end
			return Enum.ContextActionResult.Pass
		end
	end
	ContextActionService:BindAction("P67Punch", act("punch"), true, Enum.KeyCode.J, Enum.UserInputType.MouseButton1, Enum.KeyCode.ButtonX)
	ContextActionService:BindAction("P67Kick", act("kick"), true, Enum.KeyCode.K, Enum.UserInputType.MouseButton2, Enum.KeyCode.ButtonB)
	ContextActionService:BindAction("P67Special", act("special"), true, Enum.KeyCode.L, Enum.KeyCode.F, Enum.KeyCode.ButtonY)
	ContextActionService:SetTitle("P67Punch", "PUNCH")
	ContextActionService:SetTitle("P67Kick", "KICK")
	ContextActionService:SetTitle("P67Special", "SPECIAL")
	ContextActionService:SetPosition("P67Punch", UDim2.new(1, -200, 1, -90))
	ContextActionService:SetPosition("P67Kick", UDim2.new(1, -140, 1, -150))
	ContextActionService:SetPosition("P67Special", UDim2.new(1, -220, 1, -160))
	ContextActionService:BindAction("P67Camera", function(_, state)
		if state == Enum.UserInputState.Begin then
			sideCam = not sideCam
			if not sideCam then
				cam.CameraType = Enum.CameraType.Custom
				cam.FieldOfView = 70
				local hum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
				if hum then
					cam.CameraSubject = hum
				end
			end
		end
		return Enum.ContextActionResult.Pass
	end, false, Enum.KeyCode.C)
end

----------------------------------------------------------------------
-- HUD UPDATE
----------------------------------------------------------------------
RunService.RenderStepped:Connect(function()
	if not hud.Visible then
		return
	end
	local char = lp.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local frac = hum and math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1) or 0
	hpFill.Size = UDim2.fromScale(frac, 1)
	hpFill.BackgroundColor3 = frac < 0.3 and Color3.fromHex("ff3b2f") or YELLOW
	local ls = lp:FindFirstChild("leaderstats")
	if ls then
		scoreLbl.Text = string.format("%06d", ls.Score.Value)
		bustLbl.Text = "6-7s BUSTED: " .. ls.Busted.Value
	end
	local key = lp:GetAttribute("Officer")
	nameLbl.Text = key and Config.OFFICERS[key].title or "PC SUTTON"
	local round = State:GetAttribute("Round") or 1
	local zone = State:GetAttribute("Zone") or 0
	zoneLbl.Text = string.format("ROUND %d%s - ZONE %d/%d", round, round > 1 and " NIGHT SHIFT" or "", math.max(zone, 1), State:GetAttribute("ZoneCount") or 8)
	goLbl.Visible = State:GetAttribute("Phase") == "go" and (os.clock() % 0.8) < 0.5
	-- last goon you hit
	local th = targetModel and targetModel.Parent and targetModel:FindFirstChildOfClass("Humanoid")
	if th and os.clock() < targetUntil and targetModel ~= BossRef.Value then
		tgt.Visible = true
		tgtName.Text = th.DisplayName
		tgtFill.Size = UDim2.fromScale(math.clamp(th.Health / th.MaxHealth, 0, 1), 1)
	else
		tgt.Visible = false
	end
	local boss = BossRef.Value
	local bh = boss and boss.Parent and boss:FindFirstChildOfClass("Humanoid")
	bossBar.Visible = bh ~= nil
	if bh then
		bossFill.Size = UDim2.fromScale(math.clamp(bh.Health / bh.MaxHealth, 0, 1), 1)
	end
end)

----------------------------------------------------------------------
-- TITLE, STORY, SELECT
----------------------------------------------------------------------
local overlay = Instance.new("TextButton")
overlay.Text = ""
overlay.AutoButtonColor = false
overlay.Size = UDim2.fromScale(1, 1)
overlay.BackgroundColor3 = Color3.new(0, 0, 0)
overlay.BackgroundTransparency = 0.15
overlay.BorderSizePixel = 0
overlay.ZIndex = 10
overlay.Parent = gui

local stage = "title"
local advance -- set per stage

overlay.Activated:Connect(function()
	if advance then
		advance()
	end
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed or not advance then
		return
	end
	local t = input.UserInputType
	if t == Enum.UserInputType.Keyboard or t.Name:find("Gamepad") then
		if stage == "select" then
			return
		end
		advance()
	end
end)

local function clearOverlay()
	for _, ch in overlay:GetChildren() do
		ch:Destroy()
	end
end

local function z(o)
	o.ZIndex = 11
	for _, d in o:GetDescendants() do
		if d:IsA("GuiObject") then
			d.ZIndex = 11
		end
	end
	return o
end

local selectScreen

local function storyScreen()
	stage = "story"
	clearOverlay()
	overlay.BackgroundTransparency = 0
	local hl = {}
	for _, w in Config.STORY_HIGHLIGHT do
		hl[w] = true
	end
	local paras, plain = {}, {}
	for i, p in Config.STORY do
		table.insert(plain, p)
		if hl[p] then
			table.insert(paras, '<font color="#d4ef00">' .. p .. "</font>")
		else
			local words = {}
			for word in p:gmatch("%S+") do
				local bare = word:gsub("[%p]", "")
				if hl[bare] then
					table.insert(words, '<font color="#d4ef00">' .. word .. "</font>")
				else
					table.insert(words, word)
				end
			end
			table.insert(paras, table.concat(words, " "))
		end
	end
	local body = z(text(overlay, table.concat(paras, "\n\n"), UDim2.new(0.12, 0, 0.1, 0), UDim2.new(0.76, 0, 0.72, 0), WHITE, {
		rich = true,
		align = Enum.TextXAlignment.Left,
		valign = Enum.TextYAlignment.Top,
	}))
	maxSize(body, 30)
	body.LineHeight = 1.25
	local skip = z(text(overlay, "PRESS ANY BUTTON", UDim2.new(0.3, 0, 0.88, 0), UDim2.new(0.4, 0, 0.05, 0), YELLOW))
	local total = #table.concat(plain, "\n\n")
	local shown = 0
	body.MaxVisibleGraphemes = 0
	local conn
	conn = RunService.RenderStepped:Connect(function(dt)
		shown = math.min(total, shown + dt * 42)
		body.MaxVisibleGraphemes = math.floor(shown)
		skip.Visible = (os.clock() % 1) < 0.6
	end)
	advance = function()
		if shown < total then
			shown = total
		else
			conn:Disconnect()
			selectScreen()
		end
	end
end

local function pips(parent, label, n, y, color)
	z(text(parent, label, UDim2.new(0.08, 0, y, 0), UDim2.new(0.34, 0, 0.07, 0), WHITE, { align = Enum.TextXAlignment.Left }))
	for i = 1, 5 do
		local f = frame(parent, UDim2.new(0.44 + (i - 1) * 0.1, 0, y + 0.01, 0), UDim2.new(0.08, 0, 0.05, 0), i <= n and color or Color3.fromHex("333333"))
		f.ZIndex = 11
	end
end

local function begin(key)
	advance = nil
	Select:FireServer(key)
	overlay.Visible = false
	GuiService.SelectedObject = nil
	hud.Visible = true
	playing = true
	bindControls()
	if Config.MUSIC_ID ~= "" then
		local m = Instance.new("Sound")
		m.SoundId = Config.MUSIC_ID
		m.Looped = true
		m.Volume = 0.35
		m.Parent = SoundService
		m:Play()
	end
end

selectScreen = function()
	stage = "select"
	clearOverlay()
	overlay.BackgroundTransparency = 0.25
	z(text(overlay, "SELECT YOUR OFFICER", UDim2.new(0.2, 0, 0.06, 0), UDim2.new(0.6, 0, 0.08, 0), YELLOW, { stroke = true }))
	local first
	for i, key in Config.OFFICER_ORDER do
		local o = Config.OFFICERS[key]
		local card = Instance.new("TextButton")
		card.Text = ""
		card.AutoButtonColor = true
		card.Position = UDim2.new(i == 1 and 0.14 or 0.54, 0, 0.2, 0)
		card.Size = UDim2.new(0.32, 0, 0.6, 0)
		card.BackgroundColor3 = Color3.fromHex("10162a")
		card.BorderSizePixel = 0
		card.SelectionOrder = i
		local stroke = Instance.new("UIStroke")
		stroke.Color = i == 1 and YELLOW or CYAN
		stroke.Thickness = 3
		stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		stroke.Parent = card
		card.Parent = overlay
		text(card, o.title, UDim2.new(0.05, 0, 0.06, 0), UDim2.new(0.9, 0, 0.12, 0), YELLOW)
		text(card, o.blurb, UDim2.new(0.08, 0, 0.22, 0), UDim2.new(0.84, 0, 0.14, 0), WHITE)
		text(card, o.hat == "helmet" and "CUSTODIAN HELMET" or "BOWLER HAT", UDim2.new(0.08, 0, 0.4, 0), UDim2.new(0.84, 0, 0.07, 0), Color3.fromHex("9aa6c8"))
		pips(card, "POWER", o.power, 0.56, Color3.fromHex("ff6a3d"))
		pips(card, "SPEED", o.speed, 0.68, CYAN)
		text(card, "PRESS " .. i, UDim2.new(0.2, 0, 0.84, 0), UDim2.new(0.6, 0, 0.08, 0), Color3.fromHex("777777"))
		z(card)
		card.Activated:Connect(function()
			begin(key)
		end)
		first = first or card
	end
	z(text(overlay, "1 OR 2 TO CHOOSE  /  CLICK OR TAP A CARD  /  GAMEPAD: A", UDim2.new(0.15, 0, 0.86, 0), UDim2.new(0.7, 0, 0.04, 0), Color3.fromHex("aaaaaa")))
	if UserInputService.GamepadEnabled then
		GuiService.SelectedObject = first
	end
	advance = function() end
	local conn
	conn = UserInputService.InputBegan:Connect(function(input)
		if stage ~= "select" or not overlay.Visible then
			conn:Disconnect()
			return
		end
		if input.KeyCode == Enum.KeyCode.One or input.KeyCode == Enum.KeyCode.KeypadOne then
			conn:Disconnect()
			begin("Sutton")
		elseif input.KeyCode == Enum.KeyCode.Two or input.KeyCode == Enum.KeyCode.KeypadTwo then
			conn:Disconnect()
			begin("Shearer")
		elseif input.KeyCode == Enum.KeyCode.ButtonA and not GuiService.SelectedObject then
			GuiService.SelectedObject = first
		end
	end)
end

local function titleScreen()
	stage = "title"
	clearOverlay()
	overlay.BackgroundTransparency = 0.35
	z(text(overlay, "ASSAULT ON", UDim2.new(0.25, 0, 0.14, 0), UDim2.new(0.5, 0, 0.09, 0), WHITE, { stroke = true }))
	z(text(overlay, "PRECINCT", UDim2.new(0.15, 0, 0.24, 0), UDim2.new(0.7, 0, 0.17, 0), YELLOW, { stroke = true }))
	local num = z(text(overlay, "6-7", UDim2.new(0.3, 0, 0.42, 0), UDim2.new(0.4, 0, 0.22, 0), PINK, { stroke = true }))
	num.TextStrokeColor3 = CYAN
	z(text(overlay, "A 16-BIT STYLE BEAT 'EM UP  -  ROBLOX EDITION", UDim2.new(0.2, 0, 0.68, 0), UDim2.new(0.6, 0, 0.04, 0), Color3.fromHex("aaaaaa")))
	local press = z(text(overlay, "PRESS ANY BUTTON", UDim2.new(0.3, 0, 0.8, 0), UDim2.new(0.4, 0, 0.06, 0), YELLOW))
	local conn = RunService.RenderStepped:Connect(function()
		press.Visible = (os.clock() % 1) < 0.6
	end)
	advance = function()
		conn:Disconnect()
		storyScreen()
	end
end

titleScreen()

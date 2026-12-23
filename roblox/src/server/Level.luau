-- Builds the precinct: outside, reception, CID and the custody suite,
-- plus the breakable props, pickups and police-tape gates.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local Config = require(ReplicatedStorage:WaitForChild("Precinct67"):WaitForChild("Config"))

local Level = {}

local BACK = Config.BACK_Z
local WALL_FACE = BACK + 1 -- front face of the back wall
local LEN = Config.STAGE_LEN

local function c(h)
	return Color3.fromHex(h)
end

local root -- Folder all static geometry goes in

local function block(name, size, pos, color, material, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = typeof(pos) == "CFrame" and pos or CFrame.new(pos)
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = root
	return p
end

-- Box from x0..x1, y0..y1, z0..z1.
local function box(name, x0, x1, y0, y1, z0, z1, color, material, props)
	return block(name, Vector3.new(x1 - x0, y1 - y0, z1 - z0), Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), color, material, props)
end

----------------------------------------------------------------------
-- 2D sign helpers (SurfaceGui on the camera-facing side of a thin part)
----------------------------------------------------------------------
local function panel(name, x, y, w, h, bg, zOff)
	local p = block(name, Vector3.new(w, h, 0.12), Vector3.new(x, y, WALL_FACE + 0.06 + (zOff or 0)), bg or c("ffffff"))
	p.CanCollide = false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back -- +Z, towards the camera
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30
	g.LightInfluence = 0.6
	g.Parent = p
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BackgroundColor3 = bg or c("ffffff")
	f.BorderSizePixel = 0
	f.Parent = g
	return f, p
end

local function F(parent, x, y, w, h, color, opts)
	local f = Instance.new("Frame")
	f.Position = UDim2.fromScale(x, y)
	f.Size = UDim2.fromScale(w, h)
	f.BackgroundColor3 = color
	f.BorderSizePixel = 0
	if opts then
		if opts.corner then
			local u = Instance.new("UICorner")
			u.CornerRadius = UDim.new(opts.corner, 0)
			u.Parent = f
		end
		if opts.rot then
			f.Rotation = opts.rot
		end
		if opts.anchor then
			f.AnchorPoint = opts.anchor
		end
		if opts.z then
			f.ZIndex = opts.z
		end
	end
	f.Parent = parent
	return f
end

local function L(parent, text, x, y, w, h, color, opts)
	opts = opts or {}
	local t = Instance.new("TextLabel")
	t.Position = UDim2.fromScale(x, y)
	t.Size = UDim2.fromScale(w, h)
	t.BackgroundTransparency = opts.bg and 0 or 1
	if opts.bg then
		t.BackgroundColor3 = opts.bg
	end
	t.BorderSizePixel = 0
	t.Text = text
	t.RichText = opts.rich or false
	t.TextColor3 = color
	t.TextScaled = true
	t.Font = opts.font or Enum.Font.Arcade
	t.TextXAlignment = opts.align or Enum.TextXAlignment.Center
	t.ZIndex = opts.z or 2
	if opts.rot then
		t.Rotation = opts.rot
	end
	t.Parent = parent
	return t
end

local function lamp(x, y, z, color, range)
	local p = block("Lamp", Vector3.new(2, 0.35, 0.8), Vector3.new(x, y, z), color or c("fff4d6"), Enum.Material.Neon)
	p.CanCollide = false
	local l = Instance.new("PointLight")
	l.Range = range or 26
	l.Brightness = 1.3
	l.Color = color or c("fff1cf")
	l.Shadows = false
	l.Parent = p
	return p
end

-- vertical cylinder centred at pos
local function post(name, pos, dia, height, color, material)
	local p = block(name, Vector3.new(height, dia, dia), CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

----------------------------------------------------------------------
-- SHELL: floors, walls, pillars
----------------------------------------------------------------------
local function shell()
	local styles = {
		OUTSIDE = { floor = c("8d8d88"), fmat = Enum.Material.Concrete, wall = c("7a3b2e"), wmat = Enum.Material.Brick, dado = nil, height = 30 },
		RECEPTION = { floor = c("b9b1a3"), fmat = Enum.Material.Marble, wall = c("e8dcc4"), dado = c("5c6f86"), height = 18 },
		CID = { floor = c("4f5a66"), fmat = Enum.Material.Fabric, wall = c("c9d3da"), dado = c("6b7c8c"), height = 18 },
		CUSTODY = { floor = c("8c8f86"), fmat = Enum.Material.Concrete, wall = c("e8e2c8"), dado = c("7fa58c"), height = 18 },
	}
	for _, s in Config.SECTIONS do
		local st = styles[s.name]
		box("Floor", s.from, s.to, -1, 0, BACK - 1, 34, st.floor, st.fmat)
		box("BackWall", s.from, s.to, 0, st.height, BACK - 1, BACK + 1, st.wall, st.wmat or Enum.Material.SmoothPlastic)
		if st.dado then
			box("Dado", s.from, s.to, 0, 5, BACK + 1, BACK + 1.1, st.dado, s.name == "CUSTODY" and Enum.Material.Slate or Enum.Material.SmoothPlastic)
			box("Rail", s.from, s.to, 5, 5.3, BACK + 1, BACK + 1.25, c("3c3c3c"))
			-- low front wall, like a cutaway stage set
			box("FrontWall", s.from, s.to, 0, 1.2, 21, 22, st.wall)
			for x = s.from + 12, s.to - 6, 24 do
				lamp(x, 16.5, BACK + 1.5)
			end
		end
	end
	-- road out front of the station
	box("Road", 0, 150, -0.9, 0.05, 22, 40, c("3a3a3e"), Enum.Material.Asphalt)
	box("Kerb", 0, 150, 0, 0.4, 21, 22, c("b3b3ad"), Enum.Material.Concrete)
	for x = 2, 148, 6 do
		box("RoadLine", x, x + 3, 0.05, 0.08, 29.8, 30.2, c("f2f2f2"))
	end
	for _, z in { 22.6, 23.1 } do
		box("YellowLine", 0, 150, 0.05, 0.08, z, z + 0.25, c("e8c21a"))
	end
	-- dividing pillars and doorway signs between areas
	for _, s in Config.SECTIONS do
		if s.from > 0 then
			box("Pillar", s.from - 1.5, s.from + 1.5, 0, 18, BACK, Config.PLAY_BACK_Z - 1, c("d7d0c0"))
			local f = panel("AreaSign", s.from + 9, 15.2, 13, 1.8, c("1b2340"))
			L(f, s.name == "CUSTODY" and "CUSTODY SUITE" or s.name == "CID" and "C.I.D." or s.name, 0.04, 0.12, 0.92, 0.76, c("ffffff"))
		end
	end
	-- end walls and invisible boundaries
	box("EndWall", LEN, LEN + 2, 0, 18, BACK - 1, 22, c("e8e2c8"))
	local exit = block("FireExitSign", Vector3.new(0.12, 1.4, 4), Vector3.new(LEN - 0.07, 12, 0), c("1a8a3a"))
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Left
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30
	g.Parent = exit
	L(g, "FIRE EXIT", 0, 0.1, 1, 0.8, c("ffffff"))
	box("ExitDoor", LEN - 0.1, LEN, 0, 9, -3, 3, c("4d6b57"))
	for _, b in {
		{ -2, 0, 0, 40, BACK - 1, 40 },
		{ 0, LEN, 0, 40, 21, 22.5 },
		{ 0, LEN, 0, 40, BACK - 1, Config.PLAY_BACK_Z - 0.5 },
	} do
		local p = box("Boundary", b[1], b[2], b[3], b[4], b[5], b[6], c("ffffff"))
		p.Transparency = 1
		p.CanQuery = false
	end
end

----------------------------------------------------------------------
-- OUTSIDE: facade, blue lamp and the patrol car
----------------------------------------------------------------------
local function policeCar(x, z)
	local white = c("f4f4f4")
	local y0 = 1.0
	local body = box("CarBody", x - 8, x + 8, y0, y0 + 2.6, z - 3.1, z + 3.1, white)
	box("CarBonnet", x + 4.5, x + 8.2, y0 + 1.6, y0 + 2.7, z - 3, z + 3, white)
	box("CarCabin", x - 5, x + 3.6, y0 + 2.6, y0 + 4.8, z - 2.8, z + 2.8, white)
	-- windows
	box("CarWindowF", x - 0.4, x + 3.2, y0 + 2.9, y0 + 4.5, z + 2.8, z + 2.86, c("1d2a3a"), Enum.Material.Glass)
	box("CarWindowR", x - 4.6, x - 0.9, y0 + 2.9, y0 + 4.5, z + 2.8, z + 2.86, c("1d2a3a"), Enum.Material.Glass)
	box("Windscreen", x + 3.6, x + 3.7, y0 + 2.8, y0 + 4.6, z - 2.6, z + 2.6, c("1d2a3a"), Enum.Material.Glass)
	-- Battenburg livery and POLICE lettering on the visible side
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30
	g.Parent = body
	local cols, rows = 12, 2
	for r = 0, rows - 1 do
		for i = 0, cols - 1 do
			local yellow = (i + r) % 2 == 0
			F(g, i / cols, 0.33 + r * 0.33, 1 / cols + 0.002, 0.34, yellow and Config.YELLOW or c("1f3fbf"))
		end
	end
	L(g, "POLICE", 0.3, 0.02, 0.4, 0.3, c("1f3fbf"))
	-- light bar
	box("LightBarBase", x - 2.2, x + 1.2, y0 + 4.8, y0 + 5.1, z - 1, z + 1, c("222222"))
	local lights = {
		box("LightL", x - 2.1, x - 0.5, y0 + 5.1, y0 + 5.6, z - 0.9, z + 0.9, c("1f5fff"), Enum.Material.Neon),
		box("LightR", x - 0.4, x + 1.1, y0 + 5.1, y0 + 5.6, z - 0.9, z + 0.9, c("1f5fff"), Enum.Material.Neon),
	}
	for _, l in lights do
		local pl = Instance.new("PointLight")
		pl.Color = c("3f6fff")
		pl.Range = 16
		pl.Brightness = 2
		pl.Parent = l
	end
	-- head and tail lights
	box("Headlight", x + 8, x + 8.1, y0 + 1.4, y0 + 2.1, z + 1.6, z + 2.7, c("fff6c8"), Enum.Material.Neon)
	box("Taillight", x - 8.1, x - 8, y0 + 1.4, y0 + 2.1, z + 1.6, z + 2.7, c("d11a1a"), Enum.Material.Neon)
	box("Bumper", x - 8.3, x + 8.3, y0 - 0.1, y0 + 0.5, z - 3.2, z + 3.2, c("2a2a2a"))
	for _, wx in { x - 5, x + 5 } do
		for _, wz in { z - 2.9, z + 2.9 } do
			local w = block("Wheel", Vector3.new(0.9, 2.3, 2.3), CFrame.new(wx, 1.15, wz) * CFrame.Angles(0, math.pi / 2, 0), c("151515"))
			w.Shape = Enum.PartType.Cylinder
			if wz > z then
				local h = block("Hubcap", Vector3.new(0.2, 1.2, 1.2), CFrame.new(wx, 1.15, wz + 0.4) * CFrame.Angles(0, math.pi / 2, 0), c("c8c8c8"), Enum.Material.Metal)
				h.Shape = Enum.PartType.Cylinder
			end
		end
	end
	-- the blues flash forever
	task.spawn(function()
		local on = false
		while lights[1].Parent do
			on = not on
			lights[1].Color = on and c("1f5fff") or c("0a1440")
			lights[2].Color = on and c("0a1440") or c("1f5fff")
			lights[1].PointLight.Enabled = on
			lights[2].PointLight.Enabled = not on
			task.wait(0.35)
		end
	end)
end

local function outside()
	-- windows
	for _, wx in { 14, 62, 88 } do
		box("WindowFrame", wx - 4.5, wx + 4.5, 8.5, 15.5, WALL_FACE, WALL_FACE + 0.2, c("e9e4d8"))
		box("Window", wx - 4, wx + 4, 9, 15, WALL_FACE + 0.2, WALL_FACE + 0.25, c("ffd98a"), Enum.Material.Neon, { Transparency = 0.35 })
		box("Mullion", wx - 0.15, wx + 0.15, 9, 15, WALL_FACE + 0.25, WALL_FACE + 0.3, c("e9e4d8"))
		box("Sill", wx - 5, wx + 5, 8.2, 8.6, WALL_FACE, WALL_FACE + 0.6, c("d9d2c2"))
	end
	-- upper storey windows
	for wx = 10, 140, 22 do
		box("UpperWindow", wx - 4, wx + 4, 19, 25, WALL_FACE, WALL_FACE + 0.2, c("2b3a52"), Enum.Material.Glass)
	end
	-- entrance
	box("Porch", 112, 136, 0, 0.6, WALL_FACE, WALL_FACE + 4, c("b3b3ad"), Enum.Material.Concrete)
	box("DoorFrame", 115, 133, 0.6, 12, WALL_FACE, WALL_FACE + 0.3, c("1b2340"))
	box("DoorL", 116, 123.9, 0.6, 11, WALL_FACE + 0.3, WALL_FACE + 0.4, c("9cc4e4"), Enum.Material.Glass, { Transparency = 0.25 })
	box("DoorR", 124.1, 132, 0.6, 11, WALL_FACE + 0.3, WALL_FACE + 0.4, c("9cc4e4"), Enum.Material.Glass, { Transparency = 0.25 })
	local f = panel("PoliceSign", 124, 14, 18, 2.6, c("1b2340"), 0.1)
	L(f, "POLICE", 0.05, 0.1, 0.9, 0.8, c("ffffff"))
	local name = panel("StationName", 75, 27, 60, 3, c("7a3b2e"), 0)
	name.BackgroundTransparency = 1
	L(name, "PRECINCT 6-7 POLICE STATION", 0, 0, 1, 1, c("f2ede0"))
	-- the blue lamp
	box("LampBracket", 108.6, 109.4, 13, 13.4, WALL_FACE, WALL_FACE + 1.6, c("222222"))
	local blue = box("BlueLamp", 107.8, 110.2, 13.4, 16.2, WALL_FACE + 0.6, WALL_FACE + 2.4, c("2a62ff"), Enum.Material.Neon)
	local bl = Instance.new("PointLight")
	bl.Color = c("3f6fff")
	bl.Range = 18
	bl.Parent = blue
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30
	g.Parent = blue
	L(g, "POLICE", 0, 0.3, 1, 0.4, c("ffffff"))
	-- street lamp
	post("LampPost", Vector3.new(100, 8, BACK + 3), 0.5, 16, c("2a2a2a"), Enum.Material.Metal)
	box("LampArm", 100, 103, 15.8, 16.2, BACK + 2.8, BACK + 3.2, c("2a2a2a"))
	lamp(103, 15.6, BACK + 3, c("ffcf7a"), 40)
	policeCar(38, BACK + 4.6)
	-- a bollard or two
	for _, bx in { 140, 146 } do
		post("Bollard", Vector3.new(bx, 1.3, 19), 0.9, 2.6, c("1a1a1a"))
	end
end

----------------------------------------------------------------------
-- RECEPTION
----------------------------------------------------------------------
local function clock(x, y, size, hour, minute)
	local f, p = panel("Clock", x, y, size, size, c("ffffff"))
	f.BackgroundTransparency = 1
	p.Transparency = 1
	F(f, 0, 0, 1, 1, c("222222"), { corner = 0.5 })
	F(f, 0.06, 0.06, 0.88, 0.88, c("fbfbf4"), { corner = 0.5 })
	for i = 0, 11 do
		local holder = F(f, 0.5, 0.5, 0.04, 0.8, c("000000"), { anchor = Vector2.new(0.5, 0.5), rot = i * 30 })
		holder.BackgroundTransparency = 1
		F(holder, 0, 0, 1, 0.1, c("333333"))
	end
	local function hand(deg, len, w)
		local holder = F(f, 0.5, 0.5, w, len * 2, c("000000"), { anchor = Vector2.new(0.5, 0.5), rot = deg, z = 3 })
		holder.BackgroundTransparency = 1
		F(holder, 0, 0, 1, 0.5, c("111111"), { z = 3 })
	end
	hand((hour % 12 + minute / 60) * 30, 0.24, 0.05)
	hand(minute * 6, 0.36, 0.03)
	F(f, 0.46, 0.46, 0.08, 0.08, c("b3261e"), { corner = 0.5, z = 4 })
end

local function chair(x, z, color)
	box("ChairLeg", x - 0.7, x + 0.7, 0, 1.6, z - 0.7, z + 0.7, c("2a2a2a"), Enum.Material.Metal)
	box("ChairSeat", x - 1, x + 1, 1.6, 1.95, z - 1, z + 1, color)
	box("ChairBack", x - 1, x + 1, 1.95, 4, z - 1.15, z - 0.85, color)
end

local function sixSevenFigure(parent, x, y, s, color)
	-- the 6-7 silhouette: palms up, forearms out
	F(parent, x + 0.35 * s, y, 0.3 * s, 0.22 * s, color, { corner = 0.5 })
	F(parent, x + 0.3 * s, y + 0.24 * s, 0.4 * s, 0.42 * s, color)
	F(parent, x + 0.05 * s, y + 0.26 * s, 0.26 * s, 0.07 * s, color, { rot = 25 })
	F(parent, x + 0.69 * s, y + 0.34 * s, 0.26 * s, 0.07 * s, color, { rot = -25 })
	F(parent, x + 0.32 * s, y + 0.66 * s, 0.14 * s, 0.32 * s, color)
	F(parent, x + 0.54 * s, y + 0.66 * s, 0.14 * s, 0.32 * s, color)
end

local function reception()
	-- front desk
	box("Desk", 172, 212, 0, 4, BACK + 1, BACK + 6, c("7a5636"), Enum.Material.Wood)
	box("DeskTop", 171.5, 212.5, 4, 4.3, BACK + 1, BACK + 6.4, c("cdbf9e"))
	box("Screen", 172, 212, 4.3, 7.5, BACK + 5.6, BACK + 5.8, c("cfe8ff"), Enum.Material.Glass, { Transparency = 0.6 })
	box("Monitor", 180, 183, 4.3, 6.3, BACK + 2, BACK + 2.3, c("1a1a1a"))
	box("Monitor2", 200, 203, 4.3, 6.3, BACK + 2, BACK + 2.3, c("1a1a1a"))
	local bell = block("Bell", Vector3.new(0.5, 0.6, 0.6), Vector3.new(192, 4.55, BACK + 6), c("c9a227"), Enum.Material.Metal)
	bell.Shape = Enum.PartType.Ball
	local f = panel("Enquiries", 192, 11.5, 16, 2.4, c("1b2340"))
	L(f, "ENQUIRIES", 0.05, 0.12, 0.9, 0.76, c("ffffff"))
	-- opening hours plaque
	f = panel("OpeningHours", 221, 11.5, 8, 3.6, c("f4f4f0"))
	F(f, 0, 0, 1, 0.08, c("1b2340"))
	L(f, "OPENING HOURS", 0.06, 0.16, 0.88, 0.28, c("1b2340"))
	L(f, "6AM - 7PM", 0.06, 0.5, 0.88, 0.38, c("111111"))
	-- waiting chairs
	for x = 230, 246, 2.4 do
		chair(x, BACK + 3, c("2f5fa8"))
	end
	-- OLD BILL BITEZ flyer
	f = panel("OldBillBitez", 257, 8.5, 5.2, 6.4, c("fff6d8"))
	F(f, 0, 0, 1, 0.2, c("b3261e"))
	L(f, "OLD BILL BITEZ", 0.04, 0.03, 0.92, 0.14, c("ffffff"))
	-- a sandwich
	F(f, 0.22, 0.25, 0.56, 0.06, c("d9a35a"), { corner = 0.4 })
	F(f, 0.2, 0.31, 0.6, 0.04, c("4fae3a"))
	F(f, 0.22, 0.35, 0.56, 0.04, c("d63a2a"))
	F(f, 0.22, 0.39, 0.56, 0.06, c("d9a35a"), { corner = 0.4 })
	L(f, "CHEESE  £6", 0.06, 0.5, 0.88, 0.13, c("111111"), { font = Enum.Font.Arcade })
	L(f, "BLT  £7", 0.06, 0.65, 0.88, 0.13, c("111111"))
	L(f, "FRESH DAILY", 0.1, 0.83, 0.8, 0.1, c("b3261e"))
	-- 6-7 WANTED poster
	f = panel("WantedSilhouette", 271, 8.5, 5, 6.4, c("efe2c0"))
	L(f, "WANTED", 0.05, 0.04, 0.9, 0.16, c("b3261e"))
	sixSevenFigure(f, 0.2, 0.24, 0.6, c("1a1a1a"))
	L(f, "REWARD: £67", 0.06, 0.86, 0.88, 0.1, c("1a1a1a"))
	-- clock stuck at 6:07
	clock(287, 13, 2.6, 6, 7)
	-- pot plant
	box("Pot", 304, 306.4, 0, 2.2, BACK + 1.5, BACK + 3.9, c("a0522d"))
	local leaves = block("Plant", Vector3.new(3.2, 3.2, 3.2), Vector3.new(305.2, 3.8, BACK + 2.7), c("3f8a3a"), Enum.Material.Grass)
	leaves.Shape = Enum.PartType.Ball
	-- noticeboard
	f = panel("Notice", 236, 10.5, 10, 4, c("b58a5a"))
	L(f, "CRIMESTOPPERS", 0.05, 0.05, 0.9, 0.2, c("ffffff"), { bg = c("1b2340") })
	F(f, 0.08, 0.34, 0.24, 0.56, c("ffffff"), { rot = -4 })
	F(f, 0.38, 0.32, 0.24, 0.56, c("ffe680"), { rot = 3 })
	F(f, 0.68, 0.34, 0.24, 0.56, c("ffffff"), { rot = -2 })
	L(f, "LOST DOG", 0.09, 0.4, 0.22, 0.12, c("222222"))
	L(f, "6-7 IS NOT A PERSONALITY", 0.39, 0.4, 0.22, 0.4, c("222222"))
	L(f, "BIKE MARKING SAT", 0.69, 0.4, 0.22, 0.3, c("222222"))
end

----------------------------------------------------------------------
-- CID
----------------------------------------------------------------------
local function blinds(x, y, w, h)
	local f = panel("Blinds", x, y, w, h, c("10203a"))
	for i = 0, 9 do
		F(f, 0, i / 10, 1, 0.07, c("e4e6e2"))
	end
	F(f, 0, 0, 0.03, 1, c("cfd3cc"))
	F(f, 0.97, 0, 0.03, 1, c("cfd3cc"))
end

local function desk(x)
	local z0, z1 = BACK + 1.2, BACK + 5.4
	box("DeskTop", x - 4.5, x + 4.5, 2.9, 3.2, z0, z1, c("b08a5c"), Enum.Material.Wood)
	box("DeskPedestal", x + 1.8, x + 4.3, 0, 2.9, z0, z1, c("8a8f96"))
	box("DeskLeg", x - 4.3, x - 3.9, 0, 2.9, z0, z1, c("8a8f96"))
	box("Monitor", x - 2.3, x + 0.7, 3.9, 5.8, z0 + 0.8, z0 + 1, c("1a1a1a"))
	box("MonitorStand", x - 1, x - 0.6, 3.2, 3.9, z0 + 0.6, z0 + 1.1, c("333333"))
	box("ScreenGlow", x - 2.1, x + 0.5, 4.05, 5.65, z0 + 1, z0 + 1.02, c("4a7ab8"), Enum.Material.Neon)
	box("Keyboard", x - 2, x + 0.4, 3.2, 3.35, z0 + 2.1, z0 + 2.9, c("2a2a2a"))
	box("Papers", x + 1.5, x + 3.6, 3.2, 3.8, z0 + 0.6, z0 + 2.2, c("f4f4ee"))
	post("Mug", Vector3.new(x + 3.2, 3.6, z0 + 3), 0.5, 0.8, c("ffffff"))
	-- office chair
	box("ChairBase", x - 1.4, x + 0.2, 0, 1.6, z1 + 0.6, z1 + 2.2, c("222222"))
	box("ChairSeat", x - 1.7, x + 0.5, 1.6, 2, z1 + 0.4, z1 + 2.4, c("262c36"))
	box("ChairBack", x - 1.7, x + 0.5, 2, 4.4, z1 + 2.2, z1 + 2.5, c("262c36"))
end

local function cid()
	blinds(332, 10, 10, 6)
	blinds(375, 10, 10, 6)
	for _, x in { 340, 362, 392, 418 } do
		desk(x)
	end
	-- charity appeal
	local f = panel("CharityAppeal", 354, 9.5, 4.4, 6, c("ffffff"))
	L(f, "CHARITY APPEAL", 0.05, 0.03, 0.9, 0.11, c("1b2340"))
	F(f, 0.12, 0.17, 0.16, 0.6, c("dddddd"), { corner = 0.5 })
	F(f, 0.15, 0.68, 0.1, 0.07, c("d11a1a"))
	F(f, 0.1, 0.72, 0.2, 0.08, c("d11a1a"), { corner = 0.5 })
	for i = 1, 4 do
		F(f, 0.29, 0.17 + i * 0.11, 0.06, 0.012, c("888888"))
	end
	L(f, "TARGET", 0.38, 0.2, 0.58, 0.09, c("444444"))
	L(f, "£67,000", 0.38, 0.3, 0.58, 0.13, c("b3261e"))
	L(f, "RAISED", 0.38, 0.5, 0.58, 0.09, c("444444"))
	L(f, "£6,700", 0.38, 0.6, 0.58, 0.13, c("1f3fbf"))
	L(f, "PLEASE GIVE GENEROUSLY", 0.05, 0.85, 0.9, 0.1, c("1b2340"))
	-- incident board
	f = panel("IncidentBoard", 404, 9.5, 13, 6.5, c("f4f4f0"))
	F(f, 0, 0, 1, 0.16, c("b3261e"))
	L(f, "OP SIX SEVEN", 0.1, 0.02, 0.8, 0.12, c("ffffff"))
	local spots = { { 0.06, 0.26 }, { 0.38, 0.22 }, { 0.72, 0.28 }, { 0.2, 0.6 }, { 0.58, 0.62 } }
	-- red string between the photos
	for i = 1, #spots - 1 do
		local a, b = spots[i], spots[i + 1]
		local ax, ay, bx, by = a[1] + 0.1, a[2] + 0.12, b[1] + 0.1, b[2] + 0.12
		local dx, dy = (bx - ax) * 13, (by - ay) * 6.5
		local len = math.sqrt(dx * dx + dy * dy) / 13
		F(f, (ax + bx) / 2, (ay + by) / 2, len, 0.012, c("d11a1a"), { anchor = Vector2.new(0.5, 0.5), rot = math.deg(math.atan2(dy, dx)), z = 3 })
	end
	for i, sp in spots do
		local ph = F(f, sp[1], sp[2], 0.2, 0.26, c("d8d2c4"), { rot = (i % 2 == 0) and 3 or -3, z = 2 })
		sixSevenFigure(ph, 0.15, 0.1, 0.7, c("3a3a3a"))
		F(f, sp[1] + 0.09, sp[2] - 0.01, 0.02, 0.04, c("d11a1a"), { corner = 0.5, z = 4 })
	end
	L(f, "WHO?", 0.42, 0.56, 0.12, 0.12, c("b3261e"), { z = 4 })
	L(f, "6 OR 7??", 0.8, 0.66, 0.18, 0.12, c("111111"), { bg = c("ffe680"), z = 4 })
	-- days since last 6-7
	f = panel("DaysSince", 428, 12.5, 5.4, 3.4, c("1a7a3a"))
	L(f, "DAYS SINCE", 0.05, 0.05, 0.9, 0.18, c("ffffff"))
	L(f, "LAST 6-7", 0.05, 0.24, 0.9, 0.18, c("ffffff"))
	F(f, 0.3, 0.48, 0.4, 0.46, c("ffffff"))
	L(f, "0", 0.3, 0.48, 0.4, 0.46, c("d11a1a"))
	-- tea station
	box("TeaCounter", 449, 461, 0, 3.6, BACK + 1, BACK + 4.5, c("dcdcd4"))
	box("TeaTop", 448.8, 461.2, 3.6, 3.9, BACK + 1, BACK + 4.7, c("5a5a5a"))
	post("Kettle", Vector3.new(451.5, 4.7, BACK + 2.5), 1.2, 1.6, c("f4f4f4"))
	for i = 0, 3 do
		post("Mug", Vector3.new(454 + i * 1.1, 4.3, BACK + 3.4), 0.6, 0.8, ({ c("ffffff"), c("d11a1a"), c("1f3fbf"), c("f6d10a") })[i + 1])
	end
	box("BiscuitTin", 458.6, 460.4, 3.9, 4.9, BACK + 1.8, BACK + 3.4, c("1f4fbf"), Enum.Material.Metal)
	f = panel("WashYourMug", 455, 8, 5, 1.8, c("ffffff"))
	L(f, "WASH YOUR MUG!", 0.04, 0.12, 0.92, 0.5, c("d11a1a"))
	L(f, "THIS MEANS YOU, DAVE", 0.1, 0.64, 0.8, 0.26, c("444444"))
	-- corkboard with sign-up sheets
	f = panel("Corkboard", 471, 10, 8.4, 5.2, c("b5895a"))
	local function sheet(x, title, col, names, rot)
		local s = F(f, x, 0.07, 0.42, 0.86, c("ffffff"), { rot = rot })
		F(s, 0, 0, 1, 0.16, col)
		L(s, title, 0.03, 0.02, 0.94, 0.12, c("ffffff"))
		for i, n in names do
			L(s, i .. ". " .. n, 0.08, 0.17 + (i - 1) * 0.11, 0.84, 0.09, c("222222"), { align = Enum.TextXAlignment.Left })
		end
		F(s, 0.46, -0.02, 0.08, 0.05, c("d11a1a"), { corner = 0.5, z = 3 })
	end
	sheet(0.05, "6-A-SIDE FOOTBALL", c("c8102e"), { "SUTTON", "GAZ", "DEV", "BIG MO", "STEVO", "" }, -2)
	sheet(0.53, "7-A-SIDE NETBALL", c("1a7a3a"), { "SHEARER", "PRIYA", "JO", "KELLY", "SAM", "", "" }, 2)
	-- filing cabinets
	for _, x in { 488, 491.2 } do
		box("Filing", x - 1.5, x + 1.5, 0, 6, BACK + 1, BACK + 4, c("8f969c"), Enum.Material.Metal)
		for y = 1.4, 5, 1.5 do
			box("Handle", x - 0.5, x + 0.5, y, y + 0.2, BACK + 4, BACK + 4.15, c("d0d0d0"))
		end
	end
	-- the lift
	box("LiftSurround", 500, 520, 0, 12, WALL_FACE, WALL_FACE + 0.3, c("9aa1a8"), Enum.Material.Metal)
	box("LiftDoorL", 502, 509.95, 0, 10.5, WALL_FACE + 0.3, WALL_FACE + 0.45, c("c6ccd2"), Enum.Material.Metal)
	box("LiftDoorR", 510.05, 518, 0, 10.5, WALL_FACE + 0.3, WALL_FACE + 0.45, c("c6ccd2"), Enum.Material.Metal)
	f = panel("FloorDisplay", 510, 13.2, 2.6, 1.6, c("111111"), 0.3)
	L(f, "6", 0.2, 0.08, 0.6, 0.84, c("ff3b2f"))
	box("CallButton", 521, 522, 5, 6.6, WALL_FACE, WALL_FACE + 0.2, c("9aa1a8"), Enum.Material.Metal)
	box("Button", 521.3, 521.7, 5.6, 6, WALL_FACE + 0.2, WALL_FACE + 0.3, c("ffcf3a"), Enum.Material.Neon)
	f = panel("MaxLoad", 524.5, 8, 3, 1.8, c("d9dde0"), 0.3)
	L(f, "MAX LOAD", 0.06, 0.08, 0.88, 0.38, c("222222"))
	L(f, "6.7 TONNES", 0.06, 0.52, 0.88, 0.38, c("b3261e"))
end

----------------------------------------------------------------------
-- CUSTODY SUITE
----------------------------------------------------------------------
local function cell(x0, x1, label)
	local zb = Config.PLAY_BACK_Z - 1.5
	box("CellWall", x0 - 0.6, x0, 0, 14, BACK + 1, zb, c("d9d3b8"))
	box("CellWall", x1, x1 + 0.6, 0, 14, BACK + 1, zb, c("d9d3b8"))
	box("CellBench", x0 + 1, x1 - 1, 0, 1.8, BACK + 1, BACK + 3.5, c("8a8a80"), Enum.Material.Concrete)
	box("BarTop", x0, x1, 11.5, 12, zb - 0.2, zb + 0.2, c("3a3f45"), Enum.Material.Metal)
	box("BarMid", x0, x1, 5.6, 6, zb - 0.2, zb + 0.2, c("3a3f45"), Enum.Material.Metal)
	for bx = x0 + 0.8, x1 - 0.4, 1.25 do
		post("Bar", Vector3.new(bx, 5.75, zb), 0.28, 11.5, c("4a5058"), Enum.Material.Metal)
	end
	local f, sign = panel("CellSign", (x0 + x1) / 2, 13.4, 3.2, 1.6, c("111111"), 0)
	sign.CFrame = CFrame.new((x0 + x1) / 2, 13.2, zb + 0.3)
	L(f, label, 0.1, 0.1, 0.8, 0.8, c("ffffff"))
end

local function sausagePoster(x, y)
	local f = panel("WantedSausage", x, y, 6.4, 8.6, c("efe2c0"), 0)
	L(f, "WANTED", 0.06, 0.03, 0.88, 0.12, c("b3261e"))
	-- mugshot
	local m = F(f, 0.12, 0.17, 0.76, 0.5, c("b9bdb4"))
	for i = 1, 4 do
		F(m, 0, i * 0.2, 1, 0.012, c("8f948a"))
	end
	F(m, 0.17, 0.12, 0.2, 0.86, c("e6ad62"), { corner = 0.5 })
	F(m, 0.63, 0.12, 0.2, 0.86, c("e6ad62"), { corner = 0.5 })
	F(m, 0.28, 0.04, 0.44, 0.96, c("c4513a"), { corner = 0.5 })
	F(m, 0.34, 0.36, 0.32, 0.34, c("f0c19a"), { corner = 0.5 })
	F(m, 0.41, 0.46, 0.05, 0.06, c("111111"))
	F(m, 0.54, 0.46, 0.05, 0.06, c("111111"))
	F(m, 0.44, 0.6, 0.12, 0.03, c("6b2a1e"))
	for i = 0, 3 do
		F(m, 0.36 + i * 0.07, 0.17 + (i % 2) * 0.05, 0.09, 0.035, c("ffd23a"), { rot = (i % 2 == 0) and 35 or -35, z = 2 })
	end
	L(f, "DESCRIPTION", 0.08, 0.72, 0.84, 0.09, c("2a2a2a"))
	L(f, 'HEIGHT: <font color="#b3261e">6\'7"</font>', 0.08, 0.84, 0.84, 0.1, c("2a2a2a"), { rich = true })
end

local function custody()
	box("CustodyDesk", 538, 558, 0, 5, BACK + 1, BACK + 6, c("6c7680"))
	box("CustodyTop", 537.6, 558.4, 5, 5.3, BACK + 1, BACK + 6.4, c("2a2f36"))
	box("Monitor", 545, 548, 5.3, 7.3, BACK + 2, BACK + 2.3, c("1a1a1a"))
	local f = panel("CustodySign", 548, 11.5, 14, 2.4, c("1b2340"))
	L(f, "CUSTODY", 0.05, 0.12, 0.9, 0.76, c("ffffff"))
	f = panel("Rights", 562, 9, 3.2, 4.4, c("ffffff"))
	L(f, "YOUR RIGHTS", 0.05, 0.04, 0.9, 0.14, c("1b2340"))
	for i = 1, 6 do
		F(f, 0.1, 0.22 + i * 0.1, 0.8, 0.03, c("999999"))
	end
	local cells = { { 566, 586, "C1" }, { 590, 610, "C2" }, { 614, 634, "C3" }, { 658, 678, "C4" }, { 682, 702, "C5" } }
	for _, cl in cells do
		cell(cl[1], cl[2], cl[3])
	end
	sausagePoster(646, 9)
	f = panel("NoSixSeven", 710, 9, 5, 3, c("ffffff"))
	F(f, 0.04, 0.06, 0.92, 0.88, c("ffffff"))
	L(f, "NO 6-7 IN", 0.06, 0.12, 0.88, 0.34, c("d11a1a"))
	L(f, "THE CELLS", 0.06, 0.52, 0.88, 0.34, c("d11a1a"))
end

----------------------------------------------------------------------
-- PUBLIC
----------------------------------------------------------------------
function Level.build()
	if workspace:FindFirstChild("Precinct") then
		workspace.Precinct:Destroy()
	end
	root = Instance.new("Folder")
	root.Name = "Precinct"
	root.Parent = workspace
	Lighting.ClockTime = 19.2
	Lighting.Brightness = 2
	Lighting.Ambient = Color3.fromRGB(105, 105, 118)
	Lighting.OutdoorAmbient = Color3.fromRGB(125, 120, 135)
	shell()
	outside()
	reception()
	cid()
	custody()
	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Start"
	spawn.Anchored = true
	spawn.Size = Vector3.new(6, 0.2, 6)
	spawn.CFrame = CFrame.new(14, 0.1, 6)
	spawn.Transparency = 1
	spawn.CanCollide = false
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = root
	return root
end

-- Police-tape gate across the corridor at x. Returns a setter.
function Level.buildGate(x)
	local wall = block("Gate", Vector3.new(1, 40, 50), Vector3.new(x, 20, 0), c("ffffff"))
	wall.Transparency = 1
	wall.CanQuery = false
	local tapes = {}
	for i, y in { 2.4, 4.6 } do
		local t = block("Tape", Vector3.new(0.05, 0.5, Config.FRONT_Z - Config.PLAY_BACK_Z + 1), Vector3.new(x, y, (Config.FRONT_Z + Config.PLAY_BACK_Z) / 2), c("f2f2f2"))
		t.CanCollide = false
		t.CanQuery = false
		for _, face in { Enum.NormalId.Left, Enum.NormalId.Right } do
			local g = Instance.new("SurfaceGui")
			g.Face = face
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 30
			g.Parent = t
			local f = F(g, 0, 0, 1, 1, c("1f3fbf"))
			L(f, string.rep("POLICE LINE  DO NOT CROSS   ", 3), 0, 0, 1, 1, c("ffffff"))
		end
		tapes[i] = t
	end
	local function set(locked)
		wall.CanCollide = locked
		for _, t in tapes do
			t.Transparency = locked and 0 or 1
			for _, g in t:GetChildren() do
				if g:IsA("SurfaceGui") then
					g.Enabled = locked
				end
			end
		end
	end
	set(false)
	return set
end

-- Breakable props. Returns the model; HP lives in an attribute.
function Level.buildProp(parent, kind, x, z)
	local m = Instance.new("Model")
	m.Name = kind
	local main
	if kind == "bin" then
		main = block("Bin", Vector3.new(3.2, 2.4, 2.4), CFrame.new(x, 1.6, z) * CFrame.Angles(0, 0, math.pi / 2), c("2f5a3a"))
		main.Shape = Enum.PartType.Cylinder
		local lid = block("Lid", Vector3.new(0.3, 2.6, 2.6), CFrame.new(x, 3.3, z) * CFrame.Angles(0, 0, math.pi / 2), c("24452d"))
		lid.Shape = Enum.PartType.Cylinder
		lid.Parent = m
	elseif kind == "box" then
		main = block("Box", Vector3.new(3, 2.6, 2.6), Vector3.new(x, 1.3, z), c("b48a55"), Enum.Material.Cardboard)
		local tape = block("BoxTape", Vector3.new(0.5, 2.62, 2.62), Vector3.new(x, 1.3, z), c("d9c49a"))
		tape.Parent = m
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Back
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 30
		g.Parent = main
		L(g, "EVIDENCE", 0.1, 0.35, 0.8, 0.3, c("b3261e"))
	else
		main = block("Cabinet", Vector3.new(2.6, 5, 2.4), Vector3.new(x, 2.5, z), c("8f969c"), Enum.Material.Metal)
		for y = 1, 4.5, 1.2 do
			local h = block("Handle", Vector3.new(0.9, 0.18, 0.12), Vector3.new(x, y, z + 1.25), c("d0d0d0"))
			h.Parent = m
		end
	end
	main.Parent = m
	m.PrimaryPart = main
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			p.CollisionGroup = "Props"
		end
	end
	m:SetAttribute("HP", kind == "cabinet" and 3 or 2)
	m.Parent = parent
	return m
end

function Level.buildPickup(parent, kind, pos)
	local m = Instance.new("Model")
	m.Name = "Pickup_" .. kind
	local core = block("Core", Vector3.new(2.4, 2.4, 2.4), pos, c("ffffff"))
	core.Transparency = 1
	core.CanCollide = false
	core.CanQuery = false
	core.Parent = m
	local function add(name, size, offset, color, shape, material)
		local p = block(name, size, CFrame.new(pos) * offset, color, material)
		if shape then
			p.Shape = shape
		end
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Parent = m
		return p
	end
	local up = CFrame.Angles(0, 0, math.pi / 2)
	if kind == "tea" then
		add("Mug", Vector3.new(1.3, 1.2, 1.2), up, c("ffffff"), Enum.PartType.Cylinder)
		add("Brew", Vector3.new(0.05, 1.05, 1.05), CFrame.new(0, 0.63, 0) * up, c("8a5a2b"), Enum.PartType.Cylinder)
		add("Handle", Vector3.new(0.2, 0.8, 0.5), CFrame.new(0.75, 0, 0), c("ffffff"))
	elseif kind == "barm" then
		local bun = add("Barm", Vector3.new(2, 1.3, 2), CFrame.new(), c("e0b070"))
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Parent = bun
		for i = 0, 4 do
			add("Chip", Vector3.new(0.25, 0.25, 1.1), CFrame.new(-0.6 + i * 0.3, 0, 0) * CFrame.Angles(0, (i - 2) * 0.3, 0), c("f2d34a"))
		end
	elseif kind == "vape" then
		add("Vape", Vector3.new(0.5, 1.6, 0.5), CFrame.new(), c("4a4aff"), nil, Enum.Material.Metal)
		add("Tip", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, 0.95, 0), c("ff3f8e"), nil, Enum.Material.Neon)
	else
		add("Phone", Vector3.new(1, 1.8, 0.18), CFrame.new(), c("111111"))
		add("Screen", Vector3.new(0.85, 1.55, 0.02), CFrame.new(0, 0, 0.1), c("3f8fff"), nil, Enum.Material.Neon)
	end
	for _, p in m:GetChildren() do
		if p ~= core and p:IsA("BasePart") then
			p.Anchored = false
			local w = Instance.new("WeldConstraint")
			w.Part0 = core
			w.Part1 = p
			w.Parent = p
		end
	end
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(140, 26)
	bb.StudsOffset = Vector3.new(0, 2.2, 0)
	bb.AlwaysOnTop = true
	bb.Parent = core
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = Config.PICKUPS[kind].label
	t.TextColor3 = Config.YELLOW
	t.TextStrokeTransparency = 0
	t.Font = Enum.Font.Arcade
	t.TextScaled = true
	t.Parent = bb
	m.PrimaryPart = core
	m.Parent = parent
	return m, core
end

return Level

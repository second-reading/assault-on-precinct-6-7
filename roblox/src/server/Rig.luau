-- Builds the goon rigs (classic blocky R6 bodies made from parts, so no
-- uploaded meshes are needed) and dresses players up as officers.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Precinct67"):WaitForChild("Config"))

local Rig = {}

local function hex(h)
	return Color3.fromHex(h)
end

local function part(parent, name, size, color, cf, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CFrame = cf
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	p.Parent = parent
	return p
end

-- A decorative piece welded to `to`, placed at to.CFrame * offset.
local function deco(to, name, size, color, offset, props)
	local p = part(to.Parent, name, size, color, to.CFrame * offset, props)
	p.CanCollide = false
	p.CanTouch = false
	p.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = to
	w.Part1 = p
	w.Parent = p
	return p
end

local function ellipsoid(p, scale)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	if scale then
		m.Scale = scale
	end
	m.Parent = p
	return p
end

local function motor(name, p0, p1, c0, c1)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = c0
	m.C1 = c1
	m.Parent = p0
	return m
end

local function surfaceText(p, face, text, color, bg, font)
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 1
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = bg and 0 or 1
	if bg then
		t.BackgroundColor3 = bg
	end
	t.BorderSizePixel = 0
	t.Text = text
	t.TextColor3 = color
	t.TextScaled = true
	t.Font = font or Enum.Font.Arcade
	t.Parent = g
	g.Parent = p
	return g
end

local function pick(rng, list)
	return list[rng:NextInteger(1, #list)]
end

local HALF = math.pi / 2

-- Standard R6 body built from parts with standard joint names, so the
-- Humanoid treats it like any other R6 character.
local function buildR6(name, colors)
	local model = Instance.new("Model")
	model.Name = name
	local base = CFrame.new(0, 3, 0)
	local hrp = part(model, "HumanoidRootPart", Vector3.new(2, 2, 1), colors.torso, base, {
		Transparency = 1,
		CanCollide = false,
	})
	local torso = part(model, "Torso", Vector3.new(2, 2, 1), colors.torso, base)
	local head = part(model, "Head", Vector3.new(2, 1, 1), colors.skin, base * CFrame.new(0, 1.5, 0))
	local hm = Instance.new("SpecialMesh")
	hm.MeshType = Enum.MeshType.Head
	hm.Scale = Vector3.new(1.25, 1.25, 1.25)
	hm.Parent = head
	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = "rbxasset://textures/face.png"
	face.Face = Enum.NormalId.Front
	face.Parent = head
	local ra = part(model, "Right Arm", Vector3.new(1, 2, 1), colors.arm, base * CFrame.new(1.5, 0, 0), { CanCollide = false })
	local la = part(model, "Left Arm", Vector3.new(1, 2, 1), colors.arm, base * CFrame.new(-1.5, 0, 0), { CanCollide = false })
	local rl = part(model, "Right Leg", Vector3.new(1, 2, 1), colors.leg, base * CFrame.new(0.5, -2, 0), { CanCollide = false })
	local ll = part(model, "Left Leg", Vector3.new(1, 2, 1), colors.leg, base * CFrame.new(-0.5, -2, 0), { CanCollide = false })

	local rootC = CFrame.new() * CFrame.Angles(-HALF, 0, math.pi)
	motor("RootJoint", hrp, torso, rootC, rootC)
	motor("Neck", torso, head, CFrame.new(0, 1, 0) * rootC, CFrame.new(0, -0.5, 0) * rootC)
	motor("Right Shoulder", torso, ra, CFrame.new(1, 0.5, 0) * CFrame.Angles(0, HALF, 0), CFrame.new(-0.5, 0.5, 0) * CFrame.Angles(0, HALF, 0))
	motor("Left Shoulder", torso, la, CFrame.new(-1, 0.5, 0) * CFrame.Angles(0, -HALF, 0), CFrame.new(0.5, 0.5, 0) * CFrame.Angles(0, -HALF, 0))
	motor("Right Hip", torso, rl, CFrame.new(1, -1, 0) * CFrame.Angles(0, HALF, 0), CFrame.new(0.5, 1, 0) * CFrame.Angles(0, HALF, 0))
	motor("Left Hip", torso, ll, CFrame.new(-1, -1, 0) * CFrame.Angles(0, -HALF, 0), CFrame.new(-0.5, 1, 0) * CFrame.Angles(0, -HALF, 0))

	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R6
	hum.HipHeight = 0
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Viewer
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.DisplayWhenDamaged
	hum.Parent = model

	model.PrimaryPart = hrp
	return model, { hrp = hrp, torso = torso, head = head, ra = ra, la = la, rl = rl, ll = ll, hum = hum }
end

local function dressHoodie(b, c, rng)
	-- hood round the back and top of the head
	deco(b.head, "Hood", Vector3.new(1.45, 1.45, 0.95), c.torso, CFrame.new(0, 0.12, 0.3))
	deco(b.torso, "Pocket", Vector3.new(1.3, 0.55, 0.1), c.torso:Lerp(Color3.new(0, 0, 0), 0.25), CFrame.new(0, -0.55, -0.52))
	for _, x in { -0.25, 0.25 } do
		deco(b.torso, "String", Vector3.new(0.08, 0.6, 0.06), Color3.fromHex("eeeeee"), CFrame.new(x, 0.55, -0.53))
	end
	if rng:NextNumber() < 0.5 then
		-- a man-bag, obviously
		deco(b.torso, "Bag", Vector3.new(0.8, 0.6, 0.3), Color3.fromHex("1a1a1a"), CFrame.new(0.55, -0.3, -0.65))
	end
end

local function dressTracky(b, c, rng, def)
	local white = Color3.fromHex("f4f4f4")
	for _, limb in { b.ra, b.la, b.rl, b.ll } do
		local side = (limb == b.ra or limb == b.rl) and 1 or -1
		deco(limb, "Stripe", Vector3.new(0.06, 2, 0.18), white, CFrame.new(0.5 * side, 0, 0))
	end
	deco(b.torso, "Zip", Vector3.new(0.06, 2, 0.05), Color3.fromHex("cccccc"), CFrame.new(0, 0, -0.52))
	local cap = hex(pick(rng, def.caps))
	deco(b.head, "Cap", Vector3.new(1.32, 0.45, 1.3), cap, CFrame.new(0, 0.48, 0.02))
	deco(b.head, "Brim", Vector3.new(1.15, 0.1, 0.7), cap, CFrame.new(0, 0.3, -0.85))
end

local function dressBig(b, c, rng, kit, num)
	local trim = kit.trim
	-- short sleeves over skin-coloured forearms
	for _, arm in { b.ra, b.la } do
		deco(arm, "Sleeve", Vector3.new(1.06, 0.9, 1.06), c.torso, CFrame.new(0, 0.55, 0))
		deco(arm, "Cuff", Vector3.new(1.08, 0.14, 1.08), trim, CFrame.new(0, 0.1, 0))
	end
	deco(b.torso, "Collar", Vector3.new(0.9, 0.14, 1.04), trim, CFrame.new(0, 0.95, 0))
	deco(b.torso, "Badge", Vector3.new(0.3, 0.35, 0.05), trim, CFrame.new(-0.5, 0.45, -0.52))
	-- big number on the back
	surfaceText(b.torso, Enum.NormalId.Back, num, trim, nil, Enum.Font.SourceSansBold)
	-- buzz cut
	deco(b.head, "Buzz", Vector3.new(1.22, 0.2, 1.22), hex(pick(rng, { "2a1c12", "5a3a1e", "1a1a1a" })), CFrame.new(0, 0.55, 0.02))
end

local function dressSausage(b)
	local sausage = Color3.fromHex("c4513a")
	local bun = Color3.fromHex("e6ad62")
	-- the sausage: a big ellipsoid with the face poking out of the front
	ellipsoid(deco(b.torso, "Sausage", Vector3.new(2.6, 5.8, 2.1), sausage, CFrame.new(0, 1.3, 0.72)))
	ellipsoid(deco(b.torso, "Sheen", Vector3.new(0.5, 3.4, 0.4), Color3.fromHex("e57a5c"), CFrame.new(-0.75, 2, -0.05)))
	for _, side in { -1, 1 } do
		ellipsoid(deco(b.torso, "Bun", Vector3.new(1.1, 4.8, 2.5), bun, CFrame.new(1.45 * side, 0.9, 0.75)))
	end
	-- mustard zigzag above the face
	local mustard = Color3.fromHex("ffd23a")
	for i = 0, 3 do
		local y = 2.55 + i * 0.36
		local ang = (i % 2 == 0) and 0.6 or -0.6
		deco(b.torso, "Mustard", Vector3.new(1.1, 0.2, 0.25), mustard, CFrame.new(0, y, -0.12) * CFrame.Angles(0, 0, ang), {
			Material = Enum.Material.Neon,
		})
	end
	-- white trainers
	for _, leg in { b.rl, b.ll } do
		deco(leg, "Shoe", Vector3.new(1.05, 0.35, 1.3), Color3.fromHex("e8e8e8"), CFrame.new(0, -0.85, -0.12))
	end
end

-- Returns a Model ready to be scaled and parented.
function Rig.buildGoon(kind, rng)
	local def = Config.TYPES[kind]
	local skin = pick(rng, Config.SKINS)
	local name = pick(rng, def.names)
	local colors, model, b
	if kind == "hoodie" then
		local body = hex(pick(rng, def.bodies))
		colors = { torso = body, arm = body, leg = hex(pick(rng, def.legs)), skin = skin }
		model, b = buildR6(name, colors)
		dressHoodie(b, colors, rng)
	elseif kind == "tracky" then
		local body = hex(pick(rng, def.bodies))
		colors = { torso = body, arm = body, leg = body, skin = skin }
		model, b = buildR6(name, colors)
		dressTracky(b, colors, rng, def)
	elseif kind == "big" then
		local k = pick(rng, def.kits)
		local kit = { body = hex(k[1]), trim = hex(k[2]) }
		colors = { torso = kit.body, arm = skin, leg = hex(pick(rng, def.legs)), skin = skin }
		model, b = buildR6(name, colors)
		dressBig(b, colors, rng, kit, rng:NextNumber() < 0.5 and "6" or "7")
	else
		colors = { torso = Color3.fromHex("c4513a"), arm = Color3.fromHex("c4513a"), leg = Color3.fromHex("2b2f3d"), skin = Color3.fromHex("f0c19a") }
		model, b = buildR6(name, colors)
		dressSausage(b)
	end
	b.hum.DisplayName = name
	if def.scale ~= 1 then
		model:ScaleTo(def.scale)
	end
	return model, b
end

----------------------------------------------------------------------
-- OFFICER KIT
----------------------------------------------------------------------
local KIT = "OfficerKit"

local function kitPart(char, to, name, size, color, offset, props)
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CFrame = to.CFrame * offset
	if props then
		for k, v in props do
			(p :: any)[k] = v
		end
	end
	local w = Instance.new("WeldConstraint")
	w.Part0 = to
	w.Part1 = p
	w.Parent = p
	p.Parent = char:FindFirstChild(KIT)
	return p
end

local function cylinderUp(p)
	-- Roblox cylinders run along X; stand them up.
	p.Shape = Enum.PartType.Cylinder
	return p
end

function Rig.applyOfficer(char, officerKey)
	local old = char:FindFirstChild(KIT)
	if old then
		old:Destroy()
	end
	local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
	local head = char:FindFirstChild("Head")
	if not torso or not head then
		return
	end
	-- hats and hair don't fit under a helmet
	for _, a in char:GetChildren() do
		if a:IsA("Accessory") and (a.AccessoryType == Enum.AccessoryType.Hat or a.AccessoryType == Enum.AccessoryType.Hair) then
			a:Destroy()
		end
	end
	local folder = Instance.new("Folder")
	folder.Name = KIT
	folder.Parent = char

	local hivis = Config.YELLOW
	local silver = Color3.fromHex("cfd6dc")
	local navy = Color3.fromHex("1b2340")
	local ts = torso.Size
	local vest = kitPart(char, torso, "HiVis", Vector3.new(ts.X + 0.12, ts.Y * 0.92, ts.Z + 0.16), hivis, CFrame.new(0, -ts.Y * 0.03, 0))
	for _, y in { -0.22, 0.12 } do
		kitPart(char, torso, "Reflective", Vector3.new(ts.X + 0.16, 0.16, ts.Z + 0.2), silver, CFrame.new(0, ts.Y * y, 0), {
			Material = Enum.Material.Foil,
		})
	end
	kitPart(char, torso, "Radio", Vector3.new(0.3, 0.45, 0.15), Color3.fromHex("1a1a1a"), CFrame.new(-ts.X * 0.28, ts.Y * 0.3, -(ts.Z / 2 + 0.15)))
	surfaceText(vest, Enum.NormalId.Back, "POLICE", navy, silver)

	local hs = head.Size.X
	if (Config.OFFICERS[officerKey] or Config.OFFICERS.Sutton).hat == "helmet" then
		-- custodian helmet
		local up = CFrame.Angles(0, 0, math.pi / 2)
		cylinderUp(kitPart(char, head, "Brim", Vector3.new(0.12, hs * 1.3, hs * 1.3), navy, CFrame.new(0, hs * 0.38, 0) * up))
		cylinderUp(kitPart(char, head, "Helmet", Vector3.new(hs * 0.75, hs * 1.05, hs * 1.05), navy, CFrame.new(0, hs * 0.72, 0) * up))
		local dome = kitPart(char, head, "Dome", Vector3.new(hs * 1.05, hs * 0.8, hs * 1.05), navy, CFrame.new(0, hs * 1.1, 0))
		ellipsoid(dome)
		kitPart(char, head, "Rose", Vector3.new(hs * 0.16, hs * 0.16, hs * 0.16), silver, CFrame.new(0, hs * 1.5, 0), { Shape = Enum.PartType.Ball })
		kitPart(char, head, "Badge", Vector3.new(hs * 0.32, hs * 0.32, 0.06), silver, CFrame.new(0, hs * 0.72, -hs * 0.53) * CFrame.Angles(0, 0, math.pi / 4), {
			Material = Enum.Material.Foil,
		})
		kitPart(char, head, "Strap", Vector3.new(hs * 1.02, 0.1, 0.1), Color3.fromHex("111111"), CFrame.new(0, -hs * 0.35, -hs * 0.28))
	else
		-- bowler with a Sillitoe-checked band, and a bun
		local up = CFrame.Angles(0, 0, math.pi / 2)
		cylinderUp(kitPart(char, head, "Brim", Vector3.new(0.1, hs * 1.4, hs * 1.4), navy, CFrame.new(0, hs * 0.42, 0) * up))
		cylinderUp(kitPart(char, head, "Crown", Vector3.new(hs * 0.55, hs * 1.08, hs * 1.08), navy, CFrame.new(0, hs * 0.72, 0) * up))
		local top = kitPart(char, head, "Top", Vector3.new(hs * 1.08, hs * 0.4, hs * 1.08), navy, CFrame.new(0, hs * 0.98, 0))
		ellipsoid(top)
		local n = 14
		for i = 0, n - 1 do
			local a = i / n * math.pi * 2
			local col = (i % 2 == 0) and Color3.new(1, 1, 1) or Color3.fromHex("111111")
			kitPart(char, head, "Check", Vector3.new(hs * 0.25, hs * 0.18, 0.05), col, CFrame.new(0, hs * 0.58, 0) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -hs * 0.545))
		end
		local bun = kitPart(char, head, "Bun", Vector3.new(hs * 0.5, hs * 0.5, hs * 0.5), Color3.fromHex("6b3a1e"), CFrame.new(0, 0, hs * 0.6))
		ellipsoid(bun)
	end
end

return Rig

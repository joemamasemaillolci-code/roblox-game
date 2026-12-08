--!strict
-- SNATCH A GOOBER | GooberFactory
-- Típus: ModuleScript
-- Hely:  ReplicatedStorage > Shared > GooberFactory
--
-- A 15 Goobert egyszerű Roblox-elemekből építi fel.
-- A talpuk a (0, 0, 0) pontban van, előre (a -Z irányba) néznek.
-- Használat:  local model = GooberFactory.Create("soggy_toast", "Normal")
--             model:PivotTo(hovaTegyuk)

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GooberConfig = require(Shared:WaitForChild("GooberConfig"))

local GooberFactory = {}

export type Options = {
	effects: boolean?, -- false = nincs részecske és fény (gyenge telefonokhoz)
}

-------------------------------------------------------------------------------
-- Rövidítések és alapformák
-------------------------------------------------------------------------------

local V = Vector3.new
local at = CFrame.new
local rgb = Color3.fromRGB

local function rot(x: number, y: number, z: number): CFrame
	return CFrame.Angles(math.rad(x), math.rad(y), math.rad(z))
end

local DARK = rgb(35, 28, 30)
local WHITE = rgb(250, 250, 250)
local GOLD = rgb(255, 200, 45)
local SILVER = rgb(185, 190, 200)
local WOOD = rgb(160, 110, 65)

local function part(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Massless = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.Parent = model
	return p
end

-- Nyújtott gömb (ovális)
local function oval(model: Model, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = part(model, name, size, cf, color, material)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Sphere
	mesh.Parent = p
	return p
end

local function ball(model: Model, name: string, diameter: number, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = part(model, name, V(diameter, diameter, diameter), cf, color, material)
	p.Shape = Enum.PartType.Ball
	return p
end

-- Álló henger
local function pole(model: Model, name: string, diameter: number, height: number, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = part(model, name, V(height, diameter, diameter), cf * rot(0, 0, 90), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Előre néző korong
local function disc(model: Model, name: string, diameter: number, thickness: number, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = part(model, name, V(thickness, diameter, diameter), cf * rot(0, 90, 0), color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

-- Az arc elemei megtartják a színüket mutációnál is
local function face(p: Part): Part
	p:SetAttribute("KeepColor", true)
	return p
end

local function eye(model: Model, cf: CFrame, diameter: number)
	face(ball(model, "Eye", diameter, cf, WHITE))
	face(ball(model, "Pupil", diameter * 0.45, cf * at(0, 0, -diameter * 0.38), DARK))
end

local function mouth(model: Model, width: number, height: number, cf: CFrame)
	face(part(model, "Mouth", V(width, height, 0.1), cf, DARK))
end

local function legs(model: Model, spacing: number, height: number, color: Color3)
	for _, side in { -1, 1 } do
		local x = side * spacing / 2
		pole(model, "Leg", 0.3, height, at(x, height / 2, 0), color)
		oval(model, "Foot", V(0.7, 0.35, 1), at(x, 0.18, -0.2), color)
	end
end

local function glow(p: Part, color: Color3, range: number)
	local light = Instance.new("PointLight")
	light.Color = color
	light.Range = range
	light.Brightness = 1.5
	light.Parent = p
end

-------------------------------------------------------------------------------
-- A 15 Goober. Mindegyik visszaadja a magasságát (a névtáblához).
-------------------------------------------------------------------------------

local builders: { [string]: (Model) -> number } = {}

builders.soggy_toast = function(m)
	local bread, crust, water = rgb(235, 200, 135), rgb(165, 110, 55), rgb(120, 190, 255)
	legs(m, 1.2, 1.3, rgb(95, 65, 40))
	local body = at(0, 2.7, 0) * rot(0, 0, 8)
	part(m, "Crust", V(3.4, 3, 0.7), body, crust)
	part(m, "Bread", V(3, 2.8, 0.85), body, bread)
	oval(m, "BumpL", V(1.9, 1.3, 0.75), body * at(-0.75, 1.45, 0), crust)
	oval(m, "BumpR", V(1.9, 1.3, 0.75), body * at(0.75, 1.45, 0), crust)
	eye(m, body * at(-0.6, 0.45, -0.55), 1)
	eye(m, body * at(0.65, 0.65, -0.55), 0.7)
	mouth(m, 1.1, 0.18, body * at(0, -0.55, -0.45))
	oval(m, "Drop", V(0.35, 0.55, 0.35), at(-2, 2.2, -0.2), water, Enum.Material.Glass)
	oval(m, "Drop", V(0.3, 0.45, 0.3), at(1.9, 1.3, -0.3), water, Enum.Material.Glass)
	return 5
end

builders.sock_goblin = function(m)
	local red, green = rgb(225, 60, 60), rgb(110, 200, 80)
	oval(m, "Foot", V(2, 1.2, 2.8), at(0, 0.6, -0.5), red)
	oval(m, "Toe", V(1.7, 1.05, 1.1), at(0, 0.6, -1.45), WHITE)
	for i = 0, 4 do
		pole(m, "Stripe", 2, 0.6, at(0, 1.1 + i * 0.6, 0), if i % 2 == 0 then WHITE else red)
	end
	oval(m, "Top", V(2, 1.4, 2), at(0, 3.9, 0), red)
	eye(m, at(0, 2.9, -0.9), 1.4)
	mouth(m, 1.1, 0.3, at(0, 1.75, -1.02))
	face(part(m, "Tooth", V(0.25, 0.25, 0.12), at(0.2, 1.8, -1.05), WHITE))
	oval(m, "EarL", V(0.45, 1.7, 0.8), at(-1.25, 4.3, 0) * rot(0, 0, 42), green)
	oval(m, "EarR", V(0.45, 1.7, 0.8), at(1.25, 4.3, 0) * rot(0, 0, -42), green)
	return 5.2
end

builders.bean_dude = function(m)
	local purple = rgb(160, 80, 220)
	for _, x in { -0.7, 0.7 } do
		part(m, "Sole", V(0.95, 0.2, 1.35), at(x, 0.1, -0.15), rgb(220, 50, 50))
		oval(m, "Shoe", V(0.9, 0.65, 1.3), at(x, 0.45, -0.15), WHITE)
	end
	oval(m, "Body", V(2.8, 3.9, 2.3), at(0, 2.55, 0), purple).Reflectance = 0.12
	for _, x in { -0.6, 0.6 } do
		face(part(m, "Lens", V(0.95, 0.55, 0.2), at(x, 3.25, -1.12), DARK)).Reflectance = 0.2
	end
	face(part(m, "Bridge", V(0.35, 0.12, 0.12), at(0, 3.38, -1.14), DARK))
	mouth(m, 0.8, 0.14, at(0.15, 2.35, -1.16) * rot(0, 0, 10))
	return 4.6
end

builders.potato_intern = function(m)
	local skin, spot, tie = rgb(190, 145, 90), rgb(140, 100, 60), rgb(215, 40, 50)
	legs(m, 1.2, 0.9, spot)
	oval(m, "Body", V(2.9, 3.7, 2.5), at(0, 2.55, 0), skin)
	oval(m, "Spot", V(0.35, 0.25, 0.15), at(-0.9, 1.7, -0.95), spot)
	oval(m, "Spot", V(0.25, 0.3, 0.15), at(0.8, 3.9, -0.75), spot)
	for _, x in { -0.55, 0.55 } do
		face(disc(m, "Frame", 0.95, 0.14, at(x, 3.2, -1.18), DARK))
		face(disc(m, "Lens", 0.7, 0.16, at(x, 3.2, -1.22), WHITE))
		face(ball(m, "Pupil", 0.25, at(x, 3.2, -1.3), DARK))
	end
	face(part(m, "Bridge", V(0.25, 0.1, 0.1), at(0, 3.25, -1.22), DARK))
	mouth(m, 0.6, 0.12, at(0, 2.65, -1.25))
	part(m, "Knot", V(0.35, 0.3, 0.2), at(0, 2.25, -1.24), tie)
	part(m, "Tie", V(0.45, 1.1, 0.15), at(0, 1.6, -1.16), tie)
	pole(m, "Mug", 0.85, 0.9, at(1.8, 2, -0.5), WHITE)
	pole(m, "Coffee", 0.7, 0.06, at(1.8, 2.47, -0.5), rgb(110, 70, 40))
	part(m, "Handle", V(0.2, 0.5, 0.35), at(2.3, 2, -0.5), WHITE)
	return 4.5
end

builders.moustache_muffin = function(m)
	local paper, cake, chip = rgb(110, 190, 240), rgb(200, 135, 70), rgb(95, 55, 35)
	pole(m, "Wrapper", 2.6, 1.7, at(0, 0.85, 0), paper)
	for i = 0, 7 do
		part(m, "Pleat", V(0.25, 1.7, 0.12), rot(0, i * 45, 0) * at(0, 0.85, -1.3), WHITE)
	end
	oval(m, "Top", V(3.6, 2.4, 3.6), at(0, 2.5, 0), cake)
	for _, pos in { V(-0.9, 3.45, -0.5), V(0.3, 3.65, -0.4), V(1.1, 3.25, 0.2), V(-0.4, 3.55, 0.7), V(0.6, 3.4, 0.9) } do
		ball(m, "Chip", 0.35, at(pos), chip)
	end
	eye(m, at(-0.55, 2.8, -1.65), 0.7)
	eye(m, at(0.55, 2.8, -1.65), 0.7)
	for i = 1, 12 do
		local a = i / 12 * math.pi * 2
		face(ball(m, "Monocle", 0.14, at(0.55 + math.cos(a) * 0.45, 2.8 + math.sin(a) * 0.45, -1.98), GOLD))
	end
	face(part(m, "Chain", V(0.06, 0.8, 0.06), at(1.05, 2.3, -1.85), GOLD))
	oval(m, "MoustacheL", V(1.7, 0.55, 0.45), at(-0.7, 2.1, -1.78) * rot(0, 0, 15), DARK)
	oval(m, "MoustacheR", V(1.7, 0.55, 0.45), at(0.7, 2.1, -1.78) * rot(0, 0, -15), DARK)
	return 4
end

builders.disco_pickle = function(m)
	local green, bump = rgb(100, 175, 55), rgb(70, 130, 40)
	for _, x in { -0.55, 0.55 } do
		part(m, "Platform", V(0.95, 0.7, 1.3), at(x, 0.35, -0.1), GOLD, Enum.Material.Metal)
	end
	oval(m, "Body", V(2.2, 4.4, 2.2), at(0, 2.7, 0), green)
	for _, pos in { V(-0.9, 1.9, -0.5), V(0.7, 1.4, -0.65), V(0.95, 2.7, -0.4), V(-0.75, 3.9, -0.6), V(0.5, 4.5, -0.5) } do
		ball(m, "Bump", 0.3, at(pos), bump)
	end
	eye(m, at(-0.4, 3.5, -1), 0.65)
	eye(m, at(0.4, 3.5, -1), 0.65)
	mouth(m, 0.8, 0.25, at(0, 2.65, -1.1))
	local mirror = ball(m, "DiscoBall", 1.5, at(0, 5.4, 0), SILVER, Enum.Material.Metal)
	mirror.Reflectance = 0.4
	local colors = { rgb(255, 60, 160), rgb(60, 220, 255), rgb(255, 230, 60), rgb(130, 255, 90) }
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		part(m, "Tile", V(0.22, 0.22, 0.22), at(math.cos(a) * 0.74, 5.4 + (i % 2) * 0.35 - 0.17, math.sin(a) * 0.74), colors[(i % 4) + 1], Enum.Material.Neon)
	end
	glow(mirror, colors[1], 10)
	return 6.2
end

builders.grumpy_teabag = function(m)
	local bag, tea = rgb(238, 230, 205), rgb(135, 90, 45)
	legs(m, 1.2, 0.8, tea)
	part(m, "Bag", V(2.7, 3, 1.3), at(0, 2.2, 0), bag, Enum.Material.Fabric)
	part(m, "Tea", V(2.72, 1.1, 1.32), at(0, 1.26, 0), tea, Enum.Material.Fabric)
	part(m, "Fold", V(1.8, 0.5, 0.9), at(0, 3.9, 0), bag, Enum.Material.Fabric)
	face(ball(m, "Eye", 0.4, at(-0.55, 2.75, -0.62), DARK))
	face(ball(m, "Eye", 0.4, at(0.55, 2.75, -0.62), DARK))
	face(part(m, "Brow", V(0.95, 0.22, 0.15), at(-0.55, 3.15, -0.72) * rot(0, 0, -22), DARK))
	face(part(m, "Brow", V(0.95, 0.22, 0.15), at(0.55, 3.15, -0.72) * rot(0, 0, 22), DARK))
	mouth(m, 0.8, 0.16, at(0, 2.1, -0.68))
	local top, tip = V(0, 4.1, 0), V(1.95, 2.7, 0)
	part(m, "String", V(0.08, 0.08, (tip - top).Magnitude), CFrame.lookAt((top + tip) / 2, tip), WHITE)
	part(m, "Tag", V(0.9, 0.9, 0.15), at(1.95, 2.3, 0), rgb(220, 55, 55))
	part(m, "Staple", V(0.5, 0.12, 0.18), at(1.95, 2.55, 0), WHITE)
	return 4.4
end

builders.plunger_wizard = function(m)
	local rubber, purple = rgb(210, 65, 50), rgb(95, 55, 170)
	pole(m, "Rim", 3.1, 0.25, at(0, 0.13, 0), rgb(160, 45, 35))
	oval(m, "Cup", V(2.9, 1.9, 2.9), at(0, 0.95, 0), rubber)
	pole(m, "Stick", 0.9, 3.1, at(0, 3.1, 0), WOOD, Enum.Material.Wood)
	eye(m, at(-0.28, 3.95, -0.42), 0.5)
	eye(m, at(0.28, 3.95, -0.42), 0.5)
	oval(m, "Moustache", V(0.8, 0.28, 0.3), at(-0.35, 3.55, -0.55) * rot(0, 0, 18), WHITE)
	oval(m, "Moustache", V(0.8, 0.28, 0.3), at(0.35, 3.55, -0.55) * rot(0, 0, -18), WHITE)
	oval(m, "Beard", V(1.3, 0.9, 0.5), at(0, 3.05, -0.5), WHITE)
	oval(m, "Beard", V(0.95, 0.8, 0.4), at(0, 2.55, -0.55), WHITE)
	oval(m, "Beard", V(0.55, 0.75, 0.3), at(0, 2.1, -0.58), WHITE)
	pole(m, "Brim", 2.3, 0.18, at(0, 4.55, 0), purple, Enum.Material.Fabric)
	pole(m, "Hat", 1.4, 0.6, at(0, 4.9, 0), purple, Enum.Material.Fabric)
	pole(m, "Hat", 1, 0.6, at(0, 5.5, 0), purple, Enum.Material.Fabric)
	pole(m, "Hat", 0.6, 0.6, at(0, 6.1, 0), purple, Enum.Material.Fabric)
	ball(m, "HatTip", 0.4, at(0, 6.55, 0), GOLD, Enum.Material.Neon)
	ball(m, "Star", 0.25, at(-0.3, 4.95, -0.65), GOLD, Enum.Material.Neon)
	ball(m, "Star", 0.2, at(0.2, 5.55, -0.48), GOLD, Enum.Material.Neon)
	return 6.7
end

builders.cheese_astronaut = function(m)
	local cheese, hole = rgb(255, 205, 55), rgb(220, 160, 30)
	part(m, "Cheese", V(2.7, 2.6, 1.8), at(0, 2.6, 0), cheese)
	ball(m, "Hole", 0.6, at(-0.85, 3.4, -0.7), hole)
	ball(m, "Hole", 0.7, at(0.75, 1.8, -0.7), hole)
	ball(m, "Hole", 0.55, at(1.2, 3, 0), hole)
	eye(m, at(-0.45, 3, -0.95), 0.6)
	eye(m, at(0.45, 3, -0.95), 0.6)
	mouth(m, 0.8, 0.18, at(0, 2.3, -0.95))
	local helmet = ball(m, "Helmet", 4.4, at(0, 2.8, 0), rgb(190, 230, 255), Enum.Material.Glass)
	helmet.Transparency = 0.75
	pole(m, "Collar", 2.8, 0.35, at(0, 1.1, 0), SILVER, Enum.Material.Metal)
	part(m, "Backpack", V(1.6, 1.9, 0.7), at(0, 2.5, 2.35), SILVER, Enum.Material.Metal)
	for _, x in { -0.45, 0.45 } do
		oval(m, "Flame", V(0.45, 0.9, 0.45), at(x, 1.15, 2.35), rgb(255, 130, 30), Enum.Material.Neon)
		oval(m, "Boot", V(0.8, 0.5, 1.1), at(x * 1.6, 0.7, -0.2), SILVER, Enum.Material.Metal)
	end
	return 5.2
end

builders.sir_wafflebonk = function(m)
	local waffle, line, butter = rgb(225, 165, 70), rgb(170, 110, 40), rgb(255, 230, 110)
	legs(m, 1.4, 1.15, line)
	part(m, "Waffle", V(3, 3, 0.9), at(0, 2.6, 0), waffle)
	for _, offset in { -0.75, 0, 0.75 } do
		part(m, "GridV", V(0.16, 3.02, 0.96), at(offset, 2.6, 0), line)
		part(m, "GridH", V(3.02, 0.16, 0.96), at(0, 2.6 + offset, 0), line)
	end
	eye(m, at(-0.55, 3.2, -0.58), 0.6)
	eye(m, at(0.55, 3.2, -0.58), 0.6)
	mouth(m, 1, 0.2, at(0, 2.2, -0.52))
	pole(m, "PotRim", 2.8, 0.2, at(0, 4.15, 0), SILVER, Enum.Material.Metal)
	pole(m, "Pot", 2.5, 1.2, at(0, 4.8, 0), SILVER, Enum.Material.Metal)
	part(m, "PotHandle", V(1.2, 0.25, 0.35), at(1.8, 4.9, 0), DARK)
	local spoon = at(2.2, 2.5, -0.3) * rot(0, 0, -8)
	pole(m, "SpoonHandle", 0.3, 3, spoon, WOOD, Enum.Material.Wood)
	oval(m, "SpoonBowl", V(1.1, 1.4, 0.5), spoon * at(0, 1.9, 0), WOOD, Enum.Material.Wood)
	part(m, "ButterShield", V(1.2, 1.6, 0.35), at(-2, 2.4, -0.5), butter)
	part(m, "ShieldMark", V(0.4, 0.4, 0.1), at(-2, 2.4, -0.72) * rot(0, 0, 45), line)
	return 5.5
end

builders.lava_lamp_larry = function(m)
	local violet, pink = rgb(150, 100, 255), rgb(255, 70, 170)
	pole(m, "BaseBottom", 2.6, 0.7, at(0, 0.35, 0), SILVER, Enum.Material.Metal)
	pole(m, "BaseTop", 2.1, 0.7, at(0, 1.05, 0), SILVER, Enum.Material.Metal)
	pole(m, "Glass", 1.9, 3.4, at(0, 3.1, 0), violet, Enum.Material.Glass).Transparency = 0.6
	local blob = ball(m, "Blob", 0.85, at(-0.2, 2.05, 0), pink, Enum.Material.Neon)
	ball(m, "Blob", 0.55, at(0.4, 2.9, 0.2), pink, Enum.Material.Neon)
	ball(m, "Blob", 0.7, at(-0.2, 4.15, 0), pink, Enum.Material.Neon)
	ball(m, "Blob", 0.35, at(0.35, 4.55, 0.2), pink, Enum.Material.Neon)
	pole(m, "CapBottom", 1.8, 0.6, at(0, 5.1, 0), SILVER, Enum.Material.Metal)
	pole(m, "CapTop", 1.1, 0.5, at(0, 5.65, 0), SILVER, Enum.Material.Metal)
	for _, x in { -0.38, 0.38 } do
		eye(m, at(x, 3.4, -0.92), 0.6)
		face(part(m, "Lid", V(0.66, 0.26, 0.5), at(x, 3.65, -1.08), rgb(100, 65, 180)))
	end
	mouth(m, 0.5, 0.12, at(0, 2.75, -0.98))
	glow(blob, pink, 10)
	return 6
end

builders.rocket_cabbage = function(m)
	local core, leaf, red = rgb(140, 200, 90), rgb(180, 225, 120), rgb(220, 55, 55)
	ball(m, "Core", 3, at(0, 2.8, 0), core)
	for i = 1, 5 do
		oval(m, "Leaf", V(2, 2.1, 0.5), at(0, 2.2, 0) * rot(0, i * 60, 0) * at(0, 0, -1.25) * rot(25, 0, 0), leaf)
	end
	oval(m, "TopLeaf", V(2.2, 0.8, 2.2), at(0, 4.2, 0), leaf)
	face(part(m, "Strap", V(2.3, 0.25, 0.15), at(0, 3.1, -1.38), WOOD))
	for _, x in { -0.55, 0.55 } do
		face(disc(m, "Goggle", 0.95, 0.22, at(x, 3.1, -1.45), WOOD))
		face(disc(m, "Lens", 0.7, 0.26, at(x, 3.1, -1.5), rgb(90, 190, 255), Enum.Material.Glass))
		face(ball(m, "Pupil", 0.28, at(x, 3.1, -1.62), DARK))
	end
	mouth(m, 0.9, 0.2, at(0, 2.3, -1.45))
	for _, x in { -2, 2 } do
		part(m, "Mount", V(0.6, 0.3, 0.3), at(x * 0.8, 2.4, 0.3), DARK)
		pole(m, "Engine", 0.9, 2, at(x, 2.4, 0.3), red, Enum.Material.Metal)
		ball(m, "Nose", 0.9, at(x, 3.4, 0.3), red, Enum.Material.Metal)
		pole(m, "Nozzle", 0.7, 0.35, at(x, 1.25, 0.3), DARK, Enum.Material.Metal)
		oval(m, "Flame", V(0.55, 1.1, 0.55), at(x, 0.65, 0.3), rgb(255, 140, 30), Enum.Material.Neon)
	end
	return 4.8
end

builders.king_flip_flop = function(m)
	local sole, red = rgb(40, 200, 200), rgb(200, 35, 55)
	part(m, "Sole", V(2.4, 3.6, 0.7), at(0, 2.9, 0), sole)
	disc(m, "Heel", 2.4, 0.7, at(0, 1.2, 0), sole)
	disc(m, "Toe", 2.4, 0.7, at(0, 4.7, 0), sole)
	part(m, "StrapL", V(0.35, 2, 0.25), at(-0.5, 3.15, -0.45) * rot(0, 0, -30), WHITE)
	part(m, "StrapR", V(0.35, 2, 0.25), at(0.5, 3.15, -0.45) * rot(0, 0, 30), WHITE)
	ball(m, "Post", 0.5, at(0, 4.05, -0.45), WHITE)
	eye(m, at(-0.5, 4.8, -0.5), 0.65)
	eye(m, at(0.5, 4.8, -0.5), 0.65)
	mouth(m, 1, 0.22, at(0, 1.5, -0.4))
	pole(m, "Crown", 1.9, 0.5, at(0, 6.1, 0), GOLD, Enum.Material.Metal)
	for i = 1, 5 do
		local a = i / 5 * math.pi * 2
		local spike = at(math.cos(a) * 0.75, 6.6, math.sin(a) * 0.75)
		part(m, "Spike", V(0.28, 0.6, 0.28), spike, GOLD, Enum.Material.Metal)
		ball(m, "Pearl", 0.28, spike * at(0, 0.35, 0), WHITE)
	end
	ball(m, "Gem", 0.4, at(0, 6.1, -0.95), rgb(255, 40, 70), Enum.Material.Neon)
	part(m, "Cape", V(3.3, 4.4, 0.2), at(0, 2.75, 0.75) * rot(-6, 0, 0), red, Enum.Material.Fabric)
	pole(m, "Scepter", 0.22, 3.4, at(1.85, 2.4, -0.3), GOLD, Enum.Material.Metal)
	ball(m, "Orb", 0.6, at(1.85, 4.35, -0.3), rgb(60, 180, 255), Enum.Material.Neon)
	return 7
end

builders.cosmic_dumpling = function(m)
	local pearl, cyan, pink = rgb(245, 235, 250), rgb(80, 230, 255), rgb(255, 120, 220)
	oval(m, "Body", V(3.4, 2.8, 3), at(0, 2.8, 0), pearl).Reflectance = 0.12
	for _, x in { -0.8, -0.4, 0, 0.4, 0.8 } do
		oval(m, "Fold", V(0.5, 0.9, 0.9), at(x, 4.15 - math.abs(x) * 0.25, 0), pearl)
	end
	eye(m, at(-0.55, 2.95, -1.4), 0.7)
	eye(m, at(0.55, 2.95, -1.4), 0.7)
	mouth(m, 0.55, 0.16, at(0, 2.35, -1.48))
	face(oval(m, "Blush", V(0.45, 0.25, 0.1), at(-1.05, 2.45, -1.18), pink))
	face(oval(m, "Blush", V(0.45, 0.25, 0.1), at(1.05, 2.45, -1.18), pink))
	local ring = at(0, 2.5, 0) * rot(12, 0, 14)
	for i = 1, 28 do
		local a = i / 28 * math.pi * 2
		ball(m, "Ring", 0.3, ring * at(math.cos(a) * 2.5, 0, math.sin(a) * 2.5), if i % 2 == 0 then cyan else pink, Enum.Material.Neon)
	end
	for _, pos in { V(-2.3, 4.4, 0), V(2.1, 4.8, 0.5), V(-1.6, 1, -0.8), V(1.9, 0.9, 0.6), V(0.4, 5.3, -0.4) } do
		ball(m, "Star", 0.26, at(pos), rgb(255, 240, 120), Enum.Material.Neon)
	end
	glow(ball(m, "Core", 0.2, at(0, 4.7, 0), cyan, Enum.Material.Neon), cyan, 12)
	return 5.3
end

builders.void_fridge = function(m)
	local black, violet = rgb(22, 20, 28), rgb(150, 60, 255)
	part(m, "Fridge", V(3, 5.4, 2), at(0, 3.2, 0.2), black)
	face(disc(m, "Vortex1", 2.5, 0.06, at(0, 2.9, -0.83), violet, Enum.Material.Neon))
	face(disc(m, "Vortex2", 1.9, 0.1, at(0, 2.9, -0.84), black))
	face(disc(m, "Vortex3", 1.2, 0.14, at(0, 2.9, -0.85), rgb(220, 120, 255), Enum.Material.Neon))
	face(disc(m, "Vortex4", 0.6, 0.18, at(0, 2.9, -0.86), black))
	local door = at(1.55, 3.2, -0.95) * rot(0, -115, 0) * at(-1.5, 0, 0)
	part(m, "Door", V(3, 5.4, 0.25), door, black)
	part(m, "DoorHandle", V(0.2, 1.5, 0.2), door * at(-1.15, 0.2, -0.22), SILVER, Enum.Material.Metal)
	face(ball(m, "Eye", 0.5, at(-0.65, 5, -0.82), violet, Enum.Material.Neon))
	face(ball(m, "Eye", 0.5, at(0.65, 5, -0.82), violet, Enum.Material.Neon))
	ball(m, "Apple", 0.65, at(-2.4, 4.4, -0.7), rgb(230, 50, 60))
	part(m, "Stem", V(0.08, 0.3, 0.08), at(-2.4, 4.85, -0.7), WOOD)
	oval(m, "Banana", V(0.4, 1.2, 0.4), at(2.3, 5.7, 0.2) * rot(0, 0, 35), rgb(255, 220, 60))
	part(m, "Milk", V(0.65, 0.9, 0.65), at(-2.3, 1.7, 0.3) * rot(10, 25, 15), WHITE)
	oval(m, "Egg", V(0.45, 0.6, 0.45), at(-1.1, 6.4, 0), rgb(250, 240, 220))
	glow(ball(m, "Core", 0.2, at(0, 2.9, -0.95), violet, Enum.Material.Neon), violet, 14)
	return 6.5
end

-------------------------------------------------------------------------------
-- Ritkasági effektek és mutációk
-------------------------------------------------------------------------------

local RAINBOW = ColorSequence.new({
	ColorSequenceKeypoint.new(0, rgb(255, 60, 60)),
	ColorSequenceKeypoint.new(0.25, rgb(255, 220, 50)),
	ColorSequenceKeypoint.new(0.5, rgb(60, 230, 90)),
	ColorSequenceKeypoint.new(0.75, rgb(60, 170, 255)),
	ColorSequenceKeypoint.new(1, rgb(200, 80, 255)),
})

local function sparkles(model: Model, height: number, colors: ColorSequence, rate: number)
	local box = part(model, "Aura", V(3.4, height * 0.8, 3.4), at(0, height * 0.5, 0), WHITE)
	box.Transparency = 1
	box:SetAttribute("KeepColor", true)

	local emitter = Instance.new("ParticleEmitter")
	emitter.Color = colors
	emitter.Rate = rate
	emitter.Lifetime = NumberRange.new(0.8, 1.4)
	emitter.Speed = NumberRange.new(0.4, 1.2)
	emitter.Size = NumberSequence.new(0.4, 0)
	emitter.LightEmission = 0.8
	emitter.Parent = box
end

local function addRarityEffects(model: Model, goober: GooberConfig.Goober, height: number)
	local info = GooberConfig.Rarities[goober.rarity]
	if info.order < 2 then
		return
	end

	local colors = if goober.rarity == "Secret" then RAINBOW else ColorSequence.new(info.color)
	sparkles(model, height, colors, (info.order - 1) * 2)

	if info.order >= 3 then
		local ring = pole(model, "RarityRing", 5.2, 0.08, at(0, 0.05, 0), info.color, Enum.Material.Neon)
		ring.Transparency = 0.55
		ring:SetAttribute("KeepColor", true)
	end

	if info.order >= 5 then
		local beam = pole(model, "RarityBeam", 3.6, 14, at(0, 7, 0), info.color, Enum.Material.Neon)
		beam.Transparency = 0.88
		beam:SetAttribute("KeepColor", true)
	end
end

local function applyMutation(model: Model, mutation: GooberConfig.Mutation, height: number)
	if mutation == "Normal" then
		return
	end

	local index = 0
	for _, child in model:GetChildren() do
		if child:IsA("BasePart") and child.Name ~= "Root" and not child:GetAttribute("KeepColor") then
			index += 1
			if mutation == "Gold" then
				local _, _, value = child.Color:ToHSV()
				child.Color = Color3.fromHSV(0.12, 0.85, 0.55 + value * 0.45)
				if child.Material == Enum.Material.SmoothPlastic or child.Material == Enum.Material.Fabric then
					child.Material = Enum.Material.Metal
				end
			else
				child.Color = Color3.fromHSV((index * 0.13) % 1, 0.75, 1)
			end
		end
	end

	sparkles(model, height, if mutation == "Gold" then ColorSequence.new(GOLD) else RAINBOW, 8)
end

-------------------------------------------------------------------------------
-- Nyilvános függvények
-------------------------------------------------------------------------------

function GooberFactory.Create(gooberId: string, mutation: GooberConfig.Mutation?, options: Options?): Model
	local goober = GooberConfig.Get(gooberId)
	local builder = builders[gooberId]
	assert(goober and builder, "[Goober] Ismeretlen Goober: " .. gooberId)

	local chosen: GooberConfig.Mutation = mutation or "Normal"
	local showEffects = not (options and options.effects == false)

	local model = Instance.new("Model")
	model.Name = goober.name

	local root = part(model, "Root", V(1, 0.2, 1), at(0, 0, 0), WHITE)
	root.Transparency = 1
	model.PrimaryPart = root

	local height = builder(model)
	applyMutation(model, chosen, height)
	if showEffects then
		addRarityEffects(model, goober, height)
	end

	if not showEffects then
		for _, descendant in model:GetDescendants() do
			if descendant:IsA("ParticleEmitter") or descendant:IsA("PointLight") then
				descendant:Destroy()
			end
		end
	end

	model:SetAttribute("GooberId", gooberId)
	model:SetAttribute("Mutation", chosen)
	model:SetAttribute("Height", height)
	return model
end

-- Név, ritkaság, ár és bevétel a Goober feje fölött
function GooberFactory.AddNameTag(model: Model, gooberId: string, mutation: GooberConfig.Mutation?): BillboardGui
	local goober = GooberConfig.Get(gooberId)
	assert(goober, "[Goober] Ismeretlen Goober: " .. gooberId)
	local chosen: GooberConfig.Mutation = mutation or "Normal"
	local info = GooberConfig.Rarities[goober.rarity]
	local height = (model:GetAttribute("Height") :: number?) or 5

	local gui = Instance.new("BillboardGui")
	gui.Name = "NameTag"
	gui.Size = UDim2.fromScale(6.8, 2.7)
	gui.StudsOffsetWorldSpace = V(0, height + 1.7, 0)
	gui.MaxDistance = 75
	gui.LightInfluence = 0

	local function line(order: number, text: string, color: Color3): TextLabel
		local label = Instance.new("TextLabel")
		label.BackgroundTransparency = 1
		label.Position = UDim2.fromScale(0, (order - 1) / 3)
		label.Size = UDim2.fromScale(1, 1 / 3)
		label.Font = Enum.Font.FredokaOne
		label.TextScaled = true
		label.TextColor3 = color
		label.TextStrokeTransparency = 0
		label.Text = text
		label.Parent = gui
		return label
	end

	local prefix = if chosen == "Normal" then "" else string.upper(chosen) .. " "
	line(1, prefix .. goober.name, WHITE)
	local rarityLabel = line(2, string.upper(goober.rarity), info.color)
	if goober.rarity == "Secret" then
		rarityLabel.TextColor3 = WHITE
		local gradient = Instance.new("UIGradient")
		gradient.Color = RAINBOW
		gradient.Parent = rarityLabel
	end

	local price = GameConfig.FormatNumber(GooberConfig.GetPrice(goober, chosen))
	local income = GameConfig.FormatNumber(GooberConfig.GetIncome(goober, chosen))
	line(3, `${price}  |  +${income}/s`, rgb(140, 255, 130))

	local root = model.PrimaryPart
	assert(root, "[Goober] A modellnek nincs PrimaryPart eleme")
	gui.Adornee = root
	gui.Parent = root
	return gui
end

return GooberFactory

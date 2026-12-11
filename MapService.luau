--!strict
-- SNATCH A GOOBER | MapService
-- Típus: ModuleScript
-- Hely:  ServerScriptService > Services > MapService
--
-- Indításkor felépíti a térképet: talaj, futószalag, 8 bázis, kezdőpont, Goober Hall.
-- A térkép csak futás közben (Play) látszik, szerkesztő módban nem.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GooberConfig = require(Shared:WaitForChild("GooberConfig"))
local GooberFactory = require(Shared:WaitForChild("GooberFactory"))

export type Plot = {
	id: number,
	model: Model,
	origin: CFrame, -- a bejárat közepe; a +Z irány befelé mutat
	slots: { CFrame }, -- ide kerülnek a Gooberek (talppont)
	slotParts: { Part },
	collectPad: Part,
	deliveryZone: Part,
	shieldButton: Part,
	upgradeBoard: Part,
	shieldDoor: Part,
	signLabel: TextLabel,
}

local MapService = {}

local plots: { Plot } = {}
local beltStart = Vector3.zero
local beltEnd = Vector3.zero
local built = false

local V = Vector3.new
local at = CFrame.new
local rgb = Color3.fromRGB

local PLOT_COLORS = {
	rgb(255, 120, 120),
	rgb(255, 175, 80),
	rgb(250, 220, 80),
	rgb(130, 215, 110),
	rgb(80, 210, 210),
	rgb(100, 160, 255),
	rgb(175, 130, 255),
	rgb(255, 130, 200),
}

-------------------------------------------------------------------------------
-- Segédfüggvények
-------------------------------------------------------------------------------

local function part(parent: Instance, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end

-- Nem akadályoz és nem érzékel semmit (díszítés)
local function decoration(p: Part): Part
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	return p
end

local function persistentModel(parent: Instance, name: string): Model
	local model = Instance.new("Model")
	model.Name = name
	model.ModelStreamingMode = Enum.ModelStreamingMode.Persistent
	model.Parent = parent
	return model
end

local function styleText(label: TextLabel, text: string)
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.Text = text
end

-- Felirat egy elem egyik oldalára
local function sign(target: Part, face: Enum.NormalId, text: string): TextLabel
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Sign"
	gui.Face = face
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Parent = target

	local label = Instance.new("TextLabel")
	styleText(label, text)
	label.Parent = gui
	return label
end

-- Lebegő felirat, mindig a kamera felé néz
local function floatingText(target: Part, text: string, height: number)
	local gui = Instance.new("BillboardGui")
	gui.Name = "Label"
	gui.Size = UDim2.fromScale(6, 1.4)
	gui.StudsOffsetWorldSpace = V(0, height, 0)
	gui.MaxDistance = 80
	gui.LightInfluence = 0

	local label = Instance.new("TextLabel")
	styleText(label, text)
	label.Parent = gui
	gui.Parent = target
end

-------------------------------------------------------------------------------
-- Térképelemek
-------------------------------------------------------------------------------

local function removeTemplateObjects()
	for _, child in Workspace:GetChildren() do
		if child.Name == "Baseplate" or child:IsA("SpawnLocation") then
			child:Destroy()
		end
	end
end

local function setupLighting()
	Lighting.ClockTime = 14
	Lighting.Brightness = 2
	Lighting.Ambient = rgb(130, 130, 145)
	Lighting.OutdoorAmbient = rgb(150, 150, 165)
end

local function buildGround(map: Model)
	part(map, "Ground", V(250, 4, 180), at(0, -2, 0), rgb(95, 190, 85), Enum.Material.Grass)

	for _, z in { -12, 12 } do
		part(map, "Walkway", V(190, 0.1, 16), at(0, 0.05, z), rgb(225, 215, 190), Enum.Material.Pavement)
	end

	-- láthatatlan falak, hogy senki ne essen le
	local edges = {
		{ V(250, 40, 2), V(0, 20, 91) },
		{ V(250, 40, 2), V(0, 20, -91) },
		{ V(2, 40, 180), V(126, 20, 0) },
		{ V(2, 40, 180), V(-126, 20, 0) },
	}
	for _, edge in edges do
		local wall = part(map, "Border", edge[1], at(edge[2]), rgb(255, 255, 255))
		wall.Transparency = 1
	end
end

local function buildGate(conveyor: Model, x: number, text: string)
	local width, top = GameConfig.Conveyor.Width, GameConfig.Conveyor.TopHeight
	local purple = rgb(120, 70, 210)

	for _, side in { -1, 1 } do
		part(conveyor, "GatePost", V(1.5, 11, 1.5), at(x, 5.5, side * (width / 2 + 0.75)), purple)
	end
	local beam = part(conveyor, "GateBeam", V(1.6, 2.6, width + 3), at(x, 12.3, 0), purple)
	sign(beam, Enum.NormalId.Right, text)
	sign(beam, Enum.NormalId.Left, text)

	local portal = decoration(part(conveyor, "Portal", V(0.3, 9, width - 0.4), at(x, top + 4.5, 0), rgb(190, 110, 255), Enum.Material.Neon))
	portal.Transparency = 0.8
	portal.CastShadow = false
end

local function buildConveyor()
	local settings = GameConfig.Conveyor
	local length, width, top = settings.Length, settings.Width, settings.TopHeight

	local conveyor = persistentModel(Workspace, "Conveyor")
	part(conveyor, "Body", V(length, top - 0.2, width), at(0, (top - 0.2) / 2, 0), rgb(70, 70, 80), Enum.Material.Metal)
	part(conveyor, "Belt", V(length, 0.2, width - 1), at(0, top - 0.1, 0), rgb(35, 35, 40))

	for x = -length / 2 + 3, length / 2 - 3, 6 do
		decoration(part(conveyor, "Stripe", V(0.5, 0.04, width - 1.4), at(x, top + 0.02, 0), rgb(85, 85, 95)))
	end

	for _, side in { -1, 1 } do
		part(conveyor, "Rail", V(length, 0.4, 0.4), at(0, top + 0.1, side * (width / 2 - 0.2)), rgb(255, 215, 50), Enum.Material.Neon)
	end

	buildGate(conveyor, -length / 2, "SNATCH A GOOBER")
	buildGate(conveyor, length / 2, "BYE-BYE!")

	-- A szalag két végpontja. Ezt használja majd a ConveyorService és a kliens is.
	beltStart = V(-length / 2, top, 0)
	beltEnd = V(length / 2, top, 0)
	conveyor:SetAttribute("BeltStart", beltStart)
	conveyor:SetAttribute("BeltEnd", beltEnd)
end

local function buildPlot(parent: Folder, id: number, origin: CFrame): Plot
	local settings = GameConfig.Map
	local width, depth, height = settings.PlotWidth, settings.PlotDepth, settings.WallHeight
	local color = PLOT_COLORS[(id - 1) % #PLOT_COLORS + 1]

	local model = persistentModel(parent, "Base" .. id)
	model:SetAttribute("PlotId", id)
	model:SetAttribute("OwnerUserId", 0)

	local function place(x: number, y: number, z: number): CFrame
		return origin * at(x, y, z)
	end

	part(model, "Floor", V(width, 0.2, depth), place(0, 0.1, depth / 2), color:Lerp(Color3.new(1, 1, 1), 0.55))

	-- Falak: elég magasak, hogy ne lehessen átugrani
	local walls = {
		{ size = V(1, height, depth), cf = place(-width / 2, height / 2, depth / 2) },
		{ size = V(1, height, depth), cf = place(width / 2, height / 2, depth / 2) },
		{ size = V(width, height, 1), cf = place(0, height / 2, depth) },
		{ size = V((width - 12) / 2, height, 1), cf = place(-(width + 12) / 4, height / 2, 0) },
		{ size = V((width - 12) / 2, height, 1), cf = place((width + 12) / 4, height / 2, 0) },
	}
	for _, data in walls do
		local size, cf = data.size, data.cf
		local wall = part(model, "Wall", size, cf, color, Enum.Material.Glass)
		wall.Transparency = 0.6
		wall.CastShadow = false
		decoration(part(model, "Trim", V(size.X + 0.2, 0.4, size.Z + 0.2), cf * at(0, height / 2 + 0.2, 0), color, Enum.Material.Neon))
	end

	-- Bejárat és névtábla
	for _, x in { -6.4, 6.4 } do
		part(model, "ArchPost", V(1.2, height + 2, 1.4), place(x, (height + 2) / 2, 0), color)
	end
	local arch = part(model, "ArchBeam", V(14, 3, 1.4), place(0, height + 3.5, 0), color)
	local signLabel = sign(arch, Enum.NormalId.Front, "EMPTY BASE")
	sign(arch, Enum.NormalId.Back, "BASE " .. id)

	local shieldDoor = decoration(part(model, "ShieldDoor", V(11.6, height, 0.4), place(0, height / 2, 0), rgb(80, 200, 255), Enum.Material.ForceField))
	shieldDoor.Transparency = 1

	-- Goober-helyek: 3 oszlop x 6 sor, elölről hátrafelé.
	-- A helyek száma a GameConfig legfelső bázisszintjéből jön (18).
	local slots: { CFrame } = {}
	local slotParts: { Part } = {}
	local columns = { -12, 0, 12 }
	local startingSlots = GameConfig.BaseLevels[1].slots
	local maxSlots = GameConfig.GetMaxSlots()
	assert(maxSlots <= #columns * 6, "[Map] Túl sok bázishely: a bázis mérete nem elég nagy.")

	for index = 1, maxSlots do
		local x = columns[(index - 1) % #columns + 1]
		local z = 16 + ((index - 1) // #columns) * 6.3
		local pad = part(model, "Slot" .. index, V(5.6, 0.4, 5.6), place(x, 0.4, z), rgb(245, 245, 250))
		pad:SetAttribute("SlotIndex", index)
		if index > startingSlots then
			pad.Color = rgb(110, 110, 120)
			pad.Transparency = 0.6
		end
		slots[index] = place(x, 0.6, z)
		slotParts[index] = pad
	end

	-- Gyűjtőlap, szállítási zóna, pajzsgomb, fejlesztőtábla
	local collectPad = part(model, "CollectPad", V(7, 0.4, 7), place(-11, 0.4, 8), rgb(70, 230, 100), Enum.Material.Neon)
	floatingText(collectPad, "COLLECT", 2.5)

	local deliveryZone = part(model, "DeliveryZone", V(8, 0.2, 8), place(0, 0.3, 9), rgb(170, 90, 255), Enum.Material.Neon)
	deliveryZone.Transparency = 0.45
	floatingText(deliveryZone, "DELIVER", 2)

	part(model, "ShieldPost", V(3, 0.8, 3), place(11, 0.6, 6), rgb(60, 60, 75), Enum.Material.Metal)
	local shieldButton = part(model, "ShieldButton", V(0.6, 2.2, 2.2), place(11, 1.3, 6) * CFrame.Angles(0, 0, math.rad(90)), rgb(60, 170, 255), Enum.Material.Neon)
	shieldButton.Shape = Enum.PartType.Cylinder
	floatingText(shieldButton, "SHIELD", 2.5)

	part(model, "BoardPost", V(0.6, 2, 0.6), place(11, 1.2, 14), rgb(60, 60, 75), Enum.Material.Metal)
	local upgradeBoard = part(model, "UpgradeBoard", V(6.5, 3.5, 0.5), place(11, 3.9, 14), rgb(60, 60, 75))
	sign(upgradeBoard, Enum.NormalId.Front, "UPGRADES")

	return {
		id = id,
		model = model,
		origin = origin,
		slots = slots,
		slotParts = slotParts,
		collectPad = collectPad,
		deliveryZone = deliveryZone,
		shieldButton = shieldButton,
		upgradeBoard = upgradeBoard,
		shieldDoor = shieldDoor,
		signLabel = signLabel,
	}
end

local function buildPlots()
	local settings = GameConfig.Map
	local folder = Instance.new("Folder")
	folder.Name = "PlayerBases"
	folder.Parent = Workspace

	local perSide = settings.PlotCount // 2
	local step = settings.PlotWidth + settings.PlotGap
	local firstX = -step * (perSide - 1) / 2

	for id = 1, settings.PlotCount do
		local column = (id - 1) % perSide
		local x = firstX + column * step
		local origin: CFrame
		if id <= perSide then
			origin = at(x, 0, settings.PlotFrontZ)
		else
			origin = at(x, 0, -settings.PlotFrontZ) * CFrame.Angles(0, math.pi, 0)
		end
		plots[id] = buildPlot(folder, id, origin)
	end
end

local function buildSpawn()
	local spawnPoint = Instance.new("SpawnLocation")
	spawnPoint.Name = "SpawnLocation"
	spawnPoint.Anchored = true
	spawnPoint.Size = V(10, 0.6, 6)
	spawnPoint.CFrame = at(0, 0.4, 13)
	spawnPoint.Color = rgb(255, 255, 255)
	spawnPoint.Material = Enum.Material.SmoothPlastic
	spawnPoint.Neutral = true
	spawnPoint.Duration = 0
	spawnPoint.Parent = Workspace
end

-- Mind a 15 Goober kiállítva, hogy meg lehessen nézni őket
local function buildHall(map: Model)
	local count = #GooberConfig.List
	local spacing = 7
	local x = 106

	part(map, "HallStage", V(8, 0.8, count * spacing + 2), at(x, 0.4, 0), rgb(90, 70, 150))

	for index, goober in GooberConfig.List do
		local z = (index - (count + 1) / 2) * spacing
		local model = GooberFactory.Create(goober.id)
		GooberFactory.AddNameTag(model, goober.id)
		model:PivotTo(at(x, 0.8, z) * CFrame.Angles(0, math.rad(90), 0))
		model.Parent = map
	end

	local board = part(map, "HallBoard", V(1, 6, 36), at(x + 9, 13, 0), rgb(90, 70, 150))
	sign(board, Enum.NormalId.Left, "GOOBER HALL")
	for _, z in { -17, 17 } do
		part(map, "HallBoardPost", V(1, 10, 1), at(x + 9, 5, z), rgb(90, 70, 150))
	end
end

-------------------------------------------------------------------------------
-- Nyilvános függvények
-------------------------------------------------------------------------------

function MapService.Init()
	if built then
		return
	end
	built = true

	removeTemplateObjects()
	setupLighting()

	local map = persistentModel(Workspace, "Map")
	buildGround(map)
	buildConveyor()
	buildPlots()
	buildSpawn()
	if GameConfig.Map.ShowGooberHall then
		buildHall(map)
	end

	print(`[Goober] A térkép elkészült: {#plots} bázis, futószalag és {#GooberConfig.List} Goober.`)
end

function MapService.GetPlots(): { Plot }
	return plots
end

function MapService.GetBeltPath(): (Vector3, Vector3)
	return beltStart, beltEnd
end

return MapService

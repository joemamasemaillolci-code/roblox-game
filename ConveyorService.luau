--!strict
-- SNATCH A GOOBER | ConveyorService
-- Típus: ModuleScript
-- Hely:  ServerScriptService > Services > ConveyorService
--
-- Goobereket rak a futószalagra, és a szalag végéig mozgatja őket.
-- A mozgatás a szerveren történik, ezért minden játékos ugyanazt látja.
-- A vásárlás (következő lépés) a GetItem / RemoveItem függvényekre épül.
--
-- A helyek és az időzítés a GameConfig.Conveyor táblából jön.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GooberConfig = require(Shared:WaitForChild("GooberConfig"))
local GooberFactory = require(Shared:WaitForChild("GooberFactory"))

local SETTINGS = GameConfig.Conveyor
local FOLDER_NAME = "BeltItems"
local MAX_ON_BELT = 30 -- biztonsági fék, hogy ne legyen tele a szalag
local SPAWN_INSET = 4 -- a kaputól ennyivel beljebb jelenik meg a Goober

export type BeltItem = {
	id: number,
	gooberId: string,
	mutation: GooberConfig.Mutation,
	price: number,
	model: Model,
	position: Vector3,
	rotation: CFrame,
	phase: number,
}

local ConveyorService = {}

local items: { [number]: BeltItem } = {}
local itemCount = 0
local nextId = 0
local beltFolder: Folder? = nil
local notify: RemoteEvent? = nil
local heartbeat: RBXScriptConnection? = nil
local spawnTimer = 0
local elapsed = 0
local lastLegendary = 0
local lastMythic = 0
local random = Random.new()

local BELT_START = Vector3.new(-SETTINGS.Length / 2, SETTINGS.TopHeight, 0)
local BELT_END = Vector3.new(SETTINGS.Length / 2, SETTINGS.TopHeight, 0)

-------------------------------------------------------------------------------
-- Véletlen választás
-------------------------------------------------------------------------------

local function rarityOrder(rarity: GooberConfig.Rarity): number
	return GooberConfig.Rarities[rarity].order
end

-- Súlyozott sorsolás. minOrder megadásával csak a ritkább Gooberek jöhetnek
-- (ezt használja a garantált ritka spawn).
local function pickGoober(minOrder: number?): GooberConfig.Goober
	local total = 0
	for _, goober in GooberConfig.List do
		if not minOrder or rarityOrder(goober.rarity) >= minOrder then
			total += goober.chance
		end
	end

	if total <= 0 then
		return GooberConfig.List[1]
	end

	local roll = random:NextNumber() * total
	for _, goober in GooberConfig.List do
		if not minOrder or rarityOrder(goober.rarity) >= minOrder then
			roll -= goober.chance
			if roll <= 0 then
				return goober
			end
		end
	end

	return GooberConfig.List[1]
end

local function rollMutation(): GooberConfig.Mutation
	if random:NextNumber() < GooberConfig.Mutations.Rainbow.chance / 100 then
		return "Rainbow"
	elseif random:NextNumber() < GooberConfig.Mutations.Gold.chance / 100 then
		return "Gold"
	end
	return "Normal"
end

-------------------------------------------------------------------------------
-- Szalag
-------------------------------------------------------------------------------

-- startOffset: mennyivel beljebb kerüljön (az induló feltöltéshez kell)
local function spawnItem(startOffset: number?)
	local folder = beltFolder
	if not folder or itemCount >= MAX_ON_BELT then
		return
	end

	-- Garantált ritka spawn: ha túl rég nem volt Legendary / Mythic, most az jön.
	local minOrder: number? = nil
	if elapsed - lastMythic >= SETTINGS.GuaranteeMythicSeconds then
		minOrder = GooberConfig.Rarities.Mythic.order
	elseif elapsed - lastLegendary >= SETTINGS.GuaranteeLegendarySeconds then
		minOrder = GooberConfig.Rarities.Legendary.order
	end

	local goober = pickGoober(minOrder)
	local order = rarityOrder(goober.rarity)

	if order >= GooberConfig.Rarities.Legendary.order then
		lastLegendary = elapsed
	end
	if order >= GooberConfig.Rarities.Mythic.order then
		lastMythic = elapsed
	end

	local mutation = rollMutation()
	local price = GooberConfig.GetPrice(goober, mutation)

	nextId += 1
	local beltId = nextId

	local model = GooberFactory.Create(goober.id, mutation, { effects = false })
	GooberFactory.AddNameTag(model, goober.id, mutation)

	-- A Goober alkatrészei nem kattinthatók, ezért kap egy láthatatlan "kattintó dobozt".
	-- A játékos ezt találja el, amikor a szalagon lévő Gooberre kattint.
	local height = (model:GetAttribute("Height") :: number?) or 5
	local clickBox = Instance.new("Part")
	clickBox.Name = "ClickBox"
	clickBox.Anchored = true
	clickBox.CanCollide = false
	clickBox.CanTouch = false
	clickBox.CanQuery = true
	clickBox.CastShadow = false
	clickBox.Massless = true
	clickBox.Transparency = 1
	clickBox.Size = Vector3.new(4.5, height, 4.5)
	clickBox.CFrame = CFrame.new(0, height / 2, 0)
	clickBox.Parent = model

	local position = Vector3.new(
		BELT_START.X + SPAWN_INSET + (startOffset or 0),
		BELT_START.Y,
		random:NextNumber(-1.4, 1.4)
	)
	-- A Goober a játékosok felé néz (a spawn a +Z oldalon van).
	local rotation = CFrame.Angles(0, math.pi + math.rad(random:NextNumber(-12, 12)), 0)

	model:PivotTo(CFrame.new(position) * rotation)
	model:SetAttribute("BeltId", beltId)
	model:SetAttribute("GooberId", goober.id)
	model:SetAttribute("Mutation", mutation)
	model:SetAttribute("Price", price)
	model.Parent = folder

	items[beltId] = {
		id = beltId,
		gooberId = goober.id,
		mutation = mutation,
		price = price,
		model = model,
		position = position,
		rotation = rotation,
		phase = random:NextNumber(0, math.pi * 2),
	}
	itemCount += 1

	local info = GooberConfig.Rarities[goober.rarity]
	if info.announce and notify then
		local prefix = if mutation == "Normal" then "" else string.upper(mutation) .. " "
		notify:FireAllClients(`{prefix}{goober.name} ({string.upper(goober.rarity)}) is on the belt!`)
	end
end

local function update(dt: number)
	elapsed += dt
	spawnTimer += dt

	while spawnTimer >= SETTINGS.SpawnInterval do
		spawnTimer -= SETTINGS.SpawnInterval
		spawnItem()
	end

	local step = SETTINGS.Speed * dt
	local arrived: { number } = {}

	for beltId, item in items do
		item.position += Vector3.new(step, 0, 0)

		if item.position.X >= BELT_END.X then
			table.insert(arrived, beltId)
		else
			-- enyhe libegés, hogy élőnek tűnjön
			local bob = math.sin(elapsed * 2 + item.phase) * 0.12
			item.model:PivotTo(CFrame.new(item.position + Vector3.new(0, bob, 0)) * item.rotation)
		end
	end

	for _, beltId in arrived do
		ConveyorService.RemoveItem(beltId)
	end
end

-------------------------------------------------------------------------------
-- Nyilvános függvények
-------------------------------------------------------------------------------

function ConveyorService.Init()
	local existing = Workspace:FindFirstChild(FOLDER_NAME)
	if existing and existing:IsA("Folder") then
		existing:ClearAllChildren()
		beltFolder = existing
	else
		if existing then
			existing:Destroy()
		end
		local folder = Instance.new("Folder")
		folder.Name = FOLDER_NAME
		folder.Parent = Workspace
		beltFolder = folder
	end

	items = {}
	itemCount = 0

	-- Ha a RemoteService már elindult, a ritka spawnokról üzenetet küldünk a klienseknek.
	local remoteModule = script.Parent and script.Parent:FindFirstChild("RemoteService")
	if remoteModule and remoteModule:IsA("ModuleScript") then
		local ok, RemoteService = pcall(require, remoteModule)
		if ok then
			local event = RemoteService.Get("Notify")
			if event then
				notify = event
			end
		end
	end

	print(`[Goober] A futószalag előkészítve ({SETTINGS.Length} stud, {SETTINGS.Speed} stud/mp).`)
end

function ConveyorService.Start()
	if not beltFolder then
		ConveyorService.Init()
	end

	if heartbeat then
		return
	end

	-- Induláskor már legyen néhány Goober a szalagon
	for _, offset in { 0, 12, 24, 36 } do
		spawnItem(offset)
	end
	spawnTimer = 0

	heartbeat = RunService.Heartbeat:Connect(update)

	print(`[Goober] A szalag elindult. {SETTINGS.SpawnInterval} mp-enként új Goober.`)
end

function ConveyorService.GetItem(beltId: number): BeltItem?
	return items[beltId]
end

function ConveyorService.GetItems(): { BeltItem }
	local list: { BeltItem } = {}
	for _, item in items do
		table.insert(list, item)
	end
	return list
end

-- Vásárlásnál ezt hívja majd a PurchaseService: a Goober leválik a szalagról.
function ConveyorService.RemoveItem(beltId: number): boolean
	local item = items[beltId]
	if not item then
		return false
	end

	items[beltId] = nil
	itemCount -= 1
	item.model:Destroy()
	return true
end

function ConveyorService.GetCount(): number
	return itemCount
end

return ConveyorService

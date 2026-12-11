--!strict
-- SNATCH A GOOBER | DataService
-- Típus: ModuleScript
-- Hely:  ServerScriptService > Services > DataService
--
-- Elmenti és visszatölti a játékos adatait: pénz és a bázison lévő Gooberek.
-- A többi szolgáltatás nem nyúl a DataStore-hoz, csak ezen a fájlon keresztül.
--
-- Használat betöltéskor:
--   local data = DataService.WaitForData(player)  -- megvárja a mentés betöltését
--   data.cash, data.goobers
--
-- Használat mentéskor:
--   DataService.RegisterProvider("Cash", function(player, data) ... end)
--   DataService.Save(player)
--
-- Ha a betöltés nem sikerül (például nincs bekapcsolva az API hozzáférés),
-- a játék alap adatokkal indul, és figyelmeztetés jelenik meg az Outputban.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GooberConfig = require(Shared:WaitForChild("GooberConfig"))

export type SavedGoober = {
	id: string,
	mutation: GooberConfig.Mutation,
	price: number,
}

export type PlayerData = {
	version: number,
	cash: number,
	baseLevel: number,
	goobers: { SavedGoober },
}

export type Provider = (player: Player, data: PlayerData) -> ()

local SETTINGS = GameConfig.Data

local DataService = {}

local store = DataStoreService:GetDataStore(SETTINGS.StoreName)
local dataByPlayer: { [Player]: PlayerData } = {}
local providers: { { name: string, run: Provider } } = {}

local function keyFor(player: Player): string
	return `Player_{player.UserId}`
end

local function defaultData(): PlayerData
	return {
		version = SETTINGS.Version,
		cash = GameConfig.StartingCash,
		baseLevel = 1,
		goobers = {},
	}
end

-- A mentés sosem bízható meg teljesen: minden mezőt ellenőrzünk betöltéskor.
local function sanitize(raw: any): PlayerData
	local data = defaultData()

	if type(raw) ~= "table" then
		return data
	end

	local cash = raw.cash
	if type(cash) == "number" and cash == cash and cash >= 0 then
		data.cash = math.min(math.floor(cash), 1e15)
	end

	local level = raw.baseLevel
	if type(level) == "number" and level == level then
		data.baseLevel = math.clamp(math.floor(level), 1, #GameConfig.BaseLevels)
	end

	local saved = raw.goobers
	if type(saved) == "table" then
		local limit = GameConfig.GetMaxSlots()
		for _, entry in saved do
			if #data.goobers >= limit then
				break
			end

			if type(entry) == "table" and type(entry.id) == "string" then
				local goober = GooberConfig.Get(entry.id)
				if goober then
					local mutation: GooberConfig.Mutation = "Normal"
					if entry.mutation == "Gold" or entry.mutation == "Rainbow" then
						mutation = entry.mutation
					end

					local price = GooberConfig.GetPrice(goober, mutation)
					if type(entry.price) == "number" and entry.price >= 0 then
						price = math.floor(entry.price)
					end

					table.insert(data.goobers, { id = goober.id, mutation = mutation, price = price })
				end
			end
		end
	end

	return data
end

local function load(player: Player)
	if dataByPlayer[player] then
		return
	end

	local data: PlayerData
	local ok, result = pcall(function(): any
		return store:GetAsync(keyFor(player))
	end)

	if ok then
		data = sanitize(result)
	else
		warn(`[Goober] Nem sikerült betölteni a mentést ({player.Name}): {result}`)
		data = defaultData()
	end

	if not player:IsDescendantOf(Players) then
		return
	end

	dataByPlayer[player] = data
	player:SetAttribute("DataLoaded", true)
end

-- A szolgáltatások itt írják be a friss értékeket a mentésbe.
local function collect(player: Player, data: PlayerData)
	for _, provider in providers do
		local ok, err = pcall(provider.run, player, data)
		if not ok then
			warn(`[Goober] Mentés hiba ({provider.name}): {err}`)
		end
	end
end

function DataService.Init()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(load, player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		DataService.Save(player)
		dataByPlayer[player] = nil
	end)

	for _, player in Players:GetPlayers() do
		task.spawn(load, player)
	end

	-- Automatikus mentés játék közben
	task.spawn(function()
		while true do
			task.wait(SETTINGS.AutosaveSeconds)
			DataService.SaveAll()
		end
	end)

	-- Szerver leállásakor is mentünk
	game:BindToClose(function()
		DataService.SaveAll()
		if not RunService:IsStudio() then
			task.wait(2)
		end
	end)

	print(`[Goober] Adatkezelés kész. Tároló: {SETTINGS.StoreName}, autosave: {SETTINGS.AutosaveSeconds} mp.`)
end

-- Megvárja a mentés betöltését. Ha nem sikerül időben, nil-t ad.
function DataService.WaitForData(player: Player, timeoutSeconds: number?): PlayerData?
	local deadline = os.clock() + (timeoutSeconds or 30)

	while not dataByPlayer[player] do
		if not player:IsDescendantOf(Players) or os.clock() > deadline then
			return nil
		end
		task.wait(0.1)
	end

	return dataByPlayer[player]
end

function DataService.GetData(player: Player): PlayerData?
	return dataByPlayer[player]
end

function DataService.IsLoaded(player: Player): boolean
	return dataByPlayer[player] ~= nil
end

function DataService.RegisterProvider(name: string, run: Provider)
	for _, provider in providers do
		if provider.name == name then
			provider.run = run
			return
		end
	end
	table.insert(providers, { name = name, run = run })
end

function DataService.Save(player: Player): boolean
	local data = dataByPlayer[player]
	if not data then
		return false
	end

	collect(player, data)

	local ok, err = pcall(function()
		store:SetAsync(keyFor(player), data)
	end)

	if not ok then
		warn(`[Goober] Nem sikerült menteni ({player.Name}): {err}`)
	end
	return ok
end

function DataService.SaveAll()
	for player in dataByPlayer do
		DataService.Save(player)
	end
end

return DataService

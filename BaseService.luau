--!strict
-- SNATCH A GOOBER | BaseService
-- Típus: ModuleScript
-- Hely:  ServerScriptService > Services > BaseService
--
-- Minden játékos kap egy bázist, amikor belép. A bázison van a helyek listája,
-- ide kerülnek a megvásárolt Gooberek.
-- A bázis tartalma a DataService-en keresztül mentődik.
--
-- Használat:
--   BaseService.CanPlaceGoober(player)          -> igaz/hamis, ok
--   BaseService.PlaceGoober(player, id, mut, ár) -> igaz/hamis, ok
--   BaseService.GetBase(player)
--   BaseService.GetGoobers(player)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GooberConfig = require(Shared:WaitForChild("GooberConfig"))
local GooberFactory = require(Shared:WaitForChild("GooberFactory"))

local DataService = require(script.Parent.DataService)
local MapService = require(script.Parent.MapService)

export type PlacedGoober = {
	gooberId: string,
	mutation: GooberConfig.Mutation,
	price: number,
	model: Model,
	slot: number,
}

export type PlayerBase = {
	plot: MapService.Plot,
	level: number,
	goobers: { PlacedGoober },
}

local BaseService = {}

local plots: { MapService.Plot } = {}
local bases: { [Player]: PlayerBase } = {}

local function findFreePlot(): MapService.Plot?
	for _, plot in plots do
		if (plot.model:GetAttribute("OwnerUserId") :: number?) == 0 then
			return plot
		end
	end
	return nil
end

local function assign(player: Player): PlayerBase?
	if bases[player] then
		return bases[player]
	end

	local plot = findFreePlot()
	if not plot then
		warn(`[Goober] Nincs szabad bázis a(z) {player.Name} játékosnak.`)
		return nil
	end

	plot.model:SetAttribute("OwnerUserId", player.UserId)
	plot.signLabel.Text = player.DisplayName

	local base: PlayerBase = {
		plot = plot,
		level = 1,
		goobers = {},
	}
	bases[player] = base
	return base
end

local function release(player: Player)
	local base = bases[player]
	if not base then
		return
	end

	for _, placed in base.goobers do
		placed.model:Destroy()
	end

	base.plot.model:SetAttribute("OwnerUserId", 0)
	base.plot.signLabel.Text = "EMPTY BASE"
	bases[player] = nil
end

-- Belépéskor: bázis kiosztása, majd a mentett Gooberek visszatöltése.
local function onPlayerAdded(player: Player)
	local base = assign(player)
	if not base then
		return
	end

	local data = DataService.WaitForData(player)
	if not data then
		return
	end

	for _, saved in data.goobers do
		if not player:IsDescendantOf(Players) then
			return
		end

		local placed = BaseService.PlaceGoober(player, saved.id, saved.mutation, saved.price)
		if not placed then
			warn(`[Goober] Nem fért fel a mentett Goober: {saved.id} ({player.Name})`)
			break
		end
	end
end

function BaseService.Init()
	plots = MapService.GetPlots()

	Players.PlayerAdded:Connect(function(player)
		task.spawn(onPlayerAdded, player)
	end)

	Players.PlayerRemoving:Connect(release)

	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Mentéskor ide írjuk a bázis jelenlegi tartalmát.
	DataService.RegisterProvider("Goobers", function(player: Player, data: DataService.PlayerData)
		local base = bases[player]
		if not base then
			return
		end

		local list: { DataService.SavedGoober } = {}
		for _, placed in base.goobers do
			table.insert(list, {
				id = placed.gooberId,
				mutation = placed.mutation,
				price = placed.price,
			})
		end
		data.goobers = list
	end)

	print(`[Goober] Bázisok kész: {#plots} bázis, minden játékos kap egyet.`)
end

function BaseService.GetBase(player: Player): PlayerBase?
	return bases[player]
end

function BaseService.GetGoobers(player: Player): { PlacedGoober }
	local base = bases[player]
	if not base then
		return {}
	end
	return base.goobers
end

-- Van-e szabad hely a játékos bázisán? Még nem tesz le semmit.
function BaseService.CanPlaceGoober(player: Player): (boolean, string?)
	local base = bases[player]
	if not base then
		return false, "You have no base yet."
	end

	local maxSlots = GameConfig.BaseLevels[base.level].slots
	if #base.goobers >= maxSlots then
		return false, "Your base is full. Upgrade it to get more slots."
	end

	if not base.plot.slots[#base.goobers + 1] then
		return false, "No free slot found."
	end

	return true, nil
end

-- A megvásárolt Goobert a bázis következő szabad helyére teszi.
function BaseService.PlaceGoober(
	player: Player,
	gooberId: string,
	mutation: GooberConfig.Mutation,
	price: number
): (boolean, string?)
	local ok, reason = BaseService.CanPlaceGoober(player)
	if not ok then
		return false, reason
	end

	local base = bases[player]
	assert(base, "[Goober] Bázis hiba: a játékosnak nincs bázisa.")

	local goober = GooberConfig.Get(gooberId)
	if not goober then
		return false, "Unknown Goober."
	end

	local slot = #base.goobers + 1
	local slotCFrame = base.plot.slots[slot]
	assert(slotCFrame, "[Goober] Bázis hiba: nincs ilyen hely.")

	local model = GooberFactory.Create(gooberId, mutation)
	GooberFactory.AddNameTag(model, gooberId, mutation)
	model:PivotTo(slotCFrame)
	model:SetAttribute("OwnerUserId", player.UserId)
	model:SetAttribute("SlotIndex", slot)
	model.Parent = base.plot.model

	table.insert(base.goobers, {
		gooberId = gooberId,
		mutation = mutation,
		price = price,
		model = model,
		slot = slot,
	})

	return true, nil
end

return BaseService

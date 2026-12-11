--!strict
-- SNATCH A GOOBER | BaseService
-- Típus: ModuleScript
-- Hely:  ServerScriptService > Services > BaseService
--
-- Minden játékos kap egy bázist, amikor belép. A bázison van a helyek listája,
-- ide kerülnek a megvásárolt Gooberek.
-- A bázis szintje pénzért növelhető: 10 -> 12 -> 14 -> 16 -> 18 hely.
-- Az árak a GameConfig.BaseLevels táblából jönnek.
-- A bázis tartalma és szintje a DataService-en keresztül mentődik.
--
-- Használat:
--   BaseService.CanPlaceGoober(player)          -> igaz/hamis, ok
--   BaseService.PlaceGoober(player, id, mut, ár) -> igaz/hamis, ok
--   BaseService.TryUpgrade(player)               -> igaz/hamis, ok
--   BaseService.GetBase(player)
--   BaseService.GetGoobers(player)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GooberConfig = require(Shared:WaitForChild("GooberConfig"))
local GooberFactory = require(Shared:WaitForChild("GooberFactory"))

local DataService = require(script.Parent.DataService)
local EconomyService = require(script.Parent.EconomyService)
local MapService = require(script.Parent.MapService)
local RemoteService = require(script.Parent.RemoteService)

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

local UPGRADE_DISTANCE = 14 -- a fejlesztőtáblától ennyire lehet állni

local BaseService = {}

local plots: { MapService.Plot } = {}
local bases: { [Player]: PlayerBase } = {}

local rgb = Color3.fromRGB
local UNLOCKED_COLOR = rgb(245, 245, 250)
local LOCKED_COLOR = rgb(110, 110, 120)

local function findFreePlot(): MapService.Plot?
	for _, plot in plots do
		if (plot.model:GetAttribute("OwnerUserId") :: number?) == 0 then
			return plot
		end
	end
	return nil
end

local function getPlayerPosition(player: Player): Vector3?
	local character = player.Character
	if not character then
		return nil
	end

	local root = character:FindFirstChild("HumanoidRootPart")
	if root and root:IsA("BasePart") then
		return root.Position
	end

	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local rootPart = humanoid and humanoid.RootPart
	return if rootPart then rootPart.Position else nil
end

local function tell(player: Player, text: string)
	RemoteService.Get("Notify"):FireClient(player, text)
end

-------------------------------------------------------------------------------
-- Névtábla és fejlesztőtábla
-------------------------------------------------------------------------------

-- A bázis neve alá kerül a szint és a helyek száma.
local function levelLabelFor(plot: MapService.Plot): TextLabel
	local gui = plot.signLabel.Parent
	local existing = gui and gui:FindFirstChild("LevelLabel")
	if existing and existing:IsA("TextLabel") then
		return existing
	end

	plot.signLabel.Position = UDim2.fromScale(0, 0)
	plot.signLabel.Size = UDim2.fromScale(1, 0.6)

	local label = Instance.new("TextLabel")
	label.Name = "LevelLabel"
	label.BackgroundTransparency = 1
	label.Position = UDim2.fromScale(0, 0.6)
	label.Size = UDim2.fromScale(1, 0.4)
	label.Font = Enum.Font.FredokaOne
	label.TextScaled = true
	label.TextColor3 = rgb(255, 245, 160)
	label.TextStrokeTransparency = 0
	label.Text = ""
	label.Parent = gui
	return label
end

local function upgradePromptFor(plot: MapService.Plot): ProximityPrompt
	local existing = plot.upgradeBoard:FindFirstChildOfClass("ProximityPrompt")
	if existing then
		return existing
	end

	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = "UpgradePrompt"
	prompt.ActionText = "Upgrade base"
	prompt.ObjectText = ""
	prompt.HoldDuration = 0.5
	prompt.MaxActivationDistance = UPGRADE_DISTANCE
	prompt.RequiresLineOfSight = false
	prompt.Parent = plot.upgradeBoard
	return prompt
end

-------------------------------------------------------------------------------
-- Megjelenítés frissítése
-------------------------------------------------------------------------------

local function refresh(base: PlayerBase, player: Player?)
	local info = GameConfig.BaseLevels[base.level]
	local plot = base.plot

	-- Szabad vagy zárolt helyek színe
	for index, pad in plot.slotParts do
		if index <= info.slots then
			pad.Color = UNLOCKED_COLOR
			pad.Transparency = 0
		else
			pad.Color = LOCKED_COLOR
			pad.Transparency = 0.6
		end
	end

	-- Névtábla
	if player then
		plot.signLabel.Text = player.DisplayName
		local nextInfo = GameConfig.BaseLevels[base.level + 1]
		local levelText = `LVL {base.level} · {info.slots} SLOTS`
		if nextInfo then
			levelText ..= ` · NEXT ${GameConfig.FormatNumber(nextInfo.price)}`
		end
		levelLabelFor(plot).Text = levelText

		player:SetAttribute("BaseLevel", base.level)
		player:SetAttribute("BaseSlots", info.slots)
		player:SetAttribute("BaseUsed", #base.goobers)
	end

	-- Fejlesztőtábla promptja
	local prompt = upgradePromptFor(plot)
	local nextInfo = GameConfig.BaseLevels[base.level + 1]
	if nextInfo then
		prompt.Enabled = true
		prompt.ObjectText = `Level {base.level} -> {base.level + 1} | ${GameConfig.FormatNumber(nextInfo.price)}`
	else
		prompt.Enabled = false
		prompt.ObjectText = "Max level"
	end
end

-------------------------------------------------------------------------------
-- Bázis kiosztás és elengedés
-------------------------------------------------------------------------------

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

	local base: PlayerBase = {
		plot = plot,
		level = 1,
		goobers = {},
	}
	bases[player] = base

	refresh(base, player)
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

	local label = base.plot.signLabel.Parent
	local levelLabel = label and label:FindFirstChild("LevelLabel")
	if levelLabel and levelLabel:IsA("TextLabel") then
		levelLabel.Text = ""
	end

	upgradePromptFor(base.plot).Enabled = false
	bases[player] = nil
end

-- Belépéskor: bázis kiosztása, mentett szint, majd a mentett Gooberek.
local function onPlayerAdded(player: Player)
	local base = assign(player)
	if not base then
		return
	end

	local data = DataService.WaitForData(player)
	if not data then
		return
	end

	-- A szint visszaállítása a mentésből (1 és a legfelső szint között)
	base.level = math.clamp(data.baseLevel, 1, #GameConfig.BaseLevels)
	refresh(base, player)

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

	for _, plot in plots do
		upgradePromptFor(plot).Triggered:Connect(function(player: Player)
			BaseService.TryUpgrade(player)
		end)
	end

	Players.PlayerAdded:Connect(function(player)
		task.spawn(onPlayerAdded, player)
	end)

	Players.PlayerRemoving:Connect(release)

	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Mentéskor ide írjuk a bázis szintjét és tartalmát.
	DataService.RegisterProvider("Base", function(player: Player, data: DataService.PlayerData)
		local base = bases[player]
		if not base then
			return
		end

		data.baseLevel = base.level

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

	print(`[Goober] Bázisok kész: {#plots} bázis, fejlesztés {GameConfig.BaseLevels[1].slots}-{GameConfig.GetMaxSlots()} helyig.`)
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

	player:SetAttribute("BaseUsed", #base.goobers)
	return true, nil
end

-- Bázis fejlesztése. A szerver ellenőrzi a pénzt, a szintet és a távolságot.
function BaseService.TryUpgrade(player: Player): (boolean, string?)
	local base = bases[player]
	if not base then
		return false, "You have no base yet."
	end

	local nextLevel = base.level + 1
	local nextInfo = GameConfig.BaseLevels[nextLevel]
	if not nextInfo then
		tell(player, "Your base is already at max level.")
		return false, "Your base is already at max level."
	end

	local position = getPlayerPosition(player)
	if position then
		local distance = (base.plot.upgradeBoard.Position - position).Magnitude
		if distance > UPGRADE_DISTANCE then
			tell(player, "Walk to your UPGRADES board and try again.")
			return false, "Too far away."
		end
	end

	if not EconomyService.CanAfford(player, nextInfo.price) then
		tell(player, `Not enough cash. You need ${GameConfig.FormatNumber(nextInfo.price)}.`)
		return false, "Not enough cash."
	end

	if not EconomyService.TrySpend(player, nextInfo.price) then
		tell(player, "Not enough cash.")
		return false, "Not enough cash."
	end

	base.level = nextLevel
	refresh(base, player)
	DataService.Save(player)

	tell(player, `Base upgraded to level {nextLevel}: {nextInfo.slots} slots.`)
	return true, nil
end

return BaseService

--!strict
-- SNATCH A GOOBER | EconomyService
-- Típus: ModuleScript
-- Hely:  ServerScriptService > Services > EconomyService
--
-- A játékosok pénze. A szerver tárolja, a kliens csak megjeleníti.
-- A pénz a játékos "Cash" attribútumában is látszik, ezért a UI könnyen eléri.
-- A pénz a DataService-en keresztül mentődik.
--
-- Használat:
--   EconomyService.GetCash(player)
--   EconomyService.TrySpend(player, 250)
--   EconomyService.AddCash(player, 100)

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local DataService = require(script.Parent.DataService)

local EconomyService = {}

local cash: { [Player]: number } = {}

local function setCash(player: Player, value: number)
	local whole = math.max(0, math.floor(value))
	cash[player] = whole
	player:SetAttribute("Cash", whole)
end

-- Belépéskor megvárja a mentést, és onnan hozza a pénzt.
local function onPlayerAdded(player: Player)
	local data = DataService.WaitForData(player)
	local startValue = if data then data.cash else GameConfig.StartingCash
	setCash(player, startValue)
end

function EconomyService.Init()
	Players.PlayerAdded:Connect(function(player)
		task.spawn(onPlayerAdded, player)
	end)

	Players.PlayerRemoving:Connect(function(player)
		cash[player] = nil
	end)

	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	-- Mentéskor ide írjuk a friss pénzt.
	DataService.RegisterProvider("Cash", function(player: Player, data: DataService.PlayerData)
		local current = cash[player]
		if current then
			data.cash = current
		end
	end)

	print(`[Goober] Gazdaság kész. Kezdőpénz: ${GameConfig.FormatNumber(GameConfig.StartingCash)}.`)
end

function EconomyService.GetCash(player: Player): number
	return cash[player] or 0
end

function EconomyService.CanAfford(player: Player, amount: number): boolean
	return (cash[player] or 0) >= amount
end

-- Ha van elég pénz, levonja és igazat ad. Ha nincs, hamisat ad és nem nyúl a pénzhez.
function EconomyService.TrySpend(player: Player, amount: number): boolean
	local price = math.max(0, math.floor(amount))
	local current = cash[player] or 0

	if current < price then
		return false
	end

	setCash(player, current - price)
	return true
end

function EconomyService.AddCash(player: Player, amount: number)
	setCash(player, (cash[player] or 0) + math.max(0, amount))
end

return EconomyService

--!strict
-- SNATCH A GOOBER | PurchaseService
-- Típus: ModuleScript
-- Hely:  ServerScriptService > Services > PurchaseService
--
-- A szalagon álló Goober megvásárlása. A szerver mindent ellenőriz:
--   1. nem kér-e túl gyakran (rate limit),
--   2. létezik-e még az a Goober a szalagon,
--   3. elég közel áll-e a játékos a szalaghoz,
--   4. van-e elég pénze,
--   5. van-e szabad hely a bázisán.
-- Csak ezután vonja le a pénzt, és teszi be a Goobert a bázisra.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))
local GooberConfig = require(Shared:WaitForChild("GooberConfig"))

local DataService = require(script.Parent.DataService)
local RemoteService = require(script.Parent.RemoteService)
local ConveyorService = require(script.Parent.ConveyorService)
local BaseService = require(script.Parent.BaseService)
local EconomyService = require(script.Parent.EconomyService)

local PurchaseService = {}

local notifyEvent: RemoteEvent? = nil

local function tell(player: Player, text: string)
	local event = notifyEvent
	if event then
		event:FireClient(player, text)
	end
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
	if rootPart then
		return rootPart.Position
	end

	return nil
end

local function tryBuy(player: Player, beltId: number)
	if not DataService.IsLoaded(player) then
		tell(player, "Your save is still loading. Try again in a moment.")
		return
	end

	local item = ConveyorService.GetItem(beltId)
	if not item then
		tell(player, "That Goober is already gone.")
		return
	end

	local position = getPlayerPosition(player)
	if not position then
		return
	end

	-- Távolság-ellenőrzés: a játékosnak a szalag mellett kell állnia.
	local distance = (item.model:GetPivot().Position - position).Magnitude
	if distance > GameConfig.Conveyor.BuyDistance then
		tell(player, "Too far away. Walk to the belt and click again.")
		return
	end

	if not EconomyService.CanAfford(player, item.price) then
		tell(player, `Not enough cash. You need ${GameConfig.FormatNumber(item.price)}.`)
		return
	end

	local canPlace, placeReason = BaseService.CanPlaceGoober(player)
	if not canPlace then
		tell(player, placeReason or "Your base is full.")
		return
	end

	if not EconomyService.TrySpend(player, item.price) then
		tell(player, "Not enough cash.")
		return
	end

	-- Ha közben valaki más elvitte, a pénzt visszakapod.
	if not ConveyorService.RemoveItem(beltId) then
		EconomyService.AddCash(player, item.price)
		tell(player, "That Goober is already gone.")
		return
	end

	local placed, failReason = BaseService.PlaceGoober(player, item.gooberId, item.mutation, item.price)
	if not placed then
		EconomyService.AddCash(player, item.price)
		tell(player, failReason or "Could not place the Goober.")
		return
	end

	local goober = GooberConfig.Get(item.gooberId)
	local name = if goober then goober.name else item.gooberId
	local prefix = if item.mutation == "Normal" then "" else string.upper(item.mutation) .. " "
	tell(player, `Bought {prefix}{name} for ${GameConfig.FormatNumber(item.price)}.`)
end

function PurchaseService.Init()
	notifyEvent = RemoteService.Get("Notify")

	RemoteService.Get("BuyBeltItem").OnServerEvent:Connect(function(player: Player, beltId: unknown)
		if typeof(beltId) ~= "number" then
			return
		end

		if not RemoteService.AllowRequest(player, "BuyBeltItem") then
			return
		end

		tryBuy(player, beltId)
	end)

	print(`[Goober] Vásárlás kész. Vásárlási távolság: {GameConfig.Conveyor.BuyDistance} stud.`)
end

return PurchaseService

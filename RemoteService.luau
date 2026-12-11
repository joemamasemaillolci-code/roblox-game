--!strict
-- SNATCH A GOOBER | RemoteService
-- Típus: ModuleScript
-- Hely:  ServerScriptService > Services > RemoteService
--
-- Ez a fájl hozza létre a ReplicatedStorage > Remotes mappát és az eseményeket.
-- A kliens és a szerver csak ezeken keresztül beszél egymással.
--
-- Használat más szolgáltatásból:
--   local RemoteService = require(script.Parent.RemoteService)
--   RemoteService.Get("BuyBeltItem"):FireClient(player, ...)
--   RemoteService.Get("Notify"):FireAllClients("Szia!")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameConfig = require(Shared:WaitForChild("GameConfig"))

local FOLDER_NAME = "Remotes"

-- Kliens -> szerver kérések. A nevük megegyezik a GameConfig.RateLimits kulcsaival,
-- így a későbbi szolgáltatások ugyanazt a nevet használhatják.
local REQUESTS = {
	"ClientReady",
	"BuyBeltItem",
	"SellGoober",
	"BuyUpgrade",
	"MoveGoober",
	"Bonk",
	"Rebirth",
	"ClaimReward",
	"SetSetting",
}

-- Szerver -> kliens üzenetek
local MESSAGES = {
	"Notify",
}

-- Kliens -> szerver kérés, ami azonnali választ is vár
local FUNCTIONS = {
	"RequestState",
}

local RemoteService = {}

local remotes: Folder? = nil

-- Kérés-számláló játékosonként, hogy senki ne tudja elárasztani a szervert.
local buckets: { [Player]: { [string]: { tokens: number, updated: number } } } = {}

function RemoteService.AllowRequest(player: Player, name: string): boolean
	local limit: { burst: number, perSecond: number }? = (GameConfig.RateLimits :: any)[name]
	if not limit then
		return true
	end

	local playerBuckets = buckets[player]
	if not playerBuckets then
		playerBuckets = {}
		buckets[player] = playerBuckets
	end

	local bucket = playerBuckets[name]
	local now = os.clock()
	if not bucket then
		bucket = { tokens = limit.burst, updated = now }
		playerBuckets[name] = bucket
	end

	bucket.tokens = math.min(limit.burst, bucket.tokens + (now - bucket.updated) * limit.perSecond)
	bucket.updated = now

	if bucket.tokens < 1 then
		return false
	end

	bucket.tokens -= 1
	return true
end

function RemoteService.Init()
	Players.PlayerRemoving:Connect(function(player)
		buckets[player] = nil
	end)

	local existing = ReplicatedStorage:FindFirstChild(FOLDER_NAME)

	if existing and not existing:IsA("Folder") then
		warn(`[Goober] A ReplicatedStorage.{FOLDER_NAME} nem mappa volt, ezért lecseréltem.`)
		existing:Destroy()
		existing = nil
	end

	local folder: Folder
	if existing then
		folder = existing :: Folder
	else
		local created = Instance.new("Folder")
		created.Name = FOLDER_NAME
		created.Parent = ReplicatedStorage
		folder = created
	end

	-- Ha egy esemény már létezik, nem hozzuk létre újra (nehogy megszakadjon egy kapcsolat).
	for _, name in REQUESTS do
		if not folder:FindFirstChild(name) then
			local event = Instance.new("RemoteEvent")
			event.Name = name
			event.Parent = folder
		end
	end

	for _, name in MESSAGES do
		if not folder:FindFirstChild(name) then
			local event = Instance.new("RemoteEvent")
			event.Name = name
			event.Parent = folder
		end
	end

	for _, name in FUNCTIONS do
		if not folder:FindFirstChild(name) then
			local fn = Instance.new("RemoteFunction")
			fn.Name = name
			fn.Parent = folder
		end
	end

	remotes = folder

	print(`[Goober] Remotes kész: {#REQUESTS} kérés, {#MESSAGES} üzenet, {#FUNCTIONS} függvény.`)
end

local function findRemote(name: string): Instance
	local folder = remotes or ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	assert(folder, `[Goober] Hiányzik a ReplicatedStorage.{FOLDER_NAME} mappa. Futott már a RemoteService.Init?`)

	local remote = folder:FindFirstChild(name)
	assert(remote, `[Goober] Nincs ilyen RemoteEvent: {name}. Ellenőrizd a RemoteService listáját.`)
	return remote
end

-- Kliens -> szerver vagy szerver -> kliens esemény
function RemoteService.Get(name: string): RemoteEvent
	local remote = findRemote(name)
	assert(remote:IsA("RemoteEvent"), `[Goober] A(z) {name} nem RemoteEvent.`)
	return remote
end

-- Kérés, ami választ is ad
function RemoteService.GetFunction(name: string): RemoteFunction
	local remote = findRemote(name)
	assert(remote:IsA("RemoteFunction"), `[Goober] A(z) {name} nem RemoteFunction.`)
	return remote
end

return RemoteService

--!strict
-- SNATCH A GOOBER | Main
-- Típus: Script (szerver)
-- Hely:  ServerScriptService > Main
--
-- Elindítja a szolgáltatásokat a Services mappából. Ami még nincs megírva, azt kihagyja,
-- ezért ezt a fájlt a későbbi csomagoknál nem kell módosítani.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerScriptService = game:GetService("ServerScriptService")

-- Ebben a sorrendben indulnak
local ORDER = {
	"RemoteService",
	"DataService",
	"MapService",
	"EconomyService",
	"GooberService",
	"ConveyorService",
	"PurchaseService",
	"BaseService",
	"IncomeService",
	"StealService",
	"RebirthService",
	"RewardService",
	"EventService",
	"MonetizationService",
	"LeaderboardService",
}

if not ReplicatedStorage:FindFirstChild("Shared") then
	warn("[Goober] Hiányzik a ReplicatedStorage > Shared mappa!")
end

local servicesFolder = ServerScriptService:WaitForChild("Services")

local loaded: { { name: string, service: any } } = {}

local function describe(message: any): string
	return debug.traceback(tostring(message))
end

for _, name in ORDER do
	local module = servicesFolder:FindFirstChild(name)
	if module and module:IsA("ModuleScript") then
		local ok, result = xpcall(function(): any
			return (require :: any)(module)
		end, describe)

		if ok then
			table.insert(loaded, { name = name, service = result })
		else
			warn(`[Goober] {name}: nem sikerült betölteni.\n{result}`)
		end
	end
end

for _, child in servicesFolder:GetChildren() do
	if not table.find(ORDER, child.Name) then
		warn(`[Goober] Ismeretlen elem a Services mappában (elírt név?): {child.Name}`)
	end
end

-- Először mindegyik felkészül (Init), utána mindegyik elindul (Start)
for _, step in { "Init", "Start" } do
	for _, entry in loaded do
		local callback = entry.service[step]
		if callback then
			local ok, result = xpcall(callback, describe)
			if not ok then
				warn(`[Goober] {entry.name}.{step} hiba:\n{result}`)
			end
		end
	end
end

local names = {}
for _, entry in loaded do
	table.insert(names, entry.name)
end

if #names == 0 then
	warn("[Goober] Egyetlen szolgáltatás sem indult el. Ellenőrizd a Services mappát!")
else
	print(`[Goober] A szerver elindult. Szolgáltatások: {table.concat(names, ", ")}`)
end

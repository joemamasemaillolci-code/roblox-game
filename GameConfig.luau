--!strict
-- SNATCH A GOOBER | GameConfig
-- Típus: ModuleScript
-- Hely:  ReplicatedStorage > Shared > GameConfig
--
-- Itt van a játék minden fontos száma. Ha valamit hangolunk, itt írjuk át.
-- A játékos eszköze is látja ezt a fájlt, de a szerver a saját példányából számol.

local GameConfig = {}

GameConfig.MaxPlayers = 8
GameConfig.StartingCash = 150
GameConfig.SellRatio = 0.5 -- eladáskor a vételár ekkora részét kapod vissza

GameConfig.BaseLevels = {
	{ slots = 10, price = 0 },
	{ slots = 12, price = 5_000 },
	{ slots = 14, price = 50_000 },
	{ slots = 16, price = 500_000 },
	{ slots = 18, price = 5_000_000 },
}

GameConfig.ShieldLevels = {
	{ duration = 60, price = 0 },
	{ duration = 75, price = 25_000 },
	{ duration = 90, price = 250_000 },
}

GameConfig.Shield = {
	RechargeSeconds = 15,
	NewbieSeconds = 120,
	AfterRobbedSeconds = 30,
}

GameConfig.Rebirth = {
	BaseCost = 1_000_000,
	CostGrowth = 3,
	BonusPerRebirth = 0.5,
	KeptRarity = "Secret",
}

GameConfig.CollectionBonuses = {
	{ count = 5, bonus = 0.05 },
	{ count = 10, bonus = 0.10 },
	{ count = 15, bonus = 0.20 },
}

GameConfig.Conveyor = {
	Length = 120,
	Width = 8,
	TopHeight = 2,
	Speed = 5, -- stud / másodperc
	SpawnInterval = 2.5,
	GuaranteeLegendarySeconds = 300,
	GuaranteeMythicSeconds = 1200,
	BuyDistance = 10,
}

GameConfig.Steal = {
	CarryWalkSpeed = 12,
	NormalWalkSpeed = 16,
	TimeLimitSeconds = 60,
	CooldownSeconds = 30,
	SameVictimCooldownSeconds = 180,
}

GameConfig.Data = {
	StoreName = "PlayerData_v1",
	Version = 1,
	AutosaveSeconds = 90,
	LockTimeoutSeconds = 300,
}

-- burst: ennyi kérés fér bele egyszerre, perSecond: ennyi töltődik vissza másodpercenként
GameConfig.RateLimits = {
	ClientReady = { burst = 1, perSecond = 0.2 },
	BuyBeltItem = { burst = 5, perSecond = 3 },
	SellGoober = { burst = 5, perSecond = 3 },
	BuyUpgrade = { burst = 3, perSecond = 2 },
	MoveGoober = { burst = 5, perSecond = 3 },
	Bonk = { burst = 2, perSecond = 1 },
	Rebirth = { burst = 1, perSecond = 0.2 },
	ClaimReward = { burst = 2, perSecond = 1 },
	SetSetting = { burst = 4, perSecond = 2 },
}

GameConfig.Map = {
	PlotCount = 8,
	PlotWidth = 36,
	PlotDepth = 52,
	PlotGap = 8,
	PlotFrontZ = 20, -- a szalag közepétől a bázis bejáratáig
	WallHeight = 12,
	ShowGooberHall = true, -- a 15 Goober kiállítása a térkép végén
}

-- A bázis helyeinek száma mindig a legfelső bázisszintből jön.
-- Így a térkép és a fejlesztések nem csúszhatnak el egymástól.
function GameConfig.GetMaxSlots(): number
	return GameConfig.BaseLevels[#GameConfig.BaseLevels].slots
end

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

-- 1500 -> "1.5K", 3000000 -> "3M"
function GameConfig.FormatNumber(value: number): string
	local whole = math.floor(value)
	if whole < 1000 then
		return tostring(whole)
	end

	local scaled = whole
	local index = 1
	while scaled >= 1000 and index < #SUFFIXES do
		scaled /= 1000
		index += 1
	end

	local text = string.format("%.1f", math.floor(scaled * 10 + 1e-6) / 10)
	text = (string.gsub(text, "%.0$", ""))
	return text .. SUFFIXES[index]
end

return GameConfig

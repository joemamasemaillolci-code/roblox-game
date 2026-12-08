--!strict
-- SNATCH A GOOBER | GooberConfig
-- Típus: ModuleScript
-- Hely:  ReplicatedStorage > Shared > GooberConfig
--
-- A 15 Goober, a ritkaságok és a mutációk. A "chance" százalék, összesen pontosan 100.

export type Rarity = "Common" | "Uncommon" | "Rare" | "Epic" | "Legendary" | "Mythic" | "Secret"
export type Mutation = "Normal" | "Gold" | "Rainbow"

export type RarityInfo = {
	order: number,
	color: Color3,
	stealSeconds: number,
	announce: boolean,
}

export type MutationInfo = {
	chance: number, -- százalék; a Normal a maradék
	priceMultiplier: number,
	incomeMultiplier: number,
}

export type Goober = {
	id: string,
	name: string,
	rarity: Rarity,
	price: number,
	income: number, -- $ / másodperc
	chance: number,
	description: string,
}

local GooberConfig = {}

local rarities: { [string]: RarityInfo } = {
	Common = { order = 1, color = Color3.fromRGB(200, 200, 210), stealSeconds = 2, announce = false },
	Uncommon = { order = 2, color = Color3.fromRGB(90, 220, 90), stealSeconds = 2.5, announce = false },
	Rare = { order = 3, color = Color3.fromRGB(70, 160, 255), stealSeconds = 3, announce = false },
	Epic = { order = 4, color = Color3.fromRGB(180, 90, 255), stealSeconds = 4, announce = false },
	Legendary = { order = 5, color = Color3.fromRGB(255, 190, 40), stealSeconds = 5, announce = true },
	Mythic = { order = 6, color = Color3.fromRGB(255, 60, 90), stealSeconds = 6, announce = true },
	Secret = { order = 7, color = Color3.fromRGB(40, 30, 55), stealSeconds = 8, announce = true },
}
GooberConfig.Rarities = rarities

local mutations: { [string]: MutationInfo } = {
	Normal = { chance = 0, priceMultiplier = 1, incomeMultiplier = 1 },
	Gold = { chance = 1, priceMultiplier = 1.5, incomeMultiplier = 2 },
	Rainbow = { chance = 0.1, priceMultiplier = 2, incomeMultiplier = 3 },
}
GooberConfig.Mutations = mutations

local list: { Goober } = {
	{ id = "soggy_toast", name = "Soggy Toast", rarity = "Common", price = 50, income = 2, chance = 17, description = "Fell into the tea. Still offended." },
	{ id = "sock_goblin", name = "Sock Goblin", rarity = "Common", price = 100, income = 3, chance = 15, description = "Escaped from the washing machine." },
	{ id = "bean_dude", name = "Bean Dude", rarity = "Common", price = 200, income = 5, chance = 13, description = "Stays cool, even when stolen." },
	{ id = "potato_intern", name = "Potato Intern", rarity = "Common", price = 350, income = 8, chance = 10, description = "Works for free. Earns for you." },
	{ id = "moustache_muffin", name = "Moustache Muffin", rarity = "Uncommon", price = 750, income = 13, chance = 11, description = "Says his moustache is a separate person." },
	{ id = "disco_pickle", name = "Disco Pickle", rarity = "Uncommon", price = 1_500, income = 22, chance = 8, description = "Nobody can stop the dancing." },
	{ id = "grumpy_teabag", name = "Grumpy Teabag", rarity = "Uncommon", price = 3_000, income = 38, chance = 6, description = "Has been dunked way too many times." },
	{ id = "plunger_wizard", name = "Plunger Wizard", rarity = "Rare", price = 7_500, income = 75, chance = 5, description = "Ancient mage of the drains." },
	{ id = "cheese_astronaut", name = "Cheese Astronaut", rarity = "Rare", price = 15_000, income = 125, chance = 4, description = "Thought the Moon was a relative." },
	{ id = "sir_wafflebonk", name = "Sir Wafflebonk", rarity = "Rare", price = 30_000, income = 215, chance = 3, description = "A knight as crispy as his honor." },
	{ id = "lava_lamp_larry", name = "Lava Lamp Larry", rarity = "Epic", price = 80_000, income = 450, chance = 3.5, description = "Thinks slowly. Glows beautifully." },
	{ id = "rocket_cabbage", name = "Rocket Cabbage", rarity = "Epic", price = 180_000, income = 850, chance = 2, description = "Refuses to become a salad." },
	{ id = "king_flip_flop", name = "King Flip-Flop", rarity = "Legendary", price = 650_000, income = 2_300, chance = 2, description = "Ruler of the beach. Lost his twin." },
	{ id = "cosmic_dumpling", name = "Cosmic Dumpling", rarity = "Mythic", price = 3_000_000, income = 7_500, chance = 0.45, description = "Forgotten in space. Came back wise." },
	{ id = "void_fridge", name = "The Void Fridge", rarity = "Secret", price = 20_000_000, income = 35_000, chance = 0.05, description = "Nobody dared to open it." },
}
GooberConfig.List = list

local byId: { [string]: Goober } = {}
local totalChance = 0
for _, goober in list do
	byId[goober.id] = goober
	totalChance += goober.chance
end
assert(math.abs(totalChance - 100) < 0.001, "[Goober] A megjelenési esélyek összege nem 100%!")

function GooberConfig.Get(id: string): Goober?
	return byId[id]
end

function GooberConfig.GetPrice(goober: Goober, mutation: Mutation): number
	return math.floor(goober.price * mutations[mutation].priceMultiplier)
end

function GooberConfig.GetIncome(goober: Goober, mutation: Mutation): number
	return goober.income * mutations[mutation].incomeMultiplier
end

return GooberConfig

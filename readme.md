# SNATCH A GOOBER

A Roblox multiplayer meme simulator.

## Game Concept

Players purchase funny collectible characters
from a conveyor belt.

Characters generate passive income when placed
inside the player's base.

Players can steal characters from other players,
upgrade their bases and unlock new content.

## Main Features

- Conveyor belt
- Character spawning
- Character purchasing
- Character collection
- Personal player bases
- Passive income
- Stealing mechanics
- Base protection
- Rebirth system
- Character rarity
- Random server events
- Multiplayer
- Data saving
- Monetization

## Technology

- Roblox Studio
- Roblox Luau
- DataStoreService
- RemoteEvents
- MarketplaceService

## Studio beállítás

A fájlok helye a Roblox Studióban:

```
ReplicatedStorage
└── Shared (Folder)
    ├── GameConfig (ModuleScript)
    ├── GooberConfig (ModuleScript)
    └── GooberFactory (ModuleScript)

ServerScriptService
├── Main (Script)
└── Services (Folder)
    ├── RemoteService (ModuleScript)
    ├── DataService (ModuleScript)
    ├── MapService (ModuleScript)
    ├── EconomyService (ModuleScript)
    ├── ConveyorService (ModuleScript)
    ├── PurchaseService (ModuleScript)
    └── BaseService (ModuleScript)

StarterPlayer
└── StarterPlayerScripts
    └── Client (LocalScript)
```

Fontos:

- A fájl neve a Studióban ne tartalmazzon kiterjesztést.
  Például `GameConfig.luau` → `GameConfig`.
- A `Main` egy sima Script, a többi ModuleScript.
- A `Shared` és a `Services` mappa neve pontosan ez legyen.
- A játékosok számát a Game Settingsben is állítsd 8-ra.

### Első teszt

1. Indíts egy Play tesztet.
2. A bal felső sarokban `$150` látszik.
3. Sétálj a szalaghoz, és kattints egy Gooberre.
   Ha van elég pénz, a Goober a saját bázisodra kerül.
4. Kattints messziről: a szerver visszautasítja ("Too far away").
5. Vásárolj addig, míg el nem fogy a pénz: "Not enough cash" üzenet jön.
6. Töltsd meg a 10 helyet: "Your base is full" üzenet jön.

### Bázis fejlesztés tesztelése

A bázis szintjei és árai a `GameConfig.BaseLevels` táblában vannak:

| Szint | Helyek | Ár |
|---|---|---|
| 1 | 10 | ingyen |
| 2 | 12 | $5K |
| 3 | 14 | $50K |
| 4 | 16 | $500K |
| 5 | 18 | $5M |

Teszt (kevés pénzzel nem lehet fejleszteni):

1. Szerkesztő módban nyisd meg a `GameConfig` fájlt, és állítsd át: `GameConfig.StartingCash = 100000`.
2. Play teszt: a bal felső sarokban `$100K` van.
3. Sétálj a saját bázisod `UPGRADES` táblájához. Megjelenik a prompt: `Level 1 -> 2 | $5K`.
4. Tartsd nyomva az `E` gombot. A pénz csökken, a szürke helyek fehérré válnak, a névtábla alatt ez lesz: `LVL 2 · 12 SLOTS · NEXT $50K`.
5. Távolról ne tudd fejleszteni: „Walk to your UPGRADES board and try again.”
6. Ha nincs elég pénz: „Not enough cash. You need $X.”
7. A legfelső szinten a prompt kikapcsol: `Max level`.
8. A szint mentődik: Stop, majd új Play teszt, és a szint ugyanaz.
9. A teszt után állítsd vissza: `GameConfig.StartingCash = 150`.

### Mentés tesztelése

A DataStore csak akkor működik, ha:

1. a hely közzé van téve (File > Publish to Roblox),
2. be van kapcsolva: Game Settings > Security > **Enable Studio Access to API Services**.

Teszt:

1. Vásárolj 1-2 Goobert, és jegyezd meg a pénzt.
2. Állítsd le a Play tesztet (Stop).
3. Indíts új Play tesztet.
4. A pénz és a Gooberek a bázison vannak.

Fontos: Studio tesztben a DataStore és az éles játék külön tároló, ezért a Studio-ban mentett adat nem látszik az éles szerveren.

Ha az API hozzáférés nincs bekapcsolva, az Output figyelmeztetést ír, és a játék alap adatokkal indul.

## Development

AI-assisted development with Claude.

The game must use original characters,
assets and gameplay elements.

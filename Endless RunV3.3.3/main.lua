-- name: SM64 Endless Run
-- description: Sandbox procedural de exploracion multi-estrella con Doble Semilla, modo Non-Stop, arquetipos vanilla, montanas procedurales, habitantes de la Periferia y Diario.
-- incompatible: gamemode

LEVEL_INF_ARENA = level_register(
    'level_inf_arena_entry',
    COURSE_NONE,
    'SM64 Endless Run',
    'endless',
    28000,
    0x28,
    0x28,
    0x28
)

gLevelValues.entryLevel = LEVEL_INF_ARENA
gLevelValues.disableActs = true
gServerSettings.stayInLevelAfterStar = 2

-- Namespace unico del mod (evita llamadas repetidas a require() en Coop DX)
ER = {}

-- 1. Core (cada archivo se requiere exactamente UNA vez en orden de dependencias)
ER.PRNG       = require("core/prng")
ER.Storage    = require("core/storage")
ER.Net        = require("core/network")

-- 2. World
ER.Objects    = require("world/objects")
ER.Biomes     = require("world/biomes")
ER.Setpieces  = require("world/setpieces")
ER.Mountains  = require("world/mountains")
ER.Topos      = require("world/topologies")
ER.Archetypes = require("world/archetypes")
ER.Npcs       = require("world/npcs")
ER.Hub        = require("world/hub")
ER.WorldGen   = require("world/stars_objects")

-- 3. Systems & UI
ER.LivesRun   = require("systems/lives_run")
ER.HudMenus   = require("ui/hud_menus")

-- Inicializacion ordenada
ER.Storage.init(ER.PRNG)
ER.Net.init(ER.PRNG, ER.Storage)
ER.Mountains.init(ER.PRNG, ER.Objects, ER.Setpieces)
ER.Archetypes.init(ER.PRNG, ER.Objects, ER.Setpieces)
ER.Npcs.init(ER.PRNG, ER.Objects, ER.Setpieces)
ER.Hub.init(ER.PRNG, ER.Objects, ER.Storage)
ER.WorldGen.init(ER.PRNG, ER.Storage, ER.Objects, ER.Biomes, ER.Setpieces, ER.Topos, ER.Archetypes, ER.Npcs, ER.Hub, ER.Mountains)
ER.LivesRun.init(ER.PRNG, ER.Storage, ER.Net, ER.Objects, ER.Biomes, ER.Topos, ER.WorldGen, ER.Archetypes, ER.Npcs, ER.Hub)
ER.HudMenus.init(ER.PRNG, ER.Storage, ER.Net, ER.Objects, ER.Biomes, ER.WorldGen, ER.LivesRun)
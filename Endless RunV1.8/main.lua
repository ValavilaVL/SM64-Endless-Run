-- name: SM64 Endless Run
-- description: Sandbox procedural de exploracion multi-estrella con arquitectura de Doble Semilla, modo Non-Stop y biomas modulares.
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
ER.PRNG      = require("core/prng")
ER.Storage   = require("core/storage")
ER.Net       = require("core/network")

-- 2. World
ER.Objects   = require("world/objects")
ER.Biomes    = require("world/biomes")
ER.Setpieces = require("world/setpieces")
ER.Topos     = require("world/topologies")
ER.WorldGen  = require("world/stars_objects")

-- 3. Systems & UI
ER.LivesRun  = require("systems/lives_run")
ER.HudMenus  = require("ui/hud_menus")

-- Inicializacion ordenada
ER.Storage.init(ER.PRNG)
ER.Net.init(ER.PRNG, ER.Storage)
ER.WorldGen.init(ER.PRNG, ER.Storage, ER.Objects, ER.Biomes, ER.Setpieces, ER.Topos)
ER.LivesRun.init(ER.PRNG, ER.Storage, ER.Net, ER.Objects, ER.Biomes, ER.Topos, ER.WorldGen)
ER.HudMenus.init(ER.PRNG, ER.Storage, ER.Objects, ER.WorldGen, ER.LivesRun)
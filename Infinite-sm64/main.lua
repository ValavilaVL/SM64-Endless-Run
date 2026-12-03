-- name: Infinite Mario 64
-- description: Niveles generados proceduralmente por semilla con modo carrera, brujula, checkpoints, monedas compartidas, enemigos vanilla opcionales y marcador global de estrellas.
-- incompatible: gamemode

LEVEL_INF_ARENA = level_register(
    'level_inf_arena_entry',
    COURSE_NONE,
    'Infinite Mario 64',
    'inf',
    28000,
    0x28,
    0x28,
    0x28
)

gLevelValues.entryLevel = LEVEL_INF_ARENA
gLevelValues.disableActs = true
gServerSettings.stayInLevelAfterStar = 2
-- world/objects.lua
-- Modelos, colisiones fisicas, agua dinamica, rastreo por generacion (activeBuildId)
-- y diagnostico exacto del Surface Pool.

local PRNGMod   = ER.PRNG
local wrap_s16  = PRNGMod.wrap_s16
local clamp_val = PRNGMod.clamp_val

local M = {}

-- Codigos de superficie fisica (oBehParams2ndByte)
M.SURF_DEFAULT = 0
M.SURF_ICE     = 1
M.SURF_SAND    = 2
M.SURF_LAVA    = 3
M.SURF_SLIDE   = 4 -- Solo inf_ramp (pistas de inercia/derrape)

-- Codigos de material visual (oAnimState en GEO_SWITCH_CASE)
M.MAT_GRASS = 0 -- Tambien madera/ruina/viga segun actor
M.MAT_STONE = 1
M.MAT_ICE   = 2
M.MAT_SAND  = 3
M.MAT_LAVA  = 4
M.MAT_VOID  = 5 -- Negro puro sin iluminacion (solo inf_block, fosas sin fondo)

-- Estilos de agua visual (inf_water oAnimState)
M.WATER_COASTAL = 0
M.WATER_DEEP    = 1
M.WATER_ICE     = 2
M.WATER_MURKY   = 3

local SURFACE_NAMES = {
    default = M.SURF_DEFAULT,
    normal  = M.SURF_DEFAULT,
    grass   = M.SURF_DEFAULT,
    stone   = M.SURF_DEFAULT,
    ice     = M.SURF_ICE,
    hielo   = M.SURF_ICE,
    sand    = M.SURF_SAND,
    arena   = M.SURF_SAND,
    lava    = M.SURF_LAVA,
    magma   = M.SURF_LAVA,
    slide   = M.SURF_SLIDE,
}

function M.resolve_surface_code(input)
    if type(input) == "number" then
        return clamp_val(math.floor(input), 0, 4)
    end
    if not input or input == "" then return nil end
    local key = tostring(input):lower():match("^%s*(.-)%s*$")
    if key == "auto" or key == "none" or key == "reset" then
        return nil
    end
    return SURFACE_NAMES[key]
end

function M.surface_name(code)
    if code == M.SURF_ICE then return "ice" end
    if code == M.SURF_SAND then return "sand" end
    if code == M.SURF_LAVA then return "lava" end
    if code == M.SURF_SLIDE then return "slide" end
    return "default"
end

function M.material_for_surface(surfCode, fallbackMat)
    if surfCode == M.SURF_ICE then return M.MAT_ICE end
    if surfCode == M.SURF_SAND then return M.MAT_SAND end
    if surfCode == M.SURF_LAVA then return M.MAT_LAVA end
    return fallbackMat or M.MAT_GRASS
end

-- Modelos de los 11 actores custom
M.E_MODEL_INF_BLOCK   = smlua_model_util_get_id("inf_block_geo")
M.E_MODEL_INF_RAMP    = smlua_model_util_get_id("inf_ramp_geo")
M.E_MODEL_INF_WALL    = smlua_model_util_get_id("inf_wall_geo")
M.E_MODEL_INF_SPIN    = smlua_model_util_get_id("inf_spin_geo")
M.E_MODEL_INF_HILL    = smlua_model_util_get_id("inf_hill_geo")
M.E_MODEL_INF_OCTA    = smlua_model_util_get_id("inf_octa_geo")
M.E_MODEL_INF_TERRAIN = smlua_model_util_get_id("inf_terrain_geo")
M.E_MODEL_INF_CLIFF   = smlua_model_util_get_id("inf_cliff_geo")
M.E_MODEL_INF_BRIDGE  = smlua_model_util_get_id("inf_bridge_geo")
M.E_MODEL_INF_PILLAR  = smlua_model_util_get_id("inf_pillar_geo")
M.E_MODEL_INF_WATER   = smlua_model_util_get_id("inf_water_geo")

-- Colisiones base y variantes fisicas
M.COL_INF_BLOCK       = smlua_collision_util_get("inf_block_collision")
M.COL_INF_BLOCK_ICE   = smlua_collision_util_get("inf_block_ice_collision")
M.COL_INF_BLOCK_SAND  = smlua_collision_util_get("inf_block_sand_collision")
M.COL_INF_BLOCK_LAVA  = smlua_collision_util_get("inf_block_lava_collision")

M.COL_INF_RAMP        = smlua_collision_util_get("inf_ramp_collision")
M.COL_INF_RAMP_SLIDE  = smlua_collision_util_get("inf_ramp_slide_collision")
M.COL_INF_RAMP_ICE    = smlua_collision_util_get("inf_ramp_ice_collision")

M.COL_INF_HILL        = smlua_collision_util_get("inf_hill_collision")
M.COL_INF_HILL_ICE    = smlua_collision_util_get("inf_hill_ice_collision")
M.COL_INF_HILL_SAND   = smlua_collision_util_get("inf_hill_sand_collision")

M.COL_INF_OCTA        = smlua_collision_util_get("inf_octa_collision")
M.COL_INF_OCTA_ICE    = smlua_collision_util_get("inf_octa_ice_collision")
M.COL_INF_OCTA_SAND   = smlua_collision_util_get("inf_octa_sand_collision")
M.COL_INF_OCTA_LAVA   = smlua_collision_util_get("inf_octa_lava_collision")

M.COL_INF_SPIN        = smlua_collision_util_get("inf_spin_collision")
M.COL_INF_SPIN_ICE    = smlua_collision_util_get("inf_spin_ice_collision")

M.COL_INF_WALL        = smlua_collision_util_get("inf_wall_collision")
M.COL_INF_WALL_ICE    = smlua_collision_util_get("inf_wall_ice_collision")
M.COL_INF_WALL_LAVA   = smlua_collision_util_get("inf_wall_lava_collision")

M.COL_INF_TERRAIN      = smlua_collision_util_get("inf_terrain_collision")
M.COL_INF_TERRAIN_ICE  = smlua_collision_util_get("inf_terrain_ice_collision")
M.COL_INF_TERRAIN_SAND = smlua_collision_util_get("inf_terrain_sand_collision")
M.COL_INF_TERRAIN_LAVA = smlua_collision_util_get("inf_terrain_lava_collision")

M.COL_INF_CLIFF       = smlua_collision_util_get("inf_cliff_collision")
M.COL_INF_CLIFF_ICE   = smlua_collision_util_get("inf_cliff_ice_collision")
M.COL_INF_CLIFF_LAVA  = smlua_collision_util_get("inf_cliff_lava_collision")

M.COL_INF_BRIDGE      = smlua_collision_util_get("inf_bridge_collision")
M.COL_INF_BRIDGE_ICE  = smlua_collision_util_get("inf_bridge_ice_collision")

M.COL_INF_PILLAR      = smlua_collision_util_get("inf_pillar_collision")
M.COL_INF_PILLAR_ICE  = smlua_collision_util_get("inf_pillar_ice_collision")

local COLLISION_TABLE = {
    block = {
        [M.SURF_DEFAULT] = M.COL_INF_BLOCK,
        [M.SURF_ICE]     = M.COL_INF_BLOCK_ICE,
        [M.SURF_SAND]    = M.COL_INF_BLOCK_SAND,
        [M.SURF_LAVA]    = M.COL_INF_BLOCK_LAVA,
    },
    ramp = {
        [M.SURF_DEFAULT] = M.COL_INF_RAMP,
        [M.SURF_ICE]     = M.COL_INF_RAMP_ICE,
        [M.SURF_SLIDE]   = M.COL_INF_RAMP_SLIDE,
    },
    hill = {
        [M.SURF_DEFAULT] = M.COL_INF_HILL,
        [M.SURF_ICE]     = M.COL_INF_HILL_ICE,
        [M.SURF_SAND]    = M.COL_INF_HILL_SAND,
    },
    octa = {
        [M.SURF_DEFAULT] = M.COL_INF_OCTA,
        [M.SURF_ICE]     = M.COL_INF_OCTA_ICE,
        [M.SURF_SAND]    = M.COL_INF_OCTA_SAND,
        [M.SURF_LAVA]    = M.COL_INF_OCTA_LAVA,
    },
    spin = {
        [M.SURF_DEFAULT] = M.COL_INF_SPIN,
        [M.SURF_ICE]     = M.COL_INF_SPIN_ICE,
    },
    wall = {
        [M.SURF_DEFAULT] = M.COL_INF_WALL,
        [M.SURF_ICE]     = M.COL_INF_WALL_ICE,
        [M.SURF_LAVA]    = M.COL_INF_WALL_LAVA,
    },
    terrain = {
        [M.SURF_DEFAULT] = M.COL_INF_TERRAIN,
        [M.SURF_ICE]     = M.COL_INF_TERRAIN_ICE,
        [M.SURF_SAND]    = M.COL_INF_TERRAIN_SAND,
        [M.SURF_LAVA]    = M.COL_INF_TERRAIN_LAVA,
    },
    cliff = {
        [M.SURF_DEFAULT] = M.COL_INF_CLIFF,
        [M.SURF_ICE]     = M.COL_INF_CLIFF_ICE,
        [M.SURF_LAVA]    = M.COL_INF_CLIFF_LAVA,
    },
    bridge = {
        [M.SURF_DEFAULT] = M.COL_INF_BRIDGE,
        [M.SURF_ICE]     = M.COL_INF_BRIDGE_ICE,
    },
    pillar = {
        [M.SURF_DEFAULT] = M.COL_INF_PILLAR,
        [M.SURF_ICE]     = M.COL_INF_PILLAR_ICE,
    },
}

function M.get_collision(kind, surfCode)
    local map = COLLISION_TABLE[kind]
    if not map then return M.COL_INF_BLOCK end
    return map[surfCode] or map[M.SURF_DEFAULT]
end

-- Conteo exacto auditado (inf_terrain = 40 tris con paredes laterales, inf_cliff = 20 tris sellado)
M.ARENA_STATIC_TRIS = 44
M.ACTOR_TRI_COUNTS = {
    block   = 12,
    ramp    = 12,
    wall    = 12,
    spin    = 12,
    hill    = 12,
    octa    = 28,
    mover   = 12,
    terrain = 40,
    cliff   = 20,
    bridge  = 16,
    pillar  = 20,
}

M.activeBuildId     = 1
M.trackedLocalObjs  = {}
M.platformData      = {}
M.platformIdSeq     = 0
M.collectedCoins    = {}
M.collectedRedCoins = {}
M.collectedSecrets  = {}
M.collectedStars    = {}
M.mainStarPos       = { x = 0, y = 400, z = 0 }
M.worldTick         = 0
M.activeWaterLevel  = nil
M.activeWaterStyle  = M.WATER_COASTAL

M.callbacks = {
    onCoinTouch       = nil,
    onRedCoinTouch    = nil,
    onSecretTouch     = nil,
    onStarTouch       = nil,
    onBonusStarTouch  = nil,
    onMasterStarTouch = nil,
}

function M.count_collected(tbl)
    local c = 0
    for _, v in pairs(tbl) do
        if v then c = c + 1 end
    end
    return c
end

local function noop_setup(_) end

local SURFACE_OBJ_FLAGS = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_COMPUTE_DIST_TO_MARIO

-- Etiqueta y registra cada objeto local para borrado instantaneo y auto-despawn entre semillas
function M.track_local_obj(o, kind)
    if not o then return end
    o.oAction = M.activeBuildId
    table.insert(M.trackedLocalObjs, { obj = o, kind = kind or "misc" })
end

function M.apply_col_dist(o, halfX, halfZ)
    if not o then return end
    local rad = math.sqrt((halfX or 250) * (halfX or 250) + (halfZ or 250) * (halfZ or 250))
    o.oCollisionDistance = clamp_val(rad + 2250, 2600, 8200)
end

function M.configure_surface_obj(o, kind, surfCode, matCode, halfX, halfZ, trackKind)
    local sc = surfCode or M.SURF_DEFAULT
    o.oBehParams2ndByte = sc
    o.oAnimState        = matCode or M.MAT_GRASS
    o.collisionData     = M.get_collision(kind, sc)
    M.apply_col_dist(o, halfX, halfZ)
    M.track_local_obj(o, trackKind or kind)
end

-- Helpers comunes para superficies estaticas con auto-limpieza garantizada
local function init_static_surface(o, kind, defaultColDist)
    o.oFlags = SURFACE_OBJ_FLAGS
    if o.oAction == 0 then
        o.oAction = M.activeBuildId
    end
    o.collisionData = M.get_collision(kind, o.oBehParams2ndByte or M.SURF_DEFAULT)
    if (o.oCollisionDistance or 0) < 2400 then
        o.oCollisionDistance = defaultColDist
    end
    o.oDrawingDistance = 30000
end

local function loop_static_surface(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    load_object_collision_model()
end

-- 1..9) Superficies estaticas
local function bhv_inf_block_init(o)   init_static_surface(o, "block",   2800) end
local function bhv_inf_ramp_init(o)    init_static_surface(o, "ramp",    2800) end
local function bhv_inf_hill_init(o)    init_static_surface(o, "hill",    3200) end
local function bhv_inf_octa_init(o)    init_static_surface(o, "octa",    3200) end
local function bhv_inf_wall_init(o)    init_static_surface(o, "wall",    3000) end
local function bhv_inf_terrain_init(o) init_static_surface(o, "terrain", 4800) end
local function bhv_inf_cliff_init(o)   init_static_surface(o, "cliff",   4800) end
local function bhv_inf_bridge_init(o)  init_static_surface(o, "bridge",  3400) end
local function bhv_inf_pillar_init(o)  init_static_surface(o, "pillar",  3000) end

-- 10) Plataforma giratoria determinista (0 slots de red)
local function bhv_inf_spin_init(o)
    init_static_surface(o, "spin", 3000)
end
local function bhv_inf_spin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local baseYaw = o.oHomeX
    local angVel  = o.oHomeY
    if angVel ~= 0 then
        local targetYaw = wrap_s16(baseYaw + M.worldTick * angVel)
        local deltaYaw  = wrap_s16(targetYaw - o.oFaceAngleYaw)
        o.oAngleVelYaw  = clamp_val(deltaYaw, -320, 320)
        o.oFaceAngleYaw = targetYaw
        o.oMoveAngleYaw = targetYaw
    else
        o.oAngleVelYaw = 0
    end
    load_object_collision_model()
end

-- 11) Plataforma movil oscilante determinista (0 slots de red)
local function bhv_inf_mover_init(o)
    init_static_surface(o, "block", 3200)
end
local function bhv_inf_mover_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local data = M.platformData[o.oBehParams]
    if data and data.kind == "mover" and data.speed ~= nil then
        local offset = math.sin(M.worldTick * data.speed + data.phase) * data.amp
        local nextX = o.oHomeX + data.dirX * offset
        local nextY = o.oHomeY + data.dirY * offset
        local nextZ = o.oHomeZ + data.dirZ * offset

        o.oVelX = clamp_val(nextX - o.oPosX, -45, 45)
        o.oVelY = clamp_val(nextY - o.oPosY, -45, 45)
        o.oVelZ = clamp_val(nextZ - o.oPosZ, -45, 45)
        o.oPosX = nextX
        o.oPosY = nextY
        o.oPosZ = nextZ
    else
        o.oVelX = 0
        o.oVelY = 0
        o.oVelZ = 0
    end
    load_object_collision_model()
end

-- 12) Plano visual de agua translucida (0 tris de colision, sincronizado con COL_WATER_BOX)
local function bhv_inf_water_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then
        o.oAction = M.activeBuildId
    end
    o.oDrawingDistance = 32767
end
local function bhv_inf_water_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    o.oPosY = o.oHomeY
end

-- 13) Moneda amarilla
local function bhv_inf_coin_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 15000
end
local function bhv_inf_coin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local cid = o.oBehParams
    if M.collectedCoins[cid] then
        obj_mark_for_deletion(o)
        return
    end

    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0800)

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = (m.pos.y + 80) - o.oPosY
    local dz = m.pos.z - o.oPosZ

    if (dx * dx + dy * dy + dz * dz) < (115 * 115) then
        M.collectedCoins[cid] = true
        m.numCoins = m.numCoins + 1
        m.healCounter = m.healCounter + 4
        play_sound(SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
        if M.callbacks.onCoinTouch then
            M.callbacks.onCoinTouch(m, o, cid)
        end
        obj_mark_for_deletion(o)
    end
end

-- 13b) Moneda Azul (+5)
local function bhv_inf_blue_coin_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 16000
end
local function bhv_inf_blue_coin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local cid = o.oBehParams
    if M.collectedCoins[cid] then
        obj_mark_for_deletion(o)
        return
    end

    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0A00)

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = (m.pos.y + 80) - o.oPosY
    local dz = m.pos.z - o.oPosZ

    if (dx * dx + dy * dy + dz * dz) < (122 * 122) then
        M.collectedCoins[cid] = true
        m.numCoins = m.numCoins + 5
        m.healCounter = m.healCounter + 20
        play_sound(SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
        if M.callbacks.onCoinTouch then
            M.callbacks.onCoinTouch(m, o, cid)
        end
        obj_mark_for_deletion(o)
    end
end

-- 13c) Moneda Roja (+2)
local function bhv_inf_red_coin_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 18000
end
local function bhv_inf_red_coin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local rid = o.oBehParams
    if M.collectedRedCoins[rid] then
        obj_mark_for_deletion(o)
        return
    end

    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0900)

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = (m.pos.y + 80) - o.oPosY
    local dz = m.pos.z - o.oPosZ

    if (dx * dx + dy * dy + dz * dz) < (124 * 124) then
        M.collectedRedCoins[rid] = true
        m.numCoins = m.numCoins + 2
        m.healCounter = m.healCounter + 8
        local snd = SOUND_MENU_COLLECT_RED_COIN or SOUND_GENERAL_COIN
        play_sound(snd, m.marioObj.header.gfx.cameraToObject)
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
        if M.callbacks.onRedCoinTouch then
            M.callbacks.onRedCoinTouch(m, o, rid, M.count_collected(M.collectedRedCoins))
        end
        obj_mark_for_deletion(o)
    end
end

-- 13d) Secreto Oculto (5 Secretos)
local function bhv_inf_secret_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 18000
    obj_scale(o, 1.85)
end
local function bhv_inf_secret_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local sid = o.oBehParams
    if M.collectedSecrets[sid] then
        obj_mark_for_deletion(o)
        return
    end

    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0C00)
    o.oPosY = o.oHomeY + math.sin((M.worldTick + sid * 11) * 0.14) * 16
    if (M.worldTick % 18) == (sid % 18) then
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
    end

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = (m.pos.y + 80) - o.oPosY
    local dz = m.pos.z - o.oPosZ

    if (dx * dx + dy * dy + dz * dz) < (135 * 135) then
        M.collectedSecrets[sid] = true
        local snd = SOUND_MENU_COLLECT_SECRET or SOUND_GENERAL_COIN
        play_sound(snd, m.marioObj.header.gfx.cameraToObject)
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
        if M.callbacks.onSecretTouch then
            M.callbacks.onSecretTouch(m, o, sid, M.count_collected(M.collectedSecrets))
        end
        obj_mark_for_deletion(o)
    end
end

-- 14) Estrella de Exploracion Non-Stop
local function bhv_inf_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 30000
end
local function bhv_inf_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local starId = o.oBehParams
    if starId <= 0 then starId = 1 end

    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0600)
    o.oPosY = o.oHomeY + math.sin(M.worldTick * 0.1) * 18

    if M.collectedStars[starId] then return end

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = (m.pos.y + 80) - o.oPosY
    local dz = m.pos.z - o.oPosZ

    if (dx * dx + dy * dy + dz * dz) < (135 * 135) then
        M.collectedStars[starId] = true
        if M.callbacks.onStarTouch then
            M.callbacks.onStarTouch(m, o, starId)
        end
        obj_mark_for_deletion(o)
    end
end

-- 15) Estrella de Recompensa Dinamica
local function bhv_inf_bonus_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 20000
end
local function bhv_inf_bonus_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0A00)

    if o.oTimer < 20 then
        local t = o.oTimer / 20.0
        o.oPosY = (o.oHomeY - 150) + (150 * t)
        if (o.oTimer % 4) == 0 then
            spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
        end
        return
    end

    o.oPosY = o.oHomeY + math.sin(M.worldTick * 0.14) * 16

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = (m.pos.y + 80) - o.oPosY
    local dz = m.pos.z - o.oPosZ

    if (dx * dx + dy * dy + dz * dz) < (135 * 135) then
        if M.callbacks.onBonusStarTouch then
            M.callbacks.onBonusStarTouch(m, o, o.oBehParams)
        end
        obj_mark_for_deletion(o)
    end
end

-- 16) Estrella Maestra
local function bhv_inf_master_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 30000
    obj_scale(o, 1.45)
end
local function bhv_inf_master_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0D00)

    if (o.oTimer % 3) == 0 then
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
    end

    if o.oTimer < 24 then
        local t = o.oTimer / 24.0
        o.oPosY = (o.oHomeY - 170) + (170 * t)
        return
    end

    o.oPosY = o.oHomeY + math.sin(M.worldTick * 0.12) * 20

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = (m.pos.y + 80) - o.oPosY
    local dz = m.pos.z - o.oPosZ

    if (dx * dx + dy * dy + dz * dz) < (150 * 150) then
        if M.callbacks.onMasterStarTouch then
            M.callbacks.onMasterStarTouch(m, o)
        end
        obj_mark_for_deletion(o)
    end
end

M.id_bhvInfBlock      = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_block_init,       loop_static_surface,     "bhvInfBlock")
M.id_bhvInfRamp       = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_ramp_init,        loop_static_surface,     "bhvInfRamp")
M.id_bhvInfHill       = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_hill_init,        loop_static_surface,     "bhvInfHill")
M.id_bhvInfOcta       = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_octa_init,        loop_static_surface,     "bhvInfOcta")
M.id_bhvInfWall       = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_wall_init,        loop_static_surface,     "bhvInfWall")
M.id_bhvInfTerrain    = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_terrain_init,     loop_static_surface,     "bhvInfTerrain")
M.id_bhvInfCliff      = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_cliff_init,       loop_static_surface,     "bhvInfCliff")
M.id_bhvInfBridge     = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_bridge_init,      loop_static_surface,     "bhvInfBridge")
M.id_bhvInfPillar     = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_pillar_init,      loop_static_surface,     "bhvInfPillar")
M.id_bhvInfSpin       = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_spin_init,        bhv_inf_spin_loop,       "bhvInfSpin")
M.id_bhvInfMover      = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_mover_init,       bhv_inf_mover_loop,      "bhvInfMover")
M.id_bhvInfWater      = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, true, bhv_inf_water_init,       bhv_inf_water_loop,      "bhvInfWater")
M.id_bhvInfCoin       = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_coin_init,        bhv_inf_coin_loop,       "bhvInfCoin")
M.id_bhvInfBlueCoin   = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_blue_coin_init,   bhv_inf_blue_coin_loop,  "bhvInfBlueCoin")
M.id_bhvInfRedCoin    = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_red_coin_init,    bhv_inf_red_coin_loop,   "bhvInfRedCoin")
M.id_bhvInfSecret     = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_secret_init,      bhv_inf_secret_loop,     "bhvInfSecret")
M.id_bhvInfStar       = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_star_init,        bhv_inf_star_loop,       "bhvInfStar")
M.id_bhvInfBonusStar  = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_bonus_star_init,  bhv_inf_bonus_star_loop, "bhvInfBonusStar")
M.id_bhvInfMasterStar = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_master_star_init, bhv_inf_master_star_loop,"bhvInfMasterStar")

local ALL_CUSTOM_BHVS = {
    M.id_bhvInfBlock, M.id_bhvInfRamp, M.id_bhvInfHill, M.id_bhvInfOcta, M.id_bhvInfWall,
    M.id_bhvInfTerrain, M.id_bhvInfCliff, M.id_bhvInfBridge, M.id_bhvInfPillar,
    M.id_bhvInfSpin, M.id_bhvInfMover, M.id_bhvInfWater,
    M.id_bhvInfCoin, M.id_bhvInfBlueCoin, M.id_bhvInfRedCoin, M.id_bhvInfSecret,
    M.id_bhvInfStar, M.id_bhvInfBonusStar, M.id_bhvInfMasterStar,
}

-- Limpieza total garantizada (incrementa activeBuildId + borra referencias directas + resetea agua)
function M.clear_all_local_objects()
    M.activeBuildId = M.activeBuildId + 1
    if M.activeBuildId > 1000000000 then
        M.activeBuildId = 1
    end

    for _, entry in ipairs(M.trackedLocalObjs) do
        local o = entry.obj
        if o ~= nil and o.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
            obj_mark_for_deletion(o)
        end
    end
    M.trackedLocalObjs = {}

    for _, bhvId in ipairs(ALL_CUSTOM_BHVS) do
        if bhvId then
            local o = obj_get_first_with_behavior_id(bhvId)
            while o ~= nil do
                local nxt = obj_get_next_with_same_behavior_id(o)
                obj_mark_for_deletion(o)
                o = nxt
            end
        end
    end

    -- Secar COL_WATER_BOX antes de la siguiente semilla
    M.activeWaterLevel = nil
    if set_water_level then
        set_water_level(0, -10000, false)
    elseif gEnvironmentRegions then
        gEnvironmentRegions[6] = -10000
    end
end

-- Sincronizacion de agua fisica (COL_WATER_BOX ID 0) + plano visual inf_water
function M.apply_water_level(levelY, style)
    for _, entry in ipairs(M.trackedLocalObjs) do
        if entry.kind == "water" and entry.obj and entry.obj.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
            obj_mark_for_deletion(entry.obj)
        end
    end

    local physY = (levelY ~= nil) and math.floor(levelY) or -10000
    M.activeWaterLevel = levelY
    M.activeWaterStyle = style or M.WATER_COASTAL

    if set_water_level then
        set_water_level(0, physY, false)
    elseif gEnvironmentRegions then
        gEnvironmentRegions[6] = physY
    end

    if levelY ~= nil and M.E_MODEL_INF_WATER and M.E_MODEL_INF_WATER ~= E_MODEL_NONE then
        spawn_non_sync_object(M.id_bhvInfWater, M.E_MODEL_INF_WATER, 0, physY, 0, function(o)
            o.oHomeY     = physY
            o.oAnimState = M.activeWaterStyle
            obj_scale_xyz(o, 2.05, 1.0, 2.05) -- Cubre +-8200u sin huecos
            M.track_local_obj(o, "water")
        end)
    end
end

-- Diagnostico exacto para /stats basado en trackedLocalObjs (funciona en PC y Android)
function M.collect_runtime_stats()
    local m = gMarioStates[0]
    local totalSurfaceObjs  = 0
    local loadedSurfaceObjs = 0
    local totalTrisEst      = 0
    local activeTrisEst     = 0
    local byType            = {}

    for _, entry in ipairs(M.trackedLocalObjs) do
        local o = entry.obj
        local key = entry.kind
        local trisPerObj = M.ACTOR_TRI_COUNTS[key]
        if trisPerObj and o ~= nil and o.activeFlags ~= ACTIVE_FLAG_DEACTIVATED and o.oAction == M.activeBuildId then
            byType[key] = (byType[key] or 0) + 1
            totalSurfaceObjs = totalSurfaceObjs + 1
            totalTrisEst = totalTrisEst + trisPerObj

            local dx = m.pos.x - o.oPosX
            local dy = m.pos.y - o.oPosY
            local dz = m.pos.z - o.oPosZ
            local distSq = dx * dx + dy * dy + dz * dz
            local colDist = o.oCollisionDistance or 2800
            if distSq <= (colDist * colDist) then
                loadedSurfaceObjs = loadedSurfaceObjs + 1
                activeTrisEst = activeTrisEst + trisPerObj
            end
        end
    end

    local totalActiveObjs = 0
    if obj_get_first and obj_get_next and NUM_OBJ_LISTS then
        for list = 0, NUM_OBJ_LISTS - 1 do
            local o = obj_get_first(list)
            while o ~= nil do
                if o.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
                    totalActiveObjs = totalActiveObjs + 1
                end
                o = obj_get_next(o)
            end
        end
    end

    return {
        totalActiveObjs   = totalActiveObjs,
        totalSurfaceObjs  = totalSurfaceObjs,
        loadedSurfaceObjs = loadedSurfaceObjs,
        totalTrisEst      = totalTrisEst,
        activeTrisEst     = activeTrisEst,
        byType            = byType,
    }
end

return M
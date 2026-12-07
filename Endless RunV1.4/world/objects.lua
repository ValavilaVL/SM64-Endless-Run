-- world/objects.lua
-- Modelos, colisiones, behaviors custom de SM64 Endless Run y diagnostico del Surface Pool.

local PRNGMod   = ER.PRNG
local wrap_s16  = PRNGMod.wrap_s16
local clamp_val = PRNGMod.clamp_val

local M = {}

-- Modelos y colisiones de los 6 actores custom actuales
M.E_MODEL_INF_BLOCK = smlua_model_util_get_id("inf_block_geo")
M.E_MODEL_INF_RAMP  = smlua_model_util_get_id("inf_ramp_geo")
M.E_MODEL_INF_WALL  = smlua_model_util_get_id("inf_wall_geo")
M.E_MODEL_INF_SPIN  = smlua_model_util_get_id("inf_spin_geo")
M.E_MODEL_INF_HILL  = smlua_model_util_get_id("inf_hill_geo")
M.E_MODEL_INF_OCTA  = smlua_model_util_get_id("inf_octa_geo")

M.COL_INF_BLOCK = smlua_collision_util_get("inf_block_collision")
M.COL_INF_RAMP  = smlua_collision_util_get("inf_ramp_collision")
M.COL_INF_WALL  = smlua_collision_util_get("inf_wall_collision")
M.COL_INF_SPIN  = smlua_collision_util_get("inf_spin_collision")
M.COL_INF_HILL  = smlua_collision_util_get("inf_hill_collision")
M.COL_INF_OCTA  = smlua_collision_util_get("inf_octa_collision")

-- Conteo exacto auditado en Lote 2.2 (inf_collision.inc.c + inf_arena = 44 tris estaticos)
M.ARENA_STATIC_TRIS = 44
M.ACTOR_TRI_COUNTS = {
    block = 12,
    ramp  = 8,
    wall  = 12,
    spin  = 12,
    hill  = 12,
    octa  = 28,
    mover = 12,
}

M.platformData   = {}
M.platformIdSeq  = 0
M.collectedCoins    = {}
M.collectedRedCoins = {}
M.collectedSecrets  = {}
M.collectedStars    = {}
M.mainStarPos       = { x = 0, y = 400, z = 0 }
M.worldTick         = 0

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

function M.apply_col_dist(o, halfX, halfZ)
    if not o then return end
    local rad = math.sqrt((halfX or 250) * (halfX or 250) + (halfZ or 250) * (halfZ or 250))
    o.oCollisionDistance = clamp_val(rad + 1950, 2400, 5600)
end

-- 1) Bloque estatico
local function bhv_inf_block_init(o)
    o.oFlags = SURFACE_OBJ_FLAGS
    o.collisionData = M.COL_INF_BLOCK
    o.oCollisionDistance = 2800
    o.oDrawingDistance = 30000
end
local function bhv_inf_block_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    load_object_collision_model()
end

-- 2) Rampa estatica
local function bhv_inf_ramp_init(o)
    o.oFlags = SURFACE_OBJ_FLAGS
    o.collisionData = M.COL_INF_RAMP
    o.oCollisionDistance = 2600
    o.oDrawingDistance = 30000
end
local function bhv_inf_ramp_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    load_object_collision_model()
end

-- 3) Colina / Pendiente ancha de suelo
local function bhv_inf_hill_init(o)
    o.oFlags = SURFACE_OBJ_FLAGS
    o.collisionData = M.COL_INF_HILL
    o.oCollisionDistance = 3000
    o.oDrawingDistance = 30000
end
local function bhv_inf_hill_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    load_object_collision_model()
end

-- 4) Plataforma / Torre octagonal
local function bhv_inf_octa_init(o)
    o.oFlags = SURFACE_OBJ_FLAGS
    o.collisionData = M.COL_INF_OCTA
    o.oCollisionDistance = 3000
    o.oDrawingDistance = 30000
end
local function bhv_inf_octa_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    load_object_collision_model()
end

-- 5) Muro de wall-kick
local function bhv_inf_wall_init(o)
    o.oFlags = SURFACE_OBJ_FLAGS
    o.collisionData = M.COL_INF_WALL
    o.oCollisionDistance = 2600
    o.oDrawingDistance = 30000
end
local function bhv_inf_wall_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    load_object_collision_model()
end

-- 6) Plataforma giratoria determinista (sincronizada via worldTick, 0 slots de red)
local function bhv_inf_spin_init(o)
    o.oFlags = SURFACE_OBJ_FLAGS
    o.collisionData = M.COL_INF_SPIN
    o.oCollisionDistance = 2800
    o.oDrawingDistance = 30000
end
local function bhv_inf_spin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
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

-- 7) Plataforma movil oscilante determinista (0 slots de red)
local function bhv_inf_mover_init(o)
    o.oFlags = SURFACE_OBJ_FLAGS
    o.collisionData = M.COL_INF_BLOCK
    o.oCollisionDistance = 3000
    o.oDrawingDistance = 30000
end
local function bhv_inf_mover_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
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

-- 8) Moneda de semilla (id determinista en oBehParams)
local function bhv_inf_coin_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oDrawingDistance = 15000
end
local function bhv_inf_coin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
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

-- 8b) Moneda Azul de exploracion (vale 5 monedas, 0 slots de red, sincronizada via PKT_COIN)
local function bhv_inf_blue_coin_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oDrawingDistance = 16000
end
local function bhv_inf_blue_coin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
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

-- 8c) Moneda Roja (arquetipo 8 Monedas Rojas, vale 2 monedas, 0 slots de red)
local function bhv_inf_red_coin_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oDrawingDistance = 18000
end
local function bhv_inf_red_coin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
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

-- 8d) Secreto Oculto (arquetipo 5 Secretos, marcador brillante, 0 slots de red)
local function bhv_inf_secret_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oDrawingDistance = 18000
    obj_scale(o, 1.85)
end
local function bhv_inf_secret_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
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

-- 9) Estrella de Exploracion Non-Stop (oBehParams = starId 1..15)
local function bhv_inf_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oDrawingDistance = 30000
end
local function bhv_inf_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    local starId = o.oBehParams
    if starId <= 0 then starId = 1 end

    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0600)
    o.oPosY = o.oHomeY + math.sin(M.worldTick * 0.1) * 18

    if M.collectedStars[starId] then
        return
    end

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

-- 10) Estrella de Recompensa Dinamica (100 Monedas, 8 Monedas Rojas, 5 Secretos)
local function bhv_inf_bonus_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oDrawingDistance = 20000
end
local function bhv_inf_bonus_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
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

-- 11) Estrella Maestra (aparece al completar el 100% de las estrellas base de la semilla)
local function bhv_inf_master_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oDrawingDistance = 30000
    obj_scale(o, 1.45)
end
local function bhv_inf_master_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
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

M.id_bhvInfBlock     = hook_behavior(nil, OBJ_LIST_SURFACE,  true, bhv_inf_block_init,      bhv_inf_block_loop,      "bhvInfBlock")
M.id_bhvInfRamp      = hook_behavior(nil, OBJ_LIST_SURFACE,  true, bhv_inf_ramp_init,       bhv_inf_ramp_loop,       "bhvInfRamp")
M.id_bhvInfHill      = hook_behavior(nil, OBJ_LIST_SURFACE,  true, bhv_inf_hill_init,       bhv_inf_hill_loop,       "bhvInfHill")
M.id_bhvInfOcta      = hook_behavior(nil, OBJ_LIST_SURFACE,  true, bhv_inf_octa_init,       bhv_inf_octa_loop,       "bhvInfOcta")
M.id_bhvInfWall      = hook_behavior(nil, OBJ_LIST_SURFACE,  true, bhv_inf_wall_init,       bhv_inf_wall_loop,       "bhvInfWall")
M.id_bhvInfSpin      = hook_behavior(nil, OBJ_LIST_SURFACE,  true, bhv_inf_spin_init,       bhv_inf_spin_loop,       "bhvInfSpin")
M.id_bhvInfMover     = hook_behavior(nil, OBJ_LIST_SURFACE,  true, bhv_inf_mover_init,      bhv_inf_mover_loop,      "bhvInfMover")
M.id_bhvInfCoin      = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_inf_coin_init,       bhv_inf_coin_loop,       "bhvInfCoin")
M.id_bhvInfBlueCoin  = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_inf_blue_coin_init,  bhv_inf_blue_coin_loop,  "bhvInfBlueCoin")
M.id_bhvInfStar      = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_inf_star_init,       bhv_inf_star_loop,       "bhvInfStar")
M.id_bhvInfBonusStar = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_inf_bonus_star_init, bhv_inf_bonus_star_loop, "bhvInfBonusStar")
M.id_bhvInfRedCoin    = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_inf_red_coin_init,    bhv_inf_red_coin_loop,    "bhvInfRedCoin")
M.id_bhvInfSecret     = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_inf_secret_init,      bhv_inf_secret_loop,      "bhvInfSecret")
M.id_bhvInfMasterStar = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_inf_master_star_init, bhv_inf_master_star_loop, "bhvInfMasterStar")

-- Diagnostico en tiempo real para /stats (objetos activos y presupuesto de triangulos)
function M.collect_runtime_stats()
    local surfaceSpecs = {
        { key = "block", bhv = M.id_bhvInfBlock },
        { key = "ramp",  bhv = M.id_bhvInfRamp  },
        { key = "hill",  bhv = M.id_bhvInfHill  },
        { key = "octa",  bhv = M.id_bhvInfOcta  },
        { key = "wall",  bhv = M.id_bhvInfWall  },
        { key = "spin",  bhv = M.id_bhvInfSpin  },
        { key = "mover", bhv = M.id_bhvInfMover },
    }

    local m = gMarioStates[0]
    local totalSurfaceObjs = 0
    local loadedSurfaceObjs = 0
    local totalTrisEst = 0
    local activeTrisEst = 0
    local byType = {}

    for _, spec in ipairs(surfaceSpecs) do
        local cnt = 0
        local obj = obj_get_first_with_behavior_id(spec.bhv)
        local trisPerObj = M.ACTOR_TRI_COUNTS[spec.key] or 12
        while obj ~= nil do
            cnt = cnt + 1
            totalSurfaceObjs = totalSurfaceObjs + 1
            totalTrisEst = totalTrisEst + trisPerObj

            local dx = m.pos.x - obj.oPosX
            local dy = m.pos.y - obj.oPosY
            local dz = m.pos.z - obj.oPosZ
            local distSq = dx * dx + dy * dy + dz * dz
            local colDist = obj.oCollisionDistance or 2800
            if distSq <= (colDist * colDist) then
                loadedSurfaceObjs = loadedSurfaceObjs + 1
                activeTrisEst = activeTrisEst + trisPerObj
            end

            obj = obj_get_next_with_same_behavior_id(obj)
        end
        byType[spec.key] = cnt
    end

    local totalActiveObjs = 0
    if obj_get_first and obj_get_next and NUM_OBJ_LISTS then
        for list = 0, NUM_OBJ_LISTS - 1 do
            local o = obj_get_first(list)
            while o ~= nil do
                totalActiveObjs = totalActiveObjs + 1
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
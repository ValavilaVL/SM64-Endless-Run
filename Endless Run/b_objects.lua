-- Modelos, colisiones y behaviors custom de Infinite Mario 64

E_MODEL_INF_BLOCK = smlua_model_util_get_id("inf_block_geo")
E_MODEL_INF_RAMP  = smlua_model_util_get_id("inf_ramp_geo")
E_MODEL_INF_WALL  = smlua_model_util_get_id("inf_wall_geo")
E_MODEL_INF_SPIN  = smlua_model_util_get_id("inf_spin_geo")
E_MODEL_INF_HILL  = smlua_model_util_get_id("inf_hill_geo")
E_MODEL_INF_OCTA  = smlua_model_util_get_id("inf_octa_geo")

COL_INF_BLOCK = smlua_collision_util_get("inf_block_collision")
COL_INF_RAMP  = smlua_collision_util_get("inf_ramp_collision")
COL_INF_WALL  = smlua_collision_util_get("inf_wall_collision")
COL_INF_SPIN  = smlua_collision_util_get("inf_spin_collision")
COL_INF_HILL  = smlua_collision_util_get("inf_hill_collision")
COL_INF_OCTA  = smlua_collision_util_get("inf_octa_collision")

gPlatformData    = {}
gPlatformIdSeq   = 0
gCollectedCoins  = {}
gMainStarPos     = { x = 0, y = 400, z = 0 }
gWorldTick       = 0
gCurrentBiomeTag = "PRADERA"

local function noop_setup(_) end

-- 1) Bloque estatico
local function bhv_inf_block_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.collisionData = COL_INF_BLOCK
    o.oCollisionDistance = 7500
    o.oDrawingDistance = 30000
end

local function bhv_inf_block_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    load_object_collision_model()
end

-- 2) Rampa estatica
local function bhv_inf_ramp_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.collisionData = COL_INF_RAMP
    o.oCollisionDistance = 7000
    o.oDrawingDistance = 30000
end

local function bhv_inf_ramp_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    load_object_collision_model()
end

-- 3) Colina / Pendiente ancha de suelo
local function bhv_inf_hill_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.collisionData = COL_INF_HILL
    o.oCollisionDistance = 7500
    o.oDrawingDistance = 30000
end

local function bhv_inf_hill_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    load_object_collision_model()
end

-- 4) Plataforma / Torre octagonal
local function bhv_inf_octa_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.collisionData = COL_INF_OCTA
    o.oCollisionDistance = 7500
    o.oDrawingDistance = 30000
end

local function bhv_inf_octa_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    load_object_collision_model()
end

-- 5) Muro de wall-kick
local function bhv_inf_wall_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.collisionData = COL_INF_WALL
    o.oCollisionDistance = 6500
    o.oDrawingDistance = 30000
end

local function bhv_inf_wall_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    load_object_collision_model()
end

-- 6) Plataforma giratoria
local function bhv_inf_spin_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.collisionData = COL_INF_SPIN
    o.oCollisionDistance = 6500
    o.oDrawingDistance = 30000
end

local function bhv_inf_spin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    local data = gPlatformData[o.oBehParams]
    if data and data.kind == "spin" and data.angVel ~= nil then
        local targetYaw = wrap_s16(data.baseYaw + gWorldTick * data.angVel)
        o.oAngleVelYaw = wrap_s16(targetYaw - o.oFaceAngleYaw)
        o.oFaceAngleYaw = targetYaw
        o.oMoveAngleYaw = targetYaw
    end
    load_object_collision_model()
end

-- 7) Plataforma movil oscilante
local function bhv_inf_mover_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.collisionData = COL_INF_BLOCK
    o.oCollisionDistance = 6500
    o.oDrawingDistance = 30000
end

local function bhv_inf_mover_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    local data = gPlatformData[o.oBehParams]
    if data and data.kind == "mover" and data.speed ~= nil then
        local offset = math.sin(gWorldTick * data.speed + data.phase) * data.amp
        local nextX = o.oHomeX + data.dirX * offset
        local nextY = o.oHomeY + data.dirY * offset
        local nextZ = o.oHomeZ + data.dirZ * offset

        o.oVelX = nextX - o.oPosX
        o.oVelY = nextY - o.oPosY
        o.oVelZ = nextZ - o.oPosZ
        o.oPosX = nextX
        o.oPosY = nextY
        o.oPosZ = nextZ
    end
    load_object_collision_model()
end

-- 8) Moneda compartida
local function bhv_inf_coin_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oDrawingDistance = 15000
end

local function bhv_inf_coin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    local cid = o.oBehParams
    if gCollectedCoins[cid] then
        obj_mark_for_deletion(o)
        return
    end

    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0800)

    if gGlobalSyncTable.state ~= STATE_RACING then
        return
    end

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = (m.pos.y + 80) - o.oPosY
    local dz = m.pos.z - o.oPosZ

    if (dx * dx + dy * dy + dz * dz) < (115 * 115) then
        gCollectedCoins[cid] = true
        m.numCoins = m.numCoins + 1
        m.healCounter = m.healCounter + 4
        play_sound(SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
        race_broadcast_coin_collected(cid)
        obj_mark_for_deletion(o)
    end
end

-- 9) Estrella Principal
local function bhv_inf_main_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oDrawingDistance = 30000
end

local function bhv_inf_main_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0600)
    o.oPosY = o.oHomeY + math.sin(gWorldTick * 0.1) * 18

    if gGlobalSyncTable.state ~= STATE_RACING then
        return
    end

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = (m.pos.y + 80) - o.oPosY
    local dz = m.pos.z - o.oPosZ

    if (dx * dx + dy * dy + dz * dz) < (135 * 135) then
        race_on_local_main_star_touch(m, o)
    end
end

-- 10) Estrella de 100 Monedas (sale visiblemente hacia arriba antes de poder tocarse)
local function bhv_inf_bonus_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oDrawingDistance = 18000
end

local function bhv_inf_bonus_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED then return end
    if gGlobalSyncTable.state ~= STATE_RACING then
        obj_mark_for_deletion(o)
        return
    end

    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0A00)

    -- Animacion de aparicion durante los primeros 20 frames (sube sobre Mario)
    if o.oTimer < 20 then
        local t = o.oTimer / 20.0
        o.oPosY = (o.oHomeY - 160) + (160 * t)
        if (o.oTimer % 4) == 0 then
            spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
        end
        return
    end

    o.oPosY = o.oHomeY + math.sin(gWorldTick * 0.14) * 16

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = (m.pos.y + 80) - o.oPosY
    local dz = m.pos.z - o.oPosZ

    if (dx * dx + dy * dy + dz * dz) < (130 * 130) then
        race_on_local_bonus_star_touch(m, o)
        obj_mark_for_deletion(o)
    end
end

id_bhvInfBlock     = hook_behavior(nil, OBJ_LIST_SURFACE, true, bhv_inf_block_init,      bhv_inf_block_loop,      "bhvInfBlock")
id_bhvInfRamp      = hook_behavior(nil, OBJ_LIST_SURFACE, true, bhv_inf_ramp_init,       bhv_inf_ramp_loop,       "bhvInfRamp")
id_bhvInfHill      = hook_behavior(nil, OBJ_LIST_SURFACE, true, bhv_inf_hill_init,       bhv_inf_hill_loop,       "bhvInfHill")
id_bhvInfOcta      = hook_behavior(nil, OBJ_LIST_SURFACE, true, bhv_inf_octa_init,       bhv_inf_octa_loop,       "bhvInfOcta")
id_bhvInfWall      = hook_behavior(nil, OBJ_LIST_SURFACE, true, bhv_inf_wall_init,       bhv_inf_wall_loop,       "bhvInfWall")
id_bhvInfSpin      = hook_behavior(nil, OBJ_LIST_SURFACE, true, bhv_inf_spin_init,       bhv_inf_spin_loop,       "bhvInfSpin")
id_bhvInfMover     = hook_behavior(nil, OBJ_LIST_SURFACE, true, bhv_inf_mover_init,      bhv_inf_mover_loop,      "bhvInfMover")
id_bhvInfCoin      = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_inf_coin_init,      bhv_inf_coin_loop,       "bhvInfCoin")
id_bhvInfMainStar  = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_inf_main_star_init, bhv_inf_main_star_loop,  "bhvInfMainStar")
id_bhvInfBonusStar = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_inf_bonus_star_init, bhv_inf_bonus_star_loop, "bhvInfBonusStar")
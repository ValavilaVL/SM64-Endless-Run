-- world/objects.lua
-- Catalogo de los 17 actores C custom, colisiones fisicas, agua dinamica, zonas de viento,
-- buscador seguro de gObjectAnimations (fix hex), bhvInfKingBobomb, bhvInfMips, bhvInfUkiki,
-- portales de Semillas Enlazadas, cajas de gorras vanilla e interruptor temporal.

local PRNGMod   = ER.PRNG
local wrap_s16  = PRNGMod.wrap_s16
local clamp_val = PRNGMod.clamp_val

local M = {}

-- Codigos de superficie fisica (oBehParams2ndByte)
M.SURF_DEFAULT = 0
M.SURF_ICE     = 1
M.SURF_SAND    = 2
M.SURF_LAVA    = 3
M.SURF_SLIDE   = 4 -- Solo inf_ramp

-- Codigos de material visual (oAnimState en GEO_SWITCH_CASE)
M.MAT_GRASS = 0
M.MAT_STONE = 1
M.MAT_ICE   = 2
M.MAT_SAND  = 3
M.MAT_LAVA  = 4
M.MAT_VOID  = 5 -- Negro puro (solo inf_block)

-- Estilos de agua visual (inf_water oAnimState)
M.WATER_COASTAL = 0
M.WATER_DEEP    = 1
M.WATER_ICE     = 2
M.WATER_MURKY   = 3

-- Variantes visuales de inf_cage (oAnimState)
M.CAGE_BARS  = 0
M.CAGE_GLASS = 1

-- Variantes de inf_boss_arena (oAnimState / colision)
M.ARENA_STONE = 0
M.ARENA_LAVA  = 1 -- Anillo de lava (Gran Bully antes de Maestria)
M.ARENA_WATER = 2 -- Anillo de agua (Gran Bully tras obtener Estrella Maestra)
-- Variantes de colision de inf_mtn_summit (oBehParams2ndByte)
M.SUMMIT_FLAT   = 0
M.SUMMIT_PEAK   = 1
M.SUMMIT_CRATER = 2
M.SURF_TOP = 6 -- Variante de colision para remate superior al ras con la cumbre

-- Tipos de gorra vanilla para id_bhvExclamationBox
M.CAP_WING   = 0
M.CAP_METAL  = 1
M.CAP_VANISH = 2

-- Tipos de portal y terminal
M.PORTAL_HUB_PAINTING = 1
M.PORTAL_SEED_EXIT    = 2
M.PORTAL_HUB_DIRECT   = 3
M.PORTAL_LINKED_SEED  = 4 -- Pasaje tematico entre Semillas Enlazadas

M.TERM_JOURNAL = 1

local SURFACE_NAMES = {
    default = M.SURF_DEFAULT, normal = M.SURF_DEFAULT, grass = M.SURF_DEFAULT, stone = M.SURF_DEFAULT,
    ice = M.SURF_ICE, hielo = M.SURF_ICE,
    sand = M.SURF_SAND, arena = M.SURF_SAND,
    lava = M.SURF_LAVA, magma = M.SURF_LAVA,
    slide = M.SURF_SLIDE,
}

function M.resolve_surface_code(input)
    if type(input) == "number" then return clamp_val(math.floor(input), 0, 4) end
    if not input or input == "" then return nil end
    local key = tostring(input):lower():match("^%s*(.-)%s*$")
    if key == "auto" or key == "none" or key == "reset" then return nil end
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

-- ============================================================
-- COSECHADOR CENTRALIZADO DE ANIMACIONES C (0 ERRORES EN CONSOLA)
-- ============================================================
M.animCache      = {}
M.pendingAnims   = {}

local ANIM_DONORS = {
    { key = "king_bobomb", getBhv = function() return id_bhvKingBobomb end },
    { key = "whomp",       getBhv = function() return id_bhvSmallWhomp end },
    { key = "bully",       getBhv = function() return id_bhvSmallBully end },
    { key = "penguin",     getBhv = function() return id_bhvSmallPenguin end },
    { key = "toad",        getBhv = function() return id_bhvToadMessage end },
    { key = "bobomb",      getBhv = function() return id_bhvBobombBuddy end },
    { key = "koopa",       getBhv = function() return id_bhvKoopa end },
    { key = "yoshi",       getBhv = function() return id_bhvYoshi end },
    { key = "goomba",      getBhv = function() return id_bhvGoomba end },
    { key = "mips",        getBhv = function() return id_bhvMips end },
    { key = "ukiki",       getBhv = function() return id_bhvUkiki end },
}

local function resolve_anim_donor(keys)
    local list = (type(keys) == "table") and keys or { keys }
    for _, raw in ipairs(list) do
        local s = tostring(raw or ""):lower()
        for _, entry in ipairs(ANIM_DONORS) do
            if s:find(entry.key, 1, true) then
                return entry.key, entry.getBhv()
            end
        end
    end
    return nil, nil
end

function M.request_anim_harvest(targetObj, cacheKey, donorBhv, animIdx)
    if not targetObj or not cacheKey then return false end
    local cached = M.animCache[cacheKey]
    if cached ~= nil then
        targetObj.oAnimations = cached
        if obj_init_animation then
            local ok = pcall(obj_init_animation, targetObj, animIdx or 0)
            if not ok and (animIdx or 0) ~= 0 then pcall(obj_init_animation, targetObj, 0) end
        end
        return true
    end
    if not donorBhv then return false end
    local dummy = spawn_non_sync_object(donorBhv, E_MODEL_NONE, 0, -6850, 0, function(d)
        d.oIntangibleTimer = -1
        obj_scale(d, 0.001)
    end)
    if dummy then
        table.insert(M.pendingAnims, {
            targetObj = targetObj,
            dummyObj  = dummy,
            cacheKey  = cacheKey,
            animIdx   = animIdx or 0,
            ticks     = 0,
        })
        return true
    end
    return false
end

function M.poll_pending_anims()
    if #M.pendingAnims == 0 then return end
    for i = #M.pendingAnims, 1, -1 do
        local h = M.pendingAnims[i]
        h.ticks = h.ticks + 1
        local d, t = h.dummyObj, h.targetObj
        local done = false

        if d and d.activeFlags ~= ACTIVE_FLAG_DEACTIVATED and d.oAnimations ~= nil then
            M.animCache[h.cacheKey] = d.oAnimations
            if t and t.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
                t.oAnimations = d.oAnimations
                if obj_init_animation then
                    local ok = pcall(obj_init_animation, t, h.animIdx or 0)
                    if not ok and (h.animIdx or 0) ~= 0 then pcall(obj_init_animation, t, 0) end
                end
            end
            done = true
        elseif h.ticks >= 4 or (not d) or d.activeFlags == ACTIVE_FLAG_DEACTIVATED then
            done = true
        end

        if done then
            if d and d.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then obj_mark_for_deletion(d) end
            table.remove(M.pendingAnims, i)
        end
    end
end

function M.lookup_object_anim(keys)
    local cKey = resolve_anim_donor(keys)
    return cKey and M.animCache[cKey] or nil
end

function M.apply_object_anim(o, keys, animIdx)
    if not o then return false end
    local cKey, donorBhv = resolve_anim_donor(keys)
    if not cKey then return false end
    return M.request_anim_harvest(o, cKey, donorBhv, animIdx or 0)
end

-- Modelos de los 22 actores custom
M.E_MODEL_INF_BLOCK         = smlua_model_util_get_id("inf_block_geo")
M.E_MODEL_INF_RAMP          = smlua_model_util_get_id("inf_ramp_geo")
M.E_MODEL_INF_WALL          = smlua_model_util_get_id("inf_wall_geo")
M.E_MODEL_INF_SPIN          = smlua_model_util_get_id("inf_spin_geo")
M.E_MODEL_INF_HILL          = smlua_model_util_get_id("inf_hill_geo")
M.E_MODEL_INF_OCTA          = smlua_model_util_get_id("inf_octa_geo")
M.E_MODEL_INF_TERRAIN       = smlua_model_util_get_id("inf_terrain_geo")
M.E_MODEL_INF_CLIFF         = smlua_model_util_get_id("inf_cliff_geo")
M.E_MODEL_INF_BRIDGE        = smlua_model_util_get_id("inf_bridge_geo")
M.E_MODEL_INF_PILLAR        = smlua_model_util_get_id("inf_pillar_geo")
M.E_MODEL_INF_WATER         = smlua_model_util_get_id("inf_water_geo")
M.E_MODEL_INF_CAGE          = smlua_model_util_get_id("inf_cage_geo")
M.E_MODEL_INF_WATERFALL     = smlua_model_util_get_id("inf_waterfall_geo")
M.E_MODEL_INF_CANNON_PIT    = smlua_model_util_get_id("inf_cannon_pit_geo")
M.E_MODEL_INF_BOSS_ARENA    = smlua_model_util_get_id("inf_boss_arena_geo")
M.E_MODEL_INF_MOUNTAIN_CAVE = smlua_model_util_get_id("inf_mountain_cave_geo")
M.E_MODEL_INF_MTN_CORE      = smlua_model_util_get_id("inf_mtn_core_geo")
M.E_MODEL_INF_MTN_ROAD      = smlua_model_util_get_id("inf_mtn_road_geo")
M.E_MODEL_INF_MTN_HELIX     = smlua_model_util_get_id("inf_mtn_helix_geo")
M.E_MODEL_INF_MTN_WF_GORGE  = smlua_model_util_get_id("inf_mtn_wf_gorge_geo")
M.E_MODEL_INF_MTN_SUMMIT    = smlua_model_util_get_id("inf_mtn_summit_geo")
M.E_MODEL_INF_EDGE_SLOPE    = smlua_model_util_get_id("inf_edge_slope_geo")
M.E_MODEL_INF_EDGE_CORNER   = smlua_model_util_get_id("inf_edge_corner_geo")
M.E_MODEL_INF_MTN_SEG       = smlua_model_util_get_id("inf_mtn_seg_geo")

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

M.COL_INF_CAGE              = smlua_collision_util_get("inf_cage_collision")
M.COL_INF_CANNON_PIT        = smlua_collision_util_get("inf_cannon_pit_collision")
M.COL_INF_BOSS_ARENA        = smlua_collision_util_get("inf_boss_arena_collision")
M.COL_INF_BOSS_ARENA_LAVA   = smlua_collision_util_get("inf_boss_arena_lava_collision")
M.COL_INF_BOSS_ARENA_WATER  = smlua_collision_util_get("inf_boss_arena_water_collision")
M.COL_INF_MOUNTAIN_CAVE     = smlua_collision_util_get("inf_mountain_cave_collision")
M.COL_INF_MTN_CORE          = smlua_collision_util_get("inf_mtn_core_collision")
M.COL_INF_MTN_CORE_ICE      = smlua_collision_util_get("inf_mtn_core_ice_collision")
M.COL_INF_MTN_ROAD          = smlua_collision_util_get("inf_mtn_road_collision")
M.COL_INF_MTN_ROAD_SLIDE    = smlua_collision_util_get("inf_mtn_road_slide_collision")
M.COL_INF_MTN_ROAD_ICE      = smlua_collision_util_get("inf_mtn_road_ice_collision")

M.COL_INF_MTN_HELIX         = smlua_collision_util_get("inf_mtn_helix_collision")
M.COL_INF_MTN_HELIX_SLIDE   = smlua_collision_util_get("inf_mtn_helix_slide_collision")
M.COL_INF_MTN_HELIX_ICE     = smlua_collision_util_get("inf_mtn_helix_ice_collision")
M.COL_INF_MTN_WF_GORGE      = smlua_collision_util_get("inf_mtn_wf_gorge_collision")
M.COL_INF_MTN_SUMMIT_FLAT   = smlua_collision_util_get("inf_mtn_summit_flat_collision")
M.COL_INF_MTN_SUMMIT_PEAK   = smlua_collision_util_get("inf_mtn_summit_peak_collision")
M.COL_INF_MTN_SUMMIT_CRATER = smlua_collision_util_get("inf_mtn_summit_crater_collision")
M.COL_INF_EDGE_SLOPE        = smlua_collision_util_get("inf_edge_slope_collision")
M.COL_INF_EDGE_SLOPE_ICE    = smlua_collision_util_get("inf_edge_slope_ice_collision")
M.COL_INF_EDGE_SLOPE_SAND   = smlua_collision_util_get("inf_edge_slope_sand_collision")

M.COL_INF_MTN_HELIX_TOP     = smlua_collision_util_get("inf_mtn_helix_top_collision")
M.COL_INF_EDGE_CORNER       = smlua_collision_util_get("inf_edge_corner_collision")
M.COL_INF_EDGE_CORNER_ICE   = smlua_collision_util_get("inf_edge_corner_ice_collision")
M.COL_INF_MTN_SEG           = smlua_collision_util_get("inf_mtn_seg_collision")
M.COL_INF_MTN_SEG_SLIDE     = smlua_collision_util_get("inf_mtn_seg_slide_collision")
M.COL_INF_MTN_SEG_ICE       = smlua_collision_util_get("inf_mtn_seg_ice_collision")
M.COL_INF_MTN_SEG_TOP       = smlua_collision_util_get("inf_mtn_seg_top_collision")

local COLLISION_TABLE = {
    block         = { [M.SURF_DEFAULT] = M.COL_INF_BLOCK, [M.SURF_ICE] = M.COL_INF_BLOCK_ICE, [M.SURF_SAND] = M.COL_INF_BLOCK_SAND, [M.SURF_LAVA] = M.COL_INF_BLOCK_LAVA },
    ramp          = { [M.SURF_DEFAULT] = M.COL_INF_RAMP, [M.SURF_ICE] = M.COL_INF_RAMP_ICE, [M.SURF_SLIDE] = M.COL_INF_RAMP_SLIDE },
    hill          = { [M.SURF_DEFAULT] = M.COL_INF_HILL, [M.SURF_ICE] = M.COL_INF_HILL_ICE, [M.SURF_SAND] = M.COL_INF_HILL_SAND },
    octa          = { [M.SURF_DEFAULT] = M.COL_INF_OCTA, [M.SURF_ICE] = M.COL_INF_OCTA_ICE, [M.SURF_SAND] = M.COL_INF_OCTA_SAND, [M.SURF_LAVA] = M.COL_INF_OCTA_LAVA },
    spin          = { [M.SURF_DEFAULT] = M.COL_INF_SPIN, [M.SURF_ICE] = M.COL_INF_SPIN_ICE },
    wall          = { [M.SURF_DEFAULT] = M.COL_INF_WALL, [M.SURF_ICE] = M.COL_INF_WALL_ICE, [M.SURF_LAVA] = M.COL_INF_WALL_LAVA },
    terrain       = { [M.SURF_DEFAULT] = M.COL_INF_TERRAIN, [M.SURF_ICE] = M.COL_INF_TERRAIN_ICE, [M.SURF_SAND] = M.COL_INF_TERRAIN_SAND, [M.SURF_LAVA] = M.COL_INF_TERRAIN_LAVA },
    cliff         = { [M.SURF_DEFAULT] = M.COL_INF_CLIFF, [M.SURF_ICE] = M.COL_INF_CLIFF_ICE, [M.SURF_LAVA] = M.COL_INF_CLIFF_LAVA },
    bridge        = { [M.SURF_DEFAULT] = M.COL_INF_BRIDGE, [M.SURF_ICE] = M.COL_INF_BRIDGE_ICE },
    pillar        = { [M.SURF_DEFAULT] = M.COL_INF_PILLAR, [M.SURF_ICE] = M.COL_INF_PILLAR_ICE },
    cage          = { [M.SURF_DEFAULT] = M.COL_INF_CAGE },
    cannon_pit    = { [M.SURF_DEFAULT] = M.COL_INF_CANNON_PIT },
    boss_arena    = { [M.ARENA_STONE] = M.COL_INF_BOSS_ARENA, [M.ARENA_LAVA] = M.COL_INF_BOSS_ARENA_LAVA, [M.ARENA_WATER] = M.COL_INF_BOSS_ARENA_WATER },
    mountain_cave = { [M.SURF_DEFAULT] = M.COL_INF_MOUNTAIN_CAVE },
    mtn_core      = { [M.SURF_DEFAULT] = M.COL_INF_MTN_CORE, [M.SURF_ICE] = M.COL_INF_MTN_CORE_ICE },
    mtn_road      = { [M.SURF_DEFAULT] = M.COL_INF_MTN_ROAD, [M.SURF_ICE] = M.COL_INF_MTN_ROAD_ICE, [M.SURF_SLIDE] = M.COL_INF_MTN_ROAD_SLIDE },
    mtn_helix     = {
        [M.SURF_DEFAULT] = M.COL_INF_MTN_HELIX,
        [M.SURF_ICE]     = M.COL_INF_MTN_HELIX_ICE,
        [M.SURF_SLIDE]   = M.COL_INF_MTN_HELIX_SLIDE,
        [M.SURF_TOP]     = M.COL_INF_MTN_HELIX_TOP,
    },
    mtn_seg       = {
        [M.SURF_DEFAULT] = M.COL_INF_MTN_SEG,
        [M.SURF_ICE]     = M.COL_INF_MTN_SEG_ICE,
        [M.SURF_SLIDE]   = M.COL_INF_MTN_SEG_SLIDE,
        [M.SURF_TOP]     = M.COL_INF_MTN_SEG_TOP,
    },
    edge_corner   = {
        [M.SURF_DEFAULT] = M.COL_INF_EDGE_CORNER,
        [M.SURF_ICE]     = M.COL_INF_EDGE_CORNER_ICE,
    },
    mtn_wf_gorge  = { [M.SURF_DEFAULT] = M.COL_INF_MTN_WF_GORGE },
    mtn_summit    = { [M.SUMMIT_FLAT] = M.COL_INF_MTN_SUMMIT_FLAT, [M.SUMMIT_PEAK] = M.COL_INF_MTN_SUMMIT_PEAK, [M.SUMMIT_CRATER] = M.COL_INF_MTN_SUMMIT_CRATER },
    edge_slope    = { [M.SURF_DEFAULT] = M.COL_INF_EDGE_SLOPE, [M.SURF_ICE] = M.COL_INF_EDGE_SLOPE_ICE, [M.SURF_SAND] = M.COL_INF_EDGE_SLOPE_SAND },
}

function M.get_collision(kind, surfCode)
    local map = COLLISION_TABLE[kind]
    if not map then return M.COL_INF_BLOCK end
    return map[surfCode] or map[M.SURF_DEFAULT] or map[0]
end

M.ARENA_STATIC_TRIS = 44
M.ACTOR_TRI_COUNTS = {
    block = 12, ramp = 12, wall = 12, spin = 12, hill = 12, octa = 28,
    mover = 12, terrain = 40, cliff = 20, bridge = 16, pillar = 20,
    vanish = 12, cage = 10, tblock = 12, cannon_pit = 26,
    boss_arena = 56, mountain_cave = 18,
    mtn_core = 24, mtn_road = 10,
    mtn_helix = 36, mtn_wf_gorge = 42, mtn_summit = 56, edge_slope = 6,
    edge_corner = 10, mtn_seg = 18,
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

-- Estado mutable de Fase 3.6
M.timedSwitchData   = {}
M.timedSwitchTimers = {}
M.windZones         = {}
M.npcData           = {}
M.portalData        = {}
M.terminalData      = {}
M.kingBobombData    = {}
M.mipsData          = {}
M.ukikiData         = {}
M.boulderData       = {}
M.mtnWarpData       = {}
M.activeMasterTheme = nil
M.interactionLocked = false
M.bestInteractable  = nil
M.nearbyPrompt      = nil
M.activeLocalTimer  = nil
M.activePreview     = nil

M.callbacks = {
    onCoinTouch         = nil,
    onRedCoinTouch      = nil,
    onSecretTouch       = nil,
    onStarTouch         = nil,
    onBonusStarTouch    = nil,
    onMasterStarTouch   = nil,
    onTimedSwitchPress  = nil,
    onPortalUse         = nil,
    onTerminalUse       = nil,
    onNpcInteract       = nil,
    onKingBobombDefeat  = nil,
    onMipsCatch         = nil,
    onUkikiSteal        = nil,
    onUkikiCatch        = nil,
}

function M.set_master_theme(theme) M.activeMasterTheme = theme end

function M.count_collected(tbl)
    local c = 0
    for _, v in pairs(tbl) do if v then c = c + 1 end end
    return c
end

function M.offer_nearby_prompt(text, distSq)
    if M.interactionLocked or not text or text == "" then return end
    local cur = M.nearbyPrompt
    if not cur or cur.tick ~= M.worldTick or distSq < cur.distSq then
        M.nearbyPrompt = { text = text, distSq = distSq, tick = M.worldTick }
    end
end

function M.get_nearby_prompt()
    if M.interactionLocked then return nil end
    if M.nearbyPrompt and (M.worldTick - M.nearbyPrompt.tick) <= 2 then
        return M.nearbyPrompt.text
    end
    return nil
end

function M.offer_interactable(kind, id, obj, prompt, distSq)
    if M.interactionLocked or not obj then return end
    M.offer_nearby_prompt(prompt, distSq)
    local cur = M.bestInteractable
    if not cur or cur.tick ~= M.worldTick or distSq < cur.distSq then
        M.bestInteractable = { kind = kind, id = id, obj = obj, prompt = prompt, distSq = distSq, tick = M.worldTick }
    end
end

function M.get_best_interactable()
    if M.interactionLocked then return nil end
    local cur = M.bestInteractable
    if cur and (M.worldTick - cur.tick) <= 2 and cur.obj and cur.obj.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
        return cur
    end
    return nil
end

function M.trigger_interactable(m, item)
    if not item or not item.obj then return false end
    item.obj.oSubAction = 28
    if item.kind == "npc" and M.callbacks.onNpcInteract then
        M.callbacks.onNpcInteract(m, item.obj, item.id, "talk")
        return true
    elseif item.kind == "terminal" and M.callbacks.onTerminalUse then
        local tData = M.terminalData[item.id]
        if tData then M.callbacks.onTerminalUse(m, item.obj, tData.kind); return true end
    elseif item.kind == "portal" and M.callbacks.onPortalUse then
        local pData = M.portalData[item.id]
        if pData then M.callbacks.onPortalUse(m, item.obj, pData.kind, pData.param); return true end
    end
    return false
end

-- Cajas de Gorras vanilla siempre activas (sin modificar archivo de guardado)
function M.ensure_vanilla_cap_boxes_active()
    if not id_bhvExclamationBox then return end
    local o = obj_get_first_with_behavior_id(id_bhvExclamationBox)
    while o ~= nil do
        if o.activeFlags ~= ACTIVE_FLAG_DEACTIVATED and (o.oBehParams2ndByte or 99) <= 2 then
            if o.oAction == 1 then
                o.oAction = 2
                o.oAnimState = o.oBehParams2ndByte
                o.oIntangibleTimer = 0
                if E_MODEL_EXCLAMATION_BOX and obj_set_model_extended then
                    obj_set_model_extended(o, E_MODEL_EXCLAMATION_BOX)
                end
            end
        end
        o = obj_get_next_with_same_behavior_id(o)
    end
end

-- Zonas de viento fuerte (Metal Cap)
function M.add_wind_zone(cx, baseY, cz, pushYaw, width, length, height, strength)
    local rad = (wrap_s16(pushYaw) / 32768.0) * math.pi
    local dx, dz = math.sin(rad), math.cos(rad)
    table.insert(M.windZones, {
        x = cx, y = baseY, z = cz, dirX = dx, dirZ = dz,
        cosY = math.cos(rad), sinY = math.sin(rad),
        halfW = (width or 440) * 0.5, halfL = (length or 950) * 0.5,
        minY = baseY - 40, maxY = baseY + (height or 420), strength = strength or 26.0,
    })
end

function M.update_wind_zones(m)
    if #M.windZones == 0 or not m then return end
    local isMetal = (m.flags & MARIO_METAL_CAP) ~= 0
    for idx, z in ipairs(M.windZones) do
        local mdx, mdz = m.pos.x - z.x, m.pos.z - z.z
        if (mdx * mdx + mdz * mdz) < (2600 * 2600) and ((M.worldTick + idx * 3) % 5) == 0 then
            local lat = (((M.worldTick * 73 + idx * 131) % 200) / 100.0 - 1.0) * (z.halfW * 0.85)
            local sx  = z.x - z.dirX * (z.halfL * 0.85) + z.dirZ * lat
            local sz  = z.z - z.dirZ * (z.halfL * 0.85) - z.dirX * lat
            local sy  = z.y + 60 + ((M.worldTick * 37 + idx * 53) % 190)
            spawn_non_sync_object(M.id_bhvInfWindPuff, E_MODEL_MIST or E_MODEL_SPARKLES, sx, sy, sz, function(p)
                p.oAction = M.activeBuildId
                p.oVelX = z.dirX * 36.0; p.oVelY = 1.5; p.oVelZ = z.dirZ * 36.0
                p.oHomeX = math.max(12, math.floor((z.halfL * 1.7) / 36.0))
            end)
        end
        if m.pos.y >= z.minY and m.pos.y <= z.maxY then
            local lx = mdx * z.cosY - mdz * z.sinY
            local lz = mdx * z.sinY + mdz * z.cosY
            if math.abs(lx) <= z.halfW and math.abs(lz) <= z.halfL and not isMetal then
                m.pos.x = m.pos.x + z.dirX * z.strength
                m.pos.z = m.pos.z + z.dirZ * z.strength
                if m.forwardVel > 6 then m.forwardVel = m.forwardVel * 0.65 end
                if (M.worldTick % 16) == 0 and m.marioObj then
                    local snd = SOUND_ENV_WIND1 or SOUND_AIR_ROUGH_SLIDE
                    if snd then play_sound(snd, m.marioObj.header.gfx.cameraToObject) end
                end
            end
        end
    end
end

-- Interruptor temporal local + vista directa a la estrella (48 frames = 1.6s)
function M.activate_timed_switch(switchId, durationTicks, label, starId, previewTicks)
    local cfg = M.timedSwitchData[switchId] or {}
    local dur = math.max(90, math.floor(durationTicks or cfg.durationTicks or 240))
    local pv  = math.max(0, math.floor(previewTicks or 48))

    M.timedSwitchTimers[switchId] = {
        ticks = dur, maxTicks = dur, previewTicks = pv,
        label = label or cfg.label or "ESTRELLA TEMPORAL",
        starId = starId or cfg.starId or 0,
        previewX = cfg.previewX, previewY = cfg.previewY, previewZ = cfg.previewZ,
    }
    if pv > 0 and cfg.previewX ~= nil then
        M.activePreview = {
            x = cfg.previewX, y = cfg.previewY, z = cfg.previewZ,
            ticks = pv, maxTicks = pv, directStarFocus = true,
        }
    end
end

function M.tick_local_timers()
    local best = nil
    local m = gMarioStates[0]
    if M.activePreview then
        M.activePreview.ticks = M.activePreview.ticks - 1
        if M.activePreview.ticks <= 0 then M.activePreview = nil end
    end
    for id, st in pairs(M.timedSwitchTimers) do
        if st and st.ticks > 0 then
            if (st.previewTicks or 0) > 0 then
                st.previewTicks = st.previewTicks - 1
            else
                st.ticks = st.ticks - 1
                if st.ticks > 0 and m and m.marioObj then
                    if st.ticks <= 90 and (st.ticks % 12) == 0 then
                        play_sound(SOUND_GENERAL2_SWITCH_TICK_FAST or SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
                    elseif st.ticks > 90 and (st.ticks % 28) == 0 then
                        play_sound(SOUND_GENERAL2_SWITCH_TICK_SLOW or SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
                    end
                end
            end
            if st.ticks > 0 and (not best or st.ticks < best.ticks) then
                best = { label = st.label, ticks = st.ticks, maxTicks = st.maxTicks, previewTicks = st.previewTicks or 0, id = id }
            end
        end
    if M.mtnWarpCooldown > 0 then M.mtnWarpCooldown = M.mtnWarpCooldown - 1 end
    M.update_local_water_pools()
    end
    M.activeLocalTimer = best
end

local function noop_setup(_) end

local function resolve_collision(kind, surfCode)
    local tbl = COLLISION_TABLE[kind]
    if not tbl then return nil end
    return tbl[surfCode] or tbl[M.SURF_DEFAULT] or tbl[0]
end

local SURFACE_OBJ_FLAGS = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_COMPUTE_DIST_TO_MARIO | OBJ_FLAG_ACTIVE_FROM_AFAR

function M.track_local_obj(o, kind, skipActionTag)
    if not o then return end
    if not skipActionTag then o.oAction = M.activeBuildId end
    table.insert(M.trackedLocalObjs, { obj = o, kind = kind or "misc" })
end

function M.apply_col_dist(o, halfX, halfZ)
    if not o then return end
    local rad = math.sqrt((halfX or 250) * (halfX or 250) + (halfZ or 250) * (halfZ or 250))
    o.oCollisionDistance = clamp_val(rad + 2600, 2800, 9800)
end

function M.configure_surface_obj(o, kind, surfCode, matCode, halfX, halfZ, trackKind)
    local sc = surfCode or M.SURF_DEFAULT
    o.oBehParams2ndByte = sc
    o.oAnimState        = matCode or M.MAT_GRASS
    o.collisionData     = M.get_collision(kind, sc)
    M.apply_col_dist(o, halfX, halfZ)
    M.track_local_obj(o, trackKind or kind)
end

local function resolve_aura_model(effectName)
    if effectName == "flame_red"  then return E_MODEL_RED_FLAME  or E_MODEL_SPARKLES end
    if effectName == "flame_blue" then return E_MODEL_BLUE_FLAME or E_MODEL_SPARKLES end
    if effectName == "bubble"     then return E_MODEL_BUBBLE     or E_MODEL_SPARKLES end
    if effectName == "mist"       then return E_MODEL_MIST       or E_MODEL_SPARKLES end
    if effectName == "smoke"      then return E_MODEL_SMOKE      or E_MODEL_SPARKLES end
    return E_MODEL_SPARKLES
end

local function init_static_surface(o, kind, colDist)
    o.oFlags = SURFACE_OBJ_FLAGS
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oCollisionDistance = colDist or 4000
    o.oDrawingDistance   = 32767
    o.header.gfx.node.flags = o.header.gfx.node.flags | GRAPH_RENDER_ACTIVE
    local col = resolve_collision(kind, o.oBehParams2ndByte)
    if col then o.collisionData = col end
end

local function loop_static_surface(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    -- Blindaje contra desactivacion por distancia en planicies grandes
    -- (el frustum culling nativo de SM64 sigue descartando todo lo que queda detras de la camara)
    o.oDrawingDistance = 32767
    o.header.gfx.node.flags = o.header.gfx.node.flags | GRAPH_RENDER_ACTIVE
    load_object_collision_model()
end

-- Superficies estaticas (incluye los 4 actores nuevos de Fase 3.6)
local function bhv_inf_block_init(o)         init_static_surface(o, "block",         2800) end
local function bhv_inf_ramp_init(o)          init_static_surface(o, "ramp",          2800) end
local function bhv_inf_hill_init(o)          init_static_surface(o, "hill",          3200) end
local function bhv_inf_octa_init(o)          init_static_surface(o, "octa",          3400) end
local function bhv_inf_wall_init(o)          init_static_surface(o, "wall",          3200) end
local function bhv_inf_terrain_init(o)       init_static_surface(o, "terrain",       5200) end
local function bhv_inf_cliff_init(o)         init_static_surface(o, "cliff",         5200) end
local function bhv_inf_bridge_init(o)        init_static_surface(o, "bridge",        3600) end
local function bhv_inf_pillar_init(o)        init_static_surface(o, "pillar",        3200) end
local function bhv_inf_cannon_pit_init(o)    init_static_surface(o, "cannon_pit",    3400) end
local function bhv_inf_boss_arena_init(o)    init_static_surface(o, "boss_arena",    6400) end
local function bhv_inf_mountain_cave_init(o) init_static_surface(o, "mountain_cave", 4600) end
local function bhv_inf_mtn_core_init(o)      init_static_surface(o, "mtn_core",      7400) end
local function bhv_inf_mtn_road_init(o)      init_static_surface(o, "mtn_road",      5200) end
local function bhv_inf_mtn_helix_init(o)     init_static_surface(o, "mtn_helix",     8200) end
local function bhv_inf_mtn_wf_gorge_init(o)  init_static_surface(o, "mtn_wf_gorge",  8200) end
local function bhv_inf_mtn_summit_init(o)    init_static_surface(o, "mtn_summit",    7600) end
local function bhv_inf_edge_slope_init(o)    init_static_surface(o, "edge_slope",    4600) end
local function bhv_inf_edge_corner_init(o)   init_static_surface(o, "edge_corner",   2800) end
local function bhv_inf_mtn_seg_init(o)       init_static_surface(o, "mtn_seg",       5800) end

local function mtn_noop(_) end
local function mtn_clamp(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end
local function mtn_wrap_s16(a)
    local v = math.floor((a or 0) + 0.5) % 65536
    if v >= 32768 then v = v - 65536 end
    return v
end

-- Bola de hierro rodando por el camino de montana (estilo Bob-omb Battlefield / TTM, 0 slots de red)
local function spawn_vanilla_cloud_puff(x, y, z)
    local bhv = id_bhvMistCircParticleSpawner or id_bhvWhitePuffExplosion
    if bhv then
        spawn_non_sync_object(bhv, E_MODEL_NONE, x, y, z, mtn_noop)
    end
end

-- Bola de hierro con fisica libre de descenso, nube de aparicion vanilla y sin deformar el billboard
local function bhv_inf_mtn_boulder_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_COMPUTE_DIST_TO_MARIO | OBJ_FLAG_ACTIVE_FROM_AFAR
    o.oDrawingDistance   = 26000
    o.hitboxRadius       = 105
    o.hitboxHeight       = 190
    o.oInteractType      = INTERACT_DAMAGE
    o.oDamageOrCoinValue = 2
    o.oIntangibleTimer   = 2
    o.oFaceAnglePitch    = 0
    o.oFaceAngleRoll     = 0
end

local function bhv_inf_mtn_boulder_loop(o)
    local d = M.boulderData[o.oBehParams]
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or not d or d.buildId ~= M.activeBuildId or not d.pts or #d.pts < 2 then
        obj_mark_for_deletion(o); return
    end

    o.oInteractStatus = 0
    -- E_MODEL_BOWLING_BALL es billboard 2D: mantener pitch/roll en 0 evita que se aplaste como ovalo
    o.oFaceAnglePitch = 0
    o.oFaceAngleRoll  = 0

    if d.state == nil then
        d.state      = 0
        d.timer      = d.phase or 20
        d.dropCount  = 0
        d.vx, d.vy, d.vz = 0, 0, 0
    end

    -- Estado 0: pausa oculta antes de caer desde arriba con nube vanilla
    if d.state == 0 then
        obj_scale(o, 0.001)
        o.oIntangibleTimer = 2
        d.timer = d.timer - 1
        if d.timer <= 0 then
            d.dropCount = d.dropCount + 1
            local p0 = d.pts[1]
            local p1 = d.pts[2]
            local sx, sy, sz = p0.x, p0.y + 285, p0.z

            -- Variacion determinista por caida para que cada bola tome una linea libre distinta
            local h = ((d.id * 1103515245 + d.dropCount * 12345) % 1000) / 1000.0
            local h2 = ((d.id * 214013 + d.dropCount * 2531011) % 1000) / 1000.0
            local maxLat = (d.roadHalfW or 320) * 0.48
            d.laneBias   = (h * 2.0 - 1.0) * maxLat
            d.waveAmp    = (0.25 + h2 * 0.35) * maxLat
            d.waveFreq   = 0.045 + h * 0.035
            d.speedMult  = 0.88 + h2 * 0.28

            local dx, dz = p1.x - p0.x, p1.z - p0.z
            local dl = math.max(1.0, math.sqrt(dx * dx + dz * dz))
            d.vx = (dx / dl) * (16.0 * d.speedMult)
            d.vy = -4.0
            d.vz = (dz / dl) * (16.0 * d.speedMult)
            d.wpIdx = 2
            d.activeTicks = 0
            d.state = 1

            o.oPosX, o.oPosY, o.oPosZ = sx, sy, sz
            obj_scale(o, d.scale or 1.0)
            o.oIntangibleTimer = 0
            spawn_vanilla_cloud_puff(sx, sy, sz)
        end
        return
    end

    -- Estado 1: descenso con gravedad, rebote real en piso y direccion libre suavizada
    d.activeTicks = d.activeTicks + 1
    obj_scale(o, d.scale or 1.0)
    o.oIntangibleTimer = 0

    local wp = d.pts[d.wpIdx]
    local prevWp = d.pts[math.max(1, d.wpIdx - 1)]
    local segDx, segDz = wp.x - prevWp.x, wp.z - prevWp.z
    local segLen = math.max(1.0, math.sqrt(segDx * segDx + segDz * segDz))
    -- Vector perpendicular al sendero para oscilacion lateral natural dentro del camino
    local px, pz = -segDz / segLen, segDx / segLen
    local latOff = d.laneBias + math.sin(d.activeTicks * d.waveFreq + d.id) * d.waveAmp

    local tx = wp.x + px * latOff
    local tz = wp.z + pz * latOff
    local toX, toZ = tx - o.oPosX, tz - o.oPosZ
    local toDist = math.max(1.0, math.sqrt(toX * toX + toZ * toZ))

    -- Aceleracion proporcional a la bajada con inercia real
    local slopeBonus = mtn_clamp((prevWp.y - wp.y) / segLen, 0.0, 0.65) * 24.0
    local targetSpd = (26.0 + slopeBonus) * (d.speedMult or 1.0)
    local desVx = (toX / toDist) * targetSpd
    local desVz = (toZ / toDist) * targetSpd
    d.vx = d.vx + (desVx - d.vx) * 0.11
    d.vz = d.vz + (desVz - d.vz) * 0.11
    d.vy = math.max(-68.0, d.vy - 3.6)

    local nx = o.oPosX + d.vx
    local ny = o.oPosY + d.vy
    local nz = o.oPosZ + d.vz

    local fh = find_floor_height(nx, o.oPosY + 190, nz)
    if fh > -10000 and ny <= (fh + 98) then
        if d.vy < -15.0 then
            d.vy = -d.vy * 0.42
            if id_bhvWhitePuff2 and o.oDistanceToMario < 3200 then
                spawn_non_sync_object(id_bhvWhitePuff2, E_MODEL_WHITE_PUFF, nx, fh + 16, nz, noop_setup)
            end
        else
            d.vy = 0
        end
        ny = fh + 98
    end

    o.oPosX, o.oPosY, o.oPosZ = nx, ny, nz
    o.oFaceAngleYaw = atan2s(d.vz, d.vx)
    o.oMoveAngleYaw = o.oFaceAngleYaw

    -- Avanzar waypoint al pasar cerca
    local wdx, wdz = wp.x - nx, wp.z - nz
    if (wdx * wdx + wdz * wdz) < (420 * 420) then
        d.wpIdx = d.wpIdx + 1
    end

    -- Fin de recorrido o caida fuera de la montana -> nube vanilla y pausa
    local minFloorY = d.pts[#d.pts].y - 520
    if d.wpIdx > #d.pts or ny < minFloorY or d.activeTicks > 520 then
        spawn_vanilla_cloud_puff(nx, ny, nz)
        d.state = 0
        d.timer = d.pauseTicks or 55
        obj_scale(o, 0.001)
        o.oIntangibleTimer = 2
    end
end

-- Atajo de teletransporte oculto en montana (estilo BoB / CCM)
-- Pad de teletransporte oculto en rincones/alcobas (pedestal rúnico + nube vanilla + retorno seguro)
local function bhv_inf_mtn_warp_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_ACTIVE_FROM_AFAR
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 20000
    obj_scale(o, 1.18)
end

local function bhv_inf_mtn_warp_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    local d = M.mtnWarpData[o.oBehParams]
    if not d then return end

    -- Halo ascendente sutil sobre el pedestal para lectura clara en rincones
    if (M.worldTick % 12) == (o.oBehParams % 12) then
        local ang = M.worldTick * 0.24
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES,
            o.oPosX + math.cos(ang) * 76, o.oPosY + 42 + ((M.worldTick % 24) * 3), o.oPosZ + math.sin(ang) * 76, noop_setup)
    end

    local m = gMarioStates[0]
    if not m or M.interactionLocked or M.mtnWarpCooldown > 0 then return end

    local dx, dy, dz = m.pos.x - o.oPosX, m.pos.y - o.oPosY, m.pos.z - o.oPosZ
    if (dx * dx + dz * dz) < (115 * 115) and math.abs(dy) < 120 then
        M.mtnWarpCooldown = 65
        spawn_vanilla_cloud_puff(o.oPosX, o.oPosY + 55, o.oPosZ)
        m.pos.x, m.pos.y, m.pos.z = d.destX, d.destY + 45, d.destZ
        m.vel.x, m.vel.y, m.vel.z = 0, 14, 0
        m.forwardVel = 0
        if d.destYaw ~= nil then
            m.faceAngle.y = mtn_wrap_s16(d.destYaw)
            m.intendedYaw = m.faceAngle.y
        end
        play_sound(SOUND_ACTION_TELEPORT or SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
        spawn_vanilla_cloud_puff(d.destX, d.destY + 65, d.destZ)
    end
end

-- Plataforma giratoria determinista
local function bhv_inf_spin_init(o) init_static_surface(o, "spin", 3200) end
local function bhv_inf_spin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    local baseYaw, angVel = o.oHomeX, o.oHomeY
    if angVel ~= 0 then
        local targetYaw = wrap_s16(baseYaw + M.worldTick * angVel)
        o.oAngleVelYaw  = clamp_val(wrap_s16(targetYaw - o.oFaceAngleYaw), -320, 320)
        o.oFaceAngleYaw = targetYaw
        o.oMoveAngleYaw = targetYaw
    else
        o.oAngleVelYaw = 0
    end
    load_object_collision_model()
end

-- Plataforma movil determinista
local function bhv_inf_mover_init(o) init_static_surface(o, "block", 3400) end
local function bhv_inf_mover_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    local data = M.platformData[o.oBehParams]
    if data and data.kind == "mover" and data.speed ~= nil then
        local offset = math.sin(M.worldTick * data.speed + data.phase) * data.amp
        local nextX  = o.oHomeX + data.dirX * offset
        local nextY  = o.oHomeY + data.dirY * offset
        local nextZ  = o.oHomeZ + data.dirZ * offset
        o.oVelX = clamp_val(nextX - o.oPosX, -45, 45)
        o.oVelY = clamp_val(nextY - o.oPosY, -45, 45)
        o.oVelZ = clamp_val(nextZ - o.oPosZ, -45, 45)
        o.oPosX, o.oPosY, o.oPosZ = nextX, nextY, nextZ
    else
        o.oVelX, o.oVelY, o.oVelZ = 0, 0, 0
    end
    load_object_collision_model()
end

-- Agua visual, cascada y rafagas de viento
local function bhv_inf_water_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 32767
end
local function bhv_inf_water_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    o.oPosY = o.oHomeY
end

local function bhv_inf_waterfall_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 32000
end
local function bhv_inf_waterfall_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    o.oAnimState = math.floor(M.worldTick / 3) % 4
    local m = gMarioStates[0]
    if m and (M.worldTick % 14) == 0 then
        local dx, dz = m.pos.x - o.oPosX, m.pos.z - o.oPosZ
        if (dx * dx + dz * dz) < (4200 * 4200) then
            local off = ((M.worldTick * 29) % 320) - 160
            spawn_non_sync_object(M.id_bhvInfMasterAura, E_MODEL_MIST or E_MODEL_BUBBLE or E_MODEL_SPARKLES,
                o.oPosX + off, o.oPosY + 25, o.oPosZ + off * 0.35, function(p) p.oAction = M.activeBuildId end)
        end
    end
end

local function bhv_inf_wind_puff_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 18000
    obj_scale(o, 0.75)
end
local function bhv_inf_wind_puff_loop(o)
    local life = (o.oHomeX and o.oHomeX > 5) and o.oHomeX or 22
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId or o.oTimer >= life then
        obj_mark_for_deletion(o); return
    end
    o.oPosX = o.oPosX + o.oVelX; o.oPosY = o.oPosY + o.oVelY; o.oPosZ = o.oPosZ + o.oVelZ
    obj_scale(o, math.max(0.15, 0.85 * (1.0 - (o.oTimer / life))))
end

-- Coleccionables (Monedas, Rojas, Secretos, Estrellas)
local function bhv_inf_coin_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 18000
end
local function bhv_inf_coin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId or M.collectedCoins[o.oBehParams] then
        obj_mark_for_deletion(o); return
    end
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0800)
    local m = gMarioStates[0]
    local dx, dy, dz = m.pos.x - o.oPosX, (m.pos.y + 80) - o.oPosY, m.pos.z - o.oPosZ
    if (dx * dx + dy * dy + dz * dz) < (115 * 115) then
        M.collectedCoins[o.oBehParams] = true
        m.numCoins = m.numCoins + 1
        m.healCounter = m.healCounter + 4
        play_sound(SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
        if M.callbacks.onCoinTouch then M.callbacks.onCoinTouch(m, o, o.oBehParams) end
        obj_mark_for_deletion(o)
    end
end

local function bhv_inf_blue_coin_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 18000
end
local function bhv_inf_blue_coin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId or M.collectedCoins[o.oBehParams] then
        obj_mark_for_deletion(o); return
    end
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0A00)
    local m = gMarioStates[0]
    local dx, dy, dz = m.pos.x - o.oPosX, (m.pos.y + 80) - o.oPosY, m.pos.z - o.oPosZ
    if (dx * dx + dy * dy + dz * dz) < (124 * 124) then
        M.collectedCoins[o.oBehParams] = true
        m.numCoins = m.numCoins + 5
        m.healCounter = m.healCounter + 20
        play_sound(SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
        if M.callbacks.onCoinTouch then M.callbacks.onCoinTouch(m, o, o.oBehParams) end
        obj_mark_for_deletion(o)
    end
end

local function bhv_inf_red_coin_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 20000
end
local function bhv_inf_red_coin_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId or M.collectedRedCoins[o.oBehParams] then
        obj_mark_for_deletion(o); return
    end
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0900)
    local m = gMarioStates[0]
    local dx, dy, dz = m.pos.x - o.oPosX, (m.pos.y + 80) - o.oPosY, m.pos.z - o.oPosZ
    if (dx * dx + dy * dy + dz * dz) < (124 * 124) then
        M.collectedRedCoins[o.oBehParams] = true
        m.numCoins = m.numCoins + 2
        m.healCounter = m.healCounter + 8
        play_sound(SOUND_MENU_COLLECT_RED_COIN or SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
        if M.callbacks.onRedCoinTouch then M.callbacks.onRedCoinTouch(m, o, o.oBehParams, M.count_collected(M.collectedRedCoins)) end
        obj_mark_for_deletion(o)
    end
end

local function bhv_inf_secret_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 20000
    obj_scale(o, 1.85)
end
local function bhv_inf_secret_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId or M.collectedSecrets[o.oBehParams] then
        obj_mark_for_deletion(o); return
    end
    local sid = o.oBehParams
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0C00)
    o.oPosY = o.oHomeY + math.sin((M.worldTick + sid * 11) * 0.14) * 16
    if (M.worldTick % 18) == (sid % 18) then
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
    end
    local m = gMarioStates[0]
    local dx, dy, dz = m.pos.x - o.oPosX, (m.pos.y + 80) - o.oPosY, m.pos.z - o.oPosZ
    if (dx * dx + dy * dy + dz * dz) < (135 * 135) then
        M.collectedSecrets[sid] = true
        play_sound(SOUND_MENU_COLLECT_SECRET or SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
        if M.callbacks.onSecretTouch then M.callbacks.onSecretTouch(m, o, sid, M.count_collected(M.collectedSecrets)) end
        obj_mark_for_deletion(o)
    end
end

local function bhv_inf_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 32767
end
local function bhv_inf_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    local starId = (o.oBehParams > 0) and o.oBehParams or 1
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0600)
    o.oPosY = o.oHomeY + math.sin(M.worldTick * 0.1) * 18
    if M.collectedStars[starId] then return end
    local m = gMarioStates[0]
    local dx, dy, dz = m.pos.x - o.oPosX, (m.pos.y + 80) - o.oPosY, m.pos.z - o.oPosZ
    if (dx * dx + dy * dy + dz * dz) < (135 * 135) then
        M.collectedStars[starId] = true
        if M.callbacks.onStarTouch then M.callbacks.onStarTouch(m, o, starId) end
        obj_mark_for_deletion(o)
    end
end

local function bhv_inf_bonus_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 24000
end
local function bhv_inf_bonus_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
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
    local dx, dy, dz = m.pos.x - o.oPosX, (m.pos.y + 80) - o.oPosY, m.pos.z - o.oPosZ
    if (dx * dx + dy * dy + dz * dz) < (135 * 135) then
        if M.callbacks.onBonusStarTouch then M.callbacks.onBonusStarTouch(m, o, o.oBehParams) end
        obj_mark_for_deletion(o)
    end
end

local function bhv_inf_master_aura_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 24000
end
local function bhv_inf_master_aura_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId or o.oTimer >= 14 then
        obj_mark_for_deletion(o); return
    end
    o.oPosY = o.oPosY + 6.5
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0B00)
    obj_scale(o, math.max(0.12, 1.0 - (o.oTimer / 14.0)) * 1.15)
end

local function bhv_inf_master_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 32767
    obj_scale(o, 1.50)
end
local function bhv_inf_master_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    local theme = M.activeMasterTheme or {}
    local rad   = theme.orbitRadius or 86
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + (theme.spinSpeed or 0x0D00))
    obj_scale(o, (theme.pulseBase or 1.48) + math.sin(M.worldTick * 0.18) * (theme.pulseAmp or 0.14))
    if (o.oTimer % 4) == 0 then
        local ang = M.worldTick * 0.24
        spawn_non_sync_object(M.id_bhvInfMasterAura, resolve_aura_model(theme.orbitEffect),
            o.oPosX + math.cos(ang) * rad, o.oPosY + math.sin(ang * 1.5) * 32, o.oPosZ + math.sin(ang) * rad,
            function(p) p.oAction = M.activeBuildId end)
    end
    if (o.oTimer % 7) == 0 then
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
    end
    if o.oTimer < 24 then
        o.oPosY = (o.oHomeY - 170) + (170 * (o.oTimer / 24.0))
        return
    end
    o.oPosY = o.oHomeY + math.sin(M.worldTick * 0.12) * 20
    local m = gMarioStates[0]
    local dx, dy, dz = m.pos.x - o.oPosX, (m.pos.y + 80) - o.oPosY, m.pos.z - o.oPosZ
    if (dx * dx + dy * dy + dz * dz) < (150 * 150) then
        if M.callbacks.onMasterStarTouch then M.callbacks.onMasterStarTouch(m, o) end
        obj_mark_for_deletion(o)
    end
end

-- Barreras Vanish Cap
local function bhv_inf_vanish_wall_init(o) init_static_surface(o, "wall", 3400) end
local function bhv_inf_vanish_wall_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    local m = gMarioStates[0]
    if o.oBehParams == 0 and (M.worldTick % 46) == 0 then
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY + 170, o.oPosZ, noop_setup)
    end
    if not (m and ((m.flags & MARIO_VANISH_CAP) ~= 0)) then
        load_object_collision_model()
    end
end

local function bhv_inf_vanish_cage_init(o) init_static_surface(o, "cage", 3400) end
local function bhv_inf_vanish_cage_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    local m = gMarioStates[0]
    if not (m and ((m.flags & MARIO_VANISH_CAP) ~= 0)) then
        load_object_collision_model()
    end
end

-- Interruptor Temporal + Estrella + Bloques efimeros
local function bhv_inf_timed_switch_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 26000
end
local function bhv_inf_timed_switch_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    local switchId = o.oBehParams
    local cfg      = M.timedSwitchData[switchId] or {}
    local durTicks = cfg.durationTicks or math.max(120, (o.oBehParams2ndByte or 8) * 30)
    local starId   = cfg.starId or math.floor(o.oHomeX or 0)
    if starId > 0 and M.collectedStars[starId] then obj_scale_xyz(o, 1.0, 0.25, 1.0); return end
    local st = M.timedSwitchTimers[switchId]
    if st and st.ticks > 0 then obj_scale_xyz(o, 1.0, 0.25, 1.0); return end
    obj_scale_xyz(o, 1.0, 1.0, 1.0)
    local m = gMarioStates[0]
    local dx, dy, dz = m.pos.x - o.oPosX, m.pos.y - o.oPosY, m.pos.z - o.oPosZ
    local pressed = (m.action == ACT_GROUND_POUND or m.action == ACT_GROUND_POUND_LAND or m.vel.y < -4 or dy <= 55)
    if (dx * dx + dz * dz) < (115 * 115) and dy >= -30 and dy <= 105 and pressed then
        M.activate_timed_switch(switchId, durTicks, cfg.label or "ESTRELLA TEMPORAL", starId, 48)
        play_sound(SOUND_GENERAL_PURPLE_SWITCH or SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
        if M.callbacks.onTimedSwitchPress then M.callbacks.onTimedSwitchPress(m, o, switchId, durTicks, starId) end
    end
end

local function bhv_inf_timed_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 32767
end
local function bhv_inf_timed_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId or M.collectedStars[o.oBehParams] then
        obj_mark_for_deletion(o); return
    end
    local st = M.timedSwitchTimers[o.oBehParams2ndByte or 1]
    if not st or st.ticks <= 0 then obj_scale(o, 0.001); return end
    local blinkHide = (st.ticks < 60) and ((M.worldTick % 4) < 2)
    obj_scale(o, blinkHide and 0.001 or 1.22)
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0B00)
    o.oPosY = o.oHomeY + math.sin(M.worldTick * 0.15) * 18
    if (M.worldTick % 8) == 0 then
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
    end
    local m = gMarioStates[0]
    local dx, dy, dz = m.pos.x - o.oPosX, (m.pos.y + 80) - o.oPosY, m.pos.z - o.oPosZ
    if (dx * dx + dy * dy + dz * dz) < (145 * 145) then
        M.collectedStars[o.oBehParams] = true
        st.ticks = 0; st.previewTicks = 0
        if M.callbacks.onStarTouch then M.callbacks.onStarTouch(m, o, o.oBehParams) end
        obj_mark_for_deletion(o)
    end
end

local function bhv_inf_timed_block_init(o) init_static_surface(o, "block", 3400) end
local function bhv_inf_timed_block_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    local st = M.timedSwitchTimers[o.oBehParams]
    if not st or st.ticks <= 0 then obj_scale(o, 0.001); return end
    local k = ((st.ticks < 45) and ((M.worldTick % 4) < 2)) and 0.90 or 1.0
    obj_scale_xyz(o, (o.oHomeX > 0 and o.oHomeX or 1.0) * k, (o.oHomeY > 0 and o.oHomeY or 1.0) * k, (o.oHomeZ > 0 and o.oHomeZ or 1.0) * k)
    load_object_collision_model()
end

-- ============================================================
-- JEFE CUSTOM: REY BOB-OMB SIN DUPLICACION NI CONGELAMIENTO (#11)
-- Estados oAction: 0=perseguir, 1=agarrado, 2=lanzado, 3=impacto, 4=rebote borde, 5=derrota
-- ============================================================
local function set_kb_anim(o, idx)
    if o.oAnimations and obj_init_animation and o.oBehParams2ndByte ~= idx then
        o.oBehParams2ndByte = idx
        pcall(obj_init_animation, o, idx)
    end
end

local function bhv_inf_king_bobomb_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_COMPUTE_DIST_TO_MARIO | OBJ_FLAG_HOLDABLE
    o.oDrawingDistance = 30000
    o.hitboxRadius     = 115
    o.hitboxHeight     = 150
    o.hurtboxRadius    = 95
    o.hurtboxHeight    = 130
    o.oIntangibleTimer = 0
    o.oInteractType    = INTERACT_GRABBABLE
    o.oAction          = 0
    o.oTimer           = 0
    o.oBehParams2ndByte = -1
    o.oHealth          = 3
    M.apply_object_anim(o, { "king_bobomb_seg5_anims_0500fe30" }, 5)
    o.oBehParams2ndByte = 5
end

local function bhv_inf_king_bobomb_loop(o)
    local d = M.kingBobombData[o.oBehParams]
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or not d or d.buildId ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    local m = gMarioStates[0]
    local hx, hy, hz = d.homeX, d.homeY, d.homeZ
    local maxR = d.arenaRad or 1150

    -- Transicion al ser agarrado por Mario
    if o.oHeldState == HELD_HELD then
        if o.oAction ~= 1 then
            o.oAction = 1
            o.oTimer  = 0
            set_kb_anim(o, 1)
            play_sound(SOUND_OBJ_KING_BOBOMB_GRABBED or SOUND_OBJ_DEFAULT_DEATH, m.marioObj.header.gfx.cameraToObject)
        end
        o.oInteractStatus = 0
        -- Si Mario lo carga demasiado tiempo (4.2s), se suelta
        if o.oTimer > 126 then
            if mario_drop_held_object then mario_drop_held_object(m) end
            o.oHeldState = HELD_FREE
            o.oAction = 0; o.oTimer = 0
            o.oVelY = 26
            m.forwardVel = -28; m.vel.y = 22
            set_mario_action(m, ACT_BACKWARD_AIR_KB, 0)
            play_sound(SOUND_OBJ_KING_BOBOMB_JUMP or SOUND_GENERAL_POUND_ROCK, m.marioObj.header.gfx.cameraToObject)
        end
        return
    elseif o.oHeldState == HELD_THROWN or o.oHeldState == HELD_DROPPED then
        local wasThrown = (o.oHeldState == HELD_THROWN)
        o.oHeldState = HELD_FREE
        o.oAction    = 2
        o.oTimer     = 0
        o.oMoveAngleYaw = m.faceAngle.y
        o.oFaceAngleYaw = m.faceAngle.y
        local rad = (m.faceAngle.y / 32768.0) * math.pi
        local spd = wasThrown and 44.0 or 16.0
        o.oVelX = math.sin(rad) * spd
        o.oVelZ = math.cos(rad) * spd
        o.oVelY = wasThrown and 34.0 or 16.0
        o.oIntangibleTimer = 18
        set_kb_anim(o, 6)
        play_sound(SOUND_OBJ_KING_BOBOMB_JUMP or SOUND_ACTION_THROW, m.marioObj.header.gfx.cameraToObject)
        return
    end

    if o.oIntangibleTimer > 0 then o.oIntangibleTimer = o.oIntangibleTimer - 1 end
    o.oInteractStatus = 0

    if o.oAction == 0 then
        -- Persecucion sobre la arena; solo agarrable desde la espalda (angulo > 65 grados)
        local dx, dz = m.pos.x - o.oPosX, m.pos.z - o.oPosZ
        local distM  = math.sqrt(dx * dx + dz * dz)
        local toM    = atan2s(dz, dx)
        local diff   = wrap_s16(toM - o.oFaceAngleYaw)

        if distM < 1850 then
            local turn = clamp_val(diff, -0x0260, 0x0260)
            o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + turn)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            local rad = (o.oFaceAngleYaw / 32768.0) * math.pi
            local spd = (o.oHealth <= 1) and 13.5 or 10.5
            local nx, nz = o.oPosX + math.sin(rad) * spd, o.oPosZ + math.cos(rad) * spd
            local fh = find_floor_height(nx, o.oPosY + 120, nz)
            local hdx, hdz = nx - hx, nz - hz
            if fh > (hy - 120) and (hdx * hdx + hdz * hdz) <= ((maxR - 140) * (maxR - 140)) then
                o.oPosX = nx; o.oPosZ = nz; o.oPosY = fh
                set_kb_anim(o, 0)
            else
                set_kb_anim(o, 5)
            end
        else
            set_kb_anim(o, 5)
        end

        -- Frente protegido / espalda agarrable
        local absDiff = math.abs(diff)
        if absDiff > 0x2E00 then
            o.oInteractType = INTERACT_GRABBABLE
        else
            o.oInteractType = INTERACT_DAMAGE
            o.oDamageOrCoinValue = 2
        end

    elseif o.oAction == 2 then
        -- Vuelo tras ser lanzado
        o.oInteractType = 0
        o.oPosX = o.oPosX + o.oVelX
        o.oPosZ = o.oPosZ + o.oVelZ
        o.oPosY = o.oPosY + o.oVelY
        o.oVelY = math.max(o.oVelY - 2.8, -58.0)

        local fh = find_floor_height(o.oPosX, o.oPosY + 100, o.oPosZ)
        local rdx, rdz = o.oPosX - hx, o.oPosZ - hz
        local outOfBounds = (o.oPosY < (hy - 220)) or ((rdx * rdx + rdz * rdz) > ((maxR + 180) * (maxR + 180)))

        if outOfBounds then
            -- Lanzado fuera del borde: salta de regreso al centro (como en BoB vanilla)
            o.oAction = 4; o.oTimer = 0
            play_sound(SOUND_OBJ_KING_BOBOMB_JUMP or SOUND_GENERAL_POUND_ROCK, m.marioObj.header.gfx.cameraToObject)
        elseif o.oVelY < 0 and fh > (hy - 160) and o.oPosY <= (fh + 14) then
            o.oPosY = fh
            o.oVelX, o.oVelY, o.oVelZ = 0, 0, 0
            o.oHealth = o.oHealth - 1
            play_sound(SOUND_GENERAL_POUND_ROCK, m.marioObj.header.gfx.cameraToObject)
            spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY + 50, o.oPosZ, noop_setup)
            if o.oHealth <= 0 then
                o.oAction = 5; o.oTimer = 0
                set_kb_anim(o, 9)
            else
                o.oAction = 3; o.oTimer = 0
                set_kb_anim(o, 7)
            end
        end

    elseif o.oAction == 3 then
        -- Recuperandose del golpe en el suelo
        o.oInteractType = 0
        if o.oTimer >= 42 then
            o.oAction = 0; o.oTimer = 0
            set_kb_anim(o, 5)
        end

    elseif o.oAction == 4 then
        -- Salto parabolico de regreso al centro de la arena
        o.oInteractType = 0
        local t = math.min(1.0, o.oTimer / 36.0)
        o.oPosX = o.oPosX + (hx - o.oPosX) * 0.14
        o.oPosZ = o.oPosZ + (hz - o.oPosZ) * 0.14
        o.oPosY = hy + math.sin(t * math.pi) * 440
        if o.oTimer >= 36 then
            o.oPosX, o.oPosY, o.oPosZ = hx, hy, hz
            o.oAction = 0; o.oTimer = 0
            play_sound(SOUND_GENERAL_POUND_ROCK, m.marioObj.header.gfx.cameraToObject)
            set_kb_anim(o, 5)
        end

    elseif o.oAction == 5 then
        -- Explosion final y victoria
        o.oInteractType = 0
        obj_scale(o, 1.0 + math.sin(o.oTimer * 0.7) * 0.12)
        if (o.oTimer % 6) == 0 then
            spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY + 90, o.oPosZ, noop_setup)
        end
        if o.oTimer >= 44 then
            d.defeated = true
            play_sound(SOUND_GENERAL2_BOBOMB_EXPLOSION or SOUND_GENERAL_POUND_ROCK, m.marioObj.header.gfx.cameraToObject)
            if M.callbacks.onKingBobombDefeat then M.callbacks.onKingBobombDefeat(m, o, d) end
            obj_mark_for_deletion(o)
        end
    end
end

-- ============================================================
-- PERSECUCION REAL: MIPS CON ANIMACIONES Y AGARRE FISICO (#14)
-- ============================================================
local function step_floor_flee(o, m, homeX, homeY, homeZ, maxRad, speed, hopHeight)
    local dx, dz = o.oPosX - m.pos.x, o.oPosZ - m.pos.z
    local baseYaw = atan2s(dz, dx)
    local offsets = { 0, 0x1800, -0x1800, 0x3200, -0x3200, 0x5200, -0x5200, 0x7000 }
    local moved = false
    for _, off in ipairs(offsets) do
        local tryYaw = wrap_s16(baseYaw + off)
        local rad = (tryYaw / 32768.0) * math.pi
        local nx = o.oPosX + math.sin(rad) * speed
        local nz = o.oPosZ + math.cos(rad) * speed
        local hdx, hdz = nx - homeX, nz - homeZ
        if (hdx * hdx + hdz * hdz) <= (maxRad * maxRad) then
            local fh = find_floor_height(nx, o.oPosY + 130, nz)
            if fh > (homeY - 220) and fh < (homeY + 340) and (M.activeWaterLevel == nil or fh > M.activeWaterLevel + 25) then
                o.oPosX = nx
                o.oPosZ = nz
                o.oPosY = fh + math.abs(math.sin(M.worldTick * 0.42)) * (hopHeight or 18)
                o.oFaceAngleYaw = tryYaw
                o.oMoveAngleYaw = tryYaw
                moved = true
                break
            end
        end
    end
    return moved
end

local function bhv_inf_mips_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_COMPUTE_DIST_TO_MARIO | OBJ_FLAG_HOLDABLE
    o.oDrawingDistance = 26000
    o.hitboxRadius     = 68
    o.hitboxHeight     = 85
    o.oIntangibleTimer = 0
    o.oInteractType    = INTERACT_GRABBABLE
    o.oAction          = 0
    o.oBehParams2ndByte = -1
    M.apply_object_anim(o, { "mips_seg6_anims_06015634" }, 0)
    o.oBehParams2ndByte = 0
end

local function bhv_inf_mips_loop(o)
    local d = M.mipsData[o.oBehParams]
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or not d or d.buildId ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    local m = gMarioStates[0]
    o.oFaceAnglePitch = 0; o.oFaceAngleRoll = 0
    o.oInteractStatus = 0

    local function set_m_anim(idx)
        if o.oAnimations and obj_init_animation and o.oBehParams2ndByte ~= idx then
            o.oBehParams2ndByte = idx
            pcall(obj_init_animation, o, idx)
        end
    end

    if o.oHeldState == HELD_HELD then
        set_m_anim(2) -- Pateando en brazos (vanilla)
        if not d.catchTriggered then
            d.heldTimer = (d.heldTimer or 0) + 1
            if d.heldTimer >= 14 then
                d.catchTriggered = true
                if mario_drop_held_object then mario_drop_held_object(m) end
                o.oHeldState = HELD_FREE
                local rad = (m.faceAngle.y / 32768.0) * math.pi
                o.oPosX = m.pos.x + math.sin(rad) * 110
                o.oPosZ = m.pos.z + math.cos(rad) * 110
                local fh = find_floor_height(o.oPosX, m.pos.y + 100, o.oPosZ)
                o.oPosY = (fh > -9000) and fh or m.pos.y
                o.oFaceAngleYaw = wrap_s16(m.faceAngle.y + 0x8000)
                set_m_anim(0)
                if M.callbacks.onMipsCatch then M.callbacks.onMipsCatch(m, o, d.npcId) end
            end
        end
        return
    elseif o.oHeldState == HELD_THROWN or o.oHeldState == HELD_DROPPED then
        o.oHeldState = HELD_FREE
    end

    if d.completed then
        o.oInteractType = 0
        set_m_anim(0)
        local dx, dz = m.pos.x - o.oPosX, m.pos.z - o.oPosZ
        if (dx * dx + dz * dz) < (460 * 460) then
            o.oFaceAngleYaw = atan2s(dz, dx)
        end
        return
    end

    o.oInteractType = INTERACT_GRABBABLE
    local dx, dy, dz = m.pos.x - o.oPosX, m.pos.y - o.oPosY, m.pos.z - o.oPosZ
    local distSq = dx * dx + dz * dz
    if (not M.interactionLocked) and distSq < (1150 * 1150) and math.abs(dy) < 380 then
        set_m_anim(1) -- Saltando/huyendo (vanilla)
        step_floor_flee(o, m, d.homeX, d.homeY, d.homeZ, d.patrolRadius or 950, d.chaseSpeed or 20.5, 22)
    else
        set_m_anim(0)
        local fh = find_floor_height(o.oPosX, o.oPosY + 100, o.oPosZ)
        if fh > -9000 then o.oPosY = fh end
    end
end

-- ============================================================
-- UKIKI LADRON DE ESTRELLAS (ROBA UNA ESTRELLA TUYA Y HUYE) (#14)
-- ============================================================
local function bhv_inf_carried_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oDrawingDistance = 26000
    obj_scale(o, 0.72)
end
local function bhv_inf_carried_star_loop(o)
    local d = M.ukikiData[o.oBehParams]
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or not d or d.buildId ~= M.activeBuildId or (not d.holdingStolen) or d.completed then
        obj_mark_for_deletion(o); return
    end
    local owner = d.obj
    if not owner or owner.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        obj_mark_for_deletion(o); return
    end
    o.oPosX = owner.oPosX
    o.oPosY = owner.oPosY + 138 + math.sin(M.worldTick * 0.25) * 12
    o.oPosZ = owner.oPosZ
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0B00)
end

local function bhv_inf_ukiki_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_COMPUTE_DIST_TO_MARIO | OBJ_FLAG_HOLDABLE
    o.oDrawingDistance = 26000
    o.hitboxRadius     = 72
    o.hitboxHeight     = 95
    o.oIntangibleTimer = 0
    o.oInteractType    = INTERACT_GRABBABLE
    o.oAction          = 0 -- 0=acechando/acercandose, 1=huyendo con estrella robada, 2=atrapado/completado
    o.oBehParams2ndByte = -1
    M.apply_object_anim(o, { "ukiki_seg5_anims_05015784" }, 4)
    o.oBehParams2ndByte = 4
end

local function bhv_inf_ukiki_loop(o)
    local d = M.ukikiData[o.oBehParams]
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or not d or d.buildId ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    d.obj = o
    local m = gMarioStates[0]
    o.oFaceAnglePitch = 0; o.oFaceAngleRoll = 0
    o.oInteractStatus = 0

    local function set_u_anim(idx)
        if o.oAnimations and obj_init_animation and o.oBehParams2ndByte ~= idx then
            o.oBehParams2ndByte = idx
            pcall(obj_init_animation, o, idx)
        end
    end

    if o.oHeldState == HELD_HELD then
        set_u_anim(5)
        if not d.catchTriggered then
            d.heldTimer = (d.heldTimer or 0) + 1
            if d.heldTimer >= 14 then
                d.catchTriggered = true
                d.completed      = true
                d.holdingStolen  = false
                if mario_drop_held_object then mario_drop_held_object(m) end
                o.oHeldState = HELD_FREE
                local rad = (m.faceAngle.y / 32768.0) * math.pi
                o.oPosX = m.pos.x + math.sin(rad) * 115
                o.oPosZ = m.pos.z + math.cos(rad) * 115
                local fh = find_floor_height(o.oPosX, m.pos.y + 100, o.oPosZ)
                o.oPosY = (fh > -9000) and fh or m.pos.y
                o.oFaceAngleYaw = wrap_s16(m.faceAngle.y + 0x8000)
                set_u_anim(4)
                if M.callbacks.onUkikiCatch then M.callbacks.onUkikiCatch(m, o, d.npcId) end
            end
        end
        return
    elseif o.oHeldState == HELD_THROWN or o.oHeldState == HELD_DROPPED then
        o.oHeldState = HELD_FREE
    end

    if d.completed then
        o.oInteractType = 0
        set_u_anim(4)
        local dx, dz = m.pos.x - o.oPosX, m.pos.z - o.oPosZ
        if (dx * dx + dz * dz) < (460 * 460) then o.oFaceAngleYaw = atan2s(dz, dx) end
        return
    end

    local dx, dy, dz = m.pos.x - o.oPosX, m.pos.y - o.oPosY, m.pos.z - o.oPosZ
    local distSq = dx * dx + dz * dz

    if not d.hasStolen then
        -- Acecha y se lanza hacia Mario para robarle una estrella propia
        o.oInteractType = INTERACT_GRABBABLE
        if (not M.interactionLocked) and distSq < (125 * 125) and math.abs(dy) < 120 then
            d.hasStolen     = true
            d.holdingStolen = true
            play_sound(SOUND_OBJ_UKIKI_CHATTER_LONG or SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
            spawn_non_sync_object(M.id_bhvInfCarriedStar, E_MODEL_STAR, o.oPosX, o.oPosY + 140, o.oPosZ, function(s)
                s.oBehParams = o.oBehParams
                M.track_local_obj(s, "carried_star", true)
            end)
            if M.callbacks.onUkikiSteal then M.callbacks.onUkikiSteal(m, o, d.npcId) end
        elseif (not M.interactionLocked) and distSq < (780 * 780) and math.abs(dy) < 280 then
            local toM = atan2s(dz, dx)
            local rad = (toM / 32768.0) * math.pi
            local nx, nz = o.oPosX + math.sin(rad) * 16.5, o.oPosZ + math.cos(rad) * 16.5
            local fh = find_floor_height(nx, o.oPosY + 120, nz)
            if fh > (d.homeY - 180) and fh < (d.homeY + 260) then
                o.oPosX, o.oPosZ = nx, nz
                o.oPosY = fh + math.abs(math.sin(M.worldTick * 0.45)) * 18
                o.oFaceAngleYaw = toM; o.oMoveAngleYaw = toM
                set_u_anim(0)
            end
        else
            set_u_anim(4)
        end
    else
        -- Huye activamente por el terreno cargando la estrella robada
        o.oInteractType = INTERACT_GRABBABLE
        if (not M.interactionLocked) and distSq < (1350 * 1350) and math.abs(dy) < 420 then
            set_u_anim(0)
            step_floor_flee(o, m, d.homeX, d.homeY, d.homeZ, d.patrolRadius or 1150, d.chaseSpeed or 22.0, 26)
        else
            set_u_anim(4)
            local fh = find_floor_height(o.oPosX, o.oPosY + 100, o.oPosZ)
            if fh > -9000 then o.oPosY = fh end
        end
    end
end

-- ============================================================
-- HUB, SEMILLAS ENLAZADAS, DIARIO Y NPCS DIALOGABLES
-- ============================================================
local function bhv_inf_portal_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 26000
    o.oSubAction = 28
end
local function bhv_inf_portal_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    if o.oSubAction > 0 then o.oSubAction = o.oSubAction - 1 end
    local pData = M.portalData[o.oBehParams]
    if not pData then return end

    if (M.worldTick % 12) == (o.oBehParams % 12) then
        local ang = M.worldTick * 0.25
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES,
            o.oPosX + math.cos(ang) * 75, o.oPosY + 100, o.oPosZ + math.sin(ang) * 75, noop_setup)
    end

    local m = gMarioStates[0]
    local dx, dy, dz = m.pos.x - o.oPosX, m.pos.y - o.oPosY, m.pos.z - o.oPosZ
    local distSq = dx * dx + dz * dz

    if pData.requireButton then
        if distSq < (225 * 225) and math.abs(dy) < 180 and o.oSubAction == 0 then
            M.offer_interactable("portal", o.oBehParams, o, pData.label or "[B] Usar Portal", distSq)
        end
    else
        if distSq < (280 * 280) and math.abs(dy) < 220 and o.oSubAction == 0 then
            M.offer_interactable("portal", o.oBehParams, o, pData.label or "Entra al pasaje o pulsa [B]", distSq)
        end
        if o.oSubAction == 0 and (not M.interactionLocked) and distSq < (145 * 145) and math.abs(dy) < 190 then
            o.oSubAction = 60
            if M.callbacks.onPortalUse then M.callbacks.onPortalUse(m, o, pData.kind, pData.param) end
        end
    end
end

local function bhv_inf_terminal_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 18000
    o.oSubAction = 0
end
local function bhv_inf_terminal_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    if o.oSubAction > 0 then o.oSubAction = o.oSubAction - 1 end
    local tData = M.terminalData[o.oBehParams]
    if not tData then return end
    local m = gMarioStates[0]
    local dx, dy, dz = m.pos.x - o.oPosX, m.pos.y - o.oPosY, m.pos.z - o.oPosZ
    local distSq = dx * dx + dz * dz
    if distSq < (215 * 215) and math.abs(dy) < 160 and o.oSubAction == 0 then
        M.offer_interactable("terminal", o.oBehParams, o, tData.label or "[B] Abrir Diario de Semillas", distSq)
    end
end

local function bhv_inf_npc_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 26000
    o.oFaceAnglePitch = 0; o.oFaceAngleRoll = 0
    o.oMoveAnglePitch = 0; o.oMoveAngleRoll = 0
    o.oSubAction = 0
end
local function bhv_inf_npc_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o); return
    end
    if o.oSubAction > 0 then o.oSubAction = o.oSubAction - 1 end
    o.oFaceAnglePitch = 0; o.oFaceAngleRoll = 0
    o.oMoveAnglePitch = 0; o.oMoveAngleRoll = 0

    local npcId = o.oBehParams
    local data  = M.npcData[npcId]
    if not data then return end

    local m = gMarioStates[0]
    local dx, dy, dz = m.pos.x - o.oPosX, m.pos.y - o.oPosY, m.pos.z - o.oPosZ
    local distSq = dx * dx + dz * dz

    if distSq < (500 * 500) then
        local targetYaw = atan2s(dz, dx)
        o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + clamp_val(wrap_s16(targetYaw - o.oFaceAngleYaw), -0x0700, 0x0700))
        o.oMoveAngleYaw = o.oFaceAngleYaw
    end
    if data.hasStar and (not data.completed) and (M.worldTick % 24) == (npcId % 24) then
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY + 130, o.oPosZ, noop_setup)
    end
    if distSq < (210 * 210) and math.abs(dy) < 160 and o.oSubAction == 0 then
        M.offer_interactable("npc", npcId, o, "[B] Hablar con " .. tostring(data.name or "Habitante"), distSq)
    end
end

-- Registro de behaviors custom
M.id_bhvInfBlock        = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_block_init,         loop_static_surface,        "bhvInfBlock")
M.id_bhvInfRamp         = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_ramp_init,          loop_static_surface,        "bhvInfRamp")
M.id_bhvInfHill         = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_hill_init,          loop_static_surface,        "bhvInfHill")
M.id_bhvInfOcta         = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_octa_init,          loop_static_surface,        "bhvInfOcta")
M.id_bhvInfWall         = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_wall_init,          loop_static_surface,        "bhvInfWall")
M.id_bhvInfTerrain      = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_terrain_init,       loop_static_surface,        "bhvInfTerrain")
M.id_bhvInfCliff        = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_cliff_init,         loop_static_surface,        "bhvInfCliff")
M.id_bhvInfBridge       = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_bridge_init,        loop_static_surface,        "bhvInfBridge")
M.id_bhvInfPillar       = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_pillar_init,        loop_static_surface,        "bhvInfPillar")
M.id_bhvInfCannonPit    = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_cannon_pit_init,    loop_static_surface,        "bhvInfCannonPit")
M.id_bhvInfBossArena    = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_boss_arena_init,    loop_static_surface,        "bhvInfBossArena")
M.id_bhvInfMountainCave = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_mountain_cave_init, loop_static_surface,        "bhvInfMountainCave")
M.id_bhvInfMtnCore      = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_mtn_core_init,      loop_static_surface,        "bhvInfMtnCore")
M.id_bhvInfMtnRoad      = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_mtn_road_init,      loop_static_surface,        "bhvInfMtnRoad")
M.id_bhvInfMtnHelix     = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_mtn_helix_init,    loop_static_surface,     "bhvInfMtnHelix")
M.id_bhvInfMtnWfGorge   = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_mtn_wf_gorge_init, loop_static_surface,     "bhvInfMtnWfGorge")
M.id_bhvInfMtnSummit    = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_mtn_summit_init,   loop_static_surface,     "bhvInfMtnSummit")
M.id_bhvInfEdgeSlope    = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_edge_slope_init,   loop_static_surface,     "bhvInfEdgeSlope")
M.id_bhvInfEdgeCorner   = hook_behavior(nil, OBJ_LIST_SURFACE, true, bhv_inf_edge_corner_init, loop_static_surface, "bhvInfEdgeCorner")
M.id_bhvInfMtnSeg       = hook_behavior(nil, OBJ_LIST_SURFACE, true, bhv_inf_mtn_seg_init,     loop_static_surface, "bhvInfMtnSeg")
M.id_bhvInfMtnBoulder   = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_mtn_boulder_init,  bhv_inf_mtn_boulder_loop,"bhvInfMtnBoulder")
M.id_bhvInfMtnWarp      = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_mtn_warp_init,     bhv_inf_mtn_warp_loop,   "bhvInfMtnWarp")
M.id_bhvInfSpin         = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_spin_init,          bhv_inf_spin_loop,          "bhvInfSpin")
M.id_bhvInfMover        = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_mover_init,         bhv_inf_mover_loop,         "bhvInfMover")
M.id_bhvInfWater        = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, true, bhv_inf_water_init,         bhv_inf_water_loop,         "bhvInfWater")
M.id_bhvInfWaterfall    = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, true, bhv_inf_waterfall_init,     bhv_inf_waterfall_loop,     "bhvInfWaterfall")
M.id_bhvInfWindPuff     = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, true, bhv_inf_wind_puff_init,     bhv_inf_wind_puff_loop,     "bhvInfWindPuff")
M.id_bhvInfCoin         = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_coin_init,          bhv_inf_coin_loop,          "bhvInfCoin")
M.id_bhvInfBlueCoin     = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_blue_coin_init,     bhv_inf_blue_coin_loop,     "bhvInfBlueCoin")
M.id_bhvInfRedCoin      = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_red_coin_init,      bhv_inf_red_coin_loop,      "bhvInfRedCoin")
M.id_bhvInfSecret       = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_secret_init,        bhv_inf_secret_loop,        "bhvInfSecret")
M.id_bhvInfStar         = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_star_init,          bhv_inf_star_loop,          "bhvInfStar")
M.id_bhvInfBonusStar    = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_bonus_star_init,    bhv_inf_bonus_star_loop,    "bhvInfBonusStar")
M.id_bhvInfMasterAura   = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, true, bhv_inf_master_aura_init,   bhv_inf_master_aura_loop,   "bhvInfMasterAura")
M.id_bhvInfMasterStar   = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_master_star_init,   bhv_inf_master_star_loop,   "bhvInfMasterStar")
M.id_bhvInfVanishWall   = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_vanish_wall_init,   bhv_inf_vanish_wall_loop,   "bhvInfVanishWall")
M.id_bhvInfVanishCage   = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_vanish_cage_init,   bhv_inf_vanish_cage_loop,   "bhvInfVanishCage")
M.id_bhvInfTimedSwitch  = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_timed_switch_init,  bhv_inf_timed_switch_loop,  "bhvInfTimedSwitch")
M.id_bhvInfTimedStar    = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_timed_star_init,    bhv_inf_timed_star_loop,    "bhvInfTimedStar")
M.id_bhvInfTimedBlock   = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_timed_block_init,   bhv_inf_timed_block_loop,   "bhvInfTimedBlock")
M.id_bhvInfKingBobomb   = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_king_bobomb_init,   bhv_inf_king_bobomb_loop,   "bhvInfKingBobomb")
M.id_bhvInfMips         = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_mips_init,          bhv_inf_mips_loop,          "bhvInfMips")
M.id_bhvInfUkiki        = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_ukiki_init,         bhv_inf_ukiki_loop,         "bhvInfUkiki")
M.id_bhvInfCarriedStar  = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, true, bhv_inf_carried_star_init,  bhv_inf_carried_star_loop,  "bhvInfCarriedStar")
M.id_bhvInfPortal       = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_portal_init,        bhv_inf_portal_loop,        "bhvInfPortal")
M.id_bhvInfTerminal     = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_terminal_init,      bhv_inf_terminal_loop,      "bhvInfTerminal")
M.id_bhvInfNpc          = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_npc_init,           bhv_inf_npc_loop,           "bhvInfNpc")

local ALL_CUSTOM_BHVS = {
    M.id_bhvInfBlock, M.id_bhvInfRamp, M.id_bhvInfHill, M.id_bhvInfOcta, M.id_bhvInfWall,
    M.id_bhvInfTerrain, M.id_bhvInfCliff, M.id_bhvInfBridge, M.id_bhvInfPillar,
    M.id_bhvInfCannonPit, M.id_bhvInfBossArena, M.id_bhvInfMountainCave, M.id_bhvInfMtnCore, M.id_bhvInfMtnRoad,
    M.id_bhvInfSpin, M.id_bhvInfMover, M.id_bhvInfWater, M.id_bhvInfWaterfall, M.id_bhvInfWindPuff,
    M.id_bhvInfCoin, M.id_bhvInfBlueCoin, M.id_bhvInfRedCoin, M.id_bhvInfSecret,
    M.id_bhvInfStar, M.id_bhvInfBonusStar, M.id_bhvInfMasterAura, M.id_bhvInfMasterStar,
    M.id_bhvInfVanishWall, M.id_bhvInfVanishCage,
    M.id_bhvInfTimedSwitch, M.id_bhvInfTimedStar, M.id_bhvInfTimedBlock,
    M.id_bhvInfKingBobomb, M.id_bhvInfMips, M.id_bhvInfUkiki, M.id_bhvInfCarriedStar,
    M.id_bhvInfPortal, M.id_bhvInfTerminal, M.id_bhvInfNpc,
    M.id_bhvInfMtnHelix, M.id_bhvInfMtnWfGorge, M.id_bhvInfMtnSummit,
    M.id_bhvInfEdgeSlope, M.id_bhvInfMtnBoulder, M.id_bhvInfMtnWarp,
    M.id_bhvInfEdgeCorner, M.id_bhvInfMtnSeg,
}

function M.clear_all_local_objects()
    M.activeBuildId = M.activeBuildId + 1
    if M.activeBuildId > 1000000000 then M.activeBuildId = 1 end

    for _, entry in ipairs(M.trackedLocalObjs) do
        local o = entry.obj
        if o ~= nil and o.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
            obj_mark_for_deletion(o)
        end
    end
    M.trackedLocalObjs  = {}
    M.timedSwitchData   = {}
    M.timedSwitchTimers = {}
    M.windZones         = {}
    M.npcData           = {}
    M.portalData        = {}
    M.terminalData      = {}
    M.kingBobombData    = {}
    M.mipsData          = {}
    M.ukikiData         = {}
    M.boulderData       = {}
    M.mtnWarpData       = {}
    M.mtnWarpCooldown  = 0
    M.localWaterPools  = {}
    M.baseWaterY       = nil
    M.activeLocalPoolY = nil
    M.mtnWarpCooldown   = 0
    M.localWaterPools   = {}    -- { x, z, r, waterY, floorY }
    M.baseWaterY        = nil   -- Nivel global real del mapa (-11000 en mapas secos)
    M.activeLocalPoolY  = nil

    function M.set_base_water_level(y)
        M.baseWaterY = (y ~= nil) and y or -11000
        M.activeLocalPoolY = nil
    end

    function M.register_swimmable_pool(x, z, r, waterY, floorY)
        table.insert(M.localWaterPools, {
            x = x, z = z, r = r or 720,
            waterY = waterY,
            floorY = floorY or (waterY - 400),
        })
    end

    function M.update_local_water_pools()
        if #M.localWaterPools == 0 or not set_water_level then return end
        local m = gMarioStates[0]
        if not m then return end

        if M.baseWaterY == nil then
            local cur = (get_water_level and get_water_level(0)) or -11000
            M.baseWaterY = cur
        end

        local desiredY = nil
        for _, p in ipairs(M.localWaterPools) do
            local dx, dz = m.pos.x - p.x, m.pos.z - p.z
            local limR = p.r + 24
            if (dx * dx + dz * dz) <= (limR * limR)
            and m.pos.y >= (p.floorY - 90)
            and m.pos.y <= (p.waterY + 340) then
                desiredY = p.waterY
                break
            end
        end

        if desiredY ~= nil then
            if M.activeLocalPoolY ~= desiredY then
                M.activeLocalPoolY = desiredY
                set_water_level(0, desiredY, false)
            end
        elseif M.activeLocalPoolY ~= nil then
            M.activeLocalPoolY = nil
            set_water_level(0, M.baseWaterY, false)
        end
    end

    for _, h in ipairs(M.pendingAnims) do
        if h.dummyObj and h.dummyObj.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
            obj_mark_for_deletion(h.dummyObj)
        end
    end
    
    M.pendingAnims      = {}
    M.bestInteractable  = nil
    M.nearbyPrompt      = nil
    M.activeLocalTimer  = nil
    M.activePreview     = nil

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

    M.activeWaterLevel = nil
    if set_water_level then
        set_water_level(0, -10000, false)
    elseif gEnvironmentRegions then
        gEnvironmentRegions[6] = -10000
    end
end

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
            obj_scale_xyz(o, 2.05, 1.0, 2.05)
            M.track_local_obj(o, "water")
        end)
    end
end

function M.collect_runtime_stats()
    local m = gMarioStates[0]
    local totalSurfaceObjs, loadedSurfaceObjs, totalTrisEst, activeTrisEst = 0, 0, 0, 0
    local byType = {}

    for _, entry in ipairs(M.trackedLocalObjs) do
        local o, key = entry.obj, entry.kind
        local trisPerObj = M.ACTOR_TRI_COUNTS[key]
        if trisPerObj and o ~= nil and o.activeFlags ~= ACTIVE_FLAG_DEACTIVATED and o.oAction == M.activeBuildId then
            byType[key] = (byType[key] or 0) + 1
            totalSurfaceObjs = totalSurfaceObjs + 1
            totalTrisEst = totalTrisEst + trisPerObj
            local dx, dy, dz = m.pos.x - o.oPosX, m.pos.y - o.oPosY, m.pos.z - o.oPosZ
            local colDist = o.oCollisionDistance or 2800
            if (dx * dx + dy * dy + dz * dz) <= (colDist * colDist) then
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
                if o.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then totalActiveObjs = totalActiveObjs + 1 end
                o = obj_get_next(o)
            end
        end
    end

    return {
        totalActiveObjs = totalActiveObjs, totalSurfaceObjs = totalSurfaceObjs,
        loadedSurfaceObjs = loadedSurfaceObjs, totalTrisEst = totalTrisEst,
        activeTrisEst = activeTrisEst, byType = byType,
    }
end

return M
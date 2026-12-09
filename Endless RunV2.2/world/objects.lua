-- world/objects.lua
-- Modelos (13 actores C custom), colisiones fisicas, agua dinamica, zonas de viento (Metal Cap),
-- rastreo por generacion (activeBuildId), habilitacion de cajas de gorras vanilla,
-- interruptor temporal con camara de 1.5s, interactuables sin punetazo y Surface Pool.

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

-- Variantes visuales de inf_cage (oAnimState)
M.CAGE_BARS  = 0 -- Reja metalica
M.CAGE_GLASS = 1 -- Panel de cristal translucido

-- Tipos de gorra vanilla para id_bhvExclamationBox (oBehParams2ndByte)
M.CAP_WING   = 0 -- Caja roja (Wing Cap)
M.CAP_METAL  = 1 -- Caja verde (Metal Cap)
M.CAP_VANISH = 2 -- Caja azul (Vanish Cap)

-- Tipos de portal y terminal
M.PORTAL_HUB_PAINTING = 1 -- Cuadro en el Hub -> entra a semilla aleatoria
M.PORTAL_SEED_EXIT    = 2 -- Salida voluntaria segura en semilla -> regresa al Hub
M.PORTAL_HUB_DIRECT   = 3 -- Entrada directa reservada

M.TERM_JOURNAL = 1 -- Atril del Diario en el Hub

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

-- Modelos de los 13 actores custom (11 de Fase 2 + inf_cage + inf_waterfall)
M.E_MODEL_INF_BLOCK     = smlua_model_util_get_id("inf_block_geo")
M.E_MODEL_INF_RAMP      = smlua_model_util_get_id("inf_ramp_geo")
M.E_MODEL_INF_WALL      = smlua_model_util_get_id("inf_wall_geo")
M.E_MODEL_INF_SPIN      = smlua_model_util_get_id("inf_spin_geo")
M.E_MODEL_INF_HILL      = smlua_model_util_get_id("inf_hill_geo")
M.E_MODEL_INF_OCTA      = smlua_model_util_get_id("inf_octa_geo")
M.E_MODEL_INF_TERRAIN   = smlua_model_util_get_id("inf_terrain_geo")
M.E_MODEL_INF_CLIFF     = smlua_model_util_get_id("inf_cliff_geo")
M.E_MODEL_INF_BRIDGE    = smlua_model_util_get_id("inf_bridge_geo")
M.E_MODEL_INF_PILLAR    = smlua_model_util_get_id("inf_pillar_geo")
M.E_MODEL_INF_WATER     = smlua_model_util_get_id("inf_water_geo")
M.E_MODEL_INF_CAGE      = smlua_model_util_get_id("inf_cage_geo")
M.E_MODEL_INF_WATERFALL = smlua_model_util_get_id("inf_waterfall_geo")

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

M.COL_INF_CAGE        = smlua_collision_util_get("inf_cage_collision")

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
    cage = {
        [M.SURF_DEFAULT] = M.COL_INF_CAGE,
    },
}

function M.get_collision(kind, surfCode)
    local map = COLLISION_TABLE[kind]
    if not map then return M.COL_INF_BLOCK end
    return map[surfCode] or map[M.SURF_DEFAULT]
end

-- Conteo exacto auditado del Surface Pool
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
    vanish  = 12,
    cage    = 10,
    tblock  = 12,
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

-- Estado mutable de Fase 3.5
M.timedSwitchData   = {} -- [switchId] = { starId, label, durationTicks, previewX, previewY, previewZ }
M.timedSwitchTimers = {} -- [switchId] = { ticks, maxTicks, previewTicks, label, starId, previewX, previewY, previewZ }
M.windZones         = {} -- corredores de viento fuerte para retos Metal Cap
M.npcData           = {} -- [npcId]    = { name, role, mode, patrolRadius, chaseSpeed, hasStar, completed }
M.portalData        = {} -- [portalId] = { kind, label, requireButton, param }
M.terminalData      = {} -- [termId]   = { kind, label }
M.activeMasterTheme = nil
M.interactionLocked = false
M.bestInteractable  = nil -- { kind, id, obj, prompt, distSq, tick }
M.nearbyPrompt      = nil -- { text, distSq, tick }
M.activeLocalTimer  = nil -- { label, ticks, maxTicks, previewTicks, id }
M.activePreview     = nil -- { x, y, z, ticks, maxTicks } para camara de 1.5s

M.callbacks = {
    onCoinTouch        = nil,
    onRedCoinTouch     = nil,
    onSecretTouch      = nil,
    onStarTouch        = nil,
    onBonusStarTouch   = nil,
    onMasterStarTouch  = nil,
    onTimedSwitchPress = nil,
    onPortalUse        = nil,
    onTerminalUse      = nil,
    onNpcInteract      = nil,
}

function M.set_master_theme(theme)
    M.activeMasterTheme = theme
end

function M.count_collected(tbl)
    local c = 0
    for _, v in pairs(tbl) do
        if v then c = c + 1 end
    end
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

-- Registra el objeto mas cercano interactuable con [B] para interceptarlo ANTES de que Mario lance punetazo
function M.offer_interactable(kind, id, obj, prompt, distSq)
    if M.interactionLocked or not obj then return end
    M.offer_nearby_prompt(prompt, distSq)
    local cur = M.bestInteractable
    if not cur or cur.tick ~= M.worldTick or distSq < cur.distSq then
        M.bestInteractable = {
            kind   = kind,
            id     = id,
            obj    = obj,
            prompt = prompt,
            distSq = distSq,
            tick   = M.worldTick,
        }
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
        if tData then
            M.callbacks.onTerminalUse(m, item.obj, tData.kind)
            return true
        end
    elseif item.kind == "portal" and M.callbacks.onPortalUse then
        local pData = M.portalData[item.id]
        if pData then
            M.callbacks.onPortalUse(m, item.obj, pData.kind, pData.param)
            return true
        end
    end
    return false
end

-- ============================================================
-- CAJAS DE GORRAS VANILLA (WING/METAL/VANISH A TAMANO REAL 2.0)
-- ============================================================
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

-- ============================================================
-- ZONAS DE VIENTO FUERTE (RETO CREATIVO DE METAL CAP)
-- ============================================================
function M.add_wind_zone(cx, baseY, cz, pushYaw, width, length, height, strength)
    local rad = (wrap_s16(pushYaw) / 32768.0) * math.pi
    local dx, dz = math.sin(rad), math.cos(rad)
    table.insert(M.windZones, {
        x         = cx,
        y         = baseY,
        z         = cz,
        dirX      = dx,
        dirZ      = dz,
        cosY      = math.cos(rad),
        sinY      = math.sin(rad),
        halfW     = (width or 440) * 0.5,
        halfL     = (length or 950) * 0.5,
        minY      = baseY - 40,
        maxY      = baseY + (height or 420),
        strength  = strength or 24.0,
    })
end

function M.update_wind_zones(m)
    if #M.windZones == 0 or not m then return end
    local isMetal = (m.flags & MARIO_METAL_CAP) ~= 0

    for idx, z in ipairs(M.windZones) do
        -- Particulas visuales de corriente de viento cuando Mario esta cerca
        local mdx = m.pos.x - z.x
        local mdz = m.pos.z - z.z
        if (mdx * mdx + mdz * mdz) < (2400 * 2400) and ((M.worldTick + idx * 3) % 5) == 0 then
            local lat = (((M.worldTick * 73 + idx * 131) % 200) / 100.0 - 1.0) * (z.halfW * 0.85)
            local sx  = z.x - z.dirX * (z.halfL * 0.85) + z.dirZ * lat
            local sz  = z.z - z.dirZ * (z.halfL * 0.85) - z.dirX * lat
            local sy  = z.y + 60 + ((M.worldTick * 37 + idx * 53) % 190)
            spawn_non_sync_object(M.id_bhvInfWindPuff, E_MODEL_MIST or E_MODEL_SPARKLES, sx, sy, sz, function(p)
                p.oAction = M.activeBuildId
                p.oVelX   = z.dirX * 36.0
                p.oVelY   = 1.5
                p.oVelZ   = z.dirZ * 36.0
                p.oHomeX  = math.max(12, math.floor((z.halfL * 1.7) / 36.0))
            end)
        end

        -- Verificar si Mario esta dentro del corredor
        if m.pos.y >= z.minY and m.pos.y <= z.maxY then
            local lx = mdx * z.cosY - mdz * z.sinY
            local lz = mdx * z.sinY + mdz * z.cosY
            if math.abs(lx) <= z.halfW and math.abs(lz) <= z.halfL then
                if not isMetal then
                    -- Empuje firme hacia atras: Mario normal no logra vencer la rafaga
                    m.pos.x = m.pos.x + z.dirX * z.strength
                    m.pos.z = m.pos.z + z.dirZ * z.strength
                    if m.forwardVel > 6 then
                        m.forwardVel = m.forwardVel * 0.65
                    end
                    if (M.worldTick % 16) == 0 and m.marioObj then
                        local snd = SOUND_ENV_WIND1 or SOUND_AIR_ROUGH_SLIDE
                        if snd then play_sound(snd, m.marioObj.header.gfx.cameraToObject) end
                    end
                end
            end
        end
    end
end

-- ============================================================
-- INTERRUPTOR TEMPORAL LOCAL + MUESTRA DE CAMARA DE 1.5s
-- ============================================================
function M.activate_timed_switch(switchId, durationTicks, label, starId, previewTicks)
    local cfg = M.timedSwitchData[switchId] or {}
    local dur = math.max(120, math.floor(durationTicks or cfg.durationTicks or 360))
    local pv  = math.max(0, math.floor(previewTicks or 45)) -- 45 frames = 1.5 segundos

    M.timedSwitchTimers[switchId] = {
        ticks        = dur,
        maxTicks     = dur,
        previewTicks = pv,
        label        = label or cfg.label or "ESTRELLA TEMPORAL",
        starId       = starId or cfg.starId or 0,
        previewX     = cfg.previewX,
        previewY     = cfg.previewY,
        previewZ     = cfg.previewZ,
    }
    if pv > 0 and cfg.previewX ~= nil then
        M.activePreview = {
            x        = cfg.previewX,
            y        = cfg.previewY,
            z        = cfg.previewZ,
            ticks    = pv,
            maxTicks = pv,
        }
    end
end

function M.tick_local_timers()
    local best = nil
    local m = gMarioStates[0]

    if M.activePreview then
        M.activePreview.ticks = M.activePreview.ticks - 1
        if M.activePreview.ticks <= 0 then
            M.activePreview = nil
        end
    end

    for id, st in pairs(M.timedSwitchTimers) do
        if st and st.ticks > 0 then
            if (st.previewTicks or 0) > 0 then
                -- Durante la muestra de camara de 1.5s, el cronometro espera antes de descontar
                st.previewTicks = st.previewTicks - 1
            else
                st.ticks = st.ticks - 1
                if st.ticks > 0 then
                    if st.ticks <= 90 and (st.ticks % 12) == 0 and m and m.marioObj then
                        local snd = SOUND_GENERAL2_SWITCH_TICK_FAST or SOUND_GENERAL_COIN
                        play_sound(snd, m.marioObj.header.gfx.cameraToObject)
                    elseif st.ticks > 90 and (st.ticks % 28) == 0 and m and m.marioObj then
                        local snd = SOUND_GENERAL2_SWITCH_TICK_SLOW or SOUND_GENERAL_COIN
                        play_sound(snd, m.marioObj.header.gfx.cameraToObject)
                    end
                end
            end

            if st.ticks > 0 and (not best or st.ticks < best.ticks) then
                best = {
                    label        = st.label,
                    ticks        = st.ticks,
                    maxTicks     = st.maxTicks,
                    previewTicks = st.previewTicks or 0,
                    id           = id,
                }
            end
        end
    end

    M.activeLocalTimer = best
end

local function noop_setup(_) end

local SURFACE_OBJ_FLAGS = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE | OBJ_FLAG_COMPUTE_DIST_TO_MARIO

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

local function resolve_aura_model(effectName)
    if effectName == "flame_red"  then return E_MODEL_RED_FLAME  or E_MODEL_SPARKLES end
    if effectName == "flame_blue" then return E_MODEL_BLUE_FLAME or E_MODEL_SPARKLES end
    if effectName == "bubble"     then return E_MODEL_BUBBLE     or E_MODEL_SPARKLES end
    if effectName == "mist"       then return E_MODEL_MIST       or E_MODEL_SPARKLES end
    if effectName == "smoke"      then return E_MODEL_SMOKE      or E_MODEL_SPARKLES end
    return E_MODEL_SPARKLES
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

-- 12) Plano visual de agua translucida
local function bhv_inf_water_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 32767
end
local function bhv_inf_water_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    o.oPosY = o.oHomeY
end

-- 12b) Cortina de Cascada translucida (0 tris de colision, 2 cuadros de espuma + rocio)
local function bhv_inf_waterfall_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 28000
end
local function bhv_inf_waterfall_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    o.oAnimState = math.floor(M.worldTick / 4) % 2
    local m = gMarioStates[0]
    if m and (M.worldTick % 14) == 0 then
        local dx = m.pos.x - o.oPosX
        local dz = m.pos.z - o.oPosZ
        if (dx * dx + dz * dz) < (3400 * 3400) then
            local off = ((M.worldTick * 29) % 240) - 120
            spawn_non_sync_object(M.id_bhvInfMasterAura, E_MODEL_MIST or E_MODEL_BUBBLE or E_MODEL_SPARKLES,
                o.oPosX + off, o.oPosY + 25, o.oPosZ + off * 0.35, function(p)
                    p.oAction = M.activeBuildId
                end)
        end
    end
end

-- 12c) Particula visual de rafaga de viento (Metal Cap)
local function bhv_inf_wind_puff_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 16000
    obj_scale(o, 0.75)
end
local function bhv_inf_wind_puff_loop(o)
    local life = (o.oHomeX and o.oHomeX > 5) and o.oHomeX or 22
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId or o.oTimer >= life then
        obj_mark_for_deletion(o)
        return
    end
    o.oPosX = o.oPosX + o.oVelX
    o.oPosY = o.oPosY + o.oVelY
    o.oPosZ = o.oPosZ + o.oVelZ
    obj_scale(o, math.max(0.15, 0.85 * (1.0 - (o.oTimer / life))))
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

-- 16a) Particula visual efimera (aura tematica / rocio de cascada)
local function bhv_inf_master_aura_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 22000
end
local function bhv_inf_master_aura_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId or o.oTimer >= 14 then
        obj_mark_for_deletion(o)
        return
    end
    o.oPosY = o.oPosY + 6.5
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0B00)
    local fade = math.max(0.12, 1.0 - (o.oTimer / 14.0))
    obj_scale(o, fade * 1.15)
end

-- 16) Estrella Maestra tematica por bioma (100% Lua)
local function bhv_inf_master_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 30000
    obj_scale(o, 1.50)
end
local function bhv_inf_master_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local theme = M.activeMasterTheme or {}
    local spin  = theme.spinSpeed   or 0x0D00
    local pBase = theme.pulseBase   or 1.48
    local pAmp  = theme.pulseAmp    or 0.14
    local rad   = theme.orbitRadius or 86

    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + spin)
    obj_scale(o, pBase + math.sin(M.worldTick * 0.18) * pAmp)

    if (o.oTimer % 4) == 0 then
        local ang = (M.worldTick * 0.24)
        local ox = o.oPosX + math.cos(ang) * rad
        local oz = o.oPosZ + math.sin(ang) * rad
        local oy = o.oPosY + math.sin(ang * 1.5) * 32
        local auraMdl = resolve_aura_model(theme.orbitEffect)
        spawn_non_sync_object(M.id_bhvInfMasterAura, auraMdl, ox, oy, oz, function(p)
            p.oAction = M.activeBuildId
        end)
    end
    if (o.oTimer % 7) == 0 then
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

-- ============================================================
-- BARRERAS VANISH CAP (MURO CAMUFLADO + REJA / CRISTAL DEDICADO)
-- ============================================================

-- 17) Muro Camuflado (mismo material del entorno, traspasable solo con Vanish Cap)
local function bhv_inf_vanish_wall_init(o)
    init_static_surface(o, "wall", 3200)
end
local function bhv_inf_vanish_wall_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local m = gMarioStates[0]
    local hasVanish = m and ((m.flags & MARIO_VANISH_CAP) ~= 0)
    -- Brillo muy sutil (o ninguno si oBehParams == 1) para camuflarse con el bioma
    if o.oBehParams == 0 and (M.worldTick % 46) == 0 then
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY + 170, o.oPosZ, noop_setup)
    end
    if not hasVanish then
        load_object_collision_model()
    end
end

-- 18) Reja Metalica (oAnimState=0) o Panel de Vidrio (oAnimState=1) traspasables con Vanish Cap
local function bhv_inf_vanish_cage_init(o)
    init_static_surface(o, "cage", 3200)
end
local function bhv_inf_vanish_cage_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local m = gMarioStates[0]
    local hasVanish = m and ((m.flags & MARIO_VANISH_CAP) ~= 0)
    if not hasVanish then
        load_object_collision_model()
    end
end

-- ============================================================
-- INTERRUPTOR TEMPORAL LOCAL + ESTRELLA Y BLOQUES EFIMEROS
-- ============================================================

-- 19) Interruptor Temporal Local (activa muestra de camara de 1.5s + ruta exigente)
local function bhv_inf_timed_switch_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 24000
end
local function bhv_inf_timed_switch_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local switchId = o.oBehParams
    local cfg      = M.timedSwitchData[switchId] or {}
    local durTicks = cfg.durationTicks or math.max(150, (o.oBehParams2ndByte or 11) * 30)
    local starId   = cfg.starId or math.floor(o.oHomeX or 0)

    if starId > 0 and M.collectedStars[starId] then
        obj_scale_xyz(o, 1.0, 0.25, 1.0)
        return
    end

    local st = M.timedSwitchTimers[switchId]
    if st and st.ticks > 0 then
        obj_scale_xyz(o, 1.0, 0.25, 1.0)
        return
    end
    obj_scale_xyz(o, 1.0, 1.0, 1.0)

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dz = m.pos.z - o.oPosZ
    local dy = m.pos.y - o.oPosY
    local pressed = (m.action == ACT_GROUND_POUND or m.action == ACT_GROUND_POUND_LAND or m.vel.y < -4 or dy <= 55)
    if (dx * dx + dz * dz) < (115 * 115) and dy >= -30 and dy <= 105 and pressed then
        M.activate_timed_switch(switchId, durTicks, cfg.label or "ESTRELLA TEMPORAL", starId, 45)
        play_sound(SOUND_GENERAL_PURPLE_SWITCH or SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
        if M.callbacks.onTimedSwitchPress then
            M.callbacks.onTimedSwitchPress(m, o, switchId, durTicks, starId)
        end
    end
end

-- 20) Estrella Temporal ligada a id_bhvInfTimedSwitch
local function bhv_inf_timed_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 30000
end
local function bhv_inf_timed_star_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local starId   = o.oBehParams
    local switchId = o.oBehParams2ndByte or 1
    if M.collectedStars[starId] then
        obj_mark_for_deletion(o)
        return
    end

    local st = M.timedSwitchTimers[switchId]
    if not st or st.ticks <= 0 then
        obj_scale(o, 0.001)
        return
    end

    local blinkHide = (st.ticks < 60) and ((M.worldTick % 4) < 2)
    obj_scale(o, blinkHide and 0.001 or 1.18)
    o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + 0x0B00)
    o.oPosY = o.oHomeY + math.sin(M.worldTick * 0.15) * 18
    if (M.worldTick % 8) == 0 then
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY, o.oPosZ, noop_setup)
    end

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = (m.pos.y + 80) - o.oPosY
    local dz = m.pos.z - o.oPosZ
    if (dx * dx + dy * dy + dz * dz) < (145 * 145) then
        M.collectedStars[starId] = true
        st.ticks = 0
        st.previewTicks = 0
        if M.callbacks.onStarTouch then
            M.callbacks.onStarTouch(m, o, starId)
        end
        obj_mark_for_deletion(o)
    end
end

-- 21) Bloque Temporal efimero ligado a id_bhvInfTimedSwitch
local function bhv_inf_timed_block_init(o)
    init_static_surface(o, "block", 3000)
end
local function bhv_inf_timed_block_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    local switchId = o.oBehParams
    local st = M.timedSwitchTimers[switchId]
    if not st or st.ticks <= 0 then
        obj_scale(o, 0.001)
        return
    end
    local blinkSmall = (st.ticks < 45) and ((M.worldTick % 4) < 2)
    local k = blinkSmall and 0.90 or 1.0
    obj_scale_xyz(
        o,
        (o.oHomeX > 0 and o.oHomeX or 1.0) * k,
        (o.oHomeY > 0 and o.oHomeY or 1.0) * k,
        (o.oHomeZ > 0 and o.oHomeZ or 1.0) * k
    )
    load_object_collision_model()
end

-- ============================================================
-- HUB, DIARIO Y NPCS DE LA PERIFERIA (INTERACCION LIMPIA SIN PUNETAZO)
-- ============================================================

-- 22) Portal del Hub (Cuadro) y Portal de Salida Voluntaria en Semillas
local function bhv_inf_portal_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 22000
    o.oSubAction = 25
end
local function bhv_inf_portal_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    if o.oSubAction > 0 then
        o.oSubAction = o.oSubAction - 1
    end

    local pData = M.portalData[o.oBehParams]
    if not pData then return end

    if (M.worldTick % 12) == (o.oBehParams % 12) then
        local ang = M.worldTick * 0.25
        local px = o.oPosX + math.cos(ang) * 70
        local pz = o.oPosZ + math.sin(ang) * 70
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, px, o.oPosY + 95, pz, noop_setup)
    end

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = m.pos.y - o.oPosY
    local dz = m.pos.z - o.oPosZ
    local distSq = dx * dx + dz * dz

    if pData.requireButton then
        if distSq < (215 * 215) and math.abs(dy) < 170 and o.oSubAction == 0 then
            M.offer_interactable("portal", o.oBehParams, o, pData.label or "[B] Usar Portal", distSq)
        end
    else
        if distSq < (260 * 260) and math.abs(dy) < 220 and o.oSubAction == 0 then
            M.offer_interactable("portal", o.oBehParams, o, pData.label or "Salta al Cuadro o pulsa [B]", distSq)
        end
        if o.oSubAction == 0 and (not M.interactionLocked) and distSq < (140 * 140) and math.abs(dy) < 190 then
            o.oSubAction = 60
            if M.callbacks.onPortalUse then
                M.callbacks.onPortalUse(m, o, pData.kind, pData.param)
            end
        end
    end
end

-- 23) Atril / Terminal interactivo del Hub (Diario de Semillas)
local function bhv_inf_terminal_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 18000
    o.oSubAction = 0
end
local function bhv_inf_terminal_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    if o.oSubAction > 0 then o.oSubAction = o.oSubAction - 1 end

    local tData = M.terminalData[o.oBehParams]
    if not tData then return end

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = m.pos.y - o.oPosY
    local dz = m.pos.z - o.oPosZ
    local distSq = dx * dx + dz * dz

    if distSq < (215 * 215) and math.abs(dy) < 160 and o.oSubAction == 0 then
        M.offer_interactable("terminal", o.oBehParams, o, tData.label or "[B] Abrir Diario de Semillas", distSq)
    end
end

-- 24) NPC Habitante de la Periferia (modelo desacoplado + postura estable + sin punetazo)
local function bhv_inf_npc_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    if o.oAction == 0 then o.oAction = M.activeBuildId end
    o.oDrawingDistance = 24000
    o.oFaceAnglePitch  = 0
    o.oFaceAngleRoll   = 0
    o.oMoveAnglePitch  = 0
    o.oMoveAngleRoll   = 0
    o.oSubAction       = 0
end
local function bhv_inf_npc_loop(o)
    if o.activeFlags == ACTIVE_FLAG_DEACTIVATED or o.oAction ~= M.activeBuildId then
        obj_mark_for_deletion(o)
        return
    end
    if o.oSubAction > 0 then o.oSubAction = o.oSubAction - 1 end

    -- Evita inclinaciones extranas en modelos vanilla (como el pinguino)
    o.oFaceAnglePitch = 0
    o.oFaceAngleRoll  = 0
    o.oMoveAnglePitch = 0
    o.oMoveAngleRoll  = 0

    local npcId = o.oBehParams
    local data  = M.npcData[npcId]
    if not data then return end

    local m = gMarioStates[0]
    local dx = m.pos.x - o.oPosX
    local dy = m.pos.y - o.oPosY
    local dz = m.pos.z - o.oPosZ
    local distSq = dx * dx + dz * dz

    -- Modo persecucion segura (Reclamador tipo MIPS/Ukiki dentro de radio acotado)
    if data.mode == "chase" and (not data.completed) then
        local chaseRad = data.patrolRadius or 340
        local spd      = data.chaseSpeed   or 15.5
        if distSq < (115 * 115) and math.abs(dy) < 130 and o.oSubAction == 0 and (not M.interactionLocked) then
            o.oSubAction = 45
            if M.callbacks.onNpcInteract then
                M.callbacks.onNpcInteract(m, o, npcId, "catch")
            end
        elseif distSq < (680 * 680) and math.abs(dy) < 260 and (not M.interactionLocked) then
            local awayYaw = atan2s(-dz, -dx)
            local stepX = o.oPosX + math.sin((awayYaw / 32768.0) * math.pi) * spd
            local stepZ = o.oPosZ + math.cos((awayYaw / 32768.0) * math.pi) * spd
            local hdx = stepX - o.oHomeX
            local hdz = stepZ - o.oHomeZ
            if (hdx * hdx + hdz * hdz) <= (chaseRad * chaseRad) then
                o.oPosX = stepX
                o.oPosZ = stepZ
                o.oFaceAngleYaw = awayYaw
                o.oMoveAngleYaw = awayYaw
            else
                local orbAng = math.atan(o.oPosZ - o.oHomeZ, o.oPosX - o.oHomeX) + 0.08
                o.oPosX = o.oHomeX + math.cos(orbAng) * chaseRad * 0.92
                o.oPosZ = o.oHomeZ + math.sin(orbAng) * chaseRad * 0.92
                o.oFaceAngleYaw = wrap_s16(atan2s(o.oPosZ - o.oHomeZ, o.oPosX - o.oHomeX) + 0x4000)
                o.oMoveAngleYaw = o.oFaceAngleYaw
            end
            o.oPosY = o.oHomeY + math.abs(math.sin(M.worldTick * 0.35)) * 28
        else
            o.oPosY = o.oHomeY
        end
        if distSq < (260 * 260) and math.abs(dy) < 180 then
            M.offer_nearby_prompt("Atrapa a " .. tostring(data.name or "Reclamador") .. "!", distSq)
        end
        return
    end

    -- Modo dialogable: gira hacia Mario al acercarse
    if distSq < (480 * 480) then
        local targetYaw = atan2s(dz, dx)
        local diff = wrap_s16(targetYaw - o.oFaceAngleYaw)
        o.oFaceAngleYaw = wrap_s16(o.oFaceAngleYaw + clamp_val(diff, -0x0700, 0x0700))
        o.oMoveAngleYaw = o.oFaceAngleYaw
    end

    if data.hasStar and (not data.completed) and (M.worldTick % 24) == (npcId % 24) then
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, o.oPosX, o.oPosY + 130, o.oPosZ, noop_setup)
    end

    if distSq < (210 * 210) and math.abs(dy) < 160 and o.oSubAction == 0 then
        local prompt = "[B] Hablar con " .. tostring(data.name or "Habitante")
        M.offer_interactable("npc", npcId, o, prompt, distSq)
    end
end

-- Registro de behaviors custom
M.id_bhvInfBlock       = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_block_init,        loop_static_surface,        "bhvInfBlock")
M.id_bhvInfRamp        = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_ramp_init,         loop_static_surface,        "bhvInfRamp")
M.id_bhvInfHill        = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_hill_init,         loop_static_surface,        "bhvInfHill")
M.id_bhvInfOcta        = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_octa_init,         loop_static_surface,        "bhvInfOcta")
M.id_bhvInfWall        = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_wall_init,         loop_static_surface,        "bhvInfWall")
M.id_bhvInfTerrain     = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_terrain_init,      loop_static_surface,        "bhvInfTerrain")
M.id_bhvInfCliff       = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_cliff_init,        loop_static_surface,        "bhvInfCliff")
M.id_bhvInfBridge      = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_bridge_init,       loop_static_surface,        "bhvInfBridge")
M.id_bhvInfPillar      = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_pillar_init,       loop_static_surface,        "bhvInfPillar")
M.id_bhvInfSpin        = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_spin_init,         bhv_inf_spin_loop,          "bhvInfSpin")
M.id_bhvInfMover       = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_mover_init,        bhv_inf_mover_loop,         "bhvInfMover")
M.id_bhvInfWater       = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, true, bhv_inf_water_init,        bhv_inf_water_loop,         "bhvInfWater")
M.id_bhvInfWaterfall   = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, true, bhv_inf_waterfall_init,    bhv_inf_waterfall_loop,     "bhvInfWaterfall")
M.id_bhvInfWindPuff    = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, true, bhv_inf_wind_puff_init,    bhv_inf_wind_puff_loop,     "bhvInfWindPuff")
M.id_bhvInfCoin        = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_coin_init,         bhv_inf_coin_loop,          "bhvInfCoin")
M.id_bhvInfBlueCoin    = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_blue_coin_init,    bhv_inf_blue_coin_loop,     "bhvInfBlueCoin")
M.id_bhvInfRedCoin     = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_red_coin_init,     bhv_inf_red_coin_loop,      "bhvInfRedCoin")
M.id_bhvInfSecret      = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_secret_init,       bhv_inf_secret_loop,        "bhvInfSecret")
M.id_bhvInfStar        = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_star_init,         bhv_inf_star_loop,          "bhvInfStar")
M.id_bhvInfBonusStar   = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_bonus_star_init,   bhv_inf_bonus_star_loop,    "bhvInfBonusStar")
M.id_bhvInfMasterAura  = hook_behavior(nil, OBJ_LIST_UNIMPORTANT, true, bhv_inf_master_aura_init,  bhv_inf_master_aura_loop,   "bhvInfMasterAura")
M.id_bhvInfMasterStar  = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_master_star_init,  bhv_inf_master_star_loop,   "bhvInfMasterStar")
M.id_bhvInfVanishWall  = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_vanish_wall_init,  bhv_inf_vanish_wall_loop,   "bhvInfVanishWall")
M.id_bhvInfVanishCage  = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_vanish_cage_init,  bhv_inf_vanish_cage_loop,   "bhvInfVanishCage")
M.id_bhvInfTimedSwitch = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_timed_switch_init, bhv_inf_timed_switch_loop,  "bhvInfTimedSwitch")
M.id_bhvInfTimedStar   = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_timed_star_init,   bhv_inf_timed_star_loop,    "bhvInfTimedStar")
M.id_bhvInfTimedBlock  = hook_behavior(nil, OBJ_LIST_SURFACE,     true, bhv_inf_timed_block_init,  bhv_inf_timed_block_loop,   "bhvInfTimedBlock")
M.id_bhvInfPortal      = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_portal_init,       bhv_inf_portal_loop,        "bhvInfPortal")
M.id_bhvInfTerminal    = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_terminal_init,     bhv_inf_terminal_loop,      "bhvInfTerminal")
M.id_bhvInfNpc         = hook_behavior(nil, OBJ_LIST_GENACTOR,    true, bhv_inf_npc_init,          bhv_inf_npc_loop,           "bhvInfNpc")

local ALL_CUSTOM_BHVS = {
    M.id_bhvInfBlock, M.id_bhvInfRamp, M.id_bhvInfHill, M.id_bhvInfOcta, M.id_bhvInfWall,
    M.id_bhvInfTerrain, M.id_bhvInfCliff, M.id_bhvInfBridge, M.id_bhvInfPillar,
    M.id_bhvInfSpin, M.id_bhvInfMover, M.id_bhvInfWater, M.id_bhvInfWaterfall, M.id_bhvInfWindPuff,
    M.id_bhvInfCoin, M.id_bhvInfBlueCoin, M.id_bhvInfRedCoin, M.id_bhvInfSecret,
    M.id_bhvInfStar, M.id_bhvInfBonusStar, M.id_bhvInfMasterAura, M.id_bhvInfMasterStar,
    M.id_bhvInfVanishWall, M.id_bhvInfVanishCage,
    M.id_bhvInfTimedSwitch, M.id_bhvInfTimedStar, M.id_bhvInfTimedBlock,
    M.id_bhvInfPortal, M.id_bhvInfTerminal, M.id_bhvInfNpc,
}

-- Limpieza total garantizada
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
    M.trackedLocalObjs  = {}
    M.timedSwitchData   = {}
    M.timedSwitchTimers = {}
    M.windZones         = {}
    M.npcData           = {}
    M.portalData        = {}
    M.terminalData      = {}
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
            obj_scale_xyz(o, 2.05, 1.0, 2.05)
            M.track_local_obj(o, "water")
        end)
    end
end

-- Diagnostico exacto para /stats basado en trackedLocalObjs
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
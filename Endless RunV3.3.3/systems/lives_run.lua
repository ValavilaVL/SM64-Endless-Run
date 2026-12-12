-- systems/lives_run.lua
-- Nucleo Non-Stop (Fase 3.6):
-- Flujo Hub <-> Semilla <-> Semillas Enlazadas con rebuild diferido de 2 frames,
-- camara directa sobre la estrella temporal (estilo vanilla), cosecha de animaciones C,
-- interaccion [B] sin punetazo (respetando objetos en brazos), dialogo + musica de jefes,
-- derrota de bhvInfKingBobomb, captura fisica de MIPS y robo/devolucion de estrellas de Ukiki.

local M = {}

local PRNGMod    = nil
local Storage    = nil
local Net        = nil
local Objects    = nil
local Biomes     = nil
local Topos      = nil
local WorldGen   = nil
local Archetypes = nil
local Npcs       = nil
local Hub        = nil

local localRoundId         = -1
local pendingRebuildFrames = 0
local spawnGraceFrames     = 0
local warpCooldown         = 0
local spawned100Star       = false
local spawnedRedStar       = false
local spawnedSecretStar    = false
local spawnedMasterStar    = false

-- Rastreo de ultima semilla para opacidad progresiva al salir
local lastPlayedSeed       = nil
local lastPlayedWasSeed    = false
local lastPlayedOverride   = false

-- Estado de camara de dialogo, vista directa temporal, recompensas diferidas y robo de Ukiki
local dialogueCamTarget     = nil
local pendingDialogueAction = nil
local previewWasActive      = false
local stolenStarState       = nil -- { seed, biomeId, starId, targetStars, topology, isDebug, label, persisted }

M.bannerText            = ""
M.bannerTimer           = 0
M.sessionStars          = 0
M.localLives            = 4
M.localDebugHud         = false
M.lastExtractionSummary = nil
M.extractionTimer       = 0

-- Callbacks registrados por ui/hud_menus.lua
M.uiCallbacks = {
    openJournal     = nil,
    toggleJournal   = nil,
    openDialogue    = nil,
    closeAllMenus   = nil,
    handleMenuInput = nil,
}

local function noop_setup(_) end

function M.show_banner(msg, ticks)
    M.bannerText  = msg
    M.bannerTimer = ticks or 90
end

local function lerp(a, b, t)
    return a + (b - a) * t
end

local function get_spawn_slot_pos(playerIndex)
    local angle = (playerIndex / 8.0) * math.pi * 2.0
    local r = (playerIndex == 0) and 0 or 140
    local sp = (not Net.is_in_hub()) and WorldGen and WorldGen.spawnPos or nil
    if sp and sp.x ~= nil and sp.y ~= nil and sp.z ~= nil then
        return sp.x + math.cos(angle) * r, sp.y + 40, sp.z + math.sin(angle) * r, sp.yaw
    end
    return math.cos(angle) * r, 40, math.sin(angle) * r, 0
end

local function is_in_cannon_state(m)
    if not m then return false end
    if m.action == ACT_IN_CANNON or m.action == ACT_SHOT_FROM_CANNON then
        return true
    end
    local c = m.area and m.area.camera
    if c and CAMERA_MODE_INSIDE_CANNON and c.mode == CAMERA_MODE_INSIDE_CANNON then
        return true
    end
    return false
end

local function reset_player_camera(m)
    local c = m.area and m.area.camera or nil
    local defMode = CAMERA_MODE_8_DIRECTIONS
    if c then
        if c.defMode ~= 0 then defMode = c.defMode end
        c.cutscene = 0
        c.mode = defMode
        if set_camera_mode then set_camera_mode(c, defMode, 1) end
        if reset_camera then reset_camera(c) end
    end
    if gLakituState then
        gLakituState.mode = defMode
        gLakituState.defMode = defMode
    end
    if m.statusForCamera then m.statusForCamera.cameraEvent = 0 end
end

-- Acercamiento suave de camara durante dialogos (estilo SM64 vanilla)
local function update_dialogue_camera(m, targetObj)
    if not gLakituState or not m or not targetObj or targetObj.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        return
    end
    local midX = (m.pos.x + targetObj.oPosX) * 0.5
    local midY = (m.pos.y + targetObj.oPosY) * 0.5 + 105
    local midZ = (m.pos.z + targetObj.oPosZ) * 0.5

    local dx, dz = targetObj.oPosX - m.pos.x, targetObj.oPosZ - m.pos.z
    local len = math.sqrt(dx * dx + dz * dz)
    local nx, nz
    if len > 1 then
        local ux, uz = dx / len, dz / len
        local sx, sz = -uz, ux
        nx = -ux * 0.72 + sx * 0.69
        nz = -uz * 0.72 + sz * 0.69
    else
        local rad = (m.faceAngle.y / 32768.0) * math.pi
        nx, nz = -math.sin(rad), -math.cos(rad)
    end

    gLakituState.goalPos.x   = lerp(gLakituState.pos.x,   midX + nx * 410, 0.22)
    gLakituState.goalPos.y   = lerp(gLakituState.pos.y,   midY + 115,      0.22)
    gLakituState.goalPos.z   = lerp(gLakituState.pos.z,   midZ + nz * 410, 0.22)
    gLakituState.pos.x, gLakituState.pos.y, gLakituState.pos.z = gLakituState.goalPos.x, gLakituState.goalPos.y, gLakituState.goalPos.z

    gLakituState.goalFocus.x = lerp(gLakituState.focus.x, midX, 0.26)
    gLakituState.goalFocus.y = lerp(gLakituState.focus.y, midY, 0.26)
    gLakituState.goalFocus.z = lerp(gLakituState.focus.z, midZ, 0.26)
    gLakituState.focus.x, gLakituState.focus.y, gLakituState.focus.z = gLakituState.goalFocus.x, gLakituState.goalFocus.y, gLakituState.goalFocus.z
end

-- Corte directo de camara sobre la estrella temporal (como spawn de monedas rojas vanilla) (#7)
local function update_preview_camera(m, pv)
    if not gLakituState or not pv then return end
    local maxT = math.max(1, pv.maxTicks or 48)
    local prog = 1.0 - (math.max(0, pv.ticks or 0) / maxT)
    -- Angulo orbital suave centrado exclusivamente en la estrella
    local baseAng = (m and atan2s(m.pos.z - pv.z, m.pos.x - pv.x) or 0) / 32768.0 * math.pi
    local orbitAng = baseAng + (prog - 0.5) * 0.65
    local camDist  = 540
    local camX     = pv.x + math.sin(orbitAng) * camDist
    local camY     = pv.y + 165
    local camZ     = pv.z + math.cos(orbitAng) * camDist

    gLakituState.pos.x, gLakituState.pos.y, gLakituState.pos.z             = camX, camY, camZ
    gLakituState.goalPos.x, gLakituState.goalPos.y, gLakituState.goalPos.z = camX, camY, camZ
    gLakituState.focus.x, gLakituState.focus.y, gLakituState.focus.z             = pv.x, pv.y, pv.z
    gLakituState.goalFocus.x, gLakituState.goalFocus.y, gLakituState.goalFocus.z = pv.x, pv.y, pv.z
    if gLakituState.curPos then
        gLakituState.curPos.x, gLakituState.curPos.y, gLakituState.curPos.z = camX, camY, camZ
    end
    if gLakituState.curFocus then
        gLakituState.curFocus.x, gLakituState.curFocus.y, gLakituState.curFocus.z = pv.x, pv.y, pv.z
    end
end

local function face_mario_toward(m, targetObj)
    if not m or not targetObj then return end
    local yaw = PRNGMod.wrap_s16(atan2s(targetObj.oPosZ - m.pos.z, targetObj.oPosX - m.pos.x))
    m.faceAngle.y = yaw
    m.intendedYaw = yaw
    m.forwardVel  = 0
    m.vel.x, m.vel.z = 0, 0
    if (m.action & ACT_FLAG_AIR) == 0 and (m.action & ACT_FLAG_SWIMMING) == 0 then
        set_mario_action(m, ACT_IDLE, 0)
    end
end

local function clear_active_caps(m)
    if not m then return end
    m.flags = m.flags & ~(MARIO_WING_CAP | MARIO_METAL_CAP | MARIO_VANISH_CAP)
    m.capTimer = 0
    if stop_cap_music then stop_cap_music() end
end

local function is_death_action(action)
    return action == ACT_STANDING_DEATH
        or action == ACT_DEATH_ON_BACK
        or action == ACT_DEATH_ON_STOMACH
        or action == ACT_DEATH_EXIT
        or action == ACT_QUICKSAND_DEATH
end

function M.teleport_to_spawn(m)
    local sx, sy, sz, syaw = get_spawn_slot_pos(m.playerIndex)
    m.pos.x, m.pos.y, m.pos.z = sx, sy, sz
    m.peakHeight = sy
    m.vel.x, m.vel.y, m.vel.z = 0, 0, 0
    m.forwardVel  = 0
    m.hurtCounter = 0
    m.healCounter = 0
    m.invincTimer = 30
    m.health      = 0x880
    if syaw ~= nil then
        local wYaw = PRNGMod.wrap_s16(syaw)
        m.faceAngle.y = wYaw
        m.intendedYaw = wYaw
    end
    set_mario_action(m, ACT_IDLE, 0)
    reset_player_camera(m)
end

local function generate_random_seed()
    local cur = math.floor(tonumber(gGlobalSyncTable.seed) or 1) % 2147483647
    local rnd = math.floor(tonumber(gGlobalSyncTable.roundId) or 1)
    local t   = (get_time and math.floor(get_time())) or 0
    local mix = (cur * 48271 + rnd * 7919 + t * 131 + 12345) % 2147483647
    if mix <= 0 then mix = 987654321 end
    return mix
end

-- ============================================================
-- ROBO Y DEVOLUCION DE ESTRELLA DE UKIKI (#14)
-- ============================================================
local function persist_seed_record_raw(seed, rec)
    if not mod_storage_save or not rec then return end
    local biomeClean = tostring(rec.biome or "pradera"):gsub("[^%w_%-]", "")
    local topoClean  = tostring(rec.topology or ""):gsub("[^%w_%-]", "")
    local line = string.format(
        "%s,%d,%d,%d,%d,%s,%d",
        biomeClean ~= "" and biomeClean or "pradera",
        math.floor(rec.starMask or 0),
        rec.mastery and 1 or 0,
        rec.dropClaimed and 1 or 0,
        math.floor(rec.targetStars or 0),
        topoClean,
        (rec.revealed or rec.mastery) and 1 or 0
    )
    mod_storage_save("er_s_" .. tostring(math.floor(seed)), line)
end

local function steal_player_star_for_ukiki(m)
    if stolenStarState ~= nil then return stolenStarState end

    local curSeed = gGlobalSyncTable.seed or 1
    -- 1) Buscar estrella en el Diario (prioriza semillas sin Sello, incluyendo otras semillas distintas a la actual)
    local candidates = {}
    local entries = Storage.get_journal_entries("all")
    for _, sum in ipairs(entries) do
        if (sum.starsGot or 0) > 0 then
            local rec = Storage.get_seed_entry(sum.seed)
            if rec and (rec.starMask or 0) > 0 then
                table.insert(candidates, { seed = sum.seed, rec = rec, mastery = sum.mastery == true, isOther = (sum.seed ~= curSeed) })
            end
        end
    end

    table.sort(candidates, function(a, b)
        if a.mastery ~= b.mastery then return not a.mastery end
        if a.isOther ~= b.isOther then return a.isOther end
        return a.seed > b.seed
    end)

    for _, cand in ipairs(candidates) do
        local rec = cand.rec
        for starId = 15, 1, -1 do
            local bit = 1 << (starId - 1)
            if ((rec.starMask or 0) & bit) ~= 0 then
                rec.starMask = rec.starMask & ~bit
                -- Solo persistimos la perdida en semillas no selladas (respeta la proteccion del Sello Maestro)
                local persisted = false
                if not rec.mastery then
                    persist_seed_record_raw(cand.seed, rec)
                    persisted = true
                end
                gPlayerSyncTable[0].stars = math.max(0, (gPlayerSyncTable[0].stars or Storage.get_total_stars()) - 1)
                stolenStarState = {
                    seed        = cand.seed,
                    biomeId     = rec.biome or "pradera",
                    starId      = starId,
                    targetStars = rec.targetStars or 0,
                    topology    = rec.topology or "",
                    isDebug     = false,
                    persisted   = persisted,
                    label       = "Semilla #" .. tostring(cand.seed),
                }
                return stolenStarState
            end
        end
    end

    -- 2) Respaldo si el jugador esta probando con overrides debug y tiene estrellas en sesion debug
    if WorldGen.is_override_active() then
        for starId = WorldGen.targetStarCount, 1, -1 do
            if WorldGen.has_current_star(curSeed, starId) then
                local bId = (WorldGen.currentBiome and WorldGen.currentBiome.id) or "pradera"
                local key = string.format("%d|%s|%s|%d", math.floor(curSeed), tostring(bId), tostring(WorldGen.currentTopology), math.floor(WorldGen.targetStarCount))
                if WorldGen.debugSessionStars[key] then
                    WorldGen.debugSessionStars[key][starId] = nil
                    stolenStarState = {
                        seed = curSeed, biomeId = bId, starId = starId,
                        isDebug = true, persisted = false, label = "esta prueba",
                    }
                    return stolenStarState
                end
            end
        end
    end

    -- 3) Si el jugador aun tiene 0 estrellas totales, roba hasta 5 monedas como travesura
    if m and m.numCoins > 0 then
        m.numCoins = math.max(0, m.numCoins - 5)
    end
    return nil
end

local function restore_ukiki_stolen_star(m)
    local st = stolenStarState
    if not st then return false end
    stolenStarState = nil

    if st.isDebug then
        WorldGen.record_current_star(st.seed, st.starId)
    else
        Storage.record_star(st.seed, st.biomeId, st.starId, st.targetStars, st.topology)
        gPlayerSyncTable[0].stars = Storage.get_total_stars()
    end

    if m and m.marioObj then
        play_sound(SOUND_MENU_STAR_SOUND, m.marioObj.header.gfx.cameraToObject)
    end
    djui_chat_message_create("\\#77FFAA\\[UKIKI] Recuperaste tu estrella robada de " .. tostring(st.label) .. "!")
    return true
end

-- ============================================================
-- TRANSICIONES HUB <-> SEMILLA <-> SEMILLAS ENLAZADAS (SOLO HOST)
-- ============================================================
function M.start_seed(customSeed)
    if not network_is_server() then return false end
    gGlobalSyncTable.inHub      = false
    gGlobalSyncTable.seed       = customSeed or generate_random_seed()
    gGlobalSyncTable.roundId    = (gGlobalSyncTable.roundId or 0) + 1
    gGlobalSyncTable.worldTick  = 0
    gGlobalSyncTable.timerTicks = gGlobalSyncTable.timerActive and (gGlobalSyncTable.timerLimit or 0) or 0
    return true
end

function M.return_to_hub()
    if not network_is_server() then return false end
    gGlobalSyncTable.inHub       = true
    gGlobalSyncTable.timerActive = false
    gGlobalSyncTable.timerTicks  = 0
    gGlobalSyncTable.roundId     = (gGlobalSyncTable.roundId or 0) + 1
    gGlobalSyncTable.worldTick   = 0
    return true
end

function M.enter_seed_from_journal(seed)
    local s = math.floor(tonumber(seed) or 0)
    if s <= 0 then return false end
    if not network_is_server() then
        djui_chat_message_create("\\#FF6666\\Solo el Host puede cambiar la semilla de la sala.")
        return false
    end

    if Storage.has_mastery(s) then
        djui_chat_message_create("\\#77FFAA\\Reingresando gratis con Sello de Semilla #" .. tostring(s) .. "...")
        return M.start_seed(s)
    end
    if gGlobalSyncTable.debugMode then
        djui_chat_message_create("\\#66CCFF\\Reingresando a semilla incompleta #" .. tostring(s) .. " (Debug Fase 3)...")
        return M.start_seed(s)
    end

    djui_chat_message_create("\\#FFCC66\\Semilla sin Sello: el canje con Tickets se habilita en Fase 4 (activa /debug on para probar).")
    return false
end

local function record_departure_reveal()
    if not lastPlayedWasSeed or not lastPlayedSeed then return end

    -- Si el jugador abandono la semilla con una estrella robada de un mundo SELLADO (no persistida), la devolvemos al cerrar sesion de semilla
    if stolenStarState and (not stolenStarState.persisted) and (not stolenStarState.isDebug) then
        Storage.record_star(stolenStarState.seed, stolenStarState.biomeId, stolenStarState.starId, stolenStarState.targetStars, stolenStarState.topology)
        gPlayerSyncTable[0].stars = Storage.get_total_stars()
    end
    stolenStarState = nil

    local s = lastPlayedSeed
    local bTag = (WorldGen.currentBiome and WorldGen.currentBiome.tag) or "SEMILLA"
    local topo = tostring(WorldGen.currentTopology or ""):upper()
    local got, total, mastery

    if lastPlayedOverride then
        got     = WorldGen.get_current_seed_star_count(s)
        total   = WorldGen.targetStarCount or 3
        mastery = WorldGen.has_current_mastery(s)
    else
        Storage.mark_seed_revealed(s)
        local sum = Storage.get_seed_summary(s)
        if sum then
            got     = sum.starsGot
            total   = (sum.targetStars and sum.targetStars > 0) and sum.targetStars or (WorldGen.targetStarCount or 3)
            mastery = sum.mastery
            local bObj = Biomes.resolve(sum.biome)
            if bObj then bTag = bObj.tag end
            if sum.topology and sum.topology ~= "" then topo = sum.topology:upper() end
        else
            got     = WorldGen.get_current_seed_star_count(s)
            total   = WorldGen.targetStarCount or 3
            mastery = WorldGen.has_current_mastery(s)
        end
    end

    local missing = math.max(0, total - got)
    M.lastExtractionSummary = {
        seed = s, biomeTag = bTag, topology = topo,
        starsGot = got, targetStars = total, missing = missing,
        mastery = mastery, isDebug = lastPlayedOverride,
    }
    M.extractionTimer = 240

    if mastery then
        djui_chat_message_create(string.format("\\#77FFAA\\[DIARIO] Semilla #%d (%s): %d/%d estrellas — SELLADA.", s, bTag, got, total))
    else
        djui_chat_message_create(string.format("\\#FFD966\\[DIARIO] Semilla #%d (%s): %d/%d estrellas — faltan %d.", s, bTag, got, total, missing))
    end
end

local function begin_deferred_rebuild()
    record_departure_reveal()

    dialogueCamTarget     = nil
    pendingDialogueAction = nil
    previewWasActive      = false
    if Archetypes then Archetypes.stop_boss_music() end
    if M.uiCallbacks.closeAllMenus then M.uiCallbacks.closeAllMenus() end

    localRoundId      = gGlobalSyncTable.roundId or 1
    spawned100Star    = false
    spawnedRedStar    = false
    spawnedSecretStar = false
    spawnedMasterStar = false
    Objects.worldTick = gGlobalSyncTable.worldTick or 0

    WorldGen.clear_level()

    local m = gMarioStates[0]
    m.numCoins = 0
    clear_active_caps(m)
    M.teleport_to_spawn(m)

    pendingRebuildFrames = 2
end

local function finish_deferred_rebuild()
    local m = gMarioStates[0]
    m.numCoins = 0
    clear_active_caps(m)

    if Net.is_in_hub() then
        WorldGen.spawnPos  = nil
        lastPlayedWasSeed  = false
        lastPlayedSeed     = nil
        lastPlayedOverride = false
        WorldGen.killPlaneY = -500
        if Hub then Hub.build_hub() end
        M.teleport_to_spawn(m)
        M.show_banner("PERIFERIA DEL VACIO - SALA DE ESTAR", 90)
        return
    end

    local seed   = gGlobalSyncTable.seed or 1
    local hostId = Net.get_active_host_id()
    WorldGen.build_local_world(
        seed, hostId,
        gGlobalSyncTable.biomeOverride,
        gGlobalSyncTable.topoOverride,
        gGlobalSyncTable.starOverride,
        gGlobalSyncTable.surfaceOverride,
        gGlobalSyncTable.waterOverride,
        {
            enemiesEnabled = gGlobalSyncTable.enemiesEnabled ~= false,
            forceCabin     = gGlobalSyncTable.forceCabin == true,
            forceNpcRole   = gGlobalSyncTable.forceNpcRole or "",
            archOverride   = gGlobalSyncTable.archOverride or "",
            mtnOverride    = gGlobalSyncTable.mtnOverride or "",
            mtnShape       = gGlobalSyncTable.mtnShape or "",
        }
    )

    spawnGraceFrames = 3
    M.teleport_to_spawn(m)

    lastPlayedSeed     = seed
    lastPlayedWasSeed  = true
    lastPlayedOverride = WorldGen.is_override_active()
    M.extractionTimer  = 0

    if network_is_server() and gNetworkPlayers[0].currAreaSyncValid then
        WorldGen.build_sync_entities(seed, hostId, gGlobalSyncTable.enemiesEnabled)
    end

    Net.request_late_join_sync()
end

-- ============================================================
-- CALLBACKS DE RECOLECCION NON-STOP Y CIERRE DE DIALOGOS
-- ============================================================
local function spawn_dynamic_star_above(m, starId, bannerMsg)
    local seed = gGlobalSyncTable.seed or 1
    local model = WorldGen.has_current_star(seed, starId) and E_MODEL_TRANSPARENT_STAR or E_MODEL_STAR
    play_sound(SOUND_GENERAL_STAR_APPEARS, m.marioObj.header.gfx.cameraToObject)
    if bannerMsg then M.show_banner(bannerMsg, 105) end
    local targetY = m.pos.y + 290
    spawn_non_sync_object(Objects.id_bhvInfBonusStar, model, m.pos.x, targetY - 150, m.pos.z, function(o)
        o.oBehParams = starId
        o.oHomeX = m.pos.x; o.oHomeY = targetY; o.oHomeZ = m.pos.z
        Objects.track_local_obj(o, "star")
    end)
end

function M.on_dialogue_closed()
    local act = pendingDialogueAction
    pendingDialogueAction = nil
    dialogueCamTarget     = nil

    local m = gMarioStates[0]
    if not act or not m then return end

    if act.isBossIntro then
        if Archetypes then
            Archetypes.start_boss_fight()
            Net.broadcast_archetype_event("boss_start", 0, 0)
            M.show_banner("COMBATE CONTRA " .. string.upper(tostring(act.bossName or "SOBERANO")) .. "!", 95)
        end
        return
    end

    if act.returnStolenStar then
        restore_ukiki_stolen_star(m)
    end

    if (act.rewardCoins or 0) > 0 then
        m.numCoins = m.numCoins + act.rewardCoins
        play_sound(SOUND_GENERAL_COIN, m.marioObj.header.gfx.cameraToObject)
    end

    if act.awardStarId then
        local msg = act.returnStolenStar
            and "ESTRELLA RECUPERADA + ESTRELLA DE SEMILLA! SALTA POR ELLA"
            or "ESTRELLA DE HABITANTE! SALTA POR ELLA"
        spawn_dynamic_star_above(m, act.awardStarId, msg)
        Net.broadcast_npc_event(act.npcId or 0, "star")
    end
end

local function try_spawn_master_star(m)
    local seed = gGlobalSyncTable.seed or 1
    if spawnedMasterStar then return end
    if WorldGen.has_current_mastery(seed) then return end
    if WorldGen.get_current_seed_star_count(seed) < WorldGen.targetStarCount then return end

    spawnedMasterStar = true
    local theme = Biomes.get_master_theme(WorldGen.currentBiome)
    Objects.set_master_theme(theme)

    play_sound(SOUND_GENERAL_STAR_APPEARS, m.marioObj.header.gfx.cameraToObject)
    local mName = (theme and theme.name) and theme.name:upper() or "ESTRELLA MAESTRA"
    M.show_banner("100% DE LA SEMILLA! APARECE: " .. mName, 130)

    local targetY = m.pos.y + 300
    spawn_non_sync_object(Objects.id_bhvInfMasterStar, E_MODEL_STAR, m.pos.x, targetY - 170, m.pos.z, function(o)
        o.oHomeX = m.pos.x; o.oHomeY = targetY; o.oHomeZ = m.pos.z
        Objects.track_local_obj(o, "star")
    end)
end

local function handle_star_collected(m, starObj, starId, label)
    local seed = gGlobalSyncTable.seed or 1
    local isNew = WorldGen.record_current_star(seed, starId)

    play_sound(SOUND_MENU_STAR_SOUND, m.marioObj.header.gfx.cameraToObject)
    spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, starObj.oPosX, starObj.oPosY, starObj.oPosZ, noop_setup)

    if WorldGen.is_override_active() then
        M.show_banner(isNew and ("ESTRELLA (PRUEBA DEBUG): " .. tostring(label)) or "ESTRELLA YA TOMADA EN ESTA PRUEBA", 90)
        try_spawn_master_star(m)
        return
    end

    if isNew then
        M.sessionStars = M.sessionStars + 1
        gPlayerSyncTable[0].stars = Storage.get_total_stars()
        M.show_banner("ESTRELLA OBTENIDA: " .. tostring(label) .. " (NON-STOP)", 100)
        Net.broadcast_star_event(starId, label)
    else
        M.show_banner("ESTRELLA YA REGISTRADA EN ESTA SEMILLA", 75)
    end

    try_spawn_master_star(m)
end

local function check_red_coins_completion(m)
    if not WorldGen.redCoinStarId or spawnedRedStar then return end
    local count = Objects.count_collected(Objects.collectedRedCoins)
    if count >= WorldGen.redCoinTotal then
        spawnedRedStar = true
        spawn_dynamic_star_above(m, WorldGen.redCoinStarId, "8 MONEDAS ROJAS! SALTA POR LA ESTRELLA")
    else
        M.show_banner(string.format("MONEDAS ROJAS: %d / %d", count, WorldGen.redCoinTotal), 65)
    end
end

local function check_secrets_completion(m)
    if not WorldGen.secretStarId or spawnedSecretStar then return end
    local count = Objects.count_collected(Objects.collectedSecrets)
    if count >= WorldGen.secretTotal then
        spawnedSecretStar = true
        spawn_dynamic_star_above(m, WorldGen.secretStarId, "5 SECRETOS ENCONTRADOS! SALTA POR LA ESTRELLA")
    else
        M.show_banner(string.format("SECRETOS: %d / %d", count, WorldGen.secretTotal), 65)
    end
end

local function on_boss_defeated(m, bossRec)
    if not bossRec or not bossRec.starId then return end
    local msg = (bossRec.def and bossRec.def.defeatBanner) or "SOBERANO DERROTADO! SALTA POR LA ESTRELLA"
    spawn_dynamic_star_above(m, bossRec.starId, msg)
    Net.broadcast_archetype_event("boss_defeat", bossRec.starId, 1)
end

-- ============================================================
-- HOOKS PRINCIPALES
-- ============================================================
local function on_update()
    if gNetworkPlayers[0].currLevelNum ~= LEVEL_INF_ARENA then
        if warpCooldown <= 0 then
            warp_to_level(LEVEL_INF_ARENA, 1, 1)
            warpCooldown = 30
        else
            warpCooldown = warpCooldown - 1
        end
        return
    end

    if M.bannerTimer > 0 then M.bannerTimer = M.bannerTimer - 1 end
    if M.extractionTimer > 0 then M.extractionTimer = M.extractionTimer - 1 end

    if (gGlobalSyncTable.roundId or 1) ~= localRoundId then
        begin_deferred_rebuild()
        return
    end

    if pendingRebuildFrames > 0 then
        pendingRebuildFrames = pendingRebuildFrames - 1
        M.teleport_to_spawn(gMarioStates[0])
        if pendingRebuildFrames == 0 then finish_deferred_rebuild() end
        return
    end

    if (not Net.is_in_hub()) and network_is_server() and (not WorldGen.syncEntitiesBuilt) and gNetworkPlayers[0].currAreaSyncValid then
        WorldGen.build_sync_entities(gGlobalSyncTable.seed or 1, Net.get_active_host_id(), gGlobalSyncTable.enemiesEnabled)
    end

    if network_is_server() then
        gGlobalSyncTable.worldTick = (gGlobalSyncTable.worldTick or 0) + 1
        if (not Net.is_in_hub()) and gGlobalSyncTable.timerActive and (gGlobalSyncTable.timerTicks or 0) > 0 then
            gGlobalSyncTable.timerTicks = gGlobalSyncTable.timerTicks - 1
            if gGlobalSyncTable.timerTicks <= 0 then
                gGlobalSyncTable.timerActive = false
                djui_chat_message_create("\\#FF7755\\Tiempo agotado! Regresando a la Sala de Estar...")
                M.return_to_hub()
            end
        end
    end

    local serverTick = gGlobalSyncTable.worldTick or 0
    if math.abs(serverTick - Objects.worldTick) > 3 then
        Objects.worldTick = serverTick
    else
        Objects.worldTick = Objects.worldTick + 1
    end

    if not Net.is_in_hub() then
        Objects.ensure_vanilla_cap_boxes_active()
        Objects.tick_local_timers()
        Objects.poll_pending_anims()
    end
end

local function on_level_init()
    if gNetworkPlayers[0].currLevelNum == LEVEL_INF_ARENA then
        localRoundId = -1
        pendingRebuildFrames = 0
        WorldGen.syncEntitiesBuilt = false
    end
end

local function handle_player_fall_or_ko(m)
    if Net.is_in_hub() then M.teleport_to_spawn(m); return end
    play_sound(SOUND_MARIO_WAAAOOOW, m.marioObj.header.gfx.cameraToObject)
    M.localLives = math.max(0, M.localLives - 1)
    if M.localLives <= 0 then
        M.localLives = 4
        M.show_banner("0 VIDAS - REGRESO AL INICIO (VIDAS RESTAURADAS A 4)", 90)
    end
    M.teleport_to_spawn(m)
end

local function on_before_mario_update(m)
    if m.playerIndex ~= 0 then return end
    if gNetworkPlayers[0].currLevelNum ~= LEVEL_INF_ARENA then return end
    if pendingRebuildFrames > 0 then return end
    if spawnGraceFrames > 0 then
        spawnGraceFrames = spawnGraceFrames - 1
        local sp = (not Net.is_in_hub()) and WorldGen and WorldGen.spawnPos or nil
        if sp and sp.y ~= nil then
            local fh = find_floor_height(m.pos.x, sp.y + 200, m.pos.z)
            if fh <= -10000 then
                m.pos.x, m.pos.y, m.pos.z = sp.x, sp.y + 40, sp.z
                m.vel.x, m.vel.y, m.vel.z = 0, 0, 0
                return
            end
        end
    end

    -- 1) Captura de entrada para Diario / Dialogos
    if M.uiCallbacks.handleMenuInput then
        local consumed = M.uiCallbacks.handleMenuInput(m)
        if consumed then
            m.controller.stickX, m.controller.stickY, m.controller.stickMag = 0, 0, 0
            m.controller.buttonPressed, m.controller.buttonDown = 0, 0
            m.forwardVel, m.vel.x, m.vel.z = 0, 0, 0
            if dialogueCamTarget then update_dialogue_camera(m, dialogueCamTarget) end
            return
        end
    end

    -- 2) Muestra directa de camara sobre la estrella temporal (48 frames = 1.6s)
    if Objects.activePreview and Objects.activePreview.ticks > 0 then
        previewWasActive = true
        m.controller.stickX, m.controller.stickY, m.controller.stickMag = 0, 0, 0
        m.controller.buttonPressed, m.controller.buttonDown = 0, 0
        m.forwardVel, m.vel.x, m.vel.z = 0, 0, 0
        update_preview_camera(m, Objects.activePreview)
        return
    elseif previewWasActive then
        previewWasActive = false
        reset_player_camera(m)
    end

    -- 3) Intercepcion de [B] para NPCs/Atril/Portales (NUNCA interfiere si Mario carga un jefe/objeto)
    if ((m.controller.buttonPressed & B_BUTTON) ~= 0) and (not is_in_cannon_state(m)) and (m.heldObj == nil) then
        local item = Objects.get_best_interactable()
        if item then
            m.controller.buttonPressed = m.controller.buttonPressed & ~B_BUTTON
            m.controller.buttonDown    = m.controller.buttonDown & ~B_BUTTON
            m.controller.stickX, m.controller.stickY, m.controller.stickMag = 0, 0, 0
            if item.kind == "npc" then face_mario_toward(m, item.obj) end
            Objects.trigger_interactable(m, item)
            return
        end
    end

    if Net.is_in_hub() then
        m.health = 0x880; m.hurtCounter = 0
        return
    end

    local projectedHealth = m.health - (m.hurtCounter * 0x40)
    if m.health <= 0x100 or (m.hurtCounter > 0 and projectedHealth <= 0x100) or is_death_action(m.action) then
        handle_player_fall_or_ko(m)
        return
    end
end

local function on_mario_update(m)
    if m.playerIndex ~= 0 then return end
    if gNetworkPlayers[0].currLevelNum ~= LEVEL_INF_ARENA then return end
    if pendingRebuildFrames > 0 then return end

    if Net.is_in_hub() then
        if m.pos.y < -400 then M.teleport_to_spawn(m) end
        return
    end

    Objects.update_wind_zones(m)

    local seed = gGlobalSyncTable.seed or 1
    if m.numCoins >= 100 and not spawned100Star and not WorldGen.has_current_star(seed, WorldGen.coinStarId) then
        spawned100Star = true
        spawn_dynamic_star_above(m, WorldGen.coinStarId, "100 MONEDAS! SALTA POR LA ESTRELLA")
    end

    if Archetypes and (not Objects.interactionLocked) and (not is_in_cannon_state(m)) then
        local bossDlg = Archetypes.check_boss_intro_trigger(m)
        if bossDlg then
            face_mario_toward(m, bossDlg.targetObj)
            dialogueCamTarget = bossDlg.targetObj
            pendingDialogueAction = { isBossIntro = true, bossName = bossDlg.speaker }
            if M.uiCallbacks.openDialogue then M.uiCallbacks.openDialogue(bossDlg)
            else M.on_dialogue_closed() end
            return
        end
    end

    if Archetypes then
        Archetypes.update_boss_watch(m, on_boss_defeated)
    end

    if m.pos.y < WorldGen.killPlaneY or m.health <= 0x100 or is_death_action(m.action) then
        handle_player_fall_or_ko(m)
        return
    end

    if (not is_in_cannon_state(m)) and (not dialogueCamTarget) and (not Objects.activePreview) then
        if m.area and m.area.camera and m.area.camera.cutscene ~= 0 then
            reset_player_camera(m)
        end
    end
end

local function on_death(m)
    if m.playerIndex == 0 and gNetworkPlayers[0].currLevelNum == LEVEL_INF_ARENA then
        if pendingRebuildFrames > 0 then M.teleport_to_spawn(m); return false end
        handle_player_fall_or_ko(m)
        return false
    end
    return true
end

-- ============================================================
-- COMANDOS CORTOS DE HOST Y DEBUG
-- ============================================================
local function require_host()
    if not network_is_server() then
        djui_chat_message_create("\\#FF6666\\Solo el Host puede usar este comando.")
        return false
    end
    return true
end

local function require_debug()
    if not gGlobalSyncTable.debugMode then
        djui_chat_message_create("\\#FFAA55\\Modo debug desactivado. Usa /debug on (Host).")
        return false
    end
    return true
end

local function register_commands()
    hook_chat_command("hub", "- Regresa a la Sala de Estar / Hub (Host)", function(_)
        if not require_host() then return true end
        djui_chat_message_create("\\#66CCFF\\Regresando a la Sala de Estar...")
        M.return_to_hub()
        return true
    end)

    local function cmd_journal(_)
        if M.uiCallbacks.toggleJournal then M.uiCallbacks.toggleJournal()
        else djui_chat_message_create("\\#FFAA55\\Interfaz del Diario no inicializada.") end
        return true
    end
    hook_chat_command("journal", "- Abre o cierra el Diario de Semillas", cmd_journal)
    hook_chat_command("diario",  "- Abre o cierra el Diario de Semillas", cmd_journal)

    hook_chat_command("links", "- Muestra las Semillas Enlazadas desde el mundo actual", function(_)
        if Net.is_in_hub() then
            djui_chat_message_create("\\#AAAAAA\\Entra a una semilla para consultar sus pasajes enlazados.")
            return true
        end
        local list = WorldGen.activeLinkedSeeds or {}
        if #list == 0 then
            djui_chat_message_create("\\#FFCC66\\Esta semilla no tiene pasajes enlazados activos.")
            return true
        end
        djui_chat_message_create("\\#88DDFF\\=== SEMILLAS ENLAZADAS DESDE #" .. tostring(gGlobalSyncTable.seed) .. " ===")
        for i, lnk in ipairs(list) do
            local st = lnk.sealed and "\\#FF7777\\[SELLADO POR HOST_ID]" or "\\#77FFAA\\[ABIERTO]"
            djui_chat_message_create(string.format("%d) Semilla #%d (%s) %s", i, lnk.seed, tostring(lnk.style), st))
        end
        return true
    end)

    hook_chat_command("seed", "<semilla> - Carga una semilla especifica (Host)", function(msg)
        if not require_host() then return true end
        local parsed = PRNGMod.parse_seed_input(msg)
        if not parsed then
            djui_chat_message_create("Uso: /seed <num|texto>  (Actual: " .. tostring(gGlobalSyncTable.seed) .. ")")
            return true
        end
        djui_chat_message_create("\\#66CCFF\\Cargando semilla: " .. tostring(parsed))
        M.start_seed(parsed)
        return true
    end)

    hook_chat_command("next", "- Genera nueva semilla aleatoria (Host)", function(_)
        if not require_host() then return true end
        M.start_seed(nil)
        djui_chat_message_create("\\#66CCFF\\Generando nueva semilla aleatoria...")
        return true
    end)

    hook_chat_command("arch", "<wing|metal|vanish|cannon|timed|boss|auto> - Fuerza arquetipo [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "" then
            djui_chat_message_create("Arquetipo forzado: " .. tostring(gGlobalSyncTable.archOverride ~= "" and gGlobalSyncTable.archOverride or "auto")
                .. " | Uso: /arch <wing|metal|vanish|cannon|timed|boss|auto>")
            return true
        end
        if arg == "auto" or arg == "reset" or arg == "none" then
            gGlobalSyncTable.archOverride = ""
            djui_chat_message_create("\\#66CCFF\\Arquetipo en modo AUTO.")
            if not Net.is_in_hub() then M.start_seed(gGlobalSyncTable.seed) end
            return true
        end
        local resolved = Archetypes and Archetypes.resolve_override(arg) or nil
        if not resolved then
            djui_chat_message_create("\\#FF6666\\Desconocido. Usa: wing, metal, vanish, cannon, timed, boss o auto.")
            return true
        end
        gGlobalSyncTable.archOverride = resolved
        djui_chat_message_create("\\#55FF88\\Arquetipo forzado: " .. resolved:upper())
        M.start_seed(Net.is_in_hub() and nil or gGlobalSyncTable.seed)
        return true
    end)

    hook_chat_command("biome", "<id|auto> [new] - Fuerza bioma (" .. Biomes.list_ids() .. ") [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local trimmed = (msg or ""):lower():match("^%s*(.-)%s*$")
        local arg, mode = trimmed:match("^(%S+)%s*(%S*)$")
        arg = arg or ""
        if arg == "" then
            djui_chat_message_create("Biomas: " .. Biomes.list_ids() .. " | auto")
            return true
        end
        if arg == "auto" or arg == "reset" then
            gGlobalSyncTable.biomeOverride = ""
            djui_chat_message_create("\\#66CCFF\\Bioma en modo AUTO.")
            if not Net.is_in_hub() then M.start_seed(mode == "new" and nil or gGlobalSyncTable.seed) end
            return true
        end
        local b = Biomes.resolve(arg)
        if not b then djui_chat_message_create("\\#FF6666\\Bioma desconocido. Disponibles: " .. Biomes.list_ids()); return true end
        gGlobalSyncTable.biomeOverride = b.id
        djui_chat_message_create("\\#55FF88\\Bioma forzado: " .. b.tag)
        M.start_seed(mode == "new" and nil or gGlobalSyncTable.seed)
        return true
    end)

    hook_chat_command("stars", "<3..15|auto> - Fuerza cantidad de estrellas [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "" then
            djui_chat_message_create("Estrellas actuales: " .. tostring(WorldGen.targetStarCount) .. " | Uso: /stars <3..15|auto>")
            return true
        end
        if arg == "auto" or arg == "reset" or arg == "0" then
            gGlobalSyncTable.starOverride = 0
            djui_chat_message_create("\\#66CCFF\\Estrellas en modo AUTO.")
            if not Net.is_in_hub() then M.start_seed(gGlobalSyncTable.seed) end
            return true
        end
        local n = math.floor(tonumber(arg) or 0)
        if n < 3 or n > 15 then djui_chat_message_create("\\#FF6666\\Usa un numero entre 3 y 15, o 'auto'."); return true end
        gGlobalSyncTable.starOverride = n
        djui_chat_message_create("\\#55FF88\\Estrellas forzadas a " .. tostring(n))
        M.start_seed(gGlobalSyncTable.seed)
        return true
    end)

    hook_chat_command("topo", "<id|auto> [new] - Fuerza topologia (" .. Topos.list_ids() .. ") [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local trimmed = (msg or ""):lower():match("^%s*(.-)%s*$")
        local arg, mode = trimmed:match("^(%S+)%s*(%S*)$")
        arg = arg or ""
        if arg == "" then djui_chat_message_create("Topologias: " .. Topos.list_ids() .. " | auto"); return true end
        if arg == "auto" or arg == "reset" then
            gGlobalSyncTable.topoOverride = ""
            djui_chat_message_create("\\#66CCFF\\Topologia en modo AUTO.")
            if not Net.is_in_hub() then M.start_seed(mode == "new" and nil or gGlobalSyncTable.seed) end
            return true
        end
        local t = Topos.resolve(arg)
        if not t then djui_chat_message_create("\\#FF6666\\Topologia desconocida."); return true end
        gGlobalSyncTable.topoOverride = t
        djui_chat_message_create("\\#55FF88\\Topologia forzada: " .. t:upper())
        M.start_seed(mode == "new" and nil or gGlobalSyncTable.seed)
        return true
    end)

    hook_chat_command("npc", "<ermitano|incursor|reclamador|testigo|mips|ukiki|auto> - Fuerza rol NPC [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "" then
            djui_chat_message_create("Rol NPC actual: " .. tostring(gGlobalSyncTable.forceNpcRole ~= "" and gGlobalSyncTable.forceNpcRole or "auto")
                .. " | Uso: /npc <ermitano|incursor|reclamador|testigo|mips|ukiki|auto>")
            return true
        end
        if arg == "auto" or arg == "reset" or arg == "none" then
            gGlobalSyncTable.forceNpcRole = ""
            djui_chat_message_create("\\#66CCFF\\Rol NPC en modo AUTO.")
            if not Net.is_in_hub() then M.start_seed(gGlobalSyncTable.seed) end
            return true
        end
        local role = Npcs and Npcs.resolve_role(arg) or nil
        if not role then
            djui_chat_message_create("\\#FF6666\\Usa: ermitano, incursor, reclamador, testigo, mips, ukiki o auto.")
            return true
        end
        gGlobalSyncTable.forceNpcRole = role
        djui_chat_message_create("\\#55FF88\\Rol NPC forzado a: " .. role:upper())
        if not Net.is_in_hub() then M.start_seed(gGlobalSyncTable.seed) end
        return true
    end)

    hook_chat_command("cabin", "[on|off] - Fuerza Casa Rustica del Ermitano [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "on" or arg == "1" or arg == "si" then gGlobalSyncTable.forceCabin = true
        elseif arg == "off" or arg == "0" or arg == "no" then gGlobalSyncTable.forceCabin = false
        else gGlobalSyncTable.forceCabin = not gGlobalSyncTable.forceCabin end
        djui_chat_message_create("Casa Rustica forzada: " .. (gGlobalSyncTable.forceCabin and "\\#55FF88\\ON" or "\\#FF6666\\OFF"))
        if not Net.is_in_hub() then M.start_seed(gGlobalSyncTable.seed) end
        return true
    end)

    hook_chat_command("surface", "<default|ice|sand|lava|auto> - Prueba colisiones/materiales [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "" then djui_chat_message_create("Superficie: " .. Objects.surface_name(WorldGen.currentSurface):upper()); return true end
        if arg == "auto" or arg == "reset" then
            gGlobalSyncTable.surfaceOverride = ""
            if not Net.is_in_hub() then M.start_seed(gGlobalSyncTable.seed) end
            return true
        end
        local code = Objects.resolve_surface_code(arg)
        if code == nil then djui_chat_message_create("\\#FF6666\\Usa: default, ice, sand, lava o auto."); return true end
        gGlobalSyncTable.surfaceOverride = Objects.surface_name(code)
        if not Net.is_in_hub() then M.start_seed(gGlobalSyncTable.seed) end
        return true
    end)

    hook_chat_command("water", "<altura|off|auto> - Ajusta COL_WATER_BOX [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "" then
            djui_chat_message_create("Agua: " .. (WorldGen.currentWaterLevel ~= nil and ("Y=" .. tostring(WorldGen.currentWaterLevel)) or "SECO"))
            return true
        end
        if arg == "auto" or arg == "reset" then
            gGlobalSyncTable.waterOverride = ""
        elseif arg == "off" or arg == "none" then
            gGlobalSyncTable.waterOverride = "off"
        else
            local y = tonumber(arg)
            if not y then djui_chat_message_create("\\#FF6666\\Valor invalido."); return true end
            gGlobalSyncTable.waterOverride = tostring(PRNGMod.clamp_val(math.floor(y), -2000, 1500))
        end
        if not Net.is_in_hub() then M.start_seed(gGlobalSyncTable.seed) end
        return true
    end)

    hook_chat_command("resetseed", "- Borra estrellas de la semilla actual y recarga [Debug]", function(_)
        if not require_host() or not require_debug() then return true end
        local seed = gGlobalSyncTable.seed or 1
        Storage.clear_seed_progress(seed)
        WorldGen.clear_debug_stars_for_current(seed)
        gPlayerSyncTable[0].stars = Storage.get_total_stars()
        djui_chat_message_create("\\#FFCC55\\Progreso reiniciado para la semilla " .. tostring(seed) .. ".")
        if not Net.is_in_hub() then M.start_seed(seed) end
        return true
    end)

    hook_chat_command("stats", "- Objetos, Surface Pool, Tamano, Enlaces, Arquetipos y NPCs", function(_)
        local rt     = Objects.collect_runtime_stats()
        local hidHex = PRNGMod.format_hex_id(Net.get_active_host_id())
        local pidHex = PRNGMod.format_hex_id(Storage.get_player_id())

        if Net.is_in_hub() then
            local js = Storage.get_journal_stats()
            djui_chat_message_create("\\#FFD700\\=== SM64 ENDLESS RUN :: SALA DE ESTAR (HUB) ===")
            djui_chat_message_create(string.format("HostID: %s (Local: %s) | Semillas: %d (%d selladas) | Estrellas: %d",
                hidHex, pidHex, js.totalSeeds, js.sealedSeeds, js.totalStars))
            return true
        end

        local st     = WorldGen.stats
        local meta   = WorldGen.activeArchMeta or {}
        local bTag   = (WorldGen.currentBiome and WorldGen.currentBiome.tag) or "?"
        local ovTag  = WorldGen.is_override_active() and " [OVERRIDE DEBUG]" or ""
        local nStats = Npcs and Npcs.get_stats() or {}

        djui_chat_message_create("\\#FFD700\\=== SM64 ENDLESS RUN :: STATS ===" .. ovTag)
        djui_chat_message_create(string.format("Seed: %s | Tamano: %s | HostID: %s",
            tostring(gGlobalSyncTable.seed), tostring(st.sizeClass or "estandar"):upper(), hidHex))
        djui_chat_message_create(string.format("Bioma: %s | Topo: %s | Enlaces: %d/%d (/links) | Agua: %s",
            bTag, tostring(WorldGen.currentTopology):upper(),
            st.linkedOpenCount or 0, st.linkedTotalCount or 0,
            WorldGen.currentWaterLevel ~= nil and ("Y=" .. tostring(WorldGen.currentWaterLevel)) or "SECO"))
        local gotStars = WorldGen.get_current_seed_star_count(gGlobalSyncTable.seed or 1)
        local sealTag  = WorldGen.has_current_mastery(gGlobalSyncTable.seed or 1) and " [SELLADA]" or ""
        djui_chat_message_create(string.format("Estrellas: %d/%d%s (T%d | POIs:%d | Arq:%d | Rojas:%s | Sec:%s | 100M:#%d)",
            gotStars, WorldGen.targetStarCount, sealTag, st.scaleTier, st.physicalStars, st.archetypeStars,
            WorldGen.redCoinStarId and ("#" .. tostring(WorldGen.redCoinStarId)) or "no",
            WorldGen.secretStarId and ("#" .. tostring(WorldGen.secretStarId)) or "no",
            WorldGen.coinStarId))
        local bossInfo = meta.bossName and (meta.bossScale and string.format("%s(%.2fx)", meta.bossName, meta.bossScale) or meta.bossName) or "-"
        djui_chat_message_create(string.format("Arq -> Gorra:%s(%s) | Canon:%s | Temp:%s(%s) | Jefe:%s | IntAzul:%d",
            WorldGen.capStarId and ("#" .. WorldGen.capStarId) or "-", tostring(meta.capVariant or "-"),
            WorldGen.cannonStarId and ("#" .. WorldGen.cannonStarId) or "-",
            WorldGen.timedStarId and ("#" .. WorldGen.timedStarId) or "-", tostring(meta.timedVariant or "-"),
            bossInfo, meta.blueSwitchCnt or 0))
        djui_chat_message_create(string.format("NPCs: %d (Persec:%s | Casa:%s) | Objetos: %d | Tris: %d/%d",
            nStats.total or 0, tostring(nStats.chaseKind or "-"), (nStats.hasCabin and "SI" or "NO"),
            rt.totalActiveObjs, rt.activeTrisEst, rt.totalTrisEst))
        djui_chat_message_create(string.format("Monedas -> Ruta:%d | Expl:%d | Azules:%d | Cajas:%d | Total:%d",
            st.mainPathCoins, st.detourCoins, st.blueCoinValue, st.boxCoins, st.totalCoins))
        return true
    end)

    hook_chat_command("hostid", "[valor|reset] - Prueba Doble Semilla cambiando Host_ID [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):match("^%s*(.-)%s*$")
        if arg == "" then
            djui_chat_message_create("Host_ID activo: " .. PRNGMod.format_hex_id(Net.get_active_host_id()))
            return true
        end
        Net.set_host_id_override(arg:lower() == "reset" and Storage.get_player_id() or PRNGMod.parse_seed_input(arg))
        djui_chat_message_create("\\#AA88FF\\Host_ID activo cambiado a: " .. PRNGMod.format_hex_id(Net.get_active_host_id()))
        return true
    end)

    hook_chat_command("enemies", "[on|off] - Activa/desactiva enemigos vanilla (Host)", function(msg)
        if not require_host() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "on" or arg == "1" or arg == "si" then gGlobalSyncTable.enemiesEnabled = true
        elseif arg == "off" or arg == "0" or arg == "no" then gGlobalSyncTable.enemiesEnabled = false
        else gGlobalSyncTable.enemiesEnabled = not gGlobalSyncTable.enemiesEnabled end
        djui_chat_message_create("Enemigos vanilla: " .. (gGlobalSyncTable.enemiesEnabled and "\\#55FF55\\ON" or "\\#FF6666\\OFF"))
        return true
    end)

    hook_chat_command("timer", "[seg|off] - Cronometro global de prueba [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "off" or arg == "0" then
            gGlobalSyncTable.timerActive = false; gGlobalSyncTable.timerTicks = 0
            djui_chat_message_create("\\#66CCFF\\Cronometro desactivado."); return true
        end
        local secs = PRNGMod.clamp_val(math.floor(tonumber(arg) or 120), 15, 1800)
        gGlobalSyncTable.timerLimit = secs * 30; gGlobalSyncTable.timerTicks = secs * 30; gGlobalSyncTable.timerActive = true
        djui_chat_message_create("\\#FFCC55\\Cronometro activado: " .. tostring(secs) .. "s.")
        return true
    end)

    hook_chat_command("debug", "[on|off] - Alterna overlay y modo debug", function(msg)
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if network_is_server() and (arg == "on" or arg == "off") then
            gGlobalSyncTable.debugMode = (arg == "on")
            M.localDebugHud = gGlobalSyncTable.debugMode
        else
            M.localDebugHud = not M.localDebugHud
        end
        djui_chat_message_create("Debug HUD: " .. (M.localDebugHud and "\\#55FF55\\ON" or "\\#FF6666\\OFF"))
        return true
    end)

    hook_chat_command("mtn", "<bob|ttm|ccm|thi|auto> - Fuerza paradigma de montana [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "" then
            djui_chat_message_create("Montana forzada: " .. tostring((gGlobalSyncTable.mtnOverride and gGlobalSyncTable.mtnOverride ~= "") and gGlobalSyncTable.mtnOverride or "auto")
                .. " | Uso: /mtn <bob|ttm|ccm|thi|auto>")
            return true
        end
        if arg == "auto" or arg == "reset" or arg == "none" then
            gGlobalSyncTable.mtnOverride = ""
            djui_chat_message_create("\\#66CCFF\\Montana en modo AUTO.")
            if not Net.is_in_hub() then M.start_seed(gGlobalSyncTable.seed) end
            return true
        end
        if arg ~= "bob" and arg ~= "ttm" and arg ~= "ccm" and arg ~= "thi" then
            djui_chat_message_create("\\#FF6666\\Usa: bob (superficie), ttm (ascenso vacio), ccm (descenso invertido), thi (isla crater) o auto.")
            return true
        end
        gGlobalSyncTable.mtnOverride = arg
        djui_chat_message_create("\\#55FF88\\Montana forzada: " .. arg:upper())
        M.start_seed(Net.is_in_hub() and nil or gGlobalSyncTable.seed)
        return true
    end)

    hook_chat_command("mtnshape", "<circle|hex|pent|square|tri|auto> - Fuerza forma de montana [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "" then
            djui_chat_message_create("Forma de montana: " .. tostring((gGlobalSyncTable.mtnShape and gGlobalSyncTable.mtnShape ~= "") and gGlobalSyncTable.mtnShape or "auto")
                .. " | Uso: /mtnshape <circle|hex|pent|square|tri|auto>")
            return true
        end
        if arg == "auto" or arg == "reset" or arg == "none" then
            gGlobalSyncTable.mtnShape = ""
            djui_chat_message_create("\\#66CCFF\\Forma de montana en modo AUTO.")
            if not Net.is_in_hub() then M.start_seed(gGlobalSyncTable.seed) end
            return true
        end
        if arg ~= "circle" and arg ~= "hex" and arg ~= "pent" and arg ~= "square" and arg ~= "tri" then
            djui_chat_message_create("\\#FF6666\\Usa: circle, hex, pent, square, tri o auto.")
            return true
        end
        gGlobalSyncTable.mtnShape = arg
        djui_chat_message_create("\\#55FF88\\Forma de montana forzada: " .. arg:upper())
        M.start_seed(Net.is_in_hub() and nil or gGlobalSyncTable.seed)
        return true
    end)
end

-- ============================================================
-- INICIALIZACION Y CONEXION DE CALLBACKS
-- ============================================================
function M.init(prngModule, storageModule, netModule, objectsModule, biomesModule, toposModule, worldGenModule, archetypesModule, npcsModule, hubModule)
    PRNGMod    = prngModule
    Storage    = storageModule
    Net        = netModule
    Objects    = objectsModule
    Biomes     = biomesModule
    Topos      = toposModule
    WorldGen   = worldGenModule
    Archetypes = archetypesModule
    Npcs       = npcsModule
    Hub        = hubModule

    gPlayerSyncTable[0].stars = Storage.get_total_stars()

    Objects.callbacks.onCoinTouch = function(_, _, cid) Net.broadcast_coin_collected(cid) end
    Objects.callbacks.onRedCoinTouch = function(m, _, rid, _) Net.broadcast_red_coin(rid); check_red_coins_completion(m) end
    Objects.callbacks.onSecretTouch  = function(m, _, sid, _) Net.broadcast_secret(sid); check_secrets_completion(m) end

    Objects.callbacks.onStarTouch = function(m, starObj, starId)
        handle_star_collected(m, starObj, starId, WorldGen.get_star_label(starId))
    end
    Objects.callbacks.onBonusStarTouch = function(m, starObj, starId)
        local sid = (starId and starId > 0) and starId or WorldGen.coinStarId
        handle_star_collected(m, starObj, sid, WorldGen.get_star_label(sid))
    end

    Objects.callbacks.onMasterStarTouch = function(m, starObj)
        local seed  = gGlobalSyncTable.seed or 1
        local isNew = WorldGen.record_current_mastery(seed)
        local theme = Biomes.get_master_theme(WorldGen.currentBiome)
        local mName = (theme and theme.name) or "Estrella Maestra"

        play_sound(SOUND_MENU_STAR_SOUND, m.marioObj.header.gfx.cameraToObject)
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, starObj.oPosX, starObj.oPosY, starObj.oPosZ, noop_setup)
        if WorldGen.is_override_active() then
            M.show_banner(mName:upper() .. " (PRUEBA DEBUG COMPLETADA)", 120)
            return
        end
        if isNew then
            gPlayerSyncTable[0].stars = Storage.get_total_stars()
            M.show_banner(string.format("SELLO OBTENIDO: %s (%d / %d)", mName:upper(), WorldGen.targetStarCount, WorldGen.targetStarCount), 135)
            Net.broadcast_star_event(0, mName .. " (Sello)")
        else
            M.show_banner("SEMILLA YA SELLADA", 85)
        end
    end

    Objects.callbacks.onTimedSwitchPress = function(_, _, switchId, durTicks, _)
        M.show_banner("INTERRUPTOR TEMPORAL! PREPARATE PARA CORRER", 90)
        Net.broadcast_archetype_event("timed_switch", switchId, durTicks)
    end

    -- Portales: Hub, Salida Voluntaria y Semillas Enlazadas bidireccionales
    Objects.callbacks.onPortalUse = function(_, _, kind, param)
        if kind == Objects.PORTAL_HUB_PAINTING then
            if network_is_server() then M.start_seed(param)
            else djui_chat_message_create("\\#FFCC66\\Solo el Host puede entrar a una nueva semilla desde el Cuadro.") end
        elseif kind == Objects.PORTAL_SEED_EXIT then
            if network_is_server() then M.return_to_hub()
            else djui_chat_message_create("\\#FFCC66\\Solo el Host puede regresar la sala a la Sala de Estar.") end
        elseif kind == Objects.PORTAL_LINKED_SEED then
            if network_is_server() and param then
                djui_chat_message_create("\\#88DDFF\\[PASAJE ENLAZADO] Cruzando hacia la Semilla #" .. tostring(param) .. "...")
                M.start_seed(param)
            else
                djui_chat_message_create("\\#FFCC66\\Solo el Host puede cruzar hacia una Semilla Enlazada.")
            end
        end
    end

    Objects.callbacks.onTerminalUse = function(_, _, kind)
        if kind == Objects.TERM_JOURNAL and M.uiCallbacks.openJournal then M.uiCallbacks.openJournal() end
    end

    -- Derrota directa de bhvInfKingBobomb (sin duplicacion ni doble spawn)
    Objects.callbacks.onKingBobombDefeat = function(m, _, _)
        local b = Archetypes and Archetypes.pendingBoss or nil
        if b and b.phase ~= "defeated" then
            b.phase = "defeated"
            Archetypes.stop_boss_music()
            on_boss_defeated(m, b)
        end
    end

    -- Helper comun para abrir dialogo de NPC / MIPS / Ukiki
    local function open_npc_interaction(m, npcObj, npcId, actionKind, extraCtx)
        if not Npcs then return end
        local seed = gGlobalSyncTable.seed or 1
        local runtimeCtx = {
            seedStarsGot    = WorldGen.get_current_seed_star_count(seed),
            hasStarFn       = function(sid) return WorldGen.has_current_star(seed, sid) end,
            hadStolenStar   = extraCtx and extraCtx.hadStolenStar or false,
            stolenSeedLabel = extraCtx and extraCtx.stolenSeedLabel or nil,
        }
        local res = Npcs.interact(m, npcId, actionKind, runtimeCtx)
        if not res then return end

        face_mario_toward(m, npcObj)
        dialogueCamTarget = npcObj
        pendingDialogueAction = {
            npcId            = npcId,
            awardStarId      = res.awardStarId,
            returnStolenStar = res.returnStolenStar == true,
            rewardCoins      = res.rewardCoins or 0,
        }
        if M.uiCallbacks.openDialogue then M.uiCallbacks.openDialogue(res)
        else M.on_dialogue_closed() end
    end

    Objects.callbacks.onNpcInteract = function(m, npcObj, npcId, actionKind)
        open_npc_interaction(m, npcObj, npcId, actionKind, nil)
    end

    -- Captura fisica de MIPS en brazos (#14)
    Objects.callbacks.onMipsCatch = function(m, mipsObj, npcId)
        open_npc_interaction(m, mipsObj, npcId, "mips_catch", nil)
    end

    -- Ukiki roba una estrella que ya poseas (#14)
    Objects.callbacks.onUkikiSteal = function(m, _, _)
        local stolen = steal_player_star_for_ukiki(m)
        if stolen then
            M.show_banner("UKIKI TE ROBO UNA ESTRELLA DE " .. string.upper(stolen.label) .. "! ATRAPALO!", 135)
            djui_chat_message_create("\\#FF9955\\[UKIKI] Te robo una estrella de " .. tostring(stolen.label) .. "! Atrapalo en brazos para recuperarla y ganar su estrella.")
        else
            M.show_banner("UKIKI TE EMBOSCO! ATRAPALO EN BRAZOS!", 110)
        end
    end

    -- Captura fisica de Ukiki en brazos: devuelve estrella robada + entrega estrella de la semilla (#14)
    Objects.callbacks.onUkikiCatch = function(m, ukikiObj, npcId)
        open_npc_interaction(m, ukikiObj, npcId, "ukiki_catch", {
            hadStolenStar   = (stolenStarState ~= nil),
            stolenSeedLabel = stolenStarState and stolenStarState.label or nil,
        })
    end

    -- Paquetes de red (estado mutable exclusivamente)
    Net.on_packet(Net.PKT_COIN, function(data)
        if data.round == gGlobalSyncTable.roundId and data.cid then Objects.collectedCoins[data.cid] = true end
    end)
    Net.on_packet(Net.PKT_RED_COIN, function(data)
        if data.round == gGlobalSyncTable.roundId and data.rid then
            Objects.collectedRedCoins[data.rid] = true
            check_red_coins_completion(gMarioStates[0])
        end
    end)
    Net.on_packet(Net.PKT_SECRET, function(data)
        if data.round == gGlobalSyncTable.roundId and data.sid then
            Objects.collectedSecrets[data.sid] = true
            check_secrets_completion(gMarioStates[0])
        end
    end)
    Net.on_packet(Net.PKT_STAR_EVENT, function(data)
        local lidx = network_local_index_from_global(data.gidx)
        if lidx >= 0 and gNetworkPlayers[lidx] then
            djui_chat_message_create("\\#FFD700\\" .. gNetworkPlayers[lidx].name .. " recolecto: " .. tostring(data.label))
        end
    end)
    Net.on_packet(Net.PKT_ARCHETYPE_EVENT, function(data)
        if data.round ~= gGlobalSyncTable.roundId then return end
        if data.kind == "timed_switch" then
            Objects.activate_timed_switch(data.id, data.val, "ESTRELLA TEMPORAL", 0, 48)
        elseif data.kind == "boss_start" and Archetypes then
            Archetypes.start_boss_fight()
        elseif data.kind == "boss_defeat" and Archetypes then
            local b = Archetypes.pendingBoss
            if b and b.phase ~= "defeated" then
                Archetypes.mark_boss_defeated_remote()
                spawn_dynamic_star_above(gMarioStates[0], data.id or b.starId, "SOBERANO DERROTADO! SALTA POR LA ESTRELLA")
            end
        end
    end)
    Net.on_packet(Net.PKT_SYNC_REQ, function(data)
        if network_is_server() and data.gidx then
            local targetLocal = network_local_index_from_global(data.gidx)
            Net.send_coin_mask_to(targetLocal, Objects.collectedCoins)
            Net.send_special_state_to(targetLocal, Objects.collectedRedCoins, Objects.collectedSecrets)
        end
    end)
    Net.on_packet(Net.PKT_SYNC_COINS, function(data)
        if data.round == gGlobalSyncTable.roundId and data.maskStr then
            for idStr in string.gmatch(data.maskStr, "%d+") do Objects.collectedCoins[tonumber(idStr)] = true end
        end
    end)
    Net.on_packet(Net.PKT_SYNC_SPECIALS, function(data)
        if data.round ~= gGlobalSyncTable.roundId then return end
        if data.redStr and data.redStr ~= "" then
            for idStr in string.gmatch(data.redStr, "%d+") do Objects.collectedRedCoins[tonumber(idStr)] = true end
        end
        if data.secStr and data.secStr ~= "" then
            for idStr in string.gmatch(data.secStr, "%d+") do Objects.collectedSecrets[tonumber(idStr)] = true end
        end
    end)

    hook_event(HOOK_UPDATE, on_update)
    hook_event(HOOK_ON_LEVEL_INIT, on_level_init)
    hook_event(HOOK_BEFORE_MARIO_UPDATE, on_before_mario_update)
    hook_event(HOOK_MARIO_UPDATE, on_mario_update)
    hook_event(HOOK_ON_DEATH, on_death)

    if network_is_server() and gGlobalSyncTable.mtnOverride == nil then
        gGlobalSyncTable.mtnOverride = ""
    end

    if network_is_server() and gGlobalSyncTable.mtnShape == nil then
        gGlobalSyncTable.mtnShape = ""
    end

    register_commands()

    hook_mod_menu_button("Abrir Diario de Semillas", function()
        if M.uiCallbacks.openJournal then M.uiCallbacks.openJournal() end
    end)

    if network_is_server() then
        hook_mod_menu_checkbox("Enemigos Vanilla", true, function(_, val) gGlobalSyncTable.enemiesEnabled = val end)
        hook_mod_menu_inputbox("Semilla Manual", "", 16, function(_, val)
            local parsed = PRNGMod.parse_seed_input(val)
            if parsed then M.start_seed(parsed) end
        end)
        hook_mod_menu_button("Nueva Semilla Aleatoria", function() M.start_seed(nil) end)
        hook_mod_menu_button("Volver a la Sala de Estar (Hub)", function() M.return_to_hub() end)
    end
end

return M
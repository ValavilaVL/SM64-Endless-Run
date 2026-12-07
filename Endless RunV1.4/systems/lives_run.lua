-- systems/lives_run.lua
-- Nucleo Non-Stop de exploracion (reemplaza el bucle heredado de d_race.lua).
-- Recicla utilidades limpias (camara segura, anillo de spawn, cronometro opcional aislado)
-- y registra los comandos cortos de desarrollo y Host de Fase 0.

local M = {}

local PRNGMod  = nil
local Storage  = nil
local Net      = nil
local Objects  = nil
local Biomes   = nil
local Topos    = nil
local WorldGen = nil

local localRoundId      = -1
local warpCooldown      = 0
local spawned100Star    = false
local spawnedRedStar    = false
local spawnedSecretStar = false
local spawnedMasterStar = false

M.bannerText       = ""
M.bannerTimer      = 0
M.sessionStars     = 0
M.localLives       = 4
M.localDebugHud    = false

local function noop_setup(_) end

function M.show_banner(msg, ticks)
    M.bannerText  = msg
    M.bannerTimer = ticks or 90
end

-- ============================================================
-- UTILIDADES RECICLADAS DE d_race.lua (SPAWN, CAMARA Y MUERTE)
-- ============================================================
local function get_spawn_slot_pos(playerIndex)
    local angle = (playerIndex / 8.0) * math.pi * 2.0
    local r = (playerIndex == 0) and 0 or 140
    return math.cos(angle) * r, 40, math.sin(angle) * r
end

local function reset_player_camera(m)
    local c = m.area and m.area.camera or nil
    local defMode = CAMERA_MODE_8_DIRECTIONS
    if c then
        if c.defMode ~= 0 then
            defMode = c.defMode
        end
        c.cutscene = 0
        c.mode = defMode
        if set_camera_mode then
            set_camera_mode(c, defMode, 1)
        end
        if reset_camera then
            reset_camera(c)
        end
    end
    if gLakituState then
        gLakituState.mode = defMode
        gLakituState.defMode = defMode
    end
    if m.statusForCamera then
        m.statusForCamera.cameraEvent = 0
    end
end

local function is_death_action(action)
    return action == ACT_STANDING_DEATH
        or action == ACT_DEATH_ON_BACK
        or action == ACT_DEATH_ON_STOMACH
        or action == ACT_DEATH_EXIT
        or action == ACT_QUICKSAND_DEATH
end

function M.teleport_to_spawn(m)
    local sx, sy, sz = get_spawn_slot_pos(m.playerIndex)
    m.pos.x = sx
    m.pos.y = sy
    m.pos.z = sz
    m.peakHeight = sy
    m.vel.x = 0
    m.vel.y = 0
    m.vel.z = 0
    m.forwardVel = 0
    m.hurtCounter = 0
    m.healCounter = 0
    m.invincTimer = 30
    m.health = 0x880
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

function M.start_seed(customSeed)
    if not network_is_server() then return end
    gGlobalSyncTable.seed        = customSeed or generate_random_seed()
    gGlobalSyncTable.roundId     = (gGlobalSyncTable.roundId or 0) + 1
    gGlobalSyncTable.worldTick   = 0
    gGlobalSyncTable.timerTicks  = gGlobalSyncTable.timerActive and (gGlobalSyncTable.timerLimit or 0) or 0
end

local function rebuild_local_seed()
    localRoundId      = gGlobalSyncTable.roundId or 1
    spawned100Star    = false
    spawnedRedStar    = false
    spawnedSecretStar = false
    spawnedMasterStar = false
    Objects.worldTick = gGlobalSyncTable.worldTick or 0

    local m = gMarioStates[0]
    m.numCoins = 0
    M.teleport_to_spawn(m)

    local seed   = gGlobalSyncTable.seed or 1
    local hostId = Net.get_active_host_id()
    WorldGen.build_local_world(
        seed, hostId,
        gGlobalSyncTable.biomeOverride,
        gGlobalSyncTable.topoOverride,
        gGlobalSyncTable.starOverride
    )

    if network_is_server() and gNetworkPlayers[0].currAreaSyncValid then
        WorldGen.build_sync_entities(seed, hostId, gGlobalSyncTable.enemiesEnabled)
    end

    Net.request_late_join_sync()
end

-- ============================================================
-- CALLBACKS DE RECOLECCION NON-STOP
-- ============================================================
local function spawn_dynamic_star_above(m, starId, bannerMsg)
    local seed = gGlobalSyncTable.seed or 1
    local already = WorldGen.has_current_star(seed, starId)
    local model = already and E_MODEL_TRANSPARENT_STAR or E_MODEL_STAR
    play_sound(SOUND_GENERAL_STAR_APPEARS, m.marioObj.header.gfx.cameraToObject)
    if bannerMsg then
        M.show_banner(bannerMsg, 100)
    end
    local targetY = m.pos.y + 290
    spawn_non_sync_object(Objects.id_bhvInfBonusStar, model, m.pos.x, targetY - 150, m.pos.z, function(o)
        o.oBehParams = starId
        o.oHomeX = m.pos.x
        o.oHomeY = targetY
        o.oHomeZ = m.pos.z
    end)
end

local function try_spawn_master_star(m)
    local seed = gGlobalSyncTable.seed or 1
    if spawnedMasterStar then return end
    if WorldGen.has_current_mastery(seed) then return end
    if WorldGen.get_current_seed_star_count(seed) < WorldGen.targetStarCount then return end

    spawnedMasterStar = true
    play_sound(SOUND_GENERAL_STAR_APPEARS, m.marioObj.header.gfx.cameraToObject)
    M.show_banner("100% DE LA SEMILLA! APARECE LA ESTRELLA MAESTRA", 125)
    local targetY = m.pos.y + 300
    spawn_non_sync_object(Objects.id_bhvInfMasterStar, E_MODEL_STAR, m.pos.x, targetY - 170, m.pos.z, function(o)
        o.oHomeX = m.pos.x
        o.oHomeY = targetY
        o.oHomeZ = m.pos.z
    end)
end

local function handle_star_collected(m, starObj, starId, label)
    local seed = gGlobalSyncTable.seed or 1
    local isNew = WorldGen.record_current_star(seed, starId)

    play_sound(SOUND_MENU_STAR_SOUND, m.marioObj.header.gfx.cameraToObject)
    spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, starObj.oPosX, starObj.oPosY, starObj.oPosZ, noop_setup)

    if WorldGen.is_override_active() then
        if isNew then
            M.show_banner("ESTRELLA (PRUEBA DEBUG): " .. tostring(label), 95)
        else
            M.show_banner("ESTRELLA YA TOMADA EN ESTA PRUEBA", 70)
        end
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

    if M.bannerTimer > 0 then
        M.bannerTimer = M.bannerTimer - 1
    end

    if (gGlobalSyncTable.roundId or 1) ~= localRoundId then
        rebuild_local_seed()
    end

    if network_is_server() and not WorldGen.syncEntitiesBuilt and gNetworkPlayers[0].currAreaSyncValid then
        WorldGen.build_sync_entities(gGlobalSyncTable.seed or 1, Net.get_active_host_id(), gGlobalSyncTable.enemiesEnabled)
    end

    if network_is_server() then
        gGlobalSyncTable.worldTick = (gGlobalSyncTable.worldTick or 0) + 1

        -- Cronometro global aislado (activo solo via /timer o futuras semillas contrarreloj)
        if gGlobalSyncTable.timerActive and (gGlobalSyncTable.timerTicks or 0) > 0 then
            gGlobalSyncTable.timerTicks = gGlobalSyncTable.timerTicks - 1
            if gGlobalSyncTable.timerTicks <= 0 then
                gGlobalSyncTable.timerActive = false
                djui_chat_message_create("\\#FF7755\\Tiempo agotado! Generando nueva semilla...")
                M.start_seed(nil)
            end
        end
    end

    local serverTick = gGlobalSyncTable.worldTick or 0
    if math.abs(serverTick - Objects.worldTick) > 3 then
        Objects.worldTick = serverTick
    else
        Objects.worldTick = Objects.worldTick + 1
    end
end

local function on_level_init()
    if gNetworkPlayers[0].currLevelNum == LEVEL_INF_ARENA then
        localRoundId = -1
        WorldGen.syncEntitiesBuilt = false
    end
end

local function handle_player_fall_or_ko(m)
    play_sound(SOUND_MARIO_WAAAOOOW, m.marioObj.header.gfx.cameraToObject)
    M.localLives = math.max(0, M.localLives - 1)
    if M.localLives <= 0 then
        -- Fase 0/1: reseteo suave de vidas (la regla estricta de borrado + Hub entra en Fase 4/5)
        M.localLives = 4
        M.show_banner("0 VIDAS - REGRESO AL INICIO (VIDAS RESTAURADAS A 4)", 90)
    end
    M.teleport_to_spawn(m)
end

local function on_before_mario_update(m)
    if m.playerIndex ~= 0 then return end
    if gNetworkPlayers[0].currLevelNum ~= LEVEL_INF_ARENA then return end

    local projectedHealth = m.health - (m.hurtCounter * 0x40)
    if m.health <= 0x100 or (m.hurtCounter > 0 and projectedHealth <= 0x100) or is_death_action(m.action) then
        handle_player_fall_or_ko(m)
        return
    end
end

local function on_mario_update(m)
    if m.playerIndex ~= 0 then return end
    if gNetworkPlayers[0].currLevelNum ~= LEVEL_INF_ARENA then return end

    -- Estrella de 100 Monedas (Non-Stop)
    local seed = gGlobalSyncTable.seed or 1
    if m.numCoins >= 100 and not spawned100Star and not WorldGen.has_current_star(seed, STAR_100_COINS_ID) then
        spawned100Star = true
        play_sound(SOUND_GENERAL_STAR_APPEARS, m.marioObj.header.gfx.cameraToObject)
        M.show_banner("100 MONEDAS! SALTA POR LA ESTRELLA", 95)
        local targetY = m.pos.y + 310
        spawn_non_sync_object(Objects.id_bhvInfBonusStar, E_MODEL_STAR, m.pos.x, targetY - 160, m.pos.z, function(o)
            o.oHomeX = m.pos.x
            o.oHomeY = targetY
            o.oHomeZ = m.pos.z
        end)
    end

    if m.pos.y < WorldGen.killPlaneY or m.health <= 0x100 or is_death_action(m.action) then
        handle_player_fall_or_ko(m)
        return
    end

    if m.area and m.area.camera and m.area.camera.cutscene ~= 0 then
        reset_player_camera(m)
    end
end

local function on_death(m)
    if m.playerIndex == 0 and gNetworkPlayers[0].currLevelNum == LEVEL_INF_ARENA then
        handle_player_fall_or_ko(m)
        return false
    end
    return true
end

-- ============================================================
-- COMANDOS CORTOS DE HOST Y DEBUG (FASE 0)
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

    hook_chat_command("biome", "<id|auto> [new] - Fuerza bioma (" .. Biomes.list_ids() .. ") [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local trimmed = (msg or ""):lower():match("^%s*(.-)%s*$")
        local arg, mode = trimmed:match("^(%S+)%s*(%S*)$")
        arg = arg or ""
        if arg == "" then
            djui_chat_message_create("Biomas: " .. Biomes.list_ids() .. " | auto (Actual: " .. tostring(gGlobalSyncTable.biomeOverride ~= "" and gGlobalSyncTable.biomeOverride or "auto") .. ")")
            return true
        end
        if arg == "auto" or arg == "reset" then
            gGlobalSyncTable.biomeOverride = ""
            djui_chat_message_create("\\#66CCFF\\Bioma en modo AUTO (guardado normal reactivado).")
            M.start_seed(mode == "new" and nil or gGlobalSyncTable.seed)
            return true
        end
        local b = Biomes.resolve(arg)
        if not b then
            djui_chat_message_create("\\#FF6666\\Bioma desconocido. Disponibles: " .. Biomes.list_ids())
            return true
        end
        gGlobalSyncTable.biomeOverride = b.id
        djui_chat_message_create("\\#55FF88\\Bioma forzado: " .. b.tag .. " \\#AAAAAA\\(estrellas aisladas del guardado real)")
        M.start_seed(mode == "new" and nil or gGlobalSyncTable.seed)
        return true
    end)

    hook_chat_command("stars", "<3..15|auto> - Fuerza cantidad de estrellas de prueba [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "" then
            djui_chat_message_create(string.format("Estrellas actuales: %d (Override: %s) | Uso: /stars <3..15|auto>",
                WorldGen.targetStarCount, tostring((gGlobalSyncTable.starOverride or 0) > 0 and gGlobalSyncTable.starOverride or "auto")))
            return true
        end
        if arg == "auto" or arg == "reset" or arg == "0" then
            gGlobalSyncTable.starOverride = 0
            djui_chat_message_create("\\#66CCFF\\Cantidad de estrellas en modo AUTO (curva 3-15 real).")
            M.start_seed(gGlobalSyncTable.seed)
            return true
        end
        local n = math.floor(tonumber(arg) or 0)
        if n < 3 or n > 15 then
            djui_chat_message_create("\\#FF6666\\Valor fuera de rango. Usa un numero entre 3 y 15, o 'auto'.")
            return true
        end
        gGlobalSyncTable.starOverride = n
        djui_chat_message_create("\\#55FF88\\Estrellas forzadas a " .. tostring(n) .. " \\#AAAAAA\\(progreso aislado del guardado real)")
        M.start_seed(gGlobalSyncTable.seed)
        return true
    end)

    hook_chat_command("topo", "<id|auto> [new] - Fuerza topologia (" .. Topos.list_ids() .. ") [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local trimmed = (msg or ""):lower():match("^%s*(.-)%s*$")
        local arg, mode = trimmed:match("^(%S+)%s*(%S*)$")
        arg = arg or ""
        if arg == "" then
            djui_chat_message_create("Topologias: " .. Topos.list_ids() .. " | auto (Actual: " .. tostring(gGlobalSyncTable.topoOverride ~= "" and gGlobalSyncTable.topoOverride or "auto") .. ")")
            return true
        end
        if arg == "auto" or arg == "reset" then
            gGlobalSyncTable.topoOverride = ""
            djui_chat_message_create("\\#66CCFF\\Topologia en modo AUTO (guardado normal reactivado).")
            M.start_seed(mode == "new" and nil or gGlobalSyncTable.seed)
            return true
        end
        local t = Topos.resolve(arg)
        if not t then
            djui_chat_message_create("\\#FF6666\\Topologia desconocida. Disponibles: " .. Topos.list_ids())
            return true
        end
        gGlobalSyncTable.topoOverride = t
        djui_chat_message_create("\\#55FF88\\Topologia forzada: " .. t:upper() .. " \\#AAAAAA\\(estrellas aisladas del guardado real)")
        M.start_seed(mode == "new" and nil or gGlobalSyncTable.seed)
        return true
    end)

    hook_chat_command("resetseed", "- Borra estrellas guardadas de la semilla actual y recarga [Debug]", function(_)
        if not require_host() or not require_debug() then return true end
        local seed = gGlobalSyncTable.seed or 1
        Storage.clear_seed_progress(seed)
        WorldGen.clear_debug_stars_for_current(seed)
        gPlayerSyncTable[0].stars = Storage.get_total_stars()
        djui_chat_message_create("\\#FFCC55\\Progreso reiniciado para la semilla " .. tostring(seed) .. ".")
        M.start_seed(seed)
        return true
    end)

    hook_chat_command("stats", "- Objetos activos, Surface Pool, monedas y Doble Semilla", function(_)
        local rt = Objects.collect_runtime_stats()
        local st = WorldGen.stats
        local bTag = (WorldGen.currentBiome and WorldGen.currentBiome.tag) or "?"
        local hidHex = PRNGMod.format_hex_id(Net.get_active_host_id())
        local pidHex = PRNGMod.format_hex_id(Storage.get_player_id())
        local ovTag = WorldGen.is_override_active() and " [OVERRIDE DEBUG]" or ""

        djui_chat_message_create("\\#FFD700\\=== SM64 ENDLESS RUN :: STATS ===" .. ovTag)
        djui_chat_message_create(string.format("Seed: %s | HostID: %s (Local: %s)", tostring(gGlobalSyncTable.seed), hidHex, pidHex))
        djui_chat_message_create(string.format("Bioma: %s | Topo: %s | AnomRoll: %d | DropRoll: %.2f%%",
            bTag, tostring(WorldGen.currentTopology):upper(), st.anomalyPreview, st.dropRollPct))
        local gotStars = WorldGen.get_current_seed_star_count(gGlobalSyncTable.seed or 1)
        local sealTag = WorldGen.has_current_mastery(gGlobalSyncTable.seed or 1) and " [SELLADA]" or ""
        djui_chat_message_create(string.format("Estrellas: %d/%d%s (Escala T%d | POIs:%d | Rojas:%s | Secretos:%s | 100M:#%d)",
            gotStars, WorldGen.targetStarCount, sealTag, st.scaleTier, st.physicalStars,
            WorldGen.redCoinStarId and ("#" .. tostring(WorldGen.redCoinStarId)) or "no",
            WorldGen.secretStarId and ("#" .. tostring(WorldGen.secretStarId)) or "no",
            WorldGen.coinStarId))
        djui_chat_message_create(string.format("Objetos activos: %d | Superficies custom: %d (%d en rango)",
            rt.totalActiveObjs, rt.totalSurfaceObjs, rt.loadedSurfaceObjs))
        djui_chat_message_create(string.format("Triangulos colision exactos: %d activos / %d dinamicos (+%d arena)",
            rt.activeTrisEst, rt.totalTrisEst, Objects.ARENA_STATIC_TRIS))
        djui_chat_message_create(string.format("Monedas -> Ruta: %d | Expl: %d | Azules: %d(%d) | Cajas: %d | Total: %d (+enemigos)",
            st.mainPathCoins, st.detourCoins, st.blueCoins, st.blueCoinValue, st.boxCoins, st.totalCoins))
        if WorldGen.currentWaterLevel ~= nil then
            djui_chat_message_create(string.format("Cota de agua objetivo (Cuenca): Y = %d (pend. COL_WATER_BOX en inf_arena)",
                WorldGen.currentWaterLevel))
        end
        return true
    end)

    hook_chat_command("hostid", "[valor|reset] - Prueba Doble Semilla cambiando Host_ID [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):match("^%s*(.-)%s*$")
        if arg == "" then
            djui_chat_message_create("Host_ID activo: " .. PRNGMod.format_hex_id(Net.get_active_host_id()) .. " | Uso: /hostid <texto|reset>")
            return true
        end
        if arg:lower() == "reset" then
            Net.set_host_id_override(Storage.get_player_id())
        else
            Net.set_host_id_override(PRNGMod.parse_seed_input(arg))
        end
        djui_chat_message_create("\\#AA88FF\\Host_ID activo cambiado a: " .. PRNGMod.format_hex_id(Net.get_active_host_id()) .. " (reconstruyendo semilla)")
        return true
    end)

    hook_chat_command("enemies", "[on|off] - Activa/desactiva enemigos vanilla (Host)", function(msg)
        if not require_host() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "on" or arg == "1" or arg == "si" then
            gGlobalSyncTable.enemiesEnabled = true
        elseif arg == "off" or arg == "0" or arg == "no" then
            gGlobalSyncTable.enemiesEnabled = false
        else
            gGlobalSyncTable.enemiesEnabled = not gGlobalSyncTable.enemiesEnabled
        end
        local lbl = gGlobalSyncTable.enemiesEnabled and "\\#55FF55\\ON" or "\\#FF6666\\OFF"
        djui_chat_message_create("Enemigos vanilla: " .. lbl .. "\\#FFFFFF\\ (usa /next o /seed para aplicar).")
        return true
    end)

    hook_chat_command("timer", "[seg|off] - Cronometro global de prueba (min 120s en Fase 4) [Debug]", function(msg)
        if not require_host() or not require_debug() then return true end
        local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
        if arg == "off" or arg == "0" then
            gGlobalSyncTable.timerActive = false
            gGlobalSyncTable.timerTicks  = 0
            djui_chat_message_create("\\#66CCFF\\Cronometro desactivado.")
            return true
        end
        local secs = tonumber(arg) or 120
        secs = PRNGMod.clamp_val(math.floor(secs), 15, 1800)
        gGlobalSyncTable.timerLimit  = secs * 30
        gGlobalSyncTable.timerTicks  = secs * 30
        gGlobalSyncTable.timerActive = true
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
end

function M.init(prngModule, storageModule, netModule, objectsModule, biomesModule, toposModule, worldGenModule)
    PRNGMod  = prngModule
    Storage  = storageModule
    Net      = netModule
    Objects  = objectsModule
    Biomes   = biomesModule
    Topos    = toposModule
    WorldGen = worldGenModule

    gPlayerSyncTable[0].stars = Storage.get_total_stars()

    -- Conectar callbacks de objetos custom
    Objects.callbacks.onCoinTouch = function(_, _, cid)
        Net.broadcast_coin_collected(cid)
    end

    Objects.callbacks.onRedCoinTouch = function(m, _, _, count)
        if not WorldGen.redCoinStarId then return end
        if count >= WorldGen.redCoinTotal and not spawnedRedStar then
            spawnedRedStar = true
            spawn_dynamic_star_above(m, WorldGen.redCoinStarId, "8 MONEDAS ROJAS! SALTA POR LA ESTRELLA")
        else
            M.show_banner(string.format("MONEDAS ROJAS: %d / %d", count, WorldGen.redCoinTotal), 65)
        end
    end

    Objects.callbacks.onSecretTouch = function(m, _, _, count)
        if not WorldGen.secretStarId then return end
        if count >= WorldGen.secretTotal and not spawnedSecretStar then
            spawnedSecretStar = true
            spawn_dynamic_star_above(m, WorldGen.secretStarId, "5 SECRETOS ENCONTRADOS! SALTA POR LA ESTRELLA")
        else
            M.show_banner(string.format("SECRETOS: %d / %d", count, WorldGen.secretTotal), 65)
        end
    end

    Objects.callbacks.onStarTouch = function(m, starObj, starId)
        handle_star_collected(m, starObj, starId, WorldGen.get_star_label(starId))
    end

    Objects.callbacks.onBonusStarTouch = function(m, starObj, starId)
        local sid = (starId and starId > 0) and starId or WorldGen.coinStarId
        handle_star_collected(m, starObj, sid, WorldGen.get_star_label(sid))
    end

    Objects.callbacks.onMasterStarTouch = function(m, starObj)
        local seed = gGlobalSyncTable.seed or 1
        local isNew = WorldGen.record_current_mastery(seed)
        play_sound(SOUND_MENU_STAR_SOUND, m.marioObj.header.gfx.cameraToObject)
        spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, starObj.oPosX, starObj.oPosY, starObj.oPosZ, noop_setup)
        if WorldGen.is_override_active() then
            M.show_banner("ESTRELLA MAESTRA (PRUEBA DEBUG COMPLETADA)", 120)
            return
        end
        if isNew then
            gPlayerSyncTable[0].stars = Storage.get_total_stars()
            M.show_banner(string.format("SELLO DE SEMILLA OBTENIDO! (%d / %d)", WorldGen.targetStarCount, WorldGen.targetStarCount), 130)
            Net.broadcast_star_event(0, "Estrella Maestra (Sello)")
        else
            M.show_banner("SEMILLA YA SELLADA", 85)
        end
    end

    -- Conectar paquetes de red de estado mutable
    Net.on_packet(Net.PKT_COIN, function(data)
        if data.round == gGlobalSyncTable.roundId and data.cid then
            Objects.collectedCoins[data.cid] = true
        end
    end)

    Net.on_packet(Net.PKT_STAR_EVENT, function(data)
        local lidx = network_local_index_from_global(data.gidx)
        if lidx >= 0 and gNetworkPlayers[lidx] then
            djui_chat_message_create("\\#FFD700\\" .. gNetworkPlayers[lidx].name .. " recolecto: " .. tostring(data.label))
        end
    end)

    Net.on_packet(Net.PKT_SYNC_REQ, function(data)
        if network_is_server() and data.gidx then
            local targetLocal = network_local_index_from_global(data.gidx)
            Net.send_coin_mask_to(targetLocal, Objects.collectedCoins)
        end
    end)

    Net.on_packet(Net.PKT_SYNC_COINS, function(data)
        if data.round == gGlobalSyncTable.roundId and data.maskStr then
            for idStr in string.gmatch(data.maskStr, "%d+") do
                Objects.collectedCoins[tonumber(idStr)] = true
            end
        end
    end)

    hook_event(HOOK_UPDATE, on_update)
    hook_event(HOOK_ON_LEVEL_INIT, on_level_init)
    hook_event(HOOK_BEFORE_MARIO_UPDATE, on_before_mario_update)
    hook_event(HOOK_MARIO_UPDATE, on_mario_update)
    hook_event(HOOK_ON_DEATH, on_death)

    register_commands()

    if network_is_server() then
        hook_mod_menu_checkbox("Enemigos Vanilla", true, function(_, val)
            gGlobalSyncTable.enemiesEnabled = val
        end)
        hook_mod_menu_inputbox("Semilla Manual", "", 16, function(_, val)
            local parsed = PRNGMod.parse_seed_input(val)
            if parsed then M.start_seed(parsed) end
        end)
        hook_mod_menu_button("Nueva Semilla Aleatoria", function()
            M.start_seed(nil)
        end)
    end
end

return M
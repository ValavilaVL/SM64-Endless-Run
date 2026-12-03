-- Logica de Modo Carrera, Sincronizacion, Checkpoints y Comandos

STATE_COUNTDOWN = 0
STATE_RACING    = 1
STATE_RESULTS   = 2

local COUNTDOWN_TICKS = 90   -- 3 segundos
local RESULTS_TICKS   = 240  -- 8 segundos

local PKT_COIN       = 1
local PKT_MAIN_STAR  = 2
local PKT_100_STAR   = 3
local PKT_SYNC_REQ   = 4
local PKT_SYNC_COINS = 5

gLocalRoundId      = -1
gLocalScoreResetId = 0
gLocalCheckpoint   = nil
gSpawned100Star    = false
gBannerText        = ""
gBannerTimer       = 0
local warpCooldown = 0
local lastAwardedRound = -1

local function noop_setup(_) end

gPlayerSyncTable[0].stars      = 0
gPlayerSyncTable[0].roundStars = 0
gPlayerSyncTable[0].got100Star = false

if network_is_server() then
    local initTime = (get_time and math.floor(get_time())) or 1337
    gGlobalSyncTable.seed           = parse_seed_input(tostring(initTime + 42069))
    gGlobalSyncTable.roundId        = 1
    gGlobalSyncTable.state          = STATE_COUNTDOWN
    gGlobalSyncTable.stateTimer     = COUNTDOWN_TICKS
    gGlobalSyncTable.raceTicks      = 0
    gGlobalSyncTable.worldTick      = 0
    gGlobalSyncTable.enemiesEnabled = true
    gGlobalSyncTable.winnerGlobal   = -1
    gGlobalSyncTable.finishTicks    = 0
    gGlobalSyncTable.scoreResetId   = 0
end

local function show_banner(msg, ticks)
    gBannerText  = msg
    gBannerTimer = ticks or 90
end

local function get_spawn_slot_pos(playerIndex)
    local angle = (playerIndex / 8.0) * math.pi * 2.0
    local r = (playerIndex == 0) and 0 or 140
    return math.cos(angle) * r, 40, math.sin(angle) * r
end

function race_teleport_to_spawn(m)
    local sx, sy, sz = get_spawn_slot_pos(m.playerIndex)
    m.pos.x = sx
    m.pos.y = sy
    m.pos.z = sz
    m.vel.x = 0
    m.vel.y = 0
    m.vel.z = 0
    m.forwardVel = 0
    m.hurtCounter = 0
    m.healCounter = 0
    m.health = 0x880
    set_mario_action(m, ACT_IDLE, 0)
end

function race_teleport_to_checkpoint(m)
    if gLocalCheckpoint == nil then
        race_teleport_to_spawn(m)
        return
    end
    m.pos.x = gLocalCheckpoint.x
    m.pos.y = gLocalCheckpoint.y + 15
    m.pos.z = gLocalCheckpoint.z
    m.faceAngle.y = gLocalCheckpoint.yaw
    m.vel.x = 0
    m.vel.y = 0
    m.vel.z = 0
    m.forwardVel = 0
    m.hurtCounter = 0
    m.healCounter = 0
    m.health = 0x880
    set_mario_action(m, ACT_IDLE, 0)
end

local function generate_random_seed()
    local cur = math.floor(tonumber(gGlobalSyncTable.seed) or 1) % 2147483647
    local rnd = math.floor(tonumber(gGlobalSyncTable.roundId) or 1)
    local t   = (get_time and math.floor(get_time())) or 0
    local mix = (cur * 48271 + rnd * 7919 + t * 131 + 12345) % 2147483647
    if mix <= 0 then mix = 987654321 end
    return mix
end

function race_start_new_round(customSeed)
    if not network_is_server() then return end

    local nextSeed = customSeed or generate_random_seed()
    gGlobalSyncTable.seed         = nextSeed
    gGlobalSyncTable.roundId      = (gGlobalSyncTable.roundId or 0) + 1
    gGlobalSyncTable.state        = STATE_COUNTDOWN
    gGlobalSyncTable.stateTimer   = COUNTDOWN_TICKS
    gGlobalSyncTable.raceTicks    = 0
    gGlobalSyncTable.worldTick    = 0
    gGlobalSyncTable.winnerGlobal = -1
    gGlobalSyncTable.finishTicks  = 0
end

local function rebuild_local_round()
    gLocalRoundId    = gGlobalSyncTable.roundId
    gLocalCheckpoint = nil
    gSpawned100Star  = false
    gWorldTick       = gGlobalSyncTable.worldTick or 0

    gPlayerSyncTable[0].roundStars = 0
    gPlayerSyncTable[0].got100Star = false

    local m = gMarioStates[0]
    m.numCoins = 0
    race_teleport_to_spawn(m)

    generator_build_geometry(gGlobalSyncTable.seed)

    if network_is_server() and gNetworkPlayers[0].currAreaSyncValid then
        generator_build_sync_entities(gGlobalSyncTable.seed, gGlobalSyncTable.enemiesEnabled)
    end

    if not network_is_server() then
        network_send(true, {
            t    = PKT_SYNC_REQ,
            gidx = network_global_index_from_local(0),
        })
    end
end

-- ============================================================
-- SINCRONIZACION POR PAQUETES
-- ============================================================
function race_broadcast_coin_collected(cid)
    network_send(true, {
        t     = PKT_COIN,
        round = gGlobalSyncTable.roundId,
        cid   = cid,
    })
end

function race_on_local_main_star_touch(m, starObj)
    if gGlobalSyncTable.state ~= STATE_RACING then return end

    play_sound(SOUND_MENU_STAR_SOUND, m.marioObj.header.gfx.cameraToObject)
    spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, starObj.oPosX, starObj.oPosY, starObj.oPosZ, noop_setup)
    obj_mark_for_deletion(starObj)

    local myGlobal = network_global_index_from_local(0)

    if network_is_server() then
        gGlobalSyncTable.state        = STATE_RESULTS
        gGlobalSyncTable.stateTimer   = RESULTS_TICKS
        gGlobalSyncTable.winnerGlobal = myGlobal
        gGlobalSyncTable.finishTicks  = gGlobalSyncTable.raceTicks

        gPlayerSyncTable[0].stars      = (gPlayerSyncTable[0].stars or 0) + 1
        gPlayerSyncTable[0].roundStars = (gPlayerSyncTable[0].roundStars or 0) + 1
    else
        network_send(true, {
            t     = PKT_MAIN_STAR,
            round = gGlobalSyncTable.roundId,
            gidx  = myGlobal,
        })
    end
end

function race_on_local_bonus_star_touch(m, starObj)
    if gPlayerSyncTable[0].got100Star then return end
    gPlayerSyncTable[0].got100Star = true
    gPlayerSyncTable[0].stars      = (gPlayerSyncTable[0].stars or 0) + 1
    gPlayerSyncTable[0].roundStars = (gPlayerSyncTable[0].roundStars or 0) + 1

    play_sound(SOUND_MENU_STAR_SOUND, m.marioObj.header.gfx.cameraToObject)
    spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, starObj.oPosX, starObj.oPosY, starObj.oPosZ, noop_setup)
    show_banner("ESTRELLA DE 100 MONEDAS! (+1 ESTRELLA)", 100)

    network_send(true, {
        t    = PKT_100_STAR,
        gidx = network_global_index_from_local(0),
    })
end

local function on_packet_receive(data)
    if not data or not data.t then return end

    if data.t == PKT_COIN then
        if data.round == gGlobalSyncTable.roundId and data.cid then
            gCollectedCoins[data.cid] = true
        end

    elseif data.t == PKT_MAIN_STAR then
        if network_is_server()
           and data.round == gGlobalSyncTable.roundId
           and gGlobalSyncTable.state == STATE_RACING then
            gGlobalSyncTable.state        = STATE_RESULTS
            gGlobalSyncTable.stateTimer   = RESULTS_TICKS
            gGlobalSyncTable.winnerGlobal = data.gidx
            gGlobalSyncTable.finishTicks  = gGlobalSyncTable.raceTicks
        end

    elseif data.t == PKT_100_STAR then
        local lidx = network_local_index_from_global(data.gidx)
        if lidx >= 0 and gNetworkPlayers[lidx] then
            djui_chat_message_create("\\#FFD700\\" .. gNetworkPlayers[lidx].name .. " obtuvo la Estrella de 100 Monedas! (+1)")
        end

    elseif data.t == PKT_SYNC_REQ then
        if network_is_server() and data.gidx then
            local targetLocal = network_local_index_from_global(data.gidx)
            if targetLocal > 0 then
                local ids = {}
                for cid, taken in pairs(gCollectedCoins) do
                    if taken then
                        table.insert(ids, tostring(cid))
                    end
                end
                if #ids > 0 then
                    network_send_to(targetLocal, true, {
                        t       = PKT_SYNC_COINS,
                        round   = gGlobalSyncTable.roundId,
                        maskStr = table.concat(ids, ","),
                    })
                end
            end
        end

    elseif data.t == PKT_SYNC_COINS then
        if data.round == gGlobalSyncTable.roundId and data.maskStr then
            for idStr in string.gmatch(data.maskStr, "%d+") do
                gCollectedCoins[tonumber(idStr)] = true
            end
        end
    end
end

-- ============================================================
-- BUCLE PRINCIPAL Y HOOKS DE MARIO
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

    if gBannerTimer > 0 then
        gBannerTimer = gBannerTimer - 1
    end

    if gGlobalSyncTable.scoreResetId ~= gLocalScoreResetId then
        gLocalScoreResetId = gGlobalSyncTable.scoreResetId
        gPlayerSyncTable[0].stars = 0
        gPlayerSyncTable[0].roundStars = 0
        show_banner("MARCADOR DE ESTRELLAS REINICIADO", 80)
    end

    if gGlobalSyncTable.roundId ~= gLocalRoundId then
        rebuild_local_round()
    end

    if network_is_server() and not gSyncEntitiesBuilt and gNetworkPlayers[0].currAreaSyncValid then
        generator_build_sync_entities(gGlobalSyncTable.seed, gGlobalSyncTable.enemiesEnabled)
    end

    if gGlobalSyncTable.state == STATE_RESULTS and lastAwardedRound ~= gGlobalSyncTable.roundId then
        lastAwardedRound = gGlobalSyncTable.roundId
        local myGlobal = network_global_index_from_local(0)
        if not network_is_server() and gGlobalSyncTable.winnerGlobal == myGlobal then
            gPlayerSyncTable[0].stars      = (gPlayerSyncTable[0].stars or 0) + 1
            gPlayerSyncTable[0].roundStars = (gPlayerSyncTable[0].roundStars or 0) + 1
        end
        local wLocal = network_local_index_from_global(gGlobalSyncTable.winnerGlobal)
        if wLocal >= 0 and gNetworkPlayers[wLocal] then
            djui_chat_message_create("\\#55FF55\\" .. gNetworkPlayers[wLocal].name .. " gano la ronda! (Semilla: " .. tostring(gGlobalSyncTable.seed) .. ")")
        end
    end

    if network_is_server() then
        gGlobalSyncTable.worldTick = (gGlobalSyncTable.worldTick or 0) + 1

        if gGlobalSyncTable.state == STATE_COUNTDOWN then
            gGlobalSyncTable.stateTimer = gGlobalSyncTable.stateTimer - 1
            if gGlobalSyncTable.stateTimer <= 0 then
                gGlobalSyncTable.state = STATE_RACING
                gGlobalSyncTable.raceTicks = 0
            end

        elseif gGlobalSyncTable.state == STATE_RACING then
            gGlobalSyncTable.raceTicks = gGlobalSyncTable.raceTicks + 1

        elseif gGlobalSyncTable.state == STATE_RESULTS then
            gGlobalSyncTable.stateTimer = gGlobalSyncTable.stateTimer - 1
            if gGlobalSyncTable.stateTimer <= 0 then
                race_start_new_round(nil)
            end
        end
    end

    local serverTick = gGlobalSyncTable.worldTick or 0
    if math.abs(serverTick - gWorldTick) > 3 then
        gWorldTick = serverTick
    else
        gWorldTick = gWorldTick + 1
    end
end

local function on_level_init()
    if gNetworkPlayers[0].currLevelNum == LEVEL_INF_ARENA then
        gLocalRoundId = -1
        gSyncEntitiesBuilt = false
    end
end

local function on_before_mario_update(m)
    if m.playerIndex ~= 0 then return end
    if gNetworkPlayers[0].currLevelNum ~= LEVEL_INF_ARENA then return end

    if gGlobalSyncTable.state == STATE_COUNTDOWN or gGlobalSyncTable.state == STATE_RESULTS then
        m.controller.stickX = 0
        m.controller.stickY = 0
        m.controller.stickMag = 0
        m.controller.buttonPressed = 0
        m.controller.buttonDown = 0
        return
    end

    local pressed = m.controller.buttonPressed
    if (pressed & L_JPAD) ~= 0 then
        if (m.action & ACT_FLAG_AIR) == 0 and m.floor ~= nil then
            gLocalCheckpoint = {
                x   = m.pos.x,
                y   = m.pos.y,
                z   = m.pos.z,
                yaw = m.faceAngle.y,
            }
            play_sound(SOUND_MENU_CLICK_FILE_SELECT, m.marioObj.header.gfx.cameraToObject)
            show_banner("CHECKPOINT GUARDADO", 50)
        else
            show_banner("SOLO PUEDES GUARDAR EN SUELO FIRME", 50)
        end
    elseif (pressed & U_JPAD) ~= 0 then
        if gLocalCheckpoint ~= nil then
            race_teleport_to_checkpoint(m)
            play_sound(SOUND_MENU_REVERSE_PAUSE, m.marioObj.header.gfx.cameraToObject)
            show_banner("VOLVISTE AL CHECKPOINT", 45)
        else
            show_banner("NO TIENES CHECKPOINT (USA D-PAD IZQ)", 55)
        end
    elseif (pressed & D_JPAD) ~= 0 then
        race_teleport_to_spawn(m)
        play_sound(SOUND_MENU_REVERSE_PAUSE, m.marioObj.header.gfx.cameraToObject)
        show_banner("REINICIO AL PUNTO DE PARTIDA", 45)
    end
end

local function on_mario_update(m)
    if m.playerIndex ~= 0 then return end
    if gNetworkPlayers[0].currLevelNum ~= LEVEL_INF_ARENA then return end

    if gGlobalSyncTable.state == STATE_COUNTDOWN then
        race_teleport_to_spawn(m)
        return
    end

    if gGlobalSyncTable.state == STATE_RESULTS then
        m.vel.x = 0
        m.vel.z = 0
        m.forwardVel = 0
        return
    end

    -- Estrella de 100 Monedas: sale por encima de Mario (+310u) para saltar a agarrarla
    if m.numCoins >= 100 and not gSpawned100Star and not gPlayerSyncTable[0].got100Star then
        gSpawned100Star = true
        play_sound(SOUND_GENERAL_STAR_APPEARS, m.marioObj.header.gfx.cameraToObject)
        show_banner("100 MONEDAS! SALTA POR LA ESTRELLA ARRIBA DE TI", 95)
        local targetY = m.pos.y + 310
        spawn_non_sync_object(id_bhvInfBonusStar, E_MODEL_STAR, m.pos.x, targetY - 160, m.pos.z, function(o)
            o.oHomeX = m.pos.x
            o.oHomeY = targetY
            o.oHomeZ = m.pos.z
        end)
    end

    if m.pos.y < gKillPlaneY or m.health <= 0x100 then
        play_sound(SOUND_MARIO_WAAAOOOW, m.marioObj.header.gfx.cameraToObject)
        race_teleport_to_checkpoint(m)
    end
end

local function on_death(m)
    if m.playerIndex == 0 and gNetworkPlayers[0].currLevelNum == LEVEL_INF_ARENA then
        race_teleport_to_checkpoint(m)
        return false
    end
    return true
end

-- ============================================================
-- COMANDOS DE CHAT Y MENU DEL MOD
-- ============================================================
local function on_cmd_seed(msg)
    if not network_is_server() then
        djui_chat_message_create("\\#FF6666\\Solo el host puede cambiar la semilla.")
        return true
    end
    local parsed = parse_seed_input(msg)
    if not parsed then
        djui_chat_message_create("Uso: /seed <numero o texto>  (Semilla actual: " .. tostring(gGlobalSyncTable.seed) .. ")")
        return true
    end
    djui_chat_message_create("\\#66CCFF\\Iniciando nueva ronda con semilla: " .. tostring(parsed))
    race_start_new_round(parsed)
    return true
end

local function on_cmd_next(_)
    if not network_is_server() then
        djui_chat_message_create("\\#FF6666\\Solo el host puede saltar de ronda.")
        return true
    end
    race_start_new_round(nil)
    djui_chat_message_create("\\#66CCFF\\Generando nueva semilla aleatoria...")
    return true
end

local function on_cmd_enemies(msg)
    if not network_is_server() then
        djui_chat_message_create("Enemigos actuales: " .. (gGlobalSyncTable.enemiesEnabled and "ACTIVADOS" or "DESACTIVADOS"))
        return true
    end
    local arg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if arg == "on" or arg == "1" or arg == "si" then
        gGlobalSyncTable.enemiesEnabled = true
    elseif arg == "off" or arg == "0" or arg == "no" then
        gGlobalSyncTable.enemiesEnabled = false
    else
        gGlobalSyncTable.enemiesEnabled = not gGlobalSyncTable.enemiesEnabled
    end
    local label = gGlobalSyncTable.enemiesEnabled and "\\#55FF55\\ACTIVADOS" or "\\#FF6666\\DESACTIVADOS"
    djui_chat_message_create("Enemigos y peligros vanilla: " .. label .. "\\#FFFFFF\\ (aplicara en la siguiente ronda o usa /next).")
    return true
end

local function on_cmd_resetscores(_)
    if not network_is_server() then
        djui_chat_message_create("\\#FF6666\\Solo el host puede reiniciar el marcador.")
        return true
    end
    gGlobalSyncTable.scoreResetId = (gGlobalSyncTable.scoreResetId or 0) + 1
    return true
end

hook_event(HOOK_UPDATE, on_update)
hook_event(HOOK_ON_LEVEL_INIT, on_level_init)
hook_event(HOOK_BEFORE_MARIO_UPDATE, on_before_mario_update)
hook_event(HOOK_MARIO_UPDATE, on_mario_update)
hook_event(HOOK_ON_DEATH, on_death)
hook_event(HOOK_ON_PACKET_RECEIVE, on_packet_receive)

hook_chat_command("seed", "<semilla> - Inicia una carrera con semilla manual (Host)", on_cmd_seed)
hook_chat_command("next", "- Genera una nueva semilla aleatoria (Host)", on_cmd_next)
hook_chat_command("enemies", "[on|off] - Activa/desactiva enemigos vanilla (Host)", on_cmd_enemies)
hook_chat_command("resetscores", "- Reinicia el contador de estrellas de todos (Host)", on_cmd_resetscores)

if network_is_server() then
    hook_mod_menu_checkbox("Enemigos y Peligros", true, function(_, val)
        gGlobalSyncTable.enemiesEnabled = val
        djui_chat_message_create("Enemigos vanilla: " .. (val and "\\#55FF55\\ACTIVADOS" or "\\#FF6666\\DESACTIVADOS") .. "\\#FFFFFF\\ (siguiente ronda).")
    end)

    hook_mod_menu_inputbox("Semilla Manual", "", 16, function(_, val)
        local parsed = parse_seed_input(val)
        if parsed then
            race_start_new_round(parsed)
        end
    end)

    hook_mod_menu_button("Nueva Semilla Aleatoria", function()
        race_start_new_round(nil)
    end)

    hook_mod_menu_button("Reiniciar Estrellas", function()
        gGlobalSyncTable.scoreResetId = (gGlobalSyncTable.scoreResetId or 0) + 1
    end)
end
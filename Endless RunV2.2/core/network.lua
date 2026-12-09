-- core/network.lua
-- Propagacion de Host_ID, estado Hub/Semilla y sincronizacion exclusiva de estado mutable.
-- Regla arquitectonica: 0 slots de red para geometria estatica (generacion local determinista).

local M = {}

M.PKT_COIN            = 1
M.PKT_STAR_EVENT      = 2
M.PKT_SYNC_REQ        = 3
M.PKT_SYNC_COINS      = 4
M.PKT_RED_COIN        = 5
M.PKT_SECRET          = 6
M.PKT_ARCHETYPE_EVENT = 7
M.PKT_NPC_EVENT       = 8
M.PKT_SYNC_SPECIALS   = 9

local PRNGMod = nil
local Storage = nil
local handlers = {}

function M.init(prngModule, storageModule)
    PRNGMod = prngModule
    Storage = storageModule

    if network_is_server() then
        local initTime = (get_time and math.floor(get_time())) or 1337
        gGlobalSyncTable.seed            = PRNGMod.parse_seed_input(tostring(initTime + 42069))
        gGlobalSyncTable.hostId          = Storage.get_player_id()
        gGlobalSyncTable.roundId         = 1
        gGlobalSyncTable.worldTick       = 0
        gGlobalSyncTable.inHub           = true
        gGlobalSyncTable.biomeOverride   = ""
        gGlobalSyncTable.topoOverride    = ""
        gGlobalSyncTable.starOverride    = 0
        gGlobalSyncTable.surfaceOverride = ""
        gGlobalSyncTable.waterOverride   = ""
        gGlobalSyncTable.archOverride    = "" -- Debug: wing | metal | vanish | cannon | timed | boss | auto
        gGlobalSyncTable.forceCabin      = false
        gGlobalSyncTable.forceNpcRole    = ""
        gGlobalSyncTable.enemiesEnabled  = true
        gGlobalSyncTable.debugMode       = true
        gGlobalSyncTable.gachaEnabled    = false
        gGlobalSyncTable.timerActive     = false
        gGlobalSyncTable.timerLimit      = 0
        gGlobalSyncTable.timerTicks      = 0
    end

    hook_event(HOOK_ON_PACKET_RECEIVE, function(data)
        if not data or not data.t then return end
        local fn = handlers[data.t]
        if fn then
            fn(data)
        end
    end)
end

function M.on_packet(pktType, fn)
    handlers[pktType] = fn
end

function M.is_in_hub()
    return gGlobalSyncTable.inHub == true
end

function M.get_active_host_id()
    local hid = tonumber(gGlobalSyncTable.hostId)
    if hid and hid > 0 then
        return math.floor(hid)
    end
    return Storage.get_player_id()
end

function M.set_host_id_override(newHostId)
    if not network_is_server() then return false end
    local val = math.floor(tonumber(newHostId) or Storage.get_player_id())
    if val <= 0 then val = Storage.get_player_id() end
    gGlobalSyncTable.hostId  = val
    gGlobalSyncTable.roundId = (gGlobalSyncTable.roundId or 0) + 1
    return true
end

function M.broadcast_coin_collected(cid)
    network_send(true, {
        t     = M.PKT_COIN,
        round = gGlobalSyncTable.roundId or 1,
        cid   = cid,
    })
end

function M.broadcast_red_coin(rid)
    network_send(true, {
        t     = M.PKT_RED_COIN,
        round = gGlobalSyncTable.roundId or 1,
        rid   = rid,
    })
end

function M.broadcast_secret(sid)
    network_send(true, {
        t     = M.PKT_SECRET,
        round = gGlobalSyncTable.roundId or 1,
        sid   = sid,
    })
end

function M.broadcast_star_event(starId, label)
    network_send(true, {
        t      = M.PKT_STAR_EVENT,
        round  = gGlobalSyncTable.roundId or 1,
        gidx   = network_global_index_from_local(0),
        starId = starId,
        label  = label or "Estrella",
    })
end

-- Sincroniza eventos mutables: "timed_switch", "boss_start", "boss_defeat"
function M.broadcast_archetype_event(kind, id, val)
    network_send(true, {
        t     = M.PKT_ARCHETYPE_EVENT,
        round = gGlobalSyncTable.roundId or 1,
        gidx  = network_global_index_from_local(0),
        kind  = kind or "",
        id    = id or 0,
        val   = val or 0,
    })
end

function M.broadcast_npc_event(npcId, kind)
    network_send(true, {
        t     = M.PKT_NPC_EVENT,
        round = gGlobalSyncTable.roundId or 1,
        gidx  = network_global_index_from_local(0),
        npcId = npcId or 0,
        kind  = kind or "",
    })
end

function M.request_late_join_sync()
    if network_is_server() then return end
    network_send(true, {
        t    = M.PKT_SYNC_REQ,
        gidx = network_global_index_from_local(0),
    })
end

local function pack_id_map(map)
    local ids = {}
    if not map then return "" end
    for id, taken in pairs(map) do
        if taken then
            table.insert(ids, tostring(id))
        end
    end
    return table.concat(ids, ",")
end

function M.send_coin_mask_to(targetLocalIdx, coinMap)
    if not network_is_server() or targetLocalIdx <= 0 then return end
    local ids = {}
    for cid, taken in pairs(coinMap) do
        if taken then
            table.insert(ids, tostring(cid))
        end
    end
    if #ids == 0 then return end

    local chunk = {}
    for i = 1, #ids do
        table.insert(chunk, ids[i])
        if #chunk >= 48 or i == #ids then
            network_send_to(targetLocalIdx, true, {
                t       = M.PKT_SYNC_COINS,
                round   = gGlobalSyncTable.roundId or 1,
                maskStr = table.concat(chunk, ","),
            })
            chunk = {}
        end
    end
end

function M.send_special_state_to(targetLocalIdx, redMap, secretMap)
    if not network_is_server() or targetLocalIdx <= 0 then return end
    local redStr = pack_id_map(redMap)
    local secStr = pack_id_map(secretMap)
    if redStr == "" and secStr == "" then return end

    network_send_to(targetLocalIdx, true, {
        t      = M.PKT_SYNC_SPECIALS,
        round  = gGlobalSyncTable.roundId or 1,
        redStr = redStr,
        secStr = secStr,
    })
end

return M
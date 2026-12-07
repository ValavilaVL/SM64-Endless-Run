-- core/network.lua
-- Propagacion de Host_ID, configuracion de sala y sincronizacion exclusiva de estado mutable.
-- Regla arquitectonica: 0 slots de red para geometria estatica (generacion local determinista).

local M = {}

M.PKT_COIN       = 1
M.PKT_STAR_EVENT = 2
M.PKT_SYNC_REQ   = 3
M.PKT_SYNC_COINS = 4

local PRNGMod = nil
local Storage = nil
local handlers = {}

function M.init(prngModule, storageModule)
    PRNGMod = prngModule
    Storage = storageModule

    if network_is_server() then
        local initTime = (get_time and math.floor(get_time())) or 1337
        gGlobalSyncTable.seed           = PRNGMod.parse_seed_input(tostring(initTime + 42069))
        gGlobalSyncTable.hostId         = Storage.get_player_id()
        gGlobalSyncTable.roundId        = 1
        gGlobalSyncTable.worldTick      = 0
        gGlobalSyncTable.biomeOverride  = ""
        gGlobalSyncTable.topoOverride   = ""
        gGlobalSyncTable.enemiesEnabled = true
        gGlobalSyncTable.debugMode      = true
        gGlobalSyncTable.gachaEnabled   = false
        gGlobalSyncTable.timerActive    = false
        gGlobalSyncTable.timerLimit     = 0
        gGlobalSyncTable.timerTicks     = 0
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
    gGlobalSyncTable.hostId = val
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

function M.broadcast_star_event(starId, label)
    network_send(true, {
        t      = M.PKT_STAR_EVENT,
        round  = gGlobalSyncTable.roundId or 1,
        gidx   = network_global_index_from_local(0),
        starId = starId,
        label  = label or "Estrella",
    })
end

function M.request_late_join_sync()
    if network_is_server() then return end
    network_send(true, {
        t    = M.PKT_SYNC_REQ,
        gidx = network_global_index_from_local(0),
    })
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

    -- Enviar en lotes pequenos para respetar el limite de tamano de paquete en Coop DX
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

return M
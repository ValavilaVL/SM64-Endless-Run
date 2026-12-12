-- core/storage.lua
-- Persistencia local en mod_storage (Fase 3):
-- Player_ID permanente, Diario completo con opacidad progresiva (targetStars, topology, revealed),
-- bitmask de estrellas (3-15), Sellos Maestros, Tickets, drops del 1% y pity de Gacha.

local M = {}

local PRNGMod = nil
local playerId = 1
local totalStarsCache = 0
local ticketsCache = 0
local gachaPityCache = 0
local journalCache = {} -- [seed] = { biome, starMask, mastery, dropClaimed, targetStars, topology, revealed }
local journalOrder = {} -- orden cronologico de descubrimiento

local PAGE_SIZE = 16

local function safe_load(key)
    if not mod_storage_load then return nil end
    local val = mod_storage_load(key)
    if val == "" then return nil end
    return val
end

local function safe_save(key, val)
    if not mod_storage_save then return false end
    return mod_storage_save(key, tostring(val))
end

local function count_bits(mask)
    local n = math.floor(tonumber(mask) or 0)
    local c = 0
    while n > 0 do
        c = c + (n & 1)
        n = n >> 1
    end
    return c
end

local function sanitize_token(val, fallback)
    local s = tostring(val or fallback or ""):gsub("[^%w_%-]", "")
    if s == "" then return fallback or "" end
    return s
end

-- Retrocompatible: soporta formato v1.8 (4 campos) y Fase 3 (7 campos)
local function parse_seed_record(raw)
    if not raw then return nil end
    local parts = {}
    for token in (tostring(raw) .. ","):gmatch("([^,]*),") do
        table.insert(parts, token)
    end
    if #parts < 4 or parts[1] == "" then return nil end

    local mastery = (tonumber(parts[3]) or 0) == 1
    local revealed = mastery or ((tonumber(parts[7]) or 0) == 1)

    return {
        biome       = parts[1],
        starMask    = tonumber(parts[2]) or 0,
        mastery     = mastery,
        dropClaimed = (tonumber(parts[4]) or 0) == 1,
        targetStars = math.floor(tonumber(parts[5]) or 0),
        topology    = parts[6] or "",
        revealed    = revealed,
    }
end

local function serialize_seed_record(rec)
    local biomeClean = sanitize_token(rec.biome, "desconocido")
    local topoClean  = sanitize_token(rec.topology, "")
    return string.format(
        "%s,%d,%d,%d,%d,%s,%d",
        biomeClean,
        math.floor(rec.starMask or 0),
        rec.mastery and 1 or 0,
        rec.dropClaimed and 1 or 0,
        math.floor(rec.targetStars or 0),
        topoClean,
        (rec.revealed or rec.mastery) and 1 or 0
    )
end

local function save_journal_index()
    local total = #journalOrder
    local pages = math.ceil(total / PAGE_SIZE)
    safe_save("er_j_pages", pages)
    for p = 1, pages do
        local startIdx = (p - 1) * PAGE_SIZE + 1
        local endIdx = math.min(total, p * PAGE_SIZE)
        local slice = {}
        for i = startIdx, endIdx do
            table.insert(slice, tostring(journalOrder[i]))
        end
        safe_save("er_j_p" .. tostring(p), table.concat(slice, ","))
    end
end

local function recalc_total_stars()
    local sum = 0
    for _, rec in pairs(journalCache) do
        sum = sum + count_bits(rec.starMask)
        if rec.mastery then
            sum = sum + 1
        end
    end
    totalStarsCache = sum
    safe_save("er_total_stars", totalStarsCache)
end

local function load_all()
    -- 1) Player_ID unico y permanente
    local savedPid = tonumber(safe_load("er_player_id"))
    if savedPid and savedPid > 0 then
        playerId = math.floor(savedPid)
    else
        local t = (get_time and math.floor(get_time())) or 1337
        local name = (gNetworkPlayers and gNetworkPlayers[0] and gNetworkPlayers[0].name) or "Player"
        local h = PRNGMod.hash_string(name .. "_" .. tostring(t) .. "_ER_PID") % 2147483647
        if h <= 0 then h = 0x13572468 end
        playerId = h
        safe_save("er_player_id", playerId)
    end

    ticketsCache   = math.floor(tonumber(safe_load("er_tickets")) or 0)
    gachaPityCache = math.floor(tonumber(safe_load("er_gacha_pity")) or 0)

    -- 2) Cargar diario paginado
    journalCache = {}
    journalOrder = {}
    local pages = math.floor(tonumber(safe_load("er_j_pages")) or 0)
    for p = 1, pages do
        local pageStr = safe_load("er_j_p" .. tostring(p))
        if pageStr then
            for seedStr in pageStr:gmatch("%d+") do
                local seedNum = tonumber(seedStr)
                if seedNum and not journalCache[seedNum] then
                    local rec = parse_seed_record(safe_load("er_s_" .. tostring(seedNum)))
                    if rec then
                        journalCache[seedNum] = rec
                        table.insert(journalOrder, seedNum)
                    end
                end
            end
        end
    end

    recalc_total_stars()
end

function M.init(prngModule)
    PRNGMod = prngModule
    load_all()
end

function M.get_player_id()
    return playerId
end

function M.get_total_stars()
    return totalStarsCache
end

function M.get_tickets()
    return ticketsCache
end

function M.add_tickets(delta)
    ticketsCache = math.max(0, ticketsCache + math.floor(delta or 0))
    safe_save("er_tickets", ticketsCache)
    return ticketsCache
end

function M.get_gacha_pity()
    return gachaPityCache
end

function M.set_gacha_pity(val)
    gachaPityCache = math.max(0, math.floor(val or 0))
    safe_save("er_gacha_pity", gachaPityCache)
end

function M.ensure_seed_entry(seed, biomeId, targetStars, topology)
    local s = math.floor(tonumber(seed) or 1)
    local rec = journalCache[s]
    local tStars = math.floor(tonumber(targetStars) or 0)
    local topoStr = (topology and topology ~= "") and sanitize_token(topology, "") or nil

    if not rec then
        rec = {
            biome       = sanitize_token(biomeId, "pradera"),
            starMask    = 0,
            mastery     = false,
            dropClaimed = false,
            targetStars = tStars,
            topology    = topoStr or "",
            revealed    = false,
        }
        journalCache[s] = rec
        table.insert(journalOrder, s)
        safe_save("er_s_" .. tostring(s), serialize_seed_record(rec))
        save_journal_index()
    else
        local dirty = false
        if biomeId and rec.biome ~= biomeId then
            rec.biome = sanitize_token(biomeId, rec.biome)
            dirty = true
        end
        if tStars > 0 and rec.targetStars ~= tStars then
            rec.targetStars = tStars
            dirty = true
        end
        if topoStr and rec.topology ~= topoStr then
            rec.topology = topoStr
            dirty = true
        end
        if dirty then
            safe_save("er_s_" .. tostring(s), serialize_seed_record(rec))
        end
    end
    return rec
end

function M.update_seed_meta(seed, biomeId, targetStars, topology)
    return M.ensure_seed_entry(seed, biomeId, targetStars, topology)
end

function M.mark_seed_revealed(seed)
    local s = math.floor(tonumber(seed) or 1)
    local rec = journalCache[s]
    if not rec then return false end
    if rec.revealed then return false end
    rec.revealed = true
    safe_save("er_s_" .. tostring(s), serialize_seed_record(rec))
    return true
end

function M.is_seed_revealed(seed)
    local rec = journalCache[math.floor(tonumber(seed) or 1)]
    return rec ~= nil and (rec.revealed == true or rec.mastery == true)
end

function M.get_seed_entry(seed)
    return journalCache[math.floor(tonumber(seed) or 1)]
end

function M.has_star(seed, starId)
    local rec = journalCache[math.floor(tonumber(seed) or 1)]
    if not rec then return false end
    local bit = 1 << (math.floor(starId) - 1)
    return (rec.starMask & bit) ~= 0
end

function M.get_seed_star_count(seed)
    local rec = journalCache[math.floor(tonumber(seed) or 1)]
    if not rec then return 0 end
    return count_bits(rec.starMask)
end

function M.record_star(seed, biomeId, starId, targetStars, topology)
    local s = math.floor(tonumber(seed) or 1)
    local rec = M.ensure_seed_entry(s, biomeId, targetStars, topology)
    local bit = 1 << (math.floor(starId) - 1)
    if (rec.starMask & bit) ~= 0 then
        return false
    end
    rec.starMask = rec.starMask | bit
    safe_save("er_s_" .. tostring(s), serialize_seed_record(rec))
    recalc_total_stars()
    return true
end

function M.set_mastery(seed, biomeId, targetStars, topology)
    local s = math.floor(tonumber(seed) or 1)
    local rec = M.ensure_seed_entry(s, biomeId, targetStars, topology)
    if rec.mastery then return false end
    rec.mastery  = true
    rec.revealed = true
    safe_save("er_s_" .. tostring(s), serialize_seed_record(rec))
    recalc_total_stars()
    return true
end

function M.is_drop_claimed(seed)
    local rec = journalCache[math.floor(tonumber(seed) or 1)]
    return rec ~= nil and rec.dropClaimed == true
end

function M.claim_ticket_drop(seed, biomeId)
    local s = math.floor(tonumber(seed) or 1)
    local rec = M.ensure_seed_entry(s, biomeId)
    if rec.dropClaimed then return false end
    rec.dropClaimed = true
    safe_save("er_s_" .. tostring(s), serialize_seed_record(rec))
    M.add_tickets(1)
    return true
end

-- Regla Estricta de 0 vidas (lista para Fase 4): borra estrellas si no tiene Sello Maestro
function M.wipe_unsealed_seed(seed)
    local s = math.floor(tonumber(seed) or 1)
    local rec = journalCache[s]
    if not rec or rec.mastery then
        return false
    end
    rec.starMask = 0
    safe_save("er_s_" .. tostring(s), serialize_seed_record(rec))
    recalc_total_stars()
    return true
end

function M.has_mastery(seed)
    local rec = journalCache[math.floor(tonumber(seed) or 1)]
    return rec ~= nil and rec.mastery == true
end

-- Limpia el progreso guardado de una semilla especifica (comando debug /resetseed)
function M.clear_seed_progress(seed)
    local s = math.floor(tonumber(seed) or 1)
    local rec = journalCache[s]
    if not rec then return false end
    rec.starMask = 0
    rec.mastery = false
    rec.dropClaimed = false
    rec.revealed = false
    safe_save("er_s_" .. tostring(s), serialize_seed_record(rec))
    recalc_total_stars()
    return true
end

function M.get_seed_summary(seed)
    local s = math.floor(tonumber(seed) or 1)
    local rec = journalCache[s]
    if not rec then return nil end
    local got = count_bits(rec.starMask)
    local total = rec.targetStars or 0
    local missing = (total > 0) and math.max(0, total - got) or -1
    return {
        seed        = s,
        biome       = rec.biome or "desconocido",
        topology    = rec.topology or "",
        starsGot    = got,
        targetStars = total,
        missing     = missing,
        mastery     = rec.mastery == true,
        revealed    = (rec.revealed == true or rec.mastery == true),
        dropClaimed = rec.dropClaimed == true,
    }
end

-- Lista filtrada para la interfaz del Diario (mas recientes primero)
-- filter: "all" | "incomplete" | "sealed"
function M.get_journal_entries(filter)
    local mode = filter or "all"
    local out = {}
    for i = #journalOrder, 1, -1 do
        local s = journalOrder[i]
        local sum = M.get_seed_summary(s)
        if sum then
            local ok = (mode == "all")
                or (mode == "sealed" and sum.mastery)
                or (mode == "incomplete" and not sum.mastery)
            if ok then
                table.insert(out, sum)
            end
        end
    end
    return out
end

function M.get_journal_stats()
    local totalSeeds, sealedSeeds = 0, 0
    for _, rec in pairs(journalCache) do
        totalSeeds = totalSeeds + 1
        if rec.mastery then
            sealedSeeds = sealedSeeds + 1
        end
    end
    return {
        totalSeeds      = totalSeeds,
        sealedSeeds     = sealedSeeds,
        incompleteSeeds = math.max(0, totalSeeds - sealedSeeds),
        totalStars      = totalStarsCache,
    }
end

function M.get_journal_count()
    return #journalOrder
end

return M
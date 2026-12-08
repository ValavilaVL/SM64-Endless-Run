-- core/prng.lua
-- PRNG determinista de Doble Semilla (Level_Seed + Host_ID) con 4 streams aislados:
-- geo_rng (Level_Seed), obj_rng (Level_Seed), anomaly_rng (Hash), drop_rng (Hash).

local M = {}

local PRNG = {}
PRNG.__index = PRNG
M.PRNG = PRNG

-- Salts fijos por stream para aislar completamente el determinismo
local SALT_GEO     = 0x1B873593
local SALT_OBJ     = 0x85EBCA6B
local SALT_ANOMALY = 0xC2B2AE35
local SALT_DROP    = 0x27D4EB2F
local SALT_DUAL    = 0x9E3779B9

function M.wrap_s16(x)
    x = math.floor(x) % 65536
    if x >= 32768 then
        x = x - 65536
    end
    return x
end

function M.clamp_val(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

-- Mezclador Murmur3 fmix32: evita correlaciones en semillas consecutivas (1, 2, 3...)
function M.mix32(h)
    h = (math.floor(tonumber(h) or 0)) & 0xFFFFFFFF
    h = (h ~ (h >> 16)) & 0xFFFFFFFF
    h = (h * 0x85EBCA6B) & 0xFFFFFFFF
    h = (h ~ (h >> 13)) & 0xFFFFFFFF
    h = (h * 0xC2B2AE35) & 0xFFFFFFFF
    h = (h ~ (h >> 16)) & 0xFFFFFFFF
    if h == 0 then h = 0x6D2B79F5 end
    return h
end

function M.hash_string(str)
    local s = tostring(str or "")
    local hash = 2166136261
    for i = 1, #s do
        hash = (hash ~ s:byte(i)) & 0xFFFFFFFF
        hash = (hash * 16777619) & 0xFFFFFFFF
    end
    return M.mix32(hash)
end

-- Combina deterministamente dos enteros de 32 bits (ej. Level_Seed + Host_ID)
function M.hash_pair(a, b)
    local ha = M.mix32((tonumber(a) or 1) ~ SALT_DUAL)
    local hb = M.mix32((tonumber(b) or 1) * 0x45D9F3B)
    return M.mix32(ha ~ ((hb << 11) & 0xFFFFFFFF) ~ (hb >> 21))
end

function M.parse_seed_input(input)
    if input == nil then return nil end
    local trimmed = tostring(input):match("^%s*(.-)%s*$")
    if trimmed == "" then return nil end

    local asNum = tonumber(trimmed)
    if asNum ~= nil then
        local n = math.floor(math.abs(asNum)) % 2147483647
        if n == 0 then n = 1 end
        return n
    end

    local hash = M.hash_string(trimmed) % 2147483647
    if hash == 0 then hash = 1 end
    return hash
end

function M.format_hex_id(id)
    return string.format("%08X", (math.floor(tonumber(id) or 0)) & 0x7FFFFFFF)
end

function PRNG.new(seed)
    local s = M.mix32(seed or 1)
    return setmetatable({ state = s }, PRNG)
end

function PRNG:next_u32()
    local x = self.state
    x = (x ~ (x << 13)) & 0xFFFFFFFF
    x = (x ~ (x >> 17)) & 0xFFFFFFFF
    x = (x ~ (x << 5)) & 0xFFFFFFFF
    self.state = x
    return x
end

function PRNG:float()
    return self:next_u32() / 4294967296.0
end

function PRNG:range(minVal, maxVal)
    return minVal + self:float() * (maxVal - minVal)
end

function PRNG:int(minVal, maxVal)
    if maxVal <= minVal then return minVal end
    return minVal + (self:next_u32() % (maxVal - minVal + 1))
end

function PRNG:chance(prob)
    return self:float() < prob
end

function PRNG:pick(list)
    if not list or #list == 0 then return nil end
    return list[self:int(1, #list)]
end

-- Crea los 4 streams aislados exigidos por el GDD (Seccion 3.3)
function M.create_seed_streams(levelSeed, hostId)
    local ls = math.floor(tonumber(levelSeed) or 1)
    local hid = math.floor(tonumber(hostId) or 1)
    local composite = M.hash_pair(ls, hid)

    return {
        levelSeed     = ls,
        hostId        = hid,
        compositeHash = composite,
        geo_rng       = PRNG.new(M.hash_pair(ls, SALT_GEO)),
        obj_rng       = PRNG.new(M.hash_pair(ls, SALT_OBJ)),
        anomaly_rng   = PRNG.new(M.hash_pair(composite, SALT_ANOMALY)),
        drop_rng      = PRNG.new(M.hash_pair(composite, SALT_DROP)),
    }
end

return M
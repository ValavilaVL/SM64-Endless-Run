-- PRNG determinista Xorshift32 + utilidades matematicas

PRNG = {}
PRNG.__index = PRNG

function wrap_s16(x)
    x = math.floor(x) % 65536
    if x >= 32768 then
        x = x - 65536
    end
    return x
end

function clamp_val(v, lo, hi)
    if v < lo then return lo end
    if v > hi then return hi end
    return v
end

function parse_seed_input(input)
    if input == nil then return nil end
    local trimmed = tostring(input):match("^%s*(.-)%s*$")
    if trimmed == "" then return nil end

    local asNum = tonumber(trimmed)
    if asNum ~= nil then
        local n = math.floor(math.abs(asNum)) % 2147483647
        if n == 0 then n = 1 end
        return n
    end

    local hash = 2166136261
    for i = 1, #trimmed do
        hash = (hash ~ trimmed:byte(i)) & 0xFFFFFFFF
        hash = (hash * 16777619) & 0xFFFFFFFF
    end
    hash = math.floor(hash) % 2147483647
    if hash == 0 then hash = 1 end
    return hash
end

function PRNG.new(seed)
    local raw = math.floor(math.abs(tonumber(seed) or 1)) % 4294967295
    local s = raw & 0xFFFFFFFF
    if s == 0 then
        s = 0x6D2B79F5
    end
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
    return list[self:int(1, #list)]
end
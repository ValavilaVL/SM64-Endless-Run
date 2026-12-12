-- world/biomes.lua
-- 7 perfiles base representativos (1 por topologia) con material visual, superficie fisica,
-- agua dinamica, props vanilla, tema Lua de Estrella Maestra y afinidades de arquetipos (Fase 3).

local M = {}

local DEFAULT_MASTER_THEME = {
    name         = "Estrella Maestra Dorada",
    rgb          = { 255, 225, 95 },
    hex          = "#FFE15F",
    orbitEffect  = "sparkles",
    trailEffect  = "sparkles",
    orbitCount   = 3,
    orbitRadius  = 82,
    spinSpeed    = 0x0D00,
    pulseBase    = 1.48,
    pulseAmp     = 0.14,
}

M.LIST = {
    {
        id = "pradera", tag = "PRADERA", region = "superficie", weight = 16,
        topologies = { "terreno" },
        material = 0, surface = "default", grounded = true,
        waterLevel = nil, waterStyle = 0,
        props = { "tree_bubbly", "sign", "crate_small" },
        archetypeBias = { cap = "wing", boss = "king_bobomb", allowCannon = true, allowCabin = true },
        masterTheme = {
            name        = "Estrella Maestra Esmeralda",
            rgb         = { 115, 255, 145 },
            hex         = "#73FF91",
            orbitEffect = "sparkles",
            trailEffect = "sparkles",
            orbitCount  = 3,
            orbitRadius = 85,
            spinSpeed   = 0x0C80,
            pulseBase   = 1.48,
            pulseAmp    = 0.14,
        },
    },
    {
        id = "fortaleza", tag = "FORTALEZA TERRESTRE", region = "estructuras", weight = 15,
        topologies = { "fortaleza" },
        material = 1, surface = "default", grounded = true,
        waterLevel = nil, waterStyle = 0,
        props = { "crate", "metal_box", "flame_red" },
        archetypeBias = { cap = "vanish", boss = "whomp_king", allowCannon = true, allowCabin = true },
        masterTheme = {
            name        = "Estrella Maestra Carmesi",
            rgb         = { 255, 110, 85 },
            hex         = "#FF6E55",
            orbitEffect = "flame_red",
            trailEffect = "sparkles",
            orbitCount  = 3,
            orbitRadius = 90,
            spinSpeed   = 0x0D80,
            pulseBase   = 1.52,
            pulseAmp    = 0.16,
        },
    },
    {
        id = "paramo", tag = "PARAMO FLOTANTE", region = "cielo", weight = 15,
        topologies = { "islas" },
        material = 0, surface = "default", grounded = false,
        waterLevel = nil, waterStyle = 0,
        props = { "tree_bubbly", "crate_small", "heart" },
        archetypeBias = { cap = "wing", boss = "king_bobomb", allowCannon = true, allowCabin = true },
        masterTheme = {
            name        = "Estrella Maestra Celeste",
            rgb         = { 125, 215, 255 },
            hex         = "#7DD7FF",
            orbitEffect = "mist",
            trailEffect = "sparkles",
            orbitCount  = 4,
            orbitRadius = 92,
            spinSpeed   = 0x0E00,
            pulseBase   = 1.50,
            pulseAmp    = 0.15,
        },
    },
    {
        id = "espiral", tag = "ESPIRAL AL CIELO", region = "vertical", weight = 14,
        topologies = { "espiral" },
        material = 1, surface = "default", grounded = false,
        waterLevel = nil, waterStyle = 0,
        props = { "flame_blue", "crate_small", "heart" },
        archetypeBias = { cap = "wing", boss = "big_bully", allowCannon = true, allowCabin = false },
        masterTheme = {
            name        = "Estrella Maestra Astral",
            rgb         = { 155, 170, 255 },
            hex         = "#9BAAFF",
            orbitEffect = "flame_blue",
            trailEffect = "sparkles",
            orbitCount  = 4,
            orbitRadius = 86,
            spinSpeed   = 0x1050,
            pulseBase   = 1.52,
            pulseAmp    = 0.18,
        },
    },
    {
        id = "cuevas", tag = "CUEVAS LABERINTO", region = "subterraneo", weight = 14,
        topologies = { "cuevas" },
        material = 1, surface = "default", grounded = false,
        waterLevel = nil, waterStyle = 3,
        props = { "flame_blue", "crate", "metal_box" },
        archetypeBias = { cap = "vanish", boss = "big_bully", allowCannon = false, allowCabin = true },
        masterTheme = {
            name        = "Estrella Maestra Abisal",
            rgb         = { 195, 130, 255 },
            hex         = "#C382FF",
            orbitEffect = "flame_blue",
            trailEffect = "smoke",
            orbitCount  = 3,
            orbitRadius = 84,
            spinSpeed   = 0x0B80,
            pulseBase   = 1.50,
            pulseAmp    = 0.16,
        },
    },
    {
        id = "playa", tag = "PLAYA COSTERA", region = "acuatica", weight = 13,
        topologies = { "cuenca" },
        material = 3, surface = "default", grounded = true,
        waterLevel = -120, waterStyle = 0,
        props = { "tree_palm", "crate_small", "sign" },
        archetypeBias = { cap = "metal", boss = "whomp_king", allowCannon = true, allowCabin = true },
        masterTheme = {
            name        = "Estrella Maestra Marina",
            rgb         = { 90, 235, 245 },
            hex         = "#5AEBF5",
            orbitEffect = "bubble",
            trailEffect = "sparkles",
            orbitCount  = 4,
            orbitRadius = 88,
            spinSpeed   = 0x0C00,
            pulseBase   = 1.48,
            pulseAmp    = 0.14,
        },
    },
    {
        id = "circuito", tag = "CARRERA A LA META", region = "velocidad", weight = 13,
        topologies = { "circuito" },
        material = 0, surface = "default", grounded = false,
        waterLevel = nil, waterStyle = 0,
        props = { "flame_red", "sign" },
        archetypeBias = { cap = "wing", boss = "big_bully", allowCannon = false, allowCabin = false },
        masterTheme = {
            name        = "Estrella Maestra Solar",
            rgb         = { 255, 195, 70 },
            hex         = "#FFC346",
            orbitEffect = "flame_red",
            trailEffect = "sparkles",
            orbitCount  = 4,
            orbitRadius = 94,
            spinSpeed   = 0x1200,
            pulseBase   = 1.55,
            pulseAmp    = 0.18,
        },
    },
}

M.BY_ID = {}
for _, b in ipairs(M.LIST) do
    M.BY_ID[b.id] = b
end

local ALIASES = {
    ["1"]           = "pradera",
    ["plains"]      = "pradera",
    ["2"]           = "fortaleza",
    ["mesetas"]     = "fortaleza",
    ["canyon"]      = "fortaleza",
    ["3"]           = "paramo",
    ["islas"]       = "paramo",
    ["archipelago"] = "paramo",
    ["4"]           = "espiral",
    ["torre"]       = "espiral",
    ["5"]           = "cuevas",
    ["laberinto"]   = "cuevas",
    ["6"]           = "playa",
    ["cuenca"]      = "playa",
    ["agua"]        = "playa",
    ["7"]           = "circuito",
    ["carrera"]     = "circuito",
    ["pista"]       = "circuito",
}

function M.resolve(input)
    if not input or input == "" then return nil end
    local key = tostring(input):lower():match("^%s*(.-)%s*$")
    if key == "auto" or key == "none" or key == "reset" then
        return nil
    end
    local mapped = ALIASES[key] or key
    return M.BY_ID[mapped]
end

function M.pick(geoRng, overrideId)
    local forced = M.resolve(overrideId)
    if forced then
        return forced
    end

    local totalWeight = 0
    for _, b in ipairs(M.LIST) do
        totalWeight = totalWeight + (b.weight or 10)
    end
    local roll = geoRng:int(1, totalWeight)
    local acc = 0
    for _, b in ipairs(M.LIST) do
        acc = acc + (b.weight or 10)
        if roll <= acc then
            return b
        end
    end
    return M.LIST[1]
end

function M.get_master_theme(biomeOrId)
    local b = type(biomeOrId) == "table" and biomeOrId or M.resolve(biomeOrId)
    if b and b.masterTheme then
        return b.masterTheme
    end
    return DEFAULT_MASTER_THEME
end

function M.list_ids()
    local ids = {}
    for _, b in ipairs(M.LIST) do
        table.insert(ids, b.id)
    end
    return table.concat(ids, ", ")
end

return M
-- world/biomes.lua
-- 7 perfiles base representativos (1 por topologia de Fase 2) con material visual,
-- superficie fisica, agua dinamica y props vanilla, listos para escalar a 23 biomas en Fase 7.

local M = {}

M.LIST = {
    {
        id = "pradera", tag = "PRADERA", region = "superficie", weight = 16,
        topologies = { "terreno" },
        material = 0, surface = "default", grounded = true,
        waterLevel = nil, waterStyle = 0,
        props = { "tree_bubbly", "sign", "crate_small" },
    },
    {
        id = "fortaleza", tag = "FORTALEZA TERRESTRE", region = "estructuras", weight = 15,
        topologies = { "fortaleza" },
        material = 1, surface = "default", grounded = true,
        waterLevel = nil, waterStyle = 0,
        props = { "crate", "metal_box", "flame_red" },
    },
    {
        id = "paramo", tag = "PARAMO FLOTANTE", region = "cielo", weight = 15,
        topologies = { "islas" },
        material = 0, surface = "default", grounded = false,
        waterLevel = nil, waterStyle = 0,
        props = { "tree_bubbly", "crate_small", "heart" },
    },
    {
        id = "espiral", tag = "ESPIRAL AL CIELO", region = "vertical", weight = 14,
        topologies = { "espiral" },
        material = 1, surface = "default", grounded = false,
        waterLevel = nil, waterStyle = 0,
        props = { "flame_blue", "crate_small", "heart" },
    },
    {
        id = "cuevas", tag = "CUEVAS LABERINTO", region = "subterraneo", weight = 14,
        topologies = { "cuevas" },
        material = 1, surface = "default", grounded = false,
        waterLevel = nil, waterStyle = 3,
        props = { "flame_blue", "crate", "metal_box" },
    },
    {
        id = "playa", tag = "PLAYA COSTERA", region = "acuatica", weight = 13,
        topologies = { "cuenca" },
        material = 3, surface = "default", grounded = true,
        waterLevel = -120, waterStyle = 0,
        props = { "tree_palm", "crate_small", "sign" },
    },
    {
        id = "circuito", tag = "CARRERA A LA META", region = "velocidad", weight = 13,
        topologies = { "circuito" },
        material = 0, surface = "default", grounded = false,
        waterLevel = nil, waterStyle = 0,
        props = { "flame_red", "sign" },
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

function M.list_ids()
    local ids = {}
    for _, b in ipairs(M.LIST) do
        table.insert(ids, b.id)
    end
    return table.concat(ids, ", ")
end

return M
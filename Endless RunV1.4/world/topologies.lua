-- world/topologies.lua
-- Los 7 algoritmos espaciales 3D - Bloque 3:
-- Pradera abierta continua borde-con-borde, escala adaptada a scaleTier (3..15 estrellas),
-- aprovechamiento real de inf_arena con guardas de limites y cero torres vacias o inaccesibles.

local PRNGMod   = ER.PRNG
local Setpieces = ER.Setpieces
local wrap_s16  = PRNGMod.wrap_s16
local clamp_val = PRNGMod.clamp_val

local M = {}

local ALIASES = {
    ["1"]           = "terreno",
    ["plains"]      = "terreno",
    ["pradera"]     = "terreno",
    ["open"]        = "terreno",
    ["2"]           = "fortaleza",
    ["grid"]        = "fortaleza",
    ["mesetas"]     = "fortaleza",
    ["canyon"]      = "fortaleza",
    ["3"]           = "islas",
    ["archipelago"] = "islas",
    ["floating"]    = "islas",
    ["4"]           = "espiral",
    ["vertical"]    = "espiral",
    ["torre"]       = "espiral",
    ["spiral"]      = "espiral",
    ["5"]           = "cuevas",
    ["caves"]       = "cuevas",
    ["laberinto"]   = "cuevas",
    ["maze"]        = "cuevas",
    ["6"]           = "cuenca",
    ["agua"]        = "cuenca",
    ["water"]       = "cuenca",
    ["playa"]       = "cuenca",
    ["7"]           = "circuito",
    ["pista"]       = "circuito",
    ["track"]       = "circuito",
    ["carrera"]     = "circuito",
}

M.REGISTRY = {}

function M.resolve(input)
    if not input or input == "" then return nil end
    local key = tostring(input):lower():match("^%s*(.-)%s*$")
    if key == "auto" or key == "none" or key == "reset" then
        return nil
    end
    local mapped = ALIASES[key] or key
    return M.REGISTRY[mapped] and mapped or nil
end

function M.list_ids()
    return "terreno, fortaleza, islas, espiral, cuevas, cuenca, circuito"
end

-- ============================================================
-- 1) PRADERA / TERRENO ABIERTO CONTINUO
--    Malla borde-con-borde de macro-sectores (1350x1350u, sin huecos de vacio)
--    con colinas anchas, montana escalable, valles con puentes y terrazas elevadas.
-- ============================================================
M.REGISTRY.terreno = function(ctx, geoRng)
    local tier    = ctx.scaleTier or 1
    local baseYaw = geoRng:int(-32768, 32767)
    local fx, fz, rx, rz = Setpieces.basis_from_yaw(baseYaw)
    local flip = geoRng:chance(0.5) and 1 or -1

    local CELL    = 1350
    local HALF    = 675
    local BLOCK_S = CELL / 500.0 -- 2.70 exacto -> borde con borde sin huecos ni solapamiento

    local function tile_world(gx, gz)
        return fx * (gz * CELL) + rx * (gx * CELL), fz * (gz * CELL) + rz * (gx * CELL)
    end

    local tiles = {}
    local tileList = {}
    local function tkey(gx, gz) return tostring(gx) .. "," .. tostring(gz) end

    local function add_tile(gx, gz, y, tag)
        local k = tkey(gx, gz)
        if tiles[k] then return tiles[k] end
        local x, z = tile_world(gx, gz)
        if not Setpieces.in_arena_bounds(x, z, 820) then return nil end

        local spawnY = (gx == 0 and gz == 0) and -2 or y
        local thick  = clamp_val(7.0 + (y / 100.0), 5.0, 14.0)
        ctx.spawn_block(x, spawnY, z, BLOCK_S, thick, BLOCK_S, baseYaw)
        local t = { gx = gx, gz = gz, x = x, y = y, z = z, tag = tag or "llano" }
        tiles[k] = t
        table.insert(tileList, t)
        return t
    end

    -- Colina ancha dentro de la losa baja subiendo hasta el borde exacto de la losa alta
    local function add_meadow_slope(lowTile, highTile, width, isMain)
        if not lowTile or not highTile then return end
        local dy = highTile.y - lowTile.y
        if dy <= 10 then return end
        local dgx = highTile.gx - lowTile.gx
        local dgz = highTile.gz - lowTile.gz
        local dirX = fx * dgz + rx * dgx
        local dirZ = fz * dgz + rz * dgx
        local len = math.sqrt(dirX * dirX + dirZ * dirZ)
        if len < 0.1 then return end
        local ux, uz = dirX / len, dirZ / len

        local edgeX = highTile.x - ux * HALF
        local edgeZ = highTile.z - uz * HALF
        local run   = clamp_val(dy * 2.15, 420, 620)
        local footX = edgeX - ux * run
        local footZ = edgeZ - uz * run
        Setpieces.connect_hill(ctx, footX, lowTile.y, footZ, edgeX, highTile.y, edgeZ, width or 820, { overlap = 24 })
        if isMain then
            ctx.add_main_coin_line(footX, lowTile.y + 20, footZ, edgeX + ux * 140, highTile.y + 20, edgeZ + uz * 140, 4, 25)
        end
    end

    -- Rampa lateral corta para subir a terrazas altas sin bloquear el centro de la losa
    local function add_edge_bridge(a, b, yBridge, width)
        if not a or not b then return end
        local mx = (a.x + b.x) * 0.5
        local mz = (a.z + b.z) * 0.5
        local dx, dz = b.x - a.x, b.z - a.z
        local dist = math.sqrt(dx * dx + dz * dz)
        local yaw = atan2s(dz, dx)
        ctx.spawn_block(mx, yBridge, mz, (width or 480) / 500.0, 1.4, (dist - 300) / 500.0, yaw)
    end

    local pattern = geoRng:int(1, 4)
    local minGx = (tier >= 2) and -2 or -1
    local maxGx = (tier >= 2) and  2 or  1
    local minGz = (tier >= 2) and -1 or  0
    local maxGz = (tier == 3) and  3 or  2

    -- 1) Construir relieve continuo de pradera segun arquetipo
    local citAnchor = nil
    local peakTile  = nil

    if pattern == 1 then
        -- Arquetipo A: Pradera de la Gran Montana (estilo Bob-omb Battlefield)
        for gz = minGz, maxGz do
            for gx = minGx, maxGx do
                local y = 0
                local tag = "pradera"
                if gx == flip and gz == 2 then
                    y = 480; tag = "cima"
                elseif (gx == flip and gz == 1) or (gx == 0 and gz == 2) then
                    y = 320; tag = "ladera_alta"
                elseif (gx == 0 and gz == 1) or (gx == flip * 2 and gz == 2) or (gx == flip and gz == 3) then
                    y = 160; tag = "ladera"
                elseif gx == -flip and (gz == 1 or gz == 2) then
                    y = -150; tag = "valle"
                elseif gz == 3 and gx == 0 then
                    y = 320; tag = "meseta"
                end
                add_tile(gx, gz, y, tag)
            end
        end

        -- Ascenso en espiral natural por colinas anchas hasta la cima
        add_meadow_slope(tiles[tkey(0, 0)], tiles[tkey(0, 1)], 880, true)
        add_meadow_slope(tiles[tkey(0, 1)], tiles[tkey(0, 2)], 860, true)
        add_meadow_slope(tiles[tkey(0, 2)], tiles[tkey(flip, 2)], 840, true)
        add_meadow_slope(tiles[tkey(flip, 0)], tiles[tkey(flip, 1)], 780, false)
        add_meadow_slope(tiles[tkey(flip, 1)], tiles[tkey(flip, 2)], 780, false)
        add_meadow_slope(tiles[tkey(-flip, 1)], tiles[tkey(-flip, 0)], 780, false)
        add_meadow_slope(tiles[tkey(-flip, 2)], tiles[tkey(0, 2)], 760, false)
        if tiles[tkey(flip * 2, 2)] then
            add_meadow_slope(tiles[tkey(flip * 2, 1)], tiles[tkey(flip * 2, 2)], 780, false)
            add_meadow_slope(tiles[tkey(flip * 2, 2)], tiles[tkey(flip, 2)], 760, false)
        end
        if tiles[tkey(-flip * 2, 2)] then
            add_meadow_slope(tiles[tkey(-flip, 2)], tiles[tkey(-flip * 2, 2)], 780, false)
        end
        if tiles[tkey(flip, 3)] then
            add_meadow_slope(tiles[tkey(flip, 3)], tiles[tkey(0, 3)], 780, false)
        end

        peakTile  = tiles[tkey(flip, 2)]
        citAnchor = tiles[tkey(0, maxGz)] or tiles[tkey(0, 2)]

    elseif pattern == 2 then
        -- Arquetipo B: Gran Valle Fluvial con dos mesetas enfrentadas y puentes
        for gz = minGz, maxGz do
            for gx = minGx, maxGx do
                local y = 0
                local tag = "pradera"
                if gx == 0 and gz >= 1 and gz <= 2 then
                    y = -160; tag = "cauce"
                elseif math.abs(gx) == 1 and gz >= 1 then
                    y = (gz == 1) and 150 or 300
                    tag = (gx == flip) and "meseta_este" or "meseta_oeste"
                elseif math.abs(gx) == 2 and gz >= 1 then
                    y = (gz == 2) and 460 or 160
                    tag = "risco"
                elseif gx == 0 and gz == 3 then
                    y = 300; tag = "cabecera"
                end
                add_tile(gx, gz, y, tag)
            end
        end

        add_meadow_slope(tiles[tkey(0, 1)], tiles[tkey(0, 0)], 860, false)
        add_meadow_slope(tiles[tkey(flip, 0)], tiles[tkey(flip, 1)], 840, true)
        add_meadow_slope(tiles[tkey(flip, 1)], tiles[tkey(flip, 2)], 840, true)
        add_meadow_slope(tiles[tkey(-flip, 0)], tiles[tkey(-flip, 1)], 840, false)
        add_meadow_slope(tiles[tkey(-flip, 1)], tiles[tkey(-flip, 2)], 840, false)
        add_meadow_slope(tiles[tkey(0, 2)], tiles[tkey(0, 3)], 840, false)
        -- Puente ancho cruzando el valle a altura +300 (deja zona exploratoria bajo el puente)
        add_edge_bridge(tiles[tkey(-flip, 2)], tiles[tkey(flip, 2)], 300, 520)
        if tiles[tkey(flip * 2, 2)] then
            add_meadow_slope(tiles[tkey(flip, 2)], tiles[tkey(flip * 2, 2)], 760, false)
        end
        if tiles[tkey(-flip * 2, 2)] then
            add_meadow_slope(tiles[tkey(-flip, 2)], tiles[tkey(-flip * 2, 2)], 760, false)
        end

        peakTile  = tiles[tkey(flip * 2, 2)] or tiles[tkey(flip, 2)]
        citAnchor = tiles[tkey(0, maxGz)] or tiles[tkey(flip, 2)]

    elseif pattern == 3 then
        -- Arquetipo C: Anfiteatro de Colinas rodeando una cuenca central verde
        for gz = minGz, maxGz do
            for gx = minGx, maxGx do
                local distM = math.max(math.abs(gx), math.abs(gz - 1))
                local y = 0
                local tag = "pradera"
                if gx == 0 and gz == 1 then
                    y = -150; tag = "anfiteatro"
                elseif distM == 1 and gz >= 1 then
                    y = 160; tag = "grada"
                elseif distM >= 2 and gz >= 1 then
                    y = 320; tag = "corona"
                end
                if gx == 0 and gz == 0 then y = 0; tag = "entrada" end
                if gx == flip and gz == maxGz then y = 480; tag = "mirador" end
                add_tile(gx, gz, y, tag)
            end
        end

        add_meadow_slope(tiles[tkey(0, 1)], tiles[tkey(0, 0)], 860, false)
        add_meadow_slope(tiles[tkey(0, 0)], tiles[tkey(flip, 0)], 780, false)
        add_meadow_slope(tiles[tkey(flip, 0)], tiles[tkey(flip, 1)], 840, true)
        add_meadow_slope(tiles[tkey(-flip, 0)], tiles[tkey(-flip, 1)], 840, false)
        add_meadow_slope(tiles[tkey(flip, 1)], tiles[tkey(flip, 2)], 820, true)
        add_meadow_slope(tiles[tkey(-flip, 1)], tiles[tkey(-flip, 2)], 820, false)
        add_meadow_slope(tiles[tkey(0, 2)], tiles[tkey(flip, 2)], 780, false)
        if tiles[tkey(flip * 2, 1)] then
            add_meadow_slope(tiles[tkey(flip, 1)], tiles[tkey(flip * 2, 1)], 760, false)
        end
        if tiles[tkey(-flip * 2, 1)] then
            add_meadow_slope(tiles[tkey(-flip, 1)], tiles[tkey(-flip * 2, 1)], 760, false)
        end
        if tiles[tkey(flip, maxGz)] and tiles[tkey(0, maxGz)] then
            add_meadow_slope(tiles[tkey(0, maxGz)], tiles[tkey(flip, maxGz)], 780, true)
        end

        peakTile  = tiles[tkey(flip, maxGz)] or tiles[tkey(flip, 2)]
        citAnchor = tiles[tkey(0, maxGz)] or tiles[tkey(0, 2)]

    else
        -- Arquetipo D: Pradera Escalonada de Norte a Sur con flancos irregulares
        for gz = minGz, maxGz do
            for gx = minGx, maxGx do
                local baseStep = math.max(0, gz) * 155
                local sideOff  = (gx == flip * 2) and 155 or ((gx == -flip * 2) and -155 or 0)
                local y = clamp_val(baseStep + sideOff, -155, 520)
                if gx == 0 and gz == 0 then y = 0 end
                add_tile(gx, gz, y, (gz >= 2) and "terraza_alta" or "pradera")
            end
        end

        for gz = minGz, maxGz - 1 do
            for gx = minGx, maxGx do
                local a = tiles[tkey(gx, gz)]
                local b = tiles[tkey(gx, gz + 1)]
                if a and b and b.y > a.y then
                    add_meadow_slope(a, b, 820, (gx == 0))
                end
            end
        end
        if tiles[tkey(flip, 1)] and tiles[tkey(flip * 2, 1)] then
            add_meadow_slope(tiles[tkey(flip, 1)], tiles[tkey(flip * 2, 1)], 760, false)
        end
        if tiles[tkey(-flip * 2, 1)] and tiles[tkey(-flip, 1)] then
            add_meadow_slope(tiles[tkey(-flip * 2, 1)], tiles[tkey(-flip, 1)], 760, false)
        end

        peakTile  = tiles[tkey(flip * 2, 2)] or tiles[tkey(flip, maxGz)]
        citAnchor = tiles[tkey(0, maxGz)] or tiles[tkey(0, 2)]
    end

    -- 2) Hitos escenicos en la pradera: ruinas con muro de wall-kick + terraza celeste (Tier 2/3)
    if peakTile then
        ctx.register_poi(peakTile.x, peakTile.y + 215, peakTile.z, "Cima de la Pradera", 10)
        -- Torreta accesible sobre la cima con escalon lateral
        ctx.spawn_octa(peakTile.x, peakTile.y + 160, peakTile.z, 1.35, 2.6, baseYaw)
        ctx.add_main_coin_line(peakTile.x - rx * 420, peakTile.y + 25, peakTile.z - rz * 420, peakTile.x, peakTile.y + 185, peakTile.z, 3, 45)
    end

    if tier >= 2 then
        local skyBase = tiles[tkey(-flip, 1)] or tiles[tkey(0, 1)]
        if skyBase then
            local skyY = skyBase.y + 520
            local skyX = skyBase.x - rx * (flip * 320)
            local skyZ = skyBase.z - rz * (flip * 320)
            ctx.spawn_octa(skyX, skyY, skyZ, 2.0, 2.2, baseYaw)
            -- Elevador dedicado desde la pradera hasta la isla del cielo
            ctx.spawn_mover(skyBase.x + rx * (flip * 380), skyBase.y + 260, skyBase.z + rz * (flip * 380), 1.30, 1.30, 0, 1, 0, 260, 0.036, 0)
            ctx.register_poi(skyX, skyY + 210, skyZ, "Isla sobre la Pradera", 9)
            ctx.queue_enemy(skyX, skyY, skyZ, 1.4, "ground")
        end
    end

    -- 3) Poblar enemigos y registrar POIs distribuidos por toda la pradera
    local poiNames = {
        "Valle del Puente", "Colina del Viento", "Ruinas del Campo", "Pradera Baja",
        "Mirador del Risco", "Sendero de las Flores", "Meseta del Sur", "Claro del Bosque",
        "Terraza de Piedra", "Borde del Horizonte",
    }
    local pIdx = 1
    for _, t in ipairs(tileList) do
        if not (t.gx == 0 and t.gz == 0) and t ~= citAnchor then
            if geoRng:chance(0.45) then
                ctx.queue_enemy(t.x, t.y, t.z, 1.5, "ground")
            end
            if t ~= peakTile and (t.tag == "valle" or t.tag == "cauce" or t.tag == "risco" or t.tag == "corona" or t.tag == "mirador" or t.tag == "anfiteatro" or geoRng:chance(0.40)) then
                local lbl = poiNames[((pIdx - 1) % #poiNames) + 1]
                pIdx = pIdx + 1
                ctx.register_poi(t.x, t.y + 205, t.z, lbl, (t.y >= 300 or t.y < 0) and 8 or 6)
            end
        end
    end

    -- 4) Ciudadela conectada al borde norte de la pradera mediante colina ancha
    local anchor = citAnchor or tiles[tkey(0, 0)]
    local citYaw = wrap_s16(baseYaw + geoRng:pick({ -0x0C00, 0, 0x0C00 }))
    local cxDir, czDir = Setpieces.dir_from_yaw(citYaw)
    local citX = anchor.x + cxDir * 1650
    local citZ = anchor.z + czDir * 1650
    local citY = anchor.y + 150
    if not Setpieces.in_arena_bounds(citX, citZ, 1200) then
        citX = anchor.x + fx * 1350
        citZ = anchor.z + fz * 1350
        citYaw = baseYaw
        cxDir, czDir = fx, fz
    end
    Setpieces.connect_hill(ctx, anchor.x + cxDir * HALF, anchor.y, anchor.z + czDir * HALF, citX - cxDir * 660, citY, citZ - czDir * 660, 880)
    ctx.add_main_coin_line(anchor.x + cxDir * 420, anchor.y + 25, anchor.z + czDir * 420, citX - cxDir * 620, citY + 25, citZ - czDir * 620, 4, 30)
    Setpieces.spawn_star_citadel(ctx, geoRng, citX, citY, citZ, citYaw, 680, 9.0)
end

-- ============================================================
-- 2) FORTALEZA / CUADRICULA 3D (Ampliada por scaleTier + alas y torreones accesibles)
-- ============================================================
M.REGISTRY.fortaleza = function(ctx, geoRng)
    local tier    = ctx.scaleTier or 1
    local baseYaw = geoRng:int(-32768, 32767)
    local fx, fz, rx, rz = Setpieces.basis_from_yaw(baseYaw)
    local flip = geoRng:chance(0.5) and 1 or -1

    local CELL   = 1050
    local HALF   = 525
    local S_FULL = CELL / 500.0 -- 2.10 borde-con-borde

    local function grid_pos(gx, gz)
        return fx * (gz * CELL) + rx * (gx * CELL), fz * (gz * CELL) + rz * (gx * CELL)
    end

    local cells = {}
    local function ckey(gx, gz) return tostring(gx) .. "," .. tostring(gz) end

    local function place_cell(gx, gz, y, thick, sx, sz)
        local x, z = grid_pos(gx, gz)
        if not Setpieces.in_arena_bounds(x, z, 700) then return nil end
        ctx.spawn_block(x, y, z, sx or S_FULL, thick or 7.5, sz or S_FULL, baseYaw)
        local rec = { gx = gx, gz = gz, x = x, y = y, z = z }
        cells[ckey(gx, gz)] = rec
        return rec
    end

    local function ramp_between_cells(lowCell, highCell, width)
        if not lowCell or not highCell then return end
        local dgx = highCell.gx - lowCell.gx
        local dgz = highCell.gz - lowCell.gz
        local dx = fx * dgz + rx * dgx
        local dz = fz * dgz + rz * dgx
        local len = math.sqrt(dx * dx + dz * dz)
        if len < 0.1 then return end
        local ux, uz = dx / len, dz / len

        local edgeX = highCell.x - ux * HALF
        local edgeZ = highCell.z - uz * HALF
        local dy = highCell.y - lowCell.y
        local run = clamp_val(dy * 1.85, 430, 620)
        local footX = edgeX - ux * run
        local footZ = edgeZ - uz * run
        Setpieces.connect_ramp(ctx, footX, lowCell.y, footZ, edgeX, highCell.y, edgeZ, width or 460, { overlap = 28 })
    end

    -- Calzada de entrada desde spawn (0,0) -> celda (0,1)
    ctx.spawn_block(fx * 525, -2, fz * 525, 1.45, 6.0, 1.15, baseYaw)
    ctx.add_main_coin_line(fx * 250, 20, fz * 250, fx * 980, 20, fz * 980, 3, 15)

    local layout = geoRng:int(1, 3)
    local bastionCell = nil

    if layout == 1 then
        -- Plano A: Gran patio amurallado con almenas, boveda y torreones
        local c01 = place_cell(0, 1, 0, 7.0)
        local cL1 = place_cell(-flip, 1, 0, 7.0)
        local cR1 = place_cell(flip, 1, 0, 7.0)
        local c02 = place_cell(0, 2, 0, 7.0)
        local cL2 = place_cell(-flip, 2, 0, 7.0)
        local cR2 = place_cell(flip, 2, 0, 7.0)
        ctx.queue_enemy(c02.x, 0, c02.z, 1.5, "ground")

        local wL1 = place_cell(-flip * 2, 1, 220, 9.5)
        local wL2 = place_cell(-flip * 2, 2, 220, 9.5)
        local wL3 = place_cell(-flip * 2, 3, 220, 9.5)
        ramp_between_cells(cL1, wL1, 450)
        ctx.register_poi(wL2.x, 425, wL2.z, "Muralla Oeste", 7)

        local wR1 = place_cell(flip * 2, 1, 220, 9.5)
        local wR2 = place_cell(flip * 2, 2, 220, 9.5)
        local wR3 = place_cell(flip * 2, 3, 220, 9.5)
        ramp_between_cells(cR2, wR2, 450)
        ctx.register_poi(wR2.x, 425, wR2.z, "Muralla Este", 7)
        ctx.queue_enemy(wR3.x, 220, wR3.z, 1.4, "ground")

        place_cell(-flip, 3, 220, 2.2, S_FULL, 1.4)
        local p03 = place_cell(0, 3, 220, 2.2, S_FULL, 1.4)
        place_cell(flip, 3, 220, 2.2, S_FULL, 1.4)
        ctx.add_main_coin_line(wL3.x, 240, wL3.z, p03.x, 240, p03.z, 4, 20)

        local sub = place_cell(0, 3, -160, 3.0, 1.75, 1.5)
        Setpieces.connect_ramp(ctx, c02.x + fx * 150, 0, c02.z + fz * 150, sub.x - fx * 375, -160, sub.z - fz * 375, 400)
        ctx.register_poi(sub.x, 45, sub.z, "Boveda del Patio", 9)

        local tw = place_cell(-flip * 2, 4, 440, 11.5, 1.9, 1.9)
        if tw then
            ramp_between_cells(wL3, tw, 450)
            ctx.register_poi(tw.x, 645, tw.z, "Torreon Norte", 10)
        end

        local b4 = place_cell(0, 4, 380, 9.0, 2.0, 2.0)
        ramp_between_cells(p03, b4, 460)
        ctx.add_main_coin_line(p03.x, 240, p03.z, b4.x, 400, b4.z, 4, 25)
        ctx.queue_enemy(b4.x, 380, b4.z, 1.5, "ground")

        -- Expansiones Tier 2 y Tier 3: torreon gemelo + puente superior + contrafuerte
        if tier >= 2 then
            local twR = place_cell(flip * 2, 4, 440, 11.5, 1.9, 1.9)
            if twR then
                ramp_between_cells(wR3, twR, 450)
                ctx.register_poi(twR.x, 645, twR.z, "Torreon del Vigia", 9)
                ctx.queue_enemy(twR.x, 440, twR.z, 1.4, "ground")
            end
            local sWing = place_cell(flip * 2, 0, 220, 9.5)
            if sWing then
                ctx.register_poi(sWing.x, 425, sWing.z, "Baluarte Sur", 8)
            end
        end
        if tier >= 3 then
            local wS = place_cell(-flip * 2, 0, 220, 9.5)
            if wS then
                ctx.register_poi(wS.x, 425, wS.z, "Garita Exterior", 8)
            end
            local highSpan = place_cell(-flip, 4, 440, 2.2, S_FULL, 1.25)
            if highSpan then
                ctx.register_poi(highSpan.x, 645, highSpan.z, "Pasarela de Almenas", 7)
            end
        end

        bastionCell = b4

    elseif layout == 2 then
        -- Plano B: Fortaleza escalonada en L con ala secreta y atajo corregido
        local c01 = place_cell(0, 1, 0, 7.0)
        local c11 = place_cell(flip, 1, 0, 7.0)
        local c21 = place_cell(flip * 2, 1, 200, 9.0)
        ramp_between_cells(c11, c21, 450)
        ctx.queue_enemy(c11.x, 0, c11.z, 1.4, "ground")

        local c22 = place_cell(flip * 2, 2, 200, 9.0)
        local c23 = place_cell(flip * 2, 3, 400, 11.0)
        ramp_between_cells(c22, c23, 450)
        ctx.add_main_coin_line(c21.x, 220, c21.z, c22.x, 220, c22.z, 4, 20)
        ctx.register_poi(c22.x, 405, c22.z, "Patio de Armas", 7)

        local c13 = place_cell(flip, 3, 400, 6.0)
        local c03 = place_cell(0, 3, 400, 9.5)
        ctx.add_main_coin_line(c23.x, 420, c23.z, c03.x, 420, c03.z, 4, 25)
        ctx.queue_enemy(c13.x, 400, c13.z, 1.5, "ground")

        local v1 = place_cell(-flip, 1, -160, 5.5)
        local v2 = place_cell(-flip, 2, -160, 5.5)
        ramp_between_cells(v1, c01, 440)
        ctx.register_poi(v2.x, 45, v2.z, "Camara Hundida", 9)

        local tw = place_cell(flip * 2, 4, 600, 13.0, 1.9, 1.9)
        if tw then
            ramp_between_cells(c23, tw, 440)
            ctx.register_poi(tw.x, 805, tw.z, "Torre del Homenaje", 10)
        end

        -- Pilar de atajo con muro bien alineado en X y Z (bug corregido)
        local midPillar = place_cell(0, 2, 200, 8.5, 1.35, 1.35)
        if midPillar then
            ctx.spawn_wall(midPillar.x - fx * 300, 0, midPillar.z - fz * 300, 1.2, 0.85, 1.2, baseYaw)
            ctx.register_poi(midPillar.x, 405, midPillar.z, "Pilar Central", 6)
        end

        if tier >= 2 then
            local v3 = place_cell(-flip, 3, 40, 6.5)
            if v3 then
                ramp_between_cells(v2, v3, 440)
                ctx.register_poi(v3.x, 245, v3.z, "Galeria del Foso", 8)
            end
            local extW = place_cell(-flip * 2, 2, 40, 7.5)
            if extW then
                ramp_between_cells(v2, extW, 440)
                ctx.register_poi(extW.x, 245, extW.z, "Bastion Oculto", 9)
                ctx.queue_enemy(extW.x, 40, extW.z, 1.4, "ground")
            end
        end
        if tier >= 3 then
            local extN = place_cell(-flip, 4, 240, 8.5)
            if extN and cells[ckey(-flip, 3)] then
                ramp_between_cells(cells[ckey(-flip, 3)], extN, 440)
                ctx.register_poi(extN.x, 445, extN.z, "Almena Occidental", 8)
            end
            local sKeep = place_cell(flip * 2, 0, 200, 9.0)
            if sKeep then
                ctx.register_poi(sKeep.x, 405, sKeep.z, "Caseta de Guardia", 7)
            end
        end

        bastionCell = c03

    else
        -- Plano C: Doble muralla gemela con foso central y plataformas escalables
        local c01 = place_cell(0, 1, 0, 7.0)
        local l1 = place_cell(-flip, 1, 180, 8.5)
        local l2 = place_cell(-flip, 2, 180, 8.5)
        local l3 = place_cell(-flip, 3, 360, 10.5)
        ramp_between_cells(c01, l1, 450)
        ramp_between_cells(l2, l3, 450)
        ctx.register_poi(l2.x, 385, l2.z, "Almena Izquierda", 7)

        local r1 = place_cell(flip, 1, 180, 8.5)
        local r2 = place_cell(flip, 2, 360, 10.5)
        local r3 = place_cell(flip, 3, 360, 10.5)
        ramp_between_cells(c01, r1, 450)
        ramp_between_cells(r1, r2, 450)
        ctx.queue_enemy(r2.x, 360, r2.z, 1.4, "ground")
        ctx.register_poi(r2.x, 565, r2.z, "Almena Derecha", 7)

        local pit = place_cell(0, 2, -160, 5.0)
        ramp_between_cells(pit, c01, 440)
        ctx.register_poi(pit.x, 45, pit.z, "Foso Central", 9)

        local b3 = place_cell(0, 3, 360, 9.5)
        ctx.add_main_coin_line(l3.x, 380, l3.z, b3.x, 380, b3.z, 4, 20)
        ctx.queue_enemy(b3.x, 360, b3.z, 1.5, "ground")

        local tw = place_cell(flip * 2, 3, 560, 12.0, 1.9, 1.9)
        if tw then
            ramp_between_cells(r3, tw, 440)
            ctx.register_poi(tw.x, 765, tw.z, "Torreon Oriental", 10)
        end

        if tier >= 2 then
            local twL = place_cell(-flip * 2, 3, 560, 12.0, 1.9, 1.9)
            if twL then
                ramp_between_cells(l3, twL, 440)
                ctx.register_poi(twL.x, 765, twL.z, "Torreon Occidental", 9)
            end
            local extR = place_cell(flip * 2, 2, 360, 10.5)
            if extR then
                ctx.register_poi(extR.x, 565, extR.z, "Bastion Lateral", 8)
                ctx.queue_enemy(extR.x, 360, extR.z, 1.4, "ground")
            end
        end
        if tier >= 3 then
            local extL = place_cell(-flip * 2, 2, 180, 8.5)
            if extL then
                ctx.register_poi(extL.x, 385, extL.z, "Patio Oculto", 8)
            end
            local frontN = place_cell(0, 4, 360, 9.5)
            if frontN then
                bastionCell = frontN
            else
                bastionCell = b3
            end
        else
            bastionCell = b3
        end
    end

    local citX = bastionCell.x + fx * 1550
    local citZ = bastionCell.z + fz * 1550
    local citY = bastionCell.y
    ctx.spawn_block(bastionCell.x + fx * 720, citY - 2, bastionCell.z + fz * 720, 1.4, 4.5, 1.15, baseYaw)
    Setpieces.spawn_star_citadel(ctx, geoRng, citX, citY, citZ, baseYaw, 700, 10.0)
end

-- ============================================================
-- 3) ARCHIPIELAGO FLOTANTE (Espina y ramas escaladas a 3..15 estrellas)
-- ============================================================
M.REGISTRY.islas = function(ctx, geoRng)
    local tier     = ctx.scaleTier or 1
    local turnSign = geoRng:chance(0.5) and 1 or -1
    local curYaw   = geoRng:int(-32768, 32767)
    local spawnNode = { x = 0, y = 0, z = 0, radius = 380, yaw = curYaw }

    local spine = { spawnNode }
    local spineCount = 3 + tier -- 4, 5 o 6 islas principales

    local prev = spawnNode
    for i = 1, spineCount do
        local turnDelta = (i == 1) and 0 or geoRng:pick({ -0x2000, -0x1200, 0, 0x1200, 0x2000 })
        local tryYaw = wrap_s16(curYaw + turnDelta)
        local rad = geoRng:int(480, 650)
        local gap = geoRng:range(680, 860)
        local dy  = geoRng:range(80, 195) * (geoRng:chance(0.80) and 1 or -0.55)

        local placed = nil
        for attempt = 1, 7 do
            local ang = wrap_s16(tryYaw + (attempt - 1) * turnSign * 0x1800)
            local ux, uz = Setpieces.dir_from_yaw(ang)
            local dist = prev.radius + rad + gap
            local nx = prev.x + ux * dist
            local nz = prev.z + uz * dist
            local ny = clamp_val(prev.y + dy, -320, 1300)
            if Setpieces.in_arena_bounds(nx, nz, rad + 950)
               and ctx.is_space_clear(nx, ny, nz, rad + 180, -350, 350) then
                placed = { x = nx, y = ny, z = nz, radius = rad, yaw = ang }
                curYaw = ang
                break
            end
        end

        if placed then
            if geoRng:chance(0.55) then
                ctx.spawn_octa(placed.x, placed.y, placed.z, placed.radius / 260.0, geoRng:range(2.8, 4.2), placed.yaw)
            else
                local s = (placed.radius * 1.9) / 500.0
                ctx.spawn_block(placed.x, placed.y, placed.z, s, geoRng:range(2.8, 4.2), s, placed.yaw)
            end
            Setpieces.build_clean_bridge(ctx, geoRng, prev, placed, i, false)
            if geoRng:chance(0.70) then
                ctx.queue_enemy(placed.x, placed.y, placed.z, 1.4, "ground")
            end
            if i >= 2 then
                ctx.register_poi(placed.x, placed.y + 205, placed.z, "Isla del Camino #" .. tostring(i), 5)
            end
            table.insert(spine, placed)
            prev = placed
        end
    end

    -- Ramas laterales con islas secundarias garantizadas alcanzables
    local branchNames = {
        "Isla del Atajo", "Atolon Remoto", "Cayo del Viento", "Peña Flotante",
        "Islote de las Nubes", "Archipielago Exterior", "Risco del Cielo", "Mirador Aereo",
    }
    local maxBranches = 2 + tier * 2 -- 4, 6 o 8 posibles ramas
    local bCount = 0

    for i = 2, #spine do
        local anchor = spine[i]
        for sidePass = 1, 2 do
            if bCount >= maxBranches then break end
            if sidePass == 2 and tier == 1 then break end
            local sideSign = ((i + sidePass) % 2 == 0) and turnSign or -turnSign
            local branchYaw = wrap_s16(anchor.yaw + sideSign * geoRng:int(0x2800, 0x3C00))
            local bx, bz = Setpieces.dir_from_yaw(branchYaw)
            local bRad = geoRng:int(440, 540)
            local bGap = geoRng:range(660, 820)
            local bX = anchor.x + bx * (anchor.radius + bRad + bGap)
            local bZ = anchor.z + bz * (anchor.radius + bRad + bGap)
            local bY = anchor.y + geoRng:range(90, 210) * (geoRng:chance(0.75) and 1 or -0.6)

            if Setpieces.in_arena_bounds(bX, bZ, bRad + 400)
               and ctx.is_space_clear(bX, bY, bZ, bRad + 160, -350, 350) then
                bCount = bCount + 1
                local bNode = { x = bX, y = bY, z = bZ, radius = bRad, yaw = branchYaw }
                ctx.spawn_octa(bX, bY, bZ, bRad / 260.0, 3.0, branchYaw)
                Setpieces.build_clean_bridge(ctx, geoRng, anchor, bNode, bCount + 1, false)
                ctx.queue_enemy(bX, bY, bZ, 1.4, "ground")
                local lbl = branchNames[((bCount - 1) % #branchNames) + 1]
                ctx.register_poi(bX, bY + 210, bZ, lbl, 9)

                -- Extension de rama en mapas medianos/grandes
                local extRad = 450
                local extX = bX + bx * (bRad + extRad + 680)
                local extZ = bZ + bz * (bRad + extRad + 680)
                local extY = bY + geoRng:range(80, 175)
                if (tier >= 2 or geoRng:chance(0.45))
                   and Setpieces.in_arena_bounds(extX, extZ, extRad + 350)
                   and ctx.is_space_clear(extX, extY, extZ, extRad + 150, -350, 350) then
                    local extNode = { x = extX, y = extY, z = extZ, radius = extRad, yaw = branchYaw }
                    ctx.spawn_block(extX, extY, extZ, 1.75, 3.0, 1.75, branchYaw)
                    Setpieces.build_clean_bridge(ctx, geoRng, bNode, extNode, bCount + 2, false)
                    ctx.register_poi(extX, extY + 210, extZ, "Confines de " .. lbl, 10)
                end
            end
        end
    end

    -- Ciudadela final al cierre de la espina (buscando angulo libre dentro de limites)
    local last = spine[#spine]
    local citRad = 680
    local citGap = 780
    local citYaw = curYaw
    local cit = nil
    for attempt = 1, 8 do
        local ang = wrap_s16(curYaw + (attempt - 1) * turnSign * 0x1800)
        local fx, fz = Setpieces.dir_from_yaw(ang)
        local cx = last.x + fx * (last.radius + citRad + citGap)
        local cz = last.z + fz * (last.radius + citRad + citGap)
        local cy = last.y + 180
        if Setpieces.in_arena_bounds(cx, cz, 1250) and ctx.is_space_clear(cx, cy, cz, citRad + 120, -350, 350) then
            cit = { x = cx, y = cy, z = cz, radius = citRad, yaw = ang }
            citYaw = ang
            break
        end
    end
    if not cit then
        local fx, fz = Setpieces.dir_from_yaw(curYaw)
        cit = {
            x = clamp_val(last.x + fx * (last.radius + citRad + 620), -5400, 5400),
            y = last.y + 180,
            z = clamp_val(last.z + fz * (last.radius + citRad + 620), -5400, 5400),
            radius = citRad,
            yaw = curYaw,
        }
    end
    Setpieces.build_clean_bridge(ctx, geoRng, last, cit, 5, false)
    Setpieces.spawn_star_citadel(ctx, geoRng, cit.x, cit.y, cit.z, citYaw, cit.radius, 4.2)
end

-- ============================================================
-- 4) ASCENSO VERTICAL / ESPIRAL (Altura, balcones y puentes escalados sin muros obstructivos)
-- ============================================================
M.REGISTRY.espiral = function(ctx, geoRng)
    local tier     = ctx.scaleTier or 1
    local startYaw = geoRng:int(-32768, 32767)
    local turnSign = geoRng:chance(0.5) and 1 or -1
    local fx, fz   = Setpieces.dir_from_yaw(startYaw)

    local style      = geoRng:int(1, 3)
    local centerDist = (style == 2) and 1520 or 1360
    local cx = fx * centerDist
    local cz = fz * centerDist

    local totalSteps = 11 + tier * 3 -- 14, 17 o 20 peldanos
    local stepH      = (style == 3) and 185 or 170
    local topHeight  = totalSteps * stepH
    local stepAngle  = (style == 2) and 0x1580 or geoRng:int(0x1680, 0x1B00)
    local baseOrbit  = (style == 2) and 1150 or 980

    ctx.spawn_block(fx * 560, -2, fz * 560, 1.45, 3.0, 1.45, startYaw)
    ctx.spawn_octa(cx, 0, cz, (style == 2) and 4.9 or 4.3, 6.0, startYaw)
    ctx.register_poi(cx - fx * 350, 200, cz - fz * 350, "Base de la Torre", 5)

    local coreSy = clamp_val((topHeight + 140) / 120.0, 14.0, 32.0)
    ctx.spawn_octa(cx, topHeight, cz, (style == 2) and 2.30 or 1.95, coreSy, startYaw)

    local baseAngle = wrap_s16(startYaw + 0x8000)
    local prevX, prevY, prevZ = cx - fx * baseOrbit, 0, cz - fz * baseOrbit

    local balconyInterval = (tier == 1) and 5 or ((tier == 2) and 4 or 3)
    local balconyCount = 0
    local balNames = {
        "Balcon del Viento", "Atalaya Media", "Mirador de la Espiral",
        "Terraza de las Nubes", "Cornisa Alta", "Balcon del Horizonte",
    }

    for s = 1, totalSteps do
        local ang = wrap_s16(baseAngle + turnSign * (s * stepAngle))
        local ax, az = Setpieces.dir_from_yaw(ang)
        local isCatchTier = (s % 4 == 0)
        local hasBalcony  = (s >= 3 and s <= totalSteps - 2 and ((s - 3) % balconyInterval == 0))
        local orbitR = baseOrbit + (isCatchTier and 50 or geoRng:range(-35, 65))
        local px = cx + ax * orbitR
        local py = s * stepH
        local pz = cz + az * orbitR

        if isCatchTier then
            ctx.spawn_octa(px, py, pz, 1.85, 2.8, ang)
            ctx.queue_enemy(px, py, pz, 1.4, "ground")
            ctx.register_poi(px, py + 205, pz, "Descanso #" .. tostring(s // 4), 6)
        elseif style == 2 and (s % 3 == 1) then
            ctx.spawn_block(px, py, pz, 1.45, 2.4, 1.45, ang)
            if s > 1 then
                local ddx, ddz = px - prevX, pz - prevZ
                local dd = math.sqrt(ddx * ddx + ddz * ddz)
                if dd > 380 then
                    local ux, uz = ddx / dd, ddz / dd
                    Setpieces.connect_ramp(ctx, prevX + ux * 260, prevY, prevZ + uz * 260, px - ux * 280, py, pz - uz * 280, 400)
                end
            end
        elseif (s == 3 or s == 9 or s == 15) and (not hasBalcony) and geoRng:chance(0.70) then
            local sp = ctx.spawn_spinner(px, py, pz, 1.10, 0.88, ang, turnSign * geoRng:int(110, 150))
            if not sp then
                ctx.spawn_block(px, py, pz, 1.30, 2.2, 1.30, ang)
            end
        elseif s == 6 or s == 14 then
            ctx.spawn_mover(px, py, pz, 1.28, 1.28, 0, 1, 0, stepH * 0.92, 0.042, 0)
        else
            local sc = geoRng:range(1.24, 1.46)
            ctx.spawn_block(px, py, pz, sc, 2.2, sc, ang)
            if s % 2 == 1 then
                ctx.add_main_coin_line(prevX, prevY + 25, prevZ, px, py + 25, pz, 3, 70)
            end
        end

        -- Nunca colocar muro de wall-kick en un peldano con balcon (evita bloquear saltos)
        if (not hasBalcony) and ((style == 3 and s % 4 == 2) or (style ~= 3 and (s == 2 or s == 7 or s == 13))) then
            local wx = cx + ax * (orbitR + 360)
            local wz = cz + az * (orbitR + 360)
            ctx.spawn_wall(wx, py, wz, 1.0, 0.95, 1.2, ang)
        end

        -- Balcon exterior siempre con puente o salto comodo (nunca inaccesible ni vacio)
        if hasBalcony then
            balconyCount = balconyCount + 1
            local balR = orbitR + 740
            local balX = cx + ax * balR
            local balZ = cz + az * balR
            local balY = py + 35
            ctx.spawn_octa(balX, balY, balZ, 1.65, 2.4, ang)
            -- Pasarela intermedia para garantizar acceso limpio al balcon
            local midBX = cx + ax * (orbitR + 380)
            local midBZ = cz + az * (orbitR + 380)
            ctx.spawn_block(midBX, py + 15, midBZ, 0.85, 1.4, 0.85, ang)
            local lbl = balNames[((balconyCount - 1) % #balNames) + 1]
            ctx.register_poi(balX, balY + 210, balZ, lbl, 9)
        end

        if s == totalSteps - 2 then
            ctx.queue_enemy(px, py + 200, pz, 1.0, "air")
        end

        prevX, prevY, prevZ = px, py, pz
    end

    ctx.add_main_coin_line(prevX, prevY + 30, prevZ, cx, topHeight + 40, cz, 4, 80)
    ctx.register_star_spot(1, cx, topHeight + 210, cz, "Cima de la Espiral")
end

-- ============================================================
-- 5) CUEVAS / LABERINTO (Grafo dinamico de 7 a 11 camaras dentro de limites seguros)
-- ============================================================
M.REGISTRY.cuevas = function(ctx, geoRng)
    local tier    = ctx.scaleTier or 1
    local baseYaw = geoRng:int(-32768, 32767)
    local fx, fz, rx, rz, leftYaw, rightYaw = Setpieces.basis_from_yaw(baseYaw)
    local backYaw = wrap_s16(baseYaw + 0x8000)

    local STEP       = 2100
    local ROOM_HALF  = 720
    local TUNNEL_LEN = STEP - (ROOM_HALF * 2) -- 660u exactos entre bordes
    local ROOM_H     = 640
    local HUB_DIST   = 1550

    local rooms    = {}
    local roomList = {}
    local edges    = {}
    local edgeSet  = {}

    local function rkey(gx, gz) return tostring(gx) .. "," .. tostring(gz) end

    local function room_center(gx, gz)
        local originX = fx * HUB_DIST
        local originZ = fz * HUB_DIST
        return originX + fx * (gz * STEP) + rx * (gx * STEP),
               originZ + fz * (gz * STEP) + rz * (gx * STEP)
    end

    local function can_place_room(gx, gz)
        if rooms[rkey(gx, gz)] then return false end
        if gx == 0 and gz < 0 then return false end -- reserva pasillo del spawn
        if math.abs(gx) > 2 or gz < -1 or gz > 2 then return false end
        local cx, cz = room_center(gx, gz)
        return Setpieces.in_arena_bounds(cx, cz, ROOM_HALF + 350)
    end

    local function add_room(gx, gz, y, kind)
        local k = rkey(gx, gz)
        if rooms[k] then return rooms[k] end
        local cx, cz = room_center(gx, gz)
        local r = {
            gx = gx, gz = gz, x = cx, y = y, z = cz,
            kind = kind or "chamber",
            openFront = false, openBack = false, openLeft = false, openRight = false,
        }
        rooms[k] = r
        table.insert(roomList, r)
        return r
    end

    local function link_rooms(a, b, isMain)
        local k1 = rkey(a.gx, a.gz) .. ">" .. rkey(b.gx, b.gz)
        local k2 = rkey(b.gx, b.gz) .. ">" .. rkey(a.gx, a.gz)
        if edgeSet[k1] or edgeSet[k2] then return end
        local dgx = b.gx - a.gx
        local dgz = b.gz - a.gz
        local dirYaw
        if dgz == 1 and dgx == 0 then
            a.openFront = true; b.openBack = true; dirYaw = baseYaw
        elseif dgz == -1 and dgx == 0 then
            a.openBack = true; b.openFront = true; dirYaw = backYaw
        elseif dgx == 1 and dgz == 0 then
            a.openRight = true; b.openLeft = true; dirYaw = rightYaw
        elseif dgx == -1 and dgz == 0 then
            a.openLeft = true; b.openRight = true; dirYaw = leftYaw
        else
            return
        end
        edgeSet[k1] = true
        table.insert(edges, { a = a, b = b, yaw = dirYaw, isMain = isMain or false })
    end

    local allDirs = {
        { dgx = 0,  dgz = 1  },
        { dgx = 1,  dgz = 0  },
        { dgx = -1, dgz = 0  },
        { dgx = 0,  dgz = -1 },
    }

    local hub = add_room(0, 0, 0, "hub")
    hub.openBack = true

    -- Camino principal de 2..3 pasos hasta el Santuario
    local mainLen = (tier == 1) and 2 or 3
    local cur = hub
    for step = 1, mainLen do
        local cands = {}
        for _, d in ipairs(allDirs) do
            local ngx, ngz = cur.gx + d.dgx, cur.gz + d.dgz
            if can_place_room(ngx, ngz) and ngz >= 0 then
                table.insert(cands, { gx = ngx, gz = ngz })
            end
        end
        local pick = geoRng:pick(cands)
        if not pick then break end
        local ny = clamp_val(cur.y + geoRng:pick({ -200, 0, 200 }), -220, 240)
        local kind = (step == mainLen) and "sanctuary" or "hall"
        local nxt = add_room(pick.gx, pick.gz, ny, kind)
        link_rooms(cur, nxt, true)
        cur = nxt
    end
    local sanctuary = cur
    sanctuary.kind = "sanctuary"

    -- Crecer camaras ramificadas segun tier (objetivo: 6, 8 o 10 salas totales)
    local targetRooms = 4 + tier * 2
    local roomKinds = { "grotto", "gallery", "vault", "crypt", "crystal", "cistern" }
    local tries = 0
    while #roomList < targetRooms and tries < 40 do
        tries = tries + 1
        local parent = geoRng:pick(roomList)
        if parent and parent ~= sanctuary then
            local cands = {}
            for _, d in ipairs(allDirs) do
                local ngx, ngz = parent.gx + d.dgx, parent.gz + d.dgz
                if can_place_room(ngx, ngz) then
                    table.insert(cands, { gx = ngx, gz = ngz })
                end
            end
            local pick = geoRng:pick(cands)
            if pick then
                local ny = clamp_val(parent.y + geoRng:pick({ -200, 0, 200 }), -400, 400)
                local rk = roomKinds[((#roomList - 1) % #roomKinds) + 1]
                local nr = add_room(pick.gx, pick.gz, ny, rk)
                link_rooms(parent, nr, false)
            end
        end
    end

    -- Atajos opcionales en bucle entre salas adyacentes con desnivel caminable
    for _, r in ipairs(roomList) do
        if r ~= hub and r ~= sanctuary then
            for _, d in ipairs(allDirs) do
                local nb = rooms[rkey(r.gx + d.dgx, r.gz + d.dgz)]
                if nb and nb ~= hub and nb ~= sanctuary and math.abs(nb.y - r.y) <= 210 and geoRng:chance(0.28) then
                    link_rooms(r, nb, false)
                end
            end
        end
    end

    -- 1) Tunel de entrada desde el borde del spawn (340u) hasta hub
    local entryLen = HUB_DIST - ROOM_HALF - 340
    Setpieces.spawn_covered_tunnel(ctx, fx * 340, 0, fz * 340, baseYaw, entryLen, 680, 560, true)
    ctx.add_main_coin_line(fx * 420, 25, fz * 420, fx * (HUB_DIST - ROOM_HALF), 25, fz * (HUB_DIST - ROOM_HALF), 3, 20)

    -- 2) Materializar todas las camaras y registrar POIs (cero salas vacias)
    local caveLabels = {
        grotto  = "Gruta Profunda",
        gallery = "Galeria de los Pilares",
        vault   = "Camara Sellada",
        crypt   = "Cripta Subterranea",
        crystal = "Caverna Luminosa",
        cistern = "Cisterna Oculta",
        hall    = "Sala del Eco",
    }
    for _, r in ipairs(roomList) do
        Setpieces.spawn_cave_chamber(ctx, r.x, r.y, r.z, baseYaw, ROOM_HALF, ROOM_H, {
            skylight  = (r.kind == "hub" or r.kind == "sanctuary"),
            roof      = (r.kind ~= "hub" and r.kind ~= "sanctuary"),
            pillars   = (r.kind == "hub" or r.kind == "grotto" or r.kind == "hall" or r.kind == "gallery"),
            openFront = r.openFront,
            openBack  = r.openBack,
            openLeft  = r.openLeft,
            openRight = r.openRight,
        })
        if r.kind ~= "sanctuary" then
            ctx.queue_enemy(r.x, r.y, r.z, 1.4, "ground")
        end
        if r.kind ~= "hub" and r.kind ~= "sanctuary" then
            ctx.register_poi(r.x, r.y + 205, r.z, caveLabels[r.kind] or "Camara Oculta", (r.kind == "hall") and 6 or 9)
        end
    end

    -- 3) Pasajes (tuneles planos o rampas cubiertas bien orientadas)
    for _, e in ipairs(edges) do
        local ux, uz = Setpieces.dir_from_yaw(e.yaw)
        local startX = e.a.x + ux * ROOM_HALF
        local startZ = e.a.z + uz * ROOM_HALF
        local endX   = e.b.x - ux * ROOM_HALF
        local endZ   = e.b.z - uz * ROOM_HALF

        if math.abs(e.b.y - e.a.y) <= 10 then
            Setpieces.spawn_covered_tunnel(ctx, startX, e.a.y, startZ, e.yaw, TUNNEL_LEN, 660, 560, true)
        else
            Setpieces.connect_ramp(ctx, startX, e.a.y, startZ, endX, e.b.y, endZ, 640, { overlap = 35 })
            local midX, midZ = (startX + endX) * 0.5, (startZ + endZ) * 0.5
            local minY = math.min(e.a.y, e.b.y)
            local maxY = math.max(e.a.y, e.b.y)
            local _, _, trx, trz, _, trYaw = Setpieces.basis_from_yaw(e.yaw)
            local wSy = ((maxY - minY) + 560) / 500.0
            ctx.spawn_wall(midX + trx * 375, minY, midZ + trz * 375, TUNNEL_LEN / 500.0, wSy, 1.2, trYaw)
            ctx.spawn_wall(midX - trx * 375, minY, midZ - trz * 375, TUNNEL_LEN / 500.0, wSy, 1.2, trYaw)
            ctx.spawn_block(midX, maxY + 660, midZ, 1.70, 1.6, TUNNEL_LEN / 500.0, e.yaw)
        end

        if e.isMain then
            ctx.add_main_coin_line(startX, e.a.y + 30, startZ, endX, e.b.y + 30, endZ, 4, 25)
        end
    end

    -- 4) Santuario: pozo de wall-kick saliendo por el tragaluz
    local topY, altarX, altarZ = Setpieces.spawn_stone_wallkick_shaft(ctx, sanctuary.x, sanctuary.y, sanctuary.z, baseYaw, 1.65, 380)
    ctx.register_star_spot(1, altarX, topY + 200, altarZ, "Santuario Subterraneo")
end

-- ============================================================
-- 6) CUENCA ACUATICA (Bahia amplia, caletas recompensadas e islas extra por tier)
-- ============================================================
M.REGISTRY.cuenca = function(ctx, geoRng)
    local tier    = ctx.scaleTier or 1
    local baseYaw = geoRng:int(-32768, 32767)
    local fx, fz, rx, rz, leftYaw, rightYaw = Setpieces.basis_from_yaw(baseYaw)
    local flip   = geoRng:chance(0.5) and 1 or -1
    local layout = geoRng:int(1, 3)

    local floorY = geoRng:pick({ -440, -500, -540 })

    -- Costa inicial + caleta elevada (ahora con POI registrado)
    ctx.spawn_block(fx * 540, -2, fz * 540, 2.4, 4.0, 1.4, baseYaw)
    local coveX = -rx * (flip * 1120)
    local coveZ = -rz * (flip * 1120)
    ctx.spawn_octa(coveX, 110, coveZ, 2.1, 6.5, baseYaw)
    Setpieces.connect_hill(ctx, -rx * (flip * 350), 0, -rz * (flip * 350), coveX + rx * (flip * 480), 110, coveZ + rz * (flip * 480), 700)
    ctx.register_poi(coveX, 315, coveZ, "Caleta de la Costa", 8)

    -- Segunda caleta costera en Tier 2+
    if tier >= 2 then
        local cove2X = rx * (flip * 1160)
        local cove2Z = rz * (flip * 1160)
        ctx.spawn_octa(cove2X, 140, cove2Z, 2.0, 6.5, baseYaw)
        Setpieces.connect_hill(ctx, rx * (flip * 350), 0, rz * (flip * 350), cove2X - rx * (flip * 460), 140, cove2Z - rz * (flip * 460), 700)
        ctx.register_poi(cove2X, 345, cove2Z, "Mirador del Muelle", 8)
    end

    -- Descenso a la cuenca principal
    local beachEndX = fx * 2200
    local beachEndZ = fz * 2200
    Setpieces.connect_hill(ctx, fx * 890, 0, fz * 890, beachEndX - fx * 300, floorY, beachEndZ - fz * 300, 1300)

    local basinX = fx * 3050
    local basinZ = fz * 3050
    ctx.spawn_block(basinX, floorY, basinZ, 4.2, 3.5, 4.0, baseYaw)
    ctx.queue_enemy(basinX, floorY, basinZ, 1.5, "ground")

    -- Gruta sumergida y ruinas en ambos flancos del lecho
    local grottoSide = (layout == 2) and flip or -flip
    local caveX = basinX + rx * (grottoSide * 1720)
    local caveZ = basinZ + rz * (grottoSide * 1720)
    ctx.spawn_block(caveX, floorY, caveZ, 2.6, 3.5, 2.6, baseYaw)
    local caveYaw = (grottoSide == 1) and rightYaw or leftYaw
    Setpieces.spawn_cave_chamber(ctx, caveX, floorY, caveZ, caveYaw, 640, 440, { roof = true, openBack = true })
    ctx.register_poi(caveX, floorY + 205, caveZ, "Gruta Sumergida", 10)

    local ruinX = basinX - rx * (grottoSide * 1680)
    local ruinZ = basinZ - rz * (grottoSide * 1680)
    ctx.spawn_block(ruinX, floorY, ruinZ, 2.5, 3.5, 2.5, baseYaw)
    ctx.spawn_wall(ruinX + fx * 230, floorY, ruinZ + fz * 230, 1.0, 0.9, 1.6, baseYaw)
    ctx.spawn_wall(ruinX - fx * 230, floorY, ruinZ - fz * 230, 1.0, 0.9, 1.6, baseYaw)
    ctx.register_poi(ruinX, floorY + 205, ruinZ, "Ruinas del Fondo", 9)

    -- Isla central + elevador desde el lecho marino
    local islLat = (layout == 1) and (flip * 420) or ((layout == 2) and (-flip * 520) or 0)
    local isl1X = fx * 2100 + rx * islLat
    local isl1Z = fz * 2100 + rz * islLat
    local isl1Y = (layout == 3) and 110 or 60
    ctx.spawn_octa(isl1X, isl1Y, isl1Z, 1.9, 7.0, baseYaw)
    local dockYaw = atan2s(isl1Z - fz * 780, isl1X - fx * 780)
    ctx.spawn_block((fx * 780 + isl1X) * 0.5, isl1Y - 25, (fz * 780 + isl1Z) * 0.5, 0.90, 1.2, 2.0, dockYaw)
    ctx.add_main_coin_line(fx * 800, 60, fz * 800, isl1X, isl1Y + 40, isl1Z, 4, 30)
    ctx.spawn_mover(isl1X - rx * (flip * 620), (floorY + isl1Y) * 0.5, isl1Z - rz * (flip * 620), 1.20, 1.20, 0, 1, 0, math.abs(isl1Y - floorY) * 0.48, 0.036, 0)
    ctx.register_poi(isl1X, isl1Y + 205, isl1Z, "Muelle Central", 6)

    -- Costa opuesta elevada
    local shoreX = basinX + fx * 1550
    local shoreZ = basinZ + fz * 1550
    local shoreY = 180
    ctx.spawn_block(shoreX, shoreY, shoreZ, 2.8, 8.0, 2.2, baseYaw)
    local sdx, sdz = shoreX - isl1X, shoreZ - isl1Z
    local sLen = math.sqrt(sdx * sdx + sdz * sdz)
    ctx.spawn_mover((isl1X + shoreX) * 0.5, (isl1Y + shoreY) * 0.5, (isl1Z + shoreZ) * 0.5, 1.35, 1.35, sdx / sLen, 0.05, sdz / sLen, 280, 0.038, 0)
    ctx.add_main_coin_line(isl1X, isl1Y + 40, isl1Z, shoreX, shoreY + 40, shoreZ, 4, 65)

    -- Islote del Faro (+230u) conectado con puente seguro desde la costa opuesta
    local faroSide = -grottoSide
    local faroX = basinX + fx * 380 + rx * (faroSide * 1400)
    local faroZ = basinZ + fz * 380 + rz * (faroSide * 1400)
    local faroY = 230
    ctx.spawn_octa(faroX, faroY, faroZ, 1.80, 8.2, baseYaw)
    ctx.register_poi(faroX, faroY + 215, faroZ, "Islote del Faro", 10)
    Setpieces.build_clean_bridge(ctx, geoRng, { x = shoreX, y = shoreY, z = shoreZ, radius = 620 }, { x = faroX, y = faroY, z = faroZ, radius = 460 }, 3, false)

    -- Peñon elevado opuesto al faro en Tier 2/3
    if tier >= 2 then
        local rockX = basinX + fx * 380 + rx * (grottoSide * 1400)
        local rockZ = basinZ + fz * 380 + rz * (grottoSide * 1400)
        local rockY = 250
        ctx.spawn_octa(rockX, rockY, rockZ, 1.75, 8.4, baseYaw)
        Setpieces.build_clean_bridge(ctx, geoRng, { x = shoreX, y = shoreY, z = shoreZ, radius = 620 }, { x = rockX, y = rockY, z = rockZ, radius = 450 }, 4, false)
        ctx.register_poi(rockX, rockY + 215, rockZ, "Penon de la Bahia", 9)
        ctx.queue_enemy(rockX, rockY, rockZ, 1.4, "ground")
    end

    if tier >= 3 then
        local atollX = faroX + rx * (faroSide * 1250)
        local atollZ = faroZ + rz * (faroSide * 1250)
        if Setpieces.in_arena_bounds(atollX, atollZ, 500) then
            ctx.spawn_block(atollX, faroY + 90, atollZ, 1.9, 6.0, 1.9, baseYaw)
            Setpieces.build_clean_bridge(ctx, geoRng, { x = faroX, y = faroY, z = faroZ, radius = 460 }, { x = atollX, y = faroY + 90, z = atollZ, radius = 470 }, 5, false)
            ctx.register_poi(atollX, faroY + 295, atollZ, "Atolon Exterior", 9)
        end
    end

    -- Ciudadela Costera
    local citX = shoreX + fx * 1350
    local citZ = shoreZ + fz * 1350
    local citY = shoreY + 140
    Setpieces.connect_hill(ctx, shoreX + fx * 540, shoreY, shoreZ + fz * 540, citX - fx * 660, citY, citZ - fz * 660, 880)
    Setpieces.spawn_star_citadel(ctx, geoRng, citX, citY, citZ, baseYaw, 680, 9.0)
end

-- ============================================================
-- 7) CIRCUITO / PISTA DE INERCIA (Escala 4..6 segmentos + desvios alcanzables)
-- ============================================================
M.REGISTRY.circuito = function(ctx, geoRng)
    local tier     = ctx.scaleTier or 1
    local yaw      = geoRng:int(-32768, 32767)
    local turnSign = geoRng:chance(0.5) and 1 or -1
    local fx, fz   = Setpieces.dir_from_yaw(yaw)

    ctx.spawn_block(fx * 540, -2, fz * 540, 1.6, 2.4, 1.0, yaw)
    local curX, curY, curZ = fx * 780, 0, fz * 780

    local segCount = 3 + tier -- 4, 5 o 6 segmentos
    local detourNames = {
        "Linea de Inercia", "Desvio del Derrape", "Curva del Impulso",
        "Atajo del Viento", "Plataforma Turbo", "Rampa del Campeon",
    }

    for seg = 1, segCount do
        local sfx, sfz, srx, srz = Setpieces.basis_from_yaw(yaw)
        local dropSy = geoRng:range(0.92, 1.25)
        local rampSz = geoRng:range(1.65, 2.05)

        local rEndX, rEndY, rEndZ = Setpieces.spawn_ramp_down(ctx, curX, curY, curZ, 1.45, dropSy, rampSz, yaw)
        ctx.add_main_coin_line(curX + sfx * 80, curY + 15, curZ + sfz * 80, rEndX, rEndY + 25, rEndZ, 4, 20)

        local gap     = geoRng:range(400, 520)
        local apexRad = 540
        local apexX   = rEndX + sfx * (gap + apexRad)
        local apexY   = rEndY - geoRng:range(35, 80)
        local apexZ   = rEndZ + sfz * (gap + apexRad)

        if not Setpieces.in_arena_bounds(apexX, apexZ, 1450)
           or not ctx.is_space_clear(apexX, apexY, apexZ, apexRad + 90, -260, 260) then
            break
        end

        ctx.spawn_octa(apexX, apexY, apexZ, apexRad / 260.0, 3.2, yaw)
        ctx.add_main_coin_line(rEndX, rEndY + 35, rEndZ, apexX - sfx * 420, apexY + 45, apexZ - sfz * 420, 3, 90)
        if seg >= 2 then
            ctx.register_poi(apexX, apexY + 205, apexZ, "Apex #" .. tostring(seg), 5)
        end

        -- Desvio lateral de riesgo-recompensa con salto garantizado (hueco ~420u desde el borde)
        local dSign = (seg % 2 == 1) and turnSign or -turnSign
        local sideX = apexX + srx * (dSign * 1120)
        local sideZ = apexZ + srz * (dSign * 1120)
        local sideY = apexY + 25
        if Setpieces.in_arena_bounds(sideX, sideZ, 600)
           and ctx.is_space_clear(sideX, sideY, sideZ, 480, -240, 240) then
            ctx.spawn_octa(sideX, sideY, sideZ, 1.65, 2.8, yaw)
            ctx.add_main_coin_line(apexX + srx * (dSign * 420), apexY + 35, apexZ + srz * (dSign * 420), sideX - srx * (dSign * 300), sideY + 45, sideZ - srz * (dSign * 300), 3, 70)
            if seg % 2 == 0 then
                ctx.queue_enemy(sideX, sideY, sideZ, 1.4, "ground")
            end
            local lbl = detourNames[((seg - 1) % #detourNames) + 1]
            ctx.register_poi(sideX, sideY + 210, sideZ, lbl, 9)
        end

        if seg % 2 == 0 then
            ctx.queue_enemy(apexX, apexY, apexZ, 1.4, "ground")
        end

        -- Curvar suavemente hacia el centro de inf_arena si nos acercamos al borde
        local nextTurn = geoRng:chance(0.65) and turnSign or -turnSign
        if math.abs(apexX) > 3600 or math.abs(apexZ) > 3600 then
            local toCenterYaw = atan2s(-apexZ, -apexX)
            local diff = wrap_s16(toCenterYaw - yaw)
            nextTurn = (diff >= 0) and 1 or -1
        end
        local turnAmt = geoRng:pick({ 0x1C00, 0x2400, 0x2C00 })
        yaw = wrap_s16(yaw + nextTurn * turnAmt)
        local nfx, nfz = Setpieces.dir_from_yaw(yaw)
        curX = apexX + nfx * (apexRad - 20)
        curY = apexY
        curZ = apexZ + nfz * (apexRad - 20)
    end

    -- Recta de impulso + rampa ascendente de lanzamiento + Meta
    local ffx, ffz = Setpieces.dir_from_yaw(yaw)
    local boostLen = 920
    ctx.spawn_block(curX + ffx * (boostLen * 0.5), curY, curZ + ffz * (boostLen * 0.5), 1.60, 2.6, boostLen / 500.0, yaw)

    local launchX, launchY, launchZ = Setpieces.spawn_ramp_up(ctx, curX + ffx * boostLen, curY, curZ + ffz * boostLen, 1.40, 1.05, 1.4, yaw)
    local metaX = launchX + ffx * 900
    local metaY = launchY + 30
    local metaZ = launchZ + ffz * 900
    ctx.spawn_octa(metaX, metaY, metaZ, 2.5, 4.0, yaw)
    ctx.add_main_coin_line(launchX, launchY + 40, launchZ, metaX - ffx * 460, metaY + 50, metaZ - ffz * 460, 4, 105)
    ctx.queue_enemy(metaX - ffx * 220, metaY, metaZ - ffz * 220, 1.5, "ground")
    ctx.register_star_spot(1, metaX, metaY + 215, metaZ, "Meta del Circuito")
end

return M
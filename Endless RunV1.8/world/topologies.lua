-- world/topologies.lua
-- Los 7 algoritmos espaciales 3D - Fase 2 pulida:
-- Tamanos variables por semilla hasta +-6500u, cierre hermetico de acantilados,
-- Ciudadela siempre interior, fosas de abismo negro (MAT_VOID) opcionales en Pradera
-- y Circuito 100% conectable sin estrellas inaccesibles.

local PRNGMod   = ER.PRNG
local Setpieces = ER.Setpieces
local wrap_s16  = PRNGMod.wrap_s16
local clamp_val = PRNGMod.clamp_val

local M = {}

local CARDINAL_YAWS = { 0, 0x4000, -0x8000, -0x4000 }

local ALIASES = {
    ["1"] = "terreno", ["plains"] = "terreno", ["pradera"] = "terreno", ["open"] = "terreno",
    ["2"] = "fortaleza", ["grid"] = "fortaleza", ["mesetas"] = "fortaleza", ["canyon"] = "fortaleza",
    ["3"] = "islas", ["archipelago"] = "islas", ["floating"] = "islas",
    ["4"] = "espiral", ["vertical"] = "espiral", ["torre"] = "espiral", ["spiral"] = "espiral",
    ["5"] = "cuevas", ["caves"] = "cuevas", ["laberinto"] = "cuevas", ["maze"] = "cuevas",
    ["6"] = "cuenca", ["agua"] = "cuenca", ["water"] = "cuenca", ["playa"] = "cuenca",
    ["7"] = "circuito", ["pista"] = "circuito", ["track"] = "circuito", ["carrera"] = "circuito",
}

M.REGISTRY = {}

function M.resolve(input)
    if not input or input == "" then return nil end
    local key = tostring(input):lower():match("^%s*(.-)%s*$")
    if key == "auto" or key == "none" or key == "reset" then return nil end
    local mapped = ALIASES[key] or key
    return M.REGISTRY[mapped] and mapped or nil
end

function M.list_ids()
    return "terreno, fortaleza, islas, espiral, cuevas, cuenca, circuito"
end

-- ============================================================
-- 1) PRADERA / TERRENO ABIERTO CON SUELO FIRME, TAMANO VARIABLE Y FOSAS DE ABISMO
-- ============================================================
M.REGISTRY.terreno = function(ctx, geoRng)
    local tier    = ctx.scaleTier or 1
    local baseYaw = geoRng:pick(CARDINAL_YAWS)
    local fx, fz, rx, rz = Setpieces.basis_from_yaw(baseYaw)
    local flip = geoRng:chance(0.5) and 1 or -1

    -- Tamano de mapa variable por semilla (de 5,550u compactos a 11,000u masivos)
    local sizePresets
    if tier == 1 then
        sizePresets = {
            { minGx = -1, maxGx = 1, minGz = -1, maxGz = 1, cell = 1900 }, -- 3x3 (5700u)
            { minGx = -1, maxGx = 1, minGz = -1, maxGz = 2, cell = 2000 }, -- 3x4 (6000x8000u)
            { minGx = -2, maxGx = 1, minGz = -1, maxGz = 2, cell = 1950 }, -- 4x4 asimetrico
        }
    elseif tier == 2 then
        sizePresets = {
            { minGx = -1, maxGx = 2, minGz = -1, maxGz = 2, cell = 2050 }, -- 4x4 (8200u)
            { minGx = -2, maxGx = 2, minGz = -1, maxGz = 2, cell = 2050 }, -- 5x4 (10250x8200u)
            { minGx = -2, maxGx = 2, minGz = -2, maxGz = 2, cell = 1950 }, -- 5x5 (9750u)
        }
    else
        sizePresets = {
            { minGx = -2, maxGx = 2, minGz = -1, maxGz = 2, cell = 2200 }, -- 5x4 grande (11000x8800u)
            { minGx = -2, maxGx = 2, minGz = -2, maxGz = 2, cell = 2150 }, -- 5x5 masivo (10750u)
        }
    end
    local cfg = geoRng:pick(sizePresets)
    local minGx, maxGx = cfg.minGx, cfg.maxGx
    local minGz, maxGz = cfg.minGz, cfg.maxGz
    local CELL = cfg.cell
    local HALF = CELL * 0.5
    local tileScale = CELL / 2000.0

    local function tile_world(gx, gz)
        return fx * (gz * CELL) + rx * (gx * CELL), fz * (gz * CELL) + rz * (gx * CELL)
    end

    -- Elegir celda de la Ciudadela estrictamente lejos de esquinas peligrosas
    local citGx = 0
    local citGz = (maxGz >= 2) and 1 or maxGz
    if maxGz >= 2 and minGz <= -1 and geoRng:chance(0.55) then
        citGz = maxGz
    end

    -- Seleccionar 1 o 2 fosas sin fondo intencionales en ~50% de mapas medianos/grandes
    local voidCells = {}
    local function tkey(gx, gz) return tostring(gx) .. "," .. tostring(gz) end
    local gridArea = (maxGx - minGx + 1) * (maxGz - minGz + 1)
    if gridArea >= 12 and geoRng:chance(0.50) then
        local pitCands = {}
        for gz = minGz, maxGz do
            for gx = minGx, maxGx do
                local isInterior = (gx > minGx and gx < maxGx and gz > minGz and gz < maxGz)
                if isInterior and not (gx == 0 and gz == 0) and not (gx == citGx and gz == citGz) then
                    table.insert(pitCands, { gx = gx, gz = gz })
                end
            end
        end
        local wantPits = (gridArea >= 20 and geoRng:chance(0.45)) and 2 or 1
        for _ = 1, wantPits do
            if #pitCands == 0 then break end
            local pickIdx = geoRng:int(1, #pitCands)
            local p = table.remove(pitCands, pickIdx)
            voidCells[tkey(p.gx, p.gz)] = p
        end
    end

    local tiles, tileList = {}, {}

    local function add_tile(gx, gz, y, tag, flat, reliefSy)
        local k = tkey(gx, gz)
        if voidCells[k] then
            -- Fosa sin fondo: plano negro absoluto debajo del killPlane (bloquea el skybox azul)
            local vx, vz = tile_world(gx, gz)
            if ctx.spawn_void_floor then
                ctx.spawn_void_floor(vx, -1650, vz, 11.5, 11.5, baseYaw)
            end
            return nil
        end
        if tiles[k] then return tiles[k] end
        local x, z = tile_world(gx, gz)
        local isSpawn = (gx == 0 and gz == 0)
        local sy = reliefSy or geoRng:range(0.75, 1.40)

        if isSpawn or flat then
            local spawnY = isSpawn and -2 or y
            local thick  = clamp_val(8.0 + (y / 100.0), 6.5, 16.0)
            ctx.spawn_block(x, spawnY, z, CELL / 500.0, thick, CELL / 500.0, baseYaw)
            sy = 0.0
        else
            local rotYaw = wrap_s16(baseYaw + geoRng:pick(CARDINAL_YAWS))
            ctx.spawn_terrain(x, y, z, tileScale, sy, tileScale, rotYaw)
        end

        local centerY = isSpawn and 0 or (flat and y or Setpieces.terrain_center_y(y, sy))
        local t = { gx = gx, gz = gz, x = x, y = y, centerY = centerY, z = z, tag = tag or "llano", flat = isSpawn or flat or false, sy = sy }
        tiles[k] = t
        table.insert(tileList, t)
        return t
    end

    local function add_meadow_slope(lowTile, highTile, width, isMain)
        if not lowTile or not highTile then return end
        local dy = highTile.y - lowTile.y
        if dy <= 15 then return end
        local dgx = highTile.gx - lowTile.gx
        local dgz = highTile.gz - lowTile.gz
        local dirX = fx * dgz + rx * dgx
        local dirZ = fz * dgz + rz * dgx
        local len = math.sqrt(dirX * dirX + dirZ * dirZ)
        if len < 0.1 then return end
        local ux, uz = dirX / len, dirZ / len

        local edgeX = highTile.x - ux * HALF
        local edgeZ = highTile.z - uz * HALF
        local run   = clamp_val(dy * 2.35, 520, 840)
        local footX = edgeX - ux * run
        local footZ = edgeZ - uz * run
        Setpieces.connect_hill(ctx, footX, lowTile.y, footZ, edgeX, highTile.y, edgeZ, width or 920)
        if isMain then
            ctx.add_main_coin_line(footX, lowTile.y + 30, footZ, edgeX + ux * 160, highTile.y + 30, edgeZ + uz * 160, 4, 30)
        end
    end

    local pattern = geoRng:int(1, 4)
    local peakTile, citTile = nil, nil

    if pattern == 1 then
        -- Arquetipo A: Gran Montana y Valle Lateral
        for gz = minGz, maxGz do
            for gx = minGx, maxGx do
                local y, tag, flat = 0, "pradera", false
                if gx == citGx and gz == citGz then
                    y = (citGz >= 2) and 360 or 180; tag = "ciudadela"; flat = true
                elseif gx == flip and gz == maxGz then
                    y = 320; tag = "cima"
                elseif (gx == flip and gz == 1) or (gx == -flip and gz == maxGz) then
                    y = 180; tag = "ladera"
                elseif gx == 0 and gz == 1 then
                    y = 180; tag = "sendero"
                elseif gx == -flip and (gz == 0 or gz == 1) then
                    y = -180; tag = "valle"
                elseif math.abs(gx) == 2 and gz >= 1 then
                    y = (gx == flip * 2) and 320 or 160; tag = "risco"
                end
                add_tile(gx, gz, y, tag, flat)
            end
        end
        peakTile = tiles[tkey(flip, maxGz)] or tiles[tkey(flip, 1)]
        citTile  = tiles[tkey(citGx, citGz)]

    elseif pattern == 2 then
        -- Arquetipo B: Canon Fluvial con mesetas y puente
        for gz = minGz, maxGz do
            for gx = minGx, maxGx do
                local y, tag, flat = 0, "pradera", false
                if gx == citGx and gz == citGz then
                    y = (citGz >= 2) and 340 or 170; tag = "ciudadela"; flat = true
                elseif gx == 0 and gz == 1 then
                    y = -190; tag = "cauce"
                elseif math.abs(gx) == 1 and gz >= 1 then
                    y = (gz == 1) and 170 or 340
                    tag = (gx == flip) and "meseta_este" or "meseta_oeste"
                elseif math.abs(gx) == 2 and gz >= 1 then
                    y = (gz == maxGz) and 440 or 200; tag = "risco"
                end
                add_tile(gx, gz, y, tag, flat)
            end
        end
        local west, east = tiles[tkey(-flip, 1)], tiles[tkey(flip, 1)]
        if west and east then
            Setpieces.connect_bridge(ctx, west.x + rx * (flip * HALF), 170, west.z + rz * (flip * HALF), east.x - rx * (flip * HALF), 170, east.z - rz * (flip * HALF), 520)
            ctx.register_red_coin_hint((west.x + east.x) * 0.5, 285, (west.z + east.z) * 0.5, "Puente del Cauce", 10)
            if tiles[tkey(0, 1)] then
                ctx.register_secret_hint(tiles[tkey(0, 1)].x, -80, tiles[tkey(0, 1)].z, "Bajo el Puente", 10)
            end
        end
        peakTile = tiles[tkey(flip * 2, maxGz)] or tiles[tkey(flip, maxGz)]
        citTile  = tiles[tkey(citGx, citGz)]

    elseif pattern == 3 then
        -- Arquetipo C: Anfiteatro Natural rodeando cuenca honda
        for gz = minGz, maxGz do
            for gx = minGx, maxGx do
                local distM = math.max(math.abs(gx), math.abs(gz - 1))
                local y, tag, flat = 0, "pradera", false
                if gx == citGx and gz == citGz then
                    y = (citGz >= 2) and 340 or 180; tag = "ciudadela"; flat = true
                elseif gx == 0 and gz == 1 then
                    y = -180; tag = "anfiteatro"
                elseif distM == 1 and gz >= 1 then
                    y = 180; tag = "grada"
                elseif distM >= 2 and gz >= 0 then
                    y = 320; tag = "corona"
                end
                if gx == 0 and gz == 0 then y = 0; tag = "entrada" end
                add_tile(gx, gz, y, tag, flat)
            end
        end
        peakTile = tiles[tkey(flip * 2, maxGz)] or tiles[tkey(flip, maxGz)]
        citTile  = tiles[tkey(citGx, citGz)]

    else
        -- Arquetipo D: Pradera Escalonada
        for gz = minGz, maxGz do
            for gx = minGx, maxGx do
                local baseStep = math.max(0, gz) * 165
                local sideOff  = (gx == flip * 2) and 160 or ((gx == -flip * 2) and -160 or 0)
                local y = clamp_val(baseStep + sideOff, -160, 480)
                local isCit = (gx == citGx and gz == citGz)
                if gx == 0 and gz == 0 then y = 0 end
                add_tile(gx, gz, y, isCit and "ciudadela" or ((gz >= 2) and "terraza_alta" or "pradera"), isCit)
            end
        end
        peakTile = tiles[tkey(flip * 2, maxGz)] or tiles[tkey(flip, maxGz)]
        citTile  = tiles[tkey(citGx, citGz)]
    end

    -- Conectar automaticamente los desniveles adyacentes con colinas caminables
    for _, a in ipairs(tileList) do
        local nbDirs = { { 1, 0 }, { 0, 1 } }
        for _, d in ipairs(nbDirs) do
            local b = tiles[tkey(a.gx + d[1], a.gz + d[2])]
            if b then
                local diff = math.abs(b.y - a.y)
                if diff >= 120 and diff <= 260 then
                    local lowT  = (a.y < b.y) and a or b
                    local highT = (a.y < b.y) and b or a
                    add_meadow_slope(lowT, highT, 860, (lowT.gx == 0 or highT.gx == 0))
                end
            end
        end
    end

    -- Puentes sobre cualquier fosa de abismo negro (para cruzarlas con tension)
    for _, pit in pairs(voidCells) do
        local leftT  = tiles[tkey(pit.gx - 1, pit.gz)]
        local rightT = tiles[tkey(pit.gx + 1, pit.gz)]
        local backT  = tiles[tkey(pit.gx, pit.gz - 1)]
        local frontT = tiles[tkey(pit.gx, pit.gz + 1)]
        local px, pz = tile_world(pit.gx, pit.gz)
        if leftT and rightT and math.abs(leftT.y - rightT.y) <= 90 then
            local by = math.max(leftT.y, rightT.y)
            Setpieces.connect_bridge(ctx, leftT.x + rx * HALF, by, leftT.z + rz * HALF, rightT.x - rx * HALF, by, rightT.z - rz * HALF, 400)
            ctx.register_red_coin_hint(px, by + 135, pz, "Puente del Abismo", 10)
        elseif backT and frontT and math.abs(backT.y - frontT.y) <= 90 then
            local by = math.max(backT.y, frontT.y)
            Setpieces.connect_bridge(ctx, backT.x + fx * HALF, by, backT.z + fz * HALF, frontT.x - fx * HALF, by, frontT.z - fz * HALF, 400)
            ctx.register_red_coin_hint(px, by + 135, pz, "Puente del Abismo", 10)
        end
    end

    -- Cierre perimetral hermetico
    Setpieces.build_grounded_perimeter(ctx, minGx, maxGx, minGz, maxGz, CELL, baseYaw, function(gx, gz)
        local t = tiles[tkey(gx, gz)]
        return t and t.y or 0
    end, { sy = 1.25 })

    -- Hitos escenicos
    local ruinTile = tiles[tkey(-flip, 0)] or tiles[tkey(flip, 0)]
    if ruinTile and ruinTile ~= citTile then
        Setpieces.spawn_pillar_ruins(ctx, ruinTile.x - rx * (flip * 320), ruinTile.y, ruinTile.z - rz * (flip * 320), baseYaw, 3, 440, 0.50, 0.28)
    end

    if peakTile and peakTile ~= citTile then
        ctx.spawn_octa(peakTile.x, peakTile.centerY + 140, peakTile.z, 1.45, 2.8, baseYaw)
        ctx.register_poi(peakTile.x, peakTile.centerY + 330, peakTile.z, "Cima de la Pradera", 10)
        ctx.register_red_coin_hint(peakTile.x + rx * 280, peakTile.centerY + 230, peakTile.z + rz * 280, "Mirador Alto", 9)
    end

    if tier >= 2 then
        local skyBase = tiles[tkey(-flip, 1)] or tiles[tkey(0, 1)]
        if skyBase and skyBase ~= citTile then
            local skyY = skyBase.centerY + 540
            local skyX = skyBase.x - rx * (flip * 260)
            local skyZ = skyBase.z - rz * (flip * 260)
            ctx.spawn_octa(skyX, skyY, skyZ, 2.0, 2.2, baseYaw)
            ctx.spawn_mover(skyBase.x + rx * (flip * 380), skyBase.centerY + 270, skyBase.z + rz * (flip * 380), 1.30, 1.30, 0, 1, 0, 270, 0.036, 0)
            ctx.register_poi(skyX, skyY + 210, skyZ, "Isla sobre la Pradera", 10)
            ctx.register_secret_hint(skyX + fx * 250, skyY + 120, skyZ + fz * 250, "Nube de la Pradera", 9)
            ctx.queue_enemy(skyX, skyY, skyZ, 1.4, "ground")
        end
    end

    local poiNames = {
        "Valle del Puente", "Colina del Viento", "Ruinas del Campo", "Pradera Baja",
        "Mirador del Risco", "Sendero del Sol", "Meseta del Sur", "Claro del Horizonte",
        "Terraza de Piedra", "Borde del Acantilado",
    }
    local pIdx = 1
    for _, t in ipairs(tileList) do
        if not (t.gx == 0 and t.gz == 0) and t ~= citTile then
            if geoRng:chance(0.45) then
                ctx.queue_enemy(t.x, t.centerY, t.z, 1.5, "ground")
            end
            if geoRng:chance(0.48) then
                local px = t.x + rx * (flip * 520)
                local pz = t.z - fx * 380
                ctx.queue_prop(px, t.y, pz, (pIdx % 3 == 0) and "sign" or "crate_small", baseYaw)
            end
            if t ~= peakTile and (t.tag == "valle" or t.tag == "cauce" or t.tag == "risco" or t.tag == "corona" or t.tag == "anfiteatro" or geoRng:chance(0.40)) then
                local lbl = poiNames[((pIdx - 1) % #poiNames) + 1]
                pIdx = pIdx + 1
                ctx.register_poi(t.x, t.centerY + 205, t.z, lbl, (t.y >= 300 or t.y < 0) and 8 or 6)
                if pIdx % 2 == 0 then
                    ctx.register_red_coin_hint(t.x + rx * 380, t.y + 100, t.z + rz * 380, lbl, 7)
                else
                    ctx.register_secret_hint(t.x - rx * 420, t.y + 115, t.z - rz * 420, lbl, 7)
                end
            end
        end
    end

    -- Ciudadela compacta desplazada ligeramente hacia el interior si esta en el borde norte
    local anchor = citTile or tiles[tkey(0, maxGz)] or tiles[tkey(0, 0)]
    local inwardOff = (anchor.gz == maxGz) and -180 or 0
    local citYaw = wrap_s16(baseYaw + 0x8000)
    Setpieces.spawn_star_citadel(ctx, geoRng, anchor.x + fx * inwardOff, anchor.y, anchor.z + fz * inwardOff, citYaw, 560, 9.0, { compact = true })
end

-- ============================================================
-- 2) FORTALEZA / CUADRICULA 3D CON VALLE ENVOLVENTE Y TAMANO VARIABLE
-- ============================================================
M.REGISTRY.fortaleza = function(ctx, geoRng)
    local tier    = ctx.scaleTier or 1
    local baseYaw = geoRng:pick(CARDINAL_YAWS)
    local fx, fz, rx, rz = Setpieces.basis_from_yaw(baseYaw)
    local flip = geoRng:chance(0.5) and 1 or -1

    local CELL   = geoRng:pick({ 1050, 1150, 1220 })
    local HALF   = CELL * 0.5
    local S_FULL = CELL / 500.0

    local function grid_pos(gx, gz)
        return fx * (gz * CELL) + rx * (gx * CELL), fz * (gz * CELL) + rz * (gx * CELL)
    end

    local cells = {}
    local minF = { x = -900, z = -900 }
    local maxF = { x =  900, z =  900 }
    local function ckey(gx, gz) return tostring(gx) .. "," .. tostring(gz) end

    local function place_cell(gx, gz, y, thick, sx, sz)
        local x, z = grid_pos(gx, gz)
        if not Setpieces.in_arena_bounds(x, z, 1100) then return nil end
        ctx.spawn_block(x, y, z, sx or S_FULL, thick or 8.0, sz or S_FULL, baseYaw)
        local rec = { gx = gx, gz = gz, x = x, y = y, z = z }
        cells[ckey(gx, gz)] = rec
        -- Registrar extension en coordenadas locales (gx*CELL, gz*CELL) para envolver con el valle
        local lx, lz = gx * CELL, gz * CELL
        if lx - HALF < minF.x then minF.x = lx - HALF end
        if lx + HALF > maxF.x then maxF.x = lx + HALF end
        if lz - HALF < minF.z then minF.z = lz - HALF end
        if lz + HALF > maxF.z then maxF.z = lz + HALF end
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
        local run = clamp_val(dy * 2.05, 460, 680)
        local footX = edgeX - ux * run
        local footZ = edgeZ - uz * run
        Setpieces.connect_ramp(ctx, footX, lowCell.y, footZ, edgeX, highCell.y, edgeZ, width or 460)
    end

    -- Puente de entrada + rampa de retorno desde el foso exterior (-240)
    Setpieces.connect_bridge(ctx, fx * 340, 0, fz * 340, fx * (CELL - HALF), 0, fz * (CELL - HALF), 460)
    Setpieces.connect_ramp(ctx, rx * (flip * 1150), -240, rz * (flip * 1150), rx * (flip * 350), 0, rz * (flip * 350), 460)
    ctx.add_main_coin_line(fx * 280, 30, fz * 280, fx * (CELL - 150), 30, fz * (CELL - 150), 3, 25)

    local layout = geoRng:int(1, 3)
    local bastionCell = nil

    if layout == 1 then
        local c01 = place_cell(0, 1, 0, 7.5)
        local cL1 = place_cell(-flip, 1, 0, 7.5)
        local cR1 = place_cell(flip, 1, 0, 7.5)
        local c02 = place_cell(0, 2, 0, 7.5)
        local cL2 = place_cell(-flip, 2, 0, 7.5)
        local cR2 = place_cell(flip, 2, 0, 7.5)
        ctx.queue_enemy(c02.x, 0, c02.z, 1.5, "ground")
        ctx.queue_prop(cL1.x - rx * (flip * 240), 0, cL1.z - rz * (flip * 240), "crate", baseYaw)

        local wL1 = place_cell(-flip * 2, 1, 220, 10.0)
        local wL2 = place_cell(-flip * 2, 2, 220, 10.0)
        local wL3 = place_cell(-flip * 2, 3, 220, 10.0)
        ramp_between_cells(cL1, wL1, 460)
        ctx.register_poi(wL2.x, 425, wL2.z, "Muralla Oeste", 7)
        ctx.register_red_coin_hint(wL1.x, 325, wL1.z, "Almena Oeste", 8)

        local wR1 = place_cell(flip * 2, 1, 220, 10.0)
        local wR2 = place_cell(flip * 2, 2, 220, 10.0)
        local wR3 = place_cell(flip * 2, 3, 220, 10.0)
        ramp_between_cells(cR2, wR2, 460)
        ctx.register_poi(wR2.x, 425, wR2.z, "Muralla Este", 7)
        ctx.register_red_coin_hint(wR1.x, 325, wR1.z, "Almena Este", 8)
        ctx.queue_enemy(wR3.x, 220, wR3.z, 1.4, "ground")

        Setpieces.connect_bridge(ctx, wL3.x + rx * (flip * HALF), 220, wL3.z + rz * (flip * HALF), wR3.x - rx * (flip * HALF), 220, wR3.z - rz * (flip * HALF), 520)
        local p03 = place_cell(0, 3, 220, 2.2, 1.6, 1.5)
        ctx.add_main_coin_line(wL3.x, 250, wL3.z, p03.x, 250, p03.z, 4, 25)
        ctx.register_red_coin_hint(p03.x, 330, p03.z, "Puente de Almenas", 9)

        local sub = place_cell(0, 3, -150, 3.0, 1.75, 1.5)
        Setpieces.connect_ramp(ctx, c02.x + fx * 150, 0, c02.z + fz * 150, sub.x - fx * 390, -150, sub.z - fz * 390, 420)
        ctx.register_poi(sub.x, 55, sub.z, "Boveda del Patio", 9)
        ctx.register_secret_hint(sub.x, -40, sub.z, "Cripta del Patio", 9)

        local tw = place_cell(-flip * 2, 4, 440, 12.0, 1.9, 1.9)
        if tw then
            ramp_between_cells(wL3, tw, 450)
            ctx.register_poi(tw.x, 645, tw.z, "Torreon Norte", 10)
            ctx.queue_prop(tw.x, 440, tw.z, "flame_red", baseYaw)
        end

        local b4 = place_cell(0, 4, 380, 9.5, 2.0, 2.0)
        if b4 then
            ramp_between_cells(p03, b4, 460)
            ctx.queue_enemy(b4.x, 380, b4.z, 1.5, "ground")
        end

        if tier >= 2 then
            local twR = place_cell(flip * 2, 4, 440, 12.0, 1.9, 1.9)
            if twR then
                ramp_between_cells(wR3, twR, 450)
                ctx.register_poi(twR.x, 645, twR.z, "Torreon del Vigia", 9)
                ctx.register_secret_hint(twR.x, 555, twR.z, "Atalaya Oriental", 9)
            end
            local sWing = place_cell(flip * 2, 0, 220, 10.0)
            if sWing then ctx.register_poi(sWing.x, 425, sWing.z, "Baluarte Sur", 8) end
        end
        bastionCell = b4 or p03

    elseif layout == 2 then
        local c01 = place_cell(0, 1, 0, 7.5)
        local c11 = place_cell(flip, 1, 0, 7.5)
        local c21 = place_cell(flip * 2, 1, 200, 9.5)
        ramp_between_cells(c11, c21, 460)
        ctx.queue_enemy(c11.x, 0, c11.z, 1.4, "ground")

        local c22 = place_cell(flip * 2, 2, 200, 9.5)
        local c23 = place_cell(flip * 2, 3, 400, 11.5)
        ramp_between_cells(c22, c23, 460)
        ctx.register_poi(c22.x, 405, c22.z, "Patio de Armas", 7)
        ctx.register_red_coin_hint(c21.x, 305, c21.z, "Rampa del Cuartel", 8)

        local c13 = place_cell(flip, 3, 400, 6.5)
        local c03 = place_cell(0, 3, 400, 10.0)
        ctx.add_main_coin_line(c23.x, 425, c23.z, c03.x, 425, c03.z, 4, 25)
        ctx.queue_enemy(c13.x, 400, c13.z, 1.5, "ground")

        local v1 = place_cell(-flip, 1, -150, 5.5)
        local v2 = place_cell(-flip, 2, -150, 5.5)
        ramp_between_cells(v1, c01, 450)
        ctx.register_poi(v2.x, 55, v2.z, "Camara Hundida", 9)
        ctx.register_secret_hint(v2.x, -40, v2.z, "Foso Oeste", 9)

        local tw = place_cell(flip * 2, 4, 600, 13.5, 1.9, 1.9)
        if tw then
            ramp_between_cells(c23, tw, 450)
            ctx.register_poi(tw.x, 805, tw.z, "Torre del Homenaje", 10)
            ctx.register_red_coin_hint(tw.x, 705, tw.z, "Cima del Homenaje", 9)
        end

        local midPillar = place_cell(0, 2, 200, 9.0, 1.35, 1.35)
        if midPillar then
            ctx.spawn_pillar(midPillar.x - fx * 320, 0, midPillar.z - fz * 320, 0.95, 0.65, baseYaw)
            ctx.register_poi(midPillar.x, 405, midPillar.z, "Pilar Central", 7)
            ctx.register_secret_hint(midPillar.x, 315, midPillar.z, "Atajo del Pilar", 8)
        end

        if tier >= 2 then
            local v3 = place_cell(-flip, 3, 40, 6.5)
            if v3 then
                ramp_between_cells(v2, v3, 450)
                ctx.register_poi(v3.x, 245, v3.z, "Galeria del Foso", 8)
            end
            local extW = place_cell(-flip * 2, 2, 40, 7.5)
            if extW then
                ramp_between_cells(v2, extW, 450)
                ctx.register_poi(extW.x, 245, extW.z, "Bastion Oculto", 9)
                ctx.queue_prop(extW.x, 40, extW.z, "metal_box", baseYaw)
            end
        end
        bastionCell = c03

    else
        local c01 = place_cell(0, 1, 0, 7.5)
        local l1 = place_cell(-flip, 1, 180, 9.0)
        local l2 = place_cell(-flip, 2, 180, 9.0)
        local l3 = place_cell(-flip, 3, 360, 11.0)
        ramp_between_cells(c01, l1, 460)
        ramp_between_cells(l2, l3, 460)
        ctx.register_poi(l2.x, 385, l2.z, "Almena Izquierda", 7)
        ctx.register_red_coin_hint(l1.x, 285, l1.z, "Bastion Izquierdo", 8)

        local r1 = place_cell(flip, 1, 180, 9.0)
        local r2 = place_cell(flip, 2, 360, 11.0)
        local r3 = place_cell(flip, 3, 360, 11.0)
        ramp_between_cells(c01, r1, 460)
        ramp_between_cells(r1, r2, 460)
        ctx.queue_enemy(r2.x, 360, r2.z, 1.4, "ground")
        ctx.register_poi(r2.x, 565, r2.z, "Almena Derecha", 7)
        ctx.register_red_coin_hint(r1.x, 285, r1.z, "Bastion Derecho", 8)

        local pit = place_cell(0, 2, -150, 5.0)
        ramp_between_cells(pit, c01, 450)
        ctx.register_poi(pit.x, 55, pit.z, "Foso Central", 9)
        ctx.register_secret_hint(pit.x, -40, pit.z, "Fondo del Foso", 9)

        local b3 = place_cell(0, 3, 360, 10.0)
        ctx.add_main_coin_line(l3.x, 385, l3.z, b3.x, 385, b3.z, 4, 25)
        ctx.queue_enemy(b3.x, 360, b3.z, 1.5, "ground")

        local tw = place_cell(flip * 2, 3, 560, 12.5, 1.9, 1.9)
        if tw then
            ramp_between_cells(r3, tw, 450)
            ctx.register_poi(tw.x, 765, tw.z, "Torreon Oriental", 10)
        end

        if tier >= 2 then
            local twL = place_cell(-flip * 2, 3, 560, 12.5, 1.9, 1.9)
            if twL then
                ramp_between_cells(l3, twL, 450)
                ctx.register_poi(twL.x, 765, twL.z, "Torreon Occidental", 9)
            end
        end
        bastionCell = b3
    end

    -- Ciudadela compacta coronando el bastion principal + envolvente garantizado del valle
    Setpieces.spawn_star_citadel(ctx, geoRng, bastionCell.x, bastionCell.y, bastionCell.z, wrap_s16(baseYaw + 0x8000), 560, 10.0, { compact = true })
    local citLz = bastionCell.gz * CELL + 950
    if citLz > maxF.z then maxF.z = citLz end

    local VALLEY_CELL = 2100
    local vScale = VALLEY_CELL / 2000.0
    local vMinGx = clamp_val(math.floor((minF.x - 500) / VALLEY_CELL), -2, -1)
    local vMaxGx = clamp_val(math.ceil((maxF.x + 500) / VALLEY_CELL),   1,  2)
    local vMinGz = clamp_val(math.floor((minF.z - 500) / VALLEY_CELL), -1, -1)
    local vMaxGz = clamp_val(math.ceil((maxF.z + 500) / VALLEY_CELL),   2,  3)
    -- Ajustar si vMaxGz == 3 para no acercarse demasiado a +-6950
    if vMaxGz == 3 and VALLEY_CELL > 1950 then
        VALLEY_CELL = 1950
        vScale = VALLEY_CELL / 2000.0
    end

    for vgz = vMinGz, vMaxGz do
        for vgx = vMinGx, vMaxGx do
            local vx = fx * (vgz * VALLEY_CELL) + rx * (vgx * VALLEY_CELL)
            local vz = fz * (vgz * VALLEY_CELL) + rz * (vgx * VALLEY_CELL)
            ctx.spawn_terrain(vx, -240, vz, vScale, 0.55, vScale, wrap_s16(baseYaw + geoRng:pick(CARDINAL_YAWS)))
        end
    end
    Setpieces.build_grounded_perimeter(ctx, vMinGx, vMaxGx, vMinGz, vMaxGz, VALLEY_CELL, baseYaw, function()
        return -240
    end, { sy = 1.35 })
end

-- ============================================================
-- 3) ARCHIPIELAGO FLOTANTE (Amplia dispersion +-6200u + saltos de habilidad)
-- ============================================================
M.REGISTRY.islas = function(ctx, geoRng)
    local tier     = ctx.scaleTier or 1
    local turnSign = geoRng:chance(0.5) and 1 or -1
    local curYaw   = geoRng:int(-32768, 32767)
    local spawnNode = { x = 0, y = 0, z = 0, radius = 380, yaw = curYaw }

    local spine = { spawnNode }
    local spineCount = 4 + tier

    local prev = spawnNode
    for i = 1, spineCount do
        local turnDelta = (i == 1) and 0 or geoRng:pick({ -0x2400, -0x1400, 0, 0x1400, 0x2400 })
        local tryYaw = wrap_s16(curYaw + turnDelta)
        local rad = geoRng:int(480, 680)
        local gap = geoRng:range(780, 1040)
        local dy  = geoRng:range(95, 220) * (geoRng:chance(0.76) and 1 or -0.58)

        local placed = nil
        for attempt = 1, 8 do
            local ang = wrap_s16(tryYaw + (attempt - 1) * turnSign * 0x1800)
            local ux, uz = Setpieces.dir_from_yaw(ang)
            local dist = prev.radius + rad + gap
            local nx = prev.x + ux * dist
            local nz = prev.z + uz * dist
            local ny = clamp_val(prev.y + dy, -360, 1450)
            if Setpieces.in_arena_bounds(nx, nz, rad + 850)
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
            if geoRng:chance(0.72) then
                ctx.queue_enemy(placed.x, placed.y, placed.z, 1.4, "ground")
            end
            if i == 2 or i == 4 then
                ctx.spawn_pillar(placed.x + 190, placed.y, placed.z - 190, 0.85, 0.55, placed.yaw)
                ctx.register_secret_hint(placed.x + 190, placed.y + 425, placed.z - 190, "Pilar Aereo", 9)
            end
            if i >= 2 then
                ctx.register_poi(placed.x, placed.y + 205, placed.z, "Isla del Camino #" .. tostring(i), 5)
            end
            table.insert(spine, placed)
            prev = placed
        end
    end

    local branchNames = {
        "Isla del Atajo", "Atolon Remoto", "Cayo del Viento", "Pena Flotante",
        "Islote de las Nubes", "Archipielago Exterior", "Risco del Cielo", "Mirador Aereo",
    }
    local maxBranches = 3 + tier * 2
    local bCount = 0

    for i = 2, #spine do
        local anchor = spine[i]
        for sidePass = 1, 2 do
            if bCount >= maxBranches then break end
            if sidePass == 2 and tier == 1 then break end
            local sideSign = ((i + sidePass) % 2 == 0) and turnSign or -turnSign
            local branchYaw = wrap_s16(anchor.yaw + sideSign * geoRng:int(0x2800, 0x3C00))
            local bx, bz = Setpieces.dir_from_yaw(branchYaw)
            local bRad = geoRng:int(440, 560)
            local bGap = geoRng:range(740, 960)
            local bX = anchor.x + bx * (anchor.radius + bRad + bGap)
            local bZ = anchor.z + bz * (anchor.radius + bRad + bGap)
            local bY = anchor.y + geoRng:range(95, 220) * (geoRng:chance(0.75) and 1 or -0.6)

            if Setpieces.in_arena_bounds(bX, bZ, bRad + 380)
               and ctx.is_space_clear(bX, bY, bZ, bRad + 160, -350, 350) then
                bCount = bCount + 1
                local bNode = { x = bX, y = bY, z = bZ, radius = bRad, yaw = branchYaw }
                ctx.spawn_octa(bX, bY, bZ, bRad / 260.0, 3.0, branchYaw)
                Setpieces.build_clean_bridge(ctx, geoRng, anchor, bNode, bCount + 1, false)
                ctx.queue_enemy(bX, bY, bZ, 1.4, "ground")
                local lbl = branchNames[((bCount - 1) % #branchNames) + 1]
                ctx.register_poi(bX, bY + 210, bZ, lbl, 9)
                ctx.register_red_coin_hint(bX, bY + 105, bZ, lbl, 8)

                local extRad = 450
                local extX = bX + bx * (bRad + extRad + 740)
                local extZ = bZ + bz * (bRad + extRad + 740)
                local extY = bY + geoRng:range(85, 185)
                if (tier >= 2 or geoRng:chance(0.50))
                   and Setpieces.in_arena_bounds(extX, extZ, extRad + 350)
                   and ctx.is_space_clear(extX, extY, extZ, extRad + 150, -350, 350) then
                    local extNode = { x = extX, y = extY, z = extZ, radius = extRad, yaw = branchYaw }
                    ctx.spawn_block(extX, extY, extZ, 1.75, 3.0, 1.75, branchYaw)
                    Setpieces.build_clean_bridge(ctx, geoRng, bNode, extNode, bCount + 2, false)
                    ctx.register_poi(extX, extY + 210, extZ, "Confines de " .. lbl, 10)
                    ctx.register_secret_hint(extX, extY + 115, extZ, "Borde de " .. lbl, 9)
                end
            end
        end
    end

    local last = spine[#spine]
    local citRad, citGap, citYaw, cit = 660, 800, curYaw, nil
    for attempt = 1, 8 do
        local ang = wrap_s16(curYaw + (attempt - 1) * turnSign * 0x1800)
        local ux, uz = Setpieces.dir_from_yaw(ang)
        local cx = last.x + ux * (last.radius + citRad + citGap)
        local cz = last.z + uz * (last.radius + citRad + citGap)
        local cy = last.y + 190
        if Setpieces.in_arena_bounds(cx, cz, 1200) and ctx.is_space_clear(cx, cy, cz, citRad + 120, -350, 350) then
            cit = { x = cx, y = cy, z = cz, radius = citRad, yaw = ang }
            citYaw = ang
            break
        end
    end
    if not cit then
        local ux, uz = Setpieces.dir_from_yaw(curYaw)
        cit = {
            x = clamp_val(last.x + ux * (last.radius + citRad + 660), -5400, 5400),
            y = last.y + 190,
            z = clamp_val(last.z + uz * (last.radius + citRad + 660), -5400, 5400),
            radius = citRad,
            yaw = curYaw,
        }
    end
    Setpieces.build_clean_bridge(ctx, geoRng, last, cit, 5, false)
    Setpieces.spawn_star_citadel(ctx, geoRng, cit.x, cit.y, cit.z, citYaw, cit.radius, 4.2)
end

-- ============================================================
-- 4) ASCENSO VERTICAL / ESPIRAL
-- ============================================================
M.REGISTRY.espiral = function(ctx, geoRng)
    local tier     = ctx.scaleTier or 1
    local startYaw = geoRng:int(-32768, 32767)
    local turnSign = geoRng:chance(0.5) and 1 or -1
    local fx, fz   = Setpieces.dir_from_yaw(startYaw)

    local style      = geoRng:int(1, 3)
    local centerDist = (style == 2) and 1680 or 1480
    local cx = fx * centerDist
    local cz = fz * centerDist

    local totalSteps = 12 + tier * 3
    local stepH      = (style == 3) and 195 or 180
    local topHeight  = totalSteps * stepH
    local stepAngle  = (style == 2) and 0x1500 or geoRng:int(0x1680, 0x1B00)
    local baseOrbit  = (style == 2) and 1260 or 1080

    Setpieces.connect_bridge(ctx, fx * 340, 0, fz * 340, cx - fx * 1050, 0, cz - fz * 1050, 440)
    ctx.spawn_octa(cx, 0, cz, (style == 2) and 5.2 or 4.5, 6.0, startYaw)
    ctx.register_poi(cx - fx * 360, 200, cz - fz * 360, "Base de la Torre", 5)

    local coreSy = clamp_val((topHeight + 160) / 120.0, 15.0, 36.0)
    ctx.spawn_octa(cx, topHeight, cz, (style == 2) and 2.35 or 2.0, coreSy, startYaw)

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
        local orbitR = baseOrbit + (isCatchTier and 55 or geoRng:range(-35, 70))
        local px = cx + ax * orbitR
        local py = s * stepH
        local pz = cz + az * orbitR

        if isCatchTier then
            ctx.spawn_octa(px, py, pz, 1.90, 2.8, ang)
            ctx.queue_enemy(px, py, pz, 1.4, "ground")
            ctx.register_poi(px, py + 205, pz, "Descanso #" .. tostring(s // 4), 6)
            ctx.register_red_coin_hint(px, py + 110, pz, "Descanso #" .. tostring(s // 4), 8)
        elseif style == 2 and (s % 3 == 1) then
            ctx.spawn_block(px, py, pz, 1.48, 2.4, 1.48, ang)
            if s > 1 then
                local ddx, ddz = px - prevX, pz - prevZ
                local dd = math.sqrt(ddx * ddx + ddz * ddz)
                if dd > 420 then
                    local ux, uz = ddx / dd, ddz / dd
                    Setpieces.connect_ramp(ctx, prevX + ux * 260, prevY, prevZ + uz * 260, px - ux * 280, py, pz - uz * 280, 410)
                end
            end
        elseif (s == 3 or s == 9 or s == 15) and (not hasBalcony) and geoRng:chance(0.70) then
            local sp = ctx.spawn_spinner(px, py, pz, 1.10, 0.90, ang, turnSign * geoRng:int(115, 160))
            if not sp then
                ctx.spawn_block(px, py, pz, 1.32, 2.2, 1.32, ang)
            end
        elseif s == 6 or s == 14 then
            ctx.spawn_mover(px, py, pz, 1.28, 1.28, 0, 1, 0, stepH * 0.94, 0.042, 0)
        else
            local sc = geoRng:range(1.22, 1.44)
            ctx.spawn_block(px, py, pz, sc, 2.2, sc, ang)
            if s % 2 == 1 then
                ctx.add_main_coin_line(prevX, prevY + 25, prevZ, px, py + 25, pz, 3, 75)
            end
        end

        if (not hasBalcony) and ((style == 3 and s % 4 == 2) or (style ~= 3 and (s == 2 or s == 7 or s == 13))) then
            local wx = cx + ax * (orbitR + 370)
            local wz = cz + az * (orbitR + 370)
            ctx.spawn_pillar(wx, py, wz, 0.95, 0.85, ang)
            ctx.register_secret_hint(wx, py + 580, wz, "Columna de Atajo", 9)
        end

        if hasBalcony then
            balconyCount = balconyCount + 1
            local balR = orbitR + 960
            local balX = cx + ax * balR
            local balZ = cz + az * balR
            local balY = py + 20
            ctx.spawn_octa(balX, balY, balZ, 1.70, 2.4, ang)
            Setpieces.connect_bridge(ctx, cx + ax * (orbitR + 220), py, cz + az * (orbitR + 220), balX - ax * 360, balY, balZ - az * 360, 340)
            local lbl = balNames[((balconyCount - 1) % #balNames) + 1]
            ctx.register_poi(balX, balY + 210, balZ, lbl, 9)
            ctx.register_red_coin_hint(balX, balY + 110, balZ, lbl, 9)
        end

        if s == totalSteps - 2 then
            ctx.queue_enemy(px, py + 200, pz, 1.0, "air")
        end

        prevX, prevY, prevZ = px, py, pz
    end

    ctx.add_main_coin_line(prevX, prevY + 30, prevZ, cx, topHeight + 40, cz, 4, 85)
    ctx.register_star_spot(1, cx, topHeight + 210, cz, "Cima de la Espiral")
end

-- ============================================================
-- 5) CUEVAS / LABERINTO
-- ============================================================
M.REGISTRY.cuevas = function(ctx, geoRng)
    local tier    = ctx.scaleTier or 1
    local baseYaw = geoRng:pick(CARDINAL_YAWS)
    local fx, fz, rx, rz, leftYaw, rightYaw = Setpieces.basis_from_yaw(baseYaw)
    local backYaw = wrap_s16(baseYaw + 0x8000)

    local STEP       = 2300
    local ROOM_HALF  = 780
    local TUNNEL_LEN = STEP - (ROOM_HALF * 2)
    local ROOM_H     = 660
    local HUB_DIST   = 1600

    local rooms, roomList, edges, edgeSet = {}, {}, {}, {}
    local function rkey(gx, gz) return tostring(gx) .. "," .. tostring(gz) end

    local function room_center(gx, gz)
        local originX, originZ = fx * HUB_DIST, fz * HUB_DIST
        return originX + fx * (gz * STEP) + rx * (gx * STEP),
               originZ + fz * (gz * STEP) + rz * (gx * STEP)
    end

    local function can_place_room(gx, gz)
        if rooms[rkey(gx, gz)] then return false end
        if gx == 0 and gz < 0 then return false end
        if math.abs(gx) > 2 or gz < -1 or gz > 2 then return false end
        local cx, cz = room_center(gx, gz)
        return Setpieces.in_arena_bounds(cx, cz, ROOM_HALF + 320)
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
        local dgx, dgz = b.gx - a.gx, b.gz - a.gz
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
        { dgx = 0, dgz = 1 }, { dgx = 1, dgz = 0 },
        { dgx = -1, dgz = 0 }, { dgx = 0, dgz = -1 },
    }

    local hub = add_room(0, 0, 0, "hub")
    hub.openBack = true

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
        local nxt = add_room(pick.gx, pick.gz, ny, (step == mainLen) and "sanctuary" or "hall")
        link_rooms(cur, nxt, true)
        cur = nxt
    end
    local sanctuary = cur
    sanctuary.kind = "sanctuary"

    local targetRooms = 5 + tier * 2
    local roomKinds = { "grotto", "gallery", "vault", "crypt", "crystal", "cistern" }
    local tries = 0
    while #roomList < targetRooms and tries < 45 do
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

    for _, r in ipairs(roomList) do
        if r ~= hub and r ~= sanctuary then
            for _, d in ipairs(allDirs) do
                local nb = rooms[rkey(r.gx + d.dgx, r.gz + d.dgz)]
                if nb and nb ~= hub and nb ~= sanctuary and math.abs(nb.y - r.y) <= 210 and geoRng:chance(0.30) then
                    link_rooms(r, nb, false)
                end
            end
        end
    end

    local entryLen = HUB_DIST - ROOM_HALF - 340
    Setpieces.spawn_covered_tunnel(ctx, fx * 340, 0, fz * 340, baseYaw, entryLen, 700, 580, true)
    ctx.add_main_coin_line(fx * 420, 25, fz * 420, fx * (HUB_DIST - ROOM_HALF), 25, fz * (HUB_DIST - ROOM_HALF), 3, 20)

    local caveLabels = {
        grotto = "Gruta Profunda", gallery = "Galeria de Pilares", vault = "Camara Sellada",
        crypt = "Cripta Subterranea", crystal = "Caverna Luminosa", cistern = "Cisterna Oculta", hall = "Sala del Eco",
    }
    for idx, r in ipairs(roomList) do
        Setpieces.spawn_cave_chamber(ctx, r.x, r.y, r.z, baseYaw, ROOM_HALF, ROOM_H, {
            skylight  = (r.kind == "hub" or r.kind == "sanctuary"),
            roof      = (r.kind ~= "hub" and r.kind ~= "sanctuary"),
            pillars   = (r.kind == "hub" or r.kind == "grotto" or r.kind == "hall" or r.kind == "gallery"),
            openFront = r.openFront, openBack = r.openBack, openLeft = r.openLeft, openRight = r.openRight,
        })
        if r.kind ~= "sanctuary" then
            ctx.queue_enemy(r.x, r.y, r.z, 1.4, "ground")
            ctx.queue_prop(r.x + rx * 380, r.y, r.z + rz * 380, "flame_blue", baseYaw)
        end
        if r.kind ~= "hub" and r.kind ~= "sanctuary" then
            local lbl = caveLabels[r.kind] or "Camara Oculta"
            ctx.register_poi(r.x, r.y + 205, r.z, lbl, (r.kind == "hall") and 6 or 9)
            if idx % 2 == 0 then
                ctx.register_red_coin_hint(r.x - rx * 420, r.y + 100, r.z - rz * 420, lbl, 8)
            else
                ctx.register_secret_hint(r.x + rx * 420, r.y + 115, r.z + rz * 420, lbl, 8)
            end
        end
    end

    for _, e in ipairs(edges) do
        local ux, uz = Setpieces.dir_from_yaw(e.yaw)
        local startX, startZ = e.a.x + ux * ROOM_HALF, e.a.z + uz * ROOM_HALF
        local endX,   endZ   = e.b.x - ux * ROOM_HALF, e.b.z - uz * ROOM_HALF

        if math.abs(e.b.y - e.a.y) <= 10 then
            Setpieces.spawn_covered_tunnel(ctx, startX, e.a.y, startZ, e.yaw, TUNNEL_LEN, 680, 580, true)
        else
            Setpieces.connect_ramp(ctx, startX, e.a.y, startZ, endX, e.b.y, endZ, 640)
            local midX, midZ = (startX + endX) * 0.5, (startZ + endZ) * 0.5
            local minY, maxY = math.min(e.a.y, e.b.y), math.max(e.a.y, e.b.y)
            local _, _, trx, trz, _, trYaw = Setpieces.basis_from_yaw(e.yaw)
            local wSy = ((maxY - minY) + 580) / 500.0
            ctx.spawn_wall(midX + trx * 385, minY, midZ + trz * 385, TUNNEL_LEN / 500.0, wSy, 1.2, trYaw)
            ctx.spawn_wall(midX - trx * 385, minY, midZ - trz * 385, TUNNEL_LEN / 500.0, wSy, 1.2, trYaw)
            ctx.spawn_block(midX, maxY + 680, midZ, 1.75, 1.6, TUNNEL_LEN / 500.0, e.yaw)
        end

        if e.isMain then
            ctx.add_main_coin_line(startX, e.a.y + 30, startZ, endX, e.b.y + 30, endZ, 4, 25)
        end
    end

    local topY, altarX, altarZ = Setpieces.spawn_stone_wallkick_shaft(ctx, sanctuary.x, sanctuary.y, sanctuary.z, baseYaw, 1.65, 380)
    ctx.register_star_spot(1, altarX, topY + 200, altarZ, "Santuario Subterraneo")
end

-- ============================================================
-- 6) CUENCA ACUATICA (Bahia hermetica sin fugas submarinas + tamano variable)
-- ============================================================
M.REGISTRY.cuenca = function(ctx, geoRng)
    local tier    = ctx.scaleTier or 1
    local baseYaw = geoRng:pick(CARDINAL_YAWS)
    local fx, fz, rx, rz, leftYaw, rightYaw = Setpieces.basis_from_yaw(baseYaw)
    local flip   = geoRng:chance(0.5) and 1 or -1
    local layout = geoRng:int(1, 3)

    -- Tamano de bahia variable por semilla
    local bayPresets
    if tier == 1 then
        bayPresets = {
            { minGx = -1, maxGx = 1, minGz = -1, maxGz = 2, cell = 1950 }, -- 3x4
            { minGx = -2, maxGx = 2, minGz = -1, maxGz = 2, cell = 1950 }, -- 5x4
        }
    else
        bayPresets = {
            { minGx = -2, maxGx = 2, minGz = -1, maxGz = 2, cell = 2050 }, -- 5x4 (10250u)
            { minGx = -2, maxGx = 2, minGz = -1, maxGz = 2, cell = 2180 }, -- 5x4 amplio (10900u)
        }
    end
    local cfg = geoRng:pick(bayPresets)
    local minGx, maxGx = cfg.minGx, cfg.maxGx
    local minGz, maxGz = cfg.minGz, cfg.maxGz
    local CELL   = cfg.cell
    local HALF   = CELL * 0.5
    local tScale = CELL / 2000.0
    local floorY = geoRng:pick({ -460, -520, -560 })

    local tiles = {}
    local function tkey(gx, gz) return tostring(gx) .. "," .. tostring(gz) end

    -- Toda la costa sur (gz <= 0) en y=0..140; todo el perimetro acuatico norte/lados en floorY uniforme
    for gz = minGz, maxGz do
        for gx = minGx, maxGx do
            local x = fx * (gz * CELL) + rx * (gx * CELL)
            local z = fz * (gz * CELL) + rz * (gx * CELL)
            local y, sy = floorY, 0.80
            if gx == 0 and gz == 0 then
                ctx.spawn_block(x, -2, z, CELL / 500.0, 8.0, CELL / 500.0, baseYaw)
                y, sy = 0, 0
            elseif gz <= 0 then
                y = (math.abs(gx) == maxGx and gz == 0) and 130 or 0
                ctx.spawn_terrain(x, y, z, tScale, 0.80, tScale, wrap_s16(baseYaw + geoRng:pick(CARDINAL_YAWS)))
            else
                y = floorY
                ctx.spawn_terrain(x, floorY, z, tScale, sy, tScale, wrap_s16(baseYaw + geoRng:pick(CARDINAL_YAWS)))
            end
            tiles[tkey(gx, gz)] = {
                x = x, y = y, z = z,
                centerY = (sy > 0) and Setpieces.terrain_center_y(y, sy) or y,
            }
        end
    end

    -- Perimetro hermetico: borde sur en y=0, todo el resto del perimetro sumergido en floorY (cero aberturas)
    Setpieces.build_grounded_perimeter(ctx, minGx, maxGx, minGz, maxGz, CELL, baseYaw, function(gx, gz)
        if gz <= 0 then return 0 end
        return floorY
    end, { sy = 1.40 })

    -- Rampa de playa suave hacia la bahia
    local spawnT = tiles[tkey(0, 0)]
    local bayT   = tiles[tkey(0, 1)]
    Setpieces.connect_hill(ctx, spawnT.x + fx * (HALF - 20), 0, spawnT.z + fz * (HALF - 20), bayT.x - fx * 220, floorY, bayT.z - fz * 220, 1280)

    -- Caletas laterales sobre la costa seca
    local coveL = tiles[tkey(-flip * maxGx, 0)]
    if coveL and coveL ~= spawnT then
        local adjL = tiles[tkey(-flip * (maxGx - 1), 0)]
        if adjL then
            Setpieces.connect_hill(ctx, adjL.x - rx * (flip * (HALF - 220)), 0, adjL.z - rz * (flip * (HALF - 220)), coveL.x + rx * (flip * (HALF - 20)), coveL.y, coveL.z + rz * (flip * (HALF - 20)), 840)
        end
        ctx.register_poi(coveL.x, coveL.centerY + 210, coveL.z, "Caleta de la Costa", 8)
        ctx.queue_prop(coveL.x + fx * 260, coveL.y, coveL.z + fz * 260, "crate_small", baseYaw)
    end
    local coveR = tiles[tkey(flip * maxGx, 0)]
    if coveR and coveR ~= spawnT then
        local adjR = tiles[tkey(flip * (maxGx - 1), 0)]
        if adjR then
            Setpieces.connect_hill(ctx, adjR.x + rx * (flip * (HALF - 220)), 0, adjR.z + rz * (flip * (HALF - 220)), coveR.x - rx * (flip * (HALF - 20)), coveR.y, coveR.z - rz * (flip * (HALF - 20)), 840)
        end
        ctx.register_poi(coveR.x, coveR.centerY + 210, coveR.z, "Mirador del Muelle", 8)
        ctx.queue_prop(coveR.x - fx * 260, coveR.y, coveR.z - fz * 260, "crate_small", baseYaw)
    end

    -- Gruta sumergida y Ruinas de Columnas en el fondo marino (usando centerY real para evitar estrellas enterradas)
    local grottoSide = (layout == 2) and flip or -flip
    local caveTile = tiles[tkey(grottoSide * maxGx, 1)]
    if caveTile then
        local caveYaw = (grottoSide == 1) and rightYaw or leftYaw
        Setpieces.spawn_cave_chamber(ctx, caveTile.x, floorY, caveTile.z, caveYaw, 620, 460, { roof = true, openBack = true })
        ctx.register_poi(caveTile.x, floorY + 240, caveTile.z, "Gruta Sumergida", 10)
        ctx.register_secret_hint(caveTile.x, floorY + 160, caveTile.z, "Camara Submarina", 10)
    end

    local ruinTile = tiles[tkey(-grottoSide * maxGx, 1)]
    if ruinTile then
        Setpieces.spawn_pillar_ruins(ctx, ruinTile.x - fx * 340, floorY, ruinTile.z - fz * 340, baseYaw, 3, 420, 0.72, 0.20)
        ctx.register_poi(ruinTile.x, ruinTile.centerY + 230, ruinTile.z, "Ruinas Hundidas", 9)
        ctx.register_red_coin_hint(ruinTile.x, ruinTile.centerY + 150, ruinTile.z, "Templo Sumergido", 9)
    end

    -- Muelle central de madera sobre el agua + islote
    local islLat = (layout == 1) and (flip * 420) or ((layout == 2) and (-flip * 440) or 0)
    local islX = fx * CELL + rx * islLat
    local islZ = fz * CELL + rz * islLat
    local islY = 45
    ctx.spawn_octa(islX, islY, islZ, 2.0, 6.8, baseYaw)
    Setpieces.connect_bridge(ctx, fx * (HALF - 20), 0, fz * (HALF - 20), islX - fx * 460, islY, islZ - fz * 460, 400)
    ctx.add_main_coin_line(fx * HALF, 65, fz * HALF, islX, islY + 65, islZ, 4, 35)
    ctx.register_poi(islX, islY + 205, islZ, "Muelle Central", 6)
    ctx.register_red_coin_hint(islX, islY + 100, islZ, "Embarcadero", 8)

    -- Isla Norte elevada (desplazada 260u hacia el interior para mantener la Ciudadela lejos del acantilado norte)
    local northT = tiles[tkey(0, maxGz)]
    local shoreX = northT.x - fx * 260
    local shoreZ = northT.z - fz * 260
    local shoreY = 170
    ctx.spawn_block(shoreX, shoreY, shoreZ, 3.0, 9.0, 2.6, baseYaw)

    local sdx, sdz = shoreX - islX, shoreZ - islZ
    local sLen = math.sqrt(sdx * sdx + sdz * sdz)
    ctx.spawn_mover((islX + shoreX) * 0.5, (islY + shoreY) * 0.5, (islZ + shoreZ) * 0.5, 1.35, 1.35, sdx / sLen, 0.08, sdz / sLen, 300, 0.038, 0)
    ctx.add_main_coin_line(islX, islY + 50, islZ, shoreX - fx * 660, shoreY + 50, shoreZ - fz * 660, 4, 65)

    -- Islote del Faro y Penon sobre la bahia (siempre dentro de los acantilados)
    local faroTile = tiles[tkey(-grottoSide, maxGz)]
    if faroTile then
        local fxP = faroTile.x - fx * 200
        local fzP = faroTile.z - fz * 200
        ctx.spawn_octa(fxP, 230, fzP, 1.80, 8.2, baseYaw)
        Setpieces.connect_bridge(ctx, shoreX - rx * (grottoSide * 740), shoreY, shoreZ - rz * (grottoSide * 740), fxP + rx * (grottoSide * 420), 230, fzP + rz * (grottoSide * 420), 380)
        ctx.register_poi(fxP, 445, fzP, "Islote del Faro", 10)
        ctx.register_red_coin_hint(fxP, 335, fzP, "Faro de la Bahia", 9)
    end

    if tier >= 2 then
        local rockTile = tiles[tkey(grottoSide, maxGz)]
        if rockTile then
            local rxP = rockTile.x - fx * 200
            local rzP = rockTile.z - fz * 200
            ctx.spawn_octa(rxP, 240, rzP, 1.75, 8.4, baseYaw)
            Setpieces.build_clean_bridge(ctx, geoRng, { x = shoreX, y = shoreY, z = shoreZ, radius = 740 }, { x = rxP, y = 240, z = rzP, radius = 440 }, 4, false)
            ctx.register_poi(rxP, 455, rzP, "Penon de la Bahia", 9)
            ctx.queue_enemy(rxP, 240, rzP, 1.4, "ground")
        end
    end

    -- Ciudadela Costera compacta sobre la isla norte (100% dentro de la bahia)
    Setpieces.spawn_star_citadel(ctx, geoRng, shoreX, shoreY, shoreZ, wrap_s16(baseYaw + 0x8000), 540, 9.0, { compact = true })
end

-- ============================================================
-- 7) CIRCUITO / PISTA DE INERCIA (100% conectable, desvios con puente y Meta calibrada)
-- ============================================================
M.REGISTRY.circuito = function(ctx, geoRng)
    local tier     = ctx.scaleTier or 1
    local yaw      = geoRng:int(-32768, 32767)
    local turnSign = geoRng:chance(0.5) and 1 or -1
    local fx, fz   = Setpieces.dir_from_yaw(yaw)

    ctx.spawn_block(fx * 540, -2, fz * 540, 1.6, 2.4, 1.0, yaw)
    local curX, curY, curZ = fx * 780, 0, fz * 780

    local segCount = 4 + tier
    local detourNames = {
        "Linea de Inercia", "Desvio del Derrape", "Curva del Impulso",
        "Atajo del Viento", "Plataforma Turbo", "Rampa del Campeon", "Chicane Aerea",
    }

    for seg = 1, segCount do
        local sfx, sfz, srx, srz = Setpieces.basis_from_yaw(yaw)
        local dropSy = geoRng:range(0.90, 1.22)
        local rampSz = geoRng:range(1.65, 2.00)
        local rampLen = 500 * rampSz

        -- Pre-calcular el final de la rampa y el apex ANTES de spawnear nada (evita rampas sueltas)
        local predEndX = curX + sfx * rampLen
        local predEndY = curY - 250 * dropSy
        local predEndZ = curZ + sfz * rampLen
        local gap      = geoRng:range(340, 440)
        local apexRad  = 540
        local apexX    = predEndX + sfx * (gap + apexRad)
        local apexY    = predEndY - geoRng:range(45, 90)
        local apexZ    = predEndZ + sfz * (gap + apexRad)

        if not Setpieces.in_arena_bounds(apexX, apexZ, 1550)
           or not ctx.is_space_clear(apexX, apexY, apexZ, apexRad + 90, -260, 260) then
            break
        end

        local rEndX, rEndY, rEndZ = Setpieces.spawn_ramp_down(ctx, curX, curY, curZ, 1.50, dropSy, rampSz, yaw, { slide = true })
        ctx.add_main_coin_line(curX + sfx * 100, curY + 25, curZ + sfz * 100, rEndX, rEndY + 35, rEndZ, 4, 25)

        ctx.spawn_octa(apexX, apexY, apexZ, apexRad / 260.0, 3.2, yaw)
        ctx.add_main_coin_line(rEndX, rEndY + 40, rEndZ, apexX - sfx * 420, apexY + 45, apexZ - sfz * 420, 3, 95)
        if seg >= 2 then
            ctx.register_poi(apexX, apexY + 205, apexZ, "Apex #" .. tostring(seg), 5)
        end

        -- Desvio lateral siempre conectado con puente arqueado inf_bridge (100% accesible)
        local dSign = (seg % 2 == 1) and turnSign or -turnSign
        local sideDist = 1140
        local sideX = apexX + srx * (dSign * sideDist)
        local sideZ = apexZ + srz * (dSign * sideDist)
        local sideY = apexY
        if Setpieces.in_arena_bounds(sideX, sideZ, 620)
           and ctx.is_space_clear(sideX, sideY, sideZ, 460, -240, 240) then
            ctx.spawn_octa(sideX, sideY, sideZ, 1.65, 2.8, yaw)
            Setpieces.connect_bridge(
                ctx,
                apexX + srx * (dSign * (apexRad - 30)), apexY, apexZ + srz * (dSign * (apexRad - 30)),
                sideX - srx * (dSign * 400), sideY, sideZ - srz * (dSign * 400),
                320, { overlap = 60 }
            )
            local lbl = detourNames[((seg - 1) % #detourNames) + 1]
            ctx.register_poi(sideX, sideY + 210, sideZ, lbl, 9)
            if seg % 2 == 1 then
                ctx.register_red_coin_hint(sideX, sideY + 115, sideZ, lbl, 9)
            else
                ctx.register_secret_hint(sideX, sideY + 120, sideZ, lbl, 9)
                ctx.queue_enemy(sideX, sideY, sideZ, 1.4, "ground")
            end
        end

        if seg % 2 == 0 then
            ctx.queue_enemy(apexX, apexY, apexZ, 1.4, "ground")
        end

        local nextTurn = geoRng:chance(0.65) and turnSign or -turnSign
        if math.abs(apexX) > 3600 or math.abs(apexZ) > 3600 then
            local toCenterYaw = atan2s(-apexZ, -apexX)
            local diff = wrap_s16(toCenterYaw - yaw)
            nextTurn = (diff >= 0) and 1 or -1
        end
        local turnAmt = geoRng:pick({ 0x1C00, 0x2400, 0x2C00 })
        yaw = wrap_s16(yaw + nextTurn * turnAmt)
        local nfx, nfz = Setpieces.dir_from_yaw(yaw)
        curX = apexX + nfx * (apexRad - 15)
        curY = apexY
        curZ = apexZ + nfz * (apexRad - 15)
    end

    -- Recta de impulso + rampa ascendente + Meta siempre alcanzable con salto normal o long-jump
    local ffx, ffz = Setpieces.dir_from_yaw(yaw)
    local boostLen = 920
    Setpieces.connect_bridge(ctx, curX, curY, curZ, curX + ffx * boostLen, curY, curZ + ffz * boostLen, 480, { overlap = 40 })

    local launchX, launchY, launchZ = Setpieces.spawn_ramp_up(ctx, curX + ffx * boostLen, curY, curZ + ffz * boostLen, 1.45, 0.95, 1.45, yaw, { slide = false })
    local metaX = launchX + ffx * 740 -- Borde de Meta a solo ~220u de la cresta de la rampa
    local metaY = launchY - 25
    local metaZ = launchZ + ffz * 740
    ctx.spawn_octa(metaX, metaY, metaZ, 2.35, 4.0, yaw)
    ctx.add_main_coin_line(launchX, launchY + 40, launchZ, metaX - ffx * 380, metaY + 50, metaZ - ffz * 380, 4, 95)
    ctx.queue_enemy(metaX - ffx * 200, metaY, metaZ - ffz * 200, 1.5, "ground")
    ctx.register_star_spot(1, metaX, metaY + 215, metaZ, "Meta del Circuito")
end

return M
-- world/topologies.lua
-- Los 7 algoritmos espaciales 3D - Bloque 2:
-- variacion estructural procedural real por semilla (arquetipos + grafos/cuadriculas dinamicas),
-- cero traslapes de plataformas y rampas/colinas 100% ancladas y bien orientadas.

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
-- 1) TERRENO ABIERTO (Mapa de alturas procedural por sectores conectados)
--    Cada semilla sortea un arquetipo de relieve (valle, anfiteatro, cresta o mesetas)
--    y genera un grafo de colinas y terrazas sin traslapes.
-- ============================================================
M.REGISTRY.terreno = function(ctx, geoRng)
    local baseYaw = geoRng:int(-32768, 32767)
    local fx, fz, rx, rz = Setpieces.basis_from_yaw(baseYaw)
    local flip = geoRng:chance(0.5) and 1 or -1

    -- Cuadricula limpia de sectores amplios (CELL = 1320, bloque 1080 -> 240u de corredor para colinas)
    local CELL = 1320
    local HALF = 540
    local BLOCK_S = (HALF * 2.0) / 500.0

    local function cell_world(gx, gz)
        return fx * (gz * CELL) + rx * (gx * CELL), fz * (gz * CELL) + rz * (gx * CELL)
    end

    local sectors = {}
    local sectorList = {}
    local function key_of(gx, gz) return tostring(gx) .. "," .. tostring(gz) end

    local function add_sector(gx, gz, y, isOcta)
        local k = key_of(gx, gz)
        if sectors[k] then return sectors[k] end
        local x, z = cell_world(gx, gz)
        local sec = { gx = gx, gz = gz, x = x, y = y, z = z, isOcta = isOcta or false }
        sectors[k] = sec
        table.insert(sectorList, sec)

        if gx == 0 and gz == 0 then
            -- Sector spawn: ligeramente bajo y=0 (-2) para empalmar sin z-fighting con la plataforma de inf_arena
            ctx.spawn_block(0, -2, 0, BLOCK_S, 6.0, BLOCK_S, baseYaw)
        elseif isOcta then
            ctx.spawn_octa(x, y, z, HALF / 260.0, 8.5, baseYaw)
        else
            local thick = clamp_val(6.0 + (y / 100.0), 4.5, 11.0)
            ctx.spawn_block(x, y, z, BLOCK_S, thick, BLOCK_S, baseYaw)
        end
        return sec
    end

    -- Conecta dos sectores adyacentes sin huecos: bloque plano si mismo Y, colina/rampa si desnivel
    local function connect_sectors(a, b, isMain)
        local dgx = b.gx - a.gx
        local dgz = b.gz - a.gz
        local dirX = fx * dgz + rx * dgx
        local dirZ = fz * dgz + rz * dgx
        local len = math.sqrt(dirX * dirX + dirZ * dirZ)
        if len < 0.1 then return end
        local ux, uz = dirX / len, dirZ / len

        local ax = a.x + ux * HALF
        local az = a.z + uz * HALF
        local bx = b.x - ux * HALF
        local bz = b.z - uz * HALF
        local dy = b.y - a.y

        if math.abs(dy) <= 10 then
            -- Puente plano embutido 4u abajo si hace falta evitar z-fighting
            local mx, mz = (ax + bx) * 0.5, (az + bz) * 0.5
            local bridgeYaw = atan2s(uz, ux)
            local gap = CELL - (HALF * 2.0)
            ctx.spawn_block(mx, a.y - 2, mz, 1.8, 5.5, (gap + 90) / 500.0, bridgeYaw)
        else
            -- Desnivel conectado con colina ancha anclada dentro de ambos sectores
            Setpieces.connect_hill(ctx, ax, a.y, az, bx, b.y, bz, 880, { overlap = 65 })
        end

        if isMain then
            ctx.add_main_coin_line(a.x + ux * 180, a.y + 15, a.z + uz * 180, b.x - ux * 180, b.y + 15, b.z - uz * 180, 4, 25)
        end
    end

    -- Seleccionar arquetipo estructural del bioma de terreno (4 layouts genuinamente distintos)
    local pattern = geoRng:int(1, 4)
    local s0 = add_sector(0, 0, 0, false)
    local endSec, star2Sec, star3Sec

    if pattern == 1 then
        -- Arquetipo A: Valle central hundido rodeado de colinas en herradura
        local s1 = add_sector(0, 1, -140, false)
        local s2 = add_sector(0, 2, -140, false)
        local s3 = add_sector(0, 3, 20, false)
        connect_sectors(s0, s1, true)
        connect_sectors(s1, s2, true)
        connect_sectors(s2, s3, true)

        local l1 = add_sector(-flip, 1, 120, false)
        local l2 = add_sector(-flip, 2, 260, true)
        connect_sectors(s1, l1, false)
        connect_sectors(l1, l2, false)
        connect_sectors(l2, s3, false)

        local r1 = add_sector(flip, 1, 0, false)
        local r2 = add_sector(flip, 2, 160, false)
        local r3 = add_sector(flip, 3, 300, true)
        connect_sectors(s0, r1, false)
        connect_sectors(r1, r2, false)
        connect_sectors(r2, r3, false)
        connect_sectors(r2, s2, false)

        endSec, star2Sec, star3Sec = s3, l2, r3

    elseif pattern == 2 then
        -- Arquetipo B: Cordillera escalonada en zigzag con mirador elevado
        local s1 = add_sector(0, 1, 140, false)
        local s2 = add_sector(flip, 1, 140, false)
        local s3 = add_sector(flip, 2, 280, false)
        local s4 = add_sector(0, 2, 280, false)
        local s5 = add_sector(0, 3, 420, false)
        connect_sectors(s0, s1, true)
        connect_sectors(s1, s2, true)
        connect_sectors(s2, s3, true)
        connect_sectors(s3, s4, true)
        connect_sectors(s4, s5, true)

        local v1 = add_sector(-flip, 1, -160, false)
        local v2 = add_sector(-flip, 2, -160, true)
        connect_sectors(s0, v1, false)
        connect_sectors(v1, v2, false)

        local peak = add_sector(flip * 2, 2, 440, true)
        connect_sectors(s3, peak, false)

        endSec, star2Sec, star3Sec = s5, v2, peak

    elseif pattern == 3 then
        -- Arquetipo C: Meseta en anfiteatro con dos alas simetricas asimetricas en altura
        local s1 = add_sector(0, 1, 0, false)
        local w1 = add_sector(-flip, 1, 150, false)
        local w2 = add_sector(-flip, 2, 300, false)
        local e1 = add_sector(flip, 1, -150, false)
        local e2 = add_sector(flip, 2, 0, false)
        local e3 = add_sector(flip, 3, 180, true)
        local c2 = add_sector(0, 2, 160, false)
        local c3 = add_sector(0, 3, 320, false)
        connect_sectors(s0, s1, true)
        connect_sectors(s1, c2, true)
        connect_sectors(c2, c3, true)
        connect_sectors(s1, w1, false)
        connect_sectors(w1, w2, false)
        connect_sectors(w2, c3, false)
        connect_sectors(s1, e1, false)
        connect_sectors(e1, e2, false)
        connect_sectors(e2, e3, false)
        connect_sectors(e2, c2, false)

        endSec, star2Sec, star3Sec = c3, w2, e3

    else
        -- Arquetipo D: Doble bifurcacion rural con pradera baja y risco lejano
        local s1 = add_sector(0, 1, 0, false)
        local l1 = add_sector(-flip, 1, 0, false)
        local l2 = add_sector(-flip, 2, 160, false)
        local l3 = add_sector(-flip, 3, 320, false)
        local r1 = add_sector(flip, 1, 160, false)
        local r2 = add_sector(flip, 2, 320, true)
        local c3 = add_sector(0, 3, 320, false)
        connect_sectors(s0, s1, true)
        connect_sectors(s1, l1, true)
        connect_sectors(l1, l2, true)
        connect_sectors(l2, l3, true)
        connect_sectors(l3, c3, true)
        connect_sectors(s1, r1, false)
        connect_sectors(r1, r2, false)
        connect_sectors(r2, c3, false)

        local deep = add_sector(-flip * 2, 2, -140, true)
        connect_sectors(l2, deep, false)

        endSec, star2Sec, star3Sec = c3, deep, r2
    end

    -- Poblar desvios y enemigos en sectores secundarios
    for _, sec in ipairs(sectorList) do
        if sec ~= s0 and sec ~= endSec then
            if geoRng:chance(0.55) then
                ctx.queue_enemy(sec.x, sec.y, sec.z, 1.4, "ground")
            end
            if sec == star2Sec or sec == star3Sec or geoRng:chance(0.35) then
                ctx.add_detour_spot(sec.x, sec.y, sec.z, 260, true)
            end
        end
    end

    ctx.register_star_spot(2, star2Sec.x, star2Sec.y + 205, star2Sec.z, "Valle Oculto")
    ctx.register_star_spot(3, star3Sec.x, star3Sec.y + 205, star3Sec.z, "Mirador del Risco")

    -- Ciudadela conectada suavemente desde endSec
    local citYaw = wrap_s16(baseYaw + geoRng:pick({ -0x1000, 0, 0x1000 }))
    local cxDir, czDir = Setpieces.dir_from_yaw(citYaw)
    local citX = endSec.x + cxDir * 1650
    local citZ = endSec.z + czDir * 1650
    local citY = endSec.y + 160
    Setpieces.connect_hill(ctx, endSec.x + cxDir * HALF, endSec.y, endSec.z + czDir * HALF, citX - cxDir * 680, citY, citZ - czDir * 680, 840)
    ctx.add_main_coin_line(endSec.x + cxDir * 420, endSec.y + 25, endSec.z + czDir * 420, citX - cxDir * 620, citY + 25, citZ - czDir * 620, 4, 30)
    Setpieces.spawn_star_citadel(ctx, geoRng, citX, citY, citZ, citYaw, 680, 9.0)
end

-- ============================================================
-- 2) FORTALEZA / CUADRICULA 3D (Planos procedurales sin traslapes ni rampas invertidas)
-- ============================================================
M.REGISTRY.fortaleza = function(ctx, geoRng)
    local baseYaw = geoRng:int(-32768, 32767)
    local fx, fz, rx, rz = Setpieces.basis_from_yaw(baseYaw)
    local flip = geoRng:chance(0.5) and 1 or -1

    -- Celdas exactas de 950u (bloque 1.90 = 950u exactos -> borde con borde sin solapamiento)
    local CELL = 950
    local HALF = 475
    local S_FULL = 1.90

    local function grid_pos(gx, gz)
        return fx * (gz * CELL) + rx * (gx * CELL), fz * (gz * CELL) + rz * (gx * CELL)
    end

    local cells = {}
    local function cell_key(gx, gz) return tostring(gx) .. "," .. tostring(gz) end

    local function place_cell(gx, gz, y, thick, sx, sz)
        local x, z = grid_pos(gx, gz)
        ctx.spawn_block(x, y, z, sx or S_FULL, thick or 7.5, sz or S_FULL, baseYaw)
        local rec = { gx = gx, gz = gz, x = x, y = y, z = z }
        cells[cell_key(gx, gz)] = rec
        return rec
    end

    -- Rampa que sube desde el centro de una celda baja hasta el borde exacto de la celda alta adyacente
    local function ramp_between_cells(lowCell, highCell, width)
        local dgx = highCell.gx - lowCell.gx
        local dgz = highCell.gz - lowCell.gz
        local dx = fx * dgz + rx * dgx
        local dz = fz * dgz + rz * dgx
        local len = math.sqrt(dx * dx + dz * dz)
        if len < 0.1 then return end
        local ux, uz = dx / len, dz / len

        -- Pie sobre el suelo de la celda baja (460u antes del borde compartido) y cima en el borde de la celda alta
        local edgeX = highCell.x - ux * HALF
        local edgeZ = highCell.z - uz * HALF
        local dy = highCell.y - lowCell.y
        local run = clamp_val(dy * 1.85, 420, 620)
        local footX = edgeX - ux * run
        local footZ = edgeZ - uz * run
        Setpieces.connect_ramp(ctx, footX, lowCell.y, footZ, edgeX, highCell.y, edgeZ, width or 440, { overlap = 28 })
    end

    -- Calzada de entrada desde el spawn (z = 0 -> celda (0, 1))
    ctx.spawn_block(fx * 475, -2, fz * 475, 1.35, 6.0, 0.95, baseYaw)
    ctx.add_main_coin_line(fx * 250, 20, fz * 250, fx * 900, 20, fz * 900, 3, 15)

    local layout = geoRng:int(1, 3)
    local bastionCell, towerCell, vaultCell

    if layout == 1 then
        -- Plano A: Gran patio amurallado con almenas laterales y puente superior
        local c01 = place_cell(0, 1, 0, 7.0)
        local cL1 = place_cell(-flip, 1, 0, 7.0)
        local cR1 = place_cell(flip, 1, 0, 7.0)
        local c02 = place_cell(0, 2, 0, 7.0)
        local cL2 = place_cell(-flip, 2, 0, 7.0)
        local cR2 = place_cell(flip, 2, 0, 7.0)
        ctx.queue_enemy(c02.x, 0, c02.z, 1.5, "ground")

        -- Murallas exteriores (+220u) con rampas correctamente apoyadas sobre el patio
        local wL1 = place_cell(-flip * 2, 1, 220, 9.5)
        local wL2 = place_cell(-flip * 2, 2, 220, 9.5)
        local wL3 = place_cell(-flip * 2, 3, 220, 9.5)
        ramp_between_cells(cL1, wL1, 430)
        ctx.add_detour_spot(wL2.x, 220, wL2.z, 260, true)

        local wR1 = place_cell(flip * 2, 1, 220, 9.5)
        local wR2 = place_cell(flip * 2, 2, 220, 9.5)
        local wR3 = place_cell(flip * 2, 3, 220, 9.5)
        ramp_between_cells(cR2, wR2, 430)
        ctx.add_detour_spot(wR2.x, 220, wR2.z, 260, true)
        ctx.queue_enemy(wR3.x, 220, wR3.z, 1.4, "ground")

        -- Puente de almenas (gz = 3, +220u) con boveda inferior a y = -160
        place_cell(-flip, 3, 220, 2.2, S_FULL, 1.35)
        local p03 = place_cell(0, 3, 220, 2.2, S_FULL, 1.35)
        place_cell(flip, 3, 220, 2.2, S_FULL, 1.35)
        ctx.add_main_coin_line(wL3.x, 240, wL3.z, p03.x, 240, p03.z, 4, 20)

        -- Boveda inferior conectada con rampa de bajada desde el patio (c02)
        local sub = place_cell(0, 3, -160, 3.0, 1.6, 1.4)
        Setpieces.connect_ramp(ctx, c02.x + fx * 150, 0, c02.z + fz * 150, sub.x - fx * 340, -160, sub.z - fz * 340, 380)
        ctx.add_detour_spot(sub.x, -160, sub.z, 210, false)

        -- Torreon elevado (+460u) con rampa apoyada sobre wL3
        local tw = place_cell(-flip * 2, 4, 460, 11.5, 1.8, 1.8)
        ramp_between_cells(wL3, tw, 430)
        ctx.add_detour_spot(tw.x, 460, tw.z, 250, true)

        -- Bastion frontal (+380u) con rampa desde p03
        local b4 = place_cell(0, 4, 380, 9.0, 1.9, 1.9)
        ramp_between_cells(p03, b4, 440)
        ctx.add_main_coin_line(p03.x, 240, p03.z, b4.x, 400, b4.z, 4, 25)
        ctx.queue_enemy(b4.x, 380, b4.z, 1.5, "ground")

        bastionCell, towerCell, vaultCell = b4, tw, sub

    elseif layout == 2 then
        -- Plano B: Fortaleza escalonada en L (patio -> ala lateral -> puente elevado -> bastion)
        local c01 = place_cell(0, 1, 0, 7.0)
        local c11 = place_cell(flip, 1, 0, 7.0)
        local c21 = place_cell(flip * 2, 1, 200, 9.0)
        ramp_between_cells(c11, c21, 440)
        ctx.queue_enemy(c11.x, 0, c11.z, 1.4, "ground")

        local c22 = place_cell(flip * 2, 2, 200, 9.0)
        local c23 = place_cell(flip * 2, 3, 400, 11.0)
        ramp_between_cells(c22, c23, 440)
        ctx.add_main_coin_line(c21.x, 220, c21.z, c22.x, 220, c22.z, 4, 20)
        ctx.add_detour_spot(c22.x, 200, c22.z, 260, true)

        local c13 = place_cell(flip, 3, 400, 6.0)
        local c03 = place_cell(0, 3, 400, 9.5)
        ctx.add_main_coin_line(c23.x, 420, c23.z, c03.x, 420, c03.z, 4, 25)
        ctx.queue_enemy(c13.x, 400, c13.z, 1.5, "ground")

        -- Ala secreta hundida en el lado opuesto (-flip) con tesoro
        local v1 = place_cell(-flip, 1, -160, 5.5)
        local v2 = place_cell(-flip, 2, -160, 5.5)
        ramp_between_cells(v1, c01, 420)
        ctx.add_detour_spot(v2.x, -160, v2.z, 260, true)

        -- Torre de vigilancia sobre c23 (+620u)
        local tw = place_cell(flip * 3, 3, 620, 13.0, 1.75, 1.75)
        ramp_between_cells(c23, tw, 420)
        ctx.add_detour_spot(tw.x, 620, tw.z, 240, true)

        -- Atajo de wall-kick directo del patio (0,1) hacia (0,3) usando pilar intermedio
        local midPillar = place_cell(0, 2, 190, 8.5, 1.15, 1.15)
        ctx.spawn_wall(midPillar.x, 0, midPillar.z - fz * 260, 1.1, 0.8, 1.2, baseYaw)

        bastionCell, towerCell, vaultCell = c03, tw, v2

    else
        -- Plano C: Doble muralla gemela con foso central y torre central
        local c01 = place_cell(0, 1, 0, 7.0)
        local l1 = place_cell(-flip, 1, 180, 8.5)
        local l2 = place_cell(-flip, 2, 180, 8.5)
        local l3 = place_cell(-flip, 3, 360, 10.5)
        ramp_between_cells(c01, l1, 430)
        ramp_between_cells(l2, l3, 430)
        ctx.add_detour_spot(l2.x, 180, l2.z, 250, true)

        local r1 = place_cell(flip, 1, 180, 8.5)
        local r2 = place_cell(flip, 2, 360, 10.5)
        local r3 = place_cell(flip, 3, 360, 10.5)
        ramp_between_cells(c01, r1, 430)
        ramp_between_cells(r1, r2, 430)
        ctx.queue_enemy(r2.x, 360, r2.z, 1.4, "ground")

        -- Foso inferior en (0, 2) accesible con rampa desde c01
        local pit = place_cell(0, 2, -160, 5.0)
        ramp_between_cells(pit, c01, 420)
        ctx.add_detour_spot(pit.x, -160, pit.z, 250, true)

        -- Convergencia superior en (0, 3) y torre de esquina
        local b3 = place_cell(0, 3, 360, 9.5)
        ctx.add_main_coin_line(l3.x, 380, l3.z, b3.x, 380, b3.z, 4, 20)
        ctx.queue_enemy(b3.x, 360, b3.z, 1.5, "ground")

        local tw = place_cell(flip * 2, 3, 560, 12.0, 1.75, 1.75)
        ramp_between_cells(r3, tw, 420)
        ctx.add_detour_spot(tw.x, 560, tw.z, 240, true)

        bastionCell, towerCell, vaultCell = b3, tw, pit
    end

    ctx.register_star_spot(2, towerCell.x, towerCell.y + 210, towerCell.z, "Torreon de la Fortaleza")
    ctx.register_star_spot(3, vaultCell.x, vaultCell.y + 195, vaultCell.z, "Boveda del Patio")

    -- Puente solido de la fortaleza al bastion de la Ciudadela
    local citX = bastionCell.x + fx * 1550
    local citZ = bastionCell.z + fz * 1550
    local citY = bastionCell.y
    ctx.spawn_block(bastionCell.x + fx * 690, citY - 2, bastionCell.z + fz * 690, 1.3, 4.5, 1.1, baseYaw)
    Setpieces.spawn_star_citadel(ctx, geoRng, citX, citY, citZ, baseYaw, 700, 10.0)
end

-- ============================================================
-- 3) ARCHIPIELAGO FLOTANTE (Grafo procedural ramificado con control anti-traslape)
-- ============================================================
M.REGISTRY.islas = function(ctx, geoRng)
    local turnSign = geoRng:chance(0.5) and 1 or -1
    local curYaw = geoRng:int(-32768, 32767)
    local spawnNode = { x = 0, y = 0, z = 0, radius = 380, yaw = curYaw }

    local spine = { spawnNode }
    local spineCount = geoRng:int(3, 4)

    -- Espina principal con giros, alturas y formas variables por semilla
    local prev = spawnNode
    for i = 1, spineCount do
        local turnDelta = geoRng:pick({ -0x2200, -0x1200, 0, 0x1200, 0x2200 })
        if i == 1 then turnDelta = 0 end
        local tryYaw = wrap_s16(curYaw + turnDelta)
        local rad = geoRng:int(440, 600)
        local gap = geoRng:range(720, 940)
        local dy  = geoRng:range(90, 210) * (geoRng:chance(0.82) and 1 or -0.6)

        local placed = nil
        for attempt = 1, 5 do
            local ang = wrap_s16(tryYaw + (attempt - 1) * turnSign * 0x1800)
            local ux, uz = Setpieces.dir_from_yaw(ang)
            local dist = prev.radius + rad + gap
            local nx = prev.x + ux * dist
            local nz = prev.z + uz * dist
            local ny = clamp_val(prev.y + dy, -300, 1200)
            if math.abs(nx) < 5800 and math.abs(nz) < 5800 and ctx.is_space_clear(nx, ny, nz, rad + 180, -350, 350) then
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
            if geoRng:chance(0.7) then
                ctx.queue_enemy(placed.x, placed.y, placed.z, 1.4, "ground")
            end
            table.insert(spine, placed)
            prev = placed
        end
    end

    -- Ramas laterales asimetricas (1 o 2 bifurcaciones reales con islas de recompensa)
    local starSpotsAdded = 0
    local branchAnchors = {}
    for i = 2, #spine do
        table.insert(branchAnchors, spine[i])
    end

    for bIdx, anchor in ipairs(branchAnchors) do
        if starSpotsAdded >= 2 then break end
        local sideSign = (bIdx % 2 == 1) and turnSign or -turnSign
        local branchYaw = wrap_s16(anchor.yaw + sideSign * geoRng:int(0x2800, 0x3A00))
        local bx, bz = Setpieces.dir_from_yaw(branchYaw)
        local bRad = geoRng:int(420, 500)
        local bGap = geoRng:range(720, 880)
        local bX = anchor.x + bx * (anchor.radius + bRad + bGap)
        local bZ = anchor.z + bz * (anchor.radius + bRad + bGap)
        local bY = anchor.y + geoRng:range(120, 240)

        if math.abs(bX) < 6300 and math.abs(bZ) < 6300 and ctx.is_space_clear(bX, bY, bZ, bRad + 160, -350, 350) then
            local bNode = { x = bX, y = bY, z = bZ, radius = bRad, yaw = branchYaw }
            ctx.spawn_octa(bX, bY, bZ, bRad / 260.0, 3.0, branchYaw)
            Setpieces.build_clean_bridge(ctx, geoRng, anchor, bNode, bIdx + 1, false)
            ctx.add_detour_spot(bX, bY, bZ, 240, true)
            ctx.queue_enemy(bX, bY, bZ, 1.4, "ground")

            -- Segunda isla opcional en la rama o reconexion hacia adelante
            local starTarget = bNode
            local extX = bX + bx * (bRad + 430 + 700)
            local extZ = bZ + bz * (bRad + 430 + 700)
            local extY = bY + geoRng:range(80, 180)
            if geoRng:chance(0.55) and math.abs(extX) < 6500 and math.abs(extZ) < 6500 and ctx.is_space_clear(extX, extY, extZ, 560, -350, 350) then
                local extNode = { x = extX, y = extY, z = extZ, radius = 430, yaw = branchYaw }
                ctx.spawn_block(extX, extY, extZ, 1.65, 3.0, 1.65, branchYaw)
                Setpieces.build_clean_bridge(ctx, geoRng, bNode, extNode, bIdx + 2, false)
                ctx.add_detour_spot(extX, extY, extZ, 230, true)
                starTarget = extNode
            end

            starSpotsAdded = starSpotsAdded + 1
            local stId = starSpotsAdded + 1
            local stName = (stId == 2) and "Isla del Atajo" or "Atolon Remoto"
            ctx.register_star_spot(stId, starTarget.x, starTarget.y + 210, starTarget.z, stName)
        end
    end

    -- Ciudadela final al cierre de la espina
    local last = spine[#spine]
    local fx, fz = Setpieces.dir_from_yaw(curYaw)
    local citRad = 680
    local citGap = 860
    local cit = {
        x = last.x + fx * (last.radius + citRad + citGap),
        y = last.y + 200,
        z = last.z + fz * (last.radius + citRad + citGap),
        radius = citRad,
        yaw = curYaw,
    }
    Setpieces.build_clean_bridge(ctx, geoRng, last, cit, 5, false)
    local gYaw = wrap_s16(curYaw + turnSign * geoRng:pick({ 0, 0x1800, 0x2400 }))
    Setpieces.spawn_star_citadel(ctx, geoRng, cit.x, cit.y, cit.z, gYaw, cit.radius, 4.2)
end

-- ============================================================
-- 4) ASCENSO VERTICAL / ESPIRAL (Nucleo, paso angular y verbos variables por semilla)
-- ============================================================
M.REGISTRY.espiral = function(ctx, geoRng)
    local startYaw = geoRng:int(-32768, 32767)
    local turnSign = geoRng:chance(0.5) and 1 or -1
    local fx, fz = Setpieces.dir_from_yaw(startYaw)

    local style = geoRng:int(1, 3) -- 1: monolito clasico, 2: espiral ancha con rampas, 3: torre compacta de wall-kicks
    local centerDist = (style == 2) and 1420 or 1260
    local cx = fx * centerDist
    local cz = fz * centerDist

    local totalSteps = geoRng:int(11, 14)
    local stepH      = (style == 3) and 195 or 175
    local topHeight  = totalSteps * stepH
    local stepAngle  = (style == 2) and 0x1680 or geoRng:int(0x1800, 0x1D00)
    local baseOrbit  = (style == 2) and 1060 or 900

    ctx.spawn_block(fx * 540, -2, fz * 540, 1.35, 3.0, 1.35, startYaw)
    ctx.spawn_octa(cx, 0, cz, (style == 2) and 4.6 or 4.1, 6.0, startYaw)

    -- Nucleo central (monolito o columna gruesa)
    local coreSy = clamp_val((topHeight + 120) / 120.0, 14.0, 24.0)
    ctx.spawn_octa(cx, topHeight, cz, (style == 2) and 2.15 or 1.85, coreSy, startYaw)

    local baseAngle = wrap_s16(startYaw + 0x8000)
    local prevX, prevY, prevZ = cx - fx * baseOrbit, 0, cz - fz * baseOrbit
    local balStep1 = geoRng:int(4, 6)
    local balStep2 = geoRng:int(9, totalSteps - 2)

    for s = 1, totalSteps do
        local ang = wrap_s16(baseAngle + turnSign * (s * stepAngle))
        local ax, az = Setpieces.dir_from_yaw(ang)
        local isCatchTier = (s % 4 == 0)
        local orbitR = baseOrbit + (isCatchTier and 50 or geoRng:range(-45, 70))
        local px = cx + ax * orbitR
        local py = s * stepH
        local pz = cz + az * orbitR

        if isCatchTier then
            ctx.spawn_octa(px, py, pz, 1.75, 2.8, ang)
            ctx.add_detour_spot(px, py, pz, 220, (s == 8))
            ctx.queue_enemy(px, py, pz, 1.4, "ground")
        elseif style == 2 and (s % 3 == 1) then
            -- Peldano con plataforma amplia + rampa anclada desde el peldano anterior
            ctx.spawn_block(px, py, pz, 1.4, 2.4, 1.4, ang)
            if s > 1 then
                local ddx, ddz = px - prevX, pz - prevZ
                local dd = math.sqrt(ddx * ddx + ddz * ddz)
                if dd > 380 then
                    local ux, uz = ddx / dd, ddz / dd
                    Setpieces.connect_ramp(ctx, prevX + ux * 260, prevY, prevZ + uz * 260, px - ux * 280, py, pz - uz * 280, 380)
                end
            end
        elseif (s == 3 or s == 9) and geoRng:chance(0.75) then
            local sp = ctx.spawn_spinner(px, py, pz, 1.05, 0.85, ang, turnSign * geoRng:int(110, 155))
            if not sp then
                ctx.spawn_block(px, py, pz, 1.25, 2.2, 1.25, ang)
            end
        elseif s == 6 then
            ctx.spawn_mover(px, py, pz, 1.2, 1.2, 0, 1, 0, stepH * 0.95, 0.042, 0)
        else
            local sc = geoRng:range(1.18, 1.40)
            ctx.spawn_block(px, py, pz, sc, 2.2, sc, ang)
            if s % 2 == 1 then
                ctx.add_main_coin_line(prevX, prevY + 25, prevZ, px, py + 25, pz, 3, 75)
            end
        end

        if (style == 3 and s % 3 == 2) or (style ~= 3 and (s == 2 or s == 7)) then
            local wx = cx + ax * (orbitR + 340)
            local wz = cz + az * (orbitR + 340)
            ctx.spawn_wall(wx, py, wz, 1.0, 0.95, 1.2, ang)
        end

        if s == balStep1 then
            local balX = cx + ax * (orbitR + 700)
            local balZ = cz + az * (orbitR + 700)
            ctx.spawn_octa(balX, py + 40, balZ, 1.5, 2.4, ang)
            ctx.add_detour_spot(balX, py + 40, balZ, 210, true)
            ctx.register_star_spot(2, balX, py + 245, balZ, "Balcon de la Espiral")
        elseif s == balStep2 then
            local balX = cx + ax * (orbitR + 700)
            local balZ = cz + az * (orbitR + 700)
            ctx.spawn_block(balX, py + 40, balZ, 1.35, 2.4, 1.35, ang)
            ctx.add_detour_spot(balX, py + 40, balZ, 200, true)
            ctx.register_star_spot(3, balX, py + 245, balZ, "Atalaya del Viento")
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
-- 5) CUEVAS / LABERINTO (Grafo procedural de salas en cuadricula limpia)
--    Aperturas de muros, tuneles y rampas calculados directamente del grafo:
--    cero rampas invertidas y cero salas traslapadas.
-- ============================================================
M.REGISTRY.cuevas = function(ctx, geoRng)
    local baseYaw = geoRng:int(-32768, 32767)
    local fx, fz, rx, rz, leftYaw, rightYaw = Setpieces.basis_from_yaw(baseYaw)
    local backYaw = wrap_s16(baseYaw + 0x8000)

    local STEP = 2500
    local ROOM_HALF = 780
    local TUNNEL_LEN = STEP - (ROOM_HALF * 2) -- 940u exactos entre bordes de camaras
    local ROOM_H = 660

    local rooms = {}
    local roomList = {}
    local edges = {}

    local function rkey(gx, gz) return tostring(gx) .. "," .. tostring(gz) end

    local function room_center(gx, gz)
        -- La camara (0,0) empieza frente al tunel de entrada (a 1800u del spawn)
        local originX = fx * 1800
        local originZ = fz * 1800
        return originX + fx * (gz * STEP) + rx * (gx * STEP),
               originZ + fz * (gz * STEP) + rz * (gx * STEP)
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
        table.insert(edges, { a = a, b = b, yaw = dirYaw, isMain = isMain or false })
    end

    -- Construir grafo procedural de 5 a 6 camaras sin solapamientos
    local hub = add_room(0, 0, 0, "hub")
    hub.openBack = true -- acceso desde el tunel del spawn

    local dirs = {
        { dgx = 0,  dgz = 1  },
        { dgx = 1,  dgz = 0  },
        { dgx = -1, dgz = 0  },
    }
    -- Barajar direcciones iniciales
    for i = #dirs, 2, -1 do
        local j = geoRng:int(1, i)
        dirs[i], dirs[j] = dirs[j], dirs[i]
    end

    -- Camino principal de 2 pasos hasta el Santuario
    local dMain1 = dirs[1]
    local midY = geoRng:pick({ 0, -220, 220 })
    local midRoom = add_room(dMain1.dgx, dMain1.dgz, midY, "hall")
    link_rooms(hub, midRoom, true)

    -- Segundo paso del camino principal (hacia adelante o giro limpio sin volver atras)
    local nextCandidates = {}
    for _, d in ipairs({ { dgx = 0, dgz = 1 }, { dgx = 1, dgz = 0 }, { dgx = -1, dgz = 0 } }) do
        local ngx, ngz = midRoom.gx + d.dgx, midRoom.gz + d.dgz
        if not rooms[rkey(ngx, ngz)] and math.abs(ngx) <= 1 and ngz >= 0 and ngz <= 2 then
            table.insert(nextCandidates, { gx = ngx, gz = ngz })
        end
    end
    local sancCoord = geoRng:pick(nextCandidates) or { gx = midRoom.gx, gz = midRoom.gz + 1 }
    local sancY = clamp_val(midY + geoRng:pick({ 0, 220 }), -220, 240)
    local sanctuary = add_room(sancCoord.gx, sancCoord.gz, sancY, "sanctuary")
    link_rooms(midRoom, sanctuary, true)

    -- Dos ramas secundarias (una descendente y otra ascendente) con estrellas #2 y #3
    local side1Dir = dirs[2]
    local side1Y = -220
    local side1 = add_room(side1Dir.dgx, side1Dir.dgz, side1Y, "grotto")
    link_rooms(hub, side1, false)

    local side2Dir = dirs[3]
    local side2Y = 220
    local side2 = add_room(side2Dir.dgx, side2Dir.dgz, side2Y, "gallery")
    link_rooms(hub, side2, false)

    -- Conexion opcional en bucle (atajo interno si side1 o side2 tocan una sala adyacente)
    for _, sRoom in ipairs({ side1, side2 }) do
        for _, d in ipairs({ { dgx = 0, dgz = 1 }, { dgx = 1, dgz = 0 }, { dgx = -1, dgz = 0 } }) do
            local nb = rooms[rkey(sRoom.gx + d.dgx, sRoom.gz + d.dgz)]
            if nb and nb ~= hub and math.abs(nb.y - sRoom.y) <= 240 and geoRng:chance(0.55) then
                link_rooms(sRoom, nb, false)
                break
            end
        end
    end

    -- 1) Tunel de entrada desde spawn hasta hub
    local entryLen = 1800 - ROOM_HALF - 340
    Setpieces.spawn_covered_tunnel(ctx, fx * 340, 0, fz * 340, baseYaw, entryLen, 700, 560, true)
    ctx.add_main_coin_line(fx * 420, 25, fz * 420, fx * (1800 - ROOM_HALF), 25, fz * (1800 - ROOM_HALF), 3, 20)

    -- 2) Materializar todas las camaras con sus muros/aperturas exactos
    for _, r in ipairs(roomList) do
        Setpieces.spawn_cave_chamber(ctx, r.x, r.y, r.z, baseYaw, ROOM_HALF, ROOM_H, {
            skylight  = (r.kind == "hub" or r.kind == "sanctuary"),
            roof      = (r.kind ~= "hub" and r.kind ~= "sanctuary"),
            pillars   = (r.kind == "hub" or r.kind == "grotto" or r.kind == "hall"),
            openFront = r.openFront,
            openBack  = r.openBack,
            openLeft  = r.openLeft,
            openRight = r.openRight,
        })
        if r.kind ~= "sanctuary" then
            ctx.queue_enemy(r.x, r.y, r.z, 1.4, "ground")
        end
        if r.kind == "grotto" or r.kind == "gallery" then
            ctx.add_detour_spot(r.x, r.y, r.z, 260, true)
        end
    end

    -- 3) Materializar todos los pasajes (tunel plano o rampa cubierta perfectamente orientada)
    for _, e in ipairs(edges) do
        local ux, uz = Setpieces.dir_from_yaw(e.yaw)
        local startX = e.a.x + ux * ROOM_HALF
        local startZ = e.a.z + uz * ROOM_HALF
        local endX   = e.b.x - ux * ROOM_HALF
        local endZ   = e.b.z - uz * ROOM_HALF

        if math.abs(e.b.y - e.a.y) <= 10 then
            Setpieces.spawn_covered_tunnel(ctx, startX, e.a.y, startZ, e.yaw, TUNNEL_LEN, 680, 560, true)
        else
            -- Rampa solida exacta entre ambos umbrales + muros laterales + techo elevado
            Setpieces.connect_ramp(ctx, startX, e.a.y, startZ, endX, e.b.y, endZ, 660, { overlap = 35 })
            local midX, midZ = (startX + endX) * 0.5, (startZ + endZ) * 0.5
            local minY = math.min(e.a.y, e.b.y)
            local maxY = math.max(e.a.y, e.b.y)
            local _, _, trx, trz, _, trYaw = Setpieces.basis_from_yaw(e.yaw)
            local wSy = ((maxY - minY) + 560) / 500.0
            ctx.spawn_wall(midX + trx * 385, minY, midZ + trz * 385, TUNNEL_LEN / 500.0, wSy, 1.2, trYaw)
            ctx.spawn_wall(midX - trx * 385, minY, midZ - trz * 385, TUNNEL_LEN / 500.0, wSy, 1.2, trYaw)
            ctx.spawn_block(midX, maxY + 660, midZ, 1.75, 1.6, TUNNEL_LEN / 500.0, e.yaw)
        end

        if e.isMain then
            ctx.add_main_coin_line(startX, e.a.y + 30, startZ, endX, e.b.y + 30, endZ, 4, 25)
        end
    end

    -- 4) Estrellas: Gruta, Galeria y pozo de wall-kick del Santuario atravesando el tragaluz
    ctx.register_star_spot(2, side1.x, side1.y + 205, side1.z, "Gruta Profunda")
    ctx.register_star_spot(3, side2.x, side2.y + 205, side2.z, "Galeria de los Pilares")

    local topY, altarX, altarZ = Setpieces.spawn_stone_wallkick_shaft(ctx, sanctuary.x, sanctuary.y, sanctuary.z, baseYaw, 1.65, 380)
    ctx.add_detour_spot(altarX, topY, altarZ, 210, true)
    ctx.register_star_spot(1, altarX, topY + 200, altarZ, "Santuario Subterraneo")
end

-- ============================================================
-- 6) CUENCA ACUATICA (Bahia, Estrecho o Atolon con relieve y colinas bien orientadas)
-- ============================================================
M.REGISTRY.cuenca = function(ctx, geoRng)
    local baseYaw = geoRng:int(-32768, 32767)
    local fx, fz, rx, rz, leftYaw, rightYaw = Setpieces.basis_from_yaw(baseYaw)
    local flip = geoRng:chance(0.5) and 1 or -1
    local layout = geoRng:int(1, 3)

    local floorY = geoRng:pick({ -460, -520, -560 })

    -- Costa inicial + caleta elevada con colina bien conectada
    ctx.spawn_block(fx * 540, -2, fz * 540, 2.2, 4.0, 1.4, baseYaw)
    local coveX = -rx * (flip * 1050)
    local coveZ = -rz * (flip * 1050)
    ctx.spawn_octa(coveX, 110, coveZ, 2.0, 6.5, baseYaw)
    Setpieces.connect_hill(ctx, -rx * (flip * 350), 0, -rz * (flip * 350), coveX + rx * (flip * 460), 110, coveZ + rz * (flip * 460), 680)

    -- Descenso continuo hacia el lecho sumergido
    local beachEndX = fx * 2250
    local beachEndZ = fz * 2250
    Setpieces.connect_hill(ctx, fx * 890, 0, fz * 890, beachEndX - fx * 300, floorY, beachEndZ - fz * 300, 1250)

    -- Lecho submarino principal (bloques contiguos sin solapamiento)
    local basinX = fx * 3100
    local basinZ = fz * 3100
    ctx.spawn_block(basinX, floorY, basinZ, 4.0, 3.5, 3.8, baseYaw)

    -- Alas sumergidas segun arquetipo
    local grottoSide = (layout == 2) and flip or -flip
    local caveX = basinX + rx * (grottoSide * 1650)
    local caveZ = basinZ + rz * (grottoSide * 1650)
    ctx.spawn_block(caveX, floorY, caveZ, 2.6, 3.5, 2.6, baseYaw)
    local caveYaw = (grottoSide == 1) and rightYaw or leftYaw
    Setpieces.spawn_cave_chamber(ctx, caveX, floorY, caveZ, caveYaw, 640, 440, {
        roof = true,
        openBack = true,
    })
    ctx.add_detour_spot(caveX, floorY, caveZ, 250, true)
    ctx.register_star_spot(2, caveX, floorY + 195, caveZ, "Gruta Sumergida")

    local ruinX = basinX - rx * (grottoSide * 1600)
    local ruinZ = basinZ - rz * (grottoSide * 1600)
    ctx.spawn_block(ruinX, floorY, ruinZ, 2.4, 3.5, 2.4, baseYaw)
    ctx.spawn_wall(ruinX + fx * 220, floorY, ruinZ + fz * 220, 1.0, 0.9, 1.6, baseYaw)
    ctx.spawn_wall(ruinX - fx * 220, floorY, ruinZ - fz * 220, 1.0, 0.9, 1.6, baseYaw)
    ctx.add_detour_spot(ruinX, floorY, ruinZ, 240, true)
    ctx.queue_enemy(basinX, floorY, basinZ, 1.5, "ground")

    -- Isla central / muelle sobre superficie (+60..+120u) con posicion variable por layout
    local islLat = (layout == 1) and (flip * 420) or ((layout == 2) and (-flip * 520) or 0)
    local isl1X = fx * 2100 + rx * islLat
    local isl1Z = fz * 2100 + rz * islLat
    local isl1Y = (layout == 3) and 110 or 60
    ctx.spawn_octa(isl1X, isl1Y, isl1Z, 1.85, 7.0, baseYaw)
    -- Pasarela desde la costa inicial a la isla central
    local dockYaw = atan2s(isl1Z - fz * 780, isl1X - fx * 780)
    local dmx, dmz = (fx * 780 + isl1X) * 0.5, (fz * 780 + isl1Z) * 0.5
    ctx.spawn_block(dmx, isl1Y - 25, dmz, 0.85, 1.2, 2.0, dockYaw)
    ctx.add_main_coin_line(fx * 800, 60, fz * 800, isl1X, isl1Y + 40, isl1Z, 4, 30)

    -- Elevador vertical del lecho marino a la isla central
    ctx.spawn_mover(isl1X - rx * (flip * 620), (floorY + isl1Y) * 0.5, isl1Z - rz * (flip * 620), 1.15, 1.15, 0, 1, 0, math.abs(isl1Y - floorY) * 0.48, 0.036, 0)

    -- Islote del Faro (+220..+280u) con puente de acceso desde la isla central o costa
    local faroSide = -grottoSide
    local faroX = basinX + fx * 350 + rx * (faroSide * 1350)
    local faroZ = basinZ + fz * 350 + rz * (faroSide * 1350)
    local faroY = 230
    ctx.spawn_octa(faroX, faroY, faroZ, 1.75, 8.2, baseYaw)
    ctx.add_detour_spot(faroX, faroY, faroZ, 220, true)
    ctx.register_star_spot(3, faroX, faroY + 215, faroZ, "Islote del Faro")

    -- Costa opuesta elevada + puente movil sobre el agua
    local shoreX = basinX + fx * 1550
    local shoreZ = basinZ + fz * 1550
    local shoreY = 180
    ctx.spawn_block(shoreX, shoreY, shoreZ, 2.6, 8.0, 2.2, baseYaw)
    local sdx, sdz = shoreX - isl1X, shoreZ - isl1Z
    local sLen = math.sqrt(sdx * sdx + sdz * sdz)
    ctx.spawn_mover((isl1X + shoreX) * 0.5, (isl1Y + shoreY) * 0.5, (isl1Z + shoreZ) * 0.5, 1.3, 1.3, sdx / sLen, 0.05, sdz / sLen, 280, 0.038, 0)
    ctx.add_main_coin_line(isl1X, isl1Y + 40, isl1Z, shoreX, shoreY + 40, shoreZ, 4, 65)

    -- Acceso seguro al Islote del Faro desde la costa opuesta
    local faroNode  = { x = faroX,  y = faroY,  z = faroZ,  radius = 450 }
    local shoreNode = { x = shoreX, y = shoreY, z = shoreZ, radius = 580 }
    Setpieces.build_clean_bridge(ctx, geoRng, shoreNode, faroNode, 3, false)

    -- Ciudadela Costera conectada por colina anclada
    local citX = shoreX + fx * 1380
    local citZ = shoreZ + fz * 1380
    local citY = shoreY + 140
    Setpieces.connect_hill(ctx, shoreX + fx * 540, shoreY, shoreZ + fz * 540, citX - fx * 660, citY, citZ - fz * 660, 880)
    Setpieces.spawn_star_citadel(ctx, geoRng, citX, citY, citZ, baseYaw, 680, 9.0)
end

-- ============================================================
-- 7) CIRCUITO / PISTA DE INERCIA (Segmentos procedurales sin auto-interseccion)
-- ============================================================
M.REGISTRY.circuito = function(ctx, geoRng)
    local yaw = geoRng:int(-32768, 32767)
    local turnSign = geoRng:chance(0.5) and 1 or -1
    local fx, fz = Setpieces.dir_from_yaw(yaw)

    -- Plataforma de arranque empalmada con el spawn
    ctx.spawn_block(fx * 540, -2, fz * 540, 1.5, 2.4, 1.0, yaw)
    local curX, curY, curZ = fx * 780, 0, fz * 780

    local segCount = geoRng:int(3, 4)
    local star2Placed = false
    local star3Placed = false

    for seg = 1, segCount do
        local sfx, sfz, srx, srz = Setpieces.basis_from_yaw(yaw)
        local dropSy = geoRng:range(0.95, 1.30)
        local rampSz = geoRng:range(1.65, 2.05)

        -- Bajada de inercia (conectada exacto al borde de salida actual)
        local rEndX, rEndY, rEndZ = Setpieces.spawn_ramp_down(ctx, curX, curY, curZ, 1.4, dropSy, rampSz, yaw)
        ctx.add_main_coin_line(curX + sfx * 80, curY + 15, curZ + sfz * 80, rEndX, rEndY + 25, rEndZ, 4, 20)

        -- Salto o tramo bifurcado segun el segmento
        local gap = geoRng:range(420, 560)
        local apexRad = 520
        local apexX = rEndX + sfx * (gap + apexRad)
        local apexY = rEndY - geoRng:range(40, 90)
        local apexZ = rEndZ + sfz * (gap + apexRad)

        if not ctx.is_space_clear(apexX, apexY, apexZ, apexRad + 100, -280, 280) then
            break
        end

        ctx.spawn_octa(apexX, apexY, apexZ, apexRad / 260.0, 3.2, yaw)
        ctx.add_main_coin_line(rEndX, rEndY + 35, rEndZ, apexX - sfx * 420, apexY + 45, apexZ - sfz * 420, 3, 95)

        -- Desvio lateral de derrape / riesgo-recompensa en segmentos intermedios
        if seg == 1 and not star2Placed then
            local sideX = rEndX + srx * (turnSign * 920)
            local sideZ = rEndZ + srz * (turnSign * 920)
            local sideY = rEndY + 30
            if ctx.is_space_clear(sideX, sideY, sideZ, 520, -250, 250) then
                ctx.spawn_octa(sideX, sideY, sideZ, 1.55, 2.8, yaw)
                ctx.add_detour_spot(sideX, sideY, sideZ, 220, true)
                ctx.register_star_spot(2, sideX, sideY + 210, sideZ, "Linea de Inercia")
                star2Placed = true
            end
        elseif seg == 2 and not star3Placed then
            local sideX = apexX - srx * (turnSign * 980)
            local sideZ = apexZ - srz * (turnSign * 980)
            local sideY = apexY + 40
            if ctx.is_space_clear(sideX, sideY, sideZ, 520, -250, 250) then
                ctx.spawn_block(sideX, sideY, sideZ, 1.65, 2.8, 1.65, yaw)
                ctx.add_detour_spot(sideX, sideY, sideZ, 220, true)
                ctx.queue_enemy(sideX, sideY, sideZ, 1.4, "ground")
                ctx.register_star_spot(3, sideX, sideY + 210, sideZ, "Desvio del Derrape")
                star3Placed = true
            end
        end

        if seg % 2 == 0 then
            ctx.queue_enemy(apexX, apexY, apexZ, 1.4, "ground")
        end

        -- Giro procedural para el siguiente segmento (curva S o curva continua)
        local nextTurn = geoRng:chance(0.65) and turnSign or -turnSign
        local turnAmt = geoRng:pick({ 0x1C00, 0x2400, 0x2C00 })
        yaw = wrap_s16(yaw + nextTurn * turnAmt)
        local nfx, nfz = Setpieces.dir_from_yaw(yaw)
        curX = apexX + nfx * (apexRad - 20)
        curY = apexY
        curZ = apexZ + nfz * (apexRad - 20)
    end

    -- Recta de impulso + rampa ascendente de lanzamiento + Meta
    local ffx, ffz = Setpieces.dir_from_yaw(yaw)
    local boostLen = 960
    local boostX = curX + ffx * (boostLen * 0.5)
    local boostZ = curZ + ffz * (boostLen * 0.5)
    ctx.spawn_block(boostX, curY, boostZ, 1.55, 2.6, boostLen / 500.0, yaw)

    local launchStartX = curX + ffx * boostLen
    local launchStartZ = curZ + ffz * boostLen
    local launchX, launchY, launchZ = Setpieces.spawn_ramp_up(ctx, launchStartX, curY, launchStartZ, 1.35, 1.1, 1.4, yaw)

    local metaX = launchX + ffx * 960
    local metaY = launchY + 35
    local metaZ = launchZ + ffz * 960
    ctx.spawn_octa(metaX, metaY, metaZ, 2.4, 4.0, yaw)
    ctx.add_main_coin_line(launchX, launchY + 40, launchZ, metaX - ffx * 460, metaY + 50, metaZ - ffz * 460, 4, 110)
    ctx.queue_enemy(metaX - ffx * 220, metaY, metaZ - ffz * 220, 1.5, "ground")
    ctx.register_star_spot(1, metaX, metaY + 215, metaZ, "Meta del Circuito")
end

return M
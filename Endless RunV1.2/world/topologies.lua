-- world/topologies.lua
-- Los 7 algoritmos independientes de generacion espacial 3D del GDD (Fase 2):
-- 1) terreno    (Terreno Abierto)
-- 2) fortaleza  (Fortaleza / Cuadricula 3D)
-- 3) islas      (Archipielago Flotante)
-- 4) espiral    (Ascenso Vertical / Espiral)
-- 5) cuevas     (Cuevas / Laberinto)
-- 6) cuenca     (Cuenca Acuatica)
-- 7) circuito   (Circuito / Pista de Inercia)

local PRNGMod   = ER.PRNG
local Setpieces = ER.Setpieces
local wrap_s16  = PRNGMod.wrap_s16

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
-- 1) TERRENO ABIERTO (Relieve continuo con colinas, mesetas y valles)
-- ============================================================
M.REGISTRY.terreno = function(ctx, geoRng)
    local baseYaw = geoRng:int(-32768, 32767)
    local fx, fz = Setpieces.dir_from_yaw(baseYaw)
    local rx, rz = -fz, fx

    ctx.spawn_octa(0, -2, 0, 3.2, 6.0, baseYaw)
    ctx.spawn_block(fx * 1100, 0, fz * 1100, 2.8, 6.0, 2.8, baseYaw)
    ctx.spawn_block(fx * 2250, 0, fz * 2250, 2.6, 6.0, 2.4, baseYaw)

    -- Valle hundido (-160u) a la izquierda
    local valX = fx * 1100 - rx * 1450
    local valZ = fz * 1100 - rz * 1450
    ctx.spawn_block(valX, -160, valZ, 2.5, 5.0, 2.6, baseYaw)
    ctx.spawn_hill(fx * 1100 - rx * 760, -160, fz * 1100 - rz * 760, 2.0, 1.0, 1.15, wrap_s16(baseYaw - 0x4000))
    ctx.add_detour_spot(valX, -160, valZ, 380, true)
    ctx.queue_enemy(valX - rx * 220, -160, valZ - rz * 220, 1.5, "ground")
    ctx.register_star_spot(2, valX - rx * 380, -160 + 200, valZ - rz * 380, "Valle Oculto")

    -- Meseta panoramica (+160u -> +320u) a la derecha
    local ridX = fx * 1150 + rx * 1420
    local ridZ = fz * 1150 + rz * 1420
    ctx.spawn_block(ridX, 160, ridZ, 2.4, 7.5, 2.5, baseYaw)
    ctx.spawn_hill(fx * 1150 + rx * 760, 0, fz * 1150 + rz * 760, 2.0, 1.0, 1.15, wrap_s16(baseYaw + 0x4000))
    ctx.add_detour_spot(ridX, 160, ridZ, 360, true)
    ctx.queue_enemy(ridX + rx * 200, 160, ridZ + rz * 200, 1.4, "ground")

    local peakX = ridX + fx * 1180
    local peakZ = ridZ + fz * 1180
    ctx.spawn_octa(peakX, 320, peakZ, 2.0, 9.0, baseYaw)
    ctx.spawn_hill(ridX + fx * 660, 160, ridZ + fz * 660, 1.7, 1.0, 1.05, baseYaw)
    ctx.add_detour_spot(peakX, 320, peakZ, 260, true)
    ctx.register_star_spot(3, peakX, 320 + 205, peakZ, "Mirador del Risco")

    -- Subida principal continua hacia la Ciudadela
    local midPlatX = fx * 3450
    local midPlatZ = fz * 3450
    ctx.spawn_hill(fx * 2840, 0, fz * 2840, 2.1, 1.0, 1.15, baseYaw)
    ctx.spawn_block(midPlatX, 160, midPlatZ, 2.5, 7.5, 2.4, baseYaw)
    ctx.add_main_coin_line(fx * 600, 10, fz * 600, fx * 2200, 10, fz * 2200, 5, 20)
    ctx.add_main_coin_line(fx * 2550, 20, fz * 2550, fx * 3200, 180, fz * 3200, 4, 30)
    ctx.queue_enemy(fx * 1650, 0, fz * 1650, 1.4, "ground")
    ctx.queue_enemy(midPlatX, 160, midPlatZ, 1.5, "ground")

    -- Atajo elevado entre mirador derecho y meseta central
    local bridgeX = (peakX + midPlatX) * 0.5
    local bridgeZ = (peakZ + midPlatZ) * 0.5
    ctx.spawn_block(bridgeX, 250, bridgeZ, 1.2, 2.2, 1.6, wrap_s16(baseYaw - 0x2000))

    local citX = fx * 4850
    local citZ = fz * 4850
    ctx.spawn_hill(fx * 4120, 160, fz * 4120, 1.85, 1.0, 1.15, baseYaw)
    ctx.add_main_coin_line(fx * 3800, 180, fz * 3800, fx * 4400, 340, fz * 4400, 4, 35)
    Setpieces.spawn_star_citadel(ctx, geoRng, citX, 320, citZ, baseYaw, 700, 9.0)
end

-- ============================================================
-- 2) FORTALEZA / CUADRICULA 3D (Murallas, patios, puentes y pisos)
-- ============================================================
M.REGISTRY.fortaleza = function(ctx, geoRng)
    local baseYaw = geoRng:int(-32768, 32767)
    local fx, fz = Setpieces.dir_from_yaw(baseYaw)
    local rx, rz = -fz, fx
    local CELL = 900

    local function grid_pos(gx, gz)
        return fx * (gz * CELL) + rx * (gx * CELL), fz * (gz * CELL) + rz * (gx * CELL)
    end

    local function place_cell(gx, gz, y, thick, sx, sz)
        local x, z = grid_pos(gx, gz)
        ctx.spawn_block(x, y, z, sx or 1.85, thick or 7.0, sz or 1.85, baseYaw)
        return x, z
    end

    ctx.spawn_block(fx * 450, 0, fz * 450, 1.4, 6.0, 1.6, baseYaw)
    ctx.add_main_coin_line(fx * 250, 15, fz * 250, fx * 900, 15, fz * 900, 3, 15)

    for gx = -1, 1 do
        for gz = 1, 2 do
            place_cell(gx, gz, 0, 7.0)
        end
    end
    local cx1, cz1 = grid_pos(0, 1.5)
    ctx.queue_enemy(cx1, 0, cz1, 1.5, "ground")

    -- Murallas laterales (+240u) con rampas de acceso
    local lx1, lz1 = place_cell(-2, 1, 240, 9.5)
    local lx2, lz2 = place_cell(-2, 2, 240, 9.5)
    local lx3, lz3 = place_cell(-2, 3, 240, 9.5)
    ctx.spawn_ramp(lx1 + rx * 480, 0, lz1 + rz * 480, 0.95, 0.96, 1.15, wrap_s16(baseYaw - 0x4000))
    ctx.add_detour_spot(lx2, 240, lz2, 280, true)
    ctx.queue_enemy(lx3, 240, lz3, 1.4, "ground")

    local rx1, rz1 = place_cell(2, 1, 240, 9.5)
    local rx2, rz2 = place_cell(2, 2, 240, 9.5)
    local rx3, rz3 = place_cell(2, 3, 240, 9.5)
    ctx.spawn_ramp(rx1 - rx * 480, 0, rz1 - rz * 480, 0.95, 0.96, 1.15, wrap_s16(baseYaw + 0x4000))
    ctx.add_detour_spot(rx2, 240, rz2, 280, true)
    ctx.queue_enemy(rx2, 240, rz2, 1.4, "ground")

    for gx = -1, 1 do
        place_cell(gx, 3, 240, 2.6, 1.85, 1.25)
    end
    local p3x, p3z = grid_pos(0, 3)
    ctx.add_main_coin_line(lx3, 255, lz3, p3x, 255, p3z, 4, 20)

    -- Muro de wall-kick central (atajo directo desde el patio inferior)
    local wx, wz = grid_pos(0, 2.42)
    ctx.spawn_wall(wx, 0, wz, 1.35, 0.65, 1.4, baseYaw)

    -- Torreon oeste (+520u)
    local twX, twZ = place_cell(-2, 4, 520, 11.5, 1.75, 1.75)
    ctx.spawn_ramp(lx3 + fx * 420, 240, lz3 + fz * 420, 0.95, 1.12, 1.15, baseYaw)
    ctx.add_detour_spot(twX, 520, twZ, 260, true)
    ctx.register_star_spot(2, twX, 520 + 210, twZ, "Torreon Oeste")

    -- Camara inferior secreta bajo el puente (+0u en gz = 3)
    local subX, subZ = place_cell(0, 3, -120, 3.0, 1.6, 1.6)
    ctx.add_detour_spot(subX, -120, subZ, 220, false)
    ctx.register_star_spot(3, subX, -120 + 185, subZ, "Boveda del Patio")

    local b4x, b4z = place_cell(0, 4, 380, 8.5, 1.9, 1.9)
    ctx.spawn_ramp(p3x + fx * 380, 240, p3z + fz * 380, 1.05, 0.56, 1.1, baseYaw)
    ctx.add_main_coin_line(p3x, 260, p3z, b4x, 400, b4z, 4, 25)
    ctx.queue_enemy(b4x, 380, b4z, 1.5, "ground")

    local citX, citZ = grid_pos(0, 5.4)
    ctx.spawn_block(fx * (4.7 * CELL), 380, fz * (4.7 * CELL), 1.3, 4.0, 1.2, baseYaw)
    Setpieces.spawn_star_citadel(ctx, geoRng, citX, 380, citZ, baseYaw, 720, 10.0)
end

-- ============================================================
-- 3) ARCHIPIELAGO FLOTANTE (Islas sobre vacio + bifurcacion asimetrica)
-- ============================================================
M.REGISTRY.islas = function(ctx, geoRng)
    local turnSign = geoRng:chance(0.5) and 1 or -1
    local startYaw = geoRng:int(-32768, 32767)

    local spawnNode = { x = 0, y = 0, z = 0, radius = 380, yaw = startYaw }
    local sx, sz = Setpieces.dir_from_yaw(startYaw)

    local n1Rad = 580
    local n1Dist = spawnNode.radius + n1Rad + geoRng:range(760, 960)
    local n1 = {
        x = sx * n1Dist,
        y = geoRng:range(150, 210),
        z = sz * n1Dist,
        radius = n1Rad,
        yaw = startYaw,
    }
    ctx.spawn_octa(n1.x, n1.y, n1.z, n1.radius / 260.0, 3.6, n1.yaw)
    Setpieces.build_clean_bridge(ctx, geoRng, spawnNode, n1, 1, false)
    ctx.queue_enemy(n1.x, n1.y, n1.z, 1.4, "ground")

    -- Bifurcacion asimetrica: Ruta A (ancha/estable) vs Ruta B (atajo tecnico + tesoro)
    local yawA = wrap_s16(startYaw + turnSign * 0x2600)
    local yawB = wrap_s16(startYaw - turnSign * 0x2800)
    local ax, az = Setpieces.dir_from_yaw(yawA)
    local bx, bz = Setpieces.dir_from_yaw(yawB)

    local nA = {
        x = n1.x + ax * (n1.radius + 540 + 820),
        y = n1.y + 180,
        z = n1.z + az * (n1.radius + 540 + 820),
        radius = 540,
        yaw = yawA,
    }
    ctx.spawn_block(nA.x, nA.y, nA.z, (nA.radius * 2.0) / 500.0, 3.8, (nA.radius * 2.0) / 500.0, nA.yaw)
    Setpieces.build_clean_bridge(ctx, geoRng, n1, nA, 2, false)
    ctx.queue_enemy(nA.x, nA.y, nA.z, 1.5, "ground")

    local nB = {
        x = n1.x + bx * (n1.radius + 430 + 860),
        y = n1.y + 240,
        z = n1.z + bz * (n1.radius + 430 + 860),
        radius = 430,
        yaw = yawB,
    }
    ctx.spawn_octa(nB.x, nB.y, nB.z, nB.radius / 260.0, 2.8, nB.yaw)
    Setpieces.build_clean_bridge(ctx, geoRng, n1, nB, 2, false)
    ctx.add_detour_spot(nB.x, nB.y, nB.z, 250, true)

    local treasX = nB.x + bx * (nB.radius + 440 + 680)
    local treasZ = nB.z + bz * (nB.radius + 440 + 680)
    local treasY = nB.y + 160
    if math.abs(treasX) < 6500 and math.abs(treasZ) < 6500 then
        local tNode = { x = treasX, y = treasY, z = treasZ, radius = 440, yaw = yawB }
        ctx.spawn_octa(treasX, treasY, treasZ, 440 / 260.0, 3.0, yawB)
        Setpieces.build_clean_bridge(ctx, geoRng, nB, tNode, 3, false)
        ctx.add_detour_spot(treasX, treasY, treasZ, 260, true)
        ctx.queue_enemy(treasX, treasY, treasZ, 1.4, "ground")
        ctx.register_star_spot(2, treasX, treasY + 210, treasZ, "Isla del Atajo")
    end

    local convDist = 1750
    local cit = {
        x = n1.x + sx * (n1.radius + 700 + convDist),
        y = n1.y + 400,
        z = n1.z + sz * (n1.radius + 700 + convDist),
        radius = 700,
        yaw = startYaw,
    }
    Setpieces.build_clean_bridge(ctx, geoRng, nA, cit, 4, false)
    Setpieces.build_clean_bridge(ctx, geoRng, nB, cit, 4, false)

    local gauntletYaw = wrap_s16(startYaw + turnSign * 0x2000)
    Setpieces.spawn_star_citadel(ctx, geoRng, cit.x, cit.y, cit.z, gauntletYaw, cit.radius, 4.2)
end

-- ============================================================
-- 4) ASCENSO VERTICAL / ESPIRAL (Huella compacta, crecimiento agresivo en Y)
--    Fallar un salto hace perder pisos en lugar de muerte instantanea obligatoria.
-- ============================================================
M.REGISTRY.espiral = function(ctx, geoRng)
    local startYaw = geoRng:int(-32768, 32767)
    local turnSign = geoRng:chance(0.5) and 1 or -1
    local fx, fz = Setpieces.dir_from_yaw(startYaw)

    -- Centro de la torre frente al spawn
    local centerDist = 1280
    local cx = fx * centerDist
    local cz = fz * centerDist

    -- Gran base circular segura (atrapa caidas desde pisos bajos) + puente de entrada
    ctx.spawn_block(fx * 560, 0, fz * 560, 1.35, 3.0, 1.4, startYaw)
    ctx.spawn_octa(cx, 0, cz, 4.2, 6.0, startYaw)

    -- Nucleo monolitico central que sube hasta y = 2160
    ctx.spawn_octa(cx, 2160, cz, 1.95, 18.2, startYaw)

    -- 12 peldanos en espiral continua alrededor del nucleo (orbitando ~2 vueltas completas)
    local totalSteps = 12
    local stepH = 180
    local prevX, prevY, prevZ = cx - fx * 920, 0, cz - fz * 920
    local baseAngle = wrap_s16(startYaw + 0x8000) -- empieza del lado que mira al spawn

    for s = 1, totalSteps do
        local ang = wrap_s16(baseAngle + turnSign * (s * 0x1A50))
        local ax, az = Setpieces.dir_from_yaw(ang)
        local isCatchTier = (s % 4 == 0)
        local orbitR = isCatchTier and 940 or geoRng:range(860, 980)
        local px = cx + ax * orbitR
        local py = s * stepH
        local pz = cz + az * orbitR

        if isCatchTier then
            -- Terraza amplia de descanso y retencion de caidas
            ctx.spawn_octa(px, py, pz, 1.75, 2.8, ang)
            ctx.add_detour_spot(px, py, pz, 230, (s == 8))
            ctx.queue_enemy(px, py, pz, 1.4, "ground")
        elseif s == 3 or s == 9 then
            -- Plataforma giratoria intermedia
            local sp = ctx.spawn_spinner(px, py, pz, 1.05, 0.85, ang, turnSign * geoRng:int(110, 155))
            if not sp then
                ctx.spawn_block(px, py, pz, 1.25, 2.2, 1.25, ang)
            end
        elseif s == 6 then
            -- Elevador vertical que conecta piso 5 con piso 7 (y permite salto lateral)
            ctx.spawn_mover(px, py, pz, 1.2, 1.2, 0, 1, 0, 175, 0.042, 0)
        else
            local scale = geoRng:range(1.18, 1.38)
            ctx.spawn_block(px, py, pz, scale, 2.2, scale, ang)
            if s % 2 == 1 then
                ctx.add_main_coin_line(prevX, prevY + 20, prevZ, px, py + 20, pz, 3, 75)
            end
        end

        -- Muro de atajo vertical cada 5 pisos (permite saltarse 2 peldanos con wall-kick)
        if s == 2 or s == 7 then
            local wx = cx + ax * (orbitR + 340)
            local wz = cz + az * (orbitR + 340)
            ctx.spawn_wall(wx, py, wz, 1.0, 0.95, 1.2, ang)
        end

        -- Balcon exterior en el piso 6 con Estrella secundaria + desvios
        if s == 6 then
            local balX = cx + ax * (orbitR + 680)
            local balZ = cz + az * (orbitR + 680)
            ctx.spawn_octa(balX, py + 40, balZ, 1.45, 2.4, ang)
            ctx.add_detour_spot(balX, py + 40, balZ, 210, true)
            ctx.register_star_spot(2, balX, py + 235, balZ, "Balcon de la Espiral")
        end

        -- Guardian aereo en la mitad superior
        if s == 10 then
            ctx.queue_enemy(px, py + 200, pz, 1.0, "air")
        end

        prevX, prevY, prevZ = px, py, pz
    end

    -- Balcon exterior alto en el piso 10 con 3ra estrella
    local hiAng = wrap_s16(baseAngle + turnSign * (10 * 0x1A50))
    local hx, hz = Setpieces.dir_from_yaw(hiAng)
    local hiX = cx + hx * 1600
    local hiZ = cz + hz * 1600
    ctx.spawn_block(hiX, 1820, hiZ, 1.3, 2.4, 1.3, hiAng)
    ctx.add_detour_spot(hiX, 1820, hiZ, 190, true)
    ctx.register_star_spot(3, hiX, 1820 + 205, hiZ, "Atalaya del Viento")

    -- Cima del monolito central: Estrella Principal
    ctx.add_main_coin_line(prevX, prevY + 30, prevZ, cx, 2190, cz, 4, 80)
    ctx.register_star_spot(1, cx, 2160 + 210, cz, "Cima de la Espiral")
end

-- ============================================================
-- 5) CUEVAS / LABERINTO (Camaras interiores con techo, tuneles y bifurcaciones)
-- ============================================================
M.REGISTRY.cuevas = function(ctx, geoRng)
    local baseYaw = geoRng:int(-32768, 32767)
    local fx, fz = Setpieces.dir_from_yaw(baseYaw)
    local rx, rz = -fz, fx

    -- Entrada de la gruta desde la plataforma de spawn
    local t1EndX, _, t1EndZ = Setpieces.spawn_covered_tunnel(ctx, fx * 340, 0, fz * 340, baseYaw, 760, 720, 560, true)
    ctx.add_main_coin_line(fx * 420, 20, fz * 420, t1EndX, 20, t1EndZ, 3, 20)

    -- Camara Central (hub subterráneo con pilares y tragaluz)
    local c1Half = 950
    local c1X = t1EndX + fx * c1Half
    local c1Z = t1EndZ + fz * c1Half
    Setpieces.spawn_cave_chamber(ctx, c1X, 0, c1Z, baseYaw, c1Half, 700, {
        skylight = true,
        pillars = true,
        openBack = true,
        openFront = true,
        openLeft = true,
        openRight = true,
    })
    ctx.queue_enemy(c1X, 0, c1Z, 1.5, "ground")

    -- Rama Izquierda: Descenso a Gruta Profunda (-250u, cerrada con techo)
    local leftYaw = wrap_s16(baseYaw - 0x4000)
    local lRampEndX, lRampEndY, lRampEndZ = Setpieces.spawn_ramp_down(ctx, c1X - rx * c1Half, 0, c1Z - rz * c1Half, 1.35, 1.0, 1.25, leftYaw)
    local gHalf = 780
    local gX = lRampEndX - rx * gHalf
    local gZ = lRampEndZ - rz * gHalf
    Setpieces.spawn_cave_chamber(ctx, gX, lRampEndY, gZ, leftYaw, gHalf, 660, {
        roof = true,
        pillars = true,
        openBack = true,
    })
    ctx.add_detour_spot(gX, lRampEndY, gZ, 300, true)
    ctx.queue_enemy(gX - rx * 160, lRampEndY, gZ - rz * 160, 1.4, "ground")
    ctx.register_star_spot(2, gX - rx * 320, lRampEndY + 205, gZ - rz * 320, "Gruta Profunda")

    -- Rama Derecha: Galeria Alta (+250u) -> Atajo interno hacia la Camara del Santuario
    local rightYaw = wrap_s16(baseYaw + 0x4000)
    local rRampEndX, rRampEndY, rRampEndZ = Setpieces.spawn_ramp_up(ctx, c1X + rx * c1Half, 0, c1Z + rz * c1Half, 1.3, 1.0, 1.2, rightYaw)
    local rHalf = 720
    local rX = rRampEndX + rx * rHalf
    local rZ = rRampEndZ + rz * rHalf
    Setpieces.spawn_cave_chamber(ctx, rX, rRampEndY, rZ, rightYaw, rHalf, 640, {
        roof = true,
        openBack = true,
        openLeft = true, -- conecta hacia adelante (direccion baseYaw)
    })
    ctx.add_detour_spot(rX, rRampEndY, rZ, 260, true)
    ctx.register_star_spot(3, rX + rx * 220, rRampEndY + 205, rZ + rz * 220, "Galeria de los Pilares")

    -- Pasaje frontal principal (cruce con foso interno y puente cubierto)
    local t2EndX, _, t2EndZ = Setpieces.spawn_covered_tunnel(ctx, c1X + fx * c1Half, 0, c1Z + fz * c1Half, baseYaw, 1050, 740, 620, true)
    ctx.add_main_coin_line(c1X + fx * (c1Half + 120), 25, c1Z + fz * (c1Half + 120), t2EndX - fx * 120, 25, t2EndZ - fz * 120, 4, 30)

    -- Tunel elevado paralelo desde la Galeria Derecha convergiendo al Santuario (bifurcacion real)
    Setpieces.spawn_covered_tunnel(ctx, rX + fx * rHalf, rRampEndY, rZ + fz * rHalf, baseYaw, 1280, 620, 560, true)

    -- Camara del Santuario Subterraneo (gran caverna con pozo de luz hacia la Estrella #1)
    local sHalf = 920
    local sX = t2EndX + fx * sHalf
    local sZ = t2EndZ + fz * sHalf
    Setpieces.spawn_cave_chamber(ctx, sX, 0, sZ, baseYaw, sHalf, 760, {
        skylight = true,
        openBack = true,
        openRight = true,
    })
    ctx.queue_enemy(sX - fx * 220, 0, sZ - fz * 220, 1.5, "ground")

    -- Pozo de wall-kick que atraviesa el tragaluz hasta el altar superior sobre la caverna
    local topY, altarX, altarZ = Setpieces.spawn_stone_wallkick_shaft(ctx, sX + fx * 120, 0, sZ + fz * 120, baseYaw, 1.7, 380)
    ctx.add_detour_spot(altarX, topY, altarZ, 220, true)
    ctx.register_star_spot(1, altarX, topY + 200, altarZ, "Santuario Subterraneo")
end

-- ============================================================
-- 6) CUENCA ACUATICA (Relieve por encima y por debajo de la cota de agua)
--    Lista para acoplarse al plano de agua dinamico (waterLevel = -120).
-- ============================================================
M.REGISTRY.cuenca = function(ctx, geoRng)
    local baseYaw = geoRng:int(-32768, 32767)
    local fx, fz = Setpieces.dir_from_yaw(baseYaw)
    local rx, rz = -fz, fx

    -- Embarcadero / costa inicial sobre el nivel del agua (y = 0..+80)
    ctx.spawn_block(fx * 550, 0, fz * 550, 2.2, 4.0, 1.5, baseYaw)
    ctx.spawn_octa(-rx * 950, 80, -rz * 950, 2.2, 6.5, baseYaw)
    ctx.spawn_hill(-rx * 480, 0, -rz * 480, 1.4, 0.5, 1.0, wrap_s16(baseYaw - 0x4000))

    -- Playa en pendiente suave bajando desde la costa (y = 0) hacia el lecho marino (y = -520)
    local b1X, b1Y, b1Z = Setpieces.spawn_hill_down(ctx, fx * 920, 0, fz * 920, 2.6, 1.6, 1.35, baseYaw)
    local b2X, b2Y, b2Z = Setpieces.spawn_hill_down(ctx, b1X, b1Y, b1Z, 2.8, 1.65, 1.35, baseYaw)

    -- Gran lecho sumergido de la cuenca (y = -520, muy por debajo de waterLevel = -120)
    local basinX = b2X + fx * 820
    local basinZ = b2Z + fz * 820
    ctx.spawn_block(basinX, b2Y, basinZ, 4.2, 3.5, 3.6, baseYaw)
    ctx.spawn_block(basinX - rx * 1450, b2Y, basinZ - rz * 1450, 2.8, 3.5, 2.8, baseYaw)
    ctx.spawn_block(basinX + rx * 1450, b2Y, basinZ + rz * 1450, 2.8, 3.5, 2.8, baseYaw)

    -- Gruta submarina al oeste del lecho (techo sumergido + tesoro + Estrella #2)
    local caveX = basinX - rx * 1450
    local caveZ = basinZ - rz * 1450
    Setpieces.spawn_cave_chamber(ctx, caveX, b2Y, caveZ, wrap_s16(baseYaw - 0x4000), 680, 440, {
        roof = true,
        openBack = true,
    })
    ctx.add_detour_spot(caveX, b2Y, caveZ, 280, true)
    ctx.register_star_spot(2, caveX - rx * 200, b2Y + 195, caveZ - rz * 200, "Gruta Sumergida")

    -- Ruinas / pilares hundidos al este del lecho + elevador de retorno a superficie
    local ruinX = basinX + rx * 1450
    local ruinZ = basinZ + rz * 1450
    ctx.spawn_wall(ruinX + fx * 220, b2Y, ruinZ + fz * 220, 1.0, 0.9, 1.6, baseYaw)
    ctx.spawn_wall(ruinX - fx * 220, b2Y, ruinZ - fz * 220, 1.0, 0.9, 1.6, baseYaw)
    ctx.add_detour_spot(ruinX, b2Y, ruinZ, 280, true)
    ctx.queue_enemy(basinX, b2Y, basinZ, 1.5, "ground")

    -- Muelle elevado y pasarelas sobre el agua (y = +60) cruzando la bahia
    local isl1X = fx * 1950 + rx * 420
    local isl1Z = fz * 1950 + rz * 420
    ctx.spawn_octa(isl1X, 60, isl1Z, 1.85, 6.2, baseYaw)
    ctx.spawn_block(fx * 1250 + rx * 210, 30, fz * 1250 + rz * 210, 0.85, 1.2, 2.1, wrap_s16(baseYaw + 0x1000))
    ctx.add_main_coin_line(fx * 800, 50, fz * 800, isl1X, 90, isl1Z, 4, 30)

    -- Elevador vertical desde el lecho marino hasta la isla central (asegura salida incluso sin agua)
    ctx.spawn_mover(isl1X - rx * 620, (b2Y + 60) * 0.5, isl1Z - rz * 620, 1.15, 1.15, 0, 1, 0, math.abs(60 - b2Y) * 0.48, 0.036, 0)

    -- Isla Faro al fondo izquierdo (+220u) con Estrella #3
    local faroX = basinX + fx * 420 - rx * 1350
    local faroZ = basinZ + fz * 420 - rz * 1350
    ctx.spawn_octa(faroX, 220, faroZ, 1.75, 7.6, baseYaw)
    ctx.add_detour_spot(faroX, 220, faroZ, 230, true)
    ctx.register_star_spot(3, faroX, 220 + 215, faroZ, "Islote del Faro")

    -- Costa opuesta elevada (+200u) con rampa de subida desde el lecho y puente desde la isla central
    local shoreX = basinX + fx * 1550
    local shoreZ = basinZ + fz * 1550
    ctx.spawn_block(shoreX, 180, shoreZ, 2.6, 7.6, 2.2, baseYaw)
    -- Puente movil sobre la superficie del agua
    local midSurfX = (isl1X + shoreX) * 0.5
    local midSurfZ = (isl1Z + shoreZ) * 0.5
    local sdx, sdz = shoreX - isl1X, shoreZ - isl1Z
    local sLen = math.sqrt(sdx * sdx + sdz * sdz)
    ctx.spawn_mover(midSurfX, 110, midSurfZ, 1.3, 1.3, sdx / sLen, 0.05, sdz / sLen, 280, 0.038, 0)
    ctx.add_main_coin_line(isl1X, 110, isl1Z, shoreX, 200, shoreZ, 4, 65)

    -- Ciudadela Costera en el acantilado final
    local citX = shoreX + fx * 1250
    local citZ = shoreZ + fz * 1250
    ctx.spawn_hill(shoreX + fx * 640, 180, shoreZ + fz * 640, 1.8, 0.9, 1.05, baseYaw)
    Setpieces.spawn_star_citadel(ctx, geoRng, citX, 320, citZ, baseYaw, 680, 9.0)
end

-- ============================================================
-- 7) CIRCUITO / PISTA DE INERCIA (Velocidad, dives, descensos y atajos)
-- ============================================================
M.REGISTRY.circuito = function(ctx, geoRng)
    local yaw1 = geoRng:int(-32768, 32767)
    local turnSign = geoRng:chance(0.5) and 1 or -1
    local fx1, fz1 = Setpieces.dir_from_yaw(yaw1)

    -- Recta de arranque y lanzadera descendente (toma de inercia con dive/slide-kick)
    ctx.spawn_block(fx1 * 480, 0, fz1 * 480, 1.5, 2.4, 1.1, yaw1)
    local r1X, r1Y, r1Z = Setpieces.spawn_ramp_down(ctx, fx1 * 720, 0, fz1 * 720, 1.45, 1.15, 1.8, yaw1)
    ctx.add_main_coin_line(fx1 * 760, 10, fz1 * 760, r1X, r1Y + 20, r1Z, 5, 25)

    -- Salto de impulso al Curvon 1 (permite long-jump directo o rodar por la rampa)
    local gap1 = 460
    local apex1X = r1X + fx1 * (gap1 + 520)
    local apex1Y = r1Y - 80
    local apex1Z = r1Z + fz1 * (gap1 + 520)
    ctx.spawn_octa(apex1X, apex1Y, apex1Z, 2.15, 3.2, yaw1)
    ctx.add_main_coin_line(r1X, r1Y + 30, r1Z, apex1X - fx1 * 480, apex1Y + 40, apex1Z - fz1 * 480, 3, 95)

    -- Curva de 60 grados + BIFURCACION ASIMETRICA DE VELOCIDAD
    local yaw2 = wrap_s16(yaw1 + turnSign * 0x2AAA)
    local fx2, fz2 = Setpieces.dir_from_yaw(yaw2)
    local rx2, rz2 = -fz2, fx2

    -- Carril A (Exterior amplio, seguro, con desvio de monedas)
    local aStartX = apex1X + fx2 * 520 + rx2 * (turnSign * 360)
    local aStartZ = apex1Z + fz2 * 520 + rz2 * (turnSign * 360)
    local a1X, a1Y, a1Z = Setpieces.spawn_ramp_down(ctx, aStartX, apex1Y, aStartZ, 1.35, 1.0, 1.75, yaw2)
    ctx.spawn_block(a1X + fx2 * 520, a1Y, a1Z + fz2 * 520, 1.65, 2.6, 2.1, yaw2)
    ctx.add_detour_spot(a1X + fx2 * 520, a1Y, a1Z + fz2 * 520, 260, true)
    ctx.queue_enemy(a1X + fx2 * 520, a1Y, a1Z + fz2 * 520, 1.4, "ground")

    -- Carril B (Interior estrecho de alto riesgo: plataforma giratoria + salto de inercia -> Estrella #2)
    local bMidX = apex1X + fx2 * 1050 - rx2 * (turnSign * 420)
    local bMidZ = apex1Z + fz2 * 1050 - rz2 * (turnSign * 420)
    local bMidY = apex1Y - 120
    ctx.spawn_block(bMidX, bMidY, bMidZ, 0.95, 2.0, 1.8, yaw2)
    ctx.add_detour_spot(bMidX, bMidY, bMidZ, 175, true)
    ctx.register_star_spot(2, bMidX, bMidY + 215, bMidZ, "Linea de Inercia")

    -- Curvon 2 de convergencia
    local apex2X = apex1X + fx2 * 2350
    local apex2Y = a1Y - 60
    local apex2Z = apex1Z + fz2 * 2350
    ctx.spawn_octa(apex2X, apex2Y, apex2Z, 2.3, 3.2, yaw2)
    ctx.add_main_coin_line(bMidX + fx2 * 380, bMidY + 30, bMidZ + fz2 * 380, apex2X - fx2 * 450, apex2Y + 40, apex2Z - fz2 * 450, 3, 90)

    -- Tramo final de velocidad (segundo giro + doble bajada encadenada + rampa de salto a la Meta)
    local yaw3 = wrap_s16(yaw2 + turnSign * 0x2AAA)
    local fx3, fz3 = Setpieces.dir_from_yaw(yaw3)
    local rx3, rz3 = -fz3, fx3

    local r2X, r2Y, r2Z = Setpieces.spawn_ramp_down(ctx, apex2X + fx3 * 520, apex2Y, apex2Z + fz3 * 520, 1.4, 1.25, 1.85, yaw3)
    ctx.add_main_coin_line(apex2X + fx3 * 560, apex2Y + 10, apex2Z + fz3 * 560, r2X, r2Y + 15, r2Z, 5, 25)

    -- Isla lateral de riesgo/recompensa junto al tramo final (salto lateral con inercia)
    local sideX = r2X + rx3 * (turnSign * 920)
    local sideZ = r2Z + rz3 * (turnSign * 920)
    ctx.spawn_octa(sideX, r2Y + 40, sideZ, 1.55, 2.8, yaw3)
    ctx.add_detour_spot(sideX, r2Y + 40, sideZ, 230, true)
    ctx.register_star_spot(3, sideX, r2Y + 245, sideZ, "Desvio del Derrape")

    -- Plataforma de impulso + rampa ascendente de lanzamiento final
    local boostX = r2X + fx3 * 550
    local boostZ = r2Z + fz3 * 550
    ctx.spawn_block(boostX, r2Y, boostZ, 1.55, 2.6, 2.2, yaw3)
    local launchX, launchY, launchZ = Setpieces.spawn_ramp_up(ctx, boostX + fx3 * 520, r2Y, boostZ + fz3 * 520, 1.35, 1.15, 1.4, yaw3)

    -- Plataforma de Meta (salto aereo desde la lanzadera -> Estrella Principal)
    local metaX = launchX + fx3 * 980
    local metaY = launchY + 40
    local metaZ = launchZ + fz3 * 980
    ctx.spawn_octa(metaX, metaY, metaZ, 2.4, 4.0, yaw3)
    ctx.add_main_coin_line(launchX, launchY + 35, launchZ, metaX - fx3 * 480, metaY + 45, metaZ - fz3 * 480, 4, 110)
    ctx.queue_enemy(metaX - fx3 * 220, metaY, metaZ - fz3 * 220, 1.5, "ground")
    ctx.register_star_spot(1, metaX, metaY + 215, metaZ, "Meta del Circuito")
end

return M
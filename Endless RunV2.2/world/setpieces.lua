-- world/setpieces.lua
-- Modulos de verbo (setpieces) - Fase 3.5:
-- Rampas/colinas anti-traspaso, perimetro sellado, Bastion de Jefe con presencia,
-- Acantilado con Cascada + Cueva interior (inf_waterfall), Cumbre de Planeo (Wing Cap)
-- y 5 hitos finales distintos para que cada semilla tenga silueta unica.

local PRNGMod   = ER.PRNG
local Objects   = ER.Objects
local wrap_s16  = PRNGMod.wrap_s16
local clamp_val = PRNGMod.clamp_val

local M = {}

local ARENA_SAFE_LIMIT = 6950

function M.dir_from_yaw(yaw)
    local rad = (yaw / 32768.0) * math.pi
    return math.sin(rad), math.cos(rad)
end

-- Base ortogonal exacta en SM64:
-- forward = yaw | right = yaw - 0x4000 | left = yaw + 0x4000
function M.basis_from_yaw(yaw)
    local y = wrap_s16(yaw)
    local fx, fz = M.dir_from_yaw(y)
    local rightYaw = wrap_s16(y - 0x4000)
    local leftYaw  = wrap_s16(y + 0x4000)
    local rx, rz   = M.dir_from_yaw(rightYaw)
    return fx, fz, rx, rz, leftYaw, rightYaw
end

function M.in_arena_bounds(x, z, margin)
    local lim = ARENA_SAFE_LIMIT - (margin or 550)
    return math.abs(x) <= lim and math.abs(z) <= lim
end

-- Altura exacta del centro de un sector inf_terrain (perimetro y=0, loma central +110*sy)
function M.terrain_center_y(baseY, sy)
    return baseY + (110.0 * (sy or 1.0))
end

-- Conecta dos niveles con rampa solida a ras superior (+4u) sin incrustarse en muros ni bloques
function M.connect_ramp(ctx, x1, y1, z1, x2, y2, z2, width, opts)
    opts = opts or {}
    local lowX, lowY, lowZ, highX, highY, highZ
    if y2 >= y1 then
        lowX, lowY, lowZ    = x1, y1, z1
        highX, highY, highZ = x2, y2, z2
    else
        lowX, lowY, lowZ    = x2, y2, z2
        highX, highY, highZ = x1, y1, z1
    end

    local dx = highX - lowX
    local dz = highZ - lowZ
    local dy = highY - lowY
    local horiz = math.sqrt(dx * dx + dz * dz)
    if horiz < 60 or dy < 20 then return nil end

    local ux, uz = dx / horiz, dz / horiz
    local yaw = atan2s(dz, dx)

    local minHoriz = opts.allowSteep and math.max(260, dy * 1.45) or math.max(360, dy * 1.90)
    if horiz < minHoriz then
        local extra = minHoriz - horiz
        lowX = lowX - ux * extra
        lowZ = lowZ - uz * extra
        horiz = minHoriz
    end

    local botOverlap = opts.botOverlap or 0
    local topOverlap = opts.topOverlap or 12
    local pLowX  = lowX - ux * botOverlap
    local pLowZ  = lowZ - uz * botOverlap
    local pHighX = highX + ux * topOverlap
    local pHighZ = highZ + uz * topOverlap
    local totalLen = horiz + botOverlap + topOverlap

    local cx = (pLowX + pHighX) * 0.5
    local cz = (pLowZ + pHighZ) * 0.5
    local sx = (width or 450) / 500.0
    local sy = (dy + 2.0) / 250.0
    local sz = totalLen / 500.0
    local surf = opts.slide and Objects.SURF_SLIDE or opts.surface

    return ctx.spawn_ramp(cx, lowY + 4.0, cz, sx, sy, sz, yaw, surf, opts.material)
end

-- Conecta dos terrazas con colina ancha anclada (inf_hill: alto base 160u, +4u al pie)
function M.connect_hill(ctx, x1, y1, z1, x2, y2, z2, width, opts)
    opts = opts or {}
    local lowX, lowY, lowZ, highX, highY, highZ
    if y2 >= y1 then
        lowX, lowY, lowZ    = x1, y1, z1
        highX, highY, highZ = x2, y2, z2
    else
        lowX, lowY, lowZ    = x2, y2, z2
        highX, highY, highZ = x1, y1, z1
    end

    local dx = highX - lowX
    local dz = highZ - lowZ
    local dy = highY - lowY
    local horiz = math.sqrt(dx * dx + dz * dz)
    if horiz < 80 or dy < 16 then return nil end

    local ux, uz = dx / horiz, dz / horiz
    local yaw = atan2s(dz, dx)
    local minHoriz = math.max(380, dy * 2.05)
    if horiz < minHoriz then
        local extra = minHoriz - horiz
        lowX = lowX - ux * extra
        lowZ = lowZ - uz * extra
        horiz = minHoriz
    end

    local botOverlap = opts.botOverlap or 0
    local topOverlap = opts.topOverlap or 16
    local pLowX  = lowX - ux * botOverlap
    local pLowZ  = lowZ - uz * botOverlap
    local pHighX = highX + ux * topOverlap
    local pHighZ = highZ + uz * topOverlap
    local totalLen = horiz + botOverlap + topOverlap

    local cx = (pLowX + pHighX) * 0.5
    local cz = (pLowZ + pHighZ) * 0.5
    local sx = (width or 860) / 500.0
    local sy = (dy + 2.0) / 160.0
    local sz = totalLen / 500.0

    return ctx.spawn_hill(cx, lowY + 4.0, cz, sx, sy, sz, yaw, opts.surface, opts.material)
end

-- Conecta dos bordes nivelados con un puente arqueado inf_bridge (base 400x1000u)
function M.connect_bridge(ctx, x1, y1, z1, x2, y2, z2, width, opts)
    opts = opts or {}
    local dx = x2 - x1
    local dz = z2 - z1
    local horiz = math.sqrt(dx * dx + dz * dz)
    if horiz < 120 then return nil end

    local yaw = atan2s(dz, dx)
    local overlap = opts.overlap or 60
    local cx = (x1 + x2) * 0.5
    local cz = (z1 + z2) * 0.5
    local by = math.max(y1, y2) + 2.0
    local sx = (width or 420) / 400.0
    local sy = opts.sy or 1.0
    local sz = (horiz + overlap) / 1000.0

    return ctx.spawn_bridge(cx, by, cz, sx, sy, sz, yaw, opts.surface, opts.material)
end

function M.spawn_ramp_up(ctx, startX, startY, startZ, sx, sy, sz, yaw, opts)
    opts = opts or {}
    local fx, fz = M.dir_from_yaw(yaw)
    local len = 500 * sz
    local endX = startX + fx * len
    local endY = startY + 250 * sy
    local endZ = startZ + fz * len
    M.connect_ramp(ctx, startX, startY, startZ, endX, endY, endZ, 500 * sx, {
        allowSteep = true,
        slide      = opts.slide,
        surface    = opts.surface,
        material   = opts.material,
    })
    return endX, endY, endZ
end

function M.spawn_ramp_down(ctx, startX, startY, startZ, sx, sy, sz, yaw, opts)
    opts = opts or {}
    local fx, fz = M.dir_from_yaw(yaw)
    local len = 500 * sz
    local endX = startX + fx * len
    local endY = startY - 250 * sy
    local endZ = startZ + fz * len
    M.connect_ramp(ctx, startX, startY, startZ, endX, endY, endZ, 500 * sx, {
        allowSteep = true,
        slide      = opts.slide ~= false,
        surface    = opts.surface,
        material   = opts.material,
    })
    return endX, endY, endZ
end

-- Cierre perimetral hermetico de acantilados inf_cliff alrededor de una malla terrestre/acuatica.
function M.build_grounded_perimeter(ctx, minGx, maxGx, minGz, maxGz, cellSize, baseYaw, yLookupFn, opts)
    opts = opts or {}
    local fx, fz, rx, rz, leftYaw, rightYaw = M.basis_from_yaw(baseYaw)
    local backYaw = wrap_s16(baseYaw + 0x8000)
    local half = cellSize * 0.5
    local cliffDepthOff = 360
    local baseSx   = (cellSize / 2000.0) * 1.14
    local cornerSx = (cellSize / 2000.0) * 1.85
    local sy = opts.sy or 1.25

    local function tile_xy(gx, gz)
        return fx * (gz * cellSize) + rx * (gx * cellSize),
               fz * (gz * cellSize) + rz * (gx * cellSize)
    end

    local function get_y(gx, gz)
        if yLookupFn then
            return yLookupFn(gx, gz) or 0
        end
        return 0
    end

    for gx = minGx, maxGx do
        local isCorner = (gx == minGx or gx == maxGx)
        local sx = isCorner and cornerSx or baseSx

        local nx, nz = tile_xy(gx, maxGz)
        ctx.spawn_cliff(
            nx + fx * (half + cliffDepthOff), get_y(gx, maxGz), nz + fz * (half + cliffDepthOff),
            sx, sy, 1.0, baseYaw, opts.surface, opts.material
        )

        local sxP, szP = tile_xy(gx, minGz)
        ctx.spawn_cliff(
            sxP - fx * (half + cliffDepthOff), get_y(gx, minGz), szP - fz * (half + cliffDepthOff),
            sx, sy, 1.0, backYaw, opts.surface, opts.material
        )
    end

    for gz = minGz, maxGz do
        local isCorner = (gz == minGz or gz == maxGz)
        local sx = isCorner and cornerSx or baseSx

        local ex, ez = tile_xy(maxGx, gz)
        ctx.spawn_cliff(
            ex + rx * (half + cliffDepthOff), get_y(maxGx, gz), ez + rz * (half + cliffDepthOff),
            sx, sy, 1.0, rightYaw, opts.surface, opts.material
        )

        local wx, wz = tile_xy(minGx, gz)
        ctx.spawn_cliff(
            wx - rx * (half + cliffDepthOff), get_y(minGx, gz), wz - rz * (half + cliffDepthOff),
            sx, sy, 1.0, leftYaw, opts.surface, opts.material
        )
    end
end

-- Pozo de wall-kick de piedra solido
function M.spawn_stone_wallkick_shaft(ctx, cx, baseY, cz, yaw, hScale, innerGap)
    local fx, fz, rx, rz, _, rightYaw = M.basis_from_yaw(yaw)
    local wallWidthScale = 1.45
    local wallThickScale = 2.20
    local climbH = 500 * hScale
    local halfSep = (innerGap * 0.5) + (50 * wallThickScale)

    ctx.spawn_wall(cx + rx * halfSep, baseY - 20, cz + rz * halfSep, wallWidthScale, hScale + 0.04, wallThickScale, rightYaw)
    ctx.spawn_wall(cx - rx * halfSep, baseY - 20, cz - rz * halfSep, wallWidthScale, hScale + 0.04, wallThickScale, rightYaw)

    ctx.add_main_coin_line(cx, baseY + 130, cz, cx, baseY + climbH - 60, cz, 3, 0)

    local topY = baseY + climbH
    local exitHalf = 325
    local exitDist = (wallWidthScale * 250) + exitHalf - 15
    local exitX = cx + fx * exitDist
    local exitZ = cz + fz * exitDist
    ctx.spawn_block(exitX, topY, exitZ, 1.3, 2.4, 1.3, yaw)

    return topY, exitX, exitZ, exitHalf
end

-- Columnata de ruinas escalables
function M.spawn_pillar_ruins(ctx, cx, baseY, cz, yaw, count, spacing, baseSy, stepSy)
    local fx, fz = M.dir_from_yaw(yaw)
    local lastTopX, lastTopY, lastTopZ = cx, baseY, cz
    for i = 0, count - 1 do
        local sy = baseSy + i * stepSy
        local px = cx + fx * (i * spacing)
        local pz = cz + fz * (i * spacing)
        ctx.spawn_pillar(px, baseY - 20, pz, 1.05, sy, wrap_s16(yaw + i * 0x1555))
        lastTopX, lastTopY, lastTopZ = px, baseY - 20 + (600 * sy), pz
        if i == count - 1 then
            ctx.register_red_coin_hint(lastTopX, lastTopY + 95, lastTopZ, "Cima de Columna", 9)
        elseif i == 1 then
            ctx.register_secret_hint(lastTopX, lastTopY + 110, lastTopZ, "Pilar Antiguo", 8)
        end
    end
    return lastTopX, lastTopY, lastTopZ
end

-- Tunel cubierto (suelo + muros laterales + techo opcional con holgura de camara)
function M.spawn_covered_tunnel(ctx, startX, y, startZ, yaw, length, width, height, hasRoof)
    local fx, fz, rx, rz, _, rightYaw = M.basis_from_yaw(yaw)
    local cx = startX + fx * (length * 0.5)
    local cz = startZ + fz * (length * 0.5)

    local sx = width / 500.0
    local sz = length / 500.0
    ctx.spawn_block(cx, y, cz, sx, 2.5, sz, yaw)

    local wallSy = height / 500.0
    local wallSx = length / 500.0
    local halfW  = (width * 0.5) + 55
    ctx.spawn_wall(cx + rx * halfW, y, cz + rz * halfW, wallSx, wallSy, 1.2, rightYaw)
    ctx.spawn_wall(cx - rx * halfW, y, cz - rz * halfW, wallSx, wallSy, 1.2, rightYaw)

    if hasRoof then
        local roofThick = 1.6
        ctx.spawn_block(cx, y + height + (100 * roofThick), cz, (width + 180) / 500.0, roofThick, sz, yaw)
    end

    return startX + fx * length, y, startZ + fz * length
end

-- Camara interior de cueva con aperturas exactas y columnas opcionales inf_pillar
function M.spawn_cave_chamber(ctx, cx, y, cz, yaw, halfSize, height, opts)
    opts = opts or {}
    local fx, fz, rx, rz, _, rightYaw = M.basis_from_yaw(yaw)
    local s = (halfSize * 2.0) / 500.0

    ctx.spawn_block(cx, y, cz, s, 3.2, s, yaw)

    local roofThick = 1.8
    local roofY = y + height + (100 * roofThick)
    if opts.skylight then
        local stripW = (halfSize * 0.65) / 500.0
        local off = halfSize * 0.68
        ctx.spawn_block(cx + rx * off, roofY, cz + rz * off, stripW, roofThick, s, yaw)
        ctx.spawn_block(cx - rx * off, roofY, cz - rz * off, stripW, roofThick, s, yaw)
    elseif opts.roof ~= false then
        ctx.spawn_block(cx, roofY, cz, s, roofThick, s, yaw)
    end

    local wallSy = height / 500.0
    local wallSx = (halfSize * 2.0) / 500.0
    if not opts.openFront then
        ctx.spawn_wall(cx + fx * halfSize, y, cz + fz * halfSize, wallSx, wallSy, 1.4, yaw)
    end
    if not opts.openBack then
        ctx.spawn_wall(cx - fx * halfSize, y, cz - fz * halfSize, wallSx, wallSy, 1.4, yaw)
    end
    if not opts.openRight then
        ctx.spawn_wall(cx + rx * halfSize, y, cz + rz * halfSize, wallSx, wallSy, 1.4, rightYaw)
    end
    if not opts.openLeft then
        ctx.spawn_wall(cx - rx * halfSize, y, cz - fz * halfSize, wallSx, wallSy, 1.4, rightYaw)
    end

    if opts.pillars then
        local pOff = halfSize * 0.46
        local pSy = height / 600.0
        ctx.spawn_pillar(cx + rx * pOff + fx * pOff * 0.45, y, cz + rz * pOff + fz * pOff * 0.45, 0.92, pSy, yaw)
        ctx.spawn_pillar(cx - rx * pOff - fx * pOff * 0.45, y, cz - rz * pOff - fz * pOff * 0.45, 0.92, pSy, yaw)
    end
end

-- Puente dinamico o de habilidad
function M.build_clean_bridge(ctx, geoRng, a, b, idx, allowHills)
    local dx = b.x - a.x
    local dy = b.y - a.y
    local dz = b.z - a.z
    local horiz = math.sqrt(dx * dx + dz * dz)
    if horiz < 1 then return end
    local ux, uz = dx / horiz, dz / horiz
    local yaw = atan2s(dz, dx)

    local startX = a.x + ux * a.radius
    local startZ = a.z + uz * a.radius
    local endX   = b.x - ux * b.radius
    local endZ   = b.z - uz * b.radius
    local gap    = horiz - a.radius - b.radius
    local midX   = (startX + endX) * 0.5
    local midZ   = (startZ + endZ) * 0.5
    local midY   = (a.y + b.y) * 0.5

    if allowHills and gap >= 220 and gap <= 780 and math.abs(dy) <= 220 then
        M.connect_hill(ctx, startX, a.y, startZ, endX, b.y, endZ, 860)
        ctx.add_main_coin_line(startX, a.y + 25, startZ, endX, b.y + 25, endZ, 3, 45)
        return
    end

    if gap <= 380 and math.abs(dy) <= 95 then
        if gap >= 200 then
            ctx.add_main_coin_line(startX, a.y + 30, startZ, endX, b.y + 30, endZ, 3, 95)
        end
        return
    end

    if math.abs(dy) <= 65 and gap >= 380 and gap <= 960 and geoRng:chance(0.35) then
        M.connect_bridge(ctx, startX, a.y, startZ, endX, b.y, endZ, 380, { overlap = 55 })
        ctx.register_red_coin_hint(midX, midY + 135, midZ, "Arco del Puente", 8)
        return
    end

    if gap > 1120 then
        local steps = math.max(2, math.ceil(gap / 640))
        for s = 1, steps do
            local t = s / (steps + 1)
            local sx = startX + (endX - startX) * t
            local sy = a.y + dy * t
            local sz = startZ + (endZ - startZ) * t
            if s % 2 == 1 then
                ctx.spawn_octa(sx, sy, sz, 1.15, 2.2, yaw)
            else
                ctx.spawn_block(sx, sy, sz, 1.18, 2.2, 1.18, yaw)
            end
            if s == 1 then
                ctx.register_red_coin_hint(sx, sy + 120, sz, "Salto del Abismo", 8)
            end
        end
        ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 4, 85)
        return
    end

    local style = geoRng:int(1, 100)
    if style <= 38 and gap >= 660 and gap <= 1020 then
        local spinSz = clamp_val((gap * 0.42) / 450.0, 0.88, 1.22)
        local dir = geoRng:chance(0.5) and 1 or -1
        local sp = ctx.spawn_spinner(midX, midY, midZ, 1.18, spinSz, geoRng:int(-32768, 32767), geoRng:int(120, 175) * dir)
        if sp then
            ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 3, 70)
            ctx.queue_enemy(midX, midY + 195, midZ, 1.0, "air")
            ctx.register_red_coin_hint(midX, midY + 145, midZ, "Viga Giratoria", 9)
            return
        end
    end

    if style <= 72 then
        local amp = clamp_val(gap * 0.30, 190, 410)
        local len3d = math.sqrt(dx * dx + dy * dy + dz * dz)
        ctx.spawn_mover(midX, midY, midZ, 1.36, 1.36, dx / len3d, dy / len3d, dz / len3d, amp, 0.040, geoRng:range(0, 6.28))
        ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 3, 85)
    else
        local steps = (gap >= 820) and 2 or 1
        for s = 1, steps do
            local t = s / (steps + 1)
            local sx = startX + (endX - startX) * t
            local sy = a.y + dy * t
            local sz = startZ + (endZ - startZ) * t
            if s % 2 == 1 then
                ctx.spawn_octa(sx, sy, sz, 1.15, 2.2, yaw)
            else
                ctx.spawn_block(sx, sy, sz, 1.18, 2.2, 1.18, yaw)
            end
        end
        ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 3, 90)
        if idx >= 2 then
            ctx.queue_enemy(midX, midY + 185, midZ, 1.0, "air")
        end
    end
end

-- ============================================================
-- NUEVOS MACRO-SETPIECES DE FASE 3.5 (PRESENCIA, VARIEDAD Y WING/BOSS)
-- ============================================================

-- A) Bastion / Trono de Jefe dedicado: plataforma octogonal amplia, columnas, braseros y respaldo monumental
function M.spawn_boss_bastion(ctx, cx, cy, cz, yaw, opts)
    opts = opts or {}
    local fx, fz, rx, rz = M.basis_from_yaw(yaw)
    local radScale = opts.compact and 2.35 or 2.65
    local arenaRad = 260 * radScale
    local thick    = opts.thick or 5.5
    local mat      = opts.material or Objects.MAT_STONE

    -- Plataforma principal del trono
    ctx.spawn_octa(cx, cy, cz, radScale, thick, yaw, nil, mat)

    -- 4 columnas monumentales flanqueando la arena (dejan el frente abierto al jugador)
    local pR = arenaRad - 85
    local pillarAngles = { 0x2600, -0x2600, 0x5800, -0x5800 }
    for _, off in ipairs(pillarAngles) do
        local a = wrap_s16(yaw + off)
        local ax, az = M.dir_from_yaw(a)
        local px, pz = cx - ax * pR, cz - az * pR
        ctx.spawn_pillar(px, cy - 15, pz, 0.85, 0.92, a, nil, mat)
        ctx.queue_prop(cx - ax * (pR - 115), cy, cz - az * (pR - 115), "flame_red", a)
    end

    -- Parapeto trasero de piedra que enmarca al jefe
    ctx.spawn_wall(cx - fx * (arenaRad - 55), cy - 10, cz - fz * (arenaRad - 55), 1.65, 0.52, 0.85, yaw, nil, mat)

    if ctx.register_boss_arena then
        ctx.register_boss_arena(cx, cy, cz, arenaRad - 135, yaw, opts.label or "Bastion del Soberano")
    end

    return { x = cx, y = cy, z = cz, radius = arenaRad }
end

-- B) Acantilado con Cascada y Cueva oculta a media altura (ideal para Wing Cap y exploracion)
-- yaw apunta hacia AFUERA de la cascada (direccion desde la que Mario planea hacia la cueva)
function M.spawn_waterfall_cliff(ctx, cx, baseY, cz, yaw, opts)
    opts = opts or {}
    local fx, fz, rx, rz, _, rightYaw = M.basis_from_yaw(yaw)
    local caveH   = opts.caveHeight or 420
    local caveY   = baseY + caveH
    local topY    = caveY + 560 -- 400u libres de techo dentro de la cueva
    local mat     = opts.material or Objects.MAT_STONE

    -- Base rocosa de soporte debajo de la cueva
    ctx.spawn_block(cx, caveY, cz, 1.50, (caveH + 80) / 100.0, 1.35, yaw, nil, mat)

    -- Paredes de la cueva interior (frente abierto oculto tras la cortina de agua)
    ctx.spawn_wall(cx - fx * 330, caveY, cz - fz * 330, 1.50, 1.12, 0.85, yaw,      nil, mat)
    ctx.spawn_wall(cx + rx * 355, caveY, cz + rz * 355, 1.35, 1.12, 0.85, rightYaw, nil, mat)
    ctx.spawn_wall(cx - rx * 355, caveY, cz - rz * 355, 1.35, 1.12, 0.85, rightYaw, nil, mat)

    -- Meseta superior (cumbre plana que funciona como techo de la cueva y punto de planeo)
    ctx.spawn_block(cx - fx * 40, topY, cz - fz * 40, 1.90, 1.60, 1.70, yaw, nil, opts.topMaterial or Objects.MAT_GRASS)

    -- Cortina de cascada translucida cubriendo la boca de la cueva (0 tris de colision)
    if ctx.spawn_waterfall then
        local wfSy = clamp_val((topY - baseY + 40) / 1000.0, 0.70, 1.80)
        ctx.spawn_waterfall(cx + fx * 345, baseY - 20, cz + fz * 345, 1.32, wfSy, yaw)
    end

    -- Rampa lateral empinada en el flanco para hacer la cumbre escalable (dificil sin Wing Cap)
    if opts.addBackClimb ~= false then
        local sideX = cx + rx * 620
        local sideZ = cz + rz * 620
        ctx.spawn_block(sideX, baseY + 260, sideZ, 1.05, 3.2, 1.05, yaw, nil, mat)
        M.connect_ramp(ctx, sideX + fx * 340, baseY, sideZ + fz * 340, sideX, baseY + 260, sideZ, 380, { allowSteep = true })
        M.connect_ramp(ctx, sideX - fx * 220, baseY + 260, sideZ - fz * 220, cx + rx * 420, topY, cz + rz * 420, 380, { allowSteep = true })
    end

    -- Registrar cueva tras la cascada como destino de Wing Cap + cumbre como lanzadera
    if ctx.register_wing_target then
        ctx.register_wing_target(cx, caveY + 175, cz, "waterfall_cave", "Cueva tras la Cascada")
    end
    if ctx.register_wing_launch then
        ctx.register_wing_launch(cx - fx * 40, topY, cz - fz * 40, yaw, "Cumbre de la Cascada")
    end
    ctx.register_secret_hint(cx, caveY + 125, cz, "Tras la Cascada", 9)

    return {
        caveX = cx, caveY = caveY + 175, caveZ = cz,
        topX = cx - fx * 40, topY = topY, topZ = cz - fz * 40,
    }
end

-- C) Cumbre / Colina de Planeo alta (escalable con dificultad + meseta plana de lanzamiento/destino)
function M.spawn_glide_peak(ctx, cx, baseY, cz, launchYaw, opts)
    opts = opts or {}
    local fx, fz, rx, rz = M.basis_from_yaw(launchYaw)
    local peakH = opts.height or 820
    local topY  = baseY + peakH
    local midY  = baseY + math.floor(peakH * 0.48)

    -- Meseta superior plana + pilastras de sustento
    ctx.spawn_octa(cx, topY, cz, 1.85, clamp_val((peakH + 220) / 120.0, 6.0, 14.0), launchYaw)

    -- Rampa de despegue en voladizo mirando hacia el centro del mapa (lanza a Mario al planear)
    local deckX = cx + fx * 610
    local deckZ = cz + fz * 610
    ctx.spawn_bridge(deckX, topY, deckZ, 0.92, 1.0, 0.72, launchYaw)

    -- Ruta escalable exigente en zig-zag lateral (rentabiliza Wing Cap, pero es completable a pie)
    local midX = cx - rx * 680 - fx * 180
    local midZ = cz - rz * 680 - fz * 180
    ctx.spawn_block(midX, midY, midZ, 1.15, clamp_val((midY - baseY + 160) / 100.0, 3.0, 8.0), 1.15, launchYaw)
    M.connect_ramp(ctx, midX + fx * 480, baseY, midZ + fz * 480, midX, midY, midZ, 410, { allowSteep = true })
    M.connect_ramp(ctx, midX + rx * 200, midY, midZ + rz * 200, cx - rx * 380, topY, cz - rz * 380, 410, { allowSteep = true })

    if ctx.register_wing_launch then
        ctx.register_wing_launch(cx, topY, cz, launchYaw, "Cumbre del Viento")
    end
    if ctx.register_wing_target then
        ctx.register_wing_target(cx, topY + 195, cz, "peak", "Cima del Viento")
    end

    return { x = cx, y = topY, z = cz, deckX = deckX, deckZ = deckZ }
end

-- D) Santuario de Columnas (hito alternativo a la Ciudadela: templo escalonado con pilares)
function M.spawn_column_sanctuary(ctx, geoRng, cx, cy, cz, yaw, baseRadius, baseThick)
    local fx, fz, rx, rz = M.basis_from_yaw(yaw)
    local rad = math.min(baseRadius or 600, 620)
    local tierY = cy + 320
    local topY  = cy + 680

    -- Podio base + segundo nivel
    ctx.spawn_octa(cx, cy, cz, rad / 260.0, baseThick or 6.0, yaw, nil, Objects.MAT_STONE)
    ctx.spawn_octa(cx, tierY, cz, 1.55, 3.5, yaw, nil, Objects.MAT_STONE)

    -- Rampa de acceso al segundo nivel
    M.connect_ramp(ctx, cx + fx * 420 + rx * 340, cy, cz + fz * 420 + rz * 340, cx + rx * 340, tierY, cz + rz * 340, 360)

    -- 5 columnas ascendentes alrededor del altar central
    local lastTopX, lastTopZ = cx, cz
    for i = 0, 4 do
        local ang = wrap_s16(yaw + i * 0x2600)
        local ax, az = M.dir_from_yaw(ang)
        local pSy = 0.55 + i * 0.14
        local px = cx + ax * 460
        local pz = cz + az * 460
        ctx.spawn_pillar(px, cy, pz, 0.85, pSy, ang, nil, Objects.MAT_STONE)
        lastTopX, lastTopZ = px, pz
        if i == 2 then
            ctx.register_red_coin_hint(px, cy + 600 * pSy + 100, pz, "Columna del Santuario", 9)
        end
    end

    -- Altar central elevado
    ctx.spawn_octa(cx, topY, cz, 1.05, 3.2, yaw, nil, Objects.MAT_STONE)
    ctx.add_main_coin_line(lastTopX, cy + 560, lastTopZ, cx, topY + 35, cz, 3, 65)
    ctx.queue_enemy(cx - fx * 260, tierY, cz - fz * 260, 1.3, "ground")
    ctx.register_star_spot(1, cx, topY + 195, cz, "Santuario de Columnas")
end

-- E) Ruina Suspendida (hito alternativo: plataformas partidas unidas por viga giratoria / elevador)
function M.spawn_suspended_ruin(ctx, geoRng, cx, cy, cz, yaw, baseRadius, baseThick)
    local fx, fz, rx, rz = M.basis_from_yaw(yaw)
    local rad = math.min(baseRadius or 560, 580)

    ctx.spawn_block(cx, cy, cz, (rad * 1.9) / 500.0, baseThick or 6.0, (rad * 1.9) / 500.0, yaw, nil, Objects.MAT_STONE)

    -- Dos torres laterales asimetricas y un puente central suspendido
    local yL = cy + 280
    local yR = cy + 560
    local yT = cy + 820
    local lX, lZ = cx - rx * 480, cz - rz * 480
    local rX, rZ = cx + rx * 480, cz + rz * 480
    local tX, tZ = cx - fx * 240, cz - fz * 240

    ctx.spawn_block(lX, yL, lZ, 1.15, 2.8, 1.15, yaw, nil, Objects.MAT_STONE)
    M.connect_ramp(ctx, cx - rx * 420 + fx * 360, cy, cz - rz * 420 + fz * 360, lX + fx * 220, yL, lZ + fz * 220, 360)

    -- Elevador central hasta el segundo bloque
    ctx.spawn_mover(cx, cy + 420, cz, 1.05, 1.05, 0, 1, 0, 155, 0.040, geoRng:range(0, 6.28))

    ctx.spawn_octa(rX, yR, rZ, 1.25, 2.8, yaw, nil, Objects.MAT_STONE)
    ctx.register_secret_hint(rX, yR + 120, rZ, "Balcon de la Ruina", 9)

    -- Cima suspendida
    ctx.spawn_octa(tX, yT, tZ, 1.30, 2.4, yaw, nil, Objects.MAT_STONE)
    M.connect_ramp(ctx, rX - rx * 180, yR, rZ - rz * 180, tX + rx * 200, yT, tZ + rz * 200, 360, { allowSteep = true })
    ctx.queue_enemy(cx + fx * 240, cy, cz + fz * 240, 1.4, "ground")
    ctx.register_star_spot(1, tX, yT + 195, tZ, "Ruina Suspendida")
end

-- Ciudadela vertical clasica (una opcion mas dentro de la rotacion de hitos)
function M.spawn_star_citadel(ctx, geoRng, cx, cy, cz, gYaw, baseRadius, baseThick, opts)
    opts = opts or {}
    local gx, gz, rx, rz = M.basis_from_yaw(gYaw)
    local effRad = opts.compact and math.min(baseRadius or 560, 560) or (baseRadius or 680)

    if geoRng:chance(0.55) then
        ctx.spawn_octa(cx, cy, cz, effRad / 260.0, baseThick, gYaw)
    else
        local s = (effRad * 2.0) / 500.0
        ctx.spawn_block(cx, cy, cz, s, baseThick, s, gYaw)
    end

    local gauntlet = opts.compact and 2 or geoRng:int(1, 3)
    local starX, starY, starZ

    if gauntlet == 1 then
        local shaftX = cx + gx * (effRad * 0.34)
        local shaftZ = cz + gz * (effRad * 0.34)
        local topY, terrX, terrZ, terrHalf = M.spawn_stone_wallkick_shaft(ctx, shaftX, cy, shaftZ, gYaw, 1.85, 380)
        ctx.queue_enemy(cx - gx * (effRad * 0.30), cy, cz - gz * (effRad * 0.30), 1.5, "ground")

        local finalGap = 700
        local crownRad = 340
        local crownX = terrX + gx * (terrHalf + finalGap + crownRad)
        local crownZ = terrZ + gz * (terrHalf + finalGap + crownRad)
        local crownY = topY + 100

        ctx.spawn_octa(crownX, crownY, crownZ, 1.30, 2.8, gYaw)

        local midX = terrX + gx * (terrHalf + finalGap * 0.5)
        local midZ = terrZ + gz * (terrHalf + finalGap * 0.5)
        local midY = topY + 50
        local sp = nil
        if geoRng:chance(0.50) then
            sp = ctx.spawn_spinner(midX, midY, midZ, 1.16, 0.94, geoRng:int(-32768, 32767), geoRng:int(125, 175) * (geoRng:chance(0.5) and 1 or -1))
        end
        if not sp then
            local len3d = math.sqrt(finalGap * finalGap + 100 * 100)
            ctx.spawn_mover(midX, midY, midZ, 1.26, 1.26, (gx * finalGap) / len3d, 100 / len3d, (gz * finalGap) / len3d, 220, 0.042, geoRng:range(0, 6.28))
        end
        ctx.queue_enemy(midX, midY + 190, midZ, 1.0, "air")
        ctx.add_main_coin_line(terrX + gx * terrHalf, topY + 30, terrZ + gz * terrHalf, crownX - gx * crownRad, crownY + 30, crownZ - gz * crownRad, 3, 75)
        ctx.register_secret_hint(terrX, topY + 125, terrZ, "Terraza de la Ciudadela", 9)
        starX, starY, starZ = crownX, crownY + 185, crownZ

    elseif gauntlet == 2 then
        local k = opts.compact and 0.80 or 1.0
        local spireY = cy + 880
        ctx.spawn_block(cx, spireY, cz, 1.15, 10.2, 1.15, gYaw)

        local t1X, t1Y, t1Z = cx + gx * (540 * k), cy + 205, cz + gz * (540 * k)
        ctx.spawn_block(t1X, t1Y, t1Z, 1.05, 2.8, 1.05, gYaw)
        local rampFootX = cx + gx * (460 * k) - rx * (460 * k)
        local rampFootZ = cz + gz * (460 * k) - rz * (460 * k)
        local rampTopX  = t1X - rx * (250 * k)
        local rampTopZ  = t1Z - rz * (250 * k)
        ctx.spawn_block(rampFootX - rx * 60, cy, rampFootZ - rz * 60, 0.95, baseThick, 0.95, gYaw)
        M.connect_ramp(ctx, rampFootX, cy, rampFootZ, rampTopX, t1Y, rampTopZ, 380)

        local elYaw = wrap_s16(gYaw - 0x2000)
        local eldx, eldz = M.dir_from_yaw(elYaw)
        ctx.spawn_mover(cx + eldx * (690 * k), cy + 355, cz + eldz * (690 * k), 1.02, 1.02, 0, 1, 0, 155, 0.042, 0)

        local t2Yaw = wrap_s16(gYaw - 0x4000)
        local t2dx, t2dz = M.dir_from_yaw(t2Yaw)
        local t2X, t2Y, t2Z = cx + t2dx * (610 * k), cy + 505, cz + t2dz * (610 * k)
        ctx.spawn_octa(t2X, t2Y, t2Z, 1.06, 2.5, t2Yaw)
        ctx.register_red_coin_hint(t2X, t2Y + 100, t2Z, "Torre Media", 9)

        local t2bYaw = wrap_s16(gYaw - 0x6000)
        local t2bdx, t2bdz = M.dir_from_yaw(t2bYaw)
        local t2bX, t2bY, t2bZ = cx + t2bdx * (610 * k), cy + 640, cz + t2bdz * (610 * k)
        ctx.spawn_block(t2bX, t2bY, t2bZ, 1.00, 2.4, 1.00, t2bYaw)

        local t3Yaw = wrap_s16(gYaw + 0x8000)
        local t3dx, t3dz = M.dir_from_yaw(t3Yaw)
        local t3X, t3Y, t3Z = cx + t3dx * (570 * k), cy + 765, cz + t3dz * (570 * k)
        ctx.spawn_octa(t3X, t3Y, t3Z, 1.05, 2.4, t3Yaw)
        ctx.add_main_coin_line(t2X, t2Y + 30, t2Z, t3X, t3Y + 30, t3Z, 3, 65)
        ctx.register_secret_hint(t3X, t3Y + 120, t3Z, "Cornisa de la Torre", 9)

        ctx.queue_enemy(cx - gx * (420 * k), cy, cz - gz * (420 * k), 1.4, "ground")
        starX, starY, starZ = cx, spireY + 185, cz

    else
        ctx.queue_enemy(cx - gx * (effRad * 0.28), cy, cz - gz * (effRad * 0.28), 1.5, "ground")

        local bridgeGap = 760
        local midRad = 480
        local midTowerX = cx + gx * (effRad + bridgeGap + midRad)
        local midTowerZ = cz + gz * (effRad + bridgeGap + midRad)
        local midTowerY = cy + 190

        ctx.spawn_octa(midTowerX, midTowerY, midTowerZ, 1.85, baseThick, gYaw)

        local mx = cx + gx * (effRad + bridgeGap * 0.5)
        local mz = cz + gz * (effRad + bridgeGap * 0.5)
        local my = cy + 95
        local len3d = math.sqrt(bridgeGap * bridgeGap + 190 * 190)
        ctx.spawn_mover(mx, my, mz, 1.38, 1.38, (gx * bridgeGap) / len3d, 190 / len3d, (gz * bridgeGap) / len3d, 260, 0.042, geoRng:range(0, 6.28))
        ctx.queue_enemy(mx, my + 200, mz, 1.0, "air")
        ctx.add_main_coin_line(cx + gx * effRad, cy + 40, cz + gz * effRad, midTowerX - gx * midRad, midTowerY + 40, midTowerZ - gz * midRad, 3, 75)

        local shaftYaw = wrap_s16(gYaw + (geoRng:chance(0.5) and 0x2000 or -0x2000))
        local sdx, sdz = M.dir_from_yaw(shaftYaw)
        local topY, crownX, crownZ = M.spawn_stone_wallkick_shaft(ctx, midTowerX + sdx * 130, midTowerY, midTowerZ + sdz * 130, shaftYaw, 1.60, 375)
        ctx.register_red_coin_hint(midTowerX, midTowerY + 110, midTowerZ, "Torre del Puente", 9)
        starX, starY, starZ = crownX, topY + 185, crownZ
    end

    ctx.register_star_spot(1, starX, starY, starZ, "Ciudadela")
end

-- ============================================================
-- SELECTOR DE HITO FINAL VARIADO (ROMPE LA REPETICION ENTRE SEMILLAS)
-- ============================================================
function M.spawn_landmark_finale(ctx, geoRng, cx, cy, cz, yaw, baseRadius, baseThick, opts)
    opts = opts or {}
    local hints = ctx.macroHints or {}

    -- Si la semilla solicita Mini-Jefe y aun no hay Bastion, coronar el nivel con su Trono
    if hints.wantBoss and (not ctx.bossArenaPlaced) and opts.allowBoss ~= false then
        ctx.bossArenaPlaced = true
        M.spawn_boss_bastion(ctx, cx, cy, cz, yaw, { compact = opts.compact, thick = baseThick })
        -- Colocar la estrella #1 sobre un pedestal atras o encima para que no estorbe el combate
        local fx, fz = M.dir_from_yaw(yaw)
        ctx.spawn_octa(cx - fx * 420, cy + 290, cz - fz * 420, 0.95, 3.0, yaw, nil, Objects.MAT_STONE)
        ctx.register_star_spot(1, cx - fx * 420, cy + 485, cz - fz * 420, "Altar del Bastion")
        return "boss_bastion"
    end

    local pool = { "citadel", "sanctuary", "ruin" }
    if opts.allowWaterfall ~= false then
        table.insert(pool, "waterfall")
    end
    if opts.allowPeak ~= false then
        table.insert(pool, "peak")
    end

    -- Si la semilla lleva Wing Cap, dar prioridad a Cascada o Cumbre de Planeo
    local pick
    if hints.wantWingCap and opts.allowWaterfall ~= false and geoRng:chance(0.50) then
        pick = "waterfall"
    elseif hints.wantWingCap and opts.allowPeak ~= false and geoRng:chance(0.45) then
        pick = "peak"
    else
        pick = geoRng:pick(pool)
    end

    if pick == "sanctuary" then
        M.spawn_column_sanctuary(ctx, geoRng, cx, cy, cz, yaw, baseRadius, baseThick)
    elseif pick == "ruin" then
        M.spawn_suspended_ruin(ctx, geoRng, cx, cy, cz, yaw, baseRadius, baseThick)
    elseif pick == "waterfall" then
        local wf = M.spawn_waterfall_cliff(ctx, cx, cy, cz, yaw, { addBackClimb = true })
        ctx.register_star_spot(1, wf.topX, wf.topY + 200, wf.topZ, "Cima de la Cascada")
    elseif pick == "peak" then
        local pk = M.spawn_glide_peak(ctx, cx, cy, cz, yaw, { height = 840 })
        ctx.register_star_spot(1, pk.x, pk.y + 205, pk.z, "Cumbre del Viento")
    else
        M.spawn_star_citadel(ctx, geoRng, cx, cy, cz, yaw, baseRadius, baseThick, opts)
    end
    return pick
end

return M
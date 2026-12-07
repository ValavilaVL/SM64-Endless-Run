-- world/setpieces.lua
-- Libreria de modulos de verbo (setpieces) - Bloque 2:
-- base ortogonal unificada (basis_from_yaw), conectores exactos de rampas/colinas
-- sin huecos ni inversiones, camaras con aperturas exactas, puentes y ciudadela.

local PRNGMod   = ER.PRNG
local wrap_s16  = PRNGMod.wrap_s16
local clamp_val = PRNGMod.clamp_val

local M = {}

function M.dir_from_yaw(yaw)
    local rad = (yaw / 32768.0) * math.pi
    return math.sin(rad), math.cos(rad)
end

-- Base ortogonal exacta en SM64:
-- forward = yaw | right = yaw - 0x4000 (-fz, fx) | left = yaw + 0x4000 (fz, -fx)
function M.basis_from_yaw(yaw)
    local y  = wrap_s16(yaw)
    local fx, fz = M.dir_from_yaw(y)
    local rightYaw = wrap_s16(y - 0x4000)
    local leftYaw  = wrap_s16(y + 0x4000)
    local rx, rz   = M.dir_from_yaw(rightYaw)
    return fx, fz, rx, rz, leftYaw, rightYaw
end

-- Conecta dos puntos 3D con una rampa solida, orientada automaticamente hacia el punto mas alto
-- y anclada dentro de ambas plataformas (overlap) para evitar huecos de centimetros o rampas flotantes.
function M.connect_ramp(ctx, x1, y1, z1, x2, y2, z2, width, opts)
    opts = opts or {}
    local lowX, lowY, lowZ, highX, highY, highZ
    if y2 >= y1 then
        lowX, lowY, lowZ   = x1, y1, z1
        highX, highY, highZ = x2, y2, z2
    else
        lowX, lowY, lowZ   = x2, y2, z2
        highX, highY, highZ = x1, y1, z1
    end

    local dx = highX - lowX
    local dz = highZ - lowZ
    local dy = highY - lowY
    local horiz = math.sqrt(dx * dx + dz * dz)
    if horiz < 60 or dy < 20 then return nil end

    local ux, uz = dx / horiz, dz / horiz
    local yaw = atan2s(dz, dx)

    -- Garantizar pendiente caminable en SM64 (si el tramo es muy corto, extiende el pie hacia atras)
    local minHoriz = opts.allowSteep and 240 or math.max(300, dy * 1.55)
    if horiz < minHoriz then
        local extra = minHoriz - horiz
        lowX = lowX - ux * extra
        lowZ = lowZ - uz * extra
        horiz = minHoriz
    end

    local overlap = opts.overlap or 34
    local totalLen = horiz + (overlap * 2.0)
    local cx = (lowX + highX) * 0.5
    local cz = (lowZ + highZ) * 0.5
    local sx = (width or 440) / 500.0
    local sy = (dy + 4.0) / 250.0
    local sz = totalLen / 500.0

    return ctx.spawn_ramp(cx, lowY, cz, sx, sy, sz, yaw)
end

-- Conecta dos desniveles con una colina ancha anclada en ambos extremos (inf_hill: alto base 160u)
function M.connect_hill(ctx, x1, y1, z1, x2, y2, z2, width, opts)
    opts = opts or {}
    local lowX, lowY, lowZ, highX, highY, highZ
    if y2 >= y1 then
        lowX, lowY, lowZ   = x1, y1, z1
        highX, highY, highZ = x2, y2, z2
    else
        lowX, lowY, lowZ   = x2, y2, z2
        highX, highY, highZ = x1, y1, z1
    end

    local dx = highX - lowX
    local dz = highZ - lowZ
    local dy = highY - lowY
    local horiz = math.sqrt(dx * dx + dz * dz)
    if horiz < 80 or dy < 16 then return nil end

    local ux, uz = dx / horiz, dz / horiz
    local yaw = atan2s(dz, dx)
    local minHoriz = math.max(360, dy * 1.65)
    if horiz < minHoriz then
        local extra = minHoriz - horiz
        lowX = lowX - ux * extra
        lowZ = lowZ - uz * extra
        horiz = minHoriz
    end

    local overlap = opts.overlap or 45
    local totalLen = horiz + (overlap * 2.0)
    local cx = (lowX + highX) * 0.5
    local cz = (lowZ + highZ) * 0.5
    local sx = (width or 820) / 500.0
    local sy = (dy + 4.0) / 160.0
    local sz = totalLen / 500.0

    return ctx.spawn_hill(cx, lowY, cz, sx, sy, sz, yaw)
end

-- Rampa ascendente desde un borde exacto en direccion yaw
function M.spawn_ramp_up(ctx, startX, startY, startZ, sx, sy, sz, yaw)
    local fx, fz = M.dir_from_yaw(yaw)
    local len = 500 * sz
    local endX = startX + fx * len
    local endY = startY + 250 * sy
    local endZ = startZ + fz * len
    M.connect_ramp(ctx, startX, startY, startZ, endX, endY, endZ, 500 * sx, { overlap = 28, allowSteep = true })
    return endX, endY, endZ
end

-- Rampa descendente de pista de inercia (alineada a ras de startY hacia yaw)
function M.spawn_ramp_down(ctx, startX, startY, startZ, sx, sy, sz, yaw)
    local fx, fz = M.dir_from_yaw(yaw)
    local len = 500 * sz
    local endX = startX + fx * len
    local endY = startY - 250 * sy
    local endZ = startZ + fz * len
    M.connect_ramp(ctx, startX, startY, startZ, endX, endY, endZ, 500 * sx, { overlap = 28, allowSteep = true })
    return endX, endY, endZ
end

-- Colina descendente suave
function M.spawn_hill_down(ctx, startX, startY, startZ, sx, sy, sz, yaw)
    local fx, fz = M.dir_from_yaw(yaw)
    local len = 500 * sz
    local endX = startX + fx * len
    local endY = startY - 160 * sy
    local endZ = startZ + fz * len
    M.connect_hill(ctx, startX, startY, startZ, endX, endY, endZ, 500 * sx, { overlap = 35 })
    return endX, endY, endZ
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

-- Camara interior de cueva con aperturas exactas alineadas a basis_from_yaw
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
        ctx.spawn_wall(cx - rx * halfSize, y, cz - rz * halfSize, wallSx, wallSy, 1.4, rightYaw)
    end

    if opts.pillars then
        local pOff = halfSize * 0.48
        local pSy = height / 500.0
        ctx.spawn_wall(cx + rx * pOff + fx * pOff * 0.45, y, cz + rz * pOff + fz * pOff * 0.45, 0.36, pSy, 1.8, yaw)
        ctx.spawn_wall(cx - rx * pOff - fx * pOff * 0.45, y, cz - rz * pOff - fz * pOff * 0.45, 0.36, pSy, 1.8, yaw)
    end
end

-- Puente limpio entre dos nodos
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

    if allowHills and gap >= 220 and gap <= 720 and math.abs(dy) <= 220 then
        M.connect_hill(ctx, startX, a.y, startZ, endX, b.y, endZ, 840)
        ctx.add_main_coin_line(startX, a.y + 20, startZ, endX, b.y + 20, endZ, 3, 45)
        return
    end

    if gap <= 120 then
        return
    end

    local style = geoRng:int(1, 100)
    if style <= 38 and gap >= 760 then
        local spinSz = clamp_val((gap * 0.42) / 450.0, 0.90, 1.22)
        local dir = geoRng:chance(0.5) and 1 or -1
        local sp = ctx.spawn_spinner(midX, midY, midZ, 1.22, spinSz, geoRng:int(-32768, 32767), geoRng:int(115, 175) * dir)
        if sp then
            ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 3, 60)
            ctx.queue_enemy(midX, midY + 195, midZ, 1.0, "air")
            return
        end
    end

    if style <= 72 then
        local amp = clamp_val(gap * 0.30, 180, 390)
        local len3d = math.sqrt(dx * dx + dy * dy + dz * dz)
        ctx.spawn_mover(midX, midY, midZ, 1.42, 1.42, dx / len3d, dy / len3d, dz / len3d, amp, 0.038, geoRng:range(0, 6.28))
        ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 3, 75)
    else
        local steps = (gap >= 920) and 2 or 1
        for s = 1, steps do
            local t = s / (steps + 1)
            local sx = startX + (endX - startX) * t
            local sy = a.y + dy * t
            local sz = startZ + (endZ - startZ) * t
            if s % 2 == 1 then
                ctx.spawn_octa(sx, sy, sz, 1.22, 2.4, yaw)
            else
                ctx.spawn_block(sx, sy, sz, 1.25, 2.4, 1.25, yaw)
            end
        end
        ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 3, 80)
        if idx >= 2 then
            ctx.queue_enemy(midX, midY + 185, midZ, 1.0, "air")
        end
    end
end

-- Ciudadela de desafio vertical para la estrella principal del nivel
function M.spawn_star_citadel(ctx, geoRng, cx, cy, cz, gYaw, baseRadius, baseThick)
    local gx, gz, rx, rz = M.basis_from_yaw(gYaw)

    if geoRng:chance(0.55) then
        ctx.spawn_octa(cx, cy, cz, baseRadius / 260.0, baseThick, gYaw)
    else
        local s = (baseRadius * 2.0) / 500.0
        ctx.spawn_block(cx, cy, cz, s, baseThick, s, gYaw)
    end

    local gauntlet = geoRng:int(1, 3)
    local starX, starY, starZ

    if gauntlet == 1 then
        local shaftX = cx + gx * (baseRadius * 0.36)
        local shaftZ = cz + gz * (baseRadius * 0.36)
        local topY, terrX, terrZ, terrHalf = M.spawn_stone_wallkick_shaft(ctx, shaftX, cy, shaftZ, gYaw, 1.9, 385)
        ctx.queue_enemy(cx - gx * (baseRadius * 0.30), cy, cz - gz * (baseRadius * 0.30), 1.5, "ground")

        local finalGap = 720
        local crownRad = 325
        local crownX = terrX + gx * (terrHalf + finalGap + crownRad)
        local crownZ = terrZ + gz * (terrHalf + finalGap + crownRad)
        local crownY = topY + 110

        ctx.spawn_octa(crownX, crownY, crownZ, 1.25, 2.8, gYaw)

        local midX = terrX + gx * (terrHalf + finalGap * 0.5)
        local midZ = terrZ + gz * (terrHalf + finalGap * 0.5)
        local midY = topY + 55
        local sp = nil
        if geoRng:chance(0.55) then
            sp = ctx.spawn_spinner(midX, midY, midZ, 1.15, 0.92, geoRng:int(-32768, 32767), geoRng:int(130, 180) * (geoRng:chance(0.5) and 1 or -1))
        end
        if not sp then
            local len3d = math.sqrt(finalGap * finalGap + 110 * 110)
            ctx.spawn_mover(midX, midY, midZ, 1.25, 1.25, (gx * finalGap) / len3d, 110 / len3d, (gz * finalGap) / len3d, 220, 0.044, geoRng:range(0, 6.28))
        end
        ctx.queue_enemy(midX, midY + 190, midZ, 1.0, "air")
        ctx.add_main_coin_line(terrX + gx * terrHalf, topY + 30, terrZ + gz * terrHalf, crownX - gx * crownRad, crownY + 30, crownZ - gz * crownRad, 3, 75)
        starX, starY, starZ = crownX, crownY + 185, crownZ

    elseif gauntlet == 2 then
        local spireY = cy + 920
        ctx.spawn_block(cx, spireY, cz, 1.25, 10.6, 1.25, gYaw)

        -- Terraza 1 (+230u) con rampa correctamente orientada y apoyada sobre la base
        local t1X, t1Y, t1Z = cx + gx * 560, cy + 230, cz + gz * 560
        ctx.spawn_block(t1X, t1Y, t1Z, 1.12, 2.8, 1.12, gYaw)
        -- Anclaje de la rampa: pie sobre la base (en lado -rx), cima en borde -rx de t1
        local rampFootX = cx + gx * 480 - rx * 520
        local rampFootZ = cz + gz * 480 - rz * 520
        local rampTopX  = t1X - rx * 280
        local rampTopZ  = t1Z - rz * 280
        -- Base extendida bajo el pie de la rampa para que nunca flote aunque baseRadius sea compacto
        ctx.spawn_block(rampFootX - rx * 80, cy, rampFootZ - rz * 80, 1.0, baseThick, 1.0, gYaw)
        M.connect_ramp(ctx, rampFootX, cy, rampFootZ, rampTopX, t1Y, rampTopZ, 410)

        local elYaw = wrap_s16(gYaw - 0x2000)
        local eldx, eldz = M.dir_from_yaw(elYaw)
        ctx.spawn_mover(cx + eldx * 785, cy + 410, cz + eldz * 785, 1.05, 1.05, 0, 1, 0, 175, 0.044, 0)

        local t2Yaw = wrap_s16(gYaw - 0x4000)
        local t2dx, t2dz = M.dir_from_yaw(t2Yaw)
        local t2X, t2Y, t2Z = cx + t2dx * 660, cy + 560, cz + t2dz * 660
        ctx.spawn_octa(t2X, t2Y, t2Z, 1.15, 2.5, t2Yaw)

        local t3Yaw = wrap_s16(gYaw + 0x8000)
        local t3dx, t3dz = M.dir_from_yaw(t3Yaw)
        local t3X, t3Y, t3Z = cx + t3dx * 640, cy + 750, cz + t3dz * 640
        ctx.spawn_block(t3X, t3Y, t3Z, 1.10, 2.4, 1.10, t3Yaw)
        ctx.add_main_coin_line(t2X, t2Y + 30, t2Z, t3X, t3Y + 30, t3Z, 3, 80)

        ctx.queue_enemy(cx + t2dx * 420 + t3dx * 420, cy + 840, cz + t2dz * 420 + t3dz * 420, 1.0, "air")
        ctx.queue_enemy(cx - gx * 480, cy, cz - gz * 480, 1.5, "ground")
        starX, starY, starZ = cx, spireY + 185, cz

    else
        ctx.queue_enemy(cx - gx * (baseRadius * 0.28), cy, cz - gz * (baseRadius * 0.28), 1.5, "ground")

        local bridgeGap = 820
        local midRad = 480
        local midTowerX = cx + gx * (baseRadius + bridgeGap + midRad)
        local midTowerZ = cz + gz * (baseRadius + bridgeGap + midRad)
        local midTowerY = cy + 210

        ctx.spawn_octa(midTowerX, midTowerY, midTowerZ, 1.85, baseThick, gYaw)

        local mx = cx + gx * (baseRadius + bridgeGap * 0.5)
        local mz = cz + gz * (baseRadius + bridgeGap * 0.5)
        local my = cy + 105
        local len3d = math.sqrt(bridgeGap * bridgeGap + 210 * 210)
        ctx.spawn_mover(mx, my, mz, 1.35, 1.35, (gx * bridgeGap) / len3d, 210 / len3d, (gz * bridgeGap) / len3d, 275, 0.042, geoRng:range(0, 6.28))
        ctx.queue_enemy(mx, my + 200, mz, 1.0, "air")
        ctx.add_main_coin_line(cx + gx * baseRadius, cy + 40, cz + gz * baseRadius, midTowerX - gx * midRad, midTowerY + 40, midTowerZ - gz * midRad, 3, 75)

        local shaftYaw = wrap_s16(gYaw + (geoRng:chance(0.5) and 0x2000 or -0x2000))
        local sdx, sdz = M.dir_from_yaw(shaftYaw)
        local topY, crownX, crownZ = M.spawn_stone_wallkick_shaft(ctx, midTowerX + sdx * 130, midTowerY, midTowerZ + sdz * 130, shaftYaw, 1.60, 375)
        starX, starY, starZ = crownX, topY + 185, crownZ
    end

    ctx.register_star_spot(1, starX, starY, starZ, "Ciudadela")
end

return M
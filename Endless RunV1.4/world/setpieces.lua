-- world/setpieces.lua
-- Libreria de modulos de verbo (setpieces) - Bloque 3:
-- base ortogonal exacta, guarda de limites de inf_arena, conectores de rampa/colina
-- sin huecos, puentes multi-paso siempre alcanzables y Ciudadela 100% navegable.

local PRNGMod   = ER.PRNG
local wrap_s16  = PRNGMod.wrap_s16
local clamp_val = PRNGMod.clamp_val

local M = {}

local ARENA_SAFE_LIMIT = 6950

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

function M.in_arena_bounds(x, z, margin)
    local lim = ARENA_SAFE_LIMIT - (margin or 600)
    return math.abs(x) <= lim and math.abs(z) <= lim
end

-- Conecta dos puntos 3D con una rampa solida, orientada automaticamente hacia el punto mas alto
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

    local minHoriz = opts.allowSteep and 240 or math.max(300, dy * 1.55)
    if horiz < minHoriz then
        local extra = minHoriz - horiz
        lowX = lowX - ux * extra
        lowZ = lowZ - uz * extra
        horiz = minHoriz
    end

    local overlap  = opts.overlap or 34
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
    local minHoriz = math.max(360, dy * 1.65)
    if horiz < minHoriz then
        local extra = minHoriz - horiz
        lowX = lowX - ux * extra
        lowZ = lowZ - uz * extra
        horiz = minHoriz
    end

    local overlap  = opts.overlap or 40
    local totalLen = horiz + (overlap * 2.0)
    local cx = (lowX + highX) * 0.5
    local cz = (lowZ + highZ) * 0.5
    local sx = (width or 820) / 500.0
    local sy = (dy + 4.0) / 160.0
    local sz = totalLen / 500.0

    return ctx.spawn_hill(cx, lowY, cz, sx, sy, sz, yaw)
end

function M.spawn_ramp_up(ctx, startX, startY, startZ, sx, sy, sz, yaw)
    local fx, fz = M.dir_from_yaw(yaw)
    local len = 500 * sz
    local endX = startX + fx * len
    local endY = startY + 250 * sy
    local endZ = startZ + fz * len
    M.connect_ramp(ctx, startX, startY, startZ, endX, endY, endZ, 500 * sx, { overlap = 28, allowSteep = true })
    return endX, endY, endZ
end

function M.spawn_ramp_down(ctx, startX, startY, startZ, sx, sy, sz, yaw)
    local fx, fz = M.dir_from_yaw(yaw)
    local len = 500 * sz
    local endX = startX + fx * len
    local endY = startY - 250 * sy
    local endZ = startZ + fz * len
    M.connect_ramp(ctx, startX, startY, startZ, endX, endY, endZ, 500 * sx, { overlap = 28, allowSteep = true })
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

-- Puente limpio garantizado navegable (escala pasos automaticamente segun la distancia)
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

    if allowHills and gap >= 220 and gap <= 740 and math.abs(dy) <= 220 then
        M.connect_hill(ctx, startX, a.y, startZ, endX, b.y, endZ, 840)
        ctx.add_main_coin_line(startX, a.y + 20, startZ, endX, b.y + 20, endZ, 3, 45)
        return
    end

    if gap <= 130 then
        return
    end

    -- En huecos grandes (>1050u) usar peldanos garantizados para que nunca sea inalcanzable
    if gap > 1050 then
        local steps = math.max(2, math.ceil(gap / 540))
        for s = 1, steps do
            local t = s / (steps + 1)
            local sx = startX + (endX - startX) * t
            local sy = a.y + dy * t
            local sz = startZ + (endZ - startZ) * t
            if s % 2 == 1 then
                ctx.spawn_octa(sx, sy, sz, 1.25, 2.4, yaw)
            else
                ctx.spawn_block(sx, sy, sz, 1.30, 2.4, 1.30, yaw)
            end
        end
        ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 4, 70)
        return
    end

    local style = geoRng:int(1, 100)
    if style <= 35 and gap >= 680 and gap <= 960 then
        local spinSz = clamp_val((gap * 0.44) / 450.0, 0.92, 1.24)
        local dir = geoRng:chance(0.5) and 1 or -1
        local sp = ctx.spawn_spinner(midX, midY, midZ, 1.24, spinSz, geoRng:int(-32768, 32767), geoRng:int(110, 165) * dir)
        if sp then
            ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 3, 60)
            ctx.queue_enemy(midX, midY + 195, midZ, 1.0, "air")
            return
        end
    end

    if style <= 70 then
        local amp = clamp_val(gap * 0.31, 180, 390)
        local len3d = math.sqrt(dx * dx + dy * dy + dz * dz)
        ctx.spawn_mover(midX, midY, midZ, 1.44, 1.44, dx / len3d, dy / len3d, dz / len3d, amp, 0.038, geoRng:range(0, 6.28))
        ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 3, 75)
    else
        local steps = (gap >= 780) and 2 or 1
        for s = 1, steps do
            local t = s / (steps + 1)
            local sx = startX + (endX - startX) * t
            local sy = a.y + dy * t
            local sz = startZ + (endZ - startZ) * t
            if s % 2 == 1 then
                ctx.spawn_octa(sx, sy, sz, 1.25, 2.4, yaw)
            else
                ctx.spawn_block(sx, sy, sz, 1.28, 2.4, 1.28, yaw)
            end
        end
        ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 3, 80)
        if idx >= 2 then
            ctx.queue_enemy(midX, midY + 185, midZ, 1.0, "air")
        end
    end
end

-- Ciudadela de desafio vertical para la estrella principal del nivel (100% navegable)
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
        local shaftX = cx + gx * (baseRadius * 0.34)
        local shaftZ = cz + gz * (baseRadius * 0.34)
        local topY, terrX, terrZ, terrHalf = M.spawn_stone_wallkick_shaft(ctx, shaftX, cy, shaftZ, gYaw, 1.85, 380)
        ctx.queue_enemy(cx - gx * (baseRadius * 0.30), cy, cz - gz * (baseRadius * 0.30), 1.5, "ground")

        local finalGap = 660
        local crownRad = 335
        local crownX = terrX + gx * (terrHalf + finalGap + crownRad)
        local crownZ = terrZ + gz * (terrHalf + finalGap + crownRad)
        local crownY = topY + 100

        ctx.spawn_octa(crownX, crownY, crownZ, 1.28, 2.8, gYaw)

        local midX = terrX + gx * (terrHalf + finalGap * 0.5)
        local midZ = terrZ + gz * (terrHalf + finalGap * 0.5)
        local midY = topY + 50
        local sp = nil
        if geoRng:chance(0.50) then
            sp = ctx.spawn_spinner(midX, midY, midZ, 1.18, 0.94, geoRng:int(-32768, 32767), geoRng:int(120, 170) * (geoRng:chance(0.5) and 1 or -1))
        end
        if not sp then
            local len3d = math.sqrt(finalGap * finalGap + 100 * 100)
            ctx.spawn_mover(midX, midY, midZ, 1.30, 1.30, (gx * finalGap) / len3d, 100 / len3d, (gz * finalGap) / len3d, 210, 0.042, geoRng:range(0, 6.28))
        end
        ctx.queue_enemy(midX, midY + 190, midZ, 1.0, "air")
        ctx.add_main_coin_line(terrX + gx * terrHalf, topY + 30, terrZ + gz * terrHalf, crownX - gx * crownRad, crownY + 30, crownZ - gz * crownRad, 3, 70)
        starX, starY, starZ = crownX, crownY + 185, crownZ

    elseif gauntlet == 2 then
        -- Torre espiral con pasos uniformes (resuelve el salto imposible entre t2 y t3)
        local spireY = cy + 900
        ctx.spawn_block(cx, spireY, cz, 1.30, 10.6, 1.30, gYaw)

        -- Terraza 1 (+210u) con rampa anclada sobre soporte propio
        local t1X, t1Y, t1Z = cx + gx * 560, cy + 210, cz + gz * 560
        ctx.spawn_block(t1X, t1Y, t1Z, 1.15, 2.8, 1.15, gYaw)
        local rampFootX = cx + gx * 480 - rx * 520
        local rampFootZ = cz + gz * 480 - rz * 520
        local rampTopX  = t1X - rx * 285
        local rampTopZ  = t1Z - rz * 285
        ctx.spawn_block(rampFootX - rx * 80, cy, rampFootZ - rz * 80, 1.05, baseThick, 1.05, gYaw)
        M.connect_ramp(ctx, rampFootX, cy, rampFootZ, rampTopX, t1Y, rampTopZ, 420)

        -- Elevador vertical de t1 (Y+210) a t2 (Y+510)
        local elYaw = wrap_s16(gYaw - 0x2000)
        local eldx, eldz = M.dir_from_yaw(elYaw)
        ctx.spawn_mover(cx + eldx * 750, cy + 360, cz + eldz * 750, 1.15, 1.15, 0, 1, 0, 160, 0.042, 0)

        -- Terraza 2 (-0x4000, Y+510)
        local t2Yaw = wrap_s16(gYaw - 0x4000)
        local t2dx, t2dz = M.dir_from_yaw(t2Yaw)
        local t2X, t2Y, t2Z = cx + t2dx * 650, cy + 510, cz + t2dz * 650
        ctx.spawn_octa(t2X, t2Y, t2Z, 1.18, 2.5, t2Yaw)

        -- Terraza intermedia 2b (-0x6000, Y+650) -> elimina el hueco largo hacia t3
        local t2bYaw = wrap_s16(gYaw - 0x6000)
        local t2bdx, t2bdz = M.dir_from_yaw(t2bYaw)
        local t2bX, t2bY, t2bZ = cx + t2bdx * 650, cy + 650, cz + t2bdz * 650
        ctx.spawn_block(t2bX, t2bY, t2bZ, 1.10, 2.4, 1.10, t2bYaw)

        -- Terraza 3 (+0x8000, Y+780) -> salto directo y limpio a la cima (Y+900)
        local t3Yaw = wrap_s16(gYaw + 0x8000)
        local t3dx, t3dz = M.dir_from_yaw(t3Yaw)
        local t3X, t3Y, t3Z = cx + t3dx * 610, cy + 780, cz + t3dz * 610
        ctx.spawn_octa(t3X, t3Y, t3Z, 1.15, 2.4, t3Yaw)
        ctx.add_main_coin_line(t2X, t2Y + 30, t2Z, t3X, t3Y + 30, t3Z, 3, 65)

        ctx.queue_enemy(cx - gx * 460, cy, cz - gz * 460, 1.5, "ground")
        starX, starY, starZ = cx, spireY + 185, cz

    else
        ctx.queue_enemy(cx - gx * (baseRadius * 0.28), cy, cz - gz * (baseRadius * 0.28), 1.5, "ground")

        local bridgeGap = 740
        local midRad = 480
        local midTowerX = cx + gx * (baseRadius + bridgeGap + midRad)
        local midTowerZ = cz + gz * (baseRadius + bridgeGap + midRad)
        local midTowerY = cy + 190

        ctx.spawn_octa(midTowerX, midTowerY, midTowerZ, 1.85, baseThick, gYaw)

        local mx = cx + gx * (baseRadius + bridgeGap * 0.5)
        local mz = cz + gz * (baseRadius + bridgeGap * 0.5)
        local my = cy + 95
        local len3d = math.sqrt(bridgeGap * bridgeGap + 190 * 190)
        ctx.spawn_mover(mx, my, mz, 1.42, 1.42, (gx * bridgeGap) / len3d, 190 / len3d, (gz * bridgeGap) / len3d, 250, 0.042, geoRng:range(0, 6.28))
        ctx.queue_enemy(mx, my + 200, mz, 1.0, "air")
        ctx.add_main_coin_line(cx + gx * baseRadius, cy + 40, cz + gz * baseRadius, midTowerX - gx * midRad, midTowerY + 40, midTowerZ - gz * midRad, 3, 70)

        local shaftYaw = wrap_s16(gYaw + (geoRng:chance(0.5) and 0x2000 or -0x2000))
        local sdx, sdz = M.dir_from_yaw(shaftYaw)
        local topY, crownX, crownZ = M.spawn_stone_wallkick_shaft(ctx, midTowerX + sdx * 130, midTowerY, midTowerZ + sdz * 130, shaftYaw, 1.60, 375)
        starX, starY, starZ = crownX, topY + 185, crownZ
    end

    ctx.register_star_spot(1, starX, starY, starZ, "Ciudadela")
end

return M
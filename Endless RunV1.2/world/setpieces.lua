-- world/setpieces.lua
-- Libreria de modulos de verbo (setpieces) de Fase 2:
-- pozos de wall-kick, rampas de inercia exactas, camaras interiores con techo,
-- puentes/cruces dinamicos y ciudadela vertical.

local PRNGMod   = ER.PRNG
local wrap_s16  = PRNGMod.wrap_s16
local clamp_val = PRNGMod.clamp_val

local M = {}

function M.dir_from_yaw(yaw)
    local rad = (yaw / 32768.0) * math.pi
    return math.sin(rad), math.cos(rad)
end

-- Rampa ascendente exacta: inicia en (startX, startY, startZ) y sube +250*sy a lo largo de 500*sz
function M.spawn_ramp_up(ctx, startX, startY, startZ, sx, sy, sz, yaw)
    local fx, fz = M.dir_from_yaw(yaw)
    local len = 500 * sz
    local cx = startX + fx * (len * 0.5)
    local cz = startZ + fz * (len * 0.5)
    ctx.spawn_ramp(cx, startY, cz, sx, sy, sz, yaw)
    return startX + fx * len, startY + 250 * sy, startZ + fz * len
end

-- Rampa descendente exacta para pista de inercia (rotada 180 deg, alineada a ras de startY)
function M.spawn_ramp_down(ctx, startX, startY, startZ, sx, sy, sz, yaw)
    local fx, fz = M.dir_from_yaw(yaw)
    local len = 500 * sz
    local drop = 250 * sy
    local cx = startX + fx * (len * 0.5)
    local cz = startZ + fz * (len * 0.5)
    ctx.spawn_ramp(cx, startY - drop, cz, sx, sy, sz, wrap_s16(yaw + 0x8000))
    return startX + fx * len, startY - drop, startZ + fz * len
end

-- Colina descendente suave (inf_hill rotada 180 deg, baja 160*sy a lo largo de 500*sz)
function M.spawn_hill_down(ctx, startX, startY, startZ, sx, sy, sz, yaw)
    local fx, fz = M.dir_from_yaw(yaw)
    local len = 500 * sz
    local drop = 160 * sy
    local cx = startX + fx * (len * 0.5)
    local cz = startZ + fz * (len * 0.5)
    ctx.spawn_hill(cx, startY - drop, cz, sx, sy, sz, wrap_s16(yaw + 0x8000))
    return startX + fx * len, startY - drop, startZ + fz * len
end

-- Pozo de wall-kick de piedra solido
function M.spawn_stone_wallkick_shaft(ctx, cx, baseY, cz, yaw, hScale, innerGap)
    local dx, dz = M.dir_from_yaw(yaw)
    local px, pz = -dz, dx
    local wallWidthScale = 1.45
    local wallThickScale = 2.20
    local climbH = 500 * hScale
    local halfSep = (innerGap * 0.5) + (50 * wallThickScale)
    local wallRot = wrap_s16(yaw + 0x4000)

    ctx.spawn_wall(cx + px * halfSep, baseY - 20, cz + pz * halfSep, wallWidthScale, hScale + 0.04, wallThickScale, wallRot)
    ctx.spawn_wall(cx - px * halfSep, baseY - 20, cz - pz * halfSep, wallWidthScale, hScale + 0.04, wallThickScale, wallRot)

    ctx.add_main_coin_line(cx, baseY + 130, cz, cx, baseY + climbH - 60, cz, 3, 0)

    local topY = baseY + climbH
    local exitHalf = 325
    local exitDist = (wallWidthScale * 250) + exitHalf - 15
    local exitX = cx + dx * exitDist
    local exitZ = cz + dz * exitDist
    ctx.spawn_block(exitX, topY, exitZ, 1.3, 2.4, 1.3, yaw)

    return topY, exitX, exitZ, exitHalf
end

-- Tunel cubierto (suelo + dos muros laterales + techo opcional con holgura de camara)
function M.spawn_covered_tunnel(ctx, startX, y, startZ, yaw, length, width, height, hasRoof)
    local fx, fz = M.dir_from_yaw(yaw)
    local rx, rz = -fz, fx
    local cx = startX + fx * (length * 0.5)
    local cz = startZ + fz * (length * 0.5)

    local sx = width / 500.0
    local sz = length / 500.0
    ctx.spawn_block(cx, y, cz, sx, 2.5, sz, yaw)

    local wallSy = height / 500.0
    local wallSx = length / 500.0
    local halfW  = (width * 0.5) + 55
    local sideRot = wrap_s16(yaw + 0x4000)
    ctx.spawn_wall(cx + rx * halfW, y, cz + rz * halfW, wallSx, wallSy, 1.2, sideRot)
    ctx.spawn_wall(cx - rx * halfW, y, cz - rz * halfW, wallSx, wallSy, 1.2, sideRot)

    if hasRoof then
        local roofThick = 1.6
        ctx.spawn_block(cx, y + height + (100 * roofThick), cz, (width + 180) / 500.0, roofThick, sz, yaw)
    end

    return startX + fx * length, y, startZ + fz * length
end

-- Camara interior de cueva (suelo amplio + techo opcional con tragaluz + pilares opcionales)
function M.spawn_cave_chamber(ctx, cx, y, cz, yaw, halfSize, height, opts)
    opts = opts or {}
    local fx, fz = M.dir_from_yaw(yaw)
    local rx, rz = -fz, fx
    local s = (halfSize * 2.0) / 500.0

    -- Suelo principal
    ctx.spawn_block(cx, y, cz, s, 3.2, s, yaw)

    -- Techo (completo o dividido en 2 franjas para dejar tragaluz natural)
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

    -- Muros perimetrales selectivos (openN/openS/openE/openW evitan tapar accesos)
    local wallSy = height / 500.0
    local wallSx = (halfSize * 2.0) / 500.0
    local sideRot = wrap_s16(yaw + 0x4000)
    if not opts.openFront then
        ctx.spawn_wall(cx + fx * halfSize, y, cz + fz * halfSize, wallSx, wallSy, 1.4, yaw)
    end
    if not opts.openBack then
        ctx.spawn_wall(cx - fx * halfSize, y, cz - fz * halfSize, wallSx, wallSy, 1.4, yaw)
    end
    if not opts.openRight then
        ctx.spawn_wall(cx + rx * halfSize, y, cz + rz * halfSize, wallSx, wallSy, 1.4, sideRot)
    end
    if not opts.openLeft then
        ctx.spawn_wall(cx - rx * halfSize, y, cz - rz * halfSize, wallSx, wallSy, 1.4, sideRot)
    end

    -- Pilares interiores para lectura espacial y wall-kick interno
    if opts.pillars then
        local pOff = halfSize * 0.48
        local pSy = height / 500.0
        ctx.spawn_wall(cx + rx * pOff + fx * pOff * 0.5, y, cz + rz * pOff + fz * pOff * 0.5, 0.36, pSy, 1.8, yaw)
        ctx.spawn_wall(cx - rx * pOff - fx * pOff * 0.5, y, cz - rz * pOff - fz * pOff * 0.5, 0.36, pSy, 1.8, yaw)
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

    if allowHills and gap <= 700 and dy >= 0 and dy <= 220 then
        local hillSz = clamp_val((gap + 140) / 500.0, 0.9, 1.8)
        local hillSy = clamp_val(dy / 160.0, 0.85, 1.45)
        ctx.spawn_hill(midX, a.y, midZ, 1.9, hillSy, hillSz, yaw)
        ctx.add_main_coin_line(startX, a.y + 20, startZ, endX, b.y + 20, endZ, 3, 45)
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
        local amp = clamp_val(gap * 0.32, 190, 400)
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
    local gx, gz = M.dir_from_yaw(gYaw)
    local px, pz = -gz, gx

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

        local t1dx, t1dz = M.dir_from_yaw(gYaw)
        local t1X, t1Y, t1Z = cx + t1dx * 610, cy + 230, cz + t1dz * 610
        ctx.spawn_block(t1X, t1Y, t1Z, 1.12, 2.8, 1.12, gYaw)
        ctx.spawn_ramp(cx + t1dx * 610 - px * 420, cy, cz + t1dz * 610 - pz * 420, 0.85, 0.92, 0.95, wrap_s16(gYaw + 0x4000))

        local elYaw = wrap_s16(gYaw + 0x2000)
        local eldx, eldz = M.dir_from_yaw(elYaw)
        ctx.spawn_mover(cx + eldx * 785, cy + 410, cz + eldz * 785, 1.05, 1.05, 0, 1, 0, 175, 0.044, 0)

        local t2Yaw = wrap_s16(gYaw + 0x4000)
        local t2dx, t2dz = M.dir_from_yaw(t2Yaw)
        local t2X, t2Y, t2Z = cx + t2dx * 660, cy + 560, cz + t2dz * 660
        ctx.spawn_octa(t2X, t2Y, t2Z, 1.15, 2.5, t2Yaw)

        local t3Yaw = wrap_s16(gYaw + 0x8000)
        local t3dx, t3dz = M.dir_from_yaw(t3Yaw)
        local t3X, t3Y, t3Z = cx + t3dx * 640, cy + 750, cz + t3dz * 640
        ctx.spawn_block(t3X, t3Y, t3Z, 1.10, 2.4, 1.10, t3Yaw)
        ctx.add_main_coin_line(t2X, t2Y + 30, t2Z, t3X, t3Y + 30, t3Z, 3, 80)

        ctx.queue_enemy(cx + t2dx * 420 + t3dx * 420, cy + 840, cz + t2dz * 420 + t3dz * 420, 1.0, "air")
        ctx.queue_enemy(cx - t1dx * 540, cy, cz - t1dz * 540, 1.5, "ground")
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
-- world/setpieces.lua
-- Modulos de verbo y macro-arquitectura (Fase 3.6):
-- Limite ampliado (+-7850u), 5 arenas monumentales de jefe (con anillo lava->agua para Bully),
-- generador procedural de Montana con Cascada (superficie con laguna/rio + vacio TTM/CCM),
-- Altar del Bastion dinamico/dificil y pasajes tematicos para Semillas Enlazadas.

local PRNGMod   = ER.PRNG
local Objects   = ER.Objects
local wrap_s16  = PRNGMod.wrap_s16
local clamp_val = PRNGMod.clamp_val

local M = {}

M.ARENA_SAFE_LIMIT = 7850

function M.dir_from_yaw(yaw)
    local rad = (yaw / 32768.0) * math.pi
    return math.sin(rad), math.cos(rad)
end

-- Base ortogonal exacta en SM64: forward = yaw | right = yaw - 0x4000 | left = yaw + 0x4000
function M.basis_from_yaw(yaw)
    local y = wrap_s16(yaw)
    local fx, fz = M.dir_from_yaw(y)
    local rightYaw = wrap_s16(y - 0x4000)
    local leftYaw  = wrap_s16(y + 0x4000)
    local rx, rz   = M.dir_from_yaw(rightYaw)
    return fx, fz, rx, rz, leftYaw, rightYaw
end

function M.in_arena_bounds(x, z, margin)
    local lim = M.ARENA_SAFE_LIMIT - (margin or 420)
    return math.abs(x) <= lim and math.abs(z) <= lim
end

function M.terrain_center_y(baseY, sy)
    return baseY + (110.0 * (sy or 1.0))
end

local function clamp_arena(v, margin)
    local lim = M.ARENA_SAFE_LIMIT - (margin or 600)
    return clamp_val(v, -lim, lim)
end

-- ============================================================
-- CONECTORES BASE (RAMPAS, COLINAS, PUENTES, PERIMETRO)
-- ============================================================
function M.connect_ramp(ctx, x1, y1, z1, x2, y2, z2, width, opts)
    opts = opts or {}
    local lowX, lowY, lowZ, highX, highY, highZ
    if y2 >= y1 then
        lowX, lowY, lowZ, highX, highY, highZ = x1, y1, z1, x2, y2, z2
    else
        lowX, lowY, lowZ, highX, highY, highZ = x2, y2, z2, x1, y1, z1
    end

    local dx, dz, dy = highX - lowX, highZ - lowZ, highY - lowY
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

    local botOv, topOv = opts.botOverlap or 0, opts.topOverlap or 14
    local pLowX, pLowZ   = lowX - ux * botOv, lowZ - uz * botOv
    local pHighX, pHighZ = highX + ux * topOv, highZ + uz * topOv
    local totalLen = horiz + botOv + topOv
    local surf = opts.slide and Objects.SURF_SLIDE or opts.surface

    return ctx.spawn_ramp(
        (pLowX + pHighX) * 0.5, lowY + 4.0, (pLowZ + pHighZ) * 0.5,
        (width or 460) / 500.0, (dy + 2.0) / 250.0, totalLen / 500.0,
        yaw, surf, opts.material
    )
end

function M.connect_hill(ctx, x1, y1, z1, x2, y2, z2, width, opts)
    opts = opts or {}
    local lowX, lowY, lowZ, highX, highY, highZ
    if y2 >= y1 then
        lowX, lowY, lowZ, highX, highY, highZ = x1, y1, z1, x2, y2, z2
    else
        lowX, lowY, lowZ, highX, highY, highZ = x2, y2, z2, x1, y1, z1
    end

    local dx, dz, dy = highX - lowX, highZ - lowZ, highY - lowY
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

    local botOv, topOv = opts.botOverlap or 0, opts.topOverlap or 16
    local pLowX, pLowZ   = lowX - ux * botOv, lowZ - uz * botOv
    local pHighX, pHighZ = highX + ux * topOv, highZ + uz * topOv
    local totalLen = horiz + botOv + topOv

    return ctx.spawn_hill(
        (pLowX + pHighX) * 0.5, lowY + 4.0, (pLowZ + pHighZ) * 0.5,
        (width or 880) / 500.0, (dy + 2.0) / 160.0, totalLen / 500.0,
        yaw, opts.surface, opts.material
    )
end

function M.connect_bridge(ctx, x1, y1, z1, x2, y2, z2, width, opts)
    opts = opts or {}
    local dx, dz = x2 - x1, z2 - z1
    local horiz = math.sqrt(dx * dx + dz * dz)
    if horiz < 120 then return nil end

    local yaw = atan2s(dz, dx)
    local overlap = opts.overlap or 65
    return ctx.spawn_bridge(
        (x1 + x2) * 0.5, math.max(y1, y2) + 2.0, (z1 + z2) * 0.5,
        (width or 420) / 400.0, opts.sy or 1.0, (horiz + overlap) / 1000.0,
        yaw, opts.surface, opts.material
    )
end

function M.spawn_ramp_up(ctx, startX, startY, startZ, sx, sy, sz, yaw, opts)
    opts = opts or {}
    local fx, fz = M.dir_from_yaw(yaw)
    local len = 500 * sz
    local endX, endY, endZ = startX + fx * len, startY + 250 * sy, startZ + fz * len
    M.connect_ramp(ctx, startX, startY, startZ, endX, endY, endZ, 500 * sx, {
        allowSteep = true, slide = opts.slide, surface = opts.surface, material = opts.material,
    })
    return endX, endY, endZ
end

function M.spawn_ramp_down(ctx, startX, startY, startZ, sx, sy, sz, yaw, opts)
    opts = opts or {}
    local fx, fz = M.dir_from_yaw(yaw)
    local len = 500 * sz
    local endX, endY, endZ = startX + fx * len, startY - 250 * sy, startZ + fz * len
    M.connect_ramp(ctx, startX, startY, startZ, endX, endY, endZ, 500 * sx, {
        allowSteep = true, slide = opts.slide ~= false, surface = opts.surface, material = opts.material,
    })
    return endX, endY, endZ
end

function M.build_grounded_perimeter(ctx, minGx, maxGx, minGz, maxGz, cellSize, baseYaw, yLookupFn, opts)
    opts = opts or {}
    local fx, fz, rx, rz, leftYaw, rightYaw = M.basis_from_yaw(baseYaw)
    local backYaw = wrap_s16(baseYaw + 0x8000)
    local half = cellSize * 0.5
    local cliffDepthOff = 360
    local baseSx   = (cellSize / 2000.0) * 1.15
    local cornerSx = (cellSize / 2000.0) * 1.88
    local sy = opts.sy or 1.35

    local function tile_xy(gx, gz)
        return fx * (gz * cellSize) + rx * (gx * cellSize),
               fz * (gz * cellSize) + rz * (gx * cellSize)
    end
    local function get_y(gx, gz)
        return yLookupFn and (yLookupFn(gx, gz) or 0) or 0
    end

    for gx = minGx, maxGx do
        local sx = (gx == minGx or gx == maxGx) and cornerSx or baseSx
        local nx, nz = tile_xy(gx, maxGz)
        ctx.spawn_cliff(nx + fx * (half + cliffDepthOff), get_y(gx, maxGz), nz + fz * (half + cliffDepthOff), sx, sy, 1.0, baseYaw, opts.surface, opts.material)
        local sxP, szP = tile_xy(gx, minGz)
        ctx.spawn_cliff(sxP - fx * (half + cliffDepthOff), get_y(gx, minGz), szP - fz * (half + cliffDepthOff), sx, sy, 1.0, backYaw, opts.surface, opts.material)
    end
    for gz = minGz, maxGz do
        local sx = (gz == minGz or gz == maxGz) and cornerSx or baseSx
        local ex, ez = tile_xy(maxGx, gz)
        ctx.spawn_cliff(ex + rx * (half + cliffDepthOff), get_y(maxGx, gz), ez + rz * (half + cliffDepthOff), sx, sy, 1.0, rightYaw, opts.surface, opts.material)
        local wx, wz = tile_xy(minGx, gz)
        ctx.spawn_cliff(wx - rx * (half + cliffDepthOff), get_y(minGx, gz), wz - rz * (half + cliffDepthOff), sx, sy, 1.0, leftYaw, opts.surface, opts.material)
    end
end

-- Pozo de wall-kick de piedra
function M.spawn_stone_wallkick_shaft(ctx, cx, baseY, cz, yaw, hScale, innerGap)
    local fx, fz, rx, rz, _, rightYaw = M.basis_from_yaw(yaw)
    local wallWidthScale, wallThickScale = 1.45, 2.20
    local climbH  = 500 * hScale
    local halfSep = (innerGap * 0.5) + (50 * wallThickScale)

    ctx.spawn_wall(cx + rx * halfSep, baseY - 20, cz + rz * halfSep, wallWidthScale, hScale + 0.04, wallThickScale, rightYaw)
    ctx.spawn_wall(cx - rx * halfSep, baseY - 20, cz - rz * halfSep, wallWidthScale, hScale + 0.04, wallThickScale, rightYaw)
    ctx.add_main_coin_line(cx, baseY + 130, cz, cx, baseY + climbH - 60, cz, 3, 0)

    local topY = baseY + climbH
    local exitHalf = 340
    local exitDist = (wallWidthScale * 250) + exitHalf - 15
    local exitX, exitZ = cx + fx * exitDist, cz + fz * exitDist
    ctx.spawn_block(exitX, topY, exitZ, 1.36, 2.4, 1.36, yaw)
    return topY, exitX, exitZ, exitHalf
end

function M.spawn_pillar_ruins(ctx, cx, baseY, cz, yaw, count, spacing, baseSy, stepSy)
    local fx, fz = M.dir_from_yaw(yaw)
    local lastTopX, lastTopY, lastTopZ = cx, baseY, cz
    for i = 0, count - 1 do
        local sy = baseSy + i * stepSy
        local px, pz = cx + fx * (i * spacing), cz + fz * (i * spacing)
        ctx.spawn_pillar(px, baseY - 20, pz, 1.08, sy, wrap_s16(yaw + i * 0x1555))
        lastTopX, lastTopY, lastTopZ = px, baseY - 20 + (600 * sy), pz
        if i == count - 1 then
            ctx.register_red_coin_hint(lastTopX, lastTopY + 95, lastTopZ, "Cima de Columna", 9)
        elseif i == 1 then
            ctx.register_secret_hint(lastTopX, lastTopY + 110, lastTopZ, "Pilar Antiguo", 8)
        end
    end
    return lastTopX, lastTopY, lastTopZ
end

function M.spawn_covered_tunnel(ctx, startX, y, startZ, yaw, length, width, height, hasRoof)
    local fx, fz, rx, rz, _, rightYaw = M.basis_from_yaw(yaw)
    local cx, cz = startX + fx * (length * 0.5), startZ + fz * (length * 0.5)
    ctx.spawn_block(cx, y, cz, width / 500.0, 2.5, length / 500.0, yaw)

    local wallSy, wallSx, halfW = height / 500.0, length / 500.0, (width * 0.5) + 55
    ctx.spawn_wall(cx + rx * halfW, y, cz + rz * halfW, wallSx, wallSy, 1.2, rightYaw)
    ctx.spawn_wall(cx - rx * halfW, y, cz - rz * halfW, wallSx, wallSy, 1.2, rightYaw)
    if hasRoof then
        ctx.spawn_block(cx, y + height + 160, cz, (width + 180) / 500.0, 1.6, length / 500.0, yaw)
    end
    return startX + fx * length, y, startZ + fz * length
end

function M.spawn_cave_chamber(ctx, cx, y, cz, yaw, halfSize, height, opts)
    opts = opts or {}
    local fx, fz, rx, rz, _, rightYaw = M.basis_from_yaw(yaw)
    local s = (halfSize * 2.0) / 500.0
    ctx.spawn_block(cx, y, cz, s, 3.2, s, yaw)

    local roofThick = 1.8
    local roofY = y + height + (100 * roofThick)
    if opts.skylight then
        local stripW, off = (halfSize * 0.65) / 500.0, halfSize * 0.68
        ctx.spawn_block(cx + rx * off, roofY, cz + rz * off, stripW, roofThick, s, yaw)
        ctx.spawn_block(cx - rx * off, roofY, cz - rz * off, stripW, roofThick, s, yaw)
    elseif opts.roof ~= false then
        ctx.spawn_block(cx, roofY, cz, s, roofThick, s, yaw)
    end

    local wallSy, wallSx = height / 500.0, (halfSize * 2.0) / 500.0
    if not opts.openFront then ctx.spawn_wall(cx + fx * halfSize, y, cz + fz * halfSize, wallSx, wallSy, 1.4, yaw) end
    if not opts.openBack  then ctx.spawn_wall(cx - fx * halfSize, y, cz - fz * halfSize, wallSx, wallSy, 1.4, yaw) end
    if not opts.openRight then ctx.spawn_wall(cx + rx * halfSize, y, cz + rz * halfSize, wallSx, wallSy, 1.4, rightYaw) end
    if not opts.openLeft  then ctx.spawn_wall(cx - rx * halfSize, y, cz - rz * halfSize, wallSx, wallSy, 1.4, rightYaw) end

    if opts.pillars then
        local pOff, pSy = halfSize * 0.46, height / 600.0
        ctx.spawn_pillar(cx + rx * pOff + fx * pOff * 0.45, y, cz + rz * pOff + fz * pOff * 0.45, 0.92, pSy, yaw)
        ctx.spawn_pillar(cx - rx * pOff - fx * pOff * 0.45, y, cz - rz * pOff - fz * pOff * 0.45, 0.92, pSy, yaw)
    end
end

function M.build_clean_bridge(ctx, geoRng, a, b, idx, allowHills)
    local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
    local horiz = math.sqrt(dx * dx + dz * dz)
    if horiz < 1 then return end
    local ux, uz, yaw = dx / horiz, dz / horiz, atan2s(dz, dx)

    local startX, startZ = a.x + ux * a.radius, a.z + uz * a.radius
    local endX, endZ     = b.x - ux * b.radius, b.z - uz * b.radius
    local gap            = horiz - a.radius - b.radius
    local midX, midY, midZ = (startX + endX) * 0.5, (a.y + b.y) * 0.5, (startZ + endZ) * 0.5

    if allowHills and gap >= 220 and gap <= 780 and math.abs(dy) <= 220 then
        M.connect_hill(ctx, startX, a.y, startZ, endX, b.y, endZ, 880)
        ctx.add_main_coin_line(startX, a.y + 25, startZ, endX, b.y + 25, endZ, 3, 45)
        return
    end
    if gap <= 380 and math.abs(dy) <= 95 then
        if gap >= 200 then ctx.add_main_coin_line(startX, a.y + 30, startZ, endX, b.y + 30, endZ, 3, 95) end
        return
    end
    if math.abs(dy) <= 65 and gap >= 380 and gap <= 1080 and geoRng:chance(0.38) then
        M.connect_bridge(ctx, startX, a.y, startZ, endX, b.y, endZ, 400, { overlap = 60 })
        ctx.register_red_coin_hint(midX, midY + 135, midZ, "Arco del Puente", 8)
        return
    end
    if gap > 1140 then
        local steps = math.max(2, math.ceil(gap / 660))
        for s = 1, steps do
            local t = s / (steps + 1)
            local sx, sy, sz = startX + (endX - startX) * t, a.y + dy * t, startZ + (endZ - startZ) * t
            if s % 2 == 1 then ctx.spawn_octa(sx, sy, sz, 1.25, 2.2, yaw)
            else ctx.spawn_block(sx, sy, sz, 1.24, 2.2, 1.24, yaw) end
            if s == 1 then ctx.register_red_coin_hint(sx, sy + 120, sz, "Salto del Abismo", 8) end
        end
        ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 4, 85)
        return
    end

    local style = geoRng:int(1, 100)
    if style <= 38 and gap >= 660 and gap <= 1050 then
        local spinSz = clamp_val((gap * 0.42) / 450.0, 0.90, 1.25)
        local dir = geoRng:chance(0.5) and 1 or -1
        local sp = ctx.spawn_spinner(midX, midY, midZ, 1.20, spinSz, geoRng:int(-32768, 32767), geoRng:int(120, 175) * dir)
        if sp then
            ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 3, 70)
            ctx.queue_enemy(midX, midY + 195, midZ, 1.0, "air")
            ctx.register_red_coin_hint(midX, midY + 145, midZ, "Viga Giratoria", 9)
            return
        end
    end
    if style <= 72 then
        local amp = clamp_val(gap * 0.30, 195, 420)
        local len3d = math.sqrt(dx * dx + dy * dy + dz * dz)
        ctx.spawn_mover(midX, midY, midZ, 1.40, 1.40, dx / len3d, dy / len3d, dz / len3d, amp, 0.040, geoRng:range(0, 6.28))
        ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 3, 85)
    else
        local steps = (gap >= 820) and 2 or 1
        for s = 1, steps do
            local t = s / (steps + 1)
            local sx, sy, sz = startX + (endX - startX) * t, a.y + dy * t, startZ + (endZ - startZ) * t
            if s % 2 == 1 then ctx.spawn_octa(sx, sy, sz, 1.22, 2.2, yaw)
            else ctx.spawn_block(sx, sy, sz, 1.22, 2.2, 1.22, yaw) end
        end
        ctx.add_main_coin_line(startX, a.y + 40, startZ, endX, b.y + 40, endZ, 3, 90)
        if idx >= 2 then ctx.queue_enemy(midX, midY + 185, midZ, 1.0, "air") end
    end
end

-- ============================================================
-- PLANO VISUAL LOCAL DE LAGUNA / RIO (0 TRIS DE COLISION)
-- ============================================================
function M.spawn_local_water_pool(ctx, cx, waterY, cz, width, length, yaw, style)
    if not Objects.E_MODEL_INF_WATER or Objects.E_MODEL_INF_WATER == E_MODEL_NONE then return nil end
    -- inf_water mide 8000x8000 locales
    local sx = clamp_val((width  or 1400) / 8000.0, 0.06, 0.85)
    local sz = clamp_val((length or 1400) / 8000.0, 0.06, 0.85)
    return spawn_non_sync_object(Objects.id_bhvInfWater, Objects.E_MODEL_INF_WATER, cx, waterY, cz, function(o)
        o.oHomeY        = waterY
        o.oFaceAngleYaw = wrap_s16(yaw or 0)
        o.oMoveAngleYaw = o.oFaceAngleYaw
        o.oAnimState    = style or Objects.WATER_COASTAL
        obj_scale_xyz(o, sx, 1.0, sz)
        Objects.track_local_obj(o, "water_pool")
    end)
end

-- ============================================================
-- MONTANA PROCEDURAL (DELEGADA AL MOTOR v3 world/mountains.lua)
-- ============================================================
function M.spawn_procedural_mountain(ctx, geoRng, cx, baseY, cz, frontYaw, opts)
    opts = opts or {}
    local Mountains = ER and ER.Mountains or nil
    if Mountains and Mountains.build_mountain then
        local paradigm = opts.paradigm
        if not paradigm then
            paradigm = (opts.mode == "void_spire") and "ttm" or "bob"
        end
        return Mountains.build_mountain(ctx, geoRng, cx, baseY, cz, frontYaw, {
            paradigm        = paradigm,
            shape           = opts.shape,
            sectors         = opts.sectors or opts.tiers,
            baseScale       = opts.baseScale,
            bounds          = opts.bounds,
            material        = opts.material,
            allowWaterfall  = opts.allowWaterfall,
            forBossSummit   = opts.forBossSummit,
            forceFlatSummit = opts.forceFlatSummit,
        })
    end
    return {
        summitX = cx, summitY = baseY, summitZ = cz,
        starX = cx, starY = baseY + 215, starZ = cz,
        topX = cx, topY = baseY, topZ = cz,
    }
end

function M.spawn_waterfall_cliff(ctx, cx, baseY, cz, yaw, opts)
    opts = opts or {}
    local rng = opts.geoRng or (ER.WorldGen and ER.WorldGen.currentStreams and ER.WorldGen.currentStreams.geo_rng)
    if not rng then
        rng = PRNGMod.create_seed_streams(math.floor(math.abs(cx + cz) + 17), 1).geo_rng
    end
    return M.spawn_procedural_mountain(ctx, rng, cx, baseY, cz, yaw, opts)
end

-- Cumbre alta de planeo (2 arcos continuos con remate superior limpio + terraza unica al ras)
function M.spawn_glide_peak(ctx, cx, baseY, cz, launchYaw, opts)
    opts = opts or {}
    local fx, fz = M.dir_from_yaw(launchYaw)
    local mat    = opts.material or Objects.MAT_GRASS
    local s0     = opts.scale or 0.90
    local sy     = opts.sy or 0.95
    local rise   = 600.0 * sy
    local topY   = baseY + rise * 2.0

    local function loc_to_w(yBase, yaw, s, lx, ly, lz)
        local rad = (wrap_s16(yaw) / 32768.0) * math.pi
        local c, sn = math.cos(rad), math.sin(rad)
        return cx + (lx * s) * c + (lz * s) * sn, yBase + ly * sy, cz - (lx * s) * sn + (lz * s) * c
    end

    local function flat_anim_for_mat(mCode)
        if mCode == Objects.MAT_STONE then return 1 end
        if mCode == Objects.MAT_ICE   then return 6 end
        if mCode == Objects.MAT_SAND  then return 7 end
        if mCode == Objects.MAT_LAVA  then return 8 end
        return 0
    end

    if ctx.spawn_mtn_helix and ctx.spawn_mtn_summit then
        local y0, y1 = baseY, baseY + rise
        local s1     = s0 * 0.88
        local endS   = s1 * 0.88
        local yaw0   = wrap_s16(launchYaw)
        local yaw1   = wrap_s16(launchYaw - 0x4000)

        -- Nucleo solido inferior (cierra hueco interior en la base)
        if ctx.spawn_mtn_core then
            local coreSx = clamp_val((1100.0 * s0) / 1140.0, 0.72, 1.45)
            local coreSy = clamp_val((rise + 1450.0) / 1000.0, 1.30, 2.40)
            ctx.spawn_mtn_core(cx, y1, cz, coreSx, coreSy, coreSx, yaw0, nil, mat)
        end

        -- Sector 0 estandar + Sector 1 con remate superior (isTop = true -> nada sobresale sobre topY)
        ctx.spawn_mtn_helix(cx, y0, cz, s0, sy, s0, yaw0, Objects.SURF_DEFAULT, mat, false)
        ctx.spawn_mtn_helix(cx, y1, cz, s1, sy, s1, yaw1, Objects.SURF_TOP,     mat, true)

        -- Cumbre plana en la cima + UNA sola terraza de desembarco al ras (-1u)
        local sumR    = math.max(1060.0, 1500.0 * endS * 1.04)
        local sumScXZ = clamp_val(sumR / 1480.0, 0.72, 1.15)
        local sumScY  = clamp_val((rise * 2.0) / 1250.0, 0.85, 1.65)
        ctx.spawn_mtn_summit(cx, topY, cz, sumScXZ, sumScY, sumScXZ, yaw1, Objects.SUMMIT_FLAT, flat_anim_for_mat(mat))

        local exitYaw  = wrap_s16(yaw1 - 0x4000)
        local landAng  = wrap_s16(exitYaw - 0x0B00)
        local lnRad    = (landAng / 32768.0) * math.pi
        local padR     = (1880.0 * endS + sumR * 0.86) * 0.5
        local padX     = cx + math.cos(lnRad) * padR
        local padZ     = cz - math.sin(lnRad) * padR
        local padScale = clamp_val((560.0 * endS) / 260.0, 1.65, 2.85)
        ctx.spawn_octa(padX, topY - 1, padZ, padScale, 4.8, landAng, nil, Objects.MAT_STONE)

        -- Terraza unica de entrada al pie del primer arco (al ras -1u, sin puente redundante)
        local ftX, _, ftZ = loc_to_w(y0, yaw0, s0, 1880, 0, -410)
        local entScale    = clamp_val((560.0 * s0) / 260.0, 1.95, 3.00)
        ctx.spawn_octa(ftX, baseY - 1, ftZ, entScale, 4.6, yaw0, nil, mat)
    else
        ctx.spawn_octa(cx, topY, cz, 4.2, clamp_val((topY - baseY + 220) / 120.0, 8.0, 18.0), launchYaw, nil, mat)
    end

    -- Pasarela elevada de despegue para Wing Cap
    local deckX, deckZ = cx + fx * 1580, cz + fz * 1580
    M.connect_bridge(ctx, cx + fx * 1020, topY, cz + fz * 1020, deckX, topY, deckZ, 480, { overlap = 95 })

    if ctx.register_wing_launch then
        ctx.register_wing_launch(cx, topY, cz, launchYaw, "Cumbre del Viento")
    end
    if ctx.register_wing_target then
        ctx.register_wing_target(cx, topY + 215, cz, "peak", "Cumbre del Viento")
    end
    return { x = cx, y = topY, z = cz, deckX = deckX, deckZ = deckZ }
end

-- ============================================================
-- 5 ARENAS MONUMENTALES Y VARIADAS DE JEFE (#5)
-- ============================================================
function M.spawn_boss_bastion(ctx, geoRng, cx, cy, cz, yaw, opts)
    -- Soporte por si un caller antiguo omite geoRng
    if type(geoRng) == "number" then
        opts, yaw, cz, cy, cx = yaw, cz, cy, cx, geoRng
        geoRng = PRNGMod.create_seed_streams(math.floor(math.abs(cx + cz) + 99), 1).geo_rng
    end
    opts = opts or {}
    local hints    = ctx.macroHints or {}
    local bossKind = opts.bossKind or hints.bossKind
    local hasSeal  = (ctx.hasSeedMastery == true) or (hints.hasMastery == true)
    local fx, fz, rx, rz, _, rightYaw = M.basis_from_yaw(yaw)

    local style
    if bossKind == "big_bully" then
        -- El Gran Bully siempre usa el Coliseo con anillo de lava (o agua tras Estrella Maestra)
        style = "coliseum_moat"
    else
        local styles = { "coliseum_moat", "elongated_hall", "double_tier_columns", "waterfall_sanctum" }
        if opts.allowMountainSummit ~= false then
            table.insert(styles, "mountain_summit")
        end
        style = opts.style or geoRng:pick(styles)
    end

    local arenaX, arenaY, arenaZ = cx, cy, cz
    local fightRad = 1220
    local hasMoat  = false
    local moatMode = "none"

    if style == "coliseum_moat" then
        -- Coliseo gigante inf_boss_arena (2,700..3,050u diametro + foso lava/agua para Bully)
        local scaleXZ = geoRng:range(1.00, 1.14)
        local useMoat = (bossKind == "big_bully") or geoRng:chance(0.45)
        local variant = Objects.ARENA_STONE
        if useMoat then
            hasMoat  = true
            variant  = hasSeal and Objects.ARENA_WATER or Objects.ARENA_LAVA
            moatMode = hasSeal and "water" or "lava"
        end
        fightRad = math.floor(1320 * scaleXZ)

        if ctx.spawn_boss_arena_obj then
            ctx.spawn_boss_arena_obj(arenaX, arenaY, arenaZ, scaleXZ, 1.0, yaw, variant)
        else
            ctx.spawn_octa(arenaX, arenaY, arenaZ, (1350 * scaleXZ) / 260.0, 5.5, yaw, nil, Objects.MAT_STONE)
        end

        -- Puente de entrada cruzando el foso hacia el frente (+yaw)
        if useMoat then
            M.connect_bridge(
                ctx,
                arenaX + fx * (1280 * scaleXZ), arenaY, arenaZ + fz * (1280 * scaleXZ),
                arenaX + fx * (2060 * scaleXZ), arenaY + 38, arenaZ + fz * (2060 * scaleXZ),
                520
            )
        end

        -- 6 columnas decorativas FUERA del area de combate (sobre el parapeto exterior)
        local pR = useMoat and (1940 * scaleXZ) or (1260 * scaleXZ)
        for i = 1, 5 do
            local a = wrap_s16(yaw + i * 0x2AAA)
            local ax, az = M.dir_from_yaw(a)
            ctx.spawn_pillar(arenaX + ax * pR, arenaY + (useMoat and 38 or -10), arenaZ + az * pR, 1.05, 1.25, a, nil, Objects.MAT_STONE)
            ctx.queue_prop(arenaX + ax * (pR - 130), arenaY + (useMoat and 42 or 0), arenaZ + az * (pR - 130), (moatMode == "water") and "flame_blue" or "flame_red", a)
        end

    elseif style == "elongated_hall" then
        -- Salon Alargado monumental (2,000u ancho x 3,200u largo) con columnata perimetral
        ctx.spawn_block(arenaX, arenaY, arenaZ, 4.0, 6.5, 6.4, yaw, nil, Objects.MAT_STONE)
        fightRad = 1150
        for side = -1, 1, 2 do
            for k = -1, 1 do
                local px = arenaX + rx * (side * 880) + fx * (k * 1050)
                local pz = arenaZ + rz * (side * 880) + fz * (k * 1050)
                ctx.spawn_pillar(px, arenaY - 10, pz, 0.95, 1.40, yaw, nil, Objects.MAT_STONE)
            end
        end
        ctx.spawn_wall(arenaX - fx * 1560, arenaY - 10, arenaZ - fz * 1560, 4.0, 1.15, 0.9, yaw, nil, Objects.MAT_STONE)
        ctx.queue_prop(arenaX - fx * 1350 + rx * 420, arenaY, arenaZ - fz * 1350 + rz * 420, "flame_red", yaw)
        ctx.queue_prop(arenaX - fx * 1350 - rx * 420, arenaY, arenaZ - fz * 1350 - rz * 420, "flame_red", yaw)

    elseif style == "double_tier_columns" then
        -- Arena gigante de doble piso con 4 columnas interiores bien espaciadas y galeria superior
        if ctx.spawn_boss_arena_obj then
            ctx.spawn_boss_arena_obj(arenaX, arenaY, arenaZ, 1.12, 1.0, yaw, Objects.ARENA_STONE)
        else
            ctx.spawn_octa(arenaX, arenaY, arenaZ, 5.8, 6.0, yaw, nil, Objects.MAT_STONE)
        end
        fightRad = 1380

        -- 4 columnas interiores a radio 860u (dejan >1,400u libres en el centro para el jefe)
        local upperY = arenaY + 540
        for i = 0, 3 do
            local a = wrap_s16(yaw + 0x2000 + i * 0x4000)
            local ax, az = M.dir_from_yaw(a)
            ctx.spawn_pillar(arenaX + ax * 860, arenaY - 10, arenaZ + az * 860, 0.90, 0.92, a, nil, Objects.MAT_STONE)
        end
        -- Galeria superior en forma de herradura (2do piso navegable + 2 rampas anchas de subida)
        ctx.spawn_block(arenaX - fx * 980, upperY, arenaZ - fz * 980, 3.6, 1.1, 1.25, yaw, nil, Objects.MAT_STONE)
        ctx.spawn_block(arenaX + rx * 980, upperY, arenaZ + rz * 980, 1.2, 1.1, 2.8, yaw, nil, Objects.MAT_STONE)
        ctx.spawn_block(arenaX - rx * 980, upperY, arenaZ - rz * 980, 1.2, 1.1, 2.8, yaw, nil, Objects.MAT_STONE)
        M.connect_ramp(ctx, arenaX + rx * 980 + fx * 1120, arenaY, arenaZ + rz * 980 + fz * 1120, arenaX + rx * 980 + fx * 540, upperY, arenaZ + rz * 980 + fz * 540, 440)
        M.connect_ramp(ctx, arenaX - rx * 980 + fx * 1120, arenaY, arenaZ - rz * 980 + fz * 1120, arenaX - rx * 980 + fx * 540, upperY, arenaZ - rz * 980 + fz * 540, 440)
        ctx.register_red_coin_hint(arenaX - fx * 980, upperY + 120, arenaZ - fz * 980, "Galeria del Coliseo", 9)

    elseif style == "waterfall_sanctum" then
        -- Santuario monumental con cascadas gemelas cayendo a canales de agua laterales
        if ctx.spawn_boss_arena_obj then
            ctx.spawn_boss_arena_obj(arenaX, arenaY, arenaZ, 1.08, 1.0, yaw, Objects.ARENA_STONE)
        else
            ctx.spawn_octa(arenaX, arenaY, arenaZ, 5.6, 6.0, yaw, nil, Objects.MAT_STONE)
        end
        fightRad = 1350

        -- Muro monumental trasero con dos cascadas y estanques decorativos en los flancos
        local backX, backZ = arenaX - fx * 1360, arenaZ - fz * 1360
        ctx.spawn_wall(backX, arenaY - 20, backZ, 5.2, 2.2, 1.4, yaw, nil, Objects.MAT_STONE)
        if ctx.spawn_waterfall then
            ctx.spawn_waterfall(backX + rx * 620 + fx * 95, arenaY - 120, backZ + rz * 620 + fz * 95, 1.45, 1.25, yaw)
            ctx.spawn_waterfall(backX - rx * 620 + fx * 95, arenaY - 120, backZ - rz * 620 + fz * 95, 1.45, 1.25, yaw)
        end
        M.spawn_local_water_pool(ctx, arenaX + rx * 1480, arenaY - 75, arenaZ + rz * 1480, 950, 1950, yaw, Objects.WATER_COASTAL)
        M.spawn_local_water_pool(ctx, arenaX - rx * 1480, arenaY - 75, arenaZ - rz * 1480, 950, 1950, yaw, Objects.WATER_COASTAL)

    else
        -- Cumbre de Montana estilo Bob-omb Battlefield (arena plana coronando la espiral)
        local mtn = M.spawn_procedural_mountain(ctx, geoRng, arenaX, arenaY, arenaZ, yaw, {
            paradigm        = "bob",
            sectors         = 4,
            baseScale       = 1.24,
            forBossSummit   = true,
            forceFlatSummit = true,
        })
        arenaX, arenaY, arenaZ = mtn.summitX, mtn.summitY + 14, mtn.summitZ
        if ctx.spawn_boss_arena_obj then
            ctx.spawn_boss_arena_obj(arenaX, arenaY, arenaZ, 1.02, 1.0, yaw, Objects.ARENA_STONE)
        end
        fightRad = 1280
    end

    if ctx.register_boss_arena then
        ctx.register_boss_arena(arenaX, arenaY, arenaZ, fightRad, yaw, opts.label or "Bastion del Soberano", {
            style = style, hasMoat = hasMoat, moatMode = moatMode,
        })
    end

    return { x = arenaX, y = arenaY, z = arenaZ, radius = fightRad, style = style, hasMoat = hasMoat }
end

-- ============================================================
-- ALTAR MONUMENTAL Y DINAMICO (DIFICIL DE ALCANZAR, 4 VARIANTES) (#12)
-- ============================================================
local function build_altar_monument(ctx, ax, ay, az, yaw)
    local fx, fz, rx, rz = M.basis_from_yaw(yaw)
    -- Podio escalonado ceremonial + 4 pilares + braseros
    ctx.spawn_octa(ax, ay, az, 2.15, 2.8, yaw, nil, Objects.MAT_STONE)
    ctx.spawn_octa(ax, ay + 65, az, 1.25, 1.1, yaw, nil, Objects.MAT_SAND)
    for _, off in ipairs({ 0x2000, -0x2000, 0x6000, -0x6000 }) do
        local a = wrap_s16(yaw + off)
        local px, pz = M.dir_from_yaw(a)
        ctx.spawn_pillar(ax + px * 430, ay, az + pz * 430, 0.72, 0.88, a, nil, Objects.MAT_STONE)
    end
    ctx.queue_prop(ax + rx * 310 + fx * 180, ay, az + rz * 310 + fz * 180, "flame_blue", yaw)
    ctx.queue_prop(ax - rx * 310 + fx * 180, ay, az - rz * 310 + fz * 180, "flame_blue", yaw)
end

function M.spawn_grand_altar(ctx, geoRng, anchorX, anchorY, anchorZ, yaw, opts)
    opts = opts or {}
    local fx, fz, rx, rz, _, rightYaw = M.basis_from_yaw(yaw)
    local mode = geoRng:pick({ "sky_spire_gauntlet", "far_cliff_promontory", "mountain_vanish_shrine", "suspended_acrobatics" })
    local starX, starY, starZ, label

    if mode == "mountain_vanish_shrine" then
        -- Altar escondido dentro de un santuario elevado de montana tras reja/cristal Vanish Cap
        local dist  = geoRng:range(1550, 2150)
        local elev  = geoRng:range(680, 1080)
        local ax    = clamp_arena(anchorX - fx * dist, 950)
        local az    = clamp_arena(anchorZ - fz * dist, 950)
        local ay    = anchorY + elev
        local fYaw  = wrap_s16(atan2s(anchorZ - az, anchorX - ax))
        local afx, afz, arx, arz, _, aRight = M.basis_from_yaw(fYaw)

        -- Camino escalable hasta el frente de la camara sellada
        local midX, midY, midZ = (anchorX + ax) * 0.5, anchorY + elev * 0.50, (anchorZ + az) * 0.5
        ctx.spawn_octa(midX, midY, midZ, 1.45, 3.0, fYaw, nil, Objects.MAT_STONE)
        M.connect_ramp(ctx, anchorX - fx * 900, anchorY, anchorZ - fz * 900, midX, midY, midZ, 420, { allowSteep = true })
        M.connect_ramp(ctx, midX, midY, midZ, ax + afx * 520, ay, az + afz * 520, 420, { allowSteep = true })

        -- Protuberancia montanosa con camara sellada tras reja gigante (requiere Vanish Cap)
        if ctx.spawn_mountain_cave then
            ctx.spawn_mountain_cave(ax, ay, az, 1.35, 1.25, 1.35, fYaw, 1)
        else
            ctx.spawn_block(ax, ay, az, 2.2, 3.0, 2.2, fYaw, nil, Objects.MAT_STONE)
        end
        spawn_non_sync_object(Objects.id_bhvInfVanishCage, Objects.E_MODEL_INF_CAGE, ax + afx * 465, ay, az + afz * 465, function(o)
            o.oFaceAngleYaw = fYaw
            o.oMoveAngleYaw = fYaw
            o.oAnimState    = geoRng:chance(0.5) and Objects.CAGE_BARS or Objects.CAGE_GLASS
            obj_scale_xyz(o, 1.95, 1.25, 1.0)
            Objects.configure_surface_obj(o, "cage", Objects.SURF_DEFAULT, o.oAnimState, 490, 35, "cage")
        end)

        -- Garantiza caja de Vanish Cap auxiliar alejada para que el Altar sea siempre completable
        if ctx.queue_aux_cap_box then
            local bx = clamp_arena(anchorX + rx * 1650 + fx * 950, 700)
            local bz = clamp_arena(anchorZ + rz * 1650 + fz * 950, 700)
            ctx.queue_aux_cap_box(bx, anchorY, bz, Objects.CAP_VANISH)
        end
        starX, starY, starZ, label = ax, ay + 205, az, "Altar Sellado de la Montana"

    elseif mode == "far_cliff_promontory" then
        -- Promontorio remoto tras abismo: viga giratoria + pilares aereos + puente roto
        local side = geoRng:chance(0.5) and 1 or -1
        local dirYaw = wrap_s16(yaw + 0x8000 + side * geoRng:int(0x1200, 0x2800))
        local dx, dz = M.dir_from_yaw(dirYaw)
        local p1X, p1Y, p1Z = clamp_arena(anchorX + dx * 1550, 900), anchorY + 340, clamp_arena(anchorZ + dz * 1550, 900)
        local p2X, p2Y, p2Z = clamp_arena(anchorX + dx * 2550, 900), anchorY + 780, clamp_arena(anchorZ + dz * 2550, 900)
        local ax, ay, az    = clamp_arena(anchorX + dx * 3450, 850), anchorY + 1150, clamp_arena(anchorZ + dz * 3450, 850)

        ctx.spawn_octa(p1X, p1Y, p1Z, 1.45, 2.8, dirYaw, nil, Objects.MAT_STONE)
        M.build_clean_bridge(ctx, geoRng, { x = anchorX, y = anchorY, z = anchorZ, radius = 1150 }, { x = p1X, y = p1Y, z = p1Z, radius = 380 }, 2, false)
        ctx.spawn_pillar(p2X, p2Y - 580, p2Z, 1.35, 1.0, dirYaw, nil, Objects.MAT_STONE)
        M.build_clean_bridge(ctx, geoRng, { x = p1X, y = p1Y, z = p1Z, radius = 380 }, { x = p2X, y = p2Y, z = p2Z, radius = 240 }, 3, false)
        M.build_clean_bridge(ctx, geoRng, { x = p2X, y = p2Y, z = p2Z, radius = 240 }, { x = ax, y = ay, z = az, radius = 560 }, 4, false)

        build_altar_monument(ctx, ax, ay, az, wrap_s16(dirYaw + 0x8000))
        starX, starY, starZ, label = ax, ay + 255, az, "Altar del Promontorio"

    elseif mode == "suspended_acrobatics" then
        -- Ascenso acrobatico vertical (+1,450..1,850u) con elevador, plataforma giratoria y pozo de wall-kick
        local startX = clamp_arena(anchorX - fx * 1280, 950)
        local startZ = clamp_arena(anchorZ - fz * 1280, 950)
        local y1, y2 = anchorY + 420, anchorY + 860
        ctx.spawn_mover(startX, anchorY + 210, startZ, 1.30, 1.30, 0, 1, 0, 210, 0.042, 0)
        local p1X, p1Z = clamp_arena(startX + rx * 680, 900), clamp_arena(startZ + rz * 680, 900)
        ctx.spawn_octa(p1X, y1, p1Z, 1.40, 2.4, yaw, nil, Objects.MAT_STONE)
        ctx.spawn_mover(p1X - rx * 480, y1 + 220, p1Z - rz * 480, 1.25, 1.25, 0, 1, 0, 220, 0.045, 1.6)
        local shX, shZ = clamp_arena(startX - fx * 420, 900), clamp_arena(startZ - fz * 420, 900)
        ctx.spawn_block(shX, y2, shZ, 1.45, 2.4, 1.45, yaw, nil, Objects.MAT_STONE)
        local topY, ax, az = M.spawn_stone_wallkick_shaft(ctx, shX, y2, shZ, wrap_s16(yaw + 0x8000), 1.95, 385)
        build_altar_monument(ctx, ax, topY, az, yaw)
        starX, starY, starZ, label = ax, topY + 255, az, "Altar de los Cielos"

    else
        -- Espira Celeste (+1,300..1,750u) con pilares escalonados y puente estrecho al santuario
        local baseX = clamp_arena(anchorX - fx * 1350, 950)
        local baseZ = clamp_arena(anchorZ - fz * 1350, 950)
        local prevX, prevY, prevZ = baseX, anchorY, baseZ
        local stepYaw = wrap_s16(yaw + 0x8000)
        for i = 1, 4 do
            local ang = wrap_s16(stepYaw + (i - 1) * 0x3200)
            local px, pz = M.dir_from_yaw(ang)
            local nx = clamp_arena(baseX + px * 680, 850)
            local nz = clamp_arena(baseZ + pz * 680, 850)
            local ny = anchorY + i * 340
            ctx.spawn_pillar(nx, ny - 580, nz, 1.25, 1.0, ang, nil, Objects.MAT_STONE)
            if i == 1 then
                M.connect_ramp(ctx, prevX, prevY, prevZ, nx, ny, nz, 380, { allowSteep = true })
            else
                ctx.add_main_coin_line(prevX, prevY + 45, prevZ, nx, ny + 45, nz, 3, 90)
            end
            prevX, prevY, prevZ = nx, ny, nz
        end
        local ax, ay, az = clamp_arena(baseX - fx * 720, 850), prevY + 220, clamp_arena(baseZ - fz * 720, 850)
        M.connect_ramp(ctx, prevX, prevY, prevZ, ax + fx * 520, ay, az + fz * 520, 380, { allowSteep = true })
        build_altar_monument(ctx, ax, ay, az, yaw)
        starX, starY, starZ, label = ax, ay + 255, az, "Altar de la Espira"
    end

    ctx.register_star_spot(1, starX, starY, starZ, label)
    return { x = starX, y = starY, z = starZ, label = label, mode = mode }
end

-- ============================================================
-- PASAJE TEMATICO PARA SEMILLAS ENLAZADAS (B3313 STYLE)
-- ============================================================
function M.spawn_linked_seed_passage(ctx, x, y, z, yaw, style, opts)
    opts = opts or {}
    local fx, fz, rx, rz = M.basis_from_yaw(yaw)
    local isSealed = (opts.sealed == true)
    local mat      = opts.material or Objects.MAT_STONE
    local caveMat  = (mat == Objects.MAT_ICE) and 2 or ((mat == Objects.MAT_SAND) and 3 or 0)

    if style == "cave_tunnel" then
        if ctx.spawn_mountain_cave then
            ctx.spawn_mountain_cave(x, y, z, 1.05, 1.05, 1.05, yaw, caveMat)
        else
            ctx.spawn_block(x, y, z, 1.8, 2.2, 1.8, yaw, nil, mat)
        end
        if isSealed then
            -- Pasaje derrumbado/sellado en este Host_ID
            ctx.spawn_wall(x + fx * 340, y, z + fz * 340, 1.45, 0.96, 1.1, yaw, nil, mat)
        else
            ctx.spawn_block(x - fx * 360, y + 250, z - fz * 360, 1.35, 4.6, 0.20, yaw, nil, Objects.MAT_VOID)
        end
    elseif style == "sky_gate" then
        ctx.spawn_octa(x, y, z, 1.85, 2.4, yaw, nil, Objects.MAT_STONE)
        ctx.spawn_pillar(x + rx * 280, y, z + rz * 280, 0.72, 0.92, yaw, nil, Objects.MAT_STONE)
        ctx.spawn_pillar(x - rx * 280, y, z - rz * 280, 0.72, 0.92, yaw, nil, Objects.MAT_STONE)
        ctx.spawn_block(x, y + 540, z, 1.55, 0.85, 0.65, yaw, nil, Objects.MAT_STONE)
        if not isSealed then
            ctx.spawn_block(x - fx * 60, y + 260, z - fz * 60, 0.95, 4.4, 0.16, yaw, nil, Objects.MAT_VOID)
        else
            ctx.spawn_wall(x, y, z, 1.10, 1.0, 0.8, yaw, nil, Objects.MAT_STONE)
        end
    else
        -- stone_arch / submerged_grotto
        ctx.spawn_pillar(x + rx * 310, y - 10, z + rz * 310, 0.82, 0.96, yaw, nil, mat)
        ctx.spawn_pillar(x - rx * 310, y - 10, z - rz * 310, 0.82, 0.96, yaw, nil, mat)
        ctx.spawn_block(x, y + 560, z, 1.75, 0.95, 0.75, yaw, nil, mat)
        if isSealed then
            ctx.spawn_wall(x, y, z, 1.20, 1.05, 0.95, yaw, nil, mat)
        else
            ctx.spawn_block(x - fx * 90, y + 275, z - fz * 90, 1.15, 4.8, 0.18, yaw, nil, Objects.MAT_VOID)
        end
    end

    if not isSealed and ctx.register_linked_portal_obj then
        ctx.register_linked_portal_obj(x + fx * 110, y + 110, z + fz * 110, yaw, opts.targetSeed, opts.label)
    end
end

-- ============================================================
-- HITOS FINALES VARIADOS (SANTUARIO, RUINA, CIUDADELA, MONTANA, BASTION)
-- ============================================================
function M.spawn_column_sanctuary(ctx, geoRng, cx, cy, cz, yaw, baseRadius, baseThick)
    local fx, fz, rx, rz = M.basis_from_yaw(yaw)
    local rad   = math.max(baseRadius or 720, 720)
    local tierY = cy + 360
    local topY  = cy + 820

    ctx.spawn_octa(cx, cy, cz, rad / 260.0, baseThick or 6.0, yaw, nil, Objects.MAT_STONE)
    ctx.spawn_octa(cx, tierY, cz, 1.85, 3.8, yaw, nil, Objects.MAT_STONE)
    M.connect_ramp(ctx, cx + fx * 480 + rx * 420, cy, cz + fz * 480 + rz * 420, cx + rx * 420, tierY, cz + rz * 420, 400)

    local lastX, lastZ = cx, cz
    for i = 0, 4 do
        local ang = wrap_s16(yaw + i * 0x2600)
        local ax, az = M.dir_from_yaw(ang)
        local pSy = 0.65 + i * 0.17
        local px, pz = cx + ax * 560, cz + az * 560
        ctx.spawn_pillar(px, cy, pz, 0.92, pSy, ang, nil, Objects.MAT_STONE)
        lastX, lastZ = px, pz
        if i == 2 then ctx.register_red_coin_hint(px, cy + 600 * pSy + 100, pz, "Columna del Santuario", 9) end
    end

    ctx.spawn_octa(cx, topY, cz, 1.25, 3.4, yaw, nil, Objects.MAT_STONE)
    ctx.add_main_coin_line(lastX, cy + 680, lastZ, cx, topY + 35, cz, 3, 70)
    ctx.queue_enemy(cx - fx * 320, tierY, cz - fz * 320, 1.4, "ground")
    ctx.register_star_spot(1, cx, topY + 205, cz, "Santuario de Columnas")
end

function M.spawn_suspended_ruin(ctx, geoRng, cx, cy, cz, yaw, baseRadius, baseThick)
    local fx, fz, rx, rz = M.basis_from_yaw(yaw)
    local rad = math.max(baseRadius or 680, 680)
    ctx.spawn_block(cx, cy, cz, (rad * 1.9) / 500.0, baseThick or 6.0, (rad * 1.9) / 500.0, yaw, nil, Objects.MAT_STONE)

    local yL, yR, yT = cy + 320, cy + 660, cy + 980
    local lX, lZ = cx - rx * 560, cz - rz * 560
    local rX, rZ = cx + rx * 560, cz + rz * 560
    local tX, tZ = cx - fx * 280, cz - fz * 280

    ctx.spawn_block(lX, yL, lZ, 1.28, 2.8, 1.28, yaw, nil, Objects.MAT_STONE)
    M.connect_ramp(ctx, cx - rx * 480 + fx * 420, cy, cz - rz * 480 + fz * 420, lX + fx * 240, yL, lZ + fz * 240, 400)
    ctx.spawn_mover(cx, cy + 490, cz, 1.15, 1.15, 0, 1, 0, 180, 0.040, geoRng:range(0, 6.28))
    ctx.spawn_octa(rX, yR, rZ, 1.40, 2.8, yaw, nil, Objects.MAT_STONE)
    ctx.register_secret_hint(rX, yR + 120, rZ, "Balcon de la Ruina", 9)

    ctx.spawn_octa(tX, yT, tZ, 1.45, 2.6, yaw, nil, Objects.MAT_STONE)
    M.connect_ramp(ctx, rX - rx * 200, yR, rZ - rz * 200, tX + rx * 220, yT, tZ + rz * 220, 400, { allowSteep = true })
    ctx.queue_enemy(cx + fx * 280, cy, cz + fz * 280, 1.4, "ground")
    ctx.register_star_spot(1, tX, yT + 205, tZ, "Ruina Suspendida")
end

function M.spawn_star_citadel(ctx, geoRng, cx, cy, cz, gYaw, baseRadius, baseThick, opts)
    opts = opts or {}
    local gx, gz, rx, rz = M.basis_from_yaw(gYaw)
    local effRad = opts.compact and math.max(baseRadius or 640, 640) or math.max(baseRadius or 780, 780)

    if geoRng:chance(0.55) then
        ctx.spawn_octa(cx, cy, cz, effRad / 260.0, baseThick, gYaw)
    else
        local s = (effRad * 2.0) / 500.0
        ctx.spawn_block(cx, cy, cz, s, baseThick, s, gYaw)
    end

    local spireY = cy + 1040
    ctx.spawn_block(cx, spireY, cz, 1.30, 11.8, 1.30, gYaw)
    local t1X, t1Y, t1Z = cx + gx * 620, cy + 240, cz + gz * 620
    ctx.spawn_block(t1X, t1Y, t1Z, 1.20, 2.8, 1.20, gYaw)
    M.connect_ramp(ctx, cx + gx * 520 - rx * 520, cy, cz + gz * 520 - rz * 520, t1X - rx * 260, t1Y, t1Z - rz * 260, 420)

    local elYaw = wrap_s16(gYaw - 0x2000)
    local ex, ez = M.dir_from_yaw(elYaw)
    ctx.spawn_mover(cx + ex * 780, cy + 430, cz + ez * 780, 1.15, 1.15, 0, 1, 0, 195, 0.042, 0)

    local t2Yaw = wrap_s16(gYaw - 0x4500)
    local t2x, t2z = M.dir_from_yaw(t2Yaw)
    ctx.spawn_octa(cx + t2x * 720, cy + 620, cz + t2z * 720, 1.22, 2.5, t2Yaw)
    ctx.register_red_coin_hint(cx + t2x * 720, cy + 725, cz + t2z * 720, "Torre Media", 9)

    local t3Yaw = wrap_s16(gYaw + 0x8000)
    local t3x, t3z = M.dir_from_yaw(t3Yaw)
    ctx.spawn_octa(cx + t3x * 680, cy + 860, cz + t3z * 680, 1.20, 2.4, t3Yaw)
    ctx.register_secret_hint(cx + t3x * 680, cy + 980, cz + t3z * 680, "Cornisa de la Torre", 9)

    ctx.queue_enemy(cx - gx * 460, cy, cz - gz * 460, 1.4, "ground")
    ctx.register_star_spot(1, cx, spireY + 205, cz, "Ciudadela")
end

-- Selector de Hito Final variado (Bastion Monumental + Altar Dificil, Montana Gigante, Santuario, Ruina o Ciudadela)
function M.spawn_landmark_finale(ctx, geoRng, cx, cy, cz, yaw, baseRadius, baseThick, opts)
    opts = opts or {}
    local hints = ctx.macroHints or {}

    if hints.wantBoss and (not ctx.bossArenaPlaced) and opts.allowBoss ~= false then
        ctx.bossArenaPlaced = true
        local arena = M.spawn_boss_bastion(ctx, geoRng, cx, cy, cz, yaw, {
            allowMountainSummit = (opts.allowWaterfall ~= false),
            bossKind            = hints.bossKind,
        })
        -- Altar monumental y dinamico (lejos o muy alto con parkour real / Vanish Cap)
        M.spawn_grand_altar(ctx, geoRng, arena.x, arena.y, arena.z, yaw, opts)
        return "boss_bastion"
    end

    local pool = { "citadel", "sanctuary", "ruin" }
    if opts.allowWaterfall ~= false then table.insert(pool, "mountain") end
    if opts.allowPeak ~= false then table.insert(pool, "peak") end

    local pick
    if hints.wantWingCap and opts.allowWaterfall ~= false and geoRng:chance(0.55) then
        pick = "mountain"
    elseif hints.wantWingCap and opts.allowPeak ~= false and geoRng:chance(0.45) then
        pick = "peak"
    else
        pick = geoRng:pick(pool)
    end

    if pick == "sanctuary" then
        M.spawn_column_sanctuary(ctx, geoRng, cx, cy, cz, yaw, baseRadius, baseThick)
    elseif pick == "ruin" then
        M.spawn_suspended_ruin(ctx, geoRng, cx, cy, cz, yaw, baseRadius, baseThick)
    elseif pick == "mountain" then
        local mMode = (opts.grounded == false) and "ttm" or "bob"
        local mtn = M.spawn_procedural_mountain(ctx, geoRng, cx, cy, cz, yaw, { paradigm = mMode })
        ctx.register_star_spot(1, mtn.starX or mtn.summitX, mtn.starY or (mtn.summitY + 215), mtn.starZ or mtn.summitZ, "Cima de la Montana")
    elseif pick == "peak" then
        local pk = M.spawn_glide_peak(ctx, cx, cy, cz, yaw, { height = 1280 })
        ctx.register_star_spot(1, pk.x, pk.y + 215, pk.z, "Cumbre del Viento")
    else
        M.spawn_star_citadel(ctx, geoRng, cx, cy, cz, yaw, baseRadius, baseThick, opts)
    end
    return pick
end

return M
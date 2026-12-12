-- world/topologies.lua
-- Los 7 algoritmos espaciales 3D - Fix 1.7:
-- Planicies abiertas con pendientes compactas inf_edge_slope + esquinas selladas inf_edge_corner,
-- reserva dinamica adaptada a montanas v3 (5 perfiles poligonales y escala de jefe),
-- arquetipo Isla-Montana THI en cuenca y hemisferios disjuntos en cielos.

local PRNGMod   = ER.PRNG
local Setpieces = ER.Setpieces
local Objects   = ER.Objects
local Mountains = ER.Mountains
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

local function dist2d(ax, az, bx, bz)
    local dx, dz = bx - ax, bz - az
    return math.sqrt(dx * dx + dz * dz)
end

local function pick_size_class(ctx, geoRng)
    local tier  = ctx.scaleTier or 1
    local hints = ctx.macroHints or {}
    local chosen

    if hints.wantWingCap then
        chosen = geoRng:chance(0.58) and "colosal" or "extensa"
    elseif tier == 1 then
        local r = geoRng:int(1, 100)
        if r <= 30 then chosen = "compacta"
        elseif r <= 66 then chosen = "estandar"
        elseif r <= 90 then chosen = "extensa"
        else chosen = "colosal" end
    elseif tier == 2 then
        local r = geoRng:int(1, 100)
        if r <= 12 then chosen = "compacta"
        elseif r <= 44 then chosen = "estandar"
        elseif r <= 78 then chosen = "extensa"
        else chosen = "colosal" end
    else
        local r = geoRng:int(1, 100)
        if r <= 16 then chosen = "estandar"
        elseif r <= 54 then chosen = "extensa"
        else chosen = "colosal" end
    end

    ctx.sizeClass = chosen
    return chosen
end

local function offer_link_anchor(ctx, x, y, z, yaw, style, label)
    if ctx.register_link_anchor then
        ctx.register_link_anchor(x, y, z, wrap_s16(yaw or 0), style, label)
    end
end

-- Bordes compactos descendentes (Z=0..380) + esquinas exteriores de 90 grados selladas con inf_edge_corner
local function build_contour_edge_slopes(ctx, tiles, tkey, cellSize, baseYaw, skipEdgeFn, opts)
    opts = opts or {}
    local fx, fz, rx, rz, leftYaw, rightYaw = Setpieces.basis_from_yaw(baseYaw)
    local backYaw = wrap_s16(baseYaw + 0x8000)
    local half = cellSize * 0.5
    local sx   = (cellSize / 2000.0) * 1.004 -- Ancho exacto al tile (+4u anti-grieta, sin invadir esquinas)
    local sy   = opts.sy or 1.0

    local dirs = {
        { dgx =  0, dgz =  1, ux =  fx, uz =  fz, yaw = baseYaw  },
        { dgx =  0, dgz = -1, ux = -fx, uz = -fz, yaw = backYaw  },
        { dgx =  1, dgz =  0, ux =  rx, uz =  rz, yaw = rightYaw },
        { dgx = -1, dgz =  0, ux = -rx, uz = -rz, yaw = leftYaw  },
    }

    -- 4 esquinas convexas exteriores del tile empatadas con inf_edge_slope (+X/+Z local del actor)
    local corners = {
        { csx =  1, csz =  1, yaw = baseYaw  }, -- Frente-Derecha (+rx, +fx)
        { csx =  1, csz = -1, yaw = rightYaw }, -- Atras-Derecha  (+rx, -fx)
        { csx = -1, csz = -1, yaw = backYaw  }, -- Atras-Izquierda (-rx, -fx)
        { csx = -1, csz =  1, yaw = leftYaw  }, -- Frente-Izquierda (-rx, +fx)
    }

    local function is_open_edge(gx, gz, ngx, ngz)
        if tiles[tkey(ngx, ngz)] then return false end
        if skipEdgeFn and skipEdgeFn(gx, gz, ngx, ngz) then return false end
        return true
    end

    for _, t in pairs(tiles) do
        -- 1) Lados rectos (inf_edge_slope con Z=0 justo en la arista del tile)
        for _, d in ipairs(dirs) do
            local ngx, ngz = t.gx + d.dgx, t.gz + d.dgz
            if is_open_edge(t.gx, t.gz, ngx, ngz) then
                local cx = t.x + d.ux * half
                local cz = t.z + d.uz * half
                if Setpieces.in_arena_bounds(cx, cz, 390) and ctx.spawn_edge_slope then
                    ctx.spawn_edge_slope(cx, t.y, cz, sx, sy, 1.0, d.yaw, opts.surface, opts.material)
                end
            end
        end

        -- 2) Esquinas convexas de 90 grados (cuando ambos bordes adyacentes y la diagonal estan vacios)
        if ctx.spawn_edge_corner then
            for _, c in ipairs(corners) do
                local exOpen = is_open_edge(t.gx, t.gz, t.gx + c.csx, t.gz)
                local ezOpen = is_open_edge(t.gx, t.gz, t.gx, t.gz + c.csz)
                local diagEmpty = (not tiles[tkey(t.gx + c.csx, t.gz + c.csz)])
                    and (not (skipEdgeFn and skipEdgeFn(t.gx, t.gz, t.gx + c.csx, t.gz + c.csz)))
                if exOpen and ezOpen and diagEmpty then
                    local kx = t.x + rx * (c.csx * half) + fx * (c.csz * half)
                    local kz = t.z + rz * (c.csx * half) + fz * (c.csz * half)
                    if Setpieces.in_arena_bounds(kx, kz, 390) then
                        ctx.spawn_edge_corner(kx, t.y, kz, 1.0, sy, 1.0, c.yaw, opts.surface, opts.material)
                    end
                end
            end
        end
    end
end

-- Helper para Modo 1 de mundos aereos (La Montana v3 ES el nivel entero: TTM o CCM)
local function build_standalone_aerial_mountain(ctx, geoRng, paradigm, mat)
    local hints     = ctx.macroHints or {}
    local frontYaw  = geoRng:int(-32768, 32767)
    local baseY     = -1650
    local bossTop   = (paradigm == "ttm") and (hints.wantBoss == true) and (not ctx.bossArenaPlaced)

    local mtn = Mountains.build_mountain(ctx, geoRng, 0, baseY, 0, frontYaw, {
        paradigm        = paradigm,
        shape           = hints.mtnShape,
        material        = mat,
        forBossSummit   = bossTop,
        forceFlatSummit = bossTop,
    })

    if paradigm == "ttm" then
        if bossTop then
            ctx.bossArenaPlaced = true
            local bYaw = wrap_s16(frontYaw + 0x8000)
            local arena = Setpieces.spawn_boss_bastion(ctx, geoRng, mtn.summitX, mtn.summitY + 14, mtn.summitZ, bYaw, {
                allowMountainSummit = false, bossKind = hints.bossKind, label = "Cumbre del Soberano",
            })
            Setpieces.spawn_grand_altar(ctx, geoRng, arena.x, arena.y, arena.z, bYaw)
        else
            ctx.register_star_spot(1, mtn.starX or mtn.summitX, mtn.starY or (mtn.summitY + 225), mtn.starZ or mtn.summitZ, "Cima de la Gran Montana")
        end
    else
        if hints.wantBoss and (not ctx.bossArenaPlaced) then
            ctx.bossArenaPlaced = true
            local outYaw = wrap_s16(atan2s(mtn.entryZ - mtn.baseZ, mtn.entryX - mtn.baseX))
            local ofx, ofz = Setpieces.dir_from_yaw(outYaw)
            local bx = clamp_val(mtn.entryX + ofx * 2900, -5600, 5600)
            local bz = clamp_val(mtn.entryZ + ofz * 2900, -5600, 5600)
            local bYaw = wrap_s16(outYaw + 0x8000)
            Setpieces.connect_bridge(ctx, mtn.entryX + ofx * 580, baseY, mtn.entryZ + ofz * 580, bx - ofx * 1260, baseY, bz - ofz * 1260, 520)
            Setpieces.spawn_boss_bastion(ctx, geoRng, bx, baseY + 12, bz, bYaw, {
                allowMountainSummit = false, bossKind = hints.bossKind, label = "Bastion del Valle",
            })
        end
    end

    -- Enlace tematico en una repisa exterior despejada conectada a la plaza base
    local linkYaw = wrap_s16(frontYaw + 0x4000)
    local lxD, lzD = Setpieces.dir_from_yaw(linkYaw)
    local lpX, lpZ = mtn.entryX + lxD * 1450, mtn.entryZ + lzD * 1450
    if Setpieces.in_arena_bounds(lpX, lpZ, 700) and ctx.is_space_clear(lpX, baseY, lpZ, 520, -280, 360) then
        ctx.spawn_octa(lpX, baseY, lpZ, 1.95, 3.0, linkYaw, nil, Objects.MAT_STONE)
        Setpieces.connect_bridge(ctx, mtn.entryX + lxD * 520, baseY, mtn.entryZ + lzD * 520, lpX - lxD * 440, baseY, lpZ - lzD * 440, 420)
        offer_link_anchor(ctx, lpX, baseY, lpZ, wrap_s16(linkYaw + 0x8000), "sky_gate", "Portal de la Montana")
    end
end

-- ============================================================
-- 1) PRADERA / TERRENO ABIERTO (Pendientes compactas + Esquinas selladas + Montana v3)
-- ============================================================
M.REGISTRY.terreno = function(ctx, geoRng)
    local hints     = ctx.macroHints or {}
    local sizeClass = pick_size_class(ctx, geoRng)
    local baseYaw   = geoRng:pick(CARDINAL_YAWS)
    local fx, fz, rx, rz = Setpieces.basis_from_yaw(baseYaw)
    local flip      = geoRng:chance(0.5) and 1 or -1

    if hints.mtnOverride == "ttm" or hints.mtnOverride == "ccm" then
        build_standalone_aerial_mountain(ctx, geoRng, hints.mtnOverride, Objects.MAT_GRASS)
        return
    end

    local cellBySize = { compacta = 2200, estandar = 2420, extensa = 2620, colosal = 2760 }
    local CELL      = cellBySize[sizeClass] or 2420
    local HALF      = CELL * 0.5
    local tileScale = CELL / 2000.0

    local function tile_world(gx, gz)
        return fx * (gz * CELL) + rx * (gx * CELL), fz * (gz * CELL) + rz * (gx * CELL)
    end
    local function tkey(gx, gz) return tostring(gx) .. "," .. tostring(gz) end

    local shapes = { "canyon_valley", "crescent_ridge", "l_plateaus", "highland_basin", "stepped_peaks" }
    local shape  = geoRng:pick(shapes)

    local activeMask = {}
    local function mark_cell(gx, gz, y, tag, flat)
        if math.abs(gx) > 2 or math.abs(gz) > 2 then return end
        local wx, wz = tile_world(gx, gz)
        if not Setpieces.in_arena_bounds(wx, wz, HALF + 240) then return end
        activeMask[tkey(gx, gz)] = { gx = gx, gz = gz, y = y, tag = tag or "llano", flat = flat or false }
    end

    local elevAmp = geoRng:range(1.0, 1.38)
    local function scY(v) return clamp_val(math.floor(v * elevAmp), -780, 1450) end

    if shape == "canyon_valley" then
        local gzMin = (sizeClass == "compacta") and -1 or -2
        for gz = gzMin, 2 do
            mark_cell(0, gz, (gz == 0) and 0 or ((gz == gzMin) and 0 or scY(-480)), (gz == 0) and "cruce" or "cauce", gz == 0 or gz == gzMin)
            mark_cell(flip, gz, scY(gz >= 1 and 720 or 380), "risco_este", false)
            if gz >= -1 then
                mark_cell(-flip, gz, scY(gz == 2 and 980 or (gz == 1 and 520 or 260)), "risco_oeste", false)
            end
            if sizeClass == "colosal" and gz >= 0 and gz <= 1 then
                mark_cell(flip * 2, gz, scY(1080), "cordillera", false)
            end
        end
    elseif shape == "crescent_ridge" then
        local pts = {
            { 0, -2, 0, "entrada", true }, { -flip, -2, scY(220), "pradera", false },
            { -flip * 2, -1, scY(480), "ladera", false }, { -flip, -1, 0, "valle", false },
            { 0, 0, 0, "cruce", true }, { -flip * 2, 0, scY(760), "meseta", false },
            { -flip * 2, 1, scY(1050), "risco", false }, { -flip, 1, scY(460), "terraza", false },
            { 0, 1, scY(-420), "cuenca", false }, { flip, 1, scY(320), "borde", false },
            { -flip, 2, scY(1180), "cumbre", false }, { 0, 2, scY(780), "paso_alto", false },
            { flip, 2, scY(520), "mirador", false },
        }
        for _, p in ipairs(pts) do mark_cell(p[1], p[2], p[3], p[4], p[5]) end
    elseif shape == "l_plateaus" then
        local gzMin = (sizeClass == "compacta") and -1 or -2
        for gz = gzMin, 2 do
            mark_cell(0, gz, (gz <= 0) and 0 or scY(gz == 1 and 440 or 920), (gz == gzMin) and "entrada" or "eje", gz == 0 or gz == gzMin)
            mark_cell(-flip, gz, (gz <= 0) and scY(-380) or scY(gz == 1 and 560 or 1120), "ala_alta", false)
        end
        for gx = 1, (sizeClass == "compacta" and 1 or 2) do
            mark_cell(flip * gx, 1, scY(420 + gx * 260), "brazo_este", false)
            mark_cell(flip * gx, 2, scY(680 + gx * 280), "meseta_este", false)
        end
    elseif shape == "stepped_peaks" then
        for gz = -2, 2 do
            local baseStep = (gz <= -1) and 0 or scY(gz * 480)
            local xSpan = (sizeClass == "compacta") and 1 or ((gz == 0 or gz == 1) and 2 or 1)
            for gx = -xSpan, xSpan do
                if not (sizeClass == "estandar" and math.abs(gx) == 2 and gz == 1) then
                    local sideVar = (gx == flip * 2) and scY(320) or ((gx == -flip * 2) and scY(-340) or 0)
                    local y = (gx == 0 and gz == 0) and 0 or clamp_val(baseStep + sideVar, -620, 1400)
                    mark_cell(gx, gz, y, (gz >= 2) and "cordillera" or "terraza", (gx == 0 and gz == 0) or (gx == 0 and gz == -2))
                end
            end
        end
    else
        local lim = (sizeClass == "compacta") and 1 or 2
        for gz = -lim, lim do
            for gx = -lim, lim do
                local cutCorner = (lim == 2) and ((gx == flip * 2 and gz == -2) or (gx == -flip * 2 and gz == -2))
                if not cutCorner then
                    local y = 0
                    if gx == 0 and gz == 0 then y = 0
                    elseif math.abs(gx) == lim then y = scY(560 + math.max(0, gz) * 280)
                    elseif gz == lim then y = scY(840)
                    elseif gz == 1 and gx == -flip then y = scY(-520)
                    elseif gz == 1 then y = scY(320) end
                    mark_cell(gx, gz, y, (y < -200) and "valle" or ((y > 600) and "risco" or "pradera"), (gx == 0 and gz == 0))
                end
            end
        end
    end

    -- Spawn periferico en extremo opuesto
    local spawnCell, bestSpawnScore = nil, -999999
    for _, c in pairs(activeMask) do
        if not (c.gx == 0 and c.gz == 0) then
            local score = (-c.gz * 1000) - math.abs(c.gx) * 180 - math.abs(c.y) * 0.4
            if score > bestSpawnScore then bestSpawnScore = score; spawnCell = c end
        end
    end
    spawnCell = spawnCell or activeMask[tkey(0, 0)]
    if spawnCell then
        spawnCell.flat = true
        if spawnCell.y < -150 then spawnCell.y = 0 end
    end

    -- Reserva exclusiva de cuadrantes (despeje dinamico: mayor si la montana corona con Jefe)
    local wantMountain = (hints.mtnOverride == "bob") or (hints.mtnShape ~= nil) or hints.wantWingCap
        or (sizeClass == "extensa") or (sizeClass == "colosal") or geoRng:chance(0.58)
    local mtnReservedCells = {}
    local mtnAnchor, bossAnchor, bossOnSummit = nil, nil, false

    if hints.wantBoss and wantMountain and geoRng:chance(0.55) then
        bossOnSummit = true
    end

    if wantMountain then
        local mGx, mGz = flip, 1
        local mx, mz = tile_world(mGx, mGz)
        local push = bossOnSummit and 0.62 or 0.72
        local limC = bossOnSummit and 3850 or 4400
        mx = clamp_val(mx + rx * (flip * HALF * push) + fx * (HALF * push), -limC, limC)
        mz = clamp_val(mz + rz * (flip * HALF * push) + fz * (HALF * push), -limC, limC)
        mtnAnchor = { x = mx, y = 0, z = mz, gx = mGx, gz = mGz }

        local clearDist = bossOnSummit and 3400 or 2850
        for k, c in pairs(activeMask) do
            if not (c.gx == 0 and c.gz == 0) and c ~= spawnCell then
                local wx, wz = tile_world(c.gx, c.gz)
                if dist2d(wx, wz, mx, mz) < clearDist then
                    mtnReservedCells[k] = true
                    activeMask[k] = nil
                end
            end
        end
    end

    if hints.wantBoss and (not bossOnSummit) then
        local bestC, bestD = nil, -1
        for _, c in pairs(activeMask) do
            if c ~= spawnCell and not (c.gx == 0 and c.gz == 0) then
                local wx, wz = tile_world(c.gx, c.gz)
                local dMtn = mtnAnchor and dist2d(wx, wz, mtnAnchor.x, mtnAnchor.z) or 6500
                local dSp  = spawnCell and dist2d(wx, wz, tile_world(spawnCell.gx, spawnCell.gz)) or 2200
                if dMtn >= 4600 and dSp >= 2200 and dMtn > bestD then
                    bestD = dMtn; bestC = c
                end
            end
        end
        if bestC then
            local bx, bz = tile_world(bestC.gx, bestC.gz)
            bossAnchor = { x = bx, y = bestC.y + 180, z = bz, cell = bestC }
            bestC.flat = true
        elseif wantMountain then
            bossOnSummit = true
        end
    end

    -- Spawnear tiles activos de la planicie
    local tiles, tileList = {}, {}
    for k, c in pairs(activeMask) do
        local wx, wz = tile_world(c.gx, c.gz)
        local isOrigin = (c.gx == 0 and c.gz == 0)
        local sy = geoRng:range(0.90, 1.80)
        if isOrigin or c.flat then
            local yUse = isOrigin and math.max(0, c.y) or c.y
            local thick = clamp_val(9.5 + (yUse / 100.0), 8.0, 20.0)
            ctx.spawn_block(wx, isOrigin and -2 or yUse, wz, CELL / 500.0, thick, CELL / 500.0, baseYaw)
            c.y = isOrigin and 0 or yUse
            sy = 0
        else
            ctx.spawn_terrain(wx, c.y, wz, tileScale, sy, tileScale, wrap_s16(baseYaw + geoRng:pick(CARDINAL_YAWS)))
        end
        local rec = {
            gx = c.gx, gz = c.gz, x = wx, y = c.y, z = wz,
            centerY = (sy > 0) and Setpieces.terrain_center_y(c.y, sy) or c.y,
            tag = c.tag, flat = c.flat,
        }
        tiles[k] = rec
        table.insert(tileList, rec)
    end

    local spRec = spawnCell and tiles[tkey(spawnCell.gx, spawnCell.gz)] or tiles[tkey(0, 0)]
    if spRec and ctx.set_spawn_pos then
        local lookX = mtnAnchor and mtnAnchor.x or 0
        local lookZ = mtnAnchor and mtnAnchor.z or 0
        ctx.set_spawn_pos(spRec.x, spRec.y, spRec.z, wrap_s16(atan2s(lookZ - spRec.z, lookX - spRec.x)))
    end

    -- Conectar desniveles adyacentes
    for _, a in ipairs(tileList) do
        for _, d in ipairs({ { 1, 0 }, { 0, 1 } }) do
            local b = tiles[tkey(a.gx + d[1], a.gz + d[2])]
            if b then
                local dy = math.abs(b.y - a.y)
                if dy >= 90 then
                    local lowT, highT = (a.y < b.y) and a or b, (a.y < b.y) and b or a
                    local dgx, dgz = highT.gx - lowT.gx, highT.gz - lowT.gz
                    local ux, uz = fx * dgz + rx * dgx, fz * dgz + rz * dgx
                    local edgeX, edgeZ = highT.x - ux * HALF, highT.z - uz * HALF
                    if dy <= 340 then
                        local run = clamp_val(dy * 2.2, 540, 880)
                        Setpieces.connect_hill(ctx, edgeX - ux * run, lowT.y, edgeZ - uz * run, edgeX, highT.y, edgeZ, 940)
                    elseif dy <= 660 then
                        local run = clamp_val(dy * 2.2, 920, 1520)
                        Mountains.connect_mtn_road(ctx, edgeX - ux * run, lowT.y, edgeZ - uz * run, edgeX, highT.y, edgeZ, 560)
                    else
                        local midY = math.floor((lowT.y + highT.y) * 0.5)
                        local px, pz = -uz, ux
                        local turnX, turnZ = edgeX - ux * 740 + px * 520, edgeZ - uz * 740 + pz * 520
                        ctx.spawn_octa(turnX, midY, turnZ, 1.90, 4.5, baseYaw, nil, Objects.MAT_STONE)
                        Mountains.connect_mtn_road(ctx, lowT.x + ux * 180, lowT.y, lowT.z + uz * 180, turnX, midY, turnZ, 540)
                        Mountains.connect_mtn_road(ctx, turnX, midY, turnZ, edgeX + ux * 90, highT.y, edgeZ + uz * 90, 540)
                    end
                    if lowT.gx == 0 or highT.gx == 0 then
                        ctx.add_main_coin_line(lowT.x, lowT.y + 45, lowT.z, highT.x, highT.y + 45, highT.z, 4, 40)
                    end
                end
            end
        end
    end

    if shape == "canyon_valley" then
        local wT, eT = tiles[tkey(-flip, 1)], tiles[tkey(flip, 1)]
        if wT and eT then
            local bY = math.min(wT.y, eT.y)
            Setpieces.connect_bridge(ctx, wT.x + rx * (flip * HALF), bY, wT.z + rz * (flip * HALF), eT.x - rx * (flip * HALF), bY, eT.z - rz * (flip * HALF), 540)
            ctx.register_red_coin_hint((wT.x + eT.x) * 0.5, bY + 130, (wT.z + eT.z) * 0.5, "Puente del Canon", 10)
        end
    end

    -- Construir Montana v3 en su cuadrante exclusivo
    local mtnResult = nil
    if mtnAnchor then
        local nearT, nearD = tiles[tkey(0, 0)], 999999
        for _, t in ipairs(tileList) do
            local d = dist2d(t.x, t.z, mtnAnchor.x, mtnAnchor.z)
            if d < nearD then nearD = d; nearT = t end
        end
        local mBaseY   = nearT and nearT.y or 0
        local frontYaw = wrap_s16(atan2s((nearT and nearT.z or 0) - mtnAnchor.z, (nearT and nearT.x or 0) - mtnAnchor.x))

        mtnResult = Mountains.build_mountain(ctx, geoRng, mtnAnchor.x, mBaseY, mtnAnchor.z, frontYaw, {
            paradigm        = "bob",
            shape           = hints.mtnShape,
            material        = Objects.MAT_GRASS,
            forBossSummit   = bossOnSummit,
            forceFlatSummit = bossOnSummit,
        })

        if nearT then
            Mountains.connect_mtn_road(ctx, nearT.x, nearT.y, nearT.z, mtnResult.entryX, mtnResult.entryY, mtnResult.entryZ, 580)
        end
    end

    -- Hito final y Bastion de Jefe
    if bossOnSummit and mtnResult then
        ctx.bossArenaPlaced = true
        local bYaw = wrap_s16(atan2s(spRec.z - mtnResult.summitZ, spRec.x - mtnResult.summitX))
        local arena = Setpieces.spawn_boss_bastion(ctx, geoRng, mtnResult.summitX, mtnResult.summitY + 14, mtnResult.summitZ, bYaw, {
            allowMountainSummit = false, bossKind = hints.bossKind, label = "Cumbre del Soberano",
        })
        Setpieces.spawn_grand_altar(ctx, geoRng, arena.x, arena.y, arena.z, bYaw)
    elseif bossAnchor then
        ctx.bossArenaPlaced = true
        local bYaw = wrap_s16(atan2s(spRec.z - bossAnchor.z, spRec.x - bossAnchor.x))
        local arena = Setpieces.spawn_boss_bastion(ctx, geoRng, bossAnchor.x, bossAnchor.y, bossAnchor.z, bYaw, {
            allowMountainSummit = false, bossKind = hints.bossKind,
        })
        Setpieces.spawn_grand_altar(ctx, geoRng, arena.x, arena.y, arena.z, bYaw)
        local bfx, bfz = Setpieces.dir_from_yaw(bYaw)
        Mountains.connect_mtn_road(ctx, bossAnchor.x + bfx * 1700, bossAnchor.cell.y, bossAnchor.z + bfz * 1700, bossAnchor.x + bfx * 1240, bossAnchor.y, bossAnchor.z + bfz * 1240, 560)
    elseif mtnResult then
        ctx.register_star_spot(1, mtnResult.starX or mtnResult.summitX, mtnResult.starY or (mtnResult.summitY + 225), mtnResult.starZ or mtnResult.summitZ, "Cima de la Montana")
    else
        local farT, farScore = tileList[1], -1
        for _, t in ipairs(tileList) do
            if t ~= spRec then
                local sc = dist2d(t.x, t.z, spRec.x, spRec.z) + t.y * 1.4
                if sc > farScore then farScore = sc; farT = t end
            end
        end
        if farT then
            Setpieces.spawn_landmark_finale(ctx, geoRng, farT.x, farT.y, farT.z, wrap_s16(atan2s(spRec.z - farT.z, spRec.x - farT.x)), 680, 9.5, {
                grounded = true, allowBoss = false, allowWaterfall = false, allowPeak = true,
            })
        end
    end

    -- POIs, arboles vanilla, enemigos y Semilla Enlazada
    local poiNames = {
        "Valle del Puente", "Colina del Viento", "Ruinas del Campo", "Pradera Baja",
        "Mirador del Risco", "Sendero del Sol", "Meseta del Sur", "Claro del Horizonte",
        "Terraza de Piedra", "Borde del Horizonte",
    }
    local pIdx, linkPlaced = 1, false
    for _, t in ipairs(tileList) do
        local isBossTile = bossAnchor and (bossAnchor.cell.gx == t.gx and bossAnchor.cell.gz == t.gz)
        if t ~= spRec and not isBossTile then
            if geoRng:chance(0.45) then ctx.queue_enemy(t.x, t.centerY, t.z, 1.5, "ground") end
            if geoRng:chance(0.46) then
                local propKind = (pIdx % 2 == 0) and "tree_bubbly" or "crate_small"
                ctx.queue_prop(t.x + rx * (flip * 480), t.y, t.z - fx * 380, propKind, baseYaw)
            end
            if not linkPlaced and dist2d(t.x, t.z, spRec.x, spRec.z) >= 2400 then
                linkPlaced = true
                offer_link_anchor(ctx, t.x, t.y, t.z, wrap_s16(atan2s(spRec.z - t.z, spRec.x - t.x)), "cave_tunnel", "Cueva hacia Otra Semilla")
            else
                local lbl = poiNames[((pIdx - 1) % #poiNames) + 1]
                pIdx = pIdx + 1
                ctx.register_poi(t.x, t.centerY + 210, t.z, lbl, (t.y >= 400 or t.y < -200) and 8 or 6)
                if pIdx % 2 == 0 then ctx.register_red_coin_hint(t.x + rx * 380, t.y + 110, t.z + rz * 380, lbl, 7)
                else ctx.register_secret_hint(t.x - rx * 420, t.y + 120, t.z - rz * 420, lbl, 7) end
            end
        end
    end

    -- Bordes compactos + esquinas exteriores selladas (cero huecos en esquinas)
    build_contour_edge_slopes(ctx, tiles, tkey, CELL, baseYaw, function(_, _, ngx, ngz)
        return mtnReservedCells[tkey(ngx, ngz)] == true
    end, { sy = 1.0 })
end

-- ============================================================
-- 2) FORTALEZA / CUADRICULA 3D
-- ============================================================
M.REGISTRY.fortaleza = function(ctx, geoRng)
    local hints     = ctx.macroHints or {}
    local sizeClass = pick_size_class(ctx, geoRng)
    local baseYaw   = geoRng:pick(CARDINAL_YAWS)
    local fx, fz, rx, rz = Setpieces.basis_from_yaw(baseYaw)
    local flip = geoRng:chance(0.5) and 1 or -1

    local cellBySize = { compacta = 1140, estandar = 1320, extensa = 1480, colosal = 1620 }
    local CELL   = cellBySize[sizeClass] or 1320
    local STEP_Y = geoRng:pick({ 240, 290, 340 })
    local HALF   = CELL * 0.5
    local S_FULL = CELL / 500.0

    local function grid_pos(gx, gz)
        return fx * (gz * CELL) + rx * (gx * CELL), fz * (gz * CELL) + rz * (gx * CELL)
    end
    local cells = {}
    local function ckey(gx, gz) return tostring(gx) .. "," .. tostring(gz) end

    local function place_cell(gx, gz, y, thick, sx, sz)
        local x, z = grid_pos(gx, gz)
        if not Setpieces.in_arena_bounds(x, z, 950) then return nil end
        ctx.spawn_block(x, y, z, sx or S_FULL, thick or 8.5, sz or S_FULL, baseYaw)
        local rec = { gx = gx, gz = gz, x = x, y = y, z = z }
        cells[ckey(gx, gz)] = rec
        return rec
    end

    local function ramp_between_cells(lowCell, highCell, width)
        if not lowCell or not highCell then return end
        local dgx, dgz = highCell.gx - lowCell.gx, highCell.gz - lowCell.gz
        local dx, dz = fx * dgz + rx * dgx, fz * dgz + rz * dgx
        local len = math.sqrt(dx * dx + dz * dz)
        if len < 0.1 then return end
        local ux, uz = dx / len, dz / len
        local edgeX, edgeZ = highCell.x - ux * HALF, highCell.z - uz * HALF
        local run = clamp_val((highCell.y - lowCell.y) * 2.05, 500, 860)
        Setpieces.connect_ramp(ctx, edgeX - ux * run, lowCell.y, edgeZ - uz * run, edgeX, highCell.y, edgeZ, width or 500)
    end

    Setpieces.connect_bridge(ctx, fx * 340, 0, fz * 340, fx * (CELL - HALF), 0, fz * (CELL - HALF), 480)
    Setpieces.connect_ramp(ctx, rx * (flip * 1250), -280, rz * (flip * 1250), rx * (flip * 350), 0, rz * (flip * 350), 480)
    ctx.add_main_coin_line(fx * 280, 35, fz * 280, fx * (CELL - 150), 35, fz * (CELL - 150), 3, 25)

    local layout = geoRng:int(1, 3)
    local bastionCell, towerCell, linkCell = nil, nil, nil

    if layout == 1 then
        local c01 = place_cell(0, 1, 0, 8.0)
        local cL1 = place_cell(-flip, 1, 0, 8.0)
        place_cell(flip, 1, 0, 8.0)
        local c02 = place_cell(0, 2, 0, 8.0)
        place_cell(-flip, 2, 0, 8.0)
        local cR2 = place_cell(flip, 2, 0, 8.0)
        ctx.queue_enemy(c02.x, 0, c02.z, 1.5, "ground")
        ctx.queue_prop(cL1.x - rx * (flip * 260), 0, cL1.z - rz * (flip * 260), "crate", baseYaw)

        local wL1 = place_cell(-flip * 2, 1, STEP_Y, 10.5)
        local wL2 = place_cell(-flip * 2, 2, STEP_Y, 10.5)
        local wL3 = place_cell(-flip * 2, 3, STEP_Y, 10.5)
        ramp_between_cells(cL1, wL1, 500)
        if wL2 then ctx.register_poi(wL2.x, STEP_Y + 210, wL2.z, "Muralla Oeste", 7) end
        if wL1 then ctx.register_red_coin_hint(wL1.x, STEP_Y + 105, wL1.z, "Almena Oeste", 8) end

        local wR1 = place_cell(flip * 2, 1, STEP_Y, 10.5)
        local wR2 = place_cell(flip * 2, 2, STEP_Y, 10.5)
        local wR3 = place_cell(flip * 2, 3, STEP_Y, 10.5)
        ramp_between_cells(cR2, wR2, 500)
        if wR2 then ctx.register_poi(wR2.x, STEP_Y + 210, wR2.z, "Muralla Este", 7) end
        if wR1 then ctx.register_red_coin_hint(wR1.x, STEP_Y + 105, wR1.z, "Almena Este", 8) end
        if wR3 then ctx.queue_enemy(wR3.x, STEP_Y, wR3.z, 1.4, "ground") end

        if wL3 and wR3 then
            Setpieces.connect_bridge(ctx, wL3.x + rx * (flip * HALF), STEP_Y, wL3.z + rz * (flip * HALF), wR3.x - rx * (flip * HALF), STEP_Y, wR3.z - rz * (flip * HALF), 540)
        end
        local p03 = place_cell(0, 3, STEP_Y, 2.5, 1.8, 1.6)
        local sub = place_cell(0, 3, -180, 3.2, 1.9, 1.6)
        if sub then
            Setpieces.connect_ramp(ctx, c02.x + fx * 180, 0, c02.z + fz * 180, sub.x - fx * 420, -180, sub.z - fz * 420, 440)
            ctx.register_poi(sub.x, 35, sub.z, "Boveda del Patio", 9)
            linkCell = sub
        end
        local tw = place_cell(-flip * 2, 4, STEP_Y * 2, 13.0, 2.1, 2.1)
        if tw then ramp_between_cells(wL3, tw, 480); ctx.register_poi(tw.x, tw.y + 210, tw.z, "Torreon Norte", 10); towerCell = tw end
        local b4 = place_cell(0, 4, math.floor(STEP_Y * 1.8), 10.5, 2.2, 2.2)
        if b4 then ramp_between_cells(p03, b4, 500) end
        bastionCell = b4 or p03 or c02
    elseif layout == 2 then
        local c01 = place_cell(0, 1, 0, 8.0)
        local c11 = place_cell(flip, 1, 0, 8.0)
        local c21 = place_cell(flip * 2, 1, STEP_Y, 10.0)
        ramp_between_cells(c11, c21, 500)
        local c22 = place_cell(flip * 2, 2, STEP_Y, 10.0)
        local c23 = place_cell(flip * 2, 3, STEP_Y * 2, 12.5)
        ramp_between_cells(c22, c23, 500)
        if c22 then ctx.register_poi(c22.x, STEP_Y + 210, c22.z, "Patio de Armas", 7) end
        local c13 = place_cell(flip, 3, STEP_Y * 2, 7.0)
        local c03 = place_cell(0, 3, STEP_Y * 2, 11.0)
        if c13 then ctx.queue_enemy(c13.x, STEP_Y * 2, c13.z, 1.5, "ground") end

        local v1 = place_cell(-flip, 1, -180, 6.0)
        local v2 = place_cell(-flip, 2, -180, 6.0)
        ramp_between_cells(v1, c01, 480)
        if v2 then ctx.register_poi(v2.x, 35, v2.z, "Camara Hundida", 9); linkCell = v2 end

        local tw = place_cell(flip * 2, 4, STEP_Y * 3, 15.0, 2.1, 2.1)
        if tw then ramp_between_cells(c23, tw, 480); ctx.register_poi(tw.x, tw.y + 210, tw.z, "Torre del Homenaje", 10); towerCell = tw end
        bastionCell = c03 or c01
    else
        local c01 = place_cell(0, 1, 0, 8.0)
        local l1 = place_cell(-flip, 1, STEP_Y, 9.5)
        local l2 = place_cell(-flip, 2, STEP_Y, 9.5)
        local l3 = place_cell(-flip, 3, STEP_Y * 2, 11.5)
        ramp_between_cells(c01, l1, 500); ramp_between_cells(l2, l3, 500)
        if l2 then ctx.register_poi(l2.x, l2.y + 210, l2.z, "Almena Izquierda", 7) end

        local r1 = place_cell(flip, 1, STEP_Y, 9.5)
        local r2 = place_cell(flip, 2, STEP_Y * 2, 11.5)
        local r3 = place_cell(flip, 3, STEP_Y * 2, 11.5)
        ramp_between_cells(c01, r1, 500); ramp_between_cells(r1, r2, 500)
        if r2 then ctx.register_poi(r2.x, r2.y + 210, r2.z, "Almena Derecha", 7) end

        local pit = place_cell(0, 2, -180, 5.5)
        ramp_between_cells(pit, c01, 480)
        if pit then ctx.register_poi(pit.x, 35, pit.z, "Foso Central", 9); linkCell = pit end

        local b3 = place_cell(0, 3, STEP_Y * 2, 11.0)
        local tw = place_cell(flip * 2, 3, STEP_Y * 3, 14.0, 2.1, 2.1)
        if tw then ramp_between_cells(r3, tw, 480); towerCell = tw end
        bastionCell = b3 or c01
    end

    if towerCell and ctx.register_wing_launch then
        ctx.register_wing_launch(towerCell.x, towerCell.y, towerCell.z, wrap_s16(atan2s(-towerCell.z, -towerCell.x)), "Torreon Alto")
    end
    if linkCell then
        offer_link_anchor(ctx, linkCell.x, linkCell.y, linkCell.z, baseYaw, "stone_arch", "Arco Antiguo hacia Otra Semilla")
    end

    Setpieces.spawn_landmark_finale(ctx, geoRng, bastionCell.x, bastionCell.y + (hints.wantBoss and 160 or 0), bastionCell.z, wrap_s16(baseYaw + 0x8000), 680, 10.5, {
        grounded = true, allowBoss = true, allowWaterfall = false, allowPeak = true,
    })

    local VALLEY_CELL = (sizeClass == "colosal" or sizeClass == "extensa") and 2550 or 2250
    local vScale = VALLEY_CELL / 2000.0
    local vTiles = {}
    for vgz = -1, 2 do
        for vgx = -2, 2 do
            local vx = fx * (vgz * VALLEY_CELL) + rx * (vgx * VALLEY_CELL)
            local vz = fz * (vgz * VALLEY_CELL) + rz * (vgx * VALLEY_CELL)
            ctx.spawn_terrain(vx, -280, vz, vScale, 0.65, vScale, wrap_s16(baseYaw + geoRng:pick(CARDINAL_YAWS)))
            vTiles[ckey(vgx, vgz)] = { gx = vgx, gz = vgz, x = vx, y = -280, z = vz }
        end
    end
    build_contour_edge_slopes(ctx, vTiles, ckey, VALLEY_CELL, baseYaw, nil, { sy = 1.0 })
end

-- ============================================================
-- 3) ARCHIPIELAGO FLOTANTE (Modo 1: Montana TTM/CCM | Modo 2: Hemisferios disjuntos)
-- ============================================================
M.REGISTRY.islas = function(ctx, geoRng)
    local tier      = ctx.scaleTier or 1
    local hints     = ctx.macroHints or {}
    local sizeClass = pick_size_class(ctx, geoRng)

    local standaloneMtn = nil
    if hints.mtnOverride == "ttm" or hints.mtnOverride == "ccm" then
        standaloneMtn = hints.mtnOverride
    elseif (not hints.mtnOverride or hints.mtnOverride == "") and geoRng:chance(0.32) then
        standaloneMtn = geoRng:chance(0.55) and "ttm" or "ccm"
    end
    if standaloneMtn then
        build_standalone_aerial_mountain(ctx, geoRng, standaloneMtn, Objects.MAT_GRASS)
        return
    end

    local turnSign  = geoRng:chance(0.5) and 1 or -1
    local curYaw    = geoRng:int(-32768, 32767)
    local spawnNode = { x = 0, y = 0, z = 0, radius = 400, yaw = curYaw }

    local spineBySize = { compacta = 4, estandar = 5, extensa = 7, colosal = 8 }
    local spineCount  = spineBySize[sizeClass] or (4 + tier)
    local climbBias   = geoRng:pick({ 0.55, 0.78, 0.92 })
    local spine       = { spawnNode }
    local highestNode = spawnNode

    local prev = spawnNode
    for i = 1, spineCount do
        local turnDelta = (i == 1) and 0 or geoRng:pick({ -0x2400, -0x1400, 0, 0x1400, 0x2400 })
        local tryYaw = wrap_s16(curYaw + turnDelta)
        local rad = geoRng:int(560, (sizeClass == "colosal") and 880 or 760)
        local gap = geoRng:range(920, (sizeClass == "colosal" or hints.wantWingCap) and 1420 or 1180)
        local dy  = geoRng:range(160, 360) * (geoRng:chance(climbBias) and 1 or -0.58)

        local placed = nil
        for attempt = 1, 8 do
            local ang = wrap_s16(tryYaw + (attempt - 1) * turnSign * 0x1900)
            local ux, uz = Setpieces.dir_from_yaw(ang)
            local dist = prev.radius + rad + gap
            local nx, nz = prev.x + ux * dist, prev.z + uz * dist
            local ny = clamp_val(prev.y + dy, -800, 2600)
            if Setpieces.in_arena_bounds(nx, nz, rad + 820)
               and ctx.is_space_clear(nx, ny, nz, rad + 280, -400, 400) then
                placed = { x = nx, y = ny, z = nz, radius = rad, yaw = ang }
                curYaw = ang
                break
            end
        end

        if placed then
            if geoRng:chance(0.55) then
                ctx.spawn_octa(placed.x, placed.y, placed.z, placed.radius / 260.0, geoRng:range(3.0, 4.8), placed.yaw)
            else
                local s = (placed.radius * 1.9) / 500.0
                ctx.spawn_block(placed.x, placed.y, placed.z, s, geoRng:range(3.0, 4.8), s, placed.yaw)
            end
            Setpieces.build_clean_bridge(ctx, geoRng, prev, placed, i, false)
            if geoRng:chance(0.65) then ctx.queue_enemy(placed.x, placed.y, placed.z, 1.4, "ground") end
            if geoRng:chance(0.42) then ctx.queue_prop(placed.x - 190, placed.y, placed.z + 190, "tree_bubbly", placed.yaw) end
            if i == 2 or i == 4 then
                ctx.spawn_pillar(placed.x + 210, placed.y, placed.z - 210, 0.90, 0.65, placed.yaw)
                ctx.register_secret_hint(placed.x + 210, placed.y + 490, placed.z - 210, "Pilar Aereo", 9)
            end
            if i >= 2 then ctx.register_poi(placed.x, placed.y + 210, placed.z, "Isla del Camino #" .. tostring(i), 5) end
            if placed.y > highestNode.y then highestNode = placed end
            table.insert(spine, placed)
            prev = placed
        end
    end

    local branchNames = {
        "Isla del Atajo", "Atolon Remoto", "Cayo del Viento", "Pena Flotante",
        "Islote de las Nubes", "Archipielago Exterior", "Risco del Cielo", "Mirador Aereo",
    }
    local maxBranches = (sizeClass == "colosal") and 7 or (3 + tier * 2)
    local bCount, linkPlaced = 0, false

    for i = 2, #spine do
        local anchor = spine[i]
        for sidePass = 1, 2 do
            if bCount >= maxBranches then break end
            if sidePass == 2 and sizeClass == "compacta" then break end
            local sideSign = ((i + sidePass) % 2 == 0) and turnSign or -turnSign
            local branchYaw = wrap_s16(anchor.yaw + sideSign * geoRng:int(0x2800, 0x3C00))
            local bx, bz = Setpieces.dir_from_yaw(branchYaw)
            local bRad = geoRng:int(480, 660)
            local bGap = geoRng:range(920, 1280)
            local bX, bZ = anchor.x + bx * (anchor.radius + bRad + bGap), anchor.z + bz * (anchor.radius + bRad + bGap)
            local bY = clamp_val(anchor.y + geoRng:range(120, 320) * (geoRng:chance(0.75) and 1 or -0.6), -800, 2600)

            if Setpieces.in_arena_bounds(bX, bZ, bRad + 450)
               and ctx.is_space_clear(bX, bY, bZ, bRad + 260, -380, 380) then
                bCount = bCount + 1
                local bNode = { x = bX, y = bY, z = bZ, radius = bRad, yaw = branchYaw }
                ctx.spawn_octa(bX, bY, bZ, bRad / 260.0, 3.2, branchYaw)
                Setpieces.build_clean_bridge(ctx, geoRng, anchor, bNode, bCount + 1, false)
                ctx.queue_enemy(bX, bY, bZ, 1.4, "ground")
                local lbl = branchNames[((bCount - 1) % #branchNames) + 1]
                ctx.register_poi(bX, bY + 215, bZ, lbl, 9)
                ctx.register_red_coin_hint(bX, bY + 110, bZ, lbl, 8)
                if bY > highestNode.y then highestNode = bNode end
                if not linkPlaced and bCount >= 2 then
                    linkPlaced = true
                    offer_link_anchor(ctx, bX, bY, bZ, wrap_s16(branchYaw + 0x8000), "sky_gate", "Portal Celeste hacia Otra Semilla")
                end
            end
        end
    end

    if highestNode and highestNode ~= spawnNode and ctx.register_wing_launch then
        ctx.register_wing_launch(highestNode.x, highestNode.y, highestNode.z, wrap_s16(atan2s(-highestNode.z, -highestNode.x)), "Isla mas Alta")
    end

    local last = spine[#spine]
    local citRad, citGap, citYaw, cit = 900, 1020, curYaw, nil
    for attempt = 1, 10 do
        local ang = wrap_s16(curYaw + (attempt - 1) * turnSign * 0x1A00)
        local ux, uz = Setpieces.dir_from_yaw(ang)
        local cx, cz = last.x + ux * (last.radius + citRad + citGap), last.z + uz * (last.radius + citRad + citGap)
        local cy = clamp_val(last.y + 210, -400, 2200)
        if Setpieces.in_arena_bounds(cx, cz, 1550) and ctx.is_space_clear(cx, cy, cz, citRad + 480, -450, 500) then
            cit, citYaw = { x = cx, y = cy, z = cz, radius = citRad, yaw = ang }, ang
            break
        end
    end
    if not cit then
        local ux, uz = Setpieces.dir_from_yaw(curYaw)
        cit = {
            x = clamp_val(last.x + ux * (last.radius + citRad + 760), -5600, 5600),
            y = last.y + 200,
            z = clamp_val(last.z + uz * (last.radius + citRad + 760), -5600, 5600),
            radius = citRad, yaw = curYaw,
        }
    end
    Setpieces.build_clean_bridge(ctx, geoRng, last, cit, 5, false)
    Setpieces.spawn_landmark_finale(ctx, geoRng, cit.x, cit.y, cit.z, wrap_s16(citYaw + 0x8000), cit.radius, 4.5, {
        grounded = false, allowBoss = true, allowWaterfall = false, allowPeak = true,
    })
end

-- ============================================================
-- 4) ASCENSO VERTICAL / ESPIRAL (Modo 1: Montana TTM/CCM | Modo 2: Torre + Atalaya opuesta)
-- ============================================================
M.REGISTRY.espiral = function(ctx, geoRng)
    local hints     = ctx.macroHints or {}
    local sizeClass = pick_size_class(ctx, geoRng)

    local standaloneMtn = nil
    if hints.mtnOverride == "ttm" or hints.mtnOverride == "ccm" then
        standaloneMtn = hints.mtnOverride
    elseif (not hints.mtnOverride or hints.mtnOverride == "") and geoRng:chance(0.36) then
        standaloneMtn = geoRng:chance(0.60) and "ttm" or "ccm"
    end
    if standaloneMtn then
        build_standalone_aerial_mountain(ctx, geoRng, standaloneMtn, Objects.MAT_STONE)
        return
    end

    local startYaw  = geoRng:int(-32768, 32767)
    local turnSign  = geoRng:chance(0.5) and 1 or -1
    local fx, fz    = Setpieces.dir_from_yaw(startYaw)

    local style      = geoRng:int(1, 3)
    local stepsBySz  = { compacta = 14, estandar = 17, extensa = 20, colosal = 23 }
    local totalSteps = stepsBySz[sizeClass] or 17
    local stepH      = geoRng:pick({ 205, 225, 245 })
    local topHeight  = totalSteps * stepH
    local stepAngle  = (style == 2) and 0x1500 or geoRng:int(0x1680, 0x1B00)
    local baseOrbit  = (sizeClass == "colosal") and 1540 or ((style == 2) and 1360 or 1180)
    local centerDist = baseOrbit + 640
    local cx, cz     = fx * centerDist, fz * centerDist

    Setpieces.connect_bridge(ctx, fx * 340, 0, fz * 340, cx - fx * (baseOrbit - 120), 0, cz - fz * (baseOrbit - 120), 480)
    ctx.spawn_octa(cx, 0, cz, (baseOrbit + 260) / 260.0, 6.0, startYaw)
    ctx.register_poi(cx - fx * 380, 210, cz - fz * 380, "Base de la Torre", 5)

    local coreSy = clamp_val((topHeight + 180) / 120.0, 18.0, 48.0)
    ctx.spawn_octa(cx, topHeight, cz, (style == 2) and 2.85 or 2.45, coreSy, startYaw)

    local baseAngle = wrap_s16(startYaw + 0x8000)
    local prevX, prevY, prevZ = cx - fx * baseOrbit, 0, cz - fz * baseOrbit
    local balconyInterval = (sizeClass == "compacta") and 5 or 4
    local balconyCount, linkPlaced = 0, false
    local balNames = {
        "Balcon del Viento", "Atalaya Media", "Mirador de la Espiral",
        "Terraza de las Nubes", "Cornisa Alta", "Balcon del Horizonte",
    }

    for s = 1, totalSteps do
        local ang = wrap_s16(baseAngle + turnSign * (s * stepAngle))
        local ax, az = Setpieces.dir_from_yaw(ang)
        local isCatchTier = (s % 4 == 0)
        local hasBalcony  = (s >= 3 and s <= totalSteps - 2 and ((s - 3) % balconyInterval == 0))
        local orbitR = baseOrbit + (isCatchTier and 65 or geoRng:range(-40, 80))
        local px, py, pz = cx + ax * orbitR, s * stepH, cz + az * orbitR

        if isCatchTier then
            ctx.spawn_octa(px, py, pz, 2.05, 2.8, ang)
            ctx.queue_enemy(px, py, pz, 1.4, "ground")
            ctx.register_poi(px, py + 210, pz, "Descanso #" .. tostring(s // 4), 6)
            ctx.register_red_coin_hint(px, py + 115, pz, "Descanso #" .. tostring(s // 4), 8)
            if s >= totalSteps - 6 and ctx.register_wing_launch then
                ctx.register_wing_launch(px, py, pz, ang, "Descanso Alto")
            end
        elseif style == 2 and (s % 3 == 1) then
            ctx.spawn_block(px, py, pz, 1.56, 2.4, 1.56, ang)
            if s > 1 then
                local ddx, ddz = px - prevX, pz - prevZ
                local dd = math.sqrt(ddx * ddx + ddz * ddz)
                if dd > 420 then
                    local ux, uz = ddx / dd, ddz / dd
                    Setpieces.connect_ramp(ctx, prevX + ux * 280, prevY, prevZ + uz * 280, px - ux * 290, py, pz - uz * 290, 440)
                end
            end
        elseif (s == 3 or s == 9 or s == 15) and (not hasBalcony) and geoRng:chance(0.70) then
            local sp = ctx.spawn_spinner(px, py, pz, 1.15, 0.95, ang, turnSign * geoRng:int(115, 160))
            if not sp then ctx.spawn_block(px, py, pz, 1.38, 2.2, 1.38, ang) end
        elseif s == 6 or s == 14 then
            ctx.spawn_mover(px, py, pz, 1.35, 1.35, 0, 1, 0, stepH * 0.95, 0.042, 0)
        else
            local sc = geoRng:range(1.28, 1.52)
            ctx.spawn_block(px, py, pz, sc, 2.2, sc, ang)
            if s % 2 == 1 then ctx.add_main_coin_line(prevX, prevY + 30, prevZ, px, py + 30, pz, 3, 75) end
        end

        if hasBalcony then
            balconyCount = balconyCount + 1
            local balR = orbitR + 1220
            local balX, balZ, balY = cx + ax * balR, cz + az * balR, py + 20
            if Setpieces.in_arena_bounds(balX, balZ, 550) then
                ctx.spawn_octa(balX, balY, balZ, 1.85, 2.4, ang)
                Setpieces.connect_bridge(ctx, cx + ax * (orbitR + 240), py, cz + az * (orbitR + 240), balX - ax * 390, balY, balZ - az * 390, 340)
                local lbl = balNames[((balconyCount - 1) % #balNames) + 1]
                ctx.register_poi(balX, balY + 215, balZ, lbl, 9)
                ctx.register_red_coin_hint(balX, balY + 115, balZ, lbl, 9)
                if not linkPlaced and balconyCount == 2 then
                    linkPlaced = true
                    offer_link_anchor(ctx, balX, balY, balZ, wrap_s16(ang + 0x8000), "sky_gate", "Portal de la Espiral")
                end
            end
        end
        prevX, prevY, prevZ = px, py, pz
    end

    if hints.wantWingCap or sizeClass == "colosal" or geoRng:chance(0.50) then
        local farYaw = wrap_s16(startYaw + 0x8000 + geoRng:int(-0x2400, 0x2400))
        local ux, uz = Setpieces.dir_from_yaw(farYaw)
        local farX, farZ = cx + ux * 5100, cz + uz * 5100
        local farY = math.max(900, topHeight - geoRng:range(700, 1200))
        if Setpieces.in_arena_bounds(farX, farZ, 1300) and ctx.is_space_clear(farX, farY, farZ, 2100, -1400, 1400) then
            ctx.spawn_octa(farX, farY, farZ, 2.8, 3.6, farYaw, nil, Objects.MAT_STONE)
            ctx.register_poi(farX, farY + 215, farZ, "Atalaya del Horizonte", 10)
            if ctx.register_wing_target then
                ctx.register_wing_target(farX, farY + 215, farZ, "outer_island", "Atalaya del Horizonte")
            end
        end
    end

    if ctx.register_wing_launch then
        ctx.register_wing_launch(cx, topHeight, cz, wrap_s16(startYaw + 0x8000), "Cima de la Espiral")
    end
    ctx.add_main_coin_line(prevX, prevY + 35, prevZ, cx, topHeight + 45, cz, 4, 85)

    if hints.wantBoss and (not ctx.bossArenaPlaced) then
        ctx.bossArenaPlaced = true
        local bossYaw = wrap_s16(atan2s(prevZ - cz, prevX - cx))
        local arena = Setpieces.spawn_boss_bastion(ctx, geoRng, cx, topHeight + 14, cz, bossYaw, {
            allowMountainSummit = false, label = "Trono de la Espiral", bossKind = hints.bossKind,
        })
        Setpieces.spawn_grand_altar(ctx, geoRng, arena.x, arena.y, arena.z, bossYaw)
    else
        ctx.register_star_spot(1, cx, topHeight + 215, cz, "Cima de la Espiral")
    end
end

-- ============================================================
-- 5) CUEVAS / LABERINTO
-- ============================================================
M.REGISTRY.cuevas = function(ctx, geoRng)
    local hints     = ctx.macroHints or {}
    local sizeClass = pick_size_class(ctx, geoRng)
    local baseYaw   = geoRng:pick(CARDINAL_YAWS)
    local fx, fz, rx, rz, leftYaw, rightYaw = Setpieces.basis_from_yaw(baseYaw)
    local backYaw = wrap_s16(baseYaw + 0x8000)

    local cfgBySz = {
        compacta = { step = 2350, half = 800,  rooms = 6,  roomH = 700 },
        estandar = { step = 2500, half = 880,  rooms = 8,  roomH = 740 },
        extensa  = { step = 2680, half = 960,  rooms = 10, roomH = 820 },
        colosal  = { step = 2820, half = 1040, rooms = 12, roomH = 880 },
    }
    local cfg = cfgBySz[sizeClass] or cfgBySz.estandar
    local STEP, ROOM_HALF, ROOM_H = cfg.step, cfg.half, cfg.roomH
    local TUNNEL_LEN = STEP - (ROOM_HALF * 2)
    local HUB_DIST   = 1750

    local rooms, roomList, edges, edgeSet = {}, {}, {}, {}
    local function rkey(gx, gz) return tostring(gx) .. "," .. tostring(gz) end
    local function room_center(gx, gz)
        local ox, oz = fx * HUB_DIST, fz * HUB_DIST
        return ox + fx * (gz * STEP) + rx * (gx * STEP), oz + fz * (gz * STEP) + rz * (gx * STEP)
    end
    local function can_place_room(gx, gz)
        if rooms[rkey(gx, gz)] or (gx == 0 and gz < 0) or math.abs(gx) > 2 or gz < -1 or gz > 2 then return false end
        local cx, cz = room_center(gx, gz)
        return Setpieces.in_arena_bounds(cx, cz, ROOM_HALF + 320)
    end
    local function add_room(gx, gz, y, kind)
        local k = rkey(gx, gz)
        if rooms[k] then return rooms[k] end
        local cx, cz = room_center(gx, gz)
        local r = { gx = gx, gz = gz, x = cx, y = y, z = cz, kind = kind or "chamber", openFront = false, openBack = false, openLeft = false, openRight = false }
        rooms[k] = r; table.insert(roomList, r)
        return r
    end
    local function link_rooms(a, b, isMain)
        local k1, k2 = rkey(a.gx, a.gz) .. ">" .. rkey(b.gx, b.gz), rkey(b.gx, b.gz) .. ">" .. rkey(a.gx, a.gz)
        if edgeSet[k1] or edgeSet[k2] then return end
        local dgx, dgz, dirYaw = b.gx - a.gx, b.gz - a.gz, nil
        if dgz == 1 and dgx == 0 then a.openFront = true; b.openBack = true; dirYaw = baseYaw
        elseif dgz == -1 and dgx == 0 then a.openBack = true; b.openFront = true; dirYaw = backYaw
        elseif dgx == 1 and dgz == 0 then a.openRight = true; b.openLeft = true; dirYaw = rightYaw
        elseif dgx == -1 and dgz == 0 then a.openLeft = true; b.openRight = true; dirYaw = leftYaw
        else return end
        edgeSet[k1] = true
        table.insert(edges, { a = a, b = b, yaw = dirYaw, isMain = isMain or false })
    end

    local allDirs = { { dgx = 0, dgz = 1 }, { dgx = 1, dgz = 0 }, { dgx = -1, dgz = 0 }, { dgx = 0, dgz = -1 } }
    local hub = add_room(0, 0, 0, "hub"); hub.openBack = true
    local mainLen = (sizeClass == "compacta") and 2 or 3
    local cur, lastMainYaw = hub, baseYaw

    for step = 1, mainLen do
        local cands = {}
        for _, d in ipairs(allDirs) do
            if can_place_room(cur.gx + d.dgx, cur.gz + d.dgz) and (cur.gz + d.dgz) >= 0 then
                table.insert(cands, { gx = cur.gx + d.dgx, gz = cur.gz + d.dgz, dgx = d.dgx, dgz = d.dgz })
            end
        end
        local pick = geoRng:pick(cands)
        if not pick then break end
        local ny = clamp_val(cur.y + geoRng:pick({ -260, 0, 260 }), -460, 460)
        local nxt = add_room(pick.gx, pick.gz, ny, (step == mainLen) and "sanctuary" or "hall")
        link_rooms(cur, nxt, true)
        if pick.dgz == 1 then lastMainYaw = baseYaw elseif pick.dgx == 1 then lastMainYaw = rightYaw
        elseif pick.dgx == -1 then lastMainYaw = leftYaw else lastMainYaw = backYaw end
        cur = nxt
    end
    local sanctuary = cur; sanctuary.kind = "sanctuary"

    local roomKinds = { "grotto", "gallery", "vault", "crypt", "crystal", "cistern" }
    local tries = 0
    while #roomList < cfg.rooms and tries < 55 do
        tries = tries + 1
        local parent = geoRng:pick(roomList)
        if parent and parent ~= sanctuary then
            local cands = {}
            for _, d in ipairs(allDirs) do
                if can_place_room(parent.gx + d.dgx, parent.gz + d.dgz) then
                    table.insert(cands, { gx = parent.gx + d.dgx, gz = parent.gz + d.dgz })
                end
            end
            local pick = geoRng:pick(cands)
            if pick then
                local ny = clamp_val(parent.y + geoRng:pick({ -260, 0, 260 }), -560, 560)
                local nr = add_room(pick.gx, pick.gz, ny, roomKinds[((#roomList - 1) % #roomKinds) + 1])
                link_rooms(parent, nr, false)
            end
        end
    end

    Setpieces.spawn_covered_tunnel(ctx, fx * 340, 0, fz * 340, baseYaw, HUB_DIST - ROOM_HALF - 340, 740, 620, true)
    ctx.add_main_coin_line(fx * 420, 30, fz * 420, fx * (HUB_DIST - ROOM_HALF), 30, fz * (HUB_DIST - ROOM_HALF), 3, 20)

    local caveLabels = {
        grotto = "Gruta Profunda", gallery = "Galeria de Pilares", vault = "Camara Sellada",
        crypt = "Cripta Subterranea", crystal = "Caverna Luminosa", cistern = "Cisterna Oculta", hall = "Sala del Eco",
    }
    local bossInSanctuary = (hints.wantBoss == true) and (not ctx.bossArenaPlaced)
    local linkRoom = nil

    for idx, r in ipairs(roomList) do
        local isSanc = (r.kind == "sanctuary")
        if isSanc and bossInSanctuary then
            ctx.spawn_block(r.x, r.y, r.z, (ROOM_HALF * 2.1) / 500.0, 3.2, (ROOM_HALF * 2.1) / 500.0, baseYaw)
        else
            Setpieces.spawn_cave_chamber(ctx, r.x, r.y, r.z, baseYaw, ROOM_HALF, isSanc and (ROOM_H + 180) or ROOM_H, {
                skylight = (r.kind == "hub" or isSanc), roof = (r.kind ~= "hub" and not isSanc),
                pillars = (not isSanc) and (r.kind == "hub" or r.kind == "grotto" or r.kind == "hall" or r.kind == "gallery"),
                openFront = r.openFront, openBack = r.openBack, openLeft = r.openLeft, openRight = r.openRight,
            })
        end
        if not isSanc then
            ctx.queue_enemy(r.x, r.y, r.z, 1.4, "ground")
            ctx.queue_prop(r.x + rx * 420, r.y, r.z + rz * 420, "flame_blue", baseYaw)
        end
        if r.kind ~= "hub" and not isSanc then
            local lbl = caveLabels[r.kind] or "Camara Oculta"
            ctx.register_poi(r.x, r.y + 210, r.z, lbl, (r.kind == "hall") and 6 or 9)
            if idx % 2 == 0 then ctx.register_red_coin_hint(r.x - rx * 460, r.y + 105, r.z - rz * 460, lbl, 8)
            else ctx.register_secret_hint(r.x + rx * 460, r.y + 120, r.z + rz * 460, lbl, 8) end
            if not linkRoom and idx >= 3 then linkRoom = r end
        end
    end

    if linkRoom then
        offer_link_anchor(ctx, linkRoom.x, linkRoom.y, linkRoom.z, baseYaw, "cave_tunnel", "Pasadizo Subterraneo Enlazado")
    end

    for _, e in ipairs(edges) do
        local ux, uz = Setpieces.dir_from_yaw(e.yaw)
        local startX, startZ = e.a.x + ux * ROOM_HALF, e.a.z + uz * ROOM_HALF
        local endX,   endZ   = e.b.x - ux * ROOM_HALF, e.b.z - uz * ROOM_HALF
        if math.abs(e.b.y - e.a.y) <= 10 then
            Setpieces.spawn_covered_tunnel(ctx, startX, e.a.y, startZ, e.yaw, TUNNEL_LEN, 720, 620, true)
        else
            Setpieces.connect_ramp(ctx, startX, e.a.y, startZ, endX, e.b.y, endZ, 680)
        end
        if e.isMain then ctx.add_main_coin_line(startX, e.a.y + 35, startZ, endX, e.b.y + 35, endZ, 4, 25) end
    end

    if bossInSanctuary then
        ctx.bossArenaPlaced = true
        local bYaw = wrap_s16(lastMainYaw + 0x8000)
        local arena = Setpieces.spawn_boss_bastion(ctx, geoRng, sanctuary.x, sanctuary.y + 16, sanctuary.z, bYaw, {
            allowMountainSummit = false, label = "Atrio del Soberano", bossKind = hints.bossKind,
        })
        Setpieces.spawn_grand_altar(ctx, geoRng, arena.x, arena.y, arena.z, bYaw)
    elseif geoRng:chance(0.55) then
        local topY, altarX, altarZ = Setpieces.spawn_stone_wallkick_shaft(ctx, sanctuary.x, sanctuary.y, sanctuary.z, baseYaw, 1.80, 385)
        ctx.register_star_spot(1, altarX, topY + 210, altarZ, "Santuario Subterraneo")
    else
        Setpieces.spawn_column_sanctuary(ctx, geoRng, sanctuary.x, sanctuary.y, sanctuary.z, wrap_s16(lastMainYaw + 0x8000), 680, 2.5)
    end
end

-- ============================================================
-- 6) CUENCA ACUATICA (Arquetipo Isla-Montana THI o Bahia Costera amplia)
-- ============================================================
M.REGISTRY.cuenca = function(ctx, geoRng)
    local hints     = ctx.macroHints or {}
    local sizeClass = pick_size_class(ctx, geoRng)
    local baseYaw   = geoRng:pick(CARDINAL_YAWS)
    local fx, fz, rx, rz, leftYaw, rightYaw = Setpieces.basis_from_yaw(baseYaw)
    local flip      = geoRng:chance(0.5) and 1 or -1
    local isDeep    = (hints.wantDeepWater == true) or geoRng:chance(0.42)

    -- ARQUETIPO A: ISLA-MONTANA EN EL OCEANO (estilo Tiny-Huge Island, ~42% o /mtn thi)
    if hints.mtnOverride == "thi" or ((not hints.mtnOverride or hints.mtnOverride == "") and geoRng:chance(0.42)) then
        local seaCell = 2600
        local seaSc   = seaCell / 2000.0
        local floorY  = isDeep and -1180 or -540
        for gz = -2, 2 do
            for gx = -2, 2 do
                local wx = fx * (gz * seaCell) + rx * (gx * seaCell)
                local wz = fz * (gz * seaCell) + rz * (gx * seaCell)
                ctx.spawn_terrain(wx, floorY, wz, seaSc, 0.70, seaSc, wrap_s16(baseYaw + geoRng:pick(CARDINAL_YAWS)))
            end
        end
        Setpieces.build_grounded_perimeter(ctx, -2, 2, -2, 2, seaCell, baseYaw, function() return floorY end, { sy = isDeep and 1.95 or 1.45 })

        local bossOnTop = (hints.wantBoss == true) and (not ctx.bossArenaPlaced) and geoRng:chance(0.50)
        local mOff = bossOnTop and 350 or 900
        local mtn = Mountains.build_mountain(ctx, geoRng, fx * mOff, 15, fz * mOff, wrap_s16(baseYaw + 0x8000), {
            paradigm        = "thi",
            shape           = hints.mtnShape,
            material        = Objects.MAT_GRASS,
            forBossSummit   = bossOnTop,
            forceFlatSummit = bossOnTop,
        })

        -- Spawn en la playa/costa sur conectada al pie de la isla-montana
        local spDist = bossOnTop and 5150 or 4150
        local spX, spZ = -fx * spDist, -fz * spDist
        ctx.spawn_octa(spX, 15, spZ, 2.8, 6.0, baseYaw, Objects.SURF_SAND, Objects.MAT_SAND)
        ctx.queue_prop(spX + rx * 360, 15, spZ + rz * 360, "tree_palm", baseYaw)
        Setpieces.connect_bridge(ctx, spX + fx * 660, 15, spZ + fz * 660, mtn.entryX, mtn.entryY, mtn.entryZ, 440)
        if ctx.set_spawn_pos then
            ctx.set_spawn_pos(spX, 15, spZ, wrap_s16(atan2s(mtn.baseZ - spZ, mtn.baseX - spX)))
        end

        -- 2 islotes costeros lejanos + fosa submarina
        local islSide = bossOnTop and 5350 or 4550
        for side = -1, 1, 2 do
            local ix = rx * (side * islSide) - fx * 900
            local iz = rz * (side * islSide) - fz * 900
            if Setpieces.in_arena_bounds(ix, iz, 780) then
                ctx.spawn_octa(ix, 45, iz, 2.4, 7.5, baseYaw, Objects.SURF_SAND, Objects.MAT_SAND)
                ctx.queue_prop(ix, 45, iz, "tree_palm", baseYaw)
                ctx.register_poi(ix, 260, iz, (side == 1) and "Islote Oriental" or "Islote Occidental", 8)
                if side == 1 then
                    offer_link_anchor(ctx, ix, 45, iz, wrap_s16(baseYaw + 0x4000), "cave_tunnel", "Gruta Marina Enlazada")
                end
            end
        end
        if isDeep and ctx.register_deep_spot then
            ctx.register_deep_spot(rx * (flip * 3600) + fx * 3400, floorY + 140, rz * (flip * 3600) + fz * 3400, "Fosa Abisal del Oceano")
        end

        if bossOnTop then
            ctx.bossArenaPlaced = true
            local bYaw = wrap_s16(baseYaw + 0x8000)
            local arena = Setpieces.spawn_boss_bastion(ctx, geoRng, mtn.summitX, mtn.summitY + 14, mtn.summitZ, bYaw, {
                allowMountainSummit = false, bossKind = hints.bossKind,
            })
            Setpieces.spawn_grand_altar(ctx, geoRng, arena.x, arena.y, arena.z, bYaw)
        elseif hints.wantBoss and (not ctx.bossArenaPlaced) then
            ctx.bossArenaPlaced = true
            local bx, bz = -rx * (flip * 4400) + fx * 3400, -rz * (flip * 4400) + fz * 3400
            local bYaw = wrap_s16(atan2s(-bz, -bx))
            local arena = Setpieces.spawn_boss_bastion(ctx, geoRng, bx, 180, bz, bYaw, {
                allowMountainSummit = false, bossKind = hints.bossKind,
            })
            Setpieces.spawn_grand_altar(ctx, geoRng, arena.x, arena.y, arena.z, bYaw)
        else
            ctx.register_star_spot(1, mtn.starX or mtn.summitX, mtn.starY or (mtn.summitY + 215), mtn.starZ or mtn.summitZ, "Crater de la Isla")
        end
        return
    end

    -- ARQUETIPO B: BAHIA COSTERA HERMETICA (separacion estricta entre montana costera y bastion)
    local layout = geoRng:int(1, 3)
    local bayMap = {
        compacta = { minGx = -1, maxGx = 1, minGz = -1, maxGz = 2, cell = 2200 },
        estandar = { minGx = -2, maxGx = 2, minGz = -1, maxGz = 2, cell = 2360 },
        extensa  = { minGx = -2, maxGx = 2, minGz = -1, maxGz = 2, cell = 2580 },
        colosal  = { minGx = -2, maxGx = 2, minGz = -2, maxGz = 2, cell = 2720 },
    }
    local cfg = bayMap[sizeClass] or bayMap.estandar
    local minGx, maxGx, minGz, maxGz = cfg.minGx, cfg.maxGx, cfg.minGz, cfg.maxGz
    local CELL, HALF, tScale = cfg.cell, cfg.cell * 0.5, cfg.cell / 2000.0
    local shelfY = isDeep and -500 or geoRng:pick({ -480, -560 })
    local deepY  = isDeep and geoRng:pick({ -1140, -1280, -1420 }) or shelfY

    local tiles = {}
    local function tkey(gx, gz) return tostring(gx) .. "," .. tostring(gz) end

    for gz = minGz, maxGz do
        for gx = minGx, maxGx do
            local x = fx * (gz * CELL) + rx * (gx * CELL)
            local z = fz * (gz * CELL) + rz * (gx * CELL)
            local y, sy = shelfY, 0.85
            if gx == 0 and gz == 0 then
                ctx.spawn_block(x, -2, z, CELL / 500.0, 8.5, CELL / 500.0, baseYaw)
                y, sy = 0, 0
            elseif gz <= 0 then
                y = (math.abs(gx) == maxGx and gz == 0) and 180 or 0
                ctx.spawn_terrain(x, y, z, tScale, 0.85, tScale, wrap_s16(baseYaw + geoRng:pick(CARDINAL_YAWS)))
            elseif gz >= 2 then
                y, sy = deepY, 0.75
                ctx.spawn_terrain(x, deepY, z, tScale, 0.75, tScale, wrap_s16(baseYaw + geoRng:pick(CARDINAL_YAWS)))
            else
                ctx.spawn_terrain(x, shelfY, z, tScale, 0.85, tScale, wrap_s16(baseYaw + geoRng:pick(CARDINAL_YAWS)))
            end
            tiles[tkey(gx, gz)] = { x = x, y = y, z = z, centerY = (sy > 0) and Setpieces.terrain_center_y(y, sy) or y }
        end
    end

    Setpieces.build_grounded_perimeter(ctx, minGx, maxGx, minGz, maxGz, CELL, baseYaw, function(_, gz)
        return (gz <= 0) and 0 or deepY
    end, { sy = isDeep and 2.05 or 1.50 })

    local spawnT, bayT = tiles[tkey(0, 0)], tiles[tkey(0, 1)]
    Setpieces.connect_hill(ctx, spawnT.x + fx * (HALF - 20), 0, spawnT.z + fz * (HALF - 20), bayT.x - fx * 240, shelfY, bayT.z - fz * 240, 1340)

    local coveL = tiles[tkey(-flip * maxGx, 0)]
    if coveL and coveL ~= spawnT then
        ctx.register_poi(coveL.x, coveL.centerY + 210, coveL.z, "Caleta de la Costa", 8)
        ctx.queue_prop(coveL.x, coveL.y, coveL.z, "tree_palm", baseYaw)
        offer_link_anchor(ctx, coveL.x, coveL.y, coveL.z, baseYaw, "cave_tunnel", "Gruta Costera Enlazada")
    end

    local grottoSide = (layout == 2) and flip or -flip
    local caveGz     = isDeep and 2 or 1
    local caveTile   = tiles[tkey(grottoSide * maxGx, caveGz)]
    if caveTile then
        local caveYaw = (grottoSide == 1) and rightYaw or leftYaw
        Setpieces.spawn_cave_chamber(ctx, caveTile.x, caveTile.y, caveTile.z, caveYaw, 680, 500, { roof = true, openBack = true })
        if isDeep and ctx.register_deep_spot then ctx.register_deep_spot(caveTile.x, caveTile.y + 150, caveTile.z, "Fosa Abisal Sumergida") end
        ctx.register_poi(caveTile.x, caveTile.y + 250, caveTile.z, isDeep and "Gruta Abisal" or "Gruta Sumergida", 10)
    end

    local ruinTile = tiles[tkey(-grottoSide * maxGx, caveGz)]
    if ruinTile then
        Setpieces.spawn_pillar_ruins(ctx, ruinTile.x - fx * 360, ruinTile.y, ruinTile.z - fz * 360, baseYaw, 3, 460, 0.78, 0.24)
        if isDeep and ctx.register_deep_spot then ctx.register_deep_spot(ruinTile.x, ruinTile.centerY + 140, ruinTile.z, "Templo Abisal Hundido") end
        ctx.register_poi(ruinTile.x, ruinTile.centerY + 240, ruinTile.z, "Ruinas Hundidas", 9)
    end

    local islLat = (layout == 1) and (flip * 460) or ((layout == 2) and (-flip * 460) or 0)
    local islX, islZ, islY = fx * CELL + rx * islLat, fz * CELL + rz * islLat, 55
    ctx.spawn_octa(islX, islY, islZ, 2.35, 7.2, baseYaw)
    ctx.queue_prop(islX + 260, islY, islZ, "tree_palm", baseYaw)
    Setpieces.connect_bridge(ctx, fx * (HALF - 20), 0, fz * (HALF - 20), islX - fx * 520, islY, islZ - fz * 520, 440)
    ctx.add_main_coin_line(fx * HALF, 70, fz * HALF, islX, islY + 70, islZ, 4, 35)
    ctx.register_poi(islX, islY + 210, islZ, "Muelle Central", 6)

    local hasWideBay = (maxGx >= 2)
    local mtnTile  = hasWideBay and tiles[tkey(-grottoSide * 2, maxGz)] or tiles[tkey(0, maxGz)]
    local bossTile = hasWideBay and tiles[tkey(grottoSide * 2, maxGz)] or tiles[tkey(0, maxGz)]

    if hints.wantBoss and (not hasWideBay) then
        local nT = tiles[tkey(0, maxGz)]
        local sx, sz = nT.x - fx * 640, nT.z - fz * 640
        local arena = Setpieces.spawn_boss_bastion(ctx, geoRng, sx, 220, sz, wrap_s16(baseYaw + 0x8000), {
            allowMountainSummit = false, bossKind = hints.bossKind,
        })
        ctx.bossArenaPlaced = true
        Setpieces.spawn_grand_altar(ctx, geoRng, arena.x, arena.y, arena.z, wrap_s16(baseYaw + 0x8000))
        Setpieces.connect_bridge(ctx, islX, islY, islZ, sx - fx * 1240, 220, sz - fz * 1240, 480)
    else
        local mX = mtnTile.x - fx * 620 + rx * (grottoSide * 560)
        local mZ = mtnTile.z - fz * 620 + rz * (grottoSide * 560)
        local wfYaw = wrap_s16(atan2s(-mZ, -mX))
        local mtn = Mountains.build_mountain(ctx, geoRng, mX, 20, mZ, wfYaw, {
            paradigm  = "thi",
            shape     = hints.mtnShape,
            sectors   = 4,
            baseScale = 1.12,
            material  = Objects.MAT_SAND,
        })
        Setpieces.connect_bridge(ctx, islX, islY, islZ, mtn.entryX, mtn.entryY, mtn.entryZ, 440)

        if hints.wantBoss and bossTile and bossTile ~= mtnTile then
            ctx.bossArenaPlaced = true
            local bX = bossTile.x - fx * 640 - rx * (grottoSide * 520)
            local bZ = bossTile.z - fz * 640 - rz * (grottoSide * 520)
            local bYaw = wrap_s16(atan2s(-bZ, -bX))
            local arena = Setpieces.spawn_boss_bastion(ctx, geoRng, bX, 240, bZ, bYaw, {
                allowMountainSummit = false, bossKind = hints.bossKind,
            })
            Setpieces.spawn_grand_altar(ctx, geoRng, arena.x, arena.y, arena.z, bYaw)
            Setpieces.connect_bridge(ctx, islX, islY, islZ, bX - fx * 1240, 240, bZ - fz * 1240, 460)
        else
            ctx.register_star_spot(1, mtn.starX or mtn.summitX, mtn.starY or (mtn.summitY + 225), mtn.starZ or mtn.summitZ, "Cima de la Bahia")
        end
    end
end

-- ============================================================
-- 7) CIRCUITO / PISTA DE INERCIA (FIX SEMILLA 1647569362 INTACTO)
-- ============================================================
M.REGISTRY.circuito = function(ctx, geoRng)
    local hints     = ctx.macroHints or {}
    local sizeClass = pick_size_class(ctx, geoRng)
    local yaw       = geoRng:int(-32768, 32767)
    local turnSign  = geoRng:chance(0.5) and 1 or -1
    local fx, fz    = Setpieces.dir_from_yaw(yaw)

    ctx.spawn_block(fx * 580, -2, fz * 580, 1.85, 2.5, 1.25, yaw)
    local curX, curY, curZ = fx * 860, 0, fz * 860

    if ctx.register_wing_launch then
        ctx.register_wing_launch(0, 0, 0, yaw, "Salida del Circuito")
    end

    local segBySz = { compacta = 5, estandar = 6, extensa = 8, colosal = 10 }
    local segCount  = segBySz[sizeClass] or 6
    local dropScale = geoRng:range(0.86, 1.20)
    local detourNames = {
        "Linea de Inercia", "Desvio del Derrape", "Curva del Impulso",
        "Atajo del Viento", "Plataforma Turbo", "Rampa del Campeon",
        "Chicane Aerea", "Mirador de Velocidad", "Salto del Vertigo", "Curva Final",
    }
    local linkPlaced = false

    for seg = 1, segCount do
        local chosenSeg = nil
        local toCenterYaw = atan2s(-curZ, -curX)
        local tryYaws = {
            yaw,
            wrap_s16(yaw + turnSign * 0x1E00),
            wrap_s16(yaw - turnSign * 0x1E00),
            wrap_s16(toCenterYaw),
            wrap_s16(toCenterYaw + turnSign * 0x1800),
        }

        local dropSy  = geoRng:range(0.82, 1.12) * dropScale
        local rampSz  = geoRng:range(1.75, 2.20)
        local rampLen = 500 * rampSz
        local gap     = geoRng:range(340, 450)
        local apexRad = 700

        for _, testYaw in ipairs(tryYaws) do
            local sfx, sfz = Setpieces.dir_from_yaw(testYaw)
            local predEndX = curX + sfx * rampLen
            local predEndY = curY - 250 * dropSy
            local predEndZ = curZ + sfz * rampLen
            local apexX    = predEndX + sfx * (gap + apexRad)
            local apexY    = predEndY - geoRng:range(40, 80)
            local apexZ    = predEndZ + sfz * (gap + apexRad)

            if Setpieces.in_arena_bounds(apexX, apexZ, 920)
               and ctx.is_space_clear(apexX, apexY, apexZ, apexRad + 60, -240, 240) then
                chosenSeg = { yaw = testYaw, apexX = apexX, apexY = apexY, apexZ = apexZ }
                break
            end
        end

        if not chosenSeg then
            local sfx, sfz = Setpieces.dir_from_yaw(toCenterYaw)
            chosenSeg = {
                yaw   = toCenterYaw,
                apexX = curX + sfx * (rampLen + gap + apexRad),
                apexY = curY - 250 * dropSy - 50,
                apexZ = curZ + sfz * (rampLen + gap + apexRad),
            }
        end

        yaw = chosenSeg.yaw
        local sfx, sfz, srx, srz = Setpieces.basis_from_yaw(yaw)
        local rEndX, rEndY, rEndZ = Setpieces.spawn_ramp_down(ctx, curX, curY, curZ, 1.72, dropSy, rampSz, yaw, { slide = true })
        ctx.add_main_coin_line(curX + sfx * 110, curY + 30, curZ + sfz * 110, rEndX, rEndY + 40, rEndZ, 5, 25)

        local apexX, apexY, apexZ = chosenSeg.apexX, chosenSeg.apexY, chosenSeg.apexZ
        ctx.spawn_octa(apexX, apexY, apexZ, apexRad / 260.0, 3.4, yaw)
        ctx.add_detour_spot(apexX, apexY, apexZ, 340, true)
        ctx.add_main_coin_line(rEndX, rEndY + 45, rEndZ, apexX - sfx * 460, apexY + 50, apexZ - sfz * 460, 4, 95)

        if seg >= 2 then ctx.register_poi(apexX, apexY + 210, apexZ, "Apex #" .. tostring(seg), 5) end
        if seg == 1 and ctx.register_wing_launch then
            ctx.register_wing_launch(apexX, apexY, apexZ, yaw, "Primera Curva")
        end

        local dSign = (seg % 2 == 1) and turnSign or -turnSign
        local sideX = apexX + srx * (dSign * 1360)
        local sideZ = apexZ + srz * (dSign * 1360)
        if Setpieces.in_arena_bounds(sideX, sideZ, 680)
           and ctx.is_space_clear(sideX, apexY, sideZ, 520, -240, 240) then
            ctx.spawn_octa(sideX, apexY, sideZ, 2.05, 2.8, yaw)
            ctx.add_detour_spot(sideX, apexY, sideZ, 360, true)
            Setpieces.connect_bridge(
                ctx,
                apexX + srx * (dSign * (apexRad - 30)), apexY, apexZ + srz * (dSign * (apexRad - 30)),
                sideX - srx * (dSign * 490), apexY, sideZ - srz * (dSign * 490),
                380, { overlap = 65 }
            )
            local lbl = detourNames[((seg - 1) % #detourNames) + 1]
            ctx.register_poi(sideX, apexY + 215, sideZ, lbl, 9)
            if seg % 2 == 1 then ctx.register_red_coin_hint(sideX, apexY + 115, sideZ, lbl, 9)
            else ctx.register_secret_hint(sideX, apexY + 125, sideZ, lbl, 9); ctx.queue_enemy(sideX, apexY, sideZ, 1.4, "ground") end
            if not linkPlaced and seg == 2 then
                linkPlaced = true
                offer_link_anchor(ctx, sideX, apexY, sideZ, wrap_s16(yaw + 0x8000), "sky_gate", "Atajo Enlazado del Circuito")
            end
        end

        if seg % 2 == 0 then ctx.queue_enemy(apexX, apexY, apexZ, 1.4, "ground") end

        local nextTurn = geoRng:chance(0.65) and turnSign or -turnSign
        if math.abs(apexX) > 4400 or math.abs(apexZ) > 4400 then
            local diff = wrap_s16(atan2s(-apexZ, -apexX) - yaw)
            nextTurn = (diff >= 0) and 1 or -1
        end
        yaw = wrap_s16(yaw + nextTurn * geoRng:pick({ 0x1A00, 0x2200, 0x2A00 }))
        local nfx, nfz = Setpieces.dir_from_yaw(yaw)
        curX, curY, curZ = apexX + nfx * (apexRad - 20), apexY, apexZ + nfz * (apexRad - 20)
    end

    local ffx, ffz = Setpieces.dir_from_yaw(yaw)
    local boostLen = 1020
    Setpieces.connect_bridge(ctx, curX, curY, curZ, curX + ffx * boostLen, curY, curZ + ffz * boostLen, 520, { overlap = 45 })
    local launchX, launchY, launchZ = Setpieces.spawn_ramp_up(ctx, curX + ffx * boostLen, curY, curZ + ffz * boostLen, 1.65, 1.05, 1.55, yaw, { slide = false })

    local metaDist = hints.wantBoss and 1550 or 940
    local metaX = clamp_val(launchX + ffx * metaDist, -5800, 5800)
    local metaY = launchY - 25
    local metaZ = clamp_val(launchZ + ffz * metaDist, -5800, 5800)

    if hints.wantBoss and (not ctx.bossArenaPlaced) then
        ctx.bossArenaPlaced = true
        local bossYaw = wrap_s16(yaw + 0x8000)
        local arena = Setpieces.spawn_boss_bastion(ctx, geoRng, metaX, metaY, metaZ, bossYaw, {
            allowMountainSummit = false, label = "Meta del Soberano", bossKind = hints.bossKind,
        })
        Setpieces.spawn_grand_altar(ctx, geoRng, arena.x, arena.y, arena.z, bossYaw)
    else
        ctx.spawn_octa(metaX, metaY, metaZ, 3.0, 4.2, yaw)
        ctx.add_detour_spot(metaX, metaY, metaZ, 440, true)
        ctx.queue_enemy(metaX - ffx * 220, metaY, metaZ - ffz * 220, 1.5, "ground")
        ctx.register_star_spot(1, metaX, metaY + 220, metaZ, "Meta del Circuito")
    end
    ctx.add_main_coin_line(launchX, launchY + 45, launchZ, metaX - ffx * 420, metaY + 55, metaZ - ffz * 420, 5, 95)
end

return M
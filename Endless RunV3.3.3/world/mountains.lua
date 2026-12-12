-- world/mountains.lua
-- Generador procedural de montanas v3 (Fix 1.7):
-- 5 perfiles geometricos (circle, hex, pent, square, tri), nucleo solido sellado,
-- remate superior al ras (0 paredes sobresaliendo sobre cumbre/jefe), adaptacion de escala
-- a inf_boss_arena, crater nadable con secreto, laguna contenida, multiples cuevas/puentes,
-- zonas planas de reposo, bolas con fisica libre y teleportes a santuarios inaccesibles.

local M = {}

local PRNGMod   = nil
local Objects   = nil
local Setpieces = nil

local HELIX_Q       = 0.88
local HELIX_RISE    = 600.0
local HELIX_RIN0    = 1500.0
local HELIX_ROUT0   = 2260.0
local HELIX_RMID0   = 1880.0
local SUMMIT_REF_R  = 1480.0
local BOSS_SUMMIT_R = 2220.0 -- Abraza holgadamente inf_boss_arena (R=2040)

local boulderIdSeq = 0
local warpIdSeq    = 0

function M.init(prngModule, objectsModule, setpiecesModule)
    PRNGMod   = prngModule
    Objects   = objectsModule
    Setpieces = setpiecesModule
end

function M.reset_seqs()
    boulderIdSeq = 0
    warpIdSeq    = 0
end

local function wrap_s16(a)
    return PRNGMod.wrap_s16(a)
end

local function clamp_val(v, lo, hi)
    return PRNGMod.clamp_val(v, lo, hi)
end

local function dist2d(ax, az, bx, bz)
    local dx, dz = bx - ax, bz - az
    return math.sqrt(dx * dx + dz * dz)
end

local function clamp_to_bounds(x, z, bounds, margin)
    local m = margin or 540
    local lim = (Setpieces.ARENA_SAFE_LIMIT or 7850) - m
    local minX, maxX = -lim, lim
    local minZ, maxZ = -lim, lim
    if bounds then
        minX = math.max(minX, (bounds.minX or -lim) + m)
        maxX = math.min(maxX, (bounds.maxX or  lim) - m)
        minZ = math.max(minZ, (bounds.minZ or -lim) + m)
        maxZ = math.min(maxZ, (bounds.maxZ or  lim) - m)
        if minX > maxX then minX, maxX = (minX + maxX) * 0.5, (minX + maxX) * 0.5 end
        if minZ > maxZ then minZ, maxZ = (minZ + maxZ) * 0.5, (minZ + maxZ) * 0.5 end
    end
    return clamp_val(x, minX, maxX), clamp_val(z, minZ, maxZ)
end

-- Transformacion exacta local -> mundo de SM64 para oFaceAngleYaw
local function local_to_world(cx, cy, cz, yaw, sx, sy, sz, lx, ly, lz)
    local rad = (wrap_s16(yaw) / 32768.0) * math.pi
    local c, s = math.cos(rad), math.sin(rad)
    local wx = cx + (lx * sx) * c + (lz * sz) * s
    local wy = cy + (ly * sy)
    local wz = cz - (lx * sx) * s + (lz * sz) * c
    return wx, wy, wz
end

local function sample_sector_road(sec, k, rFrac)
    local frac = clamp_val(k / 4.0, 0.0, 1.0)
    local ang  = frac * (math.pi * 0.5)
    local qk   = HELIX_Q ^ frac
    local rLoc = (rFrac or HELIX_RMID0) * qk
    local lx   = math.cos(ang) * rLoc
    local lz   = math.sin(ang) * rLoc
    local ly   = frac * HELIX_RISE
    return local_to_world(sec.cx, sec.y, sec.cz, sec.yaw, sec.s, sec.sy, sec.s, lx, ly, lz)
end

local function tree_kind_for_mat(mat)
    if mat == Objects.MAT_ICE  then return "tree_snow" end
    if mat == Objects.MAT_SAND then return "tree_palm" end
    return "tree_bubbly"
end

local function flat_summit_anim_for_mat(mat)
    if mat == Objects.MAT_STONE then return 1 end
    if mat == Objects.MAT_ICE   then return 6 end
    if mat == Objects.MAT_SAND  then return 7 end
    if mat == Objects.MAT_LAVA  then return 8 end
    return 0
end

local function register_cave_poi(ctx, x, y, z, label, protR, protH)
    if ctx.register_cave_star_spot then
        ctx.register_cave_star_spot(x, y, z, label)
    else
        ctx.register_poi(x, y, z, label, 11)
    end
    if ctx.reserve_protected_box then
        ctx.reserve_protected_box(x, y - 80, z, protR or 520, protH or 460)
    end
    ctx.register_secret_hint(x, y, z, label, 10)
end

-- ============================================================
-- CONECTOR DE CAMINO TALLADO (inf_mtn_road) PARA TERRENO Y ACCESOS
-- ============================================================
function M.connect_mtn_road(ctx, x1, y1, z1, x2, y2, z2, width, opts)
    opts = opts or {}
    local lowX, lowY, lowZ, highX, highY, highZ
    if y2 >= y1 then
        lowX, lowY, lowZ, highX, highY, highZ = x1, y1, z1, x2, y2, z2
    else
        lowX, lowY, lowZ, highX, highY, highZ = x2, y2, z2, x1, y1, z1
    end

    local dx, dz, dy = highX - lowX, highZ - lowZ, highY - lowY
    local horiz = math.sqrt(dx * dx + dz * dz)
    if horiz < 120 then return nil end

    if dy < 18 then
        return Setpieces.connect_bridge(ctx, x1, y1, z1, x2, y2, z2, width or 540, opts)
    end

    local minHoriz = opts.allowSteep and (dy * 1.85) or (dy * 2.25)
    local ux, uz = dx / horiz, dz / horiz
    if horiz < minHoriz then
        local extra = minHoriz - horiz
        lowX = lowX - ux * extra
        lowZ = lowZ - uz * extra
        horiz = minHoriz
    end

    local yaw = atan2s(dz, dx)
    local botOv = opts.botOverlap or 28
    local topOv = opts.topOverlap or 28
    local pLowX, pLowZ   = lowX - ux * botOv, lowZ - uz * botOv
    local pHighX, pHighZ = highX + ux * topOv, highZ + uz * topOv
    local totalLen = horiz + botOv + topOv

    local sx = (width or 560) / 500.0
    local sy = (dy + 2.0) / 250.0
    local sz = totalLen / 1000.0
    local surf = opts.slide and Objects.SURF_SLIDE or (opts.surface or Objects.SURF_DEFAULT)

    if ctx.spawn_mtn_road then
        return ctx.spawn_mtn_road(
            (pLowX + pHighX) * 0.5, lowY + 4.0, (pLowZ + pHighZ) * 0.5,
            sx, sy, sz, yaw, surf, opts.material
        )
    end
    return Setpieces.connect_ramp(ctx, lowX, lowY, lowZ, highX, highY, highZ, width or 560, opts)
end

-- ============================================================
-- BOLAS DE HIERRO CON FISICA LIBRE + PEDESTALES DE TELEPORTE BIDIRECCIONAL
-- ============================================================
local function spawn_rolling_boulder(pts, phase, pauseTicks, roadHalfW)
    if not Objects.id_bhvInfMtnBoulder or not pts or #pts < 2 then return nil end
    local mdl = E_MODEL_BOWLING_BALL or E_MODEL_BLACK_BOBOMB
    if not mdl then return nil end

    boulderIdSeq = boulderIdSeq + 1
    local bid = boulderIdSeq
    Objects.boulderData[bid] = {
        id         = bid,
        buildId    = Objects.activeBuildId,
        pts        = pts,
        phase      = phase or 25,
        pauseTicks = pauseTicks or 60,
        roadHalfW  = roadHalfW or 330,
        scale      = 1.05,
    }
    return spawn_non_sync_object(Objects.id_bhvInfMtnBoulder, mdl, pts[1].x, pts[1].y + 280, pts[1].z, function(o)
        o.oBehParams = bid
        Objects.track_local_obj(o, "boulder", true)
    end)
end

local function spawn_warp_pedestal(ax, ay, az, bx, by, bz, destYaw)
    if not Objects.id_bhvInfMtnWarp then return nil end
    warpIdSeq = warpIdSeq + 1
    local wid = warpIdSeq
    Objects.mtnWarpData[wid] = {
        destX = bx, destY = by, destZ = bz, destYaw = destYaw,
    }
    local mdl = E_MODEL_PURPLE_SWITCH or E_MODEL_SPARKLES
    return spawn_non_sync_object(Objects.id_bhvInfMtnWarp, mdl, ax, ay + 6, az, function(o)
        o.oBehParams = wid
        Objects.track_local_obj(o, "mtn_warp")
    end)
end

-- Construye un santuario secreto flotante INACCESIBLE a pie y lo enlaza desde una alcoba/rincon
local function build_secret_warp_sanctuary(ctx, geoRng, alcoveX, alcoveY, alcoveZ, alcoveYaw, mtnCx, mtnCz, mtnOuterR, targetY, mat)
    local outDir = wrap_s16(alcoveYaw + geoRng:pick({ 0x2800, -0x2800 }))
    local ox, oz = Setpieces.dir_from_yaw(outDir)
    local dist   = mtnOuterR + 2100
    local islX, islZ = mtnCx + ox * dist, mtnCz + oz * dist
    local islY = clamp_val(targetY + geoRng:range(380, 720), -400, 3900)

    if not Setpieces.in_arena_bounds(islX, islZ, 950) then
        outDir = wrap_s16(atan2s(-mtnCz, -mtnCx))
        ox, oz = Setpieces.dir_from_yaw(outDir)
        islX, islZ = clamp_val(mtnCx + ox * dist, -6600, 6600), clamp_val(mtnCz + oz * dist, -6600, 6600)
    end
    if not ctx.is_space_clear(islX, islY, islZ, 860, -450, 520) then
        return nil
    end

    -- Santuario celeste aislado (sin puente -> solo accesible por el teleporte secreto o Wing Cap)
    ctx.spawn_octa(islX, islY, islZ, 2.85, 3.6, outDir, nil, Objects.MAT_STONE)
    local fx, fz, rx, rz = Setpieces.basis_from_yaw(outDir)
    ctx.spawn_pillar(islX + rx * 480, islY, islZ + rz * 480, 0.72, 0.75, outDir, nil, Objects.MAT_STONE)
    ctx.spawn_pillar(islX - rx * 480, islY, islZ - rz * 480, 0.72, 0.75, outDir, nil, Objects.MAT_STONE)
    ctx.queue_prop(islX + fx * 380, islY, islZ + fz * 380, tree_kind_for_mat(mat), outDir)

    -- Pedestal de ida en la alcoba apartada + pedestal de retorno en el santuario
    local padRetX, padRetZ = islX - fx * 360, islZ - fz * 360
    spawn_warp_pedestal(alcoveX, alcoveY, alcoveZ, padRetX, islY, padRetZ, outDir)
    spawn_warp_pedestal(padRetX, islY, padRetZ, alcoveX, alcoveY, alcoveZ, wrap_s16(alcoveYaw + 0x8000))

    -- Recompensa de exploracion garantizada
    if ctx.register_cave_star_spot then
        ctx.register_cave_star_spot(islX + fx * 120, islY + 215, islZ + fz * 120, "Santuario Oculto del Portal")
    else
        ctx.register_poi(islX + fx * 120, islY + 215, islZ + fz * 120, "Santuario Oculto del Portal", 11)
    end
    ctx.register_red_coin_hint(islX - rx * 260, islY + 115, islZ - rz * 260, "Santuario del Portal", 9)
    return { x = islX, y = islY, z = islZ }
end

-- ============================================================
-- CUENCA DE LAGUNA CONTENIDA (NUNCA AGUA FLOTANDO FUERA DEL TERRENO)
-- ============================================================
local function build_contained_lagoon(ctx, geoRng, lagX, baseY, lagZ, wfYaw, bounds)
    lagX, lagZ = clamp_to_bounds(lagX, lagZ, bounds, 1180)
    local lagFloorY = baseY - 290
    local lagWaterY = baseY - 58

    -- Fondo solido de arena
    ctx.spawn_octa(lagX, lagFloorY, lagZ, 4.7, 3.2, wfYaw, Objects.SURF_SAND, Objects.MAT_SAND)

    -- Anillo de orillas rocosas/arena envolviendo el agua (7 de 8 tramos; 1 abierto hacia la cascada)
    local bankR = 1140
    for i = 0, 7 do
        local ang = wrap_s16(wfYaw + i * 0x2000)
        if i ~= 4 then -- Dejar frente hacia la cascada abierto para recibir el chorro
            local bx, bz = Setpieces.dir_from_yaw(ang)
            ctx.spawn_octa(lagX + bx * bankR, baseY - 4, lagZ + bz * bankR, 2.25, 4.4, ang, Objects.SURF_SAND, Objects.MAT_SAND)
        end
    end

    -- Plano de agua estrictamente contenido DENTRO de las orillas (1820x1820 < 2*1140)
    Setpieces.spawn_local_water_pool(ctx, lagX, lagWaterY, lagZ, 1820, 1820, wfYaw, Objects.WATER_COASTAL)
    if Objects.register_swimmable_pool then
        Objects.register_swimmable_pool(lagX, lagZ, 940, lagWaterY, lagFloorY)
    end

    -- Puente de madera cruzando sobre la laguna contenida
    local _, _, rx, rz = Setpieces.basis_from_yaw(wfYaw)
    Setpieces.connect_bridge(ctx, lagX - rx * 1020, baseY + 6, lagZ - rz * 1020, lagX + rx * 1020, baseY + 6, lagZ + rz * 1020, 440)
    ctx.register_red_coin_hint(lagX, baseY + 135, lagZ, "Puente de la Laguna", 9)

    if ctx.register_lagoon_basin then
        ctx.register_lagoon_basin(lagX, lagWaterY, lagZ, lagFloorY)
    end
    ctx.register_secret_hint(lagX, lagFloorY + 125, lagZ, "Fondo de la Laguna", 10)
    return { x = lagX, waterY = lagWaterY, z = lagZ, floorY = lagFloorY }
end

-- ============================================================
-- CUEVA LATERAL ESCALADA AL TAMANO DE LA MONTANA (100% DESPEJADA)
-- ============================================================
local function spawn_flank_cave(ctx, x, y, z, outYaw, scale, mat, label, isWarpAlcove)
    if not ctx.spawn_mountain_cave then return nil end
    local fx, fz = Setpieces.dir_from_yaw(outYaw)
    -- Empujar la cueva hacia afuera para que su boca +Z quede 100% abierta y sin paredes delante
    local cx, cz = x + fx * (220 * scale), z + fz * (220 * scale)
    ctx.spawn_mountain_cave(cx, y, cz, scale, scale, scale, outYaw, mat)

    -- Terraza de acceso frente a la boca
    local lipX, lipZ = cx + fx * (520 * scale), cz + fz * (520 * scale)
    ctx.spawn_octa(lipX, y - 4, lipZ, 1.55 * scale, 3.2, outYaw, nil, Objects.MAT_STONE)

    local inX, inY, inZ = cx - fx * (120 * scale), y + 175, cz - fz * (120 * scale)
    if not isWarpAlcove then
        register_cave_poi(ctx, inX, inY, inZ, label or "Gruta de la Ladera", math.floor(460 * scale), math.floor(440 * scale))
    else
        if ctx.reserve_protected_box then
            ctx.reserve_protected_box(inX, y - 40, inZ, math.floor(460 * scale), math.floor(440 * scale))
        end
    end
    return { x = inX, y = y, z = inZ, lipX = lipX, lipZ = lipZ, yaw = outYaw }
end

-- ============================================================
-- CUMBRE MODULAR COMPARTIDA (MESETA / PICO / CRATER NADABLE)
-- ============================================================
local function build_summit_cap(ctx, cx, summitY, cz, sumRealR, maxDrop, sumYaw, summitMode, mat, opts)
    local sumScaleXZ = clamp_val(sumRealR / SUMMIT_REF_R, 0.72, 1.65)
    local actualR    = SUMMIT_REF_R * sumScaleXZ
    local sumScaleY  = clamp_val(maxDrop / 1250.0, 0.55, 2.60)

    local sumColCode, sumAnimState
    if summitMode == "peak" then
        sumColCode   = Objects.SUMMIT_PEAK
        sumAnimState = (mat == Objects.MAT_ICE) and 3 or 2
    elseif summitMode == "crater" then
        sumColCode   = Objects.SUMMIT_CRATER
        sumAnimState = (mat == Objects.MAT_SAND) and 5 or 4
    else
        sumColCode   = Objects.SUMMIT_FLAT
        sumAnimState = flat_summit_anim_for_mat(mat)
    end

    if ctx.spawn_mtn_summit then
        ctx.spawn_mtn_summit(cx, summitY, cz, sumScaleXZ, sumScaleY, sumScaleXZ, sumYaw, sumColCode, sumAnimState)
    else
        ctx.spawn_octa(cx, summitY, cz, actualR / 260.0, 5.0, sumYaw, nil, mat)
    end

    -- Crater nadable real + secreto sumergido en el fondo
    if summitMode == "crater" then
        local waterY = summitY - 55 * sumScaleY
        local floorY = summitY - 420 * sumScaleY
        local poolR  = 760 * sumScaleXZ
        if Objects.register_swimmable_pool then
            Objects.register_swimmable_pool(cx, cz, poolR, waterY, floorY)
        end
        ctx.register_secret_hint(cx, floorY + 95, cz, "Fondo del Crater", 10)
    elseif not opts.forBossSummit then
        local t1x, t1y, t1z = local_to_world(cx, summitY, cz, sumYaw, sumScaleXZ, 1, sumScaleXZ, 720, 0, 520)
        ctx.queue_prop(t1x, t1y, t1z, tree_kind_for_mat(mat), sumYaw)
    end

    local starX, starY, starZ = cx, summitY + 225, cz
    if summitMode == "peak" then
        starX, starY, starZ = local_to_world(cx, summitY, cz, sumYaw, sumScaleXZ, 1, sumScaleXZ, 620, 225, 620)
    elseif summitMode == "crater" then
        starX, starY, starZ = cx, summitY + 135, cz
    end

    return {
        scaleXZ = sumScaleXZ, scaleY = sumScaleY, radius = actualR,
        starX = starX, starY = starY, starZ = starZ,
    }
end

-- ============================================================
-- PERFIL 1: ESPIRAL CIRCULAR (inf_mtn_helix + inf_mtn_wf_gorge + remate superior)
-- ============================================================
local function build_circle_mountain(ctx, geoRng, cx, baseY, cz, baseYaw, paradigm, summitMode, mat, opts)
    local bounds   = opts.bounds
    local hints    = ctx.macroHints or {}
    local isBoss   = (opts.forBossSummit == true)
    local treeKind = tree_kind_for_mat(mat)

    local numSectors, S0, sy
    if isBoss then
        -- Escala invertida desde inf_boss_arena (R=2040 -> cumbre R=2220)
        if paradigm == "bob" or paradigm == "thi" then
            numSectors = 3
            S0         = 2.10
            sy         = 1.24
        else
            numSectors = 4
            S0         = 2.34
            sy         = 1.20
        end
    elseif paradigm == "bob" then
        numSectors = opts.sectors or (geoRng:chance(0.45) and 5 or 4)
        S0         = opts.baseScale or geoRng:range(1.24, 1.40)
        sy         = geoRng:range(0.96, 1.12)
    elseif paradigm == "thi" then
        numSectors = opts.sectors or 4
        S0         = opts.baseScale or geoRng:range(1.22, 1.38)
        sy         = geoRng:range(0.95, 1.08)
    elseif paradigm == "ccm" then
        numSectors = opts.sectors or (geoRng:chance(0.50) and 6 or 5)
        S0         = opts.baseScale or geoRng:range(1.40, 1.56)
        sy         = geoRng:range(1.06, 1.18)
    else -- ttm
        numSectors = opts.sectors or (geoRng:chance(0.55) and 6 or 5)
        S0         = opts.baseScale or geoRng:range(1.38, 1.54)
        sy         = geoRng:range(1.04, 1.18)
    end

    local safeMargin = math.min(2850, math.floor(HELIX_ROUT0 * S0 * 0.78))
    cx, cz = clamp_to_bounds(cx, cz, bounds, safeMargin)

    -- Garganta de cascada excavada dentro de un sector intermedio (nunca en el ultimo de remate)
    local wantGorge = (opts.allowWaterfall ~= false)
        and (paradigm == "ttm" or paradigm == "thi" or paradigm == "ccm" or hints.wantWingCap or geoRng:chance(0.80))
    local gorgeIdx = nil
    if wantGorge and numSectors >= 3 then
        gorgeIdx = (numSectors >= 5) and geoRng:pick({ 1, 2 }) or 1
    end

    -- 1) Nucleo solido inferior (sella el corazon hueco en la base, estrictamente debajo de la cueva)
    if ctx.spawn_mtn_core then
        local coreTopY = baseY + math.floor(540 * sy)
        local coreR    = 1120 * S0
        local coreSx   = clamp_val(coreR / 1140.0, 0.85, 2.15)
        local coreSy   = clamp_val((coreTopY - (baseY - 1650)) / 1000.0, 1.40, 2.80)
        ctx.spawn_mtn_core(cx, coreTopY, cz, coreSx, coreSy, coreSx, baseYaw, nil, mat)
    end

    -- 2) Ensamblar los N sectores continuos
    local sectors, roadSamples, caves = {}, {}, {}
    local gorgeInfo, warpAlcove = nil, nil
    local caveScale = clamp_val(0.95 + S0 * 0.25, 1.12, 1.55)

    for n = 0, numSectors - 1 do
        local sn      = S0 * (HELIX_Q ^ n)
        local yn      = baseY + n * (HELIX_RISE * sy)
        local yawn    = wrap_s16(baseYaw - n * 0x4000)
        local isLast  = (n == numSectors - 1)
        local isGorge = (gorgeIdx == n) and (not isLast)

        local secSurf = Objects.SURF_DEFAULT
        if isLast then
            secSurf = Objects.SURF_TOP
        elseif mat == Objects.MAT_ICE then
            secSurf = (paradigm == "ccm" and (n % 2 == 0) and (not isGorge)) and Objects.SURF_SLIDE or Objects.SURF_ICE
        elseif paradigm == "ccm" and (n % 2 == 0) and (not isGorge) then
            secSurf = Objects.SURF_SLIDE
        end

        local sec = {
            index = n, cx = cx, y = yn, cz = cz,
            yaw = yawn, s = sn, sy = sy,
            isGorge = isGorge, isLast = isLast, surf = secSurf,
        }

        if isGorge and ctx.spawn_mtn_wf_gorge then
            ctx.spawn_mtn_wf_gorge(cx, yn, cz, sn, sy, sn, yawn, mat)

            local wfTopX, wfTopY, wfTopZ = local_to_world(cx, yn, cz, yawn, sn, sy, sn, 713, 818, 713)
            local wfBottomY = (paradigm == "bob" or paradigm == "thi") and (baseY - 210) or (baseY - 760)
            local wfYaw     = wrap_s16(yawn + 0x2000)
            if ctx.spawn_waterfall then
                local wfSx = 1.24 * sn
                local wfSy = clamp_val((wfTopY - wfBottomY) / 1000.0, 0.85, 4.40)
                ctx.spawn_waterfall(wfTopX, wfBottomY, wfTopZ, wfSx, wfSy, wfYaw)
            end

            local caveX, caveY, caveZ = local_to_world(cx, yn, cz, yawn, sn, sy, sn, 310, 220, 310)
            local wfDirX, wfDirZ      = Setpieces.dir_from_yaw(wfYaw)
            local lagoonInfo = nil
            if paradigm == "bob" then
                local lagDist = 2480 * S0
                lagoonInfo = build_contained_lagoon(ctx, geoRng, cx + wfDirX * lagDist, baseY, cz + wfDirZ * lagDist, wfYaw, bounds)
            end

            register_cave_poi(ctx, caveX, caveY + 165, caveZ, "Gruta tras la Cascada", math.floor(420 * sn), math.floor(460 * sy))
            if ctx.register_wing_target then
                ctx.register_wing_target(caveX, caveY + 175, caveZ, "waterfall_cave", "Gruta tras la Cascada")
            end
            table.insert(caves, { x = caveX, y = caveY + 165, z = caveZ, label = "Gruta tras la Cascada" })

            gorgeInfo = {
                sector = n, yaw = wfYaw,
                caveX = caveX, caveY = caveY + 165, caveZ = caveZ,
                ceilY = yn + 720 * sy, lagoon = lagoonInfo,
            }
        elseif ctx.spawn_mtn_helix then
            ctx.spawn_mtn_helix(cx, yn, cz, sn, sy, sn, yawn, secSurf, mat, isLast)
        end

        table.insert(sectors, sec)

        local p0x, p0y, p0z = sample_sector_road(sec, 0)
        local p2x, p2y, p2z = sample_sector_road(sec, 2, isGorge and 1770 or HELIX_RMID0)
        table.insert(roadSamples, { x = p0x, y = p0y, z = p0z, sec = n })
        table.insert(roadSamples, { x = p2x, y = p2y, z = p2z, sec = n })

        -- Zona plana grande de reposo + puente mirador en un sector intermedio no-garganta
        if (not isGorge) and (not isLast) and n >= 1 then
            if n == 2 or (n == 1 and gorgeIdx ~= 1) then
                -- Explanada amplia tangente al borde exterior (zona de reposo con arboles/cueva lateral)
                local outYaw = wrap_s16(yawn + 0x2000)
                local ox, oz = Setpieces.dir_from_yaw(outYaw)
                local edgeX, edgeY, edgeZ = sample_sector_road(sec, 2, HELIX_ROUT0)
                local restX, restZ = edgeX + ox * 720, edgeZ + oz * 720
                if Setpieces.in_arena_bounds(restX, restZ, 880) then
                    ctx.spawn_octa(restX, edgeY - 2, restZ, 2.85, 5.0, outYaw, nil, mat)
                    ctx.queue_prop(restX + ox * 240, edgeY, restZ + oz * 240, treeKind, outYaw)
                    ctx.register_poi(restX, edgeY + 215, restZ, "Explanada de Reposo #" .. tostring(n), 8)
                    ctx.queue_enemy(restX, edgeY, restZ, 1.4, "ground")
                    -- Segunda cueva o alcoba de teleporte en montanas medianas/grandes
                    if #caves < 2 and (numSectors >= 4 or isBoss) then
                        local sideYaw = wrap_s16(outYaw + 0x4000)
                        local sxD, szD = Setpieces.dir_from_yaw(sideYaw)
                        local fc = spawn_flank_cave(ctx, restX + sxD * 340, edgeY, restZ + szD * 340, sideYaw, caveScale, mat, "Cueva del Mirador", false)
                        if fc then table.insert(caves, { x = fc.x, y = fc.y + 165, z = fc.z, label = "Cueva del Mirador" }) end
                    elseif not warpAlcove then
                        warpAlcove = { x = restX + ox * 420, y = edgeY, z = restZ + oz * 420, yaw = outYaw }
                    end
                end
            elseif n == 3 then
                -- Segundo puente elevado hacia un promontorio panoramico separado (aire libre real)
                local outYaw = wrap_s16(yawn + 0x2000)
                local ox, oz = Setpieces.dir_from_yaw(outYaw)
                local edgeX, edgeY, edgeZ = sample_sector_road(sec, 2, HELIX_ROUT0)
                local promX, promZ = edgeX + ox * 1780, edgeZ + oz * 1780
                if Setpieces.in_arena_bounds(promX, promZ, 840) and ctx.is_space_clear(promX, edgeY, promZ, 680, -360, 420) then
                    ctx.spawn_octa(promX, edgeY, promZ, 2.25, 3.6, outYaw, nil, Objects.MAT_STONE)
                    Setpieces.connect_bridge(ctx, edgeX + ox * 40, edgeY, edgeZ + oz * 40, promX - ox * 520, edgeY, promZ - oz * 520, 380, { overlap = 90 })
                    ctx.register_poi(promX, edgeY + 215, promZ, "Promontorio del Puente", 9)
                    ctx.register_red_coin_hint(promX, edgeY + 120, promZ, "Promontorio Alto", 9)
                    if not warpAlcove then
                        warpAlcove = { x = promX + ox * 320, y = edgeY, z = promZ + oz * 320, yaw = outYaw }
                    end
                end
            end

            if n % 2 == 1 then
                ctx.register_red_coin_hint(p2x, p2y + 115, p2z, "Ladera #" .. tostring(n), 8)
            else
                ctx.queue_enemy(p2x, p2y, p2z, 1.4, "ground")
            end
            if geoRng:chance(0.50) then
                local tx, ty, tz = sample_sector_road(sec, 1, 2120)
                ctx.queue_prop(tx, ty, tz, treeKind, yawn)
            end
        end
    end

    -- 3) Cumbre modular perfectamente acoplada + UNA SOLA terraza de llegada (cero puentes en V!)
    local lastSec = sectors[#sectors]
    local endS    = S0 * (HELIX_Q ^ numSectors)
    local summitY = baseY + numSectors * (HELIX_RISE * sy)
    local exitX, exitY, exitZ = sample_sector_road(lastSec, 4)
    table.insert(roadSamples, { x = exitX, y = exitY, z = exitZ, sec = numSectors })

    local targetSumR = isBoss and BOSS_SUMMIT_R or math.max(1140, HELIX_RIN0 * endS * 1.04)
    local maxDrop    = numSectors * HELIX_RISE * sy
    if gorgeInfo then
        maxDrop = math.max(540, (summitY - gorgeInfo.ceilY) - 45)
    end
    local sumYaw = wrap_s16(lastSec.yaw - 0x2000)
    local sumInfo = build_summit_cap(ctx, cx, summitY, cz, targetSumR, maxDrop, sumYaw, summitMode, mat, opts)

    -- UNA sola plataforma de transicion al ras (-1u) en k=4 conectando salida del camino directo a la cumbre
    local exitYaw  = wrap_s16(lastSec.yaw - 0x4000)
    local landAng  = wrap_s16(exitYaw - 0x0B00)
    local lnRad    = (landAng / 32768.0) * math.pi
    local padR     = (HELIX_RMID0 * endS + sumInfo.radius * 0.86) * 0.5
    local padX     = cx + math.cos(lnRad) * padR
    local padZ     = cz - math.sin(lnRad) * padR
    local padScale = clamp_val((560 * endS) / 260.0, 1.65, 3.10)
    ctx.spawn_octa(padX, summitY - 1, padZ, padScale, 5.2, landAng, nil, Objects.MAT_STONE)

    -- 4) UNA sola terraza de entrada al pie de k=0 (al ras -1u, sin puente redundante)
    local plazaX, _, plazaZ = local_to_world(cx, baseY, cz, baseYaw, S0, 1, S0, HELIX_RMID0, 0, -430)
    plazaX, plazaZ = clamp_to_bounds(plazaX, plazaZ, bounds, 650)
    local entryScale = clamp_val((580 * S0) / 260.0, 2.25, 3.85)
    ctx.spawn_octa(plazaX, baseY - 1, plazaZ, entryScale, 5.0, baseYaw, nil, mat)
    ctx.queue_prop(plazaX + 260, baseY, plazaZ - 220, treeKind, baseYaw)

    -- 5) Bolas con fisica libre, nicho lateral de canon y teleporte a santuario inaccesible
    if (paradigm == "bob" or paradigm == "ttm") and #roadSamples >= 5 and geoRng:chance(0.70) then
        local revPts = {}
        local topIdx = math.min(#roadSamples, 7)
        for i = topIdx, 1, -1 do table.insert(revPts, roadSamples[i]) end
        local halfW = math.floor(380 * S0 * 0.82)
        spawn_rolling_boulder(revPts, 20, 58, halfW)
        if numSectors >= 4 then spawn_rolling_boulder(revPts, 145, 58, halfW) end
    end

    if not warpAlcove and #sectors >= 3 then
        local aSec = sectors[2]
        local outYaw = wrap_s16(aSec.yaw + 0x2000)
        local ox, oz = Setpieces.dir_from_yaw(outYaw)
        local ex, ey, ez = sample_sector_road(aSec, 3, HELIX_ROUT0)
        local ax, az = ex + ox * 480, ez + oz * 480
        if Setpieces.in_arena_bounds(ax, az, 720) then
            ctx.spawn_octa(ax, ey - 1, az, 1.65, 3.4, outYaw, nil, Objects.MAT_STONE)
            warpAlcove = { x = ax + ox * 140, y = ey, z = az + oz * 140, yaw = outYaw }
        end
    end
    if warpAlcove and geoRng:chance(0.80) then
        build_secret_warp_sanctuary(ctx, geoRng, warpAlcove.x, warpAlcove.y, warpAlcove.z, warpAlcove.yaw, cx, cz, HELIX_ROUT0 * S0, summitY - 400, mat)
    end

    -- Nicho lateral de canon
    if (paradigm == "bob" or paradigm == "ttm") and #sectors >= 3 and ctx.queue_aux_cannon and geoRng:chance(0.48) then
        local cSec = sectors[1]
        if not cSec.isGorge then
            local cBaseX, cBaseY, cBaseZ = sample_sector_road(cSec, 2, HELIX_ROUT0)
            local alcX, alcY, alcZ = local_to_world(cx, cSec.y, cz, cSec.yaw, cSec.s, cSec.sy, cSec.s, 2320, 300, 2320)
            if Setpieces.in_arena_bounds(alcX, alcZ, 780) then
                ctx.spawn_octa(alcX, alcY, alcZ, 2.35, 3.6, cSec.yaw, nil, Objects.MAT_STONE)
                Setpieces.connect_bridge(ctx, cBaseX, cBaseY, cBaseZ, alcX, alcY, alcZ, 420, { overlap = 90 })
                ctx.queue_aux_cannon(alcX, alcY, alcZ, wrap_s16(atan2s(cz - alcZ, cx - alcX) + 0x8000))
            end
        end
    end

    return {
        shape = "circle", baseR = HELIX_ROUT0 * S0,
        plazaX = plazaX, plazaZ = plazaZ, entryX = roadSamples[1].x, entryZ = roadSamples[1].z,
        summitY = summitY, sumYaw = sumYaw, sumInfo = sumInfo,
        gorgeInfo = gorgeInfo, caves = caves, sectors = sectors,
    }
end

-- ============================================================
-- PERFILES 2..5: MONTANAS POLIGONALES (hex, pent, square, tri) CON inf_mtn_seg
-- ============================================================
local function build_polygonal_mountain(ctx, geoRng, cx, baseY, cz, baseYaw, shape, paradigm, summitMode, mat, opts)
    local bounds   = opts.bounds
    local isBoss   = (opts.forBossSummit == true)
    local treeKind = tree_kind_for_mat(mat)

    local K = (shape == "tri" and 3) or (shape == "square" and 4) or (shape == "pent" and 5) or 6
    local cosHalf = math.cos(math.pi / K)
    local sinHalf = math.sin(math.pi / K)

    -- Apotema superior, paso por vuelta y numero de lados adaptados a jefe o estandar
    local A_top, dA_turn, numEdges, dyEdge
    if isBoss then
        A_top    = 2160.0
        dA_turn  = 780.0
        numEdges = (K == 4 and 4) or (K == 5 and 5) or 6
        dyEdge   = (K == 4 and 580) or (K == 5 and 540) or 480
    elseif paradigm == "bob" or paradigm == "thi" then
        A_top    = (K == 3 and 940.0) or 1240.0
        dA_turn  = 740.0
        numEdges = (K == 3 and 4) or (K == 4 and 5) or (K == 5 and 6) or 7
        dyEdge   = (K == 3 and 540) or (K == 4 and 500) or (K == 5 and 440) or 390
    else -- ttm / ccm
        A_top    = (K == 3 and 1020.0) or 1340.0
        dA_turn  = 780.0
        numEdges = (K == 3 and 5) or (K == 4 and 6) or (K == 5 and 7) or 8
        dyEdge   = (K == 3 and 560) or (K == 4 and 520) or (K == 5 and 460) or 410
    end

    local dA_edge = dA_turn / K
    local A_base  = A_top + numEdges * dA_edge
    local R_base  = A_base / cosHalf
    local roadW   = isBoss and 840.0 or 760.0
    local roadSx  = roadW / 760.0
    local maxExt  = R_base + roadW

    local safeMargin = math.min(2850, math.floor(maxExt * 0.72))
    cx, cz = clamp_to_bounds(cx, cz, bounds, safeMargin)

    -- 1) Nucleo solido inferior (sella el corazon interior debajo del nivel de cuevas)
    if ctx.spawn_mtn_core then
        local coreTopY = baseY + math.floor(dyEdge * 1.15)
        local coreSx   = clamp_val((A_base * 0.88) / 1140.0, 0.90, 2.35)
        local coreSy   = clamp_val((coreTopY - (baseY - 1650)) / 1000.0, 1.40, 2.80)
        ctx.spawn_mtn_core(cx, coreTopY, cz, coreSx, coreSy, coreSx, baseYaw, nil, mat)
    end

    -- 2) Calcular vertices V_0 .. V_numEdges en espiral poligonal (theta creciente -> +X de inf_mtn_seg mira AFUERA!)
    local baseAng = (wrap_s16(baseYaw) / 32768.0) * math.pi
    local stepRad = (2.0 * math.pi) / K
    local verts   = {}
    for i = 0, numEdges do
        local Ai    = A_base - i * dA_edge
        local Ri    = Ai / cosHalf
        local theta = baseAng + i * stepRad
        verts[i] = {
            x = cx + math.cos(theta) * Ri,
            y = baseY + i * dyEdge,
            z = cz + math.sin(theta) * Ri,
            A = Ai, R = Ri, theta = theta,
        }
    end

    -- Elegir tramo de garganta de cascada (un lado intermedio con puente + cueva + cortina de agua)
    local gorgeEdgeIdx = nil
    if (opts.allowWaterfall ~= false) and numEdges >= 4 then
        gorgeEdgeIdx = math.min(numEdges - 2, math.max(1, math.floor(numEdges * 0.40)))
    end

    local roadSamples, caves = {}, {}
    local gorgeInfo, warpAlcove = nil, nil
    local caveScale = clamp_val(1.05 + (maxExt / 4200.0) * 0.35, 1.15, 1.52)

    -- 3) Colocar cada tramo recto (inf_mtn_seg) y cada terraza de esquina (inf_octa)
    for i = 0, numEdges - 1 do
        local va, vb  = verts[i], verts[i + 1]
        local isLast  = (i == numEdges - 1)
        local isGorge = (gorgeEdgeIdx == i) and (not isLast)

        local dx, dz  = vb.x - va.x, vb.z - va.z
        local edgeLen = math.max(400.0, math.sqrt(dx * dx + dz * dz))
        local edgeYaw = wrap_s16(atan2s(dz, dx))
        local midX, midZ = (va.x + vb.x) * 0.5, (va.z + vb.z) * 0.5
        -- Vector outward (+X local de inf_mtn_seg)
        local radYaw  = (edgeYaw / 32768.0) * math.pi
        local outX, outZ = math.cos(radYaw), -math.sin(radYaw)
        local outYaw  = wrap_s16(atan2s(outZ, outX))

        local roadMidX = midX + outX * (roadW * 0.5)
        local roadMidY = (va.y + vb.y) * 0.5
        local roadMidZ = midZ + outZ * (roadW * 0.5)
        table.insert(roadSamples, { x = va.x + outX * (roadW * 0.5), y = va.y, z = va.z + outZ * (roadW * 0.5) })
        table.insert(roadSamples, { x = roadMidX, y = roadMidY, z = roadMidZ })

        if isGorge then
            -- Garganta poligonal: puente de piedra cruzando el tramo + cueva hundida detras + cascada cayendo en medio
            local brAX, brAZ = va.x + outX * (roadW * 0.55), va.z + outZ * (roadW * 0.55)
            local brBX, brBZ = vb.x + outX * (roadW * 0.55), vb.z + outZ * (roadW * 0.55)
            M.connect_mtn_road(ctx, brAX, va.y, brAZ, brBX, vb.y, brBZ, 440, { material = Objects.MAT_STONE })

            -- Cueva excavada detras del puente mirando hacia afuera (outYaw)
            local caveY = roadMidY - 20
            local caveX, caveZ = midX - outX * 260, midZ - outZ * 260
            if ctx.spawn_mountain_cave then
                ctx.spawn_mountain_cave(caveX, caveY, caveZ, caveScale, caveScale, caveScale, outYaw, mat)
            end
            register_cave_poi(ctx, caveX, caveY + 175, caveZ, "Gruta tras la Cascada", math.floor(460 * caveScale), math.floor(460 * caveScale))
            if ctx.register_wing_target then
                ctx.register_wing_target(caveX, caveY + 175, caveZ, "waterfall_cave", "Gruta tras la Cascada")
            end
            table.insert(caves, { x = caveX, y = caveY + 175, z = caveZ, label = "Gruta tras la Cascada" })

            -- Cascada cayendo justo delante de la boca de la cueva (detras del puente!)
            local wfX, wfZ  = midX + outX * (160 * caveScale), midZ + outZ * (160 * caveScale)
            local wfTopY    = caveY + math.floor(720 * caveScale)
            local wfBottomY = (paradigm == "bob" or paradigm == "thi") and (baseY - 210) or (baseY - 760)
            if ctx.spawn_waterfall then
                local wfSy = clamp_val((wfTopY - wfBottomY) / 1000.0, 1.10, 4.40)
                ctx.spawn_waterfall(wfX, wfBottomY, wfZ, 1.45 * caveScale, wfSy, outYaw)
            end

            local lagoonInfo = nil
            if paradigm == "bob" then
                lagoonInfo = build_contained_lagoon(ctx, geoRng, midX + outX * (roadW + 1480), baseY, midZ + outZ * (roadW + 1480), outYaw, bounds)
            end
            gorgeInfo = {
                yaw = outYaw, caveX = caveX, caveY = caveY + 175, caveZ = caveZ,
                ceilY = caveY + math.floor(640 * caveScale), lagoon = lagoonInfo,
            }
        elseif ctx.spawn_mtn_seg then
            local secSurf = Objects.SURF_DEFAULT
            if isLast then
                secSurf = Objects.SURF_TOP
            elseif mat == Objects.MAT_ICE then
                secSurf = (paradigm == "ccm" and (i % 2 == 0)) and Objects.SURF_SLIDE or Objects.SURF_ICE
            elseif paradigm == "ccm" and (i % 2 == 0) then
                secSurf = Objects.SURF_SLIDE
            end
            local segSy = dyEdge / 300.0
            local segSz = edgeLen / 1000.0
            ctx.spawn_mtn_seg(midX, va.y, midZ, roadSx, segSy, segSz, edgeYaw, secSurf, mat, isLast)
        end

        -- Terraza de esquina en vb (i+1): 1 sola pieza amplia que cubre ambos caminos sin V-puentes!
        local bisX, bisZ = math.cos(vb.theta), math.sin(vb.theta)
        local bisYaw     = wrap_s16(atan2s(bisZ, bisX))
        local isRest     = (not isLast) and ((i % 2 == 1) or (i == 1))
        local dc         = roadW * 0.48 * cosHalf
        local pPrevDx    = roadW * cosHalf - dc
        local pPrevDz    = roadW * sinHalf
        local minPadR    = math.max(dc, math.sqrt(pPrevDx * pPrevDx + pPrevDz * pPrevDz)) + 75.0
        local padR       = isRest and (minPadR + 195.0) or minPadR
        local padX, padZ = vb.x + bisX * dc, vb.z + bisZ * dc
        local padDepth   = clamp_val((vb.y - baseY + 1100) / 120.0, 6.0, 26.0)
        ctx.spawn_octa(padX, vb.y - 2, padZ, padR / 260.0, padDepth, bisYaw, nil, isRest and mat or Objects.MAT_STONE)

        if isRest then
            ctx.queue_prop(padX + bisX * (padR * 0.52), vb.y, padZ + bisZ * (padR * 0.52), treeKind, bisYaw)
            ctx.register_poi(padX, vb.y + 215, padZ, "Explanada de Esquina #" .. tostring(i + 1), 8)
            if i % 2 == 1 then
                ctx.register_red_coin_hint(padX, vb.y + 115, padZ, "Mirador #" .. tostring(i + 1), 8)
            else
                ctx.queue_enemy(padX, vb.y, padZ, 1.4, "ground")
            end

            -- Segunda cueva lateral o puente mirador elevado segun turno
            if #caves < 2 and i >= 2 then
                local fc = spawn_flank_cave(ctx, padX + bisX * (padR * 0.35), vb.y, padZ + bisZ * (padR * 0.35), bisYaw, caveScale, mat, "Gruta de la Ladera", false)
                if fc then table.insert(caves, { x = fc.x, y = fc.y + 165, z = fc.z, label = "Gruta de la Ladera" }) end
            elseif i >= 3 and (not warpAlcove) then
                -- Segundo puente a media/alta altura hacia un mirador exterior con el pedestal del portal secreto
                local promX, promZ = padX + bisX * (padR + 1350), padZ + bisZ * (padR + 1350)
                if Setpieces.in_arena_bounds(promX, promZ, 820) and ctx.is_space_clear(promX, vb.y, promZ, 640, -360, 420) then
                    ctx.spawn_octa(promX, vb.y, promZ, 2.15, 3.6, bisYaw, nil, Objects.MAT_STONE)
                    Setpieces.connect_bridge(ctx, padX + bisX * (padR - 40), vb.y, padZ + bisZ * (padR - 40), promX - bisX * 480, vb.y, promZ - bisZ * 480, 380, { overlap = 90 })
                    ctx.register_poi(promX, vb.y + 215, promZ, "Atalaya del Puente", 9)
                    warpAlcove = { x = promX + bisX * 260, y = vb.y, z = promZ + bisZ * 260, yaw = bisYaw }
                end
            end
        end
    end

    -- 4) Cumbre modular perfectamente encajada dentro del apotema superior (A_top)
    local vTop    = verts[numEdges]
    local summitY = vTop.y
    local targetSumR = isBoss and BOSS_SUMMIT_R or math.max(1140, A_top * 1.06)
    local maxDrop    = numEdges * dyEdge
    if gorgeInfo then
        maxDrop = math.max(540, (summitY - gorgeInfo.ceilY) - 45)
    end
    local sumYaw  = wrap_s16(atan2s(vTop.z - cz, vTop.x - cx))
    local sumInfo = build_summit_cap(ctx, cx, summitY, cz, targetSumR, maxDrop, sumYaw, summitMode, mat, opts)

    -- Ultima estacion sobre la terraza de llegada de vTop -> puente corto directo al borde de la cumbre
    local topDirX, topDirZ = math.cos(vTop.theta), math.sin(vTop.theta)
    local topPadX, topPadZ = vTop.x + topDirX * (roadW * 0.45 * cosHalf), vTop.z + topDirZ * (roadW * 0.45 * cosHalf)
    local sumEdgeX, sumEdgeZ = cx + topDirX * (sumInfo.radius * 0.72), cz + topDirZ * (sumInfo.radius * 0.72)
    if dist2d(topPadX, topPadZ, sumEdgeX, sumEdgeZ) > 360 then
        Setpieces.connect_bridge(ctx, topPadX, summitY - 1, topPadZ, sumEdgeX, summitY - 1, sumEdgeZ, 580, { overlap = 110, material = Objects.MAT_STONE })
    end
    table.insert(roadSamples, { x = topPadX, y = summitY, z = topPadZ })

    -- 5) Terraza de entrada unica al pie de V_0
    local v0 = verts[0]
    local e0dx, e0dz = verts[1].x - v0.x, verts[1].z - v0.z
    local e0Len = math.max(1.0, math.sqrt(e0dx * e0dx + e0dz * e0dz))
    local e0Yaw = wrap_s16(atan2s(e0dz, e0dx))
    local r0Rad = (e0Yaw / 32768.0) * math.pi
    local o0x, o0z = math.cos(r0Rad), -math.sin(r0Rad)
    local entryX, entryZ = v0.x + o0x * (roadW * 0.5), v0.z + o0z * (roadW * 0.5)
    local plazaX, plazaZ = clamp_to_bounds(entryX - (e0dx / e0Len) * 520, entryZ - (e0dz / e0Len) * 520, bounds, 680)
    ctx.spawn_octa(plazaX, baseY - 1, plazaZ, 2.75, 5.0, e0Yaw, nil, mat)
    ctx.queue_prop(plazaX + o0x * 260, baseY, plazaZ + o0z * 260, treeKind, e0Yaw)

    -- 6) Bolas con fisica libre + teleporte a santuario inaccesible
    if (paradigm == "bob" or paradigm == "ttm") and #roadSamples >= 5 and geoRng:chance(0.70) then
        local revPts = {}
        local topIdx = math.min(#roadSamples, 8)
        for i = topIdx, 1, -1 do table.insert(revPts, roadSamples[i]) end
        spawn_rolling_boulder(revPts, 20, 60, math.floor(roadW * 0.42))
        if numEdges >= 5 then spawn_rolling_boulder(revPts, 150, 60, math.floor(roadW * 0.42)) end
    end

    if not warpAlcove and numEdges >= 3 then
        local vMid = verts[2]
        local bx, bz = math.cos(vMid.theta), math.sin(vMid.theta)
        local bYaw = wrap_s16(atan2s(bz, bx))
        warpAlcove = { x = vMid.x + bx * (roadW * 0.72), y = vMid.y, z = vMid.z + bz * (roadW * 0.72), yaw = bYaw }
    end
    if warpAlcove and geoRng:chance(0.80) then
        build_secret_warp_sanctuary(ctx, geoRng, warpAlcove.x, warpAlcove.y, warpAlcove.z, warpAlcove.yaw, cx, cz, maxExt, summitY - 350, mat)
    end

    return {
        shape = shape, baseR = maxExt,
        plazaX = plazaX, plazaZ = plazaZ, entryX = entryX, entryZ = entryZ,
        summitY = summitY, sumYaw = sumYaw, sumInfo = sumInfo,
        gorgeInfo = gorgeInfo, caves = caves, sectors = verts,
    }
end

-- ============================================================
-- PUNTO DE ENTRADA UNIFICADO: MONTANAS v3 (bob | ttm | ccm | thi)
-- ============================================================
function M.build_mountain(ctx, geoRng, cx, baseY, cz, startYaw, opts)
    opts = opts or {}
    local paradigm = opts.paradigm or "bob" -- "bob" | "ttm" | "ccm" | "thi"
    local hints    = ctx.macroHints or {}
    local isBoss   = (opts.forBossSummit == true)
    local mat      = opts.material
    if mat == nil then
        mat = (paradigm == "ccm") and Objects.MAT_ICE or Objects.MAT_GRASS
    end

    -- Elegir perfil geometrico variado por semilla (jefe usa perfiles con apotema amplio)
    local shape = opts.shape
    if not shape then
        if isBoss then
            shape = geoRng:pick({ "circle", "square", "pent", "hex" })
        else
            shape = geoRng:pick({ "circle", "hex", "pent", "square", "tri" })
        end
    end
    -- Fallback seguro si inf_mtn_seg no estuviera disponible
    if shape ~= "circle" and (not ctx.spawn_mtn_seg) then
        shape = "circle"
    end

    -- Elegir tipo de cumbre
    local summitMode
    if opts.forceFlatSummit or isBoss then
        summitMode = "flat"
    elseif paradigm == "thi" then
        summitMode = "crater"
    elseif paradigm == "ttm" or paradigm == "ccm" then
        summitMode = geoRng:chance(0.75) and "peak" or "crater"
    else
        summitMode = geoRng:pick({ "flat", "peak", "crater" })
    end

    local baseYaw = wrap_s16(startYaw or geoRng:int(-32768, 32767))
    local res
    if shape == "circle" then
        res = build_circle_mountain(ctx, geoRng, cx, baseY, cz, baseYaw, paradigm, summitMode, mat, opts)
    else
        res = build_polygonal_mountain(ctx, geoRng, cx, baseY, cz, baseYaw, shape, paradigm, summitMode, mat, opts)
    end

    local plazaX, plazaZ = res.plazaX, res.plazaZ
    local summitY = res.summitY
    local sumInfo = res.sumInfo
    local sumYaw  = res.sumYaw

    -- Rasgos especificos por paradigma (spawn, islas satelite TTM, playa THI, retorno CCM)
    if paradigm == "ccm" then
        local spX, spY, spZ = local_to_world(cx, summitY, cz, sumYaw, sumInfo.scaleXZ, 1, sumInfo.scaleXZ, 560, 0, 560)
        if ctx.set_spawn_pos then
            ctx.set_spawn_pos(spX, spY, spZ, wrap_s16(sumYaw + 0x8000))
        end
        ctx.register_star_spot(1, plazaX, baseY + 225, plazaZ, "Base de la Montana Invertida")
        if ctx.queue_aux_cannon then
            ctx.queue_aux_cannon(plazaX, baseY, plazaZ, wrap_s16(atan2s(cz - plazaZ, cx - plazaX)))
        end

    elseif paradigm == "ttm" then
        if ctx.set_spawn_pos then
            ctx.set_spawn_pos(plazaX, baseY, plazaZ, wrap_s16(atan2s(res.entryZ - plazaZ, res.entryX - plazaX)))
        end

        -- 2..3 islas satelite exteriores con holgura real (>= 2,300u de aire libre)
        local satCount = geoRng:int(2, 3)
        for i = 1, satCount do
            local outYaw = wrap_s16(baseYaw + 0x3800 + (i - 1) * 0x5200)
            local ox, oz = Setpieces.dir_from_yaw(outYaw)
            local satR   = res.baseR + geoRng:range(1500, 2100)
            local satX, satZ = cx + ox * satR, cz + oz * satR
            local satY   = baseY + math.floor((summitY - baseY) * (0.28 + i * 0.18))
            if Setpieces.in_arena_bounds(satX, satZ, 850) and ctx.is_space_clear(satX, satY, satZ, 820, -400, 460) then
                ctx.spawn_octa(satX, satY, satZ, 2.25, 3.4, outYaw, nil, Objects.MAT_STONE)
                local edgeX, edgeZ = cx + ox * (res.baseR * 0.88), cz + oz * (res.baseR * 0.88)
                if i == 1 then
                    local m1X, m1Z = edgeX + (satX - edgeX) * 0.35, edgeZ + (satZ - edgeZ) * 0.35
                    local m2X, m2Z = edgeX + (satX - edgeX) * 0.68, edgeZ + (satZ - edgeZ) * 0.68
                    ctx.spawn_pillar(m1X, satY - 600, m1Z, 1.45, 1.0, outYaw, nil, Objects.MAT_STONE)
                    ctx.spawn_pillar(m2X, satY - 600, m2Z, 1.45, 1.0, outYaw, nil, Objects.MAT_STONE)
                    ctx.add_main_coin_line(edgeX, satY + 55, edgeZ, m1X, satY + 55, m1Z, 3, 75)
                    ctx.add_main_coin_line(m1X, satY + 55, m1Z, m2X, satY + 55, m2Z, 3, 75)
                else
                    Setpieces.connect_bridge(ctx, edgeX, satY, edgeZ, satX - ox * 520, satY, satZ - oz * 520, 300, { overlap = 95 })
                end
                ctx.register_poi(satX, satY + 215, satZ, "Islote del Risco #" .. tostring(i), 9)
                ctx.register_red_coin_hint(satX, satY + 120, satZ, "Islote #" .. tostring(i), 8)
                ctx.queue_enemy(satX, satY, satZ, 1.4, "ground")
            end
        end

    elseif paradigm == "thi" then
        local bYaw = wrap_s16(baseYaw + 0x8000)
        local bfx, bfz = Setpieces.dir_from_yaw(bYaw)
        Setpieces.connect_hill(ctx, plazaX + bfx * 440, baseY, plazaZ + bfz * 440, plazaX + bfx * 1340, baseY - 460, plazaZ + bfz * 1340, 1180, {
            surface = Objects.SURF_SAND, material = Objects.MAT_SAND,
        })
    end

    if ctx.register_wing_launch then
        ctx.register_wing_launch(sumInfo.starX, summitY, sumInfo.starZ, sumYaw, "Cumbre de la Montana")
    end
    if ctx.register_wing_target then
        ctx.register_wing_target(sumInfo.starX, sumInfo.starY, sumInfo.starZ, "peak", "Cumbre de la Montana")
    end

    return {
        paradigm   = paradigm,
        shape      = shape,
        summitMode = summitMode,
        baseX      = cx,           baseY   = baseY,         baseZ   = cz,           baseR   = res.baseR,
        entryX     = plazaX,       entryY  = baseY,         entryZ  = plazaZ,
        summitX    = cx,           summitY = summitY,       summitZ = cz,           summitR = sumInfo.radius,
        starX      = sumInfo.starX, starY  = sumInfo.starY, starZ   = sumInfo.starZ,
        caveX      = res.gorgeInfo and res.gorgeInfo.caveX or (res.caves[1] and res.caves[1].x or nil),
        caveY      = res.gorgeInfo and res.gorgeInfo.caveY or (res.caves[1] and res.caves[1].y or nil),
        caveZ      = res.gorgeInfo and res.gorgeInfo.caveZ or (res.caves[1] and res.caves[1].z or nil),
        caves      = res.caves,
        lagoon     = res.gorgeInfo and res.gorgeInfo.lagoon or nil,
        sectors    = res.sectors,
    }
end

return M
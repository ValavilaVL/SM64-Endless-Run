-- world/stars_objects.lua
-- Orquestador completo de generacion de nivel (Fase 3.5):
-- Pre-seleccion macroHints (Wing Cap, Metal Cap profundo, Bastion de Jefe) antes de moldear
-- la topologia, curva 3-15 estrellas, arquetipos vanilla reales (cajas de gorras, canones,
-- interruptor azul, interruptor temporal con camara 1.5s, mini-jefes), NPCs de la Periferia
-- + Casa Rustica por Host_ID, portal de salida al Hub y presupuesto seguro (<240 objetos).

local M = {}

local PRNGMod    = nil
local Storage    = nil
local Objects    = nil
local Biomes     = nil
local Setpieces  = nil
local Topos      = nil
local Archetypes = nil
local Npcs       = nil
local Hub        = nil

local MAX_PLATFORMS        = 150
local MAX_LOCAL_OBJECTS    = 190 -- Deja ~50 slots libres para Mario, cajas, canones, enemigos y chispas
local MAX_ENEMIES          = 16
local MAX_BOXES            = 11
local MAX_PROPS            = 8
local MAIN_COIN_CAP        = 44
local MAX_COINS_PER_VOLUME = 18

-- Margenes anti-solapamiento respecto a estrellas y coleccionables especiales
local MIN_STAR_STAR_DIST    = 520
local MIN_STAR_BOX_DIST     = 350
local MIN_STAR_COIN_DIST    = 175
local MIN_STAR_ENEMY_DIST   = 230
local MIN_STAR_SPECIAL_DIST = 250

-- Curva probabilistica decreciente GDD 4.2 (rango cerrado 3..15, suma = 1000)
local STAR_COUNT_WEIGHTS = {
    { count = 3,  weight = 155 },
    { count = 4,  weight = 155 },
    { count = 5,  weight = 140 },
    { count = 6,  weight = 115 },
    { count = 7,  weight = 98  },
    { count = 8,  weight = 82  },
    { count = 9,  weight = 65  },
    { count = 10, weight = 52  },
    { count = 11, weight = 42  },
    { count = 12, weight = 34  },
    { count = 13, weight = 26  },
    { count = 14, weight = 20  },
    { count = 15, weight = 16  },
}

-- Malla exacta de alturas locales de inf_terrain (5x5 vertices, x/z en {-1000..1000})
local TERRAIN_GRID = {
    { 0,  0,   0,   0, 0 },
    { 0, 48,  85,  32, 0 },
    { 0, 70, 110,  24, 0 },
    { 0, 18,  52, -28, 0 },
    { 0,  0,   0,   0, 0 },
}

M.lowestPlatformY     = 0
M.killPlaneY          = -1800
M.currentBiome        = nil
M.currentTopology     = "terreno"
M.currentSurface      = 0
M.currentWaterLevel   = nil
M.currentStreams      = nil
M.overrideActive      = false
M.debugSessionStars   = {}
M.debugSessionMastery = {}
M.activeArchMeta      = {}

-- Estado del presupuesto variable de estrellas de la semilla actual
M.targetStarCount   = 3
M.scaleTier         = 1
M.coinStarId        = 3
M.redCoinStarId     = nil
M.secretStarId      = nil
M.capStarId         = nil
M.cannonStarId      = nil
M.timedStarId       = nil
M.bossStarId        = nil
M.starNpcStarId     = nil
M.redCoinTotal      = 0
M.secretTotal       = 0
M.starSpots         = {}
M.starLabels        = {}
M.pendingBoxSpots   = {}
M.pendingEnemySpots = {}
M.pendingPropSpots  = {}
M.syncEntitiesBuilt = false

M.stats = {
    platformsSpawned = 0,
    targetStars      = 3,
    scaleTier        = 1,
    physicalStars    = 0,
    archetypeStars   = 0,
    redCoins         = 0,
    redCoinValue     = 0,
    secrets          = 0,
    mainPathCoins    = 0,
    detourCoins      = 0,
    blueCoins        = 0,
    blueCoinValue    = 0,
    blueSwitchCoins  = 0,
    boxCoins         = 0,
    totalCoins       = 0,
    npcTotal         = 0,
    hasCabin         = false,
    anomalyPreview   = 0,
    dropRollPct      = 0,
}

local function delete_all_with_bhv(bhvId)
    if not bhvId then return end
    local obj = obj_get_first_with_behavior_id(bhvId)
    while obj ~= nil do
        local nextObj = obj_get_next_with_same_behavior_id(obj)
        obj_mark_for_deletion(obj)
        obj = nextObj
    end
end

local function dist2d(ax, az, bx, bz)
    local dx = bx - ax
    local dz = bz - az
    return math.sqrt(dx * dx + dz * dz)
end

local function roll_star_count(geoRng)
    local roll = geoRng:int(1, 1000)
    local acc = 0
    for _, row in ipairs(STAR_COUNT_WEIGHTS) do
        acc = acc + row.weight
        if roll <= acc then
            return row.count
        end
    end
    return 3
end

local function debug_world_key(seed, biomeId, topoId, starCount)
    return string.format(
        "%d|%s|%s|%d",
        math.floor(tonumber(seed) or 1),
        tostring(biomeId or "pradera"),
        tostring(topoId or "terreno"),
        math.floor(tonumber(starCount) or 3)
    )
end

-- Interpolacion baricentrica exacta sobre los 32 triangulos superiores de inf_terrain
local function sample_terrain_local_y(lx, lz)
    local gx = (lx + 1000.0) / 500.0
    local gz = (lz + 1000.0) / 500.0
    if gx < 0 then gx = 0 elseif gx > 4 then gx = 4 end
    if gz < 0 then gz = 0 elseif gz > 4 then gz = 4 end

    local ix = math.floor(gx)
    local iz = math.floor(gz)
    if ix >= 4 then ix = 3 end
    if iz >= 4 then iz = 3 end

    local fx = gx - ix
    local fz = gz - iz

    local h00 = TERRAIN_GRID[iz + 1][ix + 1]
    local h10 = TERRAIN_GRID[iz + 1][ix + 2]
    local h01 = TERRAIN_GRID[iz + 2][ix + 1]
    local h11 = TERRAIN_GRID[iz + 2][ix + 2]

    if fx <= fz then
        return h00 + (h01 - h00) * fz + (h11 - h01) * fx
    else
        return h00 + (h10 - h00) * fx + (h11 - h10) * fz
    end
end

function M.init(prngModule, storageModule, objectsModule, biomesModule, setpiecesModule, toposModule, archetypesModule, npcsModule, hubModule)
    PRNGMod    = prngModule
    Storage    = storageModule
    Objects    = objectsModule
    Biomes     = biomesModule
    Setpieces  = setpiecesModule
    Topos      = toposModule
    Archetypes = archetypesModule
    Npcs       = npcsModule
    Hub        = hubModule
end

function M.is_override_active()
    return M.overrideActive == true
end

function M.get_star_label(starId)
    return M.starLabels[starId] or ("Estrella #" .. tostring(starId))
end

function M.has_current_star(seed, starId)
    if not starId then return false end
    if M.overrideActive then
        local bId = (M.currentBiome and M.currentBiome.id) or "pradera"
        local key = debug_world_key(seed, bId, M.currentTopology, M.targetStarCount)
        local bucket = M.debugSessionStars[key]
        return bucket ~= nil and bucket[starId] == true
    end
    return Storage.has_star(seed, starId)
end

function M.record_current_star(seed, starId)
    if not starId then return false end
    local bId = (M.currentBiome and M.currentBiome.id) or "pradera"
    if M.overrideActive then
        local key = debug_world_key(seed, bId, M.currentTopology, M.targetStarCount)
        if not M.debugSessionStars[key] then
            M.debugSessionStars[key] = {}
        end
        if M.debugSessionStars[key][starId] then
            return false
        end
        M.debugSessionStars[key][starId] = true
        return true
    end
    return Storage.record_star(seed, bId, starId, M.targetStarCount, M.currentTopology)
end

function M.get_current_seed_star_count(seed)
    local count = 0
    for id = 1, M.targetStarCount do
        if M.has_current_star(seed, id) then
            count = count + 1
        end
    end
    return count
end

function M.has_current_mastery(seed)
    if M.overrideActive then
        local bId = (M.currentBiome and M.currentBiome.id) or "pradera"
        local key = debug_world_key(seed, bId, M.currentTopology, M.targetStarCount)
        return M.debugSessionMastery[key] == true
    end
    return Storage.has_mastery(seed)
end

function M.record_current_mastery(seed)
    local bId = (M.currentBiome and M.currentBiome.id) or "pradera"
    if M.overrideActive then
        local key = debug_world_key(seed, bId, M.currentTopology, M.targetStarCount)
        if M.debugSessionMastery[key] then return false end
        M.debugSessionMastery[key] = true
        return true
    end
    return Storage.set_mastery(seed, bId, M.targetStarCount, M.currentTopology)
end

function M.clear_debug_stars_for_current(seed)
    local bId = (M.currentBiome and M.currentBiome.id) or "pradera"
    local key = debug_world_key(seed, bId, M.currentTopology, M.targetStarCount)
    M.debugSessionStars[key] = nil
    M.debugSessionMastery[key] = nil
end

function M.clear_sync_entities()
    if not network_is_server() then return end
    if Archetypes then
        Archetypes.clear_sync_archetypes()
    end
    delete_all_with_bhv(id_bhvExclamationBox)
    delete_all_with_bhv(id_bhvBreakableBox)
    delete_all_with_bhv(id_bhvBreakableBoxSmall)
    delete_all_with_bhv(id_bhvPushableMetalBox)
    delete_all_with_bhv(id_bhvSpinningHeart)
    delete_all_with_bhv(id_bhvGoomba)
    delete_all_with_bhv(id_bhvBobomb)
    delete_all_with_bhv(id_bhvFlyGuy)
    delete_all_with_bhv(id_bhvCirclingAmp)
    delete_all_with_bhv(id_bhvChuckya)
    delete_all_with_bhv(id_bhvFlame)
    delete_all_with_bhv(id_bhvYellowCoin)
    M.syncEntitiesBuilt = false
end

function M.clear_level()
    Objects.clear_all_local_objects()
    M.clear_sync_entities()
    if Archetypes then Archetypes.reset() end
    if Npcs then Npcs.reset() end

    local curRound = gGlobalSyncTable.roundId or 0
    for pid, entry in pairs(Objects.platformData) do
        if entry.round ~= nil and entry.round < (curRound - 1) then
            Objects.platformData[pid] = nil
        end
    end

    Objects.collectedCoins    = {}
    Objects.collectedRedCoins = {}
    Objects.collectedSecrets  = {}
    Objects.collectedStars    = {}
    M.starSpots               = {}
    M.starLabels              = {}
    M.pendingBoxSpots         = {}
    M.pendingEnemySpots       = {}
    M.pendingPropSpots        = {}
    M.activeArchMeta          = {}
    M.lowestPlatformY         = 0
    M.killPlaneY              = -1800
    M.currentSurface          = Objects.SURF_DEFAULT
    M.currentWaterLevel       = nil
    M.redCoinStarId           = nil
    M.secretStarId            = nil
    M.capStarId               = nil
    M.cannonStarId            = nil
    M.timedStarId             = nil
    M.bossStarId              = nil
    M.starNpcStarId           = nil
    M.redCoinTotal            = 0
    M.secretTotal             = 0
    M.stats = {
        platformsSpawned = 0,
        targetStars      = 3,
        scaleTier        = 1,
        physicalStars    = 0,
        archetypeStars   = 0,
        redCoins         = 0,
        redCoinValue     = 0,
        secrets          = 0,
        mainPathCoins    = 0,
        detourCoins      = 0,
        blueCoins        = 0,
        blueCoinValue    = 0,
        blueSwitchCoins  = 0,
        boxCoins         = 0,
        totalCoins       = 0,
        npcTotal         = 0,
        hasCabin         = false,
        anomalyPreview   = 0,
        dropRollPct      = 0,
    }
end

function M.build_local_world(levelSeed, hostId, biomeOverride, topoOverride, starOverride, surfaceOverride, waterOverride, opts)
    opts = opts or {}
    M.clear_level()

    local streams = PRNGMod.create_seed_streams(levelSeed, hostId)
    M.currentStreams = streams
    local geoRng     = streams.geo_rng
    local objRng     = streams.obj_rng
    local anomalyRng = streams.anomaly_rng
    local dropRng    = streams.drop_rng

    M.stats.anomalyPreview = anomalyRng:int(1, 10000)
    M.stats.dropRollPct    = math.floor(dropRng:float() * 10000) / 100.0

    -- 1) Presupuesto determinista de 3 a 15 estrellas (solo geo_rng / Level_Seed)
    local naturalStars   = roll_star_count(geoRng)
    local forcedStarsNum = tonumber(starOverride)
    local forcedStars    = (forcedStarsNum and forcedStarsNum >= 3 and forcedStarsNum <= 15)
        and math.floor(forcedStarsNum) or nil
    M.targetStarCount = forcedStars or naturalStars
    M.scaleTier = (M.targetStarCount <= 5) and 1 or ((M.targetStarCount <= 10) and 2 or 3)
    M.stats.targetStars = M.targetStarCount
    M.stats.scaleTier   = M.scaleTier

    local forcedBiome   = Biomes.resolve(biomeOverride)
    local forcedTopo    = Topos.resolve(topoOverride)
    local forcedSurface = Objects.resolve_surface_code(surfaceOverride)
    local forcedWater   = (waterOverride ~= nil and waterOverride ~= "") and tostring(waterOverride):lower() or nil
    local forcedArch    = Archetypes and Archetypes.resolve_override(opts.archOverride) or nil

    M.overrideActive = (forcedBiome ~= nil) or (forcedTopo ~= nil) or (forcedStars ~= nil)
        or (forcedSurface ~= nil) or (forcedWater ~= nil) or (forcedArch ~= nil)

    local biome  = Biomes.pick(geoRng, biomeOverride)
    local topoId = forcedTopo or geoRng:pick(biome.topologies) or "terreno"
    M.currentBiome    = biome
    M.currentTopology = topoId

    Objects.set_master_theme(Biomes.get_master_theme(biome))

    local baseSurface = forcedSurface or Objects.resolve_surface_code(biome.surface) or Objects.SURF_DEFAULT
    local baseMat     = forcedSurface and Objects.material_for_surface(forcedSurface, biome.material) or (biome.material or Objects.MAT_GRASS)
    M.currentSurface  = baseSurface

    local waterY = (topoId == "cuenca") and (biome.waterLevel or -120) or biome.waterLevel
    if forcedWater == "off" or forcedWater == "none" then
        waterY = nil
    elseif forcedWater ~= nil then
        local parsedW = tonumber(forcedWater)
        if parsedW then waterY = math.floor(parsedW) end
    end
    M.currentWaterLevel = waterY
    local waterStyle = (baseSurface == Objects.SURF_ICE) and Objects.WATER_ICE or (biome.waterStyle or Objects.WATER_COASTAL)

    if not M.overrideActive then
        Storage.ensure_seed_entry(levelSeed, biome.id, M.targetStarCount, topoId)
    end

    -- 1b) Pre-seleccion determinista de arquetipos y macroHints ANTES de moldear la topologia
    local nominalRem = M.targetStarCount - 2
    if M.targetStarCount >= 5 then nominalRem = nominalRem - 1 end
    if M.targetStarCount >= 7 then nominalRem = nominalRem - 1 end
    nominalRem = math.max(0, nominalRem)

    local archPool = { "cap", "timed", "npc" }
    if not biome or not biome.archetypeBias or biome.archetypeBias.allowCannon ~= false then
        table.insert(archPool, "cannon")
    end
    if opts.enemiesEnabled ~= false then
        table.insert(archPool, "boss")
    end
    for i = #archPool, 2, -1 do
        local j = objRng:int(1, i)
        archPool[i], archPool[j] = archPool[j], archPool[i]
    end

    local maxArch
    if M.targetStarCount <= 3 then
        maxArch = (forcedArch or objRng:chance(0.75)) and 1 or 0
    elseif M.targetStarCount <= 5 then
        maxArch = math.min(2, nominalRem)
    elseif M.targetStarCount <= 8 then
        maxArch = math.min(3, math.max(1, nominalRem - 1))
    elseif M.targetStarCount <= 11 then
        maxArch = math.min(4, math.max(2, nominalRem - 2))
    else
        maxArch = math.min(#archPool, math.max(2, nominalRem - 3))
    end
    if (forcedArch or (opts.forceNpcRole and opts.forceNpcRole ~= "")) and maxArch < 1 and nominalRem >= 1 then
        maxArch = 1
    end

    local plannedArch = {}
    local plannedCap  = nil
    local function add_planned_arch(kind)
        for _, c in ipairs(plannedArch) do
            if c == kind then return end
        end
        table.insert(plannedArch, kind)
    end

    if forcedArch == "wing" or forcedArch == "metal" or forcedArch == "vanish" then
        add_planned_arch("cap")
        plannedCap = forcedArch
    elseif forcedArch then
        add_planned_arch(forcedArch)
    end
    if opts.forceNpcRole and opts.forceNpcRole ~= "" and opts.forceNpcRole ~= "testigo" then
        add_planned_arch("npc")
    end
    for _, kind in ipairs(archPool) do
        if #plannedArch >= maxArch then break end
        add_planned_arch(kind)
    end

    local hasPlannedCap, hasPlannedBoss = false, false
    for _, k in ipairs(plannedArch) do
        if k == "cap"  then hasPlannedCap  = true end
        if k == "boss" then hasPlannedBoss = true end
    end

    if hasPlannedCap and not plannedCap then
        local capOpts = { "vanish", "metal" }
        if topoId ~= "cuevas" then
            table.insert(capOpts, "wing")
        end
        local bias = biome and biome.archetypeBias and biome.archetypeBias.cap or nil
        if bias and (bias ~= "wing" or topoId ~= "cuevas") and objRng:chance(0.55) then
            plannedCap = bias
        else
            plannedCap = objRng:pick(capOpts)
        end
    end

    local macroHints = {
        wantWingCap   = (plannedCap == "wing") and (topoId ~= "cuevas"),
        wantDeepWater = (plannedCap == "metal") and (waterY ~= nil),
        wantBoss      = hasPlannedBoss,
    }

    local targetCoins   = (M.scaleTier == 1) and 145 or ((M.scaleTier == 2) and 165 or 185)
    local curRound      = gGlobalSyncTable.roundId or 1
    local platCount     = 0
    local coinIdSeq     = 0
    local solidVolumes  = {}
    local mainCoinLines = {}
    local detourSpots   = {}
    local mainStarSpot  = nil
    local poiCandidates = {}
    local redCoinHints  = {}
    local secretHints   = {}
    local wingLaunches  = {}
    local wingTargets   = {}
    local deepSpots     = {}
    local bossArena     = nil
    local wrap_s16      = PRNGMod.wrap_s16

    local function can_spawn_local()
        return #Objects.trackedLocalObjs < MAX_LOCAL_OBJECTS
    end

    local function is_underwater(y, margin)
        if M.currentWaterLevel == nil then return false end
        return y < (M.currentWaterLevel + (margin or 35))
    end

    local function track_y(y)
        if y < M.lowestPlatformY then
            M.lowestPlatformY = y
        end
    end

    local function register_volume(kind, x, z, hx, hz, minY, maxY, yaw, isCircle, isDynamic, extra)
        local rad = (yaw / 32768.0) * math.pi
        local rec = {
            kind = kind, x = x, z = z, hx = hx, hz = hz,
            minY = minY, maxY = maxY,
            cosY = math.cos(rad), sinY = math.sin(rad),
            isCircle = isCircle or false, isDynamic = isDynamic or false,
            baseY = (extra and extra.baseY) or maxY,
            sx = (extra and extra.sx) or 1.0,
            sy = (extra and extra.sy) or 1.0,
            sz = (extra and extra.sz) or 1.0,
        }
        table.insert(solidVolumes, rec)
        return #solidVolumes
    end

    -- Indice 1: plataforma fija de spawn en inf_arena
    register_volume("block", 0, 0, 350, 350, -100, 0, 0, false, false)

    local function world_to_local_xz(v, px, pz)
        local dx = px - v.x
        local dz = pz - v.z
        return dx * v.cosY - dz * v.sinY, dx * v.sinY + dz * v.cosY
    end

    local function point_in_vol_xz(px, pz, v, pad)
        local dx = px - v.x
        local dz = pz - v.z
        if v.isCircle then
            local r = v.hx + pad
            if r < 0 then return false end
            return (dx * dx + dz * dz) <= (r * r)
        end
        local lx = dx * v.cosY - dz * v.sinY
        local lz = dx * v.sinY + dz * v.cosY
        return (math.abs(lx) <= (v.hx + pad)) and (math.abs(lz) <= (v.hz + pad))
    end

    local function vol_world_point(v, lx, lz)
        local wx = v.x + lx * v.cosY + lz * v.sinY
        local wz = v.z - lx * v.sinY + lz * v.cosY
        return wx, wz
    end

    -- Altura exacta de superficie de cualquier pieza solida
    local function get_volume_surface_y(v, wx, wz)
        if v.kind == "terrain" then
            local lx, lz = world_to_local_xz(v, wx, wz)
            local h = sample_terrain_local_y(lx / v.sx, lz / v.sz)
            return v.baseY + h * v.sy
        elseif v.kind == "bridge" then
            local _, lz = world_to_local_xz(v, wx, wz)
            local t = math.min(1.0, math.abs(lz / v.sz) / 500.0)
            return v.baseY + (28.0 * (1.0 - t)) * v.sy
        elseif v.kind == "ramp" then
            local _, lz = world_to_local_xz(v, wx, wz)
            local t = math.max(0.0, math.min(1.0, ((lz / v.sz) + 250.0) / 500.0))
            return v.baseY + (250.0 * t) * v.sy
        elseif v.kind == "hill" then
            local _, lz = world_to_local_xz(v, wx, wz)
            local t = math.max(0.0, math.min(1.0, ((lz / v.sz) + 250.0) / 500.0))
            return v.baseY + (160.0 * t) * v.sy
        end
        return v.maxY
    end

    local function ensure_above_surface(px, py, pz, minClearance)
        local outY = py
        for _, v in ipairs(solidVolumes) do
            if (not v.isDynamic) and v.kind ~= "cliff" and v.kind ~= "wall" then
                if point_in_vol_xz(px, pz, v, 35) then
                    local sy = get_volume_surface_y(v, px, pz)
                    if sy >= (outY - 140) and sy <= (outY + 165) then
                        local safeY = sy + (minClearance or 110)
                        if safeY > outY then
                            outY = safeY
                        end
                    end
                end
            end
        end
        return outY
    end

    local function is_walkable_kind(kind)
        return kind == "block" or kind == "octa" or kind == "terrain" or kind == "bridge" or kind == "pillar"
    end

    local function find_supporting_volume_at(px, pz, targetY, inset, allowedKinds)
        local bestIdx, bestY, bestDiff = nil, nil, 999999
        for i, v in ipairs(solidVolumes) do
            local kindOk = allowedKinds and allowedKinds[v.kind] or is_walkable_kind(v.kind)
            if (not v.isDynamic) and kindOk and point_in_vol_xz(px, pz, v, -(inset or 55)) then
                local sy = get_volume_surface_y(v, px, pz)
                if targetY ~= nil then
                    local diff = math.abs(sy - targetY)
                    if diff <= 160 and diff < bestDiff then
                        bestDiff = diff
                        bestIdx  = i
                        bestY    = sy
                    end
                else
                    if bestY == nil or sy > bestY then
                        bestIdx = i
                        bestY   = sy
                    end
                end
            end
        end
        return bestIdx, bestY
    end

    local function has_floor_support(px, py, pz, inset)
        local idx, sy = find_supporting_volume_at(px, pz, py, inset, nil)
        return idx ~= nil, sy, idx
    end

    local BOX_KINDS = { block = true, octa = true, terrain = true }
    local function has_flat_box_support(px, py, pz, inset, forbidWater)
        local idx, centerY = find_supporting_volume_at(px, pz, py, inset or 120, BOX_KINDS)
        if not idx or not centerY then return false, nil, nil end
        if forbidWater ~= false and is_underwater(centerY, 45) then return false, nil, nil end

        local foot = 105
        local corners = {
            { px + foot, pz }, { px - foot, pz },
            { px, pz + foot }, { px, pz - foot },
        }
        for _, c in ipairs(corners) do
            local cIdx, cY = find_supporting_volume_at(c[1], c[2], centerY, 45, BOX_KINDS)
            if not cIdx or not cY or math.abs(cY - centerY) > 26 then
                return false, nil, nil
            end
        end

        for _, v in ipairs(solidVolumes) do
            if v.kind == "ramp" or v.kind == "hill" or v.kind == "cliff" or v.isDynamic then
                if v.maxY > (centerY - 60) and v.minY < (centerY + 340) then
                    if point_in_vol_xz(px, pz, v, 195) then
                        return false, nil, nil
                    end
                end
            end
        end

        return true, centerY, idx
    end

    local function is_cylinder_clear(px, py, pz, radius, height, floorY)
        local checkMinY = py + 14
        local checkMaxY = py + height
        for _, v in ipairs(solidVolumes) do
            local surfY = is_walkable_kind(v.kind) and get_volume_surface_y(v, px, pz) or v.maxY
            local isSupportingFloor = (floorY ~= nil)
                and (not v.isDynamic)
                and is_walkable_kind(v.kind)
                and (math.abs(surfY - floorY) <= 38)
            if not isSupportingFloor then
                if v.maxY > checkMinY and v.minY < checkMaxY then
                    if point_in_vol_xz(px, pz, v, radius) then
                        return false
                    end
                end
            end
        end
        return true
    end

    local function is_sweep_clear(cx, cz, sweepRad, minY, maxY)
        for _, v in ipairs(solidVolumes) do
            if v.maxY > minY and v.minY < maxY then
                if point_in_vol_xz(cx, cz, v, sweepRad) then
                    return false
                end
            end
        end
        return true
    end

    local function is_roof_volume(selfIdx, v)
        if v.kind ~= "block" then return false end
        local thick = v.maxY - v.minY
        if thick > 210 then return false end
        for j, other in ipairs(solidVolumes) do
            if j ~= selfIdx and (not other.isDynamic) and (other.kind == "block" or other.kind == "octa") then
                local gapY = v.minY - other.maxY
                if gapY >= 260 and gapY <= 1050 then
                    if point_in_vol_xz(v.x, v.z, other, 120) then
                        return true
                    end
                end
            end
        end
        return false
    end

    local function is_far_from_list(px, py, pz, list, minHorizDist, maxVertDiff)
        local vDiff = maxVertDiff or 320
        for _, it in ipairs(list) do
            if math.abs(py - it.y) < vDiff then
                if dist2d(px, pz, it.x, it.z) < minHorizDist then
                    return false
                end
            end
        end
        return true
    end

    local function is_far_from_stars(px, py, pz, minHorizDist, maxVertDiff)
        return is_far_from_list(px, py, pz, M.starSpots, minHorizDist, maxVertDiff)
    end

    local function resolve_surf_mat(explicitSurf, explicitMat, isRamp)
        local s = explicitSurf
        if s == nil then
            s = baseSurface
        elseif isRamp and baseSurface == Objects.SURF_ICE then
            s = Objects.SURF_ICE
        end
        local m = explicitMat
        if m == nil then
            m = (s ~= baseSurface) and Objects.material_for_surface(s, baseMat) or baseMat
        end
        return s, m
    end

    -- ============================================================
    -- CONTEXTO EXPUESTO A topologies.lua, setpieces.lua, archetypes.lua Y npcs.lua
    -- ============================================================
    local ctx = {
        targetStars     = M.targetStarCount,
        scaleTier       = M.scaleTier,
        macroHints      = macroHints,
        bossArenaPlaced = false,
    }

    function ctx.is_space_clear(cx, cy, cz, rad, minYOff, maxYOff)
        return is_sweep_clear(cx, cz, rad, cy + (minYOff or -300), cy + (maxYOff or 300))
    end

    function ctx.spawn_block(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1
        track_y(y)
        local hx, hz = 250 * sx, 250 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("block", x, z, hx, hz, y - 100 * sy, y, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfBlock, Objects.E_MODEL_INF_BLOCK, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "block", sCode, mCode, hx, hz, "block")
        end)
    end

    function ctx.spawn_octa(x, y, z, sRad, sy, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1
        track_y(y)
        local r = 260 * sRad
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("octa", x, z, r, r, y - 120 * sy, y, wrap_s16(yaw), true, false, { baseY = y, sx = sRad, sy = sy, sz = sRad })
        return spawn_non_sync_object(Objects.id_bhvInfOcta, Objects.E_MODEL_INF_OCTA, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sRad, sy, sRad)
            Objects.configure_surface_obj(o, "octa", sCode, mCode, r, r, "octa")
        end)
    end

    function ctx.spawn_hill(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1
        track_y(y)
        local hx, hz = 250 * sx, 250 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("hill", x, z, hx, hz, y - 200 * sy, y + 160 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfHill, Objects.E_MODEL_INF_HILL, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "hill", sCode, mCode, hx, hz, "hill")
        end)
    end

    function ctx.spawn_ramp(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1
        track_y(y)
        local hx, hz = 250 * sx, 250 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, true)
        register_volume("ramp", x, z, hx, hz, y - 60 * sy, y + 250 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfRamp, Objects.E_MODEL_INF_RAMP, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "ramp", sCode, mCode, hx, hz, "ramp")
        end)
    end

    function ctx.spawn_wall(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1
        track_y(y)
        local hx, hz = 250 * sx, 50 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("wall", x, z, hx, hz, y, y + 500 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfWall, Objects.E_MODEL_INF_WALL, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "wall", sCode, mCode, hx, hz, "wall")
        end)
    end

    function ctx.spawn_terrain(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1
        track_y(y - 30 * sy)
        local hx, hz = 1000 * sx, 1000 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("terrain", x, z, hx, hz, y - 680, y + 110 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfTerrain, Objects.E_MODEL_INF_TERRAIN, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "terrain", sCode, mCode, hx, hz, "terrain")
        end)
    end

    function ctx.spawn_cliff(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1
        local hx, hz = 1000 * sx, 420 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("cliff", x, z, hx, hz, y - 800, y + 1760 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfCliff, Objects.E_MODEL_INF_CLIFF, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "cliff", sCode, mCode, hx, hz, "cliff")
        end)
    end

    function ctx.spawn_bridge(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1
        track_y(y)
        local hx, hz = 200 * sx, 500 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("bridge", x, z, hx, hz, y - 60 * sy, y + 28 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfBridge, Objects.E_MODEL_INF_BRIDGE, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "bridge", sCode, mCode, hx, hz, "bridge")
        end)
    end

    function ctx.spawn_pillar(x, y, z, sRad, sy, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1
        track_y(y)
        local r = 155 * sRad
        local topY = y + 600 * sy
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("pillar", x, z, r, r, y, topY, wrap_s16(yaw), true, false, { baseY = topY, sx = sRad, sy = sy, sz = sRad })
        return spawn_non_sync_object(Objects.id_bhvInfPillar, Objects.E_MODEL_INF_PILLAR, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sRad, sy, sRad)
            Objects.configure_surface_obj(o, "pillar", sCode, mCode, r, r, "pillar")
        end)
    end

    function ctx.spawn_waterfall(x, y, z, sx, sy, yaw)
        if not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_WATERFALL or Objects.E_MODEL_INF_WATERFALL == E_MODEL_NONE then return nil end
        return spawn_non_sync_object(Objects.id_bhvInfWaterfall, Objects.E_MODEL_INF_WATERFALL, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw or 0)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx or 1.0, sy or 1.0, 1.0)
            Objects.track_local_obj(o, "waterfall")
        end)
    end

    function ctx.spawn_void_floor(x, y, z, sx, sz, yaw)
        if not can_spawn_local() then return nil end
        local vy = (y or -1650) - 250
        return spawn_non_sync_object(Objects.id_bhvInfWater, Objects.E_MODEL_INF_BLOCK, x, vy, z, function(o)
            o.oHomeY        = vy
            o.oFaceAngleYaw = wrap_s16(yaw or 0)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            o.oAnimState    = Objects.MAT_VOID
            obj_scale_xyz(o, sx or 11.5, 1.0, sz or 11.5)
            Objects.track_local_obj(o, "void")
        end)
    end

    function ctx.spawn_spinner(x, y, z, sx, sz, baseYaw, angVel, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        local hx, hz = 150 * sx, 450 * sz
        local sweepRad = math.sqrt(hx * hx + hz * hz)
        if not is_sweep_clear(x, z, sweepRad + 85, y - 95, y + 200) then
            return nil
        end
        platCount = platCount + 1
        local bYaw = wrap_s16(baseYaw)
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("spin", x, z, sweepRad + 40, sweepRad + 40, y - 80, y + 40, 0, true, true)
        track_y(y)
        return spawn_non_sync_object(Objects.id_bhvInfSpin, Objects.E_MODEL_INF_SPIN, x, y, z, function(o)
            o.oHomeX = bYaw
            o.oHomeY = angVel
            o.oFaceAngleYaw = bYaw
            o.oMoveAngleYaw = bYaw
            obj_scale_xyz(o, sx, 1.0, sz)
            Objects.configure_surface_obj(o, "spin", sCode, mCode, sweepRad, sweepRad, "spin")
        end)
    end

    function ctx.spawn_mover(x, y, z, sx, sz, dirX, dirY, dirZ, amp, speed, phase, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        local hx, hz = 250 * sx, 250 * sz
        local envRad = math.sqrt(hx * hx + hz * hz) + math.sqrt(dirX * dirX + dirZ * dirZ) * amp
        local minY = y - math.abs(dirY * amp) - 110
        local maxY = y + math.abs(dirY * amp) + 80
        platCount = platCount + 1
        Objects.platformIdSeq = Objects.platformIdSeq + 1
        local pid = Objects.platformIdSeq
        Objects.platformData[pid] = {
            kind = "mover", round = curRound,
            dirX = dirX, dirY = dirY, dirZ = dirZ,
            amp = amp, speed = speed, phase = phase,
        }
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("mover", x, z, envRad, envRad, minY, maxY, 0, true, true)
        track_y(y - math.abs(dirY * amp))
        return spawn_non_sync_object(Objects.id_bhvInfMover, Objects.E_MODEL_INF_BLOCK, x, y, z, function(o)
            o.oBehParams = pid
            o.oHomeX = x
            o.oHomeY = y
            o.oHomeZ = z
            obj_scale_xyz(o, sx, 1.1, sz)
            Objects.configure_surface_obj(o, "block", sCode, mCode, envRad, envRad, "mover")
        end)
    end

    function ctx.add_main_coin_line(x1, y1, z1, x2, y2, z2, count, arcHeight)
        table.insert(mainCoinLines, {
            x1 = x1, y1 = y1, z1 = z1,
            x2 = x2, y2 = y2, z2 = z2,
            count = count or 3, arcHeight = arcHeight or 45,
        })
    end

    function ctx.add_detour_spot(x, y, z, radius, allowTenBox)
        table.insert(detourSpots, {
            x = x, y = y, z = z,
            radius = radius or 240,
            allowTenBox = allowTenBox ~= false,
        })
    end

    function ctx.queue_enemy(x, y, z, size, kind)
        table.insert(M.pendingEnemySpots, { x = x, y = y, z = z, size = size, kind = kind })
    end

    function ctx.queue_prop(x, y, z, kind, yaw)
        table.insert(M.pendingPropSpots, { x = x, y = y, z = z, kind = kind, yaw = yaw or 0 })
    end

    function ctx.register_poi(x, y, z, label, priority)
        if not Setpieces.in_arena_bounds(x, z, 250) then return end
        table.insert(poiCandidates, {
            x = x, y = y, z = z,
            label = label or "Punto de Interes",
            priority = priority or 5,
            used = false,
        })
    end

    function ctx.register_star_spot(starId, x, y, z, label)
        if starId == 1 and not mainStarSpot then
            mainStarSpot = { x = x, y = y, z = z, label = label or "Estrella Principal" }
        else
            ctx.register_poi(x, y, z, label or ("POI " .. tostring(starId)), 10)
        end
    end

    function ctx.register_red_coin_hint(x, y, z, label, priority)
        if not Setpieces.in_arena_bounds(x, z, 250) then return end
        table.insert(redCoinHints, { x = x, y = y, z = z, label = label or "Moneda Roja", priority = priority or 7 })
    end

    function ctx.register_secret_hint(x, y, z, label, priority)
        if not Setpieces.in_arena_bounds(x, z, 250) then return end
        table.insert(secretHints, { x = x, y = y, z = z, label = label or "Secreto", priority = priority or 7 })
    end

    function ctx.register_boss_arena(x, y, z, radius, yaw, label)
        if not bossArena then
            bossArena = { x = x, y = y, z = z, radius = radius or 480, yaw = yaw or 0, label = label or "Bastion del Soberano" }
        end
    end

    function ctx.register_wing_launch(x, y, z, yaw, label)
        table.insert(wingLaunches, { x = x, y = y, z = z, yaw = yaw or 0, label = label or "Cumbre" })
    end

    function ctx.register_wing_target(x, y, z, kind, label)
        table.insert(wingTargets, { x = x, y = y, z = z, kind = kind or "peak", label = label or "Objetivo Aereo", used = false })
    end

    function ctx.register_deep_spot(x, y, z, label)
        table.insert(deepSpots, { x = x, y = y, z = z, label = label or "Fosa Abisal" })
    end

    -- 2) Ejecutar algoritmo de topologia (moldeado por macroHints)
    local topoFn = Topos.REGISTRY[topoId] or Topos.REGISTRY.terreno
    topoFn(ctx, geoRng)

    -- 3) Clasificar superficies transitables (estandar y no convencionales)
    local walkableIndices, challengeIndices = {}, {}
    for i = 2, #solidVolumes do
        local v = solidVolumes[i]
        if (not v.isDynamic) and is_walkable_kind(v.kind) and (not is_roof_volume(i, v)) then
            if v.kind == "pillar" or v.kind == "bridge" then
                table.insert(challengeIndices, i)
                table.insert(walkableIndices, i)
            elseif v.hx >= 260 and v.hz >= 260 then
                table.insert(walkableIndices, i)
                if v.kind == "octa" or v.maxY >= 240 then
                    table.insert(challengeIndices, i)
                end
            end
        end
    end

    for i = #walkableIndices, 2, -1 do
        local j = objRng:int(1, i)
        walkableIndices[i], walkableIndices[j] = walkableIndices[j], walkableIndices[i]
    end
    for i = #challengeIndices, 2, -1 do
        local j = objRng:int(1, i)
        challengeIndices[i], challengeIndices[j] = challengeIndices[j], challengeIndices[i]
    end

    -- ============================================================
    -- 4) ESTRELLAS (3..15), ARQUETIPOS VANILLA, ROJAS, SECRETOS Y NPCS
    -- ============================================================
    local usedSpecialSpots = {}
    local redCoinSpots, secretSpots = {}, {}
    local placedCoins, volCoinBudget, validBoxes = {}, {}, {}

    local function mark_special_spot(x, y, z, rad)
        table.insert(usedSpecialSpots, { x = x, y = y, z = z, rad = rad or 340 })
    end

    local function is_far_from_specials(px, py, pz, extraPad)
        local pad = extraPad or 0
        for _, sp in ipairs(usedSpecialSpots) do
            if math.abs(py - sp.y) < 320 then
                if dist2d(px, pz, sp.x, sp.z) < ((sp.rad or 300) + pad) then
                    return false
                end
            end
        end
        return true
    end

    -- Reservar el Bastion de Jefe (si lo creo topologies.lua) para que cajas/enemigos no invadan la arena
    if bossArena then
        mark_special_spot(bossArena.x, bossArena.y, bossArena.z, (bossArena.radius or 480) + 90)
    end

    local function pick_sample_on_volume(v, margin, elev, edgeBiased, rng)
        local rGen = rng or objRng
        if v.kind == "pillar" then
            if is_cylinder_clear(v.x, v.maxY, v.z, 55, 190, v.maxY) then
                return v.x, v.maxY + elev, v.z
            end
            return nil
        elseif v.kind == "bridge" then
            local lz = rGen:range(-v.hz * 0.45, v.hz * 0.45)
            local wx, wz = vol_world_point(v, 0, lz)
            local sy = get_volume_surface_y(v, wx, wz)
            if is_cylinder_clear(wx, sy, wz, 55, 190, sy) then
                return wx, sy + elev, wz
            end
            return nil
        end

        for _ = 1, 7 do
            local lx, lz
            if v.isCircle then
                local ang  = rGen:range(0, math.pi * 2.0)
                local maxR = math.max(40, v.hx - margin)
                local minR = edgeBiased and (maxR * 0.62) or 0
                local r    = rGen:range(minR, maxR)
                lx, lz = math.cos(ang) * r, math.sin(ang) * r
            else
                local maxX = math.max(40, v.hx - margin)
                local maxZ = math.max(40, v.hz - margin)
                if edgeBiased then
                    if rGen:chance(0.5) then
                        lx = (rGen:chance(0.5) and 1 or -1) * rGen:range(maxX * 0.60, maxX)
                        lz = rGen:range(-maxZ, maxZ)
                    else
                        lx = rGen:range(-maxX, maxX)
                        lz = (rGen:chance(0.5) and 1 or -1) * rGen:range(maxZ * 0.60, maxZ)
                    end
                else
                    lx = rGen:range(-maxX, maxX)
                    lz = rGen:range(-maxZ, maxZ)
                end
            end
            local wx, wz = vol_world_point(v, lx, lz)
            if Setpieces.in_arena_bounds(wx, wz, 260) then
                local sy = get_volume_surface_y(v, wx, wz)
                local ok = has_floor_support(wx, sy, wz, 70)
                if ok and is_cylinder_clear(wx, sy, wz, 65, 210, sy) then
                    return wx, ensure_above_surface(wx, sy + elev, wz, elev), wz
                end
            end
        end
        local cY = get_volume_surface_y(v, v.x, v.z)
        if Setpieces.in_arena_bounds(v.x, v.z, 260)
           and has_floor_support(v.x, cY, v.z, 60)
           and is_cylinder_clear(v.x, cY, v.z, 65, 210, cY) then
            return v.x, ensure_above_surface(v.x, cY + elev, v.z, elev), v.z
        end
        return nil
    end

    -- 4a) Estrella #1 principal
    if mainStarSpot then
        local safeY = ensure_above_surface(mainStarSpot.x, mainStarSpot.y, mainStarSpot.z, 175)
        table.insert(M.starSpots, { id = 1, x = mainStarSpot.x, y = safeY, z = mainStarSpot.z, label = mainStarSpot.label })
        M.starLabels[1] = mainStarSpot.label
        mark_special_spot(mainStarSpot.x, safeY, mainStarSpot.z, 420)
    elseif #walkableIndices > 0 then
        local bestV, bestD = solidVolumes[walkableIndices[1]], -1
        for _, vIdx in ipairs(walkableIndices) do
            local v = solidVolumes[vIdx]
            local d = dist2d(0, 0, v.x, v.z)
            if d > bestD then bestD = d; bestV = v end
        end
        local sy = get_volume_surface_y(bestV, bestV.x, bestV.z)
        table.insert(M.starSpots, { id = 1, x = bestV.x, y = sy + 200, z = bestV.z, label = "Cima del Nivel" })
        M.starLabels[1] = "Cima del Nivel"
        mark_special_spot(bestV.x, sy + 200, bestV.z, 420)
    end

    -- 4b) Monedas Rojas (8) y Secretos (5) curados con altura verificada
    local wantRedCoins = (M.targetStarCount >= 5)
    local wantSecrets  = (M.targetStarCount >= 7)

    local function populate_curated_specials(targetCount, hints, avoidA, avoidB, elev, minSep1, minSep2, edgeBiased)
        local out = {}
        for i = #hints, 2, -1 do
            local j = objRng:int(1, i)
            hints[i], hints[j] = hints[j], hints[i]
        end
        table.sort(hints, function(a, b) return (a.priority or 5) > (b.priority or 5) end)

        for _, h in ipairs(hints) do
            if #out >= targetCount then break end
            local safeY = ensure_above_surface(h.x, h.y, h.z, elev)
            if is_far_from_list(h.x, safeY, h.z, avoidA, MIN_STAR_SPECIAL_DIST, 260)
               and is_far_from_list(h.x, safeY, h.z, avoidB, 220, 240)
               and is_far_from_list(h.x, safeY, h.z, out, 280, 220)
               and is_cylinder_clear(h.x, safeY - 30, h.z, 45, 110, nil) then
                local vIdx = find_supporting_volume_at(h.x, h.z, safeY - elev, 40, nil)
                table.insert(out, { x = h.x, y = safeY, z = h.z, vIdx = vIdx })
            end
        end

        local pools  = { challengeIndices, walkableIndices }
        local passes = { minSep1, minSep2, 180 }
        for _, pool in ipairs(pools) do
            if #out >= targetCount then break end
            for _, minSep in ipairs(passes) do
                if #out >= targetCount then break end
                for _, vIdx in ipairs(pool) do
                    if #out >= targetCount then break end
                    local v = solidVolumes[vIdx]
                    local wx, wy, wz = pick_sample_on_volume(v, 130, elev, edgeBiased, objRng)
                    if wx
                       and is_far_from_list(wx, wy, wz, avoidA, MIN_STAR_SPECIAL_DIST, 280)
                       and is_far_from_list(wx, wy, wz, avoidB, 220, 260)
                       and is_far_from_list(wx, wy, wz, out, minSep, 240) then
                        table.insert(out, { x = wx, y = wy, z = wz, vIdx = vIdx })
                    end
                end
            end
        end
        return out
    end

    if wantRedCoins then
        redCoinSpots = populate_curated_specials(8, redCoinHints, M.starSpots, {}, 105, 420, 260, true)
        if #redCoinSpots < 8 then
            redCoinSpots = {}
            wantRedCoins = false
        end
    end

    if wantSecrets then
        secretSpots = populate_curated_specials(5, secretHints, M.starSpots, redCoinSpots, 120, 480, 280, true)
        if #secretSpots < 5 then
            secretSpots = {}
            wantSecrets = false
        end
    end

    local nextSpecialId = M.targetStarCount
    M.coinStarId = nextSpecialId
    M.starLabels[M.coinStarId] = "100 Monedas"
    nextSpecialId = nextSpecialId - 1

    if wantRedCoins then
        M.redCoinStarId = nextSpecialId
        M.redCoinTotal  = 8
        M.starLabels[M.redCoinStarId] = "8 Monedas Rojas"
        nextSpecialId = nextSpecialId - 1
    end

    if wantSecrets then
        M.secretStarId = nextSpecialId
        M.secretTotal  = 5
        M.starLabels[M.secretStarId] = "5 Secretos"
        nextSpecialId = nextSpecialId - 1
    end

    -- 4c) Asignar IDs a los arquetipos planificados en Parte 1 (dentro de 2..nextSpecialId)
    local reservedSlots   = {}
    local assignedArchIds = {}

    for _, kind in ipairs(plannedArch) do
        if nextSpecialId <= 1 then break end
        local sid = nextSpecialId
        nextSpecialId = nextSpecialId - 1
        assignedArchIds[sid] = kind
        if kind == "cap" then
            reservedSlots.capStarId = sid
            M.capStarId = sid
        elseif kind == "cannon" then
            reservedSlots.cannonStarId = sid
            M.cannonStarId = sid
        elseif kind == "timed" then
            reservedSlots.timedStarId = sid
            M.timedStarId = sid
        elseif kind == "boss" then
            reservedSlots.bossStarId = sid
            M.bossStarId = sid
        elseif kind == "npc" then
            M.starNpcStarId = sid
        end
    end

    local unassignedPhysIds = {}
    for id = 2, nextSpecialId do
        table.insert(unassignedPhysIds, id)
    end

    -- Helpers espaciales compartidos para archetypes.lua y npcs.lua
    local function alloc_coin_id()
        coinIdSeq = coinIdSeq + 1
        return coinIdSeq
    end

    local function spawn_coin_direct(x, y, z, isBlue)
        if not can_spawn_local() then return false end
        local worth = isBlue and 5 or 1
        local cid = alloc_coin_id()
        table.insert(placedCoins, { x = x, y = y, z = z })
        M.stats.totalCoins = M.stats.totalCoins + worth
        if isBlue then
            M.stats.blueCoins     = M.stats.blueCoins + 1
            M.stats.blueCoinValue = M.stats.blueCoinValue + worth
        else
            M.stats.detourCoins   = M.stats.detourCoins + worth
        end
        if not Objects.collectedCoins[cid] then
            local bhv = isBlue and Objects.id_bhvInfBlueCoin or Objects.id_bhvInfCoin
            local mdl = isBlue and E_MODEL_BLUE_COIN or E_MODEL_YELLOW_COIN
            spawn_non_sync_object(bhv, mdl, x, y, z, function(o)
                o.oBehParams = cid
                Objects.track_local_obj(o, isBlue and "blue_coin" or "coin")
            end)
        end
        return true
    end

    local function spawn_physical_star(starId, x, y, z, label, alreadyGot)
        local model = alreadyGot and E_MODEL_TRANSPARENT_STAR or E_MODEL_STAR
        M.starLabels[starId] = label or ("Estrella #" .. tostring(starId))
        mark_special_spot(x, y, z, 360)
        spawn_non_sync_object(Objects.id_bhvInfStar, model, x, y, z, function(o)
            o.oBehParams = starId
            o.oHomeX = x
            o.oHomeY = y
            o.oHomeZ = z
            Objects.track_local_obj(o, "star")
        end)
    end

    local function pick_flat_spot_internal(inset, forbidWater, minDistOrigin, minRad, rng)
        local rGen = rng or objRng
        local count = #walkableIndices
        if count == 0 then return nil end
        local startOffset = rGen:int(1, count)
        local reqMinDist = minDistOrigin or 650

        for step = 0, count - 1 do
            local idx = ((startOffset + step - 1) % count) + 1
            local vIdx = walkableIndices[idx]
            local v = solidVolumes[vIdx]
            if BOX_KINDS[v.kind] and ((not minRad) or (v.hx >= minRad and v.hz >= minRad)) then
                local tries = minRad and 1 or 4
                for attempt = 1, tries do
                    local wx, wz
                    if attempt == 1 then
                        wx, wz = v.x, v.z
                    else
                        local mx = math.max(30, v.hx - (inset or 150))
                        local mz = math.max(30, v.hz - (inset or 150))
                        wx, wz = vol_world_point(v, rGen:range(-mx, mx), rGen:range(-mz, mz))
                    end
                    if Setpieces.in_arena_bounds(wx, wz, 340) and dist2d(0, 0, wx, wz) >= reqMinDist then
                        local sy = get_volume_surface_y(v, wx, wz)
                        local ok, realY = has_flat_box_support(wx, sy, wz, inset or 130, forbidWater)
                        if ok and realY
                           and is_cylinder_clear(wx, realY, wz, minRad and 210 or 115, minRad and 340 or 260, realY)
                           and is_far_from_stars(wx, realY + 120, wz, 340, 280)
                           and is_far_from_list(wx, realY + 100, wz, redCoinSpots, 200, 240)
                           and is_far_from_list(wx, realY + 100, wz, secretSpots, 200, 240)
                           and is_far_from_specials(wx, realY, wz, minRad and 140 or 40) then
                            mark_special_spot(wx, realY, wz, minRad and 440 or 320)
                            return { x = wx, y = realY, z = wz, radius = math.min(v.hx, v.hz), vIdx = vIdx }
                        end
                    end
                end
            end
        end
        return nil
    end

    local helpers = {
        can_spawn_local      = can_spawn_local,
        alloc_coin_id        = alloc_coin_id,
        has_floor_support    = has_floor_support,
        spawn_physical_star  = spawn_physical_star,
        spawn_coin_direct    = spawn_coin_direct,
    }

    function helpers.pick_flat_spot(inset, forbidWater, minDistOrigin)
        return pick_flat_spot_internal(inset, forbidWater, minDistOrigin, nil, objRng)
    end

    function helpers.pick_dry_spot(inset, minDistOrigin)
        return pick_flat_spot_internal(inset, true, minDistOrigin, nil, objRng)
    end

    function helpers.pick_wide_flat_spot(minRadius, forbidWater, minDistOrigin)
        return pick_flat_spot_internal(180, forbidWater, minDistOrigin, minRadius or 400, objRng)
    end

    function helpers.pick_patrol_spot(minRadius)
        return pick_flat_spot_internal(160, true, 800, minRadius or 360, objRng)
    end

    function helpers.get_boss_arena()
        return bossArena
    end

    function helpers.pick_wing_launch()
        if #wingLaunches == 0 then return nil end
        table.sort(wingLaunches, function(a, b) return a.y > b.y end)
        local chosen = wingLaunches[1]
        mark_special_spot(chosen.x, chosen.y, chosen.z, 260)
        return chosen
    end

    function helpers.pick_wing_target(kind, fromX, fromZ, minDist)
        local reqD = minDist or 1300
        for _, wt in ipairs(wingTargets) do
            if (not wt.used) and (kind == nil or wt.kind == kind) then
                if dist2d(fromX or 0, fromZ or 0, wt.x, wt.z) >= reqD
                   and is_far_from_stars(wt.x, wt.y, wt.z, 340, 260) then
                    wt.used = true
                    mark_special_spot(wt.x, wt.y, wt.z, 360)
                    return wt
                end
            end
        end
        return nil
    end

    function helpers.pick_deep_spot(wY)
        if not wY then return nil end
        for _, ds in ipairs(deepSpots) do
            if ds.y < (wY - 380) and is_far_from_stars(ds.x, ds.y, ds.z, 340, 280) then
                mark_special_spot(ds.x, ds.y, ds.z, 340)
                return { x = ds.x, y = ds.y - 135, z = ds.z }
            end
        end
        -- Respaldo: buscar el terreno mas profundo sumergido bajo wY - 260
        local best = nil
        for _, vIdx in ipairs(walkableIndices) do
            local v = solidVolumes[vIdx]
            if BOX_KINDS[v.kind] and v.hx >= 320 and v.hz >= 320 then
                local sy = get_volume_surface_y(v, v.x, v.z)
                if sy < (wY - 260)
                   and dist2d(0, 0, v.x, v.z) >= 750
                   and is_cylinder_clear(v.x, sy, v.z, 110, 220, sy)
                   and is_far_from_stars(v.x, sy + 135, v.z, 360, 280)
                   and is_far_from_specials(v.x, sy, v.z, 40) then
                    if (not best) or sy < best.y then
                        best = { x = v.x, y = sy, z = v.z, vIdx = vIdx }
                    end
                end
            end
        end
        if best then
            mark_special_spot(best.x, best.y, best.z, 340)
        end
        return best
    end

    function helpers.pick_spot_at_distance(sx, sy, sz, minDist, maxDist, maxDy)
        for _, vIdx in ipairs(walkableIndices) do
            local v = solidVolumes[vIdx]
            local wx, wy, wz = pick_sample_on_volume(v, 130, 0, false, objRng)
            if wx then
                local d = dist2d(sx, sz, wx, wz)
                if d >= minDist and d <= maxDist and math.abs(wy - sy) <= (maxDy or 320)
                   and (not is_underwater(wy, 35))
                   and is_far_from_stars(wx, wy + 185, wz, 340, 280)
                   and is_far_from_specials(wx, wy, wz, 20) then
                    mark_special_spot(wx, wy, wz, 320)
                    return { x = wx, y = wy, z = wz, vIdx = vIdx }
                end
            end
        end
        return nil
    end

    -- Selector de terreno para Casa Rustica: usa EXCLUSIVAMENTE anomalyRng (nunca altera objRng)
    function helpers.pick_cabin_spot(rng)
        if platCount > (MAX_PLATFORMS - 8) then return nil end
        return pick_flat_spot_internal(240, true, 1050, 460, rng)
    end

    -- 4d) Construir Arquetipos Vanilla de Fase 3.5
    local archMeta = {}
    local blueSwitchCoins = 0
    if Archetypes then
        local placedArch, bCoins, meta = Archetypes.build_seed_archetypes(
            ctx, helpers, objRng, biome, baseMat, waterY, reservedSlots,
            function(sid) return M.has_current_star(levelSeed, sid) end,
            { forcedCap = plannedCap }
        )
        blueSwitchCoins  = bCoins or 0
        archMeta         = meta or {}
        M.activeArchMeta = archMeta

        if blueSwitchCoins > 0 then
            M.stats.blueSwitchCoins = blueSwitchCoins
            M.stats.blueCoinValue   = M.stats.blueCoinValue + blueSwitchCoins
            M.stats.totalCoins      = M.stats.totalCoins + blueSwitchCoins
        end

        local function reconcile_arch_slot(slotKey, sid)
            if not sid then return end
            local spot = placedArch[sid]
            if spot then
                M.starLabels[sid] = spot.label
                table.insert(M.starSpots, { id = sid, x = spot.x, y = spot.y, z = spot.z, label = spot.label, skipSpawn = true })
                M.stats.archetypeStars = M.stats.archetypeStars + 1
            else
                M[slotKey] = nil
                table.insert(unassignedPhysIds, sid)
            end
        end

        reconcile_arch_slot("capStarId",    reservedSlots.capStarId)
        reconcile_arch_slot("cannonStarId", reservedSlots.cannonStarId)
        reconcile_arch_slot("timedStarId",  reservedSlots.timedStarId)
        reconcile_arch_slot("bossStarId",   reservedSlots.bossStarId)
    else
        for sid, kind in pairs(assignedArchIds) do
            if kind ~= "npc" then
                table.insert(unassignedPhysIds, sid)
            end
        end
        M.capStarId, M.cannonStarId, M.timedStarId, M.bossStarId = nil, nil, nil, nil
    end

    -- 4e) Construir NPCs de la Periferia + Casa Rustica (exclusiva de Hash(Level_Seed + Host_ID))
    if Npcs then
        local allowCabin = (biome and biome.archetypeBias and biome.archetypeBias.allowCabin == true)
        local seedMeta = {
            biome             = biome,
            targetStarCount   = M.targetStarCount,
            forceNpcRole      = opts.forceNpcRole,
            forceCabin        = opts.forceCabin == true,
            allowCabin        = allowCabin,
            starNpcStarId     = M.starNpcStarId,
            starNpcAlreadyGot = M.starNpcStarId and M.has_current_star(levelSeed, M.starNpcStarId) or false,
            hasRedCoins       = wantRedCoins,
            hasSecrets        = wantSecrets,
            hasBlueSwitch     = archMeta.hasBlueSwitch == true,
            hasCapRoute       = archMeta.hasCapRoute == true,
            capType           = archMeta.capType,
            capTypeName       = archMeta.capTypeName,
            capVariant        = archMeta.capVariant,
            hasCannon         = archMeta.hasCannon == true,
            cannonVariant     = archMeta.cannonVariant,
            hasBoss           = archMeta.hasBoss == true,
            bossName          = archMeta.bossName,
            hasTimedSwitch    = archMeta.hasTimedSwitch == true,
        }
        Npcs.build_seed_npcs(ctx, helpers, streams, seedMeta)
        local nStats = Npcs.get_stats()
        M.stats.npcTotal = nStats.total or 0
        M.stats.hasCabin = nStats.hasCabin == true

        if M.starNpcStarId then
            if (nStats.starNpcs or 0) > 0 then
                M.starLabels[M.starNpcStarId] = "Habitante de la Periferia"
                M.stats.archetypeStars = M.stats.archetypeStars + 1
            else
                table.insert(unassignedPhysIds, M.starNpcStarId)
                M.starNpcStarId = nil
            end
        end
    elseif M.starNpcStarId then
        table.insert(unassignedPhysIds, M.starNpcStarId)
        M.starNpcStarId = nil
    end

    table.sort(unassignedPhysIds)

    -- 4f) Llenar estrellas fisicas restantes con POIs (con chequeo anti-entierro)
    for i = #poiCandidates, 2, -1 do
        local j = objRng:int(1, i)
        poiCandidates[i], poiCandidates[j] = poiCandidates[j], poiCandidates[i]
    end
    table.sort(poiCandidates, function(a, b) return (a.priority or 5) > (b.priority or 5) end)

    local physCursor = 1
    for _, poi in ipairs(poiCandidates) do
        if physCursor > #unassignedPhysIds then break end
        local safeY = ensure_above_surface(poi.x, poi.y, poi.z, 185)
        if is_far_from_stars(poi.x, safeY, poi.z, MIN_STAR_STAR_DIST, 260)
           and is_far_from_list(poi.x, safeY, poi.z, redCoinSpots, 200, 260)
           and is_far_from_list(poi.x, safeY, poi.z, secretSpots, 200, 260)
           and is_far_from_specials(poi.x, safeY, poi.z, -60) then
            local sid = unassignedPhysIds[physCursor]
            physCursor = physCursor + 1
            poi.used = true
            table.insert(M.starSpots, { id = sid, x = poi.x, y = safeY, z = poi.z, label = poi.label })
            M.starLabels[sid] = poi.label
        end
    end

    for _, poi in ipairs(poiCandidates) do
        if not poi.used then
            local _, realY = find_supporting_volume_at(poi.x, poi.z, poi.y - 205, 55, nil)
            if realY ~= nil then
                table.insert(detourSpots, {
                    x = poi.x, y = realY, z = poi.z,
                    radius = 230, allowTenBox = true,
                })
            end
        end
    end

    -- 4g) Muestreo por punto mas lejano para completar cualquier estrella fisica restante
    local fallbackNames = {
        "Mirador Lejano", "Rincon Oculto", "Terraza Elevada", "Atalaya del Borde",
        "Reliquia del Sendero", "Pilar Olvidado", "Cruce del Horizonte", "Senda Secreta",
        "Balcon Remoto", "Cumbre Lateral", "Refugio Perdido", "Marca del Explorador",
    }
    local distPasses = { 620, 400, 260, 140 }
    for _, minDist in ipairs(distPasses) do
        while physCursor <= #unassignedPhysIds do
            local bestSpot, bestMinD = nil, -1
            for _, vIdx in ipairs(walkableIndices) do
                local v = solidVolumes[vIdx]
                local wx, wy, wz = pick_sample_on_volume(v, 140, 195, false, objRng)
                if wx
                   and dist2d(0, 0, wx, wz) >= 560
                   and is_far_from_list(wx, wy, wz, redCoinSpots, 180, 260)
                   and is_far_from_list(wx, wy, wz, secretSpots, 180, 260) then
                    local nearest = 999999
                    for _, st in ipairs(M.starSpots) do
                        local d = dist2d(wx, wz, st.x, st.z)
                        if math.abs(wy - st.y) > 280 then d = d + 350 end
                        if d < nearest then nearest = d end
                    end
                    if nearest >= minDist and nearest > bestMinD then
                        bestMinD = nearest
                        bestSpot = { x = wx, y = wy, z = wz }
                    end
                end
            end
            if not bestSpot then break end
            local sid = unassignedPhysIds[physCursor]
            physCursor = physCursor + 1
            local lbl = fallbackNames[((sid - 1) % #fallbackNames) + 1]
            table.insert(M.starSpots, { id = sid, x = bestSpot.x, y = bestSpot.y, z = bestSpot.z, label = lbl })
            M.starLabels[sid] = lbl
        end
    end

    while physCursor <= #unassignedPhysIds and #walkableIndices > 0 do
        local sid = unassignedPhysIds[physCursor]
        physCursor = physCursor + 1
        local v = solidVolumes[walkableIndices[((sid - 1) % #walkableIndices) + 1]]
        local sy = get_volume_surface_y(v, v.x, v.z)
        local lbl = fallbackNames[((sid - 1) % #fallbackNames) + 1]
        table.insert(M.starSpots, { id = sid, x = v.x, y = sy + 195, z = v.z, label = lbl })
        M.starLabels[sid] = lbl
    end

    local physicalCount = 0
    for _, st in ipairs(M.starSpots) do
        if not st.skipSpawn then
            physicalCount = physicalCount + 1
        end
    end
    M.stats.targetStars      = M.targetStarCount
    M.stats.physicalStars    = physicalCount
    M.stats.platformsSpawned = platCount

    -- ============================================================
    -- 5) SPAWNEAR ESTRELLAS FISICAS, ROJAS, SECRETOS Y PORTAL DE SALIDA
    -- ============================================================
    for _, st in ipairs(M.starSpots) do
        if st.id == 1 then
            Objects.mainStarPos.x = st.x
            Objects.mainStarPos.y = st.y
            Objects.mainStarPos.z = st.z
        end
        if not st.skipSpawn then
            local already = M.has_current_star(levelSeed, st.id)
            local model = already and E_MODEL_TRANSPARENT_STAR or E_MODEL_STAR
            spawn_non_sync_object(Objects.id_bhvInfStar, model, st.x, st.y, st.z, function(o)
                o.oBehParams = st.id
                o.oHomeX = st.x
                o.oHomeY = st.y
                o.oHomeZ = st.z
                Objects.track_local_obj(o, "star")
            end)
        end
    end

    for idx, rc in ipairs(redCoinSpots) do
        table.insert(placedCoins, { x = rc.x, y = rc.y, z = rc.z })
        if rc.vIdx then volCoinBudget[rc.vIdx] = (volCoinBudget[rc.vIdx] or 0) + 2 end
        M.stats.redCoins     = M.stats.redCoins + 1
        M.stats.redCoinValue = M.stats.redCoinValue + 2
        M.stats.totalCoins   = M.stats.totalCoins + 2
        spawn_non_sync_object(Objects.id_bhvInfRedCoin, E_MODEL_RED_COIN, rc.x, rc.y, rc.z, function(o)
            o.oBehParams = idx
            Objects.track_local_obj(o, "red_coin")
        end)
    end

    for idx, sc in ipairs(secretSpots) do
        M.stats.secrets = M.stats.secrets + 1
        spawn_non_sync_object(Objects.id_bhvInfSecret, E_MODEL_SPARKLES, sc.x, sc.y, sc.z, function(o)
            o.oBehParams = idx
            o.oHomeX = sc.x
            o.oHomeY = sc.y
            o.oHomeZ = sc.z
            Objects.track_local_obj(o, "secret")
        end)
    end

    if Hub then
        Hub.spawn_seed_exit_portal()
    end

    -- ============================================================
    -- 6) ECONOMIA DE MONEDAS EN 3 CAPAS RESPETANDO EL POOL DE 240 OBJETOS
    -- ============================================================
    local function is_coin_spot_free(x, y, z, minSep)
        local sep = minSep or 95
        if not is_far_from_stars(x, y, z, MIN_STAR_COIN_DIST, 240) then return false end
        if not is_far_from_list(x, y, z, secretSpots, 160, 200) then return false end
        for _, c in ipairs(placedCoins) do
            if math.abs(y - c.y) < 110 and dist2d(x, z, c.x, c.z) < sep then
                return false
            end
        end
        if not is_cylinder_clear(x, y - 30, z, 36, 70, nil) then return false end
        return true
    end

    local function spawn_coin(x, y, z, isMainPath, isBlue, minSep, volIdx)
        if not can_spawn_local() then return false end
        local safeY = ensure_above_surface(x, y, z, 72)
        if not is_coin_spot_free(x, safeY, z, minSep) then return false end
        local worth = isBlue and 5 or 1
        local cid = alloc_coin_id()
        table.insert(placedCoins, { x = x, y = safeY, z = z })

        if volIdx then volCoinBudget[volIdx] = (volCoinBudget[volIdx] or 0) + worth end
        M.stats.totalCoins = M.stats.totalCoins + worth
        if isBlue then
            M.stats.blueCoins     = M.stats.blueCoins + 1
            M.stats.blueCoinValue = M.stats.blueCoinValue + worth
        elseif isMainPath then
            M.stats.mainPathCoins = M.stats.mainPathCoins + worth
        else
            M.stats.detourCoins   = M.stats.detourCoins + worth
        end

        if not Objects.collectedCoins[cid] then
            local bhv = isBlue and Objects.id_bhvInfBlueCoin or Objects.id_bhvInfCoin
            local mdl = isBlue and E_MODEL_BLUE_COIN or E_MODEL_YELLOW_COIN
            spawn_non_sync_object(bhv, mdl, x, safeY, z, function(o)
                o.oBehParams = cid
                Objects.track_local_obj(o, isBlue and "blue_coin" or "coin")
            end)
        end
        return true
    end

    local function spawn_coin_line(line, isMainPath)
        for i = 1, line.count do
            if isMainPath and M.stats.mainPathCoins >= MAIN_COIN_CAP then return end
            if not can_spawn_local() then return end
            local t = i / (line.count + 1)
            local arc = math.sin(t * math.pi) * (line.arcHeight or 0)
            spawn_coin(
                line.x1 + (line.x2 - line.x1) * t,
                line.y1 + (line.y2 - line.y1) * t + 85 + arc,
                line.z1 + (line.z2 - line.z1) * t,
                isMainPath, false, 80, nil
            )
        end
    end

    local function spawn_grounded_ring(cx, cy, cz, radius, count, volIdx)
        local placed = 0
        for i = 0, count - 1 do
            if not can_spawn_local() then break end
            local ang = (i / count) * math.pi * 2.0
            local tx = cx + math.cos(ang) * radius
            local tz = cz + math.sin(ang) * radius
            local ok, sy = has_floor_support(tx, cy, tz, 55)
            if ok and sy then
                if spawn_coin(tx, sy + 75, tz, false, false, 115, volIdx) then
                    placed = placed + 1
                end
            end
        end
        return placed
    end

    local function find_clear_spot(x, y, z, radius, height, needFloor, floorInset, avoidBoxes, minBoxSep, minStarDist, strictBoxFloor, forbidWater)
        local offsets = {
            { 0, 0 },
            { 240, 0 }, { -240, 0 }, { 0, 240 }, { 0, -240 },
            { 220, 220 }, { -220, 220 }, { 220, -220 }, { -220, -220 },
            { 360, 0 }, { -360, 0 }, { 0, 360 }, { 0, -360 },
            { 300, 300 }, { -300, 300 }, { 300, -300 }, { -300, -300 },
        }
        local boxSep = minBoxSep or 380
        for _, off in ipairs(offsets) do
            local tx = x + off[1]
            local tz = z + off[2]
            local floorOk, realY = true, y
            if strictBoxFloor then
                floorOk, realY = has_flat_box_support(tx, y, tz, floorInset, forbidWater)
            elseif needFloor then
                floorOk, realY = has_floor_support(tx, y, tz, floorInset)
            end

            if floorOk and realY and (not (forbidWater and is_underwater(realY, 35)))
               and is_cylinder_clear(tx, realY, tz, radius, height, needFloor and realY or nil)
               and is_far_from_specials(tx, realY, tz, -40) then
                local starCheckY = realY + (avoidBoxes and 185 or 90)
                local starOk = (not minStarDist)
                    or (is_far_from_stars(tx, starCheckY, tz, minStarDist, 320)
                        and is_far_from_list(tx, starCheckY, tz, redCoinSpots, 190, 240)
                        and is_far_from_list(tx, starCheckY, tz, secretSpots, 190, 240))
                if starOk then
                    local boxOk = true
                    if avoidBoxes then
                        for _, prev in ipairs(avoidBoxes) do
                            if dist2d(tx, tz, prev.x, prev.z) < boxSep and math.abs(realY - prev.y) < 240 then
                                boxOk = false
                                break
                            end
                        end
                    end
                    if boxOk then
                        return tx, realY, tz
                    end
                end
            end
        end
        return nil
    end

    local function try_accept_box(bx, by, bz, wantTenCoins, volIdx)
        if #validBoxes >= MAX_BOXES then return false end
        local useTen = wantTenCoins and has_flat_box_support(bx, by, bz, 220, true)
        local inset  = useTen and 165 or 115
        local cx, cy, cz = find_clear_spot(bx, by, bz, 115, 320, true, inset, validBoxes, 400, MIN_STAR_BOX_DIST, true, true)
        if not cx then
            if useTen then
                useTen = false
                cx, cy, cz = find_clear_spot(bx, by, bz, 115, 320, true, 110, validBoxes, 400, MIN_STAR_BOX_DIST, true, true)
            end
            if not cx then return false end
        end

        table.insert(validBoxes, { x = cx, y = cy, z = cz, tenCoins = useTen })
        local worth = useTen and 10 or 3
        if volIdx then volCoinBudget[volIdx] = (volCoinBudget[volIdx] or 0) + worth end
        M.stats.boxCoins   = M.stats.boxCoins + worth
        M.stats.totalCoins = M.stats.totalCoins + worth
        return true
    end

    -- CAPA 1: Monedas guia en ruta principal
    for _, line in ipairs(mainCoinLines) do
        spawn_coin_line(line, true)
    end

    -- CAPA 2A: Plataformas no convencionales (puentes inf_bridge y coronas inf_pillar)
    for i = 2, #solidVolumes do
        if M.stats.totalCoins >= targetCoins or not can_spawn_local() then break end
        local v = solidVolumes[i]
        if v.kind == "bridge" then
            for k = -1, 1 do
                if M.stats.totalCoins >= targetCoins then break end
                local wx, wz = vol_world_point(v, 0, k * (v.hz * 0.45))
                local sy = get_volume_surface_y(v, wx, wz)
                spawn_coin(wx, sy + 82 + (1 - math.abs(k)) * 22, wz, false, false, 110, i)
            end
        elseif v.kind == "pillar" then
            if is_cylinder_clear(v.x, v.maxY, v.z, 50, 180, v.maxY) then
                spawn_coin(v.x, v.maxY + 92, v.z, false, true, 140, i)
            end
        end
    end

    -- CAPA 2B: Recompensas en desvios y POIs sobrantes
    for _, d in ipairs(detourSpots) do
        local vIdx, realY = find_supporting_volume_at(d.x, d.z, d.y, 50, nil)
        if realY then
            local safeR = math.min(d.radius or 220, 260)
            if #Objects.trackedLocalObjs < 145 then
                spawn_grounded_ring(d.x, realY, d.z, safeR, 4, vIdx)
            end

            local bAng  = objRng:range(0, math.pi * 2.0)
            local bDist = math.min(safeR * 0.78, 210)
            local bx = d.x + math.cos(bAng) * bDist
            local bz = d.z + math.sin(bAng) * bDist
            local okB, bY = has_floor_support(bx, realY, bz, 70)
            if okB and bY then
                spawn_coin(bx, bY + 135, bz, false, true, 125, vIdx)
            end

            try_accept_box(d.x, realY, d.z, d.allowTenBox, vIdx)
        end
    end

    -- CAPA 3: Distribucion organica con preferencia por monedas azules (+5)
    if M.stats.totalCoins < targetCoins then
        table.sort(walkableIndices, function(a, b)
            return (volCoinBudget[a] or 0) < (volCoinBudget[b] or 0)
        end)

        for _, vIdx in ipairs(walkableIndices) do
            if M.stats.totalCoins >= targetCoins then break end
            local v = solidVolumes[vIdx]
            local used = volCoinBudget[vIdx] or 0

            if used <= (MAX_COINS_PER_VOLUME - 5) then
                if #validBoxes < MAX_BOXES and BOX_KINDS[v.kind] and v.hx >= 420 and v.hz >= 420 and used <= 6 and objRng:chance(0.45) then
                    local ox = objRng:range(-v.hx * 0.35, v.hx * 0.35)
                    local oz = objRng:range(-v.hz * 0.35, v.hz * 0.35)
                    local wx, wz = vol_world_point(v, ox, oz)
                    local sy = get_volume_surface_y(v, wx, wz)
                    try_accept_box(wx, sy, wz, true, vIdx)
                end

                if M.stats.totalCoins < targetCoins and can_spawn_local() and (volCoinBudget[vIdx] or 0) <= (MAX_COINS_PER_VOLUME - 5) then
                    for _ = 1, 4 do
                        local wx, wy, wz = pick_sample_on_volume(v, 140, objRng:chance(0.55) and 130 or 85, true, objRng)
                        if wx and spawn_coin(wx, wy, wz, false, true, 220, vIdx) then
                            break
                        end
                    end
                end
            end
        end
    end

    if M.stats.totalCoins < targetCoins and #Objects.trackedLocalObjs < 160 then
        table.sort(walkableIndices, function(a, b)
            return (volCoinBudget[a] or 0) < (volCoinBudget[b] or 0)
        end)
        for _, vIdx in ipairs(walkableIndices) do
            if M.stats.totalCoins >= targetCoins or #Objects.trackedLocalObjs >= 168 then break end
            local v = solidVolumes[vIdx]
            if (volCoinBudget[vIdx] or 0) <= (MAX_COINS_PER_VOLUME - 3) and v.hx >= 340 and v.hz >= 340 and v.kind ~= "bridge" and v.kind ~= "pillar" then
                local side = objRng:chance(0.5) and 1 or -1
                local edgeOff = math.max(100, v.hx - 160) * side
                local span = math.min(320, math.max(120, v.hz - 180))
                for k = -1, 1 do
                    if M.stats.totalCoins >= targetCoins then break end
                    local wx, wz = vol_world_point(v, edgeOff, k * (span * 0.55))
                    local sy = get_volume_surface_y(v, wx, wz)
                    if has_floor_support(wx, sy, wz, 65) then
                        spawn_coin(wx, sy + 78, wz, false, false, 110, vIdx)
                    end
                end
            end
        end
    end

    if M.stats.totalCoins < targetCoins and #walkableIndices > 0 then
        table.sort(walkableIndices, function(a, b)
            return (volCoinBudget[a] or 0) < (volCoinBudget[b] or 0)
        end)
        for pass = 1, 2 do
            for _, vIdx in ipairs(walkableIndices) do
                if M.stats.totalCoins >= targetCoins or not can_spawn_local() then break end
                local v = solidVolumes[vIdx]
                if (volCoinBudget[vIdx] or 0) < (MAX_COINS_PER_VOLUME + 12) then
                    local wx, wy, wz = pick_sample_on_volume(v, 110, 145 + (pass - 1) * 35, true, objRng)
                    if wx then
                        spawn_coin(wx, wy, wz, false, true, 220, vIdx)
                    end
                end
            end
        end
    end

    M.pendingBoxSpots = validBoxes

    -- 7) Validar enemigos y props vanilla (nunca sumergidos ni dentro del Bastion/cabana)
    local validEnemies = {}
    for _, spot in ipairs(M.pendingEnemySpots) do
        local isAir = (spot.kind == "air")
        local ex, ey, ez = find_clear_spot(
            spot.x, spot.y, spot.z,
            isAir and 130 or 145,
            isAir and 180 or 220,
            not isAir, 135, nil, nil, MIN_STAR_ENEMY_DIST, false, not isAir
        )
        if ex then
            table.insert(validEnemies, { x = ex, y = ey, z = ez, size = spot.size, kind = spot.kind })
        end
    end
    M.pendingEnemySpots = validEnemies

    local validProps = {}
    for _, p in ipairs(M.pendingPropSpots) do
        if #validProps >= MAX_PROPS then break end
        local okP, py = has_flat_box_support(p.x, p.y, p.z, 90, true)
        if okP and py and (not is_underwater(py, 45)) and is_far_from_stars(p.x, py + 80, p.z, 260, 260) then
            table.insert(validProps, { x = p.x, y = py, z = p.z, kind = p.kind, yaw = p.yaw or 0 })
        end
    end
    M.pendingPropSpots = validProps

    -- 8) Aplicar plano de agua fisico (COL_WATER_BOX) y visual (inf_water)
    Objects.apply_water_level(M.currentWaterLevel, waterStyle)

    M.killPlaneY = math.max(-6400, M.lowestPlatformY - 1350)
end

function M.build_sync_entities(levelSeed, hostId, enemiesEnabled)
    if not network_is_server() then return end
    if not gNetworkPlayers[0].currAreaSyncValid then return end
    if M.syncEntitiesBuilt then return end

    M.syncEntitiesBuilt = true
    local streams = PRNGMod.create_seed_streams(levelSeed, hostId)
    local objRng  = streams.obj_rng

    -- Arquetipos sincronizados vanilla: cajas de gorras, canones abiertos, interruptor azul y peligros Metal Cap
    if Archetypes then
        Archetypes.spawn_sync_archetypes()
    end

    for _, box in ipairs(M.pendingBoxSpots) do
        if id_bhvExclamationBox and E_MODEL_EXCLAMATION_BOX then
            local boxType = box.tenCoins and 6 or 5
            spawn_sync_object(id_bhvExclamationBox, E_MODEL_EXCLAMATION_BOX, box.x, box.y + 185, box.z, function(o)
                o.oBehParams2ndByte = boxType
                o.oBehParams = (boxType << 16)
            end)
        end
    end

    local function spawn_prop_safe(bhv, model, x, y, z, yaw)
        if not bhv or not model then return false end
        spawn_sync_object(bhv, model, x, y, z, function(o)
            o.oFaceAngleYaw = yaw or 0
            o.oMoveAngleYaw = yaw or 0
        end)
        return true
    end

    for _, p in ipairs(M.pendingPropSpots) do
        local k = p.kind
        if k == "crate" then
            spawn_prop_safe(id_bhvBreakableBox, E_MODEL_BREAKABLE_BOX, p.x, p.y + 100, p.z, p.yaw)
        elseif k == "crate_small" or k == "tree_bubbly" or k == "tree_palm" or k == "sign" then
            spawn_prop_safe(id_bhvBreakableBoxSmall, E_MODEL_BREAKABLE_BOX_SMALL, p.x, p.y + 70, p.z, p.yaw)
        elseif k == "metal_box" then
            spawn_prop_safe(id_bhvPushableMetalBox, E_MODEL_METAL_BOX, p.x, p.y + 100, p.z, p.yaw)
        elseif k == "flame_blue" then
            spawn_prop_safe(id_bhvFlame, E_MODEL_BLUE_FLAME, p.x, p.y + 35, p.z, p.yaw)
        elseif k == "flame_red" then
            spawn_prop_safe(id_bhvFlame, E_MODEL_RED_FLAME, p.x, p.y + 35, p.z, p.yaw)
        elseif k == "heart" then
            spawn_prop_safe(id_bhvSpinningHeart, E_MODEL_HEART, p.x, p.y + 95, p.z, p.yaw)
        end
    end

    if not enemiesEnabled then return end

    local function spawn_enemy_safe(bhv, model, x, y, z)
        if not bhv or not model then return false end
        spawn_sync_object(bhv, model, x, y, z, function(o)
            o.oHomeX = x
            o.oHomeY = y
            o.oHomeZ = z
        end)
        return true
    end

    local enemyCount = 0
    for _, spot in ipairs(M.pendingEnemySpots) do
        if enemyCount >= MAX_ENEMIES then break end
        if objRng:chance(0.78) then
            local spawned = false
            if spot.kind == "air" then
                if objRng:chance(0.55) then
                    spawned = spawn_enemy_safe(id_bhvFlyGuy, E_MODEL_FLYGUY, spot.x, spot.y + 70, spot.z)
                else
                    spawned = spawn_enemy_safe(id_bhvCirclingAmp, E_MODEL_AMP, spot.x, spot.y + 40, spot.z)
                end
            else
                local eRoll = objRng:int(1, 100)
                if eRoll <= 38 then
                    spawned = spawn_enemy_safe(id_bhvGoomba, E_MODEL_GOOMBA, spot.x, spot.y + 25, spot.z)
                elseif eRoll <= 68 then
                    spawned = spawn_enemy_safe(id_bhvBobomb, E_MODEL_BLACK_BOBOMB, spot.x, spot.y + 25, spot.z)
                elseif eRoll <= 86 then
                    spawned = spawn_enemy_safe(id_bhvFlame, E_MODEL_RED_FLAME, spot.x, spot.y + 25, spot.z)
                elseif spot.size >= 1.35 then
                    spawned = spawn_enemy_safe(id_bhvChuckya, E_MODEL_CHUCKYA, spot.x, spot.y + 25, spot.z)
                else
                    spawned = spawn_enemy_safe(id_bhvGoomba, E_MODEL_GOOMBA, spot.x, spot.y + 25, spot.z)
                end
            end
            if spawned then
                enemyCount = enemyCount + 1
            end
        end
    end
end

return M
-- world/stars_objects.lua
-- Orquestador completo de generacion de nivel (Fase 3.6):
-- Pre-seleccion macroHints (Wing Cap, Metal Cap profundo, bossKind + Maestria para anillo
-- lava->agua), soporte de los 17 actores C, 4 tamanos dinamicos, Semillas Enlazadas
-- bidireccionales por par de semillas + Host_ID, garante anti-incompletable de >=120 monedas
-- (fix semilla 1647569362), arquetipos vanilla reales y presupuesto seguro (<240 objetos).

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
local Mountains  = nil

local MAX_PLATFORMS        = 200
local MAX_LOCAL_OBJECTS    = 192 -- Deja ~48 slots libres para Mario, cajas, canones, enemigos y chispas
local MAX_ENEMIES          = 16
local MAX_BOXES            = 6
local MAX_PROPS            = 14
local MAIN_COIN_CAP        = 44
local MAX_COINS_PER_VOLUME = 18

-- Margenes anti-solapamiento respecto a estrellas y coleccionables especiales
local MIN_STAR_STAR_DIST    = 520
local MIN_STAR_BOX_DIST     = 350
local MIN_STAR_COIN_DIST    = 175
local MIN_STAR_ENEMY_DIST   = 230
local MIN_STAR_SPECIAL_DIST = 250

-- Mascaras involutivas para Semillas Enlazadas bidireccionales (A <-> B permanentes)
local LINK_MASK_PRIMARY   = 0x1A5C3E27
local LINK_MASK_SECONDARY = 0x2E71B459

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
M.killPlaneY          = -2200
M.currentBiome        = nil
M.currentTopology     = "terreno"
M.currentSizeClass    = "estandar"
M.currentSurface      = 0
M.currentWaterLevel   = nil
M.currentStreams      = nil
M.overrideActive      = false
M.debugSessionStars   = {}
M.debugSessionMastery = {}
M.activeArchMeta      = {}
M.activeLinkedSeeds   = {} -- { { seed, sealed, style, label }, ... }
M.spawnPos            = nil -- { x, y, z, yaw } spawn dinamico (planicies perifericas y montanas TTM/CCM)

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
    sizeClass        = "estandar",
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
    linkedOpenCount  = 0,
    linkedTotalCount = 0,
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
    local dx, dz = bx - ax, bz - az
    return math.sqrt(dx * dx + dz * dz)
end

local function roll_star_count(geoRng)
    local roll = geoRng:int(1, 1000)
    local acc = 0
    for _, row in ipairs(STAR_COUNT_WEIGHTS) do
        acc = acc + row.weight
        if roll <= acc then return row.count end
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

-- Involucion XOR exacta: partner(partner(S)) == S (enlace permanente y bidireccional)
local function compute_partner_seed(seed, mask)
    local s = math.floor(tonumber(seed) or 1) & 0x7FFFFFFF
    if s <= 0 then s = 1 end
    local p = (s ~ mask) & 0x7FFFFFFF
    if p <= 0 or p == s then return nil end
    return p
end

-- Par (A, B) decide si existe enlace permanente; Host_ID decide si esta abierto o sellado
local function evaluate_link_pair(seedA, seedB, hostId, slotIdx)
    if not seedB then return false, false end
    local lo, hi   = math.min(seedA, seedB), math.max(seedA, seedB)
    local pairHash = PRNGMod.hash_pair(lo, hi + slotIdx * 997)
    local thresh   = (slotIdx == 1) and 68 or 34
    if (pairHash % 100) >= thresh then
        return false, false
    end
    local hostHash = PRNGMod.hash_pair(pairHash, math.floor(tonumber(hostId) or 1))
    local sealed   = ((hostHash % 100) >= 82) -- 18% sellado/alterado segun el ID del Host
    return true, sealed
end

local function sample_terrain_local_y(lx, lz)
    local gx = (lx + 1000.0) / 500.0
    local gz = (lz + 1000.0) / 500.0
    if gx < 0 then gx = 0 elseif gx > 4 then gx = 4 end
    if gz < 0 then gz = 0 elseif gz > 4 then gz = 4 end

    local ix, iz = math.floor(gx), math.floor(gz)
    if ix >= 4 then ix = 3 end
    if iz >= 4 then iz = 3 end
    local fx, fz = gx - ix, gz - iz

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

function M.init(prngModule, storageModule, objectsModule, biomesModule, setpiecesModule, toposModule, archetypesModule, npcsModule, hubModule, mountainsModule)
    PRNGMod    = prngModule
    Storage    = storageModule
    Objects    = objectsModule
    Biomes     = biomesModule
    Setpieces  = setpiecesModule
    Topos      = toposModule
    Archetypes = archetypesModule
    Npcs       = npcsModule
    Hub        = hubModule
    Mountains  = mountainsModule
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
        if not M.debugSessionStars[key] then M.debugSessionStars[key] = {} end
        if M.debugSessionStars[key][starId] then return false end
        M.debugSessionStars[key][starId] = true
        return true
    end
    return Storage.record_star(seed, bId, starId, M.targetStarCount, M.currentTopology)
end

function M.get_current_seed_star_count(seed)
    local count = 0
    for id = 1, M.targetStarCount do
        if M.has_current_star(seed, id) then count = count + 1 end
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
    if Archetypes then Archetypes.clear_sync_archetypes() end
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
    delete_all_with_bhv(id_bhvTree)
    M.syncEntitiesBuilt = false
end

function M.clear_level()
    Objects.clear_all_local_objects()
    M.clear_sync_entities()
    if Archetypes then Archetypes.reset() end
    if Npcs then Npcs.reset() end
    if Mountains and Mountains.reset_seqs then Mountains.reset_seqs() end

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
    M.activeLinkedSeeds       = {}
    M.spawnPos                = nil
    M.lowestPlatformY         = 0
    M.killPlaneY              = -2200
    M.currentSizeClass        = "estandar"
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
        platformsSpawned = 0, sizeClass = "estandar", targetStars = 3, scaleTier = 1,
        physicalStars = 0, archetypeStars = 0, redCoins = 0, redCoinValue = 0, secrets = 0,
        mainPathCoins = 0, detourCoins = 0, blueCoins = 0, blueCoinValue = 0,
        blueSwitchCoins = 0, boxCoins = 0, totalCoins = 0,
        npcTotal = 0, hasCabin = false, linkedOpenCount = 0, linkedTotalCount = 0,
        anomalyPreview = 0, dropRollPct = 0,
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
    local forcedMtn = nil
    if opts.mtnOverride and opts.mtnOverride ~= "" then
        local mk = tostring(opts.mtnOverride):lower():match("^%s*(.-)%s*$")
        if mk == "bob" or mk == "ttm" or mk == "ccm" or mk == "thi" then forcedMtn = mk end
    end

    local forcedShape = nil
    if opts.mtnShape and opts.mtnShape ~= "" then
        local sk = tostring(opts.mtnShape):lower():match("^%s*(.-)%s*$")
        if sk == "circle" or sk == "hex" or sk == "pent" or sk == "square" or sk == "tri" then
            forcedShape = sk
        end
    end

    M.overrideActive = (forcedBiome ~= nil) or (forcedTopo ~= nil) or (forcedStars ~= nil)
        or (forcedSurface ~= nil) or (forcedWater ~= nil) or (forcedArch ~= nil)
        or (forcedMtn ~= nil) or (forcedShape ~= nil)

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
    local hasSeedMastery = M.has_current_mastery(levelSeed)

    -- 1b) Pre-seleccion determinista de arquetipos, bossKind y macroHints ANTES de moldear la topologia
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
    local plannedBoss = nil
    local function add_planned_arch(kind)
        for _, c in ipairs(plannedArch) do if c == kind then return end end
        table.insert(plannedArch, kind)
    end

    if forcedArch == "wing" or forcedArch == "metal" or forcedArch == "vanish" then
        add_planned_arch("cap"); plannedCap = forcedArch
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
        if topoId ~= "cuevas" then table.insert(capOpts, "wing") end
        local bias = biome and biome.archetypeBias and biome.archetypeBias.cap or nil
        if bias and (bias ~= "wing" or topoId ~= "cuevas") and objRng:chance(0.55) then
            plannedCap = bias
        else
            plannedCap = objRng:pick(capOpts)
        end
    end

    if hasPlannedBoss then
        local bPref = biome and biome.archetypeBias and biome.archetypeBias.boss or nil
        local bPool = { "king_bobomb", "whomp_king", "big_bully" }
        plannedBoss = (bPref and objRng:chance(0.60)) and bPref or objRng:pick(bPool)
    end

    local macroHints = {
        wantWingCap   = (plannedCap == "wing") and (topoId ~= "cuevas"),
        wantDeepWater = (plannedCap == "metal") and (waterY ~= nil),
        wantBoss      = hasPlannedBoss,
        bossKind      = plannedBoss,
        hasMastery    = hasSeedMastery,
        mtnOverride   = forcedMtn,
        mtnShape      = forcedShape,
    }

    local targetCoins   = (M.scaleTier == 1) and 150 or ((M.scaleTier == 2) and 170 or 190)
    local curRound      = gGlobalSyncTable.roundId or 1
    local platCount     = 0
    local coinIdSeq     = 0
    local linkedPortSeq = 800 -- Rango reservado en Objects.portalData para pasajes enlazados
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
    local linkAnchors   = {}
    local auxCapBoxes   = {}
    local auxCannons    = {}
    local mountainZones = {}
    local protectedBoxes = {}
    local lagoonBasins  = {}
    local wrap_s16      = PRNGMod.wrap_s16

    local function can_spawn_local()
        return #Objects.trackedLocalObjs < MAX_LOCAL_OBJECTS
    end

    local function is_underwater(y, margin)
        if M.currentWaterLevel == nil then return false end
        return y < (M.currentWaterLevel + (margin or 35))
    end

    local function track_y(y)
        if y < M.lowestPlatformY then M.lowestPlatformY = y end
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
        local dx, dz = px - v.x, pz - v.z
        return dx * v.cosY - dz * v.sinY, dx * v.sinY + dz * v.cosY
    end

    local function point_in_vol_xz(px, pz, v, pad)
        local dx, dz = px - v.x, pz - v.z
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
        return v.x + lx * v.cosY + lz * v.sinY, v.z - lx * v.sinY + lz * v.cosY
    end

    local function get_volume_surface_y(v, wx, wz)
        if v.kind == "terrain" then
            local lx, lz = world_to_local_xz(v, wx, wz)
            return v.baseY + sample_terrain_local_y(lx / v.sx, lz / v.sz) * v.sy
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
        elseif v.kind == "mtn_road" then
            local _, lz = world_to_local_xz(v, wx, wz)
            local t = math.max(0.0, math.min(1.0, ((lz / v.sz) + 500.0) / 1000.0))
            return v.baseY + (250.0 * t) * v.sy
        end
        return v.maxY
    end

    local function ensure_above_surface(px, py, pz, minClearance)
        local outY = py
        for _, v in ipairs(solidVolumes) do
            if (not v.isDynamic) and v.kind ~= "cliff" and v.kind ~= "wall" and v.kind ~= "cannon_pit"
               and v.kind ~= "edge_slope" and v.kind ~= "edge_corner"
               and v.kind ~= "mtn_helix" and v.kind ~= "mtn_wf_gorge" and v.kind ~= "mtn_seg"
               and v.kind ~= "mountain_cave" then
                if point_in_vol_xz(px, pz, v, 35) then
                    local sy = get_volume_surface_y(v, px, pz)
                    if sy >= (outY - 140) and sy <= (outY + 165) then
                        local safeY = sy + (minClearance or 110)
                        if safeY > outY then outY = safeY end
                    end
                end
            end
        end
        return outY
    end

    local function is_walkable_kind(kind)
        return kind == "block" or kind == "octa" or kind == "terrain" or kind == "bridge"
            or kind == "pillar" or kind == "mountain_tier" or kind == "mtn_core"
            or kind == "mtn_summit" or kind == "boss_arena"
    end

    local function find_supporting_volume_at(px, pz, targetY, inset, allowedKinds)
        local bestIdx, bestY, bestDiff = nil, nil, 999999
        for i, v in ipairs(solidVolumes) do
            local kindOk = allowedKinds and allowedKinds[v.kind] or is_walkable_kind(v.kind)
            if (not v.isDynamic) and kindOk and point_in_vol_xz(px, pz, v, -(inset or 55)) then
                local sy = get_volume_surface_y(v, px, pz)
                if targetY ~= nil then
                    local diff = math.abs(sy - targetY)
                    if diff <= 165 and diff < bestDiff then
                        bestDiff, bestIdx, bestY = diff, i, sy
                    end
                else
                    if bestY == nil or sy > bestY then bestIdx, bestY = i, sy end
                end
            end
        end
        return bestIdx, bestY
    end

    local function has_floor_support(px, py, pz, inset)
        local idx, sy = find_supporting_volume_at(px, pz, py, inset, nil)
        return idx ~= nil, sy, idx
    end

    local BOX_KINDS = { block = true, octa = true, terrain = true, mountain_tier = true, mtn_core = true, mtn_summit = true }
    local function has_flat_box_support(px, py, pz, inset, forbidWater, relaxedRampDist)
        local idx, centerY = find_supporting_volume_at(px, pz, py, inset or 120, BOX_KINDS)
        if not idx or not centerY then return false, nil, nil end
        if forbidWater ~= false and is_underwater(centerY, 45) then return false, nil, nil end

        local foot = 105
        for _, c in ipairs({ { px + foot, pz }, { px - foot, pz }, { px, pz + foot }, { px, pz - foot } }) do
            local cIdx, cY = find_supporting_volume_at(c[1], c[2], centerY, 45, BOX_KINDS)
            if not cIdx or not cY or math.abs(cY - centerY) > 28 then return false, nil, nil end
        end

        local rampPad = relaxedRampDist or 180
        for _, v in ipairs(solidVolumes) do
            if v.kind == "ramp" or v.kind == "mtn_road" or v.kind == "mtn_helix" or v.kind == "mtn_wf_gorge"
               or v.kind == "mtn_seg" or v.kind == "edge_slope" or v.kind == "edge_corner"
               or v.kind == "hill" or v.kind == "cliff" or v.kind == "cannon_pit" or v.isDynamic then
                if v.maxY > (centerY - 60) and v.minY < (centerY + 340) then
                    if point_in_vol_xz(px, pz, v, rampPad) then return false, nil, nil end
                end
            end
        end
        return true, centerY, idx
    end

    local function is_cylinder_clear(px, py, pz, radius, height, floorY)
        local checkMinY, checkMaxY = py + 14, py + height
        for _, v in ipairs(solidVolumes) do
            if v.kind ~= "mtn_helix" and v.kind ~= "mtn_wf_gorge" and v.kind ~= "mtn_seg"
               and v.kind ~= "edge_slope" and v.kind ~= "edge_corner" and v.kind ~= "mountain_cave" then
                local surfY = is_walkable_kind(v.kind) and get_volume_surface_y(v, px, pz) or v.maxY
                local isSupportingFloor = (floorY ~= nil) and (not v.isDynamic)
                    and is_walkable_kind(v.kind) and (math.abs(surfY - floorY) <= 38)
                if not isSupportingFloor and v.maxY > checkMinY and v.minY < checkMaxY then
                    if point_in_vol_xz(px, pz, v, radius) then return false end
                end
            end
        end
        return true
    end

    local function is_sweep_clear(cx, cz, sweepRad, minY, maxY)
        for _, v in ipairs(solidVolumes) do
            if v.maxY > minY and v.minY < maxY and point_in_vol_xz(cx, cz, v, sweepRad) then
                return false
            end
        end
        return true
    end

    local function is_roof_volume(selfIdx, v)
        if v.kind ~= "block" or (v.maxY - v.minY) > 210 then return false end
        for j, other in ipairs(solidVolumes) do
            if j ~= selfIdx and (not other.isDynamic) and (other.kind == "block" or other.kind == "octa") then
                local gapY = v.minY - other.maxY
                if gapY >= 260 and gapY <= 1050 and point_in_vol_xz(v.x, v.z, other, 120) then
                    return true
                end
            end
        end
        return false
    end

    local function is_far_from_list(px, py, pz, list, minHorizDist, maxVertDiff)
        local vDiff = maxVertDiff or 320
        for _, it in ipairs(list) do
            if math.abs(py - it.y) < vDiff and dist2d(px, pz, it.x, it.z) < minHorizDist then
                return false
            end
        end
        return true
    end

    local function is_far_from_stars(px, py, pz, minHorizDist, maxVertDiff)
        return is_far_from_list(px, py, pz, M.starSpots, minHorizDist, maxVertDiff)
    end

    local function resolve_surf_mat(explicitSurf, explicitMat, isRamp)
        local s = explicitSurf
        if s == nil then s = baseSurface
        elseif isRamp and baseSurface == Objects.SURF_ICE then s = Objects.SURF_ICE end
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
        sizeClass       = "estandar",
        macroHints      = macroHints,
        hasSeedMastery  = hasSeedMastery,
        bossArenaPlaced = false,
    }

    function ctx.is_space_clear(cx, cy, cz, rad, minYOff, maxYOff)
        local cMinY = cy + (minYOff or -300)
        local cMaxY = cy + (maxYOff or  300)
        for _, pb in ipairs(protectedBoxes) do
            if pb.maxY > cMinY and pb.minY < cMaxY then
                local sumR = (rad or 0) + pb.r
                local dx, dz = cx - pb.x, cz - pb.z
                if (dx * dx + dz * dz) < (sumR * sumR) then
                    return false
                end
            end
        end
        return is_sweep_clear(cx, cz, rad, cMinY, cMaxY)
    end

    function ctx.spawn_block(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1; track_y(y)
        local hx, hz = 250 * sx, 250 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("block", x, z, hx, hz, y - 100 * sy, y, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfBlock, Objects.E_MODEL_INF_BLOCK, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "block", sCode, mCode, hx, hz, "block")
        end)
    end

    function ctx.spawn_octa(x, y, z, sRad, sy, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1; track_y(y)
        local r = 260 * sRad
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("octa", x, z, r, r, y - 120 * sy, y, wrap_s16(yaw), true, false, { baseY = y, sx = sRad, sy = sy, sz = sRad })
        return spawn_non_sync_object(Objects.id_bhvInfOcta, Objects.E_MODEL_INF_OCTA, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sRad, sy, sRad)
            Objects.configure_surface_obj(o, "octa", sCode, mCode, r, r, "octa")
        end)
    end

    function ctx.spawn_hill(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1; track_y(y)
        local hx, hz = 250 * sx, 250 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("hill", x, z, hx, hz, y - 200 * sy, y + 160 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfHill, Objects.E_MODEL_INF_HILL, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "hill", sCode, mCode, hx, hz, "hill")
        end)
    end

    function ctx.spawn_ramp(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1; track_y(y)
        local hx, hz = 250 * sx, 250 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, true)
        register_volume("ramp", x, z, hx, hz, y - 60 * sy, y + 250 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfRamp, Objects.E_MODEL_INF_RAMP, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "ramp", sCode, mCode, hx, hz, "ramp")
        end)
    end

    function ctx.spawn_wall(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1; track_y(y)
        local hx, hz = 250 * sx, 50 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("wall", x, z, hx, hz, y, y + 500 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfWall, Objects.E_MODEL_INF_WALL, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "wall", sCode, mCode, hx, hz, "wall")
        end)
    end

    function ctx.spawn_terrain(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1; track_y(y - 30 * sy)
        local hx, hz = 1000 * sx, 1000 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("terrain", x, z, hx, hz, y - 680, y + 110 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfTerrain, Objects.E_MODEL_INF_TERRAIN, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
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
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "cliff", sCode, mCode, hx, hz, "cliff")
        end)
    end

    function ctx.spawn_bridge(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1; track_y(y)
        local hx, hz = 200 * sx, 500 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("bridge", x, z, hx, hz, y - 60 * sy, y + 28 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfBridge, Objects.E_MODEL_INF_BRIDGE, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "bridge", sCode, mCode, hx, hz, "bridge")
        end)
    end

    function ctx.spawn_pillar(x, y, z, sRad, sy, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        platCount = platCount + 1; track_y(y)
        local r, topY = 155 * sRad, y + 600 * sy
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("pillar", x, z, r, r, y, topY, wrap_s16(yaw), true, false, { baseY = topY, sx = sRad, sy = sy, sz = sRad })
        return spawn_non_sync_object(Objects.id_bhvInfPillar, Objects.E_MODEL_INF_PILLAR, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sRad, sy, sRad)
            Objects.configure_surface_obj(o, "pillar", sCode, mCode, r, r, "pillar")
        end)
    end

    -- 4 Actores C nuevos de Fase 3.6
    function ctx.spawn_cannon_pit(x, y, z, yaw, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_CANNON_PIT or Objects.E_MODEL_INF_CANNON_PIT == E_MODEL_NONE then return nil end
        platCount = platCount + 1; track_y(y)
        register_volume("cannon_pit", x, z, 520, 520, y, y + 175, wrap_s16(yaw), false, false, { baseY = y })
        return spawn_non_sync_object(Objects.id_bhvInfCannonPit, Objects.E_MODEL_INF_CANNON_PIT, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            Objects.configure_surface_obj(o, "cannon_pit", Objects.SURF_DEFAULT, mat or 0, 520, 520, "cannon_pit")
        end)
    end

    function ctx.spawn_boss_arena_obj(x, y, z, scaleXZ, sy, yaw, variant)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_BOSS_ARENA or Objects.E_MODEL_INF_BOSS_ARENA == E_MODEL_NONE then return nil end
        platCount = platCount + 1; track_y(y)
        local sXZ = scaleXZ or 1.0
        local sY  = sy or 1.0
        local vCode = variant or Objects.ARENA_STONE
        local r = 1350 * sXZ
        register_volume("boss_arena", x, z, r, r, y - 520 * sY, y, wrap_s16(yaw), true, false, { baseY = y, sx = sXZ, sy = sY, sz = sXZ })
        return spawn_non_sync_object(Objects.id_bhvInfBossArena, Objects.E_MODEL_INF_BOSS_ARENA, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sXZ, sY, sXZ)
            Objects.configure_surface_obj(o, "boss_arena", vCode, vCode, (vCode == Objects.ARENA_STONE) and r or (2040 * sXZ), (vCode == Objects.ARENA_STONE) and r or (2040 * sXZ), "boss_arena")
        end)
    end

    function ctx.spawn_mountain_tier(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_MOUNTAIN_TIER or Objects.E_MODEL_INF_MOUNTAIN_TIER == E_MODEL_NONE then return nil end
        platCount = platCount + 1; track_y(y - 220 * sy)
        local topY = y + 900 * sy
        local topR = 1050 * sx
        local sCode = (surf == Objects.SURF_ICE or baseSurface == Objects.SURF_ICE) and Objects.SURF_ICE or Objects.SURF_DEFAULT
        local mCode = mat or ((baseMat == Objects.MAT_ICE and 2) or (baseMat == Objects.MAT_SAND and 3) or (baseMat == Objects.MAT_STONE and 1) or 0)
        register_volume("mountain_tier", x, z, topR, topR, y - 220 * sy, topY, wrap_s16(yaw), true, false, { baseY = topY, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfMountainTier, Objects.E_MODEL_INF_MOUNTAIN_TIER, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "mountain_tier", sCode, mCode, 1720 * sx, 1720 * sz, "mountain_tier")
        end)
    end

    function ctx.spawn_mountain_cave(x, y, z, sx, sy, sz, yaw, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_MOUNTAIN_CAVE or Objects.E_MODEL_INF_MOUNTAIN_CAVE == E_MODEL_NONE then return nil end
        platCount = platCount + 1; track_y(y)
        local hx, hz = 620 * sx, 580 * sz
        register_volume("mountain_cave", x, z, hx, hz, y - 120 * sy, y + 640 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfMountainCave, Objects.E_MODEL_INF_MOUNTAIN_CAVE, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "mountain_cave", Objects.SURF_DEFAULT, (mat ~= nil) and mat or baseMat, hx, hz, "mountain_cave")
        end)
    end

    function ctx.set_spawn_pos(x, y, z, yaw)
        M.spawnPos = { x = x, y = y, z = z, yaw = wrap_s16(yaw or 0) }
    end

    function ctx.queue_aux_cannon(x, y, z, yaw)
        table.insert(auxCannons, { x = x, y = y, z = z, yaw = wrap_s16(yaw or 0) })
    end

    function ctx.spawn_mtn_core(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_MTN_CORE or Objects.E_MODEL_INF_MTN_CORE == E_MODEL_NONE then return nil end
        platCount = platCount + 1; track_y(y - 1000 * sy)
        local r = 1040 * sx
        local sCode = (surf == Objects.SURF_ICE or baseSurface == Objects.SURF_ICE) and Objects.SURF_ICE or Objects.SURF_DEFAULT
        local mCode = (mat ~= nil) and mat or baseMat
        register_volume("mtn_core", x, z, r, r, y - 1000 * sy, y, wrap_s16(yaw), true, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfMtnCore, Objects.E_MODEL_INF_MTN_CORE, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "mtn_core", sCode, mCode, 1140 * sx, 1140 * sz, "mtn_core")
        end)
    end

    function ctx.spawn_mtn_road(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_MTN_ROAD or Objects.E_MODEL_INF_MTN_ROAD == E_MODEL_NONE then return nil end
        platCount = platCount + 1; track_y(y)
        local hx, hz = 250 * sx, 500 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, true)
        if mat == nil and baseMat == Objects.MAT_GRASS then mCode = 0 end
        register_volume("mtn_road", x, z, hx, hz, y - 750 * sy, y + 250 * sy, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfMtnRoad, Objects.E_MODEL_INF_MTN_ROAD, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "mtn_road", sCode, mCode, hx, hz, "mtn_road")
        end)
    end

    function ctx.reserve_protected_box(x, y, z, r, h)
        table.insert(protectedBoxes, {
            x = x, z = z, r = r or 480,
            minY = y or -100,
            maxY = (y or 0) + (h or 460),
        })
    end

    -- Prioridad moderada para cuevas (9) y ligeramente mayor (10) para santuarios inaccesibles por teleporte
    function ctx.register_cave_star_spot(x, y, z, label)
        local isWarpSanctuary = label and tostring(label):find("Portal", 1, true) ~= nil
        local prio = isWarpSanctuary and 10 or 9
        ctx.register_poi(x, y, z, label or "Gruta de la Montana", prio)
    end

    function ctx.spawn_mtn_helix(x, y, z, sx, sy, sz, yaw, surf, mat, isTop)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_MTN_HELIX or Objects.E_MODEL_INF_MTN_HELIX == E_MODEL_NONE then return nil end
        platCount = platCount + 1; track_y(y - 1750 * sy)
        local r = 2150 * sx
        local sCode, mCode = resolve_surf_mat(surf, mat, true)
        local animCode = mCode
        local topH = 860 * sy
        if isTop then
            sCode    = Objects.SURF_TOP
            animCode = math.max(0, math.min(4, mCode or 0)) + 5
            topH     = 600 * sy
        end
        register_volume("mtn_helix", x, z, r, r, y - 1750 * sy, y + topH, wrap_s16(yaw), true, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        table.insert(mountainZones, { x = x, z = z, r = 2380 * sx })
        return spawn_non_sync_object(Objects.id_bhvInfMtnHelix, Objects.E_MODEL_INF_MTN_HELIX, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "mtn_helix", sCode, animCode, 2350 * sx, 2350 * sz, "mtn_helix")
        end)
    end

    function ctx.spawn_mtn_wf_gorge(x, y, z, sx, sy, sz, yaw, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_MTN_WF_GORGE or Objects.E_MODEL_INF_MTN_WF_GORGE == E_MODEL_NONE then return nil end
        platCount = platCount + 1; track_y(y - 1600 * sy)
        local r = 2150 * sx
        local mCode = (mat ~= nil) and mat or baseMat
        register_volume("mtn_wf_gorge", x, z, r, r, y - 1600 * sy, y + 1460 * sy, wrap_s16(yaw), true, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        table.insert(mountainZones, { x = x, z = z, r = 2380 * sx })
        return spawn_non_sync_object(Objects.id_bhvInfMtnWfGorge, Objects.E_MODEL_INF_MTN_WF_GORGE, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "mtn_wf_gorge", Objects.SURF_DEFAULT, mCode, 2300 * sx, 2300 * sz, "mtn_wf_gorge")
        end)
    end

    function ctx.spawn_mtn_summit(x, y, z, sx, sy, sz, yaw, colCode, animState)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_MTN_SUMMIT or Objects.E_MODEL_INF_MTN_SUMMIT == E_MODEL_NONE then return nil end
        platCount = platCount + 1; track_y(y - 1250 * sy)
        local cCode = colCode or Objects.SUMMIT_FLAT
        local r     = (cCode == Objects.SUMMIT_CRATER) and (1540 * sx) or (1480 * sx)
        local vKind = (cCode == Objects.SUMMIT_FLAT) and "mtn_summit" or "mtn_summit_special"
        register_volume(vKind, x, z, r, r, y - 1250 * sy, y, wrap_s16(yaw), true, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        table.insert(mountainZones, { x = x, z = z, r = r + 260 })
        return spawn_non_sync_object(Objects.id_bhvInfMtnSummit, Objects.E_MODEL_INF_MTN_SUMMIT, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "mtn_summit", cCode, animState or 0, r + 150, r + 150, "mtn_summit")
        end)
    end

    function ctx.spawn_mtn_seg(x, y, z, sx, sy, sz, yaw, surf, mat, isTop)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_MTN_SEG or Objects.E_MODEL_INF_MTN_SEG == E_MODEL_NONE then return nil end
        platCount = platCount + 1; track_y(y - 1650 * sy)
        local hx, hz = 760 * sx, 500 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, true)
        local animCode = mCode
        local topH = 1160 * sy
        if isTop then
            sCode    = Objects.SURF_TOP
            animCode = math.max(0, math.min(4, mCode or 0)) + 5
            topH     = 300 * sy
        end
        register_volume("mtn_seg", x, z, hx, hz, y - 1650 * sy, y + topH, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        table.insert(mountainZones, { x = x, z = z, r = math.max(hx, hz) + 220 })
        return spawn_non_sync_object(Objects.id_bhvInfMtnSeg, Objects.E_MODEL_INF_MTN_SEG, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "mtn_seg", sCode, animCode, hx + 140, hz + 140, "mtn_seg")
        end)
    end

    function ctx.spawn_edge_slope(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_EDGE_SLOPE or Objects.E_MODEL_INF_EDGE_SLOPE == E_MODEL_NONE then return nil end
        platCount = platCount + 1
        local hx, hz = 1000 * sx, 380 * sz
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("edge_slope", x, z, hx, hz, y - 900 * sy, y, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfEdgeSlope, Objects.E_MODEL_INF_EDGE_SLOPE, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "edge_slope", sCode, mCode, hx, hz, "edge_slope")
        end)
    end

    function ctx.spawn_edge_corner(x, y, z, sx, sy, sz, yaw, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_EDGE_CORNER or Objects.E_MODEL_INF_EDGE_CORNER == E_MODEL_NONE then return nil end
        platCount = platCount + 1
        local sCode = (surf == Objects.SURF_ICE or baseSurface == Objects.SURF_ICE) and Objects.SURF_ICE or Objects.SURF_DEFAULT
        local mCode = (mat ~= nil) and mat or baseMat
        register_volume("edge_corner", x, z, 380 * sx, 380 * sz, y - 900 * sy, y, wrap_s16(yaw), false, false, { baseY = y, sx = sx, sy = sy, sz = sz })
        return spawn_non_sync_object(Objects.id_bhvInfEdgeCorner, Objects.E_MODEL_INF_EDGE_CORNER, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.configure_surface_obj(o, "edge_corner", sCode, mCode, 420 * sx, 420 * sz, "edge_corner")
        end)
    end

    function ctx.spawn_waterfall(x, y, z, sx, sy, yaw)
        if not can_spawn_local() then return nil end
        if not Objects.E_MODEL_INF_WATERFALL or Objects.E_MODEL_INF_WATERFALL == E_MODEL_NONE then return nil end
        return spawn_non_sync_object(Objects.id_bhvInfWaterfall, Objects.E_MODEL_INF_WATERFALL, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw or 0); o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx or 1.0, sy or 1.0, 1.0)
            Objects.track_local_obj(o, "waterfall")
        end)
    end

    function ctx.spawn_void_floor(x, y, z, sx, sz, yaw)
        if not can_spawn_local() then return nil end
        local vy = (y or -1850) - 250
        return spawn_non_sync_object(Objects.id_bhvInfWater, Objects.E_MODEL_INF_BLOCK, x, vy, z, function(o)
            o.oHomeY = vy; o.oFaceAngleYaw = wrap_s16(yaw or 0); o.oMoveAngleYaw = o.oFaceAngleYaw
            o.oAnimState = Objects.MAT_VOID
            obj_scale_xyz(o, sx or 13.5, 1.0, sz or 13.5)
            Objects.track_local_obj(o, "void")
        end)
    end

    function ctx.spawn_spinner(x, y, z, sx, sz, baseYaw, angVel, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        local hx, hz = 150 * sx, 450 * sz
        local sweepRad = math.sqrt(hx * hx + hz * hz)
        if not is_sweep_clear(x, z, sweepRad + 85, y - 95, y + 200) then return nil end
        platCount = platCount + 1
        local bYaw = wrap_s16(baseYaw)
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("spin", x, z, sweepRad + 40, sweepRad + 40, y - 80, y + 40, 0, true, true)
        track_y(y)
        return spawn_non_sync_object(Objects.id_bhvInfSpin, Objects.E_MODEL_INF_SPIN, x, y, z, function(o)
            o.oHomeX = bYaw; o.oHomeY = angVel
            o.oFaceAngleYaw = bYaw; o.oMoveAngleYaw = bYaw
            obj_scale_xyz(o, sx, 1.0, sz)
            Objects.configure_surface_obj(o, "spin", sCode, mCode, sweepRad, sweepRad, "spin")
        end)
    end

    function ctx.spawn_mover(x, y, z, sx, sz, dirX, dirY, dirZ, amp, speed, phase, surf, mat)
        if platCount >= MAX_PLATFORMS or not can_spawn_local() then return nil end
        local hx, hz = 250 * sx, 250 * sz
        local envRad = math.sqrt(hx * hx + hz * hz) + math.sqrt(dirX * dirX + dirZ * dirZ) * amp
        platCount = platCount + 1
        Objects.platformIdSeq = Objects.platformIdSeq + 1
        local pid = Objects.platformIdSeq
        Objects.platformData[pid] = {
            kind = "mover", round = curRound,
            dirX = dirX, dirY = dirY, dirZ = dirZ, amp = amp, speed = speed, phase = phase,
        }
        local sCode, mCode = resolve_surf_mat(surf, mat, false)
        register_volume("mover", x, z, envRad, envRad, y - math.abs(dirY * amp) - 110, y + math.abs(dirY * amp) + 80, 0, true, true)
        track_y(y - math.abs(dirY * amp))
        return spawn_non_sync_object(Objects.id_bhvInfMover, Objects.E_MODEL_INF_BLOCK, x, y, z, function(o)
            o.oBehParams = pid; o.oHomeX = x; o.oHomeY = y; o.oHomeZ = z
            obj_scale_xyz(o, sx, 1.1, sz)
            Objects.configure_surface_obj(o, "block", sCode, mCode, envRad, envRad, "mover")
        end)
    end

    function ctx.add_main_coin_line(x1, y1, z1, x2, y2, z2, count, arcHeight)
        table.insert(mainCoinLines, { x1 = x1, y1 = y1, z1 = z1, x2 = x2, y2 = y2, z2 = z2, count = count or 3, arcHeight = arcHeight or 45 })
    end

    function ctx.add_detour_spot(x, y, z, radius, allowTenBox)
        table.insert(detourSpots, { x = x, y = y, z = z, radius = radius or 240, allowTenBox = allowTenBox ~= false })
    end

    function ctx.queue_enemy(x, y, z, size, kind)
        table.insert(M.pendingEnemySpots, { x = x, y = y, z = z, size = size, kind = kind })
    end

    function ctx.queue_prop(x, y, z, kind, yaw)
        table.insert(M.pendingPropSpots, { x = x, y = y, z = z, kind = kind, yaw = yaw or 0 })
    end

    function ctx.queue_aux_cap_box(x, y, z, capType)
        table.insert(auxCapBoxes, { x = x, y = y, z = z, capType = capType })
    end

    function ctx.register_poi(x, y, z, label, priority)
        if not Setpieces.in_arena_bounds(x, z, 250) then return end
        table.insert(poiCandidates, { x = x, y = y, z = z, label = label or "Punto de Interes", priority = priority or 5, used = false })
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

    function ctx.register_boss_arena(x, y, z, radius, yaw, label, extra)
        if not bossArena then
            bossArena = {
                x = x, y = y, z = z, radius = radius or 1250, yaw = yaw or 0,
                label    = label or "Bastion del Soberano",
                style    = extra and extra.style or "coliseum_moat",
                hasMoat  = extra and extra.hasMoat or false,
                moatMode = extra and extra.moatMode or "none",
            }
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

    function ctx.register_lagoon_basin(x, wY, z, floorY)
        table.insert(lagoonBasins, { x = x, waterY = wY, z = z, floorY = floorY })
    end

    function ctx.register_link_anchor(x, y, z, yaw, style, label)
        if Setpieces.in_arena_bounds(x, z, 420) then
            table.insert(linkAnchors, { x = x, y = y, z = z, yaw = wrap_s16(yaw or 0), style = style or "cave_tunnel", label = label or "Pasaje Enlazado" })
        end
    end

    function ctx.register_linked_portal_obj(x, y, z, yaw, targetSeed, label)
        if not can_spawn_local() or not targetSeed then return nil end
        linkedPortSeq = linkedPortSeq + 1
        local pid = linkedPortSeq
        Objects.portalData[pid] = {
            kind          = Objects.PORTAL_LINKED_SEED,
            label         = string.format("[B] Cruzar hacia Semilla #%d (%s)", targetSeed, tostring(label or "Pasaje")),
            requireButton = false,
            param         = targetSeed,
        }
        return spawn_non_sync_object(Objects.id_bhvInfPortal, E_MODEL_BLUE_FLAME or E_MODEL_SPARKLES, x, y, z, function(o)
            o.oBehParams    = pid
            o.oFaceAngleYaw = wrap_s16(yaw or 0)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale(o, 1.55)
            Objects.track_local_obj(o, "portal")
        end)
    end

    -- 2) Ejecutar algoritmo de topologia (4 tamanos dinamicos + macroHints)
    local topoFn = Topos.REGISTRY[topoId] or Topos.REGISTRY.terreno
    topoFn(ctx, geoRng)
    M.currentSizeClass = ctx.sizeClass or "estandar"
    M.stats.sizeClass  = M.currentSizeClass

    -- Coordenadas reales del spawn (periferico en planicies, cumbre en CCM, plaza base en TTM)
    local spX = (M.spawnPos and M.spawnPos.x) or 0
    local spY = (M.spawnPos and M.spawnPos.y) or 0
    local spZ = (M.spawnPos and M.spawnPos.z) or 0

    -- 3) Clasificar superficies transitables (estandar, no convencionales y caminos/rampas)
    local walkableIndices, challengeIndices, rampIndices = {}, {}, {}
    for i = 2, #solidVolumes do
        local v = solidVolumes[i]
        if (not v.isDynamic) and (v.kind == "ramp" or v.kind == "mtn_road") then
            table.insert(rampIndices, i)
        elseif (not v.isDynamic) and is_walkable_kind(v.kind) and (not is_roof_volume(i, v)) then
            if v.kind == "pillar" or v.kind == "bridge" then
                table.insert(challengeIndices, i)
                table.insert(walkableIndices, i)
            elseif v.hx >= 260 and v.hz >= 260 then
                table.insert(walkableIndices, i)
                if v.kind == "octa" or v.kind == "mountain_tier" or v.kind == "mtn_core" or v.maxY >= 240 then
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
    -- 4) ESTRELLAS (3..15), ARQUETIPOS VANILLA, SEMILLAS ENLAZADAS Y NPCS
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

    if bossArena then
        mark_special_spot(bossArena.x, bossArena.y, bossArena.z, (bossArena.radius or 1250) + 120)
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
                if has_floor_support(wx, sy, wz, 70) and is_cylinder_clear(wx, sy, wz, 65, 210, sy) then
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
            local d = dist2d(spX, spZ, v.x, v.z)
            if d > bestD then bestD = d; bestV = v end
        end
        local sy = get_volume_surface_y(bestV, bestV.x, bestV.z)
        table.insert(M.starSpots, { id = 1, x = bestV.x, y = sy + 205, z = bestV.z, label = "Cima del Nivel" })
        M.starLabels[1] = "Cima del Nivel"
        mark_special_spot(bestV.x, sy + 205, bestV.z, 420)
    end

    -- 4b) Monedas Rojas (8) y Secretos (5)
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
        if #redCoinSpots < 8 then redCoinSpots = {}; wantRedCoins = false end
    end
    if wantSecrets then
        secretSpots = populate_curated_specials(5, secretHints, M.starSpots, redCoinSpots, 120, 480, 280, true)
        if #secretSpots < 5 then secretSpots = {}; wantSecrets = false end
    end

    local nextSpecialId = M.targetStarCount
    M.coinStarId = nextSpecialId
    M.starLabels[M.coinStarId] = "100 Monedas"
    nextSpecialId = nextSpecialId - 1

    if wantRedCoins then
        M.redCoinStarId = nextSpecialId; M.redCoinTotal = 8
        M.starLabels[M.redCoinStarId] = "8 Monedas Rojas"
        nextSpecialId = nextSpecialId - 1
    end
    if wantSecrets then
        M.secretStarId = nextSpecialId; M.secretTotal = 5
        M.starLabels[M.secretStarId] = "5 Secretos"
        nextSpecialId = nextSpecialId - 1
    end

    -- 4c) Asignar IDs a los arquetipos planificados
    local reservedSlots   = {}
    local assignedArchIds = {}
    for _, kind in ipairs(plannedArch) do
        if nextSpecialId <= 1 then break end
        local sid = nextSpecialId
        nextSpecialId = nextSpecialId - 1
        assignedArchIds[sid] = kind
        if kind == "cap"       then reservedSlots.capStarId    = sid; M.capStarId    = sid
        elseif kind == "cannon" then reservedSlots.cannonStarId = sid; M.cannonStarId = sid
        elseif kind == "timed"  then reservedSlots.timedStarId  = sid; M.timedStarId  = sid
        elseif kind == "boss"   then reservedSlots.bossStarId   = sid; M.bossStarId   = sid
        elseif kind == "npc"    then M.starNpcStarId = sid end
    end

    local unassignedPhysIds = {}
    for id = 2, nextSpecialId do table.insert(unassignedPhysIds, id) end

    -- Helpers espaciales compartidos para archetypes.lua y npcs.lua
    local function alloc_coin_id()
        coinIdSeq = coinIdSeq + 1
        return coinIdSeq
    end

    local function spawn_coin_direct(x, y, z, isBlue, allowEmergencySlot)
        if (not allowEmergencySlot) and (not can_spawn_local()) then return false end
        if allowEmergencySlot and (#Objects.trackedLocalObjs >= (MAX_LOCAL_OBJECTS + 14)) then return false end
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
            o.oBehParams = starId; o.oHomeX = x; o.oHomeY = y; o.oHomeZ = z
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
                    if Setpieces.in_arena_bounds(wx, wz, 340) and dist2d(spX, spZ, wx, wz) >= reqMinDist then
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
        can_spawn_local     = can_spawn_local,
        alloc_coin_id       = alloc_coin_id,
        has_floor_support   = has_floor_support,
        spawn_physical_star = spawn_physical_star,
        spawn_coin_direct   = spawn_coin_direct,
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
        return pick_flat_spot_internal(160, true, 850, minRadius or 420, objRng)
    end
    function helpers.get_boss_arena() return bossArena end

    function helpers.pick_wing_launch()
        if #wingLaunches == 0 then return nil end
        table.sort(wingLaunches, function(a, b) return a.y > b.y end)
        local chosen = wingLaunches[1]
        mark_special_spot(chosen.x, chosen.y, chosen.z, 260)
        return chosen
    end

    function helpers.pick_wing_target(kind, fromX, fromZ, minDist)
        local reqD = minDist or 1800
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
        local best = nil
        for _, vIdx in ipairs(walkableIndices) do
            local v = solidVolumes[vIdx]
            if BOX_KINDS[v.kind] and v.hx >= 320 and v.hz >= 320 then
                local sy = get_volume_surface_y(v, v.x, v.z)
                if sy < (wY - 260) and dist2d(spX, spZ, v.x, v.z) >= 750
                   and is_cylinder_clear(v.x, sy, v.z, 110, 220, sy)
                   and is_far_from_stars(v.x, sy + 135, v.z, 360, 280)
                   and is_far_from_specials(v.x, sy, v.z, 40) then
                    if (not best) or sy < best.y then
                        best = { x = v.x, y = sy, z = v.z, vIdx = vIdx }
                    end
                end
            end
        end
        if best then mark_special_spot(best.x, best.y, best.z, 340) end
        return best
    end

    function helpers.pick_spot_at_distance(sx, sy, sz, minDist, maxDist, maxDy)
        for _, vIdx in ipairs(walkableIndices) do
            local v = solidVolumes[vIdx]
            local wx, wy, wz = pick_sample_on_volume(v, 130, 0, false, objRng)
            if wx then
                local d = dist2d(sx, sz, wx, wz)
                if d >= minDist and d <= maxDist and math.abs(wy - sy) <= (maxDy or 480)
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

    function helpers.pick_cabin_spot(rng)
        if platCount > (MAX_PLATFORMS - 8) then return nil end
        return pick_flat_spot_internal(240, true, 1050, 460, rng)
    end

    -- 4d) Construir Arquetipos Vanilla de Fase 3.6
    local archMeta = {}
    if Archetypes then
        local placedArch, bCoins, meta = Archetypes.build_seed_archetypes(
            ctx, helpers, objRng, biome, baseMat, waterY, reservedSlots,
            function(sid) return M.has_current_star(levelSeed, sid) end,
            { forcedCap = plannedCap, forcedBoss = plannedBoss, hasMastery = hasSeedMastery }
        )
        local blueSwitchCoins = bCoins or 0
        archMeta         = meta or {}
        M.activeArchMeta = archMeta

        if blueSwitchCoins > 0 then
            M.stats.blueSwitchCoins = blueSwitchCoins
            M.stats.blueCoinValue   = M.stats.blueCoinValue + blueSwitchCoins
            M.stats.totalCoins      = M.stats.totalCoins + blueSwitchCoins
        end

        -- Cosechar animacion real de C para el stand-in del jefe si gObjectAnimations no la devolvio
        local pb = Archetypes.pendingBoss
        if pb and pb.standInObj and pb.standInObj.oAnimations == nil and Npcs and Npcs.request_anim_harvest then
            local donor = (pb.def.id == "big_bully" and id_bhvSmallBully)
                or (pb.def.id == "whomp_king" and id_bhvSmallWhomp)
                or (pb.def.id == "king_bobomb" and id_bhvKingBobomb)
            Npcs.request_anim_harvest(pb.standInObj, "boss_" .. tostring(pb.def.id), donor, pb.def.animIdx or 0)
        end

        -- Reenviar cajas de gorras auxiliares (ej. Altar Sellado en Montana) despues del reset de Archetypes
        for _, ab in ipairs(auxCapBoxes) do
            local okS, sy = has_floor_support(ab.x, ab.y, ab.z, 70)
            if okS and sy then
                Archetypes.queue_cap_box(ab.x, sy, ab.z, ab.capType)
            else
                local fb = helpers.pick_flat_spot(150, true, 900)
                if fb then Archetypes.queue_cap_box(fb.x, fb.y, fb.z, ab.capType) end
            end
        end

        for _, ac in ipairs(auxCannons) do
            local okS, sy = has_floor_support(ac.x, ac.y, ac.z, 90)
            local cy = (okS and sy) or ac.y
            Archetypes.place_recessed_cannon(ctx, ac.x, cy, ac.z, ac.yaw, baseMat, helpers, false)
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
            if kind ~= "npc" then table.insert(unassignedPhysIds, sid) end
        end
        M.capStarId, M.cannonStarId, M.timedStarId, M.bossStarId = nil, nil, nil, nil
    end

    -- 4d-bis) Semillas Enlazadas bidireccionales (Level_Seed define el par A<->B; Host_ID decide abierto/sellado)
    do
        local masks = { LINK_MASK_PRIMARY, LINK_MASK_SECONDARY }
        local anchorIdx = 1
        for slotIdx, mask in ipairs(masks) do
            local partner = compute_partner_seed(levelSeed, mask)
            local exists, sealed = evaluate_link_pair(levelSeed, partner, hostId, slotIdx)
            if exists and partner and can_spawn_local() then
                local anc = linkAnchors[anchorIdx]
                if anc then
                    anchorIdx = anchorIdx + 1
                else
                    local fb = pick_flat_spot_internal(200, true, 1250, 420, geoRng)
                    if fb then
                        local defaultStyle = (topoId == "islas" or topoId == "espiral" or topoId == "circuito") and "sky_gate" or "cave_tunnel"
                        anc = { x = fb.x, y = fb.y, z = fb.z, yaw = wrap_s16(atan2s(-fb.z, -fb.x)), style = defaultStyle, label = "Pasaje Enlazado" }
                    end
                end
                if anc then
                    mark_special_spot(anc.x, anc.y, anc.z, 460)
                    Setpieces.spawn_linked_seed_passage(ctx, anc.x, anc.y, anc.z, anc.yaw, anc.style, {
                        sealed = sealed, material = baseMat, targetSeed = partner, label = anc.label,
                    })
                    table.insert(M.activeLinkedSeeds, { seed = partner, sealed = sealed, style = anc.style, label = anc.label })
                    M.stats.linkedTotalCount = M.stats.linkedTotalCount + 1
                    if not sealed then M.stats.linkedOpenCount = M.stats.linkedOpenCount + 1 end
                end
            end
        end
    end

    -- 4e) Construir NPCs de la Periferia, MIPS / Ukiki reales y Casa Rustica por Host_ID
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
            hasLinkedSeed     = (M.stats.linkedOpenCount > 0),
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
                M.starLabels[M.starNpcStarId] = (nStats.chaseKind == "mips" and "Persecucion: MIPS")
                    or (nStats.chaseKind == "ukiki" and "Ladron de Estrellas: Ukiki")
                    or "Habitante de la Periferia"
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

    -- 4f) Llenar estrellas fisicas restantes con POIs
    for i = #poiCandidates, 2, -1 do
        local j = objRng:int(1, i)
        poiCandidates[i], poiCandidates[j] = poiCandidates[j], poiCandidates[i]
    end
    table.sort(poiCandidates, function(a, b) return (a.priority or 5) > (b.priority or 5) end)

    local physCursor = 1
    for _, poi in ipairs(poiCandidates) do
        if physCursor > #unassignedPhysIds then break end
        if poi.exactSpot then
            if is_far_from_stars(poi.x, poi.y, poi.z, MIN_STAR_STAR_DIST, 340) then
                local sid = unassignedPhysIds[physCursor]
                physCursor = physCursor + 1
                poi.used = true
                table.insert(M.starSpots, { id = sid, x = poi.x, y = poi.y, z = poi.z, label = poi.label })
                M.starLabels[sid] = poi.label
            end
        else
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
    end

    for _, poi in ipairs(poiCandidates) do
        if not poi.used then
            local _, realY = find_supporting_volume_at(poi.x, poi.z, poi.y - 205, 55, nil)
            if realY ~= nil then
                table.insert(detourSpots, { x = poi.x, y = realY, z = poi.z, radius = 240, allowTenBox = true })
            end
        end
    end

    -- 4g) Muestreo por punto mas lejano para completar cualquier estrella fisica restante
    local fallbackNames = {
        "Mirador Lejano", "Rincon Oculto", "Terraza Elevada", "Atalaya del Borde",
        "Reliquia del Sendero", "Pilar Olvidado", "Cruce del Horizonte", "Senda Secreta",
        "Balcon Remoto", "Cumbre Lateral", "Refugio Perdido", "Marca del Explorador",
    }
    for _, minDist in ipairs({ 620, 400, 260, 140 }) do
        while physCursor <= #unassignedPhysIds do
            local bestSpot, bestMinD = nil, -1
            for _, vIdx in ipairs(walkableIndices) do
                local v = solidVolumes[vIdx]
                if v.kind ~= "bridge" and v.kind ~= "boss_arena" then
                    local wx, wy, wz = pick_sample_on_volume(v, 140, 195, false, objRng)
                    if wx and dist2d(spX, spZ, wx, wz) >= 560
                       and is_far_from_list(wx, wy, wz, redCoinSpots, 180, 260)
                       and is_far_from_list(wx, wy, wz, secretSpots, 180, 260) then
                        local nearest = 999999
                        for _, st in ipairs(M.starSpots) do
                            local d = dist2d(wx, wz, st.x, st.z)
                            if math.abs(wy - st.y) > 280 then d = d + 350 end
                            if d < nearest then nearest = d end
                        end
                        if nearest >= minDist and nearest > bestMinD then
                            bestMinD = nearest; bestSpot = { x = wx, y = wy, z = wz }
                        end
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
        if not st.skipSpawn then physicalCount = physicalCount + 1 end
    end
    M.stats.targetStars      = M.targetStarCount
    M.stats.physicalStars    = physicalCount
    M.stats.platformsSpawned = platCount

    -- ============================================================
    -- 5) SPAWNEAR ESTRELLAS FISICAS, ROJAS, SECRETOS Y PORTAL DE SALIDA
    -- ============================================================
    for _, st in ipairs(M.starSpots) do
        if st.id == 1 then
            Objects.mainStarPos.x, Objects.mainStarPos.y, Objects.mainStarPos.z = st.x, st.y, st.z
        end
        if not st.skipSpawn then
            local model = M.has_current_star(levelSeed, st.id) and E_MODEL_TRANSPARENT_STAR or E_MODEL_STAR
            spawn_non_sync_object(Objects.id_bhvInfStar, model, st.x, st.y, st.z, function(o)
                o.oBehParams = st.id; o.oHomeX = st.x; o.oHomeY = st.y; o.oHomeZ = st.z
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
            o.oBehParams = idx; Objects.track_local_obj(o, "red_coin")
        end)
    end

    for idx, sc in ipairs(secretSpots) do
        M.stats.secrets = M.stats.secrets + 1
        spawn_non_sync_object(Objects.id_bhvInfSecret, E_MODEL_SPARKLES, sc.x, sc.y, sc.z, function(o)
            o.oBehParams = idx; o.oHomeX = sc.x; o.oHomeY = sc.y; o.oHomeZ = sc.z
            Objects.track_local_obj(o, "secret")
        end)
    end

    if Hub then Hub.spawn_seed_exit_portal(spX, spY, spZ) end

    -- ============================================================
    -- 6) ECONOMIA DE MONEDAS EN 4 CAPAS (CAPA 4 GARANTIZA >=120 MONEDAS)
    -- ============================================================
    local function is_coin_spot_free(x, y, z, minSep)
        local sep = minSep or 95
        if not is_far_from_stars(x, y, z, MIN_STAR_COIN_DIST, 240) then return false end
        if not is_far_from_list(x, y, z, secretSpots, 160, 200) then return false end
        for _, c in ipairs(placedCoins) do
            if math.abs(y - c.y) < 110 and dist2d(x, z, c.x, c.z) < sep then return false end
        end
        if not is_cylinder_clear(x, y - 30, z, 36, 70, nil) then return false end
        return true
    end

    local function spawn_coin(x, y, z, isMainPath, isBlue, minSep, volIdx, allowEmergency)
        if (not allowEmergency) and (not can_spawn_local()) then return false end
        if allowEmergency and (#Objects.trackedLocalObjs >= (MAX_LOCAL_OBJECTS + 14)) then return false end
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
            local tx, tz = cx + math.cos(ang) * radius, cz + math.sin(ang) * radius
            local ok, sy = has_floor_support(tx, cy, tz, 55)
            if ok and sy and spawn_coin(tx, sy + 75, tz, false, false, 115, volIdx) then
                placed = placed + 1
            end
        end
        return placed
    end

    local boxRampPad = (topoId == "circuito") and 85 or 180
    local function find_clear_spot(x, y, z, radius, height, needFloor, floorInset, avoidBoxes, minBoxSep, minStarDist, strictBoxFloor, forbidWater)
        local offsets = {
            { 0, 0 }, { 240, 0 }, { -240, 0 }, { 0, 240 }, { 0, -240 },
            { 220, 220 }, { -220, 220 }, { 220, -220 }, { -220, -220 },
            { 360, 0 }, { -360, 0 }, { 0, 360 }, { 0, -360 },
        }
        local boxSep = minBoxSep or 380
        for _, off in ipairs(offsets) do
            local tx, tz = x + off[1], z + off[2]
            local floorOk, realY = true, y
            if strictBoxFloor then floorOk, realY = has_flat_box_support(tx, y, tz, floorInset, forbidWater, boxRampPad)
            elseif needFloor then floorOk, realY = has_floor_support(tx, y, tz, floorInset) end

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
                                boxOk = false; break
                            end
                        end
                    end
                    if boxOk then return tx, realY, tz end
                end
            end
        end
        return nil
    end

    local function try_accept_box(bx, by, bz, wantTenCoins, volIdx)
        if #validBoxes >= MAX_BOXES then return false end
        local useTen = wantTenCoins and has_flat_box_support(bx, by, bz, 200, true, boxRampPad)
        local inset  = useTen and 155 or 110
        local cx, cy, cz = find_clear_spot(bx, by, bz, 115, 320, true, inset, validBoxes, 400, MIN_STAR_BOX_DIST, true, true)
        if not cx and useTen then
            useTen = false
            cx, cy, cz = find_clear_spot(bx, by, bz, 115, 320, true, 105, validBoxes, 400, MIN_STAR_BOX_DIST, true, true)
        end
        if not cx then return false end

        table.insert(validBoxes, { x = cx, y = cy, z = cz, tenCoins = useTen })
        local worth = useTen and 10 or 3
        if volIdx then volCoinBudget[volIdx] = (volCoinBudget[volIdx] or 0) + worth end
        M.stats.boxCoins   = M.stats.boxCoins + worth
        M.stats.totalCoins = M.stats.totalCoins + worth
        return true
    end

    -- CAPA 1: Monedas guia en ruta principal
    for _, line in ipairs(mainCoinLines) do spawn_coin_line(line, true) end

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
            local safeR = math.min(d.radius or 240, 290)
            if #Objects.trackedLocalObjs < 148 then
                spawn_grounded_ring(d.x, realY, d.z, safeR, 4, vIdx)
            end
            local bAng  = objRng:range(0, math.pi * 2.0)
            local bDist = math.min(safeR * 0.78, 220)
            local bx, bz = d.x + math.cos(bAng) * bDist, d.z + math.sin(bAng) * bDist
            local okB, bY = has_floor_support(bx, realY, bz, 65)
            if okB and bY then spawn_coin(bx, bY + 135, bz, false, true, 125, vIdx) end
            try_accept_box(d.x, realY, d.z, d.allowTenBox, vIdx)
        end
    end

    -- CAPA 3: Distribucion organica con preferencia por monedas azules (+5)
    if M.stats.totalCoins < targetCoins then
        table.sort(walkableIndices, function(a, b) return (volCoinBudget[a] or 0) < (volCoinBudget[b] or 0) end)
        for _, vIdx in ipairs(walkableIndices) do
            if M.stats.totalCoins >= targetCoins then break end
            local v = solidVolumes[vIdx]
            local used = volCoinBudget[vIdx] or 0
            if used <= (MAX_COINS_PER_VOLUME - 5) then
                if #validBoxes < MAX_BOXES and BOX_KINDS[v.kind] and v.hx >= 420 and v.hz >= 420 and used <= 6 and objRng:chance(0.48) then
                    local wx, wz = vol_world_point(v, objRng:range(-v.hx * 0.35, v.hx * 0.35), objRng:range(-v.hz * 0.35, v.hz * 0.35))
                    try_accept_box(wx, get_volume_surface_y(v, wx, wz), wz, true, vIdx)
                end
                if M.stats.totalCoins < targetCoins and can_spawn_local() and (volCoinBudget[vIdx] or 0) <= (MAX_COINS_PER_VOLUME - 5) then
                    for _ = 1, 4 do
                        local wx, wy, wz = pick_sample_on_volume(v, 130, objRng:chance(0.55) and 130 or 85, true, objRng)
                        if wx and spawn_coin(wx, wy, wz, false, true, 210, vIdx) then break end
                    end
                end
            end
        end
    end

    -- CAPA 4: GARANTE ANTI-INCOMPLETABLE (FIX SEMILLA 1647569362 Y CIRCUITO) -> >=125 MONEDAS SIEMPRE
    if M.stats.totalCoins < 125 then
        -- 4A) Monedas azules (+5) a lo largo de la linea central de rampas (especialmente pista de circuito)
        for _, rIdx in ipairs(rampIndices) do
            if M.stats.totalCoins >= 130 then break end
            local v = solidVolumes[rIdx]
            for _, frac in ipairs({ -0.35, 0.0, 0.35 }) do
                if M.stats.totalCoins >= 130 then break end
                local wx, wz = vol_world_point(v, 0, v.hz * frac)
                local sy = get_volume_surface_y(v, wx, wz)
                spawn_coin(wx, sy + 88, wz, false, true, 150, rIdx, true)
            end
        end
        -- 4B) Monedas azules adicionales en cualquier superficie caminable sin tope de volumen
        for pass = 1, 3 do
            if M.stats.totalCoins >= 130 then break end
            for _, vIdx in ipairs(walkableIndices) do
                if M.stats.totalCoins >= 130 then break end
                local v = solidVolumes[vIdx]
                local wx, wy, wz = pick_sample_on_volume(v, 95, 115 + (pass - 1) * 30, false, objRng)
                if wx then spawn_coin(wx, wy, wz, false, true, 130, vIdx, true) end
            end
        end
        -- 4C) Ultimo respaldo: cajas de 10 monedas en centros planos de bloques/octas
        if M.stats.totalCoins < 120 then
            for _, vIdx in ipairs(walkableIndices) do
                if M.stats.totalCoins >= 125 or #validBoxes >= MAX_BOXES then break end
                local v = solidVolumes[vIdx]
                if BOX_KINDS[v.kind] and v.hx >= 340 and v.hz >= 340 then
                    try_accept_box(v.x, get_volume_surface_y(v, v.x, v.z), v.z, true, vIdx)
                end
            end
        end
    end

    M.pendingBoxSpots = validBoxes

    -- 7) Validar enemigos y props vanilla (incluye arboles y enemigos sobre senderos de montana)
    local function is_in_mountain_zone(px, pz)
        for _, mz in ipairs(mountainZones) do
            if dist2d(px, pz, mz.x, mz.z) <= mz.r then return true end
        end
        return false
    end

    local function is_outside_boss_arena(px, pz)
        if not bossArena then return true end
        return dist2d(px, pz, bossArena.x, bossArena.z) >= ((bossArena.radius or 1250) + 140)
    end

    local validEnemies = {}
    for _, spot in ipairs(M.pendingEnemySpots) do
        local isAir = (spot.kind == "air")
        local ex, ey, ez = find_clear_spot(
            spot.x, spot.y, spot.z,
            isAir and 130 or 145, isAir and 180 or 220,
            not isAir, 135, nil, nil, MIN_STAR_ENEMY_DIST, false, not isAir
        )
        if ex then
            table.insert(validEnemies, { x = ex, y = ey, z = ez, size = spot.size, kind = spot.kind })
        elseif (not isAir) and is_in_mountain_zone(spot.x, spot.z)
           and (not is_underwater(spot.y, 35))
           and is_outside_boss_arena(spot.x, spot.z)
           and is_far_from_stars(spot.x, spot.y + 90, spot.z, MIN_STAR_ENEMY_DIST, 280) then
            table.insert(validEnemies, { x = spot.x, y = spot.y, z = spot.z, size = spot.size, kind = spot.kind })
        end
    end
    M.pendingEnemySpots = validEnemies

    local validProps = {}
    for _, p in ipairs(M.pendingPropSpots) do
        if #validProps >= MAX_PROPS then break end
        local isTree = (p.kind == "tree_bubbly" or p.kind == "tree_snow" or p.kind == "tree_palm")
        local okP, py = has_flat_box_support(p.x, p.y, p.z, 90, true)
        if okP and py and (not is_underwater(py, 45)) and is_far_from_stars(p.x, py + 80, p.z, 260, 260) then
            table.insert(validProps, { x = p.x, y = py, z = p.z, kind = p.kind, yaw = p.yaw or 0 })
        elseif isTree and (not is_underwater(p.y, 45)) and is_outside_boss_arena(p.x, p.z)
           and is_far_from_stars(p.x, p.y + 90, p.z, 260, 260) then
            table.insert(validProps, { x = p.x, y = p.y, z = p.z, kind = p.kind, yaw = p.yaw or 0 })
        end
    end
    M.pendingPropSpots = validProps

    -- 8) Aplicar agua fisica (COL_WATER_BOX) SOLO si el bioma lleva agua o si una laguna no inunda valles secos
    local finalWaterY = M.currentWaterLevel
    if finalWaterY == nil and #lagoonBasins > 0 then
        -- Comprobar cota minima de terreno seco fuera de la laguna para evitar inundaciones
        local minDryY = 99999
        for _, vIdx in ipairs(walkableIndices) do
            local v = solidVolumes[vIdx]
            local isLag = false
            for _, lb in ipairs(lagoonBasins) do
                if dist2d(v.x, v.z, lb.x, lb.z) < 1350 and v.maxY <= (lb.floorY + 60) then
                    isLag = true; break
                end
            end
            if not isLag and v.maxY < minDryY then minDryY = v.maxY end
        end
        local candY = lagoonBasins[1].waterY
        if candY < (minDryY - 45) then
            finalWaterY = candY
            M.currentWaterLevel = candY
        end
    end
    Objects.apply_water_level(finalWaterY, waterStyle)
    if Objects.set_base_water_level then
        Objects.set_base_water_level(finalWaterY)
    end

    M.killPlaneY = math.max(-6400, M.lowestPlatformY - 1450)
end

function M.build_sync_entities(levelSeed, hostId, enemiesEnabled)
    if not network_is_server() then return end
    if not gNetworkPlayers[0].currAreaSyncValid then return end
    if M.syncEntitiesBuilt then return end

    M.syncEntitiesBuilt = true
    local streams = PRNGMod.create_seed_streams(levelSeed, hostId)
    local objRng  = streams.obj_rng

    if Archetypes then Archetypes.spawn_sync_archetypes() end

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
            o.oFaceAngleYaw = yaw or 0; o.oMoveAngleYaw = yaw or 0
        end)
        return true
    end

    for _, p in ipairs(M.pendingPropSpots) do
        local k = p.kind
        if k == "tree_bubbly" and id_bhvTree and E_MODEL_BUBBLY_TREE then
            spawn_prop_safe(id_bhvTree, E_MODEL_BUBBLY_TREE, p.x, p.y, p.z, p.yaw)
        elseif k == "tree_snow" and id_bhvTree then
            local snowMdl = E_MODEL_SNOW_TREE or E_MODEL_SPIKY_TREE or E_MODEL_BUBBLY_TREE
            spawn_prop_safe(id_bhvTree, snowMdl, p.x, p.y, p.z, p.yaw)
        elseif k == "tree_palm" and id_bhvTree then
            local palmMdl = E_MODEL_PALM_TREE or E_MODEL_BUBBLY_TREE
            spawn_prop_safe(id_bhvTree, palmMdl, p.x, p.y, p.z, p.yaw)
        elseif k == "crate" then
            spawn_prop_safe(id_bhvBreakableBox, E_MODEL_BREAKABLE_BOX, p.x, p.y + 100, p.z, p.yaw)
        elseif k == "crate_small" or k == "sign" then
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
            o.oHomeX = x; o.oHomeY = y; o.oHomeZ = z
        end)
        return true
    end

    local enemyCount = 0
    for _, spot in ipairs(M.pendingEnemySpots) do
        if enemyCount >= MAX_ENEMIES then break end
        if objRng:chance(0.78) then
            local spawned = false
            if spot.kind == "air" then
                if objRng:chance(0.55) then spawned = spawn_enemy_safe(id_bhvFlyGuy, E_MODEL_FLYGUY, spot.x, spot.y + 70, spot.z)
                else spawned = spawn_enemy_safe(id_bhvCirclingAmp, E_MODEL_AMP, spot.x, spot.y + 40, spot.z) end
            else
                local eRoll = objRng:int(1, 100)
                if eRoll <= 38 then spawned = spawn_enemy_safe(id_bhvGoomba, E_MODEL_GOOMBA, spot.x, spot.y + 25, spot.z)
                elseif eRoll <= 68 then spawned = spawn_enemy_safe(id_bhvBobomb, E_MODEL_BLACK_BOBOMB, spot.x, spot.y + 25, spot.z)
                elseif eRoll <= 86 then spawned = spawn_enemy_safe(id_bhvFlame, E_MODEL_RED_FLAME, spot.x, spot.y + 25, spot.z)
                elseif spot.size >= 1.35 then spawned = spawn_enemy_safe(id_bhvChuckya, E_MODEL_CHUCKYA, spot.x, spot.y + 25, spot.z)
                else spawned = spawn_enemy_safe(id_bhvGoomba, E_MODEL_GOOMBA, spot.x, spot.y + 25, spot.z) end
            end
            if spawned then enemyCount = enemyCount + 1 end
        end
    end
end

return M
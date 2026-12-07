-- world/stars_objects.lua
-- Orquestador de generacion de nivel con separacion estricta de streams:
-- geo_rng -> topologia, escala y cantidad base de estrellas (3..15)
-- obj_rng -> POIs, arquetipos (8 Monedas Rojas, 5 Secretos), monedas, cajas y enemigos
-- Bloque 3 (Parte 1): estrellas variables 3-15 (curva decreciente GDD 4.2),
-- Estrella Maestra, conversion de POIs sobrantes a recompensas y soporte de mapas amplios.

local M = {}

local PRNGMod   = nil
local Storage   = nil
local Objects   = nil
local Biomes    = nil
local Setpieces = nil
local Topos     = nil

local MAX_PLATFORMS        = 180
local MAX_ENEMIES          = 18
local MAX_BOXES            = 12
local MAIN_COIN_CAP        = 54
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

M.lowestPlatformY     = 0
M.killPlaneY          = -1800
M.currentBiome        = nil
M.currentTopology     = "terreno"
M.currentWaterLevel   = nil
M.currentStreams      = nil
M.overrideActive      = false
M.debugSessionStars   = {}
M.debugSessionMastery = {}

-- Estado del presupuesto variable de estrellas de la semilla actual
M.targetStarCount   = 3
M.scaleTier         = 1    -- 1: 3-5 estrellas | 2: 6-10 | 3: 11-15
M.coinStarId        = 3
M.redCoinStarId     = nil
M.secretStarId      = nil
M.redCoinTotal      = 0
M.secretTotal       = 0
M.starSpots         = {}
M.starLabels        = {}
M.pendingBoxSpots   = {}
M.pendingEnemySpots = {}
M.syncEntitiesBuilt = false

M.stats = {
    platformsSpawned = 0,
    targetStars      = 3,
    scaleTier        = 1,
    physicalStars    = 0,
    redCoins         = 0,
    redCoinValue     = 0,
    secrets          = 0,
    mainPathCoins    = 0,
    detourCoins      = 0,
    blueCoins        = 0,
    blueCoinValue    = 0,
    boxCoins         = 0,
    totalCoins       = 0,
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

function M.init(prngModule, storageModule, objectsModule, biomesModule, setpiecesModule, toposModule)
    PRNGMod   = prngModule
    Storage   = storageModule
    Objects   = objectsModule
    Biomes    = biomesModule
    Setpieces = setpiecesModule
    Topos     = toposModule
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
    return Storage.record_star(seed, bId, starId)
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
    return Storage.set_mastery(seed, bId)
end

function M.clear_debug_stars_for_current(seed)
    local bId = (M.currentBiome and M.currentBiome.id) or "pradera"
    local key = debug_world_key(seed, bId, M.currentTopology, M.targetStarCount)
    M.debugSessionStars[key] = nil
    M.debugSessionMastery[key] = nil
end

function M.clear_sync_entities()
    if not network_is_server() then return end
    delete_all_with_bhv(id_bhvExclamationBox)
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
    delete_all_with_bhv(Objects.id_bhvInfBlock)
    delete_all_with_bhv(Objects.id_bhvInfRamp)
    delete_all_with_bhv(Objects.id_bhvInfHill)
    delete_all_with_bhv(Objects.id_bhvInfOcta)
    delete_all_with_bhv(Objects.id_bhvInfWall)
    delete_all_with_bhv(Objects.id_bhvInfSpin)
    delete_all_with_bhv(Objects.id_bhvInfMover)
    delete_all_with_bhv(Objects.id_bhvInfCoin)
    delete_all_with_bhv(Objects.id_bhvInfBlueCoin)
    delete_all_with_bhv(Objects.id_bhvInfRedCoin)
    delete_all_with_bhv(Objects.id_bhvInfSecret)
    delete_all_with_bhv(Objects.id_bhvInfStar)
    delete_all_with_bhv(Objects.id_bhvInfBonusStar)
    delete_all_with_bhv(Objects.id_bhvInfMasterStar)

    M.clear_sync_entities()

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
    M.lowestPlatformY         = 0
    M.killPlaneY              = -1800
    M.currentWaterLevel       = nil
    M.redCoinStarId           = nil
    M.secretStarId            = nil
    M.redCoinTotal            = 0
    M.secretTotal             = 0
    M.stats = {
        platformsSpawned = 0,
        targetStars      = 3,
        scaleTier        = 1,
        physicalStars    = 0,
        redCoins         = 0,
        redCoinValue     = 0,
        secrets          = 0,
        mainPathCoins    = 0,
        detourCoins      = 0,
        blueCoins        = 0,
        blueCoinValue    = 0,
        boxCoins         = 0,
        totalCoins       = 0,
        anomalyPreview   = 0,
        dropRollPct      = 0,
    }
end

function M.build_local_world(levelSeed, hostId, biomeOverride, topoOverride, starOverride)
    M.clear_level()

    local streams = PRNGMod.create_seed_streams(levelSeed, hostId)
    M.currentStreams = streams
    local geoRng     = streams.geo_rng
    local objRng     = streams.obj_rng
    local anomalyRng = streams.anomaly_rng
    local dropRng    = streams.drop_rng

    M.stats.anomalyPreview = anomalyRng:int(1, 10000)
    M.stats.dropRollPct    = math.floor(dropRng:float() * 10000) / 100.0

    -- 1) Presupuesto determinista de 3 a 15 estrellas (depende SOLO de Level_Seed / geo_rng)
    local naturalStars = roll_star_count(geoRng)
    local forcedStarsNum = tonumber(starOverride)
    local forcedStars = (forcedStarsNum and forcedStarsNum >= 3 and forcedStarsNum <= 15)
        and math.floor(forcedStarsNum) or nil
    M.targetStarCount = forcedStars or naturalStars
    M.scaleTier = (M.targetStarCount <= 5) and 1 or ((M.targetStarCount <= 10) and 2 or 3)
    M.stats.targetStars = M.targetStarCount
    M.stats.scaleTier   = M.scaleTier

    local forcedBiome = Biomes.resolve(biomeOverride)
    local forcedTopo  = Topos.resolve(topoOverride)
    M.overrideActive  = (forcedBiome ~= nil) or (forcedTopo ~= nil) or (forcedStars ~= nil)

    local biome  = Biomes.pick(geoRng, biomeOverride)
    local topoId = forcedTopo or geoRng:pick(biome.topologies) or "terreno"
    M.currentBiome      = biome
    M.currentTopology   = topoId
    M.currentWaterLevel = (topoId == "cuenca") and (biome.waterLevel or -120) or biome.waterLevel

    if not M.overrideActive then
        Storage.ensure_seed_entry(levelSeed, biome.id)
    end

    local targetCoins   = (M.scaleTier == 1) and 145 or ((M.scaleTier == 2) and 165 or 185)
    local curRound      = gGlobalSyncTable.roundId or 1
    local platCount     = 0
    local coinIdSeq     = 0
    local solidVolumes  = {}
    local mainCoinLines = {}
    local detourSpots   = {}
    local mainStarSpot  = nil
    local poiCandidates = {}
    local wrap_s16      = PRNGMod.wrap_s16

    local function track_y(y)
        if y < M.lowestPlatformY then
            M.lowestPlatformY = y
        end
    end

    local function register_volume(kind, x, z, hx, hz, minY, maxY, yaw, isCircle, isDynamic)
        local rad = (yaw / 32768.0) * math.pi
        table.insert(solidVolumes, {
            kind = kind, x = x, z = z, hx = hx, hz = hz,
            minY = minY, maxY = maxY,
            cosY = math.cos(rad), sinY = math.sin(rad),
            isCircle = isCircle or false, isDynamic = isDynamic or false,
        })
    end

    -- Indice 1: plataforma fija de spawn en inf_arena
    register_volume("block", 0, 0, 350, 350, -100, 0, 0, false, false)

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

    local function is_cylinder_clear(px, py, pz, radius, height, floorY)
        local checkMinY = py + 12
        local checkMaxY = py + height
        for _, v in ipairs(solidVolumes) do
            local isSupportingFloor = (floorY ~= nil)
                and (not v.isDynamic)
                and (v.kind == "block" or v.kind == "octa")
                and (math.abs(v.maxY - floorY) <= 24)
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

    local function find_supporting_volume_idx(px, py, pz, inset)
        for i, v in ipairs(solidVolumes) do
            if (not v.isDynamic) and (v.kind == "block" or v.kind == "octa") then
                if math.abs(v.maxY - py) <= 24 then
                    if point_in_vol_xz(px, pz, v, -inset) then
                        return i
                    end
                end
            end
        end
        return nil
    end

    local function has_floor_support(px, py, pz, inset)
        return find_supporting_volume_idx(px, py, pz, inset) ~= nil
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

    -- ============================================================
    -- CONTEXTO EXPUESTO A topologies.lua Y setpieces.lua
    -- ============================================================
    local ctx = {
        targetStars = M.targetStarCount,
        scaleTier   = M.scaleTier,
    }

    function ctx.is_space_clear(cx, cy, cz, rad, minYOff, maxYOff)
        return is_sweep_clear(cx, cz, rad, cy + (minYOff or -300), cy + (maxYOff or 300))
    end

    function ctx.spawn_block(x, y, z, sx, sy, sz, yaw)
        if platCount >= MAX_PLATFORMS then return nil end
        platCount = platCount + 1
        track_y(y)
        local hx, hz = 250 * sx, 250 * sz
        register_volume("block", x, z, hx, hz, y - 100 * sy, y, wrap_s16(yaw), false, false)
        return spawn_non_sync_object(Objects.id_bhvInfBlock, Objects.E_MODEL_INF_BLOCK, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.apply_col_dist(o, hx, hz)
        end)
    end

    function ctx.spawn_octa(x, y, z, sRad, sy, yaw)
        if platCount >= MAX_PLATFORMS then return nil end
        platCount = platCount + 1
        track_y(y)
        local r = 260 * sRad
        register_volume("octa", x, z, r, r, y - 120 * sy, y, wrap_s16(yaw), true, false)
        return spawn_non_sync_object(Objects.id_bhvInfOcta, Objects.E_MODEL_INF_OCTA, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sRad, sy, sRad)
            Objects.apply_col_dist(o, r, r)
        end)
    end

    function ctx.spawn_hill(x, y, z, sx, sy, sz, yaw)
        if platCount >= MAX_PLATFORMS then return nil end
        platCount = platCount + 1
        track_y(y)
        local hx, hz = 250 * sx, 250 * sz
        local py = y - 4
        register_volume("hill", x, z, hx, hz, py - 200 * sy, py + 160 * sy, wrap_s16(yaw), false, false)
        return spawn_non_sync_object(Objects.id_bhvInfHill, Objects.E_MODEL_INF_HILL, x, py, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.apply_col_dist(o, hx, hz)
        end)
    end

    function ctx.spawn_ramp(x, y, z, sx, sy, sz, yaw)
        if platCount >= MAX_PLATFORMS then return nil end
        platCount = platCount + 1
        track_y(y)
        local hx, hz = 250 * sx, 250 * sz
        local py = y - 4
        register_volume("ramp", x, z, hx, hz, py, py + 250 * sy, wrap_s16(yaw), false, false)
        return spawn_non_sync_object(Objects.id_bhvInfRamp, Objects.E_MODEL_INF_RAMP, x, py, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.apply_col_dist(o, hx, hz)
        end)
    end

    function ctx.spawn_wall(x, y, z, sx, sy, sz, yaw)
        if platCount >= MAX_PLATFORMS then return nil end
        platCount = platCount + 1
        track_y(y)
        local hx, hz = 250 * sx, 50 * sz
        register_volume("wall", x, z, hx, hz, y, y + 500 * sy, wrap_s16(yaw), false, false)
        return spawn_non_sync_object(Objects.id_bhvInfWall, Objects.E_MODEL_INF_WALL, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
            Objects.apply_col_dist(o, hx, hz)
        end)
    end

    function ctx.spawn_spinner(x, y, z, sx, sz, baseYaw, angVel)
        if platCount >= MAX_PLATFORMS then return nil end
        local hx, hz = 150 * sx, 450 * sz
        local sweepRad = math.sqrt(hx * hx + hz * hz)
        if not is_sweep_clear(x, z, sweepRad + 85, y - 95, y + 200) then
            return nil
        end
        platCount = platCount + 1
        local bYaw = wrap_s16(baseYaw)
        register_volume("spin", x, z, sweepRad + 40, sweepRad + 40, y - 80, y + 40, 0, true, true)
        track_y(y)
        return spawn_non_sync_object(Objects.id_bhvInfSpin, Objects.E_MODEL_INF_SPIN, x, y, z, function(o)
            o.oHomeX = bYaw
            o.oHomeY = angVel
            o.oFaceAngleYaw = bYaw
            o.oMoveAngleYaw = bYaw
            obj_scale_xyz(o, sx, 1.0, sz)
            Objects.apply_col_dist(o, sweepRad, sweepRad)
        end)
    end

    function ctx.spawn_mover(x, y, z, sx, sz, dirX, dirY, dirZ, amp, speed, phase)
        if platCount >= MAX_PLATFORMS then return nil end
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
        register_volume("mover", x, z, envRad, envRad, minY, maxY, 0, true, true)
        track_y(y - math.abs(dirY * amp))
        return spawn_non_sync_object(Objects.id_bhvInfMover, Objects.E_MODEL_INF_BLOCK, x, y, z, function(o)
            o.oBehParams = pid
            o.oHomeX = x
            o.oHomeY = y
            o.oHomeZ = z
            obj_scale_xyz(o, sx, 1.1, sz)
            Objects.apply_col_dist(o, envRad, envRad)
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

    -- Nuevo registro de POIs candidatos para el sistema de 3 a 15 estrellas
    function ctx.register_poi(x, y, z, label, priority)
        table.insert(poiCandidates, {
            x = x, y = y, z = z,
            label = label or "Punto de Interes",
            priority = priority or 5,
            used = false,
        })
    end

    -- Retrocompatible: id == 1 es la estrella principal; id >= 2 entra como POI prioritario
    function ctx.register_star_spot(starId, x, y, z, label)
        if starId == 1 and not mainStarSpot then
            mainStarSpot = { x = x, y = y, z = z, label = label or "Estrella Principal" }
        else
            ctx.register_poi(x, y, z, label or ("POI " .. tostring(starId)), 10)
        end
    end

    -- 2) Ejecutar algoritmo de topologia (solo geo_rng)
    local topoFn = Topos.REGISTRY[topoId] or Topos.REGISTRY.terreno
    topoFn(ctx, geoRng)
    M.stats.platformsSpawned = platCount

    -- 3) Construir lista de plataformas transitables reales (excluye spawn #1 y techos)
    local walkableIndices = {}
    for i = 2, #solidVolumes do
        local v = solidVolumes[i]
        if (not v.isDynamic) and (v.kind == "block" or v.kind == "octa") then
            if v.hx >= 260 and v.hz >= 260 and (not is_roof_volume(i, v)) then
                table.insert(walkableIndices, i)
            end
        end
    end

    -- Barajar deterministamente con obj_rng
    for i = #walkableIndices, 2, -1 do
        local j = objRng:int(1, i)
        walkableIndices[i], walkableIndices[j] = walkableIndices[j], walkableIndices[i]
    end

    -- ============================================================
    -- 4) ASIGNACION DE 3 A 15 ESTRELLAS + ARQUETIPOS (ROJAS / SECRETOS / 100 MONEDAS)
    -- ============================================================
    local function pick_sample_on_volume(v, margin, elev)
        for _ = 1, 6 do
            local lx, lz
            if v.isCircle then
                local ang = objRng:range(0, math.pi * 2.0)
                local maxR = math.max(40, v.hx - margin)
                local r = objRng:range(0, maxR)
                lx, lz = math.cos(ang) * r, math.sin(ang) * r
            else
                local maxX = math.max(40, v.hx - margin)
                local maxZ = math.max(40, v.hz - margin)
                lx = objRng:range(-maxX, maxX)
                lz = objRng:range(-maxZ, maxZ)
            end
            local wx, wz = vol_world_point(v, lx, lz)
            if has_floor_support(wx, v.maxY, wz, 70)
               and is_cylinder_clear(wx, v.maxY, wz, 65, 210, v.maxY) then
                return wx, v.maxY + elev, wz
            end
        end
        if has_floor_support(v.x, v.maxY, v.z, 60)
           and is_cylinder_clear(v.x, v.maxY, v.z, 65, 210, v.maxY) then
            return v.x, v.maxY + elev, v.z
        end
        return nil
    end

    -- 4a) Estrella #1 siempre es la principal del nivel
    if mainStarSpot then
        table.insert(M.starSpots, { id = 1, x = mainStarSpot.x, y = mainStarSpot.y, z = mainStarSpot.z, label = mainStarSpot.label })
        M.starLabels[1] = mainStarSpot.label
    elseif #walkableIndices > 0 then
        local bestV = solidVolumes[walkableIndices[1]]
        local bestD = -1
        for _, vIdx in ipairs(walkableIndices) do
            local v = solidVolumes[vIdx]
            local d = dist2d(0, 0, v.x, v.z)
            if d > bestD then bestD = d; bestV = v end
        end
        table.insert(M.starSpots, { id = 1, x = bestV.x, y = bestV.maxY + 200, z = bestV.z, label = "Cima del Nivel" })
        M.starLabels[1] = "Cima del Nivel"
    end

    -- 4b) Reservar arquetipos especiales en semillas medianas/grandes
    local wantRedCoins = (M.targetStarCount >= 5)
    local wantSecrets  = (M.targetStarCount >= 7)
    local redCoinSpots = {}
    local secretSpots  = {}

    local function populate_special_spots(targetCount, avoidA, avoidB, elev, minSep1, minSep2)
        local out = {}
        local passes = { minSep1, minSep2, 160 }
        for _, minSep in ipairs(passes) do
            if #out >= targetCount then break end
            for _, vIdx in ipairs(walkableIndices) do
                if #out >= targetCount then break end
                local v = solidVolumes[vIdx]
                local wx, wy, wz = pick_sample_on_volume(v, 130, elev)
                if wx
                   and is_far_from_list(wx, wy, wz, avoidA, MIN_STAR_SPECIAL_DIST, 280)
                   and is_far_from_list(wx, wy, wz, avoidB, 220, 260)
                   and is_far_from_list(wx, wy, wz, out, minSep, 240) then
                    table.insert(out, { x = wx, y = wy, z = wz, vIdx = vIdx })
                end
            end
        end
        return out
    end

    if wantRedCoins then
        redCoinSpots = populate_special_spots(8, M.starSpots, {}, 95, 360, 240)
        if #redCoinSpots < 8 then
            redCoinSpots = {}
            wantRedCoins = false
        end
    end

    if wantSecrets then
        secretSpots = populate_special_spots(5, M.starSpots, redCoinSpots, 115, 420, 260)
        if #secretSpots < 5 then
            secretSpots = {}
            wantSecrets = false
        end
    end

    -- Asignar IDs dinamicos de arquetipos en los ultimos slots del rango 1..targetStarCount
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

    local physicalQuota = math.max(1, nextSpecialId)

    -- 4c) Llenar estrellas fisicas 2..physicalQuota usando POIs registrados (prioridad + variedad)
    -- Barajar primero y ordenar por prioridad descendente
    for i = #poiCandidates, 2, -1 do
        local j = objRng:int(1, i)
        poiCandidates[i], poiCandidates[j] = poiCandidates[j], poiCandidates[i]
    end
    table.sort(poiCandidates, function(a, b)
        return (a.priority or 5) > (b.priority or 5)
    end)

    local nextPhysId = #M.starSpots + 1
    for _, poi in ipairs(poiCandidates) do
        if nextPhysId > physicalQuota then break end
        if is_far_from_stars(poi.x, poi.y, poi.z, MIN_STAR_STAR_DIST, 260)
           and is_far_from_list(poi.x, poi.y, poi.z, redCoinSpots, 200, 260)
           and is_far_from_list(poi.x, poi.y, poi.z, secretSpots, 200, 260) then
            poi.used = true
            table.insert(M.starSpots, { id = nextPhysId, x = poi.x, y = poi.y, z = poi.z, label = poi.label })
            M.starLabels[nextPhysId] = poi.label
            nextPhysId = nextPhysId + 1
        end
    end

    -- Todo POI sobrante se convierte en punto de recompensa para que ninguna torre quede vacia
    for _, poi in ipairs(poiCandidates) do
        if not poi.used then
            table.insert(detourSpots, {
                x = poi.x, y = poi.y - 200, z = poi.z,
                radius = 230, allowTenBox = true,
            })
        end
    end

    -- 4d) Si aun faltan estrellas fisicas (semillas de 6..15), muestreo por punto mas lejano
    local fallbackNames = {
        "Mirador Lejano", "Rincon Oculto", "Terraza Elevada", "Atalaya del Borde",
        "Reliquia del Sendero", "Pilar Olvidado", "Cruce del Horizonte", "Senda Secreta",
        "Balcon Remoto", "Cumbre Lateral", "Refugio Perdido", "Marca del Explorador",
    }
    local distPasses = { 560, 360, 240 }
    for _, minDist in ipairs(distPasses) do
        while nextPhysId <= physicalQuota do
            local bestSpot = nil
            local bestMinD = -1
            for _, vIdx in ipairs(walkableIndices) do
                local v = solidVolumes[vIdx]
                local wx, wy, wz = pick_sample_on_volume(v, 140, 195)
                if wx
                   and dist2d(0, 0, wx, wz) >= 520
                   and is_far_from_list(wx, wy, wz, redCoinSpots, 200, 260)
                   and is_far_from_list(wx, wy, wz, secretSpots, 200, 260) then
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
            local lbl = fallbackNames[((nextPhysId - 2) % #fallbackNames) + 1]
            table.insert(M.starSpots, { id = nextPhysId, x = bestSpot.x, y = bestSpot.y, z = bestSpot.z, label = lbl })
            M.starLabels[nextPhysId] = lbl
            nextPhysId = nextPhysId + 1
        end
    end

    -- Salvaguarda final: ajustar targetStarCount si un mapa extremo no cupo para todas
    local realObtainable = #M.starSpots + 1 + (M.redCoinStarId and 1 or 0) + (M.secretStarId and 1 or 0)
    if realObtainable < M.targetStarCount then
        -- Compactar IDs especiales si hubo recorte para mantener IDs contiguos 1..realObtainable
        M.targetStarCount = realObtainable
        local cid = realObtainable
        M.coinStarId = cid
        M.starLabels[cid] = "100 Monedas"
        cid = cid - 1
        if M.redCoinStarId then
            M.redCoinStarId = cid
            M.starLabels[cid] = "8 Monedas Rojas"
            cid = cid - 1
        end
        if M.secretStarId then
            M.secretStarId = cid
            M.starLabels[cid] = "5 Secretos"
        end
    end
    M.stats.targetStars   = M.targetStarCount
    M.stats.physicalStars = #M.starSpots

    -- ============================================================
    -- 5) ECONOMIA DE MONEDAS EN 3 CAPAS + EXCLUSION DE ESTRELLAS Y ESPECIALES
    -- ============================================================
    local placedCoins   = {}
    local volCoinBudget = {}
    local validBoxes    = {}

    -- Spawnear 8 Monedas Rojas (+2 monedas c/u al presupuesto)
    for idx, rc in ipairs(redCoinSpots) do
        table.insert(placedCoins, { x = rc.x, y = rc.y, z = rc.z })
        if rc.vIdx then
            volCoinBudget[rc.vIdx] = (volCoinBudget[rc.vIdx] or 0) + 2
        end
        M.stats.redCoins     = M.stats.redCoins + 1
        M.stats.redCoinValue = M.stats.redCoinValue + 2
        M.stats.totalCoins   = M.stats.totalCoins + 2
        spawn_non_sync_object(Objects.id_bhvInfRedCoin, E_MODEL_RED_COIN, rc.x, rc.y, rc.z, function(o)
            o.oBehParams = idx
        end)
    end

    -- Spawnear 5 Secretos
    for idx, sc in ipairs(secretSpots) do
        M.stats.secrets = M.stats.secrets + 1
        spawn_non_sync_object(Objects.id_bhvInfSecret, E_MODEL_SPARKLES, sc.x, sc.y, sc.z, function(o)
            o.oBehParams = idx
            o.oHomeX = sc.x
            o.oHomeY = sc.y
            o.oHomeZ = sc.z
        end)
    end

    local function is_coin_spot_free(x, y, z, minSep)
        local sep = minSep or 95
        if not is_far_from_stars(x, y, z, MIN_STAR_COIN_DIST, 240) then
            return false
        end
        if not is_far_from_list(x, y, z, secretSpots, 160, 200) then
            return false
        end
        for _, c in ipairs(placedCoins) do
            if math.abs(y - c.y) < 110 and dist2d(x, z, c.x, c.z) < sep then
                return false
            end
        end
        if not is_cylinder_clear(x, y - 30, z, 36, 70, nil) then
            return false
        end
        return true
    end

    local function spawn_coin(x, y, z, isMainPath, isBlue, minSep, volIdx)
        if not is_coin_spot_free(x, y, z, minSep) then
            return false
        end
        local worth = isBlue and 5 or 1
        coinIdSeq = coinIdSeq + 1
        local cid = coinIdSeq
        table.insert(placedCoins, { x = x, y = y, z = z })

        if volIdx then
            volCoinBudget[volIdx] = (volCoinBudget[volIdx] or 0) + worth
        end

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
            spawn_non_sync_object(bhv, mdl, x, y, z, function(o)
                o.oBehParams = cid
            end)
        end
        return true
    end

    local function spawn_coin_line(line, isMainPath)
        for i = 1, line.count do
            if isMainPath and M.stats.mainPathCoins >= MAIN_COIN_CAP then
                return
            end
            local t = i / (line.count + 1)
            local arc = math.sin(t * math.pi) * (line.arcHeight or 0)
            spawn_coin(
                line.x1 + (line.x2 - line.x1) * t,
                line.y1 + (line.y2 - line.y1) * t + 85 + arc,
                line.z1 + (line.z2 - line.z1) * t,
                isMainPath,
                false,
                80,
                nil
            )
        end
    end

    local function spawn_grounded_ring(cx, cy, cz, radius, count, volIdx)
        local placed = 0
        for i = 0, count - 1 do
            local ang = (i / count) * math.pi * 2.0
            local tx = cx + math.cos(ang) * radius
            local tz = cz + math.sin(ang) * radius
            if has_floor_support(tx, cy, tz, 55) then
                if spawn_coin(tx, cy + 75, tz, false, false, 115, volIdx) then
                    placed = placed + 1
                end
            end
        end
        return placed
    end

    local function find_clear_spot(x, y, z, radius, height, needFloor, floorInset, avoidBoxes, minBoxSep, minStarDist)
        local offsets = {
            { 0, 0 },
            { 240, 0 }, { -240, 0 }, { 0, 240 }, { 0, -240 },
            { 220, 220 }, { -220, 220 }, { 220, -220 }, { -220, -220 },
            { 360, 0 }, { -360, 0 }, { 0, 360 }, { 0, -360 },
            { 300, 300 }, { -300, 300 }, { 300, -300 }, { -300, -300 },
            { 420, 0 }, { -420, 0 }, { 0, 420 }, { 0, -420 },
        }
        local boxSep = minBoxSep or 380
        local starCheckY = y + (avoidBoxes and 185 or 90)
        for _, off in ipairs(offsets) do
            local tx = x + off[1]
            local tz = z + off[2]
            local floorOk = (not needFloor) or has_floor_support(tx, y, tz, floorInset)
            if floorOk and is_cylinder_clear(tx, y, tz, radius, height, needFloor and y or nil) then
                local starOk = (not minStarDist)
                    or (is_far_from_stars(tx, starCheckY, tz, minStarDist, 320)
                        and is_far_from_list(tx, starCheckY, tz, redCoinSpots, 190, 240)
                        and is_far_from_list(tx, starCheckY, tz, secretSpots, 190, 240))
                if starOk then
                    local boxOk = true
                    if avoidBoxes then
                        for _, prev in ipairs(avoidBoxes) do
                            if dist2d(tx, tz, prev.x, prev.z) < boxSep and math.abs(y - prev.y) < 240 then
                                boxOk = false
                                break
                            end
                        end
                    end
                    if boxOk then
                        return tx, y, tz
                    end
                end
            end
        end
        return nil
    end

    local function try_accept_box(bx, by, bz, wantTenCoins, volIdx)
        if #validBoxes >= MAX_BOXES then return false end
        local useTen = wantTenCoins and has_floor_support(bx, by, bz, 220)
        local inset  = useTen and 160 or 105
        local cx, cy, cz = find_clear_spot(bx, by, bz, 115, 320, true, inset, validBoxes, 380, MIN_STAR_BOX_DIST)
        if not cx then
            if useTen then
                useTen = false
                cx, cy, cz = find_clear_spot(bx, by, bz, 115, 320, true, 100, validBoxes, 380, MIN_STAR_BOX_DIST)
            end
            if not cx then return false end
        end

        table.insert(validBoxes, { x = cx, y = cy, z = cz, tenCoins = useTen })
        local worth = useTen and 10 or 3
        if volIdx then
            volCoinBudget[volIdx] = (volCoinBudget[volIdx] or 0) + worth
        end
        M.stats.boxCoins   = M.stats.boxCoins + worth
        M.stats.totalCoins = M.stats.totalCoins + worth
        return true
    end

    -- CAPA 1: Monedas guia en ruta principal
    for _, line in ipairs(mainCoinLines) do
        spawn_coin_line(line, true)
    end

    -- CAPA 2: Recompensas en desvios y POIs sobrantes (ninguna torre queda vacia)
    for _, d in ipairs(detourSpots) do
        local vIdx = find_supporting_volume_idx(d.x, d.y, d.z, 50)
        local safeR = math.min(d.radius or 220, 260)
        spawn_grounded_ring(d.x, d.y, d.z, safeR, 5, vIdx)

        local bAng = objRng:range(0, math.pi * 2.0)
        local bDist = math.min(safeR * 0.78, 210)
        local bx = d.x + math.cos(bAng) * bDist
        local bz = d.z + math.sin(bAng) * bDist
        if has_floor_support(bx, d.y, bz, 70) then
            spawn_coin(bx, d.y + 135, bz, false, true, 125, vIdx)
        end

        try_accept_box(d.x, d.y, d.z, d.allowTenBox, vIdx)
    end

    -- CAPA 3: Distribucion organica por plataformas transitables hasta targetCoins
    if M.stats.totalCoins < targetCoins then
        table.sort(walkableIndices, function(a, b)
            return (volCoinBudget[a] or 0) < (volCoinBudget[b] or 0)
        end)

        for _, vIdx in ipairs(walkableIndices) do
            if M.stats.totalCoins >= targetCoins then break end
            local v = solidVolumes[vIdx]
            local used = volCoinBudget[vIdx] or 0

            if used <= (MAX_COINS_PER_VOLUME - 5) then
                if #validBoxes < MAX_BOXES and v.hx >= 420 and v.hz >= 420 and used <= 6 and objRng:chance(0.45) then
                    local ox = objRng:range(-v.hx * 0.35, v.hx * 0.35)
                    local oz = objRng:range(-v.hz * 0.35, v.hz * 0.35)
                    local wx, wz = vol_world_point(v, ox, oz)
                    try_accept_box(wx, v.maxY, wz, true, vIdx)
                end

                if M.stats.totalCoins < targetCoins and (volCoinBudget[vIdx] or 0) <= (MAX_COINS_PER_VOLUME - 5) then
                    for _ = 1, 4 do
                        local wx, wy, wz = pick_sample_on_volume(v, 140, objRng:chance(0.55) and 130 or 85)
                        if wx and spawn_coin(wx, wy, wz, false, true, 220, vIdx) then
                            break
                        end
                    end
                end
            end
        end
    end

    if M.stats.totalCoins < targetCoins then
        table.sort(walkableIndices, function(a, b)
            return (volCoinBudget[a] or 0) < (volCoinBudget[b] or 0)
        end)
        for _, vIdx in ipairs(walkableIndices) do
            if M.stats.totalCoins >= targetCoins then break end
            local v = solidVolumes[vIdx]
            if (volCoinBudget[vIdx] or 0) <= (MAX_COINS_PER_VOLUME - 3) and v.hx >= 340 and v.hz >= 340 then
                local side = objRng:chance(0.5) and 1 or -1
                local edgeOff = math.max(100, v.hx - 150) * side
                local span = math.min(260, math.max(120, v.hz - 160))
                for k = -1, 1 do
                    if M.stats.totalCoins >= targetCoins then break end
                    local wx, wz = vol_world_point(v, edgeOff, k * (span * 0.55))
                    if has_floor_support(wx, v.maxY, wz, 65) then
                        spawn_coin(wx, v.maxY + 75, wz, false, false, 110, vIdx)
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
                if M.stats.totalCoins >= targetCoins then break end
                local v = solidVolumes[vIdx]
                if (volCoinBudget[vIdx] or 0) < (MAX_COINS_PER_VOLUME + 10) then
                    local wx, wy, wz = pick_sample_on_volume(v, 110, 145 + (pass - 1) * 35)
                    if wx then
                        spawn_coin(wx, wy, wz, false, true, 220, vIdx)
                    end
                end
            end
        end
    end

    M.pendingBoxSpots = validBoxes

    -- 6) Validar enemigos respetando zona de exclusion de estrellas
    local validEnemies = {}
    for _, spot in ipairs(M.pendingEnemySpots) do
        local isAir = (spot.kind == "air")
        local ex, ey, ez = find_clear_spot(
            spot.x, spot.y, spot.z,
            isAir and 130 or 145,
            isAir and 180 or 220,
            not isAir,
            135,
            nil,
            nil,
            MIN_STAR_ENEMY_DIST
        )
        if ex then
            table.insert(validEnemies, { x = ex, y = ey, z = ez, size = spot.size, kind = spot.kind })
        end
    end
    M.pendingEnemySpots = validEnemies

    -- 7) Spawnear Estrellas fisicas asignadas
    for _, st in ipairs(M.starSpots) do
        local already = M.has_current_star(levelSeed, st.id)
        local model = already and E_MODEL_TRANSPARENT_STAR or E_MODEL_STAR
        if st.id == 1 then
            Objects.mainStarPos.x = st.x
            Objects.mainStarPos.y = st.y
            Objects.mainStarPos.z = st.z
        end
        spawn_non_sync_object(Objects.id_bhvInfStar, model, st.x, st.y, st.z, function(o)
            o.oBehParams = st.id
            o.oHomeX = st.x
            o.oHomeY = st.y
            o.oHomeZ = st.z
        end)
    end

    M.killPlaneY = math.max(-6400, M.lowestPlatformY - 1350)
end

function M.build_sync_entities(levelSeed, hostId, enemiesEnabled)
    if not network_is_server() then return end
    if not gNetworkPlayers[0].currAreaSyncValid then return end
    if M.syncEntitiesBuilt then return end

    M.syncEntitiesBuilt = true
    local streams = PRNGMod.create_seed_streams(levelSeed, hostId)
    local objRng  = streams.obj_rng

    for _, box in ipairs(M.pendingBoxSpots) do
        if id_bhvExclamationBox and E_MODEL_EXCLAMATION_BOX then
            local boxType = box.tenCoins and 6 or 5
            spawn_sync_object(id_bhvExclamationBox, E_MODEL_EXCLAMATION_BOX, box.x, box.y + 185, box.z, function(o)
                o.oBehParams2ndByte = boxType
                o.oBehParams = (boxType << 16)
            end)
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
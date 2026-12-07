-- world/stars_objects.lua
-- Orquestador de generacion de nivel con separacion estricta de streams:
-- geo_rng -> topologia y plataformas | obj_rng -> monedas, cajas, enemigos y estrellas
-- Bloque 1 + Bloque 2: economia 3 capas (>=145 monedas), aislamiento /topo,
-- guardas anti-traslape espacial y zona de exclusion estricta cajas/enemigos vs estrellas.

local M = {}

local PRNGMod   = nil
local Storage   = nil
local Objects   = nil
local Biomes    = nil
local Setpieces = nil
local Topos     = nil

local MAX_PLATFORMS        = 128
local MAX_ENEMIES          = 14
local MAX_BOXES            = 10
local MAIN_COIN_CAP        = 52
local TARGET_TOTAL_COINS   = 145
local MAX_COINS_PER_VOLUME = 18

-- Margenes estrictos anti-solapamiento respecto a estrellas (Bloque 2, problema #6)
local MIN_STAR_BOX_DIST    = 350
local MIN_STAR_COIN_DIST   = 175
local MIN_STAR_ENEMY_DIST  = 230

M.lowestPlatformY   = 0
M.killPlaneY        = -1800
M.currentBiome      = nil
M.currentTopology   = "terreno"
M.currentWaterLevel = nil
M.currentStreams    = nil
M.overrideActive    = false
M.debugSessionStars = {}
M.starSpots         = {}
M.pendingBoxSpots   = {}
M.pendingEnemySpots = {}
M.syncEntitiesBuilt = false

M.stats = {
    platformsSpawned = 0,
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

local function debug_world_key(seed, biomeId, topoId)
    return string.format(
        "%d|%s|%s",
        math.floor(tonumber(seed) or 1),
        tostring(biomeId or "pradera"),
        tostring(topoId or "terreno")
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

function M.has_current_star(seed, starId)
    if M.overrideActive then
        local bId = (M.currentBiome and M.currentBiome.id) or "pradera"
        local key = debug_world_key(seed, bId, M.currentTopology)
        local bucket = M.debugSessionStars[key]
        return bucket ~= nil and bucket[starId] == true
    end
    return Storage.has_star(seed, starId)
end

function M.record_current_star(seed, starId)
    local bId = (M.currentBiome and M.currentBiome.id) or "pradera"
    if M.overrideActive then
        local key = debug_world_key(seed, bId, M.currentTopology)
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
    if M.overrideActive then
        local bId = (M.currentBiome and M.currentBiome.id) or "pradera"
        local key = debug_world_key(seed, bId, M.currentTopology)
        local bucket = M.debugSessionStars[key]
        if not bucket then return 0 end
        local count = 0
        for _, taken in pairs(bucket) do
            if taken then count = count + 1 end
        end
        return count
    end
    return Storage.get_seed_star_count(seed)
end

function M.clear_debug_stars_for_current(seed)
    local bId = (M.currentBiome and M.currentBiome.id) or "pradera"
    local key = debug_world_key(seed, bId, M.currentTopology)
    M.debugSessionStars[key] = nil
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
    delete_all_with_bhv(Objects.id_bhvInfStar)
    delete_all_with_bhv(Objects.id_bhvInfBonusStar)

    M.clear_sync_entities()

    local curRound = gGlobalSyncTable.roundId or 0
    for pid, entry in pairs(Objects.platformData) do
        if entry.round ~= nil and entry.round < (curRound - 1) then
            Objects.platformData[pid] = nil
        end
    end

    Objects.collectedCoins = {}
    Objects.collectedStars = {}
    M.starSpots            = {}
    M.pendingBoxSpots      = {}
    M.pendingEnemySpots    = {}
    M.lowestPlatformY      = 0
    M.killPlaneY           = -1800
    M.currentWaterLevel    = nil
    M.stats = {
        platformsSpawned = 0,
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

function M.build_local_world(levelSeed, hostId, biomeOverride, topoOverride)
    M.clear_level()

    local streams = PRNGMod.create_seed_streams(levelSeed, hostId)
    M.currentStreams = streams
    local geoRng     = streams.geo_rng
    local objRng     = streams.obj_rng
    local anomalyRng = streams.anomaly_rng
    local dropRng    = streams.drop_rng

    M.stats.anomalyPreview = anomalyRng:int(1, 10000)
    M.stats.dropRollPct    = math.floor(dropRng:float() * 10000) / 100.0

    local forcedBiome = Biomes.resolve(biomeOverride)
    local forcedTopo  = Topos.resolve(topoOverride)
    M.overrideActive  = (forcedBiome ~= nil) or (forcedTopo ~= nil)

    local biome  = Biomes.pick(geoRng, biomeOverride)
    local topoId = forcedTopo or geoRng:pick(biome.topologies) or "terreno"
    M.currentBiome      = biome
    M.currentTopology   = topoId
    M.currentWaterLevel = (topoId == "cuenca") and (biome.waterLevel or -120) or biome.waterLevel

    if not M.overrideActive then
        Storage.ensure_seed_entry(levelSeed, biome.id)
    end

    local curRound      = gGlobalSyncTable.roundId or 1
    local platCount     = 0
    local coinIdSeq     = 0
    local solidVolumes  = {}
    local mainCoinLines = {}
    local detourSpots   = {}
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

    -- Verifica que un punto este suficientemente lejos de cualquier Estrella registrada
    local function is_far_from_stars(px, py, pz, minHorizDist, maxVertDiff)
        local vDiff = maxVertDiff or 320
        for _, st in ipairs(M.starSpots) do
            if math.abs(py - st.y) < vDiff then
                if dist2d(px, pz, st.x, st.z) < minHorizDist then
                    return false
                end
            end
        end
        return true
    end

    local ctx = {}

    -- Guarda espacial disponible para topologies.lua (evita encimar plataformas)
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

    function ctx.register_star_spot(starId, x, y, z, label)
        table.insert(M.starSpots, { id = starId, x = x, y = y, z = z, label = label or ("Estrella " .. tostring(starId)) })
    end

    -- 1) Ejecutar algoritmo de topologia (solo geo_rng)
    local topoFn = Topos.REGISTRY[topoId] or Topos.REGISTRY.terreno
    topoFn(ctx, geoRng)
    M.stats.platformsSpawned = platCount

    -- ============================================================
    -- 2) ECONOMIA DE MONEDAS EN 3 CAPAS + EXCLUSION DE ESTRELLAS (obj_rng)
    -- ============================================================
    local placedCoins   = {}
    local volCoinBudget = {}
    local validBoxes    = {}

    local function is_coin_spot_free(x, y, z, minSep)
        local sep = minSep or 95
        if not is_far_from_stars(x, y, z, MIN_STAR_COIN_DIST, 240) then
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
                local starOk = (not minStarDist) or is_far_from_stars(tx, starCheckY, tz, minStarDist, 320)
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

    -- CAPA 2: Recompensas en desvios (respetando zona de exclusion de estrellas)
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

    -- CAPA 3: Distribucion organica por plataformas transitables hasta TARGET_TOTAL_COINS
    local walkableIndices = {}
    for i = 2, #solidVolumes do
        local v = solidVolumes[i]
        if (not v.isDynamic) and (v.kind == "block" or v.kind == "octa") then
            if v.hx >= 260 and v.hz >= 260 and (not is_roof_volume(i, v)) then
                table.insert(walkableIndices, i)
            end
        end
    end

    for i = #walkableIndices, 2, -1 do
        local j = objRng:int(1, i)
        walkableIndices[i], walkableIndices[j] = walkableIndices[j], walkableIndices[i]
    end

    local function vol_world_point(v, lx, lz)
        local wx = v.x + lx * v.cosY + lz * v.sinY
        local wz = v.z - lx * v.sinY + lz * v.cosY
        return wx, wz
    end

    if M.stats.totalCoins < TARGET_TOTAL_COINS then
        table.sort(walkableIndices, function(a, b)
            return (volCoinBudget[a] or 0) < (volCoinBudget[b] or 0)
        end)

        for _, vIdx in ipairs(walkableIndices) do
            if M.stats.totalCoins >= TARGET_TOTAL_COINS then break end
            local v = solidVolumes[vIdx]
            local used = volCoinBudget[vIdx] or 0

            if used <= (MAX_COINS_PER_VOLUME - 5) then
                if #validBoxes < MAX_BOXES and v.hx >= 420 and v.hz >= 420 and used <= 6 and objRng:chance(0.45) then
                    local ox = objRng:range(-v.hx * 0.35, v.hx * 0.35)
                    local oz = objRng:range(-v.hz * 0.35, v.hz * 0.35)
                    local wx, wz = vol_world_point(v, ox, oz)
                    try_accept_box(wx, v.maxY, wz, true, vIdx)
                end

                if M.stats.totalCoins < TARGET_TOTAL_COINS and (volCoinBudget[vIdx] or 0) <= (MAX_COINS_PER_VOLUME - 5) then
                    for _ = 1, 4 do
                        local lx, lz
                        if v.isCircle then
                            local ang = objRng:range(0, math.pi * 2.0)
                            local r = objRng:range(v.hx * 0.25, math.max(v.hx * 0.68, v.hx - 130))
                            lx, lz = math.cos(ang) * r, math.sin(ang) * r
                        else
                            local maxX = math.max(80, v.hx - 140)
                            local maxZ = math.max(80, v.hz - 140)
                            lx = objRng:range(-maxX, maxX)
                            lz = objRng:range(-maxZ, maxZ)
                        end
                        local wx, wz = vol_world_point(v, lx, lz)
                        if has_floor_support(wx, v.maxY, wz, 75) then
                            local elev = objRng:chance(0.55) and 130 or 85
                            if spawn_coin(wx, v.maxY + elev, wz, false, true, 220, vIdx) then
                                break
                            end
                        end
                    end
                end
            end
        end
    end

    if M.stats.totalCoins < TARGET_TOTAL_COINS then
        table.sort(walkableIndices, function(a, b)
            return (volCoinBudget[a] or 0) < (volCoinBudget[b] or 0)
        end)

        for _, vIdx in ipairs(walkableIndices) do
            if M.stats.totalCoins >= TARGET_TOTAL_COINS then break end
            local v = solidVolumes[vIdx]
            local used = volCoinBudget[vIdx] or 0
            if used <= (MAX_COINS_PER_VOLUME - 3) and v.hx >= 340 and v.hz >= 340 then
                local side = objRng:chance(0.5) and 1 or -1
                local edgeOff = math.max(100, v.hx - 150) * side
                local span = math.min(260, math.max(120, v.hz - 160))
                for k = -1, 1 do
                    if M.stats.totalCoins >= TARGET_TOTAL_COINS then break end
                    local wx, wz = vol_world_point(v, edgeOff, k * (span * 0.55))
                    if has_floor_support(wx, v.maxY, wz, 65) then
                        spawn_coin(wx, v.maxY + 75, wz, false, false, 110, vIdx)
                    end
                end
            end
        end
    end

    if M.stats.totalCoins < TARGET_TOTAL_COINS and #walkableIndices > 0 then
        table.sort(walkableIndices, function(a, b)
            return (volCoinBudget[a] or 0) < (volCoinBudget[b] or 0)
        end)
        for pass = 1, 2 do
            for _, vIdx in ipairs(walkableIndices) do
                if M.stats.totalCoins >= TARGET_TOTAL_COINS then break end
                local v = solidVolumes[vIdx]
                if (volCoinBudget[vIdx] or 0) < (MAX_COINS_PER_VOLUME + 10) then
                    local ang = objRng:range(0, math.pi * 2.0)
                    local rad = math.min(v.hx, v.hz) * 0.45
                    local wx, wz = vol_world_point(v, math.cos(ang) * rad, math.sin(ang) * rad)
                    if has_floor_support(wx, v.maxY, wz, 70) then
                        spawn_coin(wx, v.maxY + 145 + (pass - 1) * 35, wz, false, true, 240, vIdx)
                    end
                end
            end
        end
    end

    M.pendingBoxSpots = validBoxes

    -- 2c) Validar enemigos respetando tambien la zona de exclusion de estrellas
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

    -- 2d) Spawnear Estrellas registradas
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

    M.killPlaneY = math.max(-6200, M.lowestPlatformY - 1350)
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
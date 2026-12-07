-- world/stars_objects.lua
-- Orquestador de generacion de nivel con separacion estricta de streams:
-- geo_rng -> topologia y plataformas | obj_rng -> monedas, cajas, enemigos y estrellas
-- anomaly_rng / drop_rng -> telemetria determinista lista para Fases 4 y 9.

local M = {}

local PRNGMod   = nil
local Storage   = nil
local Objects   = nil
local Biomes    = nil
local Setpieces = nil
local Topos     = nil

local MAX_PLATFORMS = 128
local MAX_ENEMIES   = 14
local MAX_BOXES     = 10
local MAIN_COIN_CAP = 55

M.lowestPlatformY   = 0
M.killPlaneY        = -1800
M.currentBiome      = nil
M.currentTopology   = "terreno"
M.currentWaterLevel = nil
M.currentStreams    = nil
M.starSpots         = {}
M.pendingBoxSpots   = {}
M.pendingEnemySpots = {}
M.syncEntitiesBuilt = false

M.stats = {
    platformsSpawned = 0,
    mainPathCoins    = 0,
    detourCoins      = 0,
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

function M.init(prngModule, storageModule, objectsModule, biomesModule, setpiecesModule, toposModule)
    PRNGMod   = prngModule
    Storage   = storageModule
    Objects   = objectsModule
    Biomes    = biomesModule
    Setpieces = setpiecesModule
    Topos     = toposModule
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

    local biome = Biomes.pick(geoRng, biomeOverride)
    local forcedTopo = Topos.resolve(topoOverride)
    local topoId = forcedTopo or geoRng:pick(biome.topologies) or "terreno"
    M.currentBiome      = biome
    M.currentTopology   = topoId
    M.currentWaterLevel = (topoId == "cuenca") and (biome.waterLevel or -120) or biome.waterLevel

    Storage.ensure_seed_entry(levelSeed, biome.id)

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

    local function has_floor_support(px, py, pz, inset)
        for _, v in ipairs(solidVolumes) do
            if (not v.isDynamic) and (v.kind == "block" or v.kind == "octa") then
                if math.abs(v.maxY - py) <= 24 then
                    if point_in_vol_xz(px, pz, v, -inset) then
                        return true
                    end
                end
            end
        end
        return false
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

    local ctx = {}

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
        register_volume("ramp", x, z, hx, hz, py - 100 * sy, py + 250 * sy, wrap_s16(yaw), false, false)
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

    -- 2) Poblar economia de monedas y objetos (solo obj_rng)
    local function spawn_coin(x, y, z, isMainPath)
        coinIdSeq = coinIdSeq + 1
        local cid = coinIdSeq
        M.stats.totalCoins = M.stats.totalCoins + 1
        if isMainPath then
            M.stats.mainPathCoins = M.stats.mainPathCoins + 1
        else
            M.stats.detourCoins = M.stats.detourCoins + 1
        end
        if Objects.collectedCoins[cid] then return end
        spawn_non_sync_object(Objects.id_bhvInfCoin, E_MODEL_YELLOW_COIN, x, y, z, function(o)
            o.oBehParams = cid
        end)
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
                isMainPath
            )
        end
    end

    local function spawn_coin_ring(cx, cy, cz, radius, count, isMainPath)
        for i = 0, count - 1 do
            local ang = (i / count) * math.pi * 2.0
            spawn_coin(cx + math.cos(ang) * radius, cy + 75, cz + math.sin(ang) * radius, isMainPath)
        end
    end

    for _, line in ipairs(mainCoinLines) do
        spawn_coin_line(line, true)
    end

    local function find_clear_spot(x, y, z, radius, height, needFloor, floorInset)
        local offsets = {
            { 0, 0 },
            { 190, 0 }, { -190, 0 }, { 0, 190 }, { 0, -190 },
            { 160, 160 }, { -160, 160 }, { 160, -160 }, { -160, -160 },
            { 280, 0 }, { -280, 0 }, { 0, 280 }, { 0, -280 },
        }
        for _, off in ipairs(offsets) do
            local tx = x + off[1]
            local tz = z + off[2]
            local floorOk = (not needFloor) or has_floor_support(tx, y, tz, floorInset)
            if floorOk and is_cylinder_clear(tx, y, tz, radius, height, needFloor and y or nil) then
                return tx, y, tz
            end
        end
        return nil
    end

    local validBoxes = {}
    local function try_accept_box(bx, by, bz, tenCoins)
        if #validBoxes >= MAX_BOXES then return false end
        local cx, cy, cz = find_clear_spot(bx, by, bz, 115, 320, true, 90)
        if not cx then return false end
        for _, prev in ipairs(validBoxes) do
            if dist2d(cx, cz, prev.x, prev.z) < 260 and math.abs(cy - prev.y) < 220 then
                return false
            end
        end
        table.insert(validBoxes, { x = cx, y = cy, z = cz, tenCoins = tenCoins })
        local worth = tenCoins and 10 or 3
        M.stats.boxCoins   = M.stats.boxCoins + worth
        M.stats.totalCoins = M.stats.totalCoins + worth
        return true
    end

    for _, d in ipairs(detourSpots) do
        local ringCount = objRng:int(8, 10)
        spawn_coin_ring(d.x, d.y, d.z, d.radius, ringCount, false)
        try_accept_box(d.x, d.y, d.z, d.allowTenBox)
    end

    if M.stats.totalCoins < 115 and #detourSpots > 0 then
        for _, d in ipairs(detourSpots) do
            if M.stats.totalCoins >= 125 then break end
            spawn_coin_ring(d.x, d.y + 85, d.z, d.radius * 0.65, 6, false)
            try_accept_box(d.x + 180, d.y, d.z, true)
        end
    end
    M.pendingBoxSpots = validBoxes

    local validEnemies = {}
    for _, spot in ipairs(M.pendingEnemySpots) do
        local isAir = (spot.kind == "air")
        local ex, ey, ez = find_clear_spot(
            spot.x, spot.y, spot.z,
            isAir and 130 or 145,
            isAir and 180 or 220,
            not isAir,
            135
        )
        if ex then
            table.insert(validEnemies, { x = ex, y = ey, z = ez, size = spot.size, kind = spot.kind })
        end
    end
    M.pendingEnemySpots = validEnemies

    for _, st in ipairs(M.starSpots) do
        local already = Storage.has_star(levelSeed, st.id)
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
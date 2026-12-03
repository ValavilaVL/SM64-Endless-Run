-- Generador procedural de niveles SM64 con 3 arquetipos:
-- 1) PRADERA (suelo raso continuo con pendientes, hendiduras y acantilados)
-- 2) MESETAS (gran canon con bloques altos de mucho volumen y plazas octagonales)
-- 3) ISLAS   (archipielago aereo espacioso con rutas multiples y atajos)

gLowestPlatformY   = 0
gKillPlaneY        = -1800
gTotalCoinsInMap   = 0
gPendingBoxSpots   = {}
gPendingEnemySpots = {}
gSyncEntitiesBuilt = false

local MAX_PLATFORMS = 148
local MAX_ENEMIES   = 20
local MAX_BOXES     = 12

local function delete_all_with_bhv(bhvId)
    if not bhvId then return end
    local obj = obj_get_first_with_behavior_id(bhvId)
    while obj ~= nil do
        local nextObj = obj_get_next_with_same_behavior_id(obj)
        obj_mark_for_deletion(obj)
        obj = nextObj
    end
end

function generator_clear_sync_entities()
    if not network_is_server() then return end
    delete_all_with_bhv(id_bhvExclamationBox)
    delete_all_with_bhv(id_bhvGoomba)
    delete_all_with_bhv(id_bhvBobomb)
    delete_all_with_bhv(id_bhvFlyGuy)
    delete_all_with_bhv(id_bhvCirclingAmp)
    delete_all_with_bhv(id_bhvChuckya)
    delete_all_with_bhv(id_bhvFlame)
    delete_all_with_bhv(id_bhvYellowCoin)
    gSyncEntitiesBuilt = false
end

function generator_clear_level()
    delete_all_with_bhv(id_bhvInfBlock)
    delete_all_with_bhv(id_bhvInfRamp)
    delete_all_with_bhv(id_bhvInfHill)
    delete_all_with_bhv(id_bhvInfOcta)
    delete_all_with_bhv(id_bhvInfWall)
    delete_all_with_bhv(id_bhvInfSpin)
    delete_all_with_bhv(id_bhvInfMover)
    delete_all_with_bhv(id_bhvInfCoin)
    delete_all_with_bhv(id_bhvInfMainStar)
    delete_all_with_bhv(id_bhvInfBonusStar)

    generator_clear_sync_entities()

    -- Limpiar entradas viejas de gPlatformData sin romper objetos en transicion de frame
    local curRound = gGlobalSyncTable.roundId or 0
    for pid, entry in pairs(gPlatformData) do
        if entry.round ~= nil and entry.round < (curRound - 1) then
            gPlatformData[pid] = nil
        end
    end

    gCollectedCoins    = {}
    gPendingBoxSpots   = {}
    gPendingEnemySpots = {}
    gLowestPlatformY   = 0
    gKillPlaneY        = -1800
    gTotalCoinsInMap   = 0
end

local function dist2d(ax, az, bx, bz)
    local dx = bx - ax
    local dz = bz - az
    return math.sqrt(dx * dx + dz * dz)
end

local function dir_from_yaw(yaw)
    local rad = (yaw / 32768.0) * math.pi
    return math.sin(rad), math.cos(rad)
end

-- ============================================================
-- FASE LOCAL: GEOMETRIA, MONEDAS Y ESTRELLA (TODOS LOS CLIENTES)
-- ============================================================
function generator_build_geometry(seed)
    generator_clear_level()

    local rng = PRNG.new(seed)
    local curRound = gGlobalSyncTable.roundId or 1
    local platCount = 0
    local coinIdSeq = 0

    local function track_y(y)
        if y < gLowestPlatformY then
            gLowestPlatformY = y
        end
    end

    local function spawn_block(x, y, z, sx, sy, sz, yaw)
        if platCount >= MAX_PLATFORMS then return nil end
        platCount = platCount + 1
        track_y(y)
        return spawn_non_sync_object(id_bhvInfBlock, E_MODEL_INF_BLOCK, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
        end)
    end

    local function spawn_octa(x, y, z, sRad, sy, yaw)
        if platCount >= MAX_PLATFORMS then return nil end
        platCount = platCount + 1
        track_y(y)
        return spawn_non_sync_object(id_bhvInfOcta, E_MODEL_INF_OCTA, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sRad, sy, sRad)
        end)
    end

    local function spawn_hill(x, y, z, sx, sy, sz, yaw)
        if platCount >= MAX_PLATFORMS then return nil end
        platCount = platCount + 1
        track_y(y)
        return spawn_non_sync_object(id_bhvInfHill, E_MODEL_INF_HILL, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
        end)
    end

    local function spawn_ramp(x, y, z, sx, sy, sz, yaw)
        if platCount >= MAX_PLATFORMS then return nil end
        platCount = platCount + 1
        track_y(y)
        return spawn_non_sync_object(id_bhvInfRamp, E_MODEL_INF_RAMP, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
        end)
    end

    local function spawn_wall(x, y, z, sx, sy, sz, yaw)
        if platCount >= MAX_PLATFORMS then return nil end
        platCount = platCount + 1
        track_y(y)
        return spawn_non_sync_object(id_bhvInfWall, E_MODEL_INF_WALL, x, y, z, function(o)
            o.oFaceAngleYaw = wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, sy, sz)
        end)
    end

    local function spawn_spinner(x, y, z, sx, sz, baseYaw, angVel)
        if platCount >= MAX_PLATFORMS then return nil end
        platCount = platCount + 1
        gPlatformIdSeq = gPlatformIdSeq + 1
        local pid = gPlatformIdSeq
        gPlatformData[pid] = {
            kind    = "spin",
            round   = curRound,
            baseYaw = wrap_s16(baseYaw),
            angVel  = angVel,
        }
        track_y(y)
        return spawn_non_sync_object(id_bhvInfSpin, E_MODEL_INF_SPIN, x, y, z, function(o)
            o.oBehParams = pid
            o.oFaceAngleYaw = wrap_s16(baseYaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, sx, 1.0, sz)
        end)
    end

    local function spawn_mover(x, y, z, sx, sz, dirX, dirY, dirZ, amp, speed, phase)
        if platCount >= MAX_PLATFORMS then return nil end
        platCount = platCount + 1
        gPlatformIdSeq = gPlatformIdSeq + 1
        local pid = gPlatformIdSeq
        gPlatformData[pid] = {
            kind  = "mover",
            round = curRound,
            dirX  = dirX,
            dirY  = dirY,
            dirZ  = dirZ,
            amp   = amp,
            speed = speed,
            phase = phase,
        }
        track_y(y - math.abs(dirY * amp))
        return spawn_non_sync_object(id_bhvInfMover, E_MODEL_INF_BLOCK, x, y, z, function(o)
            o.oBehParams = pid
            o.oHomeX = x
            o.oHomeY = y
            o.oHomeZ = z
            obj_scale_xyz(o, sx, 1.1, sz)
        end)
    end

    local function spawn_coin(x, y, z)
        coinIdSeq = coinIdSeq + 1
        local cid = coinIdSeq
        gTotalCoinsInMap = gTotalCoinsInMap + 1
        if gCollectedCoins[cid] then return end
        spawn_non_sync_object(id_bhvInfCoin, E_MODEL_YELLOW_COIN, x, y, z, function(o)
            o.oBehParams = cid
        end)
    end

    local function spawn_coin_ring(cx, cy, cz, radius, count)
        for i = 0, count - 1 do
            local ang = (i / count) * math.pi * 2.0
            spawn_coin(cx + math.cos(ang) * radius, cy + 75, cz + math.sin(ang) * radius)
        end
    end

    local function spawn_coin_line(x1, y1, z1, x2, y2, z2, count, arcHeight)
        for i = 1, count do
            local t = i / (count + 1)
            local arc = math.sin(t * math.pi) * (arcHeight or 0)
            spawn_coin(
                x1 + (x2 - x1) * t,
                y1 + (y2 - y1) * t + 85 + arc,
                z1 + (z2 - z1) * t
            )
        end
    end

    local function queue_box(x, y, z, tenCoins)
        if #gPendingBoxSpots >= MAX_BOXES then return end
        gTotalCoinsInMap = gTotalCoinsInMap + (tenCoins and 10 or 3)
        table.insert(gPendingBoxSpots, { x = x, y = y, z = z, tenCoins = tenCoins })
    end

    local function queue_enemy(x, y, z, size, kind)
        table.insert(gPendingEnemySpots, { x = x, y = y, z = z, size = size, kind = kind })
    end

    -- Helper dedicado de chimenea de wall-kick: varia altura (corta a muy alta)
    -- y separacion interna (de 320u cerrados a 600u abiertos)
    local function spawn_wallkick_chimney(cx, baseY, cz, yaw, forcedHeightScale)
        if platCount >= MAX_PLATFORMS - 4 then return baseY end
        local dx, dz = dir_from_yaw(yaw)
        local px, pz = -dz, dx

        -- Variedad real de separacion entre caras internas (320 a 590 unidades)
        local gapRoll = rng:int(1, 3)
        local innerGap
        if gapRoll == 1 then
            innerGap = rng:range(320, 390)  -- Rebotes rapidos
        elseif gapRoll == 2 then
            innerGap = rng:range(400, 485)  -- Distancia clasica comoda
        else
            innerGap = rng:range(495, 595)  -- Saltos amplios en arco
        end

        -- Variedad real de altura (desde 1-2 rebotes hasta torres muy altas)
        local hScale = forcedHeightScale
        if hScale == nil then
            local hRoll = rng:int(1, 3)
            if hRoll == 1 then
                hScale = rng:range(1.15, 1.65) -- Corta (575-825u)
            elseif hRoll == 2 then
                hScale = rng:range(1.85, 2.75) -- Media (925-1375u)
            else
                hScale = rng:range(2.90, 4.10) -- Muy alta (1450-2050u)
            end
        end

        local wallWidthScale = rng:range(1.25, 1.95)
        local climbH = 500 * hScale
        local halfSep = (innerGap * 0.5) + 52 -- +50 por medio grosor del muro

        spawn_wall(cx + px * halfSep, baseY, cz + pz * halfSep, wallWidthScale, hScale, 1.0, wrap_s16(yaw + 0x4000))
        spawn_wall(cx - px * halfSep, baseY, cz - pz * halfSep, wallWidthScale, hScale, 1.0, wrap_s16(yaw + 0x4000))

        -- Monedas verticales guiando la subida
        local coinCnt = clamp_val(math.floor(climbH / 230), 3, 7)
        spawn_coin_line(cx, baseY + 80, cz, cx, baseY + climbH - 40, cz, coinCnt, 0)

        -- Plataforma de salida arriba (al frente para no tapar el hueco)
        local topY = baseY + climbH
        local exitDist = (wallWidthScale * 250) + 330
        local exitX = cx + dx * exitDist
        local exitZ = cz + dz * exitDist
        if rng:chance(0.5) then
            spawn_octa(exitX, topY, exitZ, 1.5, rng:range(1.2, 2.5), yaw)
        else
            spawn_block(exitX, topY, exitZ, 1.55, rng:range(1.2, 2.6), 1.55, yaw)
        end

        return topY, exitX, exitZ
    end

    -- Helper para construir la Ciudadela de la Estrella Principal
    local function spawn_star_citadel(cx, cy, cz, yaw, addBase)
        local dx, dz = dir_from_yaw(yaw)
        local px, pz = -dz, dx

        if addBase then
            if rng:chance(0.5) then
                spawn_octa(cx, cy, cz, 3.6, rng:range(4.5, 9.0), yaw)
            else
                spawn_block(cx, cy, cz, 3.8, rng:range(5.0, 10.0), 3.8, yaw)
            end
        end

        -- Pedestal superior amplio con 2 rampas y un muro alto para subir con estilo
        local topY = cy + 280
        if rng:chance(0.5) then
            spawn_octa(cx, topY, cz, 1.85, 2.4, yaw)
        else
            spawn_block(cx, topY, cz, 1.85, 2.8, 1.85, yaw)
        end

        spawn_ramp(cx - dx * 640, cy, cz - dz * 640, 1.35, 1.12, 1.2, yaw)
        spawn_ramp(cx + dx * 640, cy, cz + dz * 640, 1.35, 1.12, 1.2, wrap_s16(yaw + 0x8000))
        spawn_wall(cx + px * 680, cy, cz + pz * 680, 1.3, 1.6, 1.0, wrap_s16(yaw + 0x4000))

        spawn_coin_ring(cx, topY, cz, 320, 8)
        queue_enemy(cx - px * 500, cy, cz - pz * 500, 1.5, "ground")
        queue_enemy(cx + px * 420, cy, cz + pz * 420, 1.4, "ground")

        gMainStarPos.x = cx
        gMainStarPos.y = topY + 185
        gMainStarPos.z = cz
        spawn_non_sync_object(id_bhvInfMainStar, E_MODEL_STAR, gMainStarPos.x, gMainStarPos.y, gMainStarPos.z, function(o)
            o.oHomeX = gMainStarPos.x
            o.oHomeY = gMainStarPos.y
            o.oHomeZ = gMainStarPos.z
        end)
    end

    -- ============================================================
    -- SELECCION DE ARQUETIPO DE NIVEL POR SEMILLA
    -- ============================================================
    local biomeRoll = rng:int(1, 100)
    local biome = "plains"
    if biomeRoll <= 48 then
        biome = "plains"
        gCurrentBiomeTag = "PRADERA"
    elseif biomeRoll <= 76 then
        biome = "canyon"
        gCurrentBiomeTag = "MESETAS"
    else
        biome = "archipelago"
        gCurrentBiomeTag = "ISLAS"
    end

    local fallbackCoinSpots = {}

    -- ============================================================
    -- ARQUETIPO 1: PRADERA DE SUELO RASO (PENDIENTES Y HENDIDURAS)
    -- ============================================================
    if biome == "plains" then
        local TILE = 1500
        local grid = {} -- grid[gx][gz] = { y = number|nil, x = wx, z = wz }

        -- Ondas suaves para colinas y valles naturales (pasos exactos de 160u)
        local p1 = rng:range(0, 6.28)
        local p2 = rng:range(0, 6.28)
        local f1 = rng:range(0.65, 1.05)
        local f2 = rng:range(0.65, 1.05)
        local starCornerX = rng:chance(0.5) and 2 or -2
        local starCornerZ = rng:chance(0.5) and 2 or -2

        for gx = -2, 2 do
            grid[gx] = {}
            for gz = -2, 2 do
                local wx = gx * TILE
                local wz = gz * TILE
                local hStep

                if gx == 0 and gz == 0 then
                    -- Celda de inicio nivelada al ras de la plataforma blanca
                    hStep = 0
                elseif gx == starCornerX and gz == starCornerZ then
                    -- Meseta alta para la Ciudadela en la esquina lejana
                    hStep = rng:int(2, 3)
                else
                    local wave = math.sin(gx * f1 + p1) + math.cos(gz * f2 + p2)
                    hStep = math.floor(wave * 1.45 + 0.5)
                    -- Incremento progresivo hacia la esquina de la estrella
                    local towardStar = (gx * starCornerX + gz * starCornerZ) / 8.0
                    hStep = clamp_val(math.floor(hStep + towardStar + 0.5), -2, 3)
                end

                grid[gx][gz] = { x = wx, z = wz, step = hStep, y = hStep * 160 }
            end
        end

        -- Tallar 2 o 3 hendiduras (fosas hondas o abismos) lejos del spawn y la meta
        local carved = 0
        for gx = -2, 2 do
            for gz = -2, 2 do
                local isSpawn = (gx == 0 and gz == 0)
                local isGoal  = (gx == starCornerX and gz == starCornerZ)
                local isNearSpawn = (math.abs(gx) + math.abs(gz) == 1)
                if not isSpawn and not isGoal and not isNearSpawn and carved < 3 and rng:chance(0.18) then
                    carved = carved + 1
                    if rng:chance(0.55) then
                        -- Hendidura profunda (cauce/fosa con suelo abajo y monedas)
                        grid[gx][gz].step = -3
                        grid[gx][gz].y = -480
                        grid[gx][gz].isTrench = true
                    else
                        -- Abismo / grieta abierta atravesable por puente o salto
                        grid[gx][gz].y = nil
                        grid[gx][gz].isGap = true
                    end
                end
            end
        end

        -- Instanciar las grandes losas de suelo raso (1500x1500 c/u, grosor de acantilado)
        for gx = -2, 2 do
            for gz = -2, 2 do
                local cell = grid[gx][gz]
                if cell.y ~= nil then
                    -- En (0,0) bajamos 4u para evitar Z-fighting con la plataforma blanca de inicio
                    local spawnY = (gx == 0 and gz == 0) and -4 or cell.y
                    spawn_block(cell.x, spawnY, cell.z, 3.04, 8.5, 3.04, 0)
                    table.insert(fallbackCoinSpots, { x = cell.x, y = cell.y, z = cell.z })

                    -- Poblar celdas con variedad de detalles: plazas octagonales, monedas, enemigos
                    if not (gx == 0 and gz == 0) and not (gx == starCornerX and gz == starCornerZ) then
                        if cell.isTrench then
                            spawn_coin_ring(cell.x, cell.y, cell.z, 360, 8)
                            queue_box(cell.x, cell.y, cell.z, true)
                            -- Rampa para salir de la fosa
                            local outYaw = atan2s(-cell.z, -cell.x)
                            local odx, odz = dir_from_yaw(outYaw)
                            spawn_ramp(cell.x + odx * 380, cell.y, cell.z + odz * 380, 1.3, 1.5, 1.3, outYaw)
                        else
                            local feat = rng:int(1, 100)
                            if feat <= 28 then
                                -- Plaza octagonal elevada sobre la pradera con colina de subida
                                local subY = cell.y + 160
                                spawn_octa(cell.x, subY, cell.z, 1.9, 2.2, rng:int(-32768, 32767))
                                local hYaw = rng:pick({ 0, 0x4000, -0x4000, 0x8000 })
                                local hdx, hdz = dir_from_yaw(hYaw)
                                spawn_hill(cell.x - hdx * 540, cell.y, cell.z - hdz * 540, 1.3, 1.0, 1.15, hYaw)
                                spawn_coin_ring(cell.x, subY, cell.z, 300, 6)
                                if rng:chance(0.45) then queue_box(cell.x, subY, cell.z, rng:chance(0.5)) end
                            elseif feat <= 48 then
                                -- Bloque monolitico alto (pared escalable o para atajos aereos)
                                local mH = rng:range(380, 720)
                                local ox = rng:range(-320, 320)
                                local oz = rng:range(-320, 320)
                                spawn_block(cell.x + ox, cell.y + mH, cell.z + oz, rng:range(1.1, 1.7), mH / 100.0 + 1.2, rng:range(1.1, 1.7), rng:int(-32768, 32767))
                                spawn_coin_ring(cell.x + ox, cell.y + mH, cell.z + oz, 210, 5)
                                if rng:chance(0.5) then queue_box(cell.x + ox, cell.y + mH, cell.z + oz, true) end
                            elseif feat <= 68 then
                                -- Campo abierto con anillo de monedas y enemigos patrullando
                                spawn_coin_ring(cell.x, cell.y, cell.z, 380, 6)
                                queue_enemy(cell.x + rng:range(-300, 300), cell.y, cell.z + rng:range(-300, 300), 1.6, "ground")
                            else
                                -- Pradera limpia para correr a maxima velocidad
                                queue_enemy(cell.x + rng:range(-350, 350), cell.y, cell.z + rng:range(-350, 350), 1.5, "ground")
                            end
                        end
                    end
                else
                    -- Sobre una grieta abierta, poner un puente giratorio o movil opcional
                    if rng:chance(0.65) then
                        spawn_spinner(cell.x, 80, cell.z, 1.3, 1.55, rng:int(-32768, 32767), rng:int(110, 190) * (rng:chance(0.5) and 1 or -1))
                        spawn_coin_ring(cell.x, 80, cell.z, 260, 6)
                        queue_enemy(cell.x, 220, cell.z, 1.0, "air")
                    end
                end
            end
        end

        -- Conectar desniveles vecinos con colinas anchas caminables (inf_hill)
        -- o rampas largas cuando el salto es de 2 niveles (320u)
        local dirs = { { 1, 0 }, { 0, 1 } }
        for gx = -2, 2 do
            for gz = -2, 2 do
                local a = grid[gx][gz]
                if a.y ~= nil then
                    for _, d in ipairs(dirs) do
                        local nx, nz = gx + d[1], gz + d[2]
                        if nx <= 2 and nz <= 2 then
                            local b = grid[nx][nz]
                            if b.y ~= nil then
                                local diff = b.step - a.step
                                local low, high = a, b
                                if diff < 0 then
                                    low, high = b, a
                                    diff = -diff
                                end

                                local vx = high.x - low.x
                                local vz = high.z - low.z
                                local ux = vx / TILE
                                local uz = vz / TILE
                                local yaw = atan2s(vz, vx)
                                local borderX = (low.x + high.x) * 0.5
                                local borderZ = (low.z + high.z) * 0.5

                                if diff == 1 then
                                    -- Colina ancha de cesped (160u exactos)
                                    local hillW = rng:range(1.8, 2.5)
                                    spawn_hill(borderX - ux * 265, low.y, borderZ - uz * 265, hillW, 1.0, 1.16, yaw)
                                elseif diff == 2 and rng:chance(0.75) then
                                    -- Rampa larga de subida entre terrazas de 320u
                                    spawn_ramp(borderX - ux * 310, low.y, borderZ - uz * 310, 1.45, 1.28, 1.35, yaw)
                                end
                            end
                        end
                    end
                end
            end
        end

        -- Agregar 2 o 3 chimeneas de wall-kick variadas y plataformas aereas sobre la pradera
        local chimneySpots = {
            { gx = -starCornerX, gz = 0 },
            { gx = 0, gz = -starCornerZ },
            { gx = starCornerX, gz = 0 },
        }
        for _, cs in ipairs(chimneySpots) do
            local cell = grid[cs.gx] and grid[cs.gx][cs.gz]
            if cell and cell.y ~= nil and platCount < MAX_PLATFORMS - 10 then
                local cYaw = atan2s(grid[starCornerX][starCornerZ].z - cell.z, grid[starCornerX][starCornerZ].x - cell.x)
                local topY, ex, ez = spawn_wallkick_chimney(cell.x, cell.y, cell.z, cYaw, nil)
                if ex and ez then
                    queue_box(ex, topY, ez, true)
                    spawn_coin_ring(ex, topY, ez, 210, 6)
                end
            end
        end

        -- Ciudadela de la Estrella Principal en la esquina mas lejana (puede estar al ras de la meseta o elevada)
        local goalCell = grid[starCornerX][starCornerZ]
        local goalYaw = atan2s(-goalCell.z, -goalCell.x)
        if rng:chance(0.45) then
            -- Ciudadela elevada sobre la meseta con elevador movil + acceso por pared/rampa
            local skyY = goalCell.y + 420
            spawn_star_citadel(goalCell.x, skyY, goalCell.z, goalYaw, true)
            local gdx, gdz = dir_from_yaw(goalYaw)
            spawn_mover(goalCell.x + gdx * 920, goalCell.y + 210, goalCell.z + gdz * 920, 1.5, 1.5, 0, 1, 0, 220, 0.04, 0)
        else
            spawn_star_citadel(goalCell.x, goalCell.y, goalCell.z, goalYaw, false)
        end

    -- ============================================================
    -- ARQUETIPOS 2 Y 3: MESETAS DE GRAN VOLUMEN / ARCHIPIELAGO ABIERTO
    -- ============================================================
    else
        local isCanyon = (biome == "canyon")
        local islands = {
            { x = 0, y = 0, z = 0, radius = 450, isSpawn = true, yaw = 0, theme = "spawn" }
        }

        -- En Mesetas, rodear el spawn con un amplio patio para correr desde el segundo 1
        if isCanyon then
            spawn_octa(0, -4, 0, 3.0, 8.0, 0)
            islands[1].radius = 760
        end

        local targetIslands = rng:int(5, 6)
        local attempts = 0
        while #islands < (targetIslands + 1) and attempts < 240 do
            attempts = attempts + 1
            local ang = rng:range(0, math.pi * 2.0)
            local rad = rng:range(2100, 5100)
            local cx = math.cos(ang) * rad
            local cz = math.sin(ang) * rad
            local cy = isCanyon and (rng:int(-2, 4) * 160) or rng:range(-380, 1100)

            local minSep = isCanyon and 2250 or 2150
            local ok = true
            for _, other in ipairs(islands) do
                if dist2d(cx, cz, other.x, other.z) < minSep then
                    ok = false
                    break
                end
            end

            if ok then
                table.insert(islands, {
                    x       = cx,
                    y       = cy,
                    z       = cz,
                    radius  = rng:range(820, 1120), -- Islas amplias (1640 a 2240u de ancho!)
                    yaw     = rng:int(-32768, 32767),
                    theme   = rng:pick({ "plaza", "hills", "chimney", "monolith", "octa_arena" }),
                    isSpawn = false,
                    isStar  = false,
                })
            end
        end

        -- Elegir la isla mas lejana como Ciudadela de la Estrella (siempre >= 3200u si existe)
        local starIdx = #islands
        local bestDist = -1
        for i = 2, #islands do
            local d = dist2d(0, 0, islands[i].x, islands[i].z)
            if d > bestDist then
                bestDist = d
                starIdx = i
            end
        end
        islands[starIdx].isStar = true
        islands[starIdx].theme  = "citadel"
        islands[starIdx].radius = 960
        islands[starIdx].y = clamp_val(islands[starIdx].y + rng:range(120, 420), 80, 1450)

        -- Construir cada isla con volumen real y formas variadas
        for i = 2, #islands do
            local isl = islands[i]
            table.insert(fallbackCoinSpots, { x = isl.x, y = isl.y, z = isl.z })

            local dx, dz = dir_from_yaw(isl.yaw)
            local px, pz = -dz, dx
            local baseThickness = isCanyon and rng:range(6.5, 11.5) or rng:range(2.8, 7.5)
            local sx = (isl.radius * 2.0) / 500.0
            local sz = sx * rng:range(0.85, 1.15)

            if isl.theme == "citadel" then
                spawn_star_citadel(isl.x, isl.y, isl.z, isl.yaw, true)

            elseif isl.theme == "octa_arena" then
                -- Gran arena octagonal con terraza central elevada y colinas
                local radScale = isl.radius / 260.0
                spawn_octa(isl.x, isl.y, isl.z, radScale, baseThickness, isl.yaw)
                spawn_octa(isl.x, isl.y + 160, isl.z, radScale * 0.48, 2.2, isl.yaw)
                spawn_hill(isl.x - dx * (isl.radius * 0.48), isl.y, isl.z - dz * (isl.radius * 0.48), 1.4, 1.0, 1.1, isl.yaw)
                spawn_hill(isl.x + dx * (isl.radius * 0.48), isl.y, isl.z + dz * (isl.radius * 0.48), 1.4, 1.0, 1.1, wrap_s16(isl.yaw + 0x8000))
                spawn_coin_ring(isl.x, isl.y + 160, isl.z, 280, 8)
                queue_box(isl.x, isl.y + 160, isl.z, true)
                queue_enemy(isl.x + px * 420, isl.y, isl.z + pz * 420, 1.5, "ground")
                queue_enemy(isl.x - px * 420, isl.y, isl.z - pz * 420, 1.4, "ground")

            elseif isl.theme == "hills" then
                -- Pradera en dos terrazas amplias conectadas por colina ancha de cesped
                spawn_block(isl.x - dx * 420, isl.y, isl.z - dz * 420, 2.6, baseThickness, 2.8, isl.yaw)
                spawn_block(isl.x + dx * 520, isl.y + 160, isl.z + dz * 520, 2.4, baseThickness + 1.6, 2.6, isl.yaw)
                spawn_hill(isl.x + dx * 40, isl.y, isl.z + dz * 40, 2.0, 1.0, 1.25, isl.yaw)
                spawn_coin_ring(isl.x + dx * 520, isl.y + 160, isl.z + dz * 520, 380, 8)
                queue_box(isl.x - dx * 420, isl.y, isl.z - dz * 420, rng:chance(0.5))
                queue_enemy(isl.x + dx * 520, isl.y + 160, isl.z + dz * 520, 1.6, "ground")

            elseif isl.theme == "chimney" then
                -- Gran patio con chimenea de wall-kick de altura y anchura variadas
                spawn_block(isl.x, isl.y, isl.z, sx, baseThickness, sz, isl.yaw)
                local topY, ex, ez = spawn_wallkick_chimney(isl.x - dx * 200, isl.y, isl.z - dz * 200, isl.yaw, nil)
                if ex and ez then
                    spawn_coin_ring(ex, topY, ez, 210, 6)
                    queue_box(ex, topY, ez, true)
                end
                queue_enemy(isl.x + px * 380, isl.y, isl.z + pz * 380, 1.4, "ground")

            elseif isl.theme == "monolith" then
                -- Gran patio con torre monolitica muy alta + rampas y peldaños en espiral
                spawn_block(isl.x, isl.y, isl.z, sx, baseThickness, sz, isl.yaw)
                local monoH = rng:range(480, 760)
                spawn_block(isl.x, isl.y + monoH, isl.z, 1.5, monoH / 100.0 + 1.5, 1.5, isl.yaw)
                -- Escalones anchos rodeando el monolito
                spawn_block(isl.x + px * 560, isl.y + monoH * 0.35, isl.z + pz * 560, 1.35, 3.0, 1.35, isl.yaw)
                spawn_block(isl.x + dx * 560, isl.y + monoH * 0.70, isl.z + dz * 560, 1.35, 3.5, 1.35, isl.yaw)
                spawn_coin_ring(isl.x, isl.y + monoH, isl.z, 240, 8)
                queue_box(isl.x, isl.y + monoH, isl.z, true)
                queue_enemy(isl.x - px * 450, isl.y, isl.z - pz * 450, 1.5, "ground")

            else
                -- Gran plaza abierta con terraza y rampa
                spawn_block(isl.x, isl.y, isl.z, sx, baseThickness, sz, isl.yaw)
                local tx = isl.x + dx * 360
                local tz = isl.z + dz * 360
                spawn_block(tx, isl.y + 240, tz, 1.7, 3.2, 1.7, isl.yaw)
                spawn_ramp(isl.x - dx * 260, isl.y, isl.z - dz * 260, 1.35, 0.98, 1.15, isl.yaw)
                spawn_coin_ring(isl.x, isl.y, isl.z, 540, 8)
                queue_box(tx, isl.y + 240, tz, rng:chance(0.5))
                queue_enemy(isl.x + px * 420, isl.y, isl.z + pz * 420, 1.5, "ground")
            end
        end

        -- Conectar islas con MST + ciclos (sin puente directo del spawn a la ciudadela)
        local connected = { [1] = true }
        local edges = {}
        local edgeMap = {}

        local function edge_key(a, b)
            if a > b then a, b = b, a end
            return a * 100 + b
        end

        local function add_edge(a, b)
            local k = edge_key(a, b)
            if edgeMap[k] then return end
            edgeMap[k] = true
            table.insert(edges, { a = a, b = b })
        end

        for _ = 2, #islands do
            local bestA, bestB, bestD = nil, nil, 1e9
            for i = 1, #islands do
                if connected[i] then
                    for j = 1, #islands do
                        if not connected[j] then
                            -- Evitar conectar spawn(1) directo a starIdx si hay otros nodos disponibles
                            local skipDirect = (i == 1 and j == starIdx and #islands > 2)
                            if not skipDirect then
                                local d = dist2d(islands[i].x, islands[i].z, islands[j].x, islands[j].z)
                                if d < bestD then
                                    bestD = d
                                    bestA = i
                                    bestB = j
                                end
                            end
                        end
                    end
                end
            end
            if bestA and bestB then
                connected[bestB] = true
                add_edge(bestA, bestB)
            end
        end

        -- Enlaces extra para formar bucles y multiples rutas
        local extraLinks = 0
        for i = 1, #islands do
            for j = i + 1, #islands do
                if extraLinks >= 3 then break end
                local isSpawnToStar = (i == 1 and j == starIdx)
                if not isSpawnToStar and not edgeMap[edge_key(i, j)] then
                    local d = dist2d(islands[i].x, islands[i].z, islands[j].x, islands[j].z)
                    if d < 3700 and rng:chance(0.55) then
                        add_edge(i, j)
                        extraLinks = extraLinks + 1
                    end
                end
            end
        end

        -- Construir puentes espaciosos y variados entre islas
        local function build_bridge(a, b)
            local dx = b.x - a.x
            local dy = b.y - a.y
            local dz = b.z - a.z
            local horiz = math.sqrt(dx * dx + dz * dz)
            if horiz < 650 then return end

            local ux, uz = dx / horiz, dz / horiz
            local yaw = atan2s(dz, dx)
            local startOff = a.radius + 130
            local endOff   = b.radius + 130
            local span = horiz - startOff - endOff

            if span < 420 then
                local mx = (a.x + b.x) * 0.5
                local my = (a.y + b.y) * 0.5
                local mz = (a.z + b.z) * 0.5
                spawn_block(mx, my, mz, 1.5, 2.2, 1.5, yaw)
                spawn_coin_line(a.x + ux * a.radius, a.y, a.z + uz * a.radius, b.x - ux * b.radius, b.y, b.z - uz * b.radius, 4, 80)
                return
            end

            local sx = a.x + ux * startOff
            local sz = a.z + uz * startOff
            local ex = b.x - ux * endOff
            local ez = b.z - uz * endOff
            local style = rng:int(1, 100)

            if style <= 45 then
                -- Plataformas variadas (bloques anchos, octagonales y monolitos altos)
                local steps = clamp_val(math.floor(span / 700) + 1, 2, 4)
                local prevX, prevY, prevZ = sx, a.y, sz
                for s = 1, steps do
                    local t = s / (steps + 1)
                    local px = sx + (ex - sx) * t - uz * rng:range(-160, 160)
                    local py = a.y + dy * t
                    local pz = sz + (ez - sz) * t + ux * rng:range(-160, 160)
                    local thick = rng:range(1.2, 5.5)

                    if rng:chance(0.4) then
                        spawn_octa(px, py, pz, rng:range(1.15, 1.65), thick, rng:int(-32768, 32767))
                    else
                        spawn_block(px, py, pz, rng:range(1.2, 1.85), thick, rng:range(1.2, 1.85), wrap_s16(yaw + rng:int(-0x1000, 0x1000)))
                    end
                    if s % 2 == 1 then
                        spawn_coin_line(prevX, prevY, prevZ, px, py, pz, 4, 90)
                    end
                    prevX, prevY, prevZ = px, py, pz
                end

            elseif style <= 72 then
                -- Puente giratorio amplio
                local mx = (sx + ex) * 0.5
                local my = (a.y + b.y) * 0.5
                local mz = (sz + ez) * 0.5
                spawn_spinner(mx, my, mz, 1.3, 1.35, rng:int(-32768, 32767), rng:int(105, 190) * (rng:chance(0.5) and 1 or -1))
                spawn_coin_ring(mx, my, mz, 260, 6)
                queue_enemy(mx, my + 140, mz, 1.0, "air")

                if span > 1350 then
                    spawn_octa(sx + ux * (span * 0.16), a.y + dy * 0.25, sz + uz * (span * 0.16), 1.3, 2.4, yaw)
                    spawn_octa(ex - ux * (span * 0.16), a.y + dy * 0.75, ez - uz * (span * 0.16), 1.3, 2.4, yaw)
                end

            else
                -- Plataforma movil amplia
                local mx = (sx + ex) * 0.5
                local my = (a.y + b.y) * 0.5
                local mz = (sz + ez) * 0.5
                local amp = clamp_val(span * 0.34, 220, 560)
                local len3d = math.sqrt(dx * dx + dy * dy + dz * dz)
                spawn_mover(mx, my, mz, 1.55, 1.55, dx / len3d, dy / len3d, dz / len3d, amp, 0.036, rng:range(0, 6.28))
                spawn_coin_line(sx, a.y + 40, sz, ex, b.y + 40, ez, 5, 90)
            end
        end

        for _, edge in ipairs(edges) do
            build_bridge(islands[edge.a], islands[edge.b])
        end

        -- Atajos libres en el espacio abierto (pilares altos y plataformas octagonales)
        local scCount, scTries = 0, 0
        while scCount < 8 and scTries < 70 and platCount < MAX_PLATFORMS - 4 do
            scTries = scTries + 1
            local ang = rng:range(0, math.pi * 2.0)
            local rad = rng:range(1150, 4500)
            local fx = math.cos(ang) * rad
            local fz = math.sin(ang) * rad
            local fy = rng:range(-240, 1250)

            local clear = (dist2d(fx, fz, 0, 0) > 1050)
            if clear then
                for i = 2, #islands do
                    if dist2d(fx, fz, islands[i].x, islands[i].z) < (islands[i].radius + 420) then
                        clear = false
                        break
                    end
                end
            end

            if clear then
                scCount = scCount + 1
                local yaw = rng:int(-32768, 32767)
                if rng:chance(0.55) then
                    spawn_octa(fx, fy, fz, rng:range(1.15, 1.75), rng:range(2.5, 7.0), yaw)
                    spawn_coin_ring(fx, fy, fz, 210, 5)
                elseif rng:chance(0.6) then
                    spawn_block(fx, fy, fz, rng:range(1.2, 1.8), rng:range(3.5, 8.5), rng:range(1.2, 1.8), yaw)
                    queue_box(fx, fy, fz, rng:chance(0.5))
                else
                    -- Muro solitario alto para rebotes creativos
                    spawn_wall(fx, fy - 250, fz, rng:range(1.2, 1.7), rng:range(1.5, 2.8), 1.0, yaw)
                    spawn_coin(fx, fy + 480, fz)
                end
            end
        end
    end

    -- Garantizar minimo 130 monedas totales en cualquier semilla
    if gTotalCoinsInMap < 130 and #fallbackCoinSpots > 0 then
        for i = 1, #fallbackCoinSpots do
            if gTotalCoinsInMap >= 140 then break end
            local s = fallbackCoinSpots[i]
            spawn_coin_ring(s.x, s.y + 30, s.z, 360, 8)
            queue_box(s.x, s.y, s.z, true)
        end
    end

    gKillPlaneY = gLowestPlatformY - 1350
end

-- ============================================================
-- FASE SINCRONIZADA: CAJAS ! Y ENEMIGOS (SOLO HOST CON SYNC VALIDO)
-- ============================================================
function generator_build_sync_entities(seed, enemiesEnabled)
    if not network_is_server() then return end
    if not gNetworkPlayers[0].currAreaSyncValid then return end
    if gSyncEntitiesBuilt then return end

    gSyncEntitiesBuilt = true
    local rng = PRNG.new((math.floor(seed or 1) ~ 0x5A5A5A5A) & 0x7FFFFFFF)

    for _, box in ipairs(gPendingBoxSpots) do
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
    for _, spot in ipairs(gPendingEnemySpots) do
        if enemyCount >= MAX_ENEMIES then break end
        if rng:chance(0.65) then
            local spawned = false
            if spot.kind == "air" then
                if rng:chance(0.55) then
                    spawned = spawn_enemy_safe(id_bhvFlyGuy, E_MODEL_FLYGUY, spot.x, spot.y + 70, spot.z)
                else
                    spawned = spawn_enemy_safe(id_bhvCirclingAmp, E_MODEL_AMP, spot.x, spot.y + 40, spot.z)
                end
            else
                local eRoll = rng:int(1, 100)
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
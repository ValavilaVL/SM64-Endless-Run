-- world/archetypes.lua
-- Arquetipos vanilla redisenados (Fase 3.5):
-- Cajas de Gorras vanilla (Wing/Metal/Vanish), Vanish (reja/vidrio/camuflado a distancia),
-- Metal (fosa abisal / corredor de viento / pasillo de peligro), Wing (cascada/borde/cumbre),
-- Canon vanilla abierto con retorno/sector, Interruptor Azul vanilla, Interruptor Temporal
-- exigente con camara de 1.5s y Mini-jefes con dialogo propio + musica SEQ_EVENT_BOSS.

local M = {}

local PRNGMod   = nil
local Objects   = nil
local Setpieces = nil

local CAP_LABELS = {
    [0] = "Vuelo de Wing Cap",
    [1] = "Prueba de Metal Cap",
    [2] = "Camara de Vanish Cap",
}

local CAP_NAMES = {
    [0] = "Wing Cap",
    [1] = "Metal Cap",
    [2] = "Vanish Cap",
}

local ARCH_ALIASES = {
    wing = "wing", wingcap = "wing", volar = "wing",
    metal = "metal", metalcap = "metal",
    vanish = "vanish", vanishcap = "vanish", invisible = "vanish",
    cannon = "cannon", canon = "cannon",
    timed = "timed", temp = "timed", temporal = "timed",
    boss = "boss", jefe = "boss",
}

local BOSS_DEFS = {
    king_bobomb = {
        id         = "king_bobomb",
        name       = "Rey Bob-omb",
        roleTag    = "SOBERANO",
        roleRgb    = { 255, 120, 95 },
        getBhv     = function() return id_bhvKingBobomb end,
        getModel   = function() return E_MODEL_KING_BOBOMB end,
        animKey    = "king_bobomb_seg5_anims_0500fe30",
        animIdx    = 5,
        fightAct   = 2,
        introAct   = 1,
        defeatActs = { [7] = true, [8] = true },
        introLines = {
            "Asi que otro errante de la Periferia viene a reclamar este fragmento...",
            "Este bastion ya me pertenece. Si quieres mi estrella, tendras que derribarme tres veces!",
        },
        defeatBanner = "REY BOB-OMB DERROTADO! SALTA POR LA ESTRELLA",
    },
    whomp_king = {
        id         = "whomp_king",
        name       = "Rey Whomp",
        roleTag    = "SOBERANO",
        roleRgb    = { 195, 205, 225 },
        getBhv     = function() return id_bhvWhompKingBoss end,
        getModel   = function() return E_MODEL_WHOMP end,
        animKey    = "whomp_seg6_anims_06020a04",
        animIdx    = 0,
        fightAct   = 2,
        introAct   = 1,
        defeatActs = { [8] = true },
        introLines = {
            "Me arrojaron a esta realidad olvidada para levantar sus murallas... ahora mando yo!",
            "Demuestra si resistes mi peso antes de atreverte a tomar la estrella de este bastion!",
        },
        defeatBanner = "REY WHOMP DERROTADO! SALTA POR LA ESTRELLA",
    },
    big_bully = {
        id         = "big_bully",
        name       = "Gran Bully",
        roleTag    = "SOBERANO",
        roleRgb    = { 255, 165, 80 },
        getBhv     = function() return id_bhvBigBully end,
        getModel   = function() return E_MODEL_BULLY_BOSS or E_MODEL_BULLY end,
        animKey    = "bully_seg5_anims_0500470c",
        animIdx    = 0,
        fightAct   = 0,
        introAct   = -1,
        defeatActs = { [3] = true, [101] = true },
        introLines = {
            "Nadie cruza mi plataforma sin salir volando por el borde!",
            "Si de verdad eres digno de sellar esta semilla, intenta sacarme de aqui!",
        },
        defeatBanner = "GRAN BULLY DERROTADO! SALTA POR LA ESTRELLA",
    },
}

local switchIdSeq = 0
local bossMusicActive = false

M.pendingCapBoxes   = {} -- { x, y, z, capType }
M.pendingCannons    = {} -- { x, y, z, yaw }
M.pendingBlueSwitch = nil -- { x, y, z, coins = { {x,y,z}, ... } }
M.pendingHazards    = {} -- { kind, x, y, z }
M.pendingBoss       = nil -- { def, starId, x, y, z, homeY, yaw, arenaRad, phase, standInObj, seenAlive }

M.activeMeta = {
    hasCapRoute    = false,
    capType        = nil,
    capTypeName    = nil,
    capVariant     = nil,
    hasBlueSwitch  = false,
    blueSwitchCnt  = 0,
    hasCannon      = false,
    cannonVariant  = nil,
    hasTimedSwitch = false,
    timedVariant   = nil,
    hasBoss        = false,
    bossName       = nil,
}

function M.init(prngModule, objectsModule, setpiecesModule)
    PRNGMod   = prngModule
    Objects   = objectsModule
    Setpieces = setpiecesModule
end

function M.resolve_override(input)
    if not input or input == "" then return nil end
    local k = tostring(input):lower():match("^%s*(.-)%s*$")
    if k == "auto" or k == "none" or k == "reset" then return nil end
    return ARCH_ALIASES[k]
end

function M.stop_boss_music()
    if bossMusicActive then
        bossMusicActive = false
        if stop_secondary_music then
            pcall(stop_secondary_music, 25)
        end
    end
end

function M.reset()
    M.stop_boss_music()
    switchIdSeq         = 0
    M.pendingCapBoxes   = {}
    M.pendingCannons    = {}
    M.pendingBlueSwitch = nil
    M.pendingHazards    = {}
    M.pendingBoss       = nil
    M.activeMeta        = {
        hasCapRoute    = false,
        capType        = nil,
        capTypeName    = nil,
        capVariant     = nil,
        hasBlueSwitch  = false,
        blueSwitchCnt  = 0,
        hasCannon      = false,
        cannonVariant  = nil,
        hasTimedSwitch = false,
        timedVariant   = nil,
        hasBoss        = false,
        bossName       = nil,
    }
end

local function dist2d(ax, az, bx, bz)
    local dx = bx - ax
    local dz = bz - az
    return math.sqrt(dx * dx + dz * dz)
end

local function safe_set_anim(o, animKey, animIdx)
    if not o or not animKey or not gObjectAnimations then return end
    local ok, anims = pcall(function() return gObjectAnimations[animKey] end)
    if ok and anims then
        o.oAnimations = anims
        if obj_init_animation then
            pcall(obj_init_animation, o, animIdx or 0)
        end
    end
end

local function queue_vanilla_cap_box(x, y, z, capType)
    table.insert(M.pendingCapBoxes, {
        x = x, y = y, z = z,
        capType = capType,
    })
end

local function queue_vanilla_cannon(x, y, z, yaw)
    table.insert(M.pendingCannons, {
        x = x, y = y, z = z,
        yaw = PRNGMod.wrap_s16(yaw or 0),
    })
end

local function spawn_coin_ring(helpers, cx, cy, cz, radius, yaw, count, isBlue)
    local _, _, rx, rz = Setpieces.basis_from_yaw(yaw)
    local n = count or 4
    for i = 0, n - 1 do
        if not helpers.can_spawn_local() then break end
        local ang = (i / n) * math.pi * 2.0
        local dx  = math.cos(ang) * radius
        local dy  = math.sin(ang) * radius
        helpers.spawn_coin_direct(cx + rx * dx, cy + dy, cz + rz * dx, isBlue == true)
    end
end

-- ============================================================
-- 1) VANISH CAP (REJA / VIDRIO / MURO CAMUFLADO A DISTANCIA REAL)
-- ============================================================
local function build_vanish_route(ctx, helpers, objRng, baseMat, starId, alreadyGot)
    local vaultSpot = helpers.pick_wide_flat_spot(430, true, 950)
    if not vaultSpot then return nil end

    -- Caja de Vanish Cap lejos de la camara (1,150..2,350u) para que el cronometro importe
    local boxSpot = helpers.pick_spot_at_distance(vaultSpot.x, vaultSpot.y, vaultSpot.z, 1150, 2350, 480)
    if not boxSpot then
        boxSpot = helpers.pick_spot_at_distance(vaultSpot.x, vaultSpot.y, vaultSpot.z, 820, 2650, 560)
    end
    if not boxSpot then return nil end

    queue_vanilla_cap_box(boxSpot.x, boxSpot.y, boxSpot.z, Objects.CAP_VANISH)

    -- Alinear frente de la boveda mirando hacia la caja de Vanish Cap
    local yaw = PRNGMod.wrap_s16(atan2s(boxSpot.z - vaultSpot.z, boxSpot.x - vaultSpot.x))
    local fx, fz, rx, rz, _, rightYaw = Setpieces.basis_from_yaw(yaw)
    local cx, cy, cz = vaultSpot.x, vaultSpot.y, vaultSpot.z

    local variant = objRng:pick({ "bars", "glass", "camo" })
    local vaultMat = (variant == "camo") and (baseMat or Objects.MAT_STONE) or Objects.MAT_STONE

    -- Techo y paredes traseras solidas
    ctx.spawn_wall(cx - fx * 225, cy, cz - fz * 225, 0.96, 0.78, 0.70, yaw, nil, vaultMat)
    ctx.spawn_block(cx, cy + 425, cz, 1.05, 0.75, 1.05, yaw, nil, vaultMat)

    local function spawn_cage_panel(px, py, pz, pyaw, style)
        spawn_non_sync_object(Objects.id_bhvInfVanishCage, Objects.E_MODEL_INF_CAGE, px, py, pz, function(o)
            o.oFaceAngleYaw = PRNGMod.wrap_s16(pyaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            o.oAnimState    = style
            obj_scale_xyz(o, 0.94, 0.78, 1.0)
            Objects.configure_surface_obj(o, "cage", Objects.SURF_DEFAULT, style, 235, 30, "cage")
        end)
    end

    local label
    if variant == "bars" then
        -- Jaula de barrotes metalicos (frente y laterales cerrados con rejas o piedra)
        ctx.spawn_wall(cx + rx * 225, cy, cz + rz * 225, 0.96, 0.78, 0.70, rightYaw, nil, Objects.MAT_STONE)
        ctx.spawn_wall(cx - rx * 225, cy, cz - rz * 225, 0.96, 0.78, 0.70, rightYaw, nil, Objects.MAT_STONE)
        spawn_cage_panel(cx + fx * 225, cy, cz + fz * 225, yaw, Objects.CAGE_BARS)
        label = "Celda de Vanish Cap"
    elseif variant == "glass" then
        -- Vitrina de cristal translucido (3 caras de vidrio para ver la estrella desde cualquier angulo)
        spawn_cage_panel(cx + fx * 225, cy, cz + fz * 225, yaw,      Objects.CAGE_GLASS)
        spawn_cage_panel(cx + rx * 225, cy, cz + rz * 225, rightYaw, Objects.CAGE_GLASS)
        spawn_cage_panel(cx - rx * 225, cy, cz - rz * 225, rightYaw, Objects.CAGE_GLASS)
        label = "Vitrina de Vanish Cap"
    else
        -- Camara camuflada con el mismo material del entorno + linea sutil de 3 monedas hacia el muro
        ctx.spawn_wall(cx + rx * 225, cy, cz + rz * 225, 0.96, 0.78, 0.70, rightYaw, nil, vaultMat)
        ctx.spawn_wall(cx - rx * 225, cy, cz - rz * 225, 0.96, 0.78, 0.70, rightYaw, nil, vaultMat)
        spawn_non_sync_object(Objects.id_bhvInfVanishWall, Objects.E_MODEL_INF_WALL, cx + fx * 225, cy, cz + fz * 225, function(o)
            o.oBehParams    = 1 -- Sin chispas delatoras: camuflaje puro
            o.oFaceAngleYaw = PRNGMod.wrap_s16(yaw)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            obj_scale_xyz(o, 0.96, 0.78, 0.70)
            Objects.configure_surface_obj(o, "wall", Objects.SURF_DEFAULT, vaultMat, 240, 35, "vanish")
        end)
        for k = 1, 3 do
            if helpers.can_spawn_local() then
                helpers.spawn_coin_direct(cx + fx * (295 + k * 105), cy + 80, cz + fz * (295 + k * 105), false)
            end
        end
        label = "Muro Oculto (Vanish Cap)"
    end

    -- Custodios frente al acceso para que la intangibilidad de Vanish Cap sirva de verdad
    ctx.queue_enemy(cx + fx * 340 + rx * 140, cy, cz + fz * 340 + rz * 140, 1.3, "ground")
    ctx.queue_enemy(cx + fx * 340 - rx * 140, cy, cz + fz * 340 - rz * 140, 1.3, "ground")

    local starY = cy + 175
    helpers.spawn_physical_star(starId, cx, starY, cz, label, alreadyGot)

    M.activeMeta.hasCapRoute = true
    M.activeMeta.capType     = Objects.CAP_VANISH
    M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_VANISH]
    M.activeMeta.capVariant  = variant
    return { x = cx, y = starY, z = cz, label = label }
end

-- ============================================================
-- 2) METAL CAP (FOSA ABISAL / CORREDOR DE VIENTO / PASILLO BLINDADO)
-- ============================================================
local function build_metal_route(ctx, helpers, objRng, waterY, starId, alreadyGot)
    -- Variante A: Fosa Abisal submarina profunda (cuenca profunda)
    local deepSpot = (waterY ~= nil) and helpers.pick_deep_spot(waterY) or nil
    if deepSpot then
        local boxSpot = helpers.pick_dry_spot(155, 700)
        if boxSpot then
            queue_vanilla_cap_box(boxSpot.x, boxSpot.y, boxSpot.z, Objects.CAP_METAL)
            local starY = deepSpot.y + 135
            helpers.spawn_physical_star(starId, deepSpot.x, starY, deepSpot.z, "Fosa Abisal (Metal Cap)", alreadyGot)
            if helpers.can_spawn_local() then
                helpers.spawn_coin_direct(deepSpot.x + 190, starY, deepSpot.z, true)
                helpers.spawn_coin_direct(deepSpot.x - 190, starY, deepSpot.z, true)
            end
            M.activeMeta.hasCapRoute = true
            M.activeMeta.capType     = Objects.CAP_METAL
            M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_METAL]
            M.activeMeta.capVariant  = "deep_water"
            return { x = deepSpot.x, y = starY, z = deepSpot.z, label = "Fosa Abisal (Metal Cap)" }
        end
    end

    -- Variante B / C: Corredor de Viento Fuerte o Pasillo Blindado de Peligro
    local anchor = helpers.pick_flat_spot(160, true, 850)
    if not anchor then return nil end

    -- Intentar construir un corredor exterior de 1,350u que salga del anchor hacia espacio libre
    local variant = objRng:chance(0.62) and "wind_corridor" or "hazard_gauntlet"
    for attempt = 1, 8 do
        local yaw = PRNGMod.wrap_s16(objRng:int(-32768, 32767))
        local fx, fz, rx, rz, _, rightYaw = Setpieces.basis_from_yaw(yaw)
        local corrLen = 1200
        local startX  = anchor.x + fx * 340
        local startZ  = anchor.z + fz * 340
        local midX    = startX + fx * (corrLen * 0.5)
        local midZ    = startZ + fz * (corrLen * 0.5)
        local endX    = startX + fx * (corrLen + 280)
        local endZ    = startZ + fz * (corrLen + 280)
        local y       = anchor.y

        if Setpieces.in_arena_bounds(endX, endZ, 650)
           and ctx.is_space_clear(midX, y, midZ, 380, -180, 260)
           and ctx.is_space_clear(endX, y, endZ, 380, -200, 260) then
            -- Caja de Metal Cap separada (650..1,450u) del inicio del corredor
            local boxSpot = helpers.pick_spot_at_distance(anchor.x, anchor.y, anchor.z, 650, 1500, 340)
            if not boxSpot then boxSpot = anchor end
            queue_vanilla_cap_box(boxSpot.x, boxSpot.y, boxSpot.z, Objects.CAP_METAL)

            -- Puente solido + muros laterales bajos + plataforma de premio
            Setpieces.connect_bridge(ctx, anchor.x + fx * 220, y, anchor.z + fz * 220, endX - fx * 220, y, endZ - fz * 220, 420)
            ctx.spawn_octa(endX, y, endZ, 1.35, 2.8, yaw, nil, Objects.MAT_STONE)

            if variant == "wind_corridor" then
                -- Muros de tunel de viento + zona de empuje contrario al avance (yaw + 0x8000)
                ctx.spawn_wall(midX + rx * 235, y, midZ + rz * 235, 2.20, 0.50, 0.55, rightYaw, nil, Objects.MAT_STONE)
                ctx.spawn_wall(midX - rx * 235, y, midZ - rz * 235, 2.20, 0.50, 0.55, rightYaw, nil, Objects.MAT_STONE)
                Objects.add_wind_zone(midX, y, midZ, PRNGMod.wrap_s16(yaw + 0x8000), 440, corrLen + 100, 380, 26.0)
                local starY = y + 190
                helpers.spawn_physical_star(starId, endX, starY, endZ, "Tunel del Vendaval (Metal)", alreadyGot)
                M.activeMeta.hasCapRoute = true
                M.activeMeta.capType     = Objects.CAP_METAL
                M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_METAL]
                M.activeMeta.capVariant  = "wind_corridor"
                return { x = endX, y = starY, z = endZ, label = "Tunel del Vendaval (Metal)" }
            else
                -- Pasillo saturado de Amps y llamas donde Metal Mario pasa invulnerable
                for s = 1, 3 do
                    local hx = startX + fx * (s * 300)
                    local hz = startZ + fz * (s * 300)
                    table.insert(M.pendingHazards, { kind = "amp",   x = hx, y = y + 95, z = hz })
                    table.insert(M.pendingHazards, { kind = "flame", x = hx + rx * 115, y = y + 25, z = hz + rz * 115 })
                    table.insert(M.pendingHazards, { kind = "flame", x = hx - rx * 115, y = y + 25, z = hz - rz * 115 })
                end
                local starY = y + 190
                helpers.spawn_physical_star(starId, endX, starY, endZ, "Pasillo Blindado (Metal)", alreadyGot)
                M.activeMeta.hasCapRoute = true
                M.activeMeta.capType     = Objects.CAP_METAL
                M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_METAL]
                M.activeMeta.capVariant  = "hazard_gauntlet"
                return { x = endX, y = starY, z = endZ, label = "Pasillo Blindado (Metal)" }
            end
        end
    end

    return nil
end

-- ============================================================
-- 3) WING CAP (LANZADERA ALTA / CANON + CASCADA / BORDE / CUMBRE)
-- ============================================================
local function build_wing_route(ctx, helpers, objRng, biome, starId, alreadyGot)
    if biome and biome.id == "cuevas" then return nil end

    -- 1) Obtener lanzadera alta de topologies.lua o construir una lanzadera + canon vanilla
    local launch = helpers.pick_wing_launch()
    if not launch then
        local base = helpers.pick_flat_spot(170, true, 750)
        if not base then return nil end
        launch = { x = base.x, y = base.y, z = base.z, yaw = atan2s(-base.z, -base.x), label = "Plataforma de Despegue", needsCannon = true }
    end

    -- Caja de Wing Cap en la lanzadera alta
    queue_vanilla_cap_box(launch.x, launch.y, launch.z, Objects.CAP_WING)

    -- 2) Elegir destino variado: Cueva tras la Cascada, Cumbre lejana o Atalaya en el borde del mapa
    local target = nil
    local variant = nil
    local prefOrder = { "waterfall_cave", "border_rings", "peak" }
    for i = #prefOrder, 2, -1 do
        local j = objRng:int(1, i)
        prefOrder[i], prefOrder[j] = prefOrder[j], prefOrder[i]
    end

    for _, mode in ipairs(prefOrder) do
        if mode == "waterfall_cave" then
            local wfTarget = helpers.pick_wing_target("waterfall_cave", launch.x, launch.z, 1500)
            if wfTarget then
                target  = wfTarget
                variant = "waterfall_cave"
                break
            end
        elseif mode == "peak" then
            local pkTarget = helpers.pick_wing_target("peak", launch.x, launch.z, 1500)
            if pkTarget then
                target  = pkTarget
                variant = "peak"
                break
            end
        elseif mode == "border_rings" then
            -- Crear atalaya lejana cerca del limite exterior del mapa (2,200..3,600u)
            for _ = 1, 10 do
                local ang  = PRNGMod.wrap_s16((launch.yaw or 0) + objRng:int(-0x4000, 0x4000))
                local ux, uz = Setpieces.dir_from_yaw(ang)
                local dist = objRng:range(2300, 3600)
                local tx   = launch.x + ux * dist
                local tz   = launch.z + uz * dist
                local ty   = math.max(launch.y - 260, 320) + objRng:range(-80, 180)
                if Setpieces.in_arena_bounds(tx, tz, 650) and ctx.is_space_clear(tx, ty, tz, 520, -260, 340) then
                    if objRng:chance(0.42) then
                        local wf = Setpieces.spawn_waterfall_cliff(ctx, tx, ty - 340, tz, PRNGMod.wrap_s16(ang + 0x8000), { caveHeight = 340, addBackClimb = false })
                        target  = { x = wf.caveX, y = wf.caveY, z = wf.caveZ, label = "Cueva de la Cascada Lejana" }
                        variant = "waterfall_cave"
                    else
                        ctx.spawn_octa(tx, ty, tz, 1.95, 2.8, ang)
                        -- Canon de retorno opcional si la atalaya queda sobre el vacio
                        local _, _, rx, rz = Setpieces.basis_from_yaw(ang)
                        queue_vanilla_cannon(tx + rx * 280, ty + 10, tz + rz * 280, PRNGMod.wrap_s16(ang + 0x8000))
                        target  = { x = tx, y = ty + 205, z = tz, label = "Atalaya del Horizonte (Wing)" }
                        variant = "border_rings"
                    end
                    break
                end
            end
            if target then break end
        end
    end

    -- Respaldo si ningun destino especifico encontro hueco: usar cualquier wing_target registrado
    if not target then
        target = helpers.pick_wing_target(nil, launch.x, launch.z, 1300)
        variant = target and target.kind or "border_rings"
    end
    if not target then return nil end

    -- Si la lanzadera esta baja respecto al destino o requiere impulso, anadir un canon vanilla abierto al lado
    local flightYaw = PRNGMod.wrap_s16(atan2s(target.z - launch.z, target.x - launch.x))
    if launch.needsCannon or (launch.y < target.y + 120) or objRng:chance(0.45) then
        local _, _, lrx, lrz = Setpieces.basis_from_yaw(flightYaw)
        local cx, cz = launch.x + lrx * 210, launch.z + lrz * 210
        local okC, cy = helpers.has_floor_support(cx, launch.y, cz, 55)
        if okC and cy then
            queue_vanilla_cannon(cx, cy + 10, cz, flightYaw)
        else
            queue_vanilla_cannon(launch.x, launch.y + 10, launch.z, flightYaw)
        end
    end

    -- 2 anillos de monedas a lo largo de la trayectoria de planeo
    for ring = 1, 2 do
        local t = ring * 0.36
        local rxP = launch.x + (target.x - launch.x) * t
        local rzP = launch.z + (target.z - launch.z) * t
        local ryP = math.max(launch.y, target.y) + 210 - (ring - 1) * 90
        spawn_coin_ring(helpers, rxP, ryP, rzP, 165, flightYaw, 4, ring == 2)
    end

    helpers.spawn_physical_star(starId, target.x, target.y, target.z, target.label or CAP_LABELS[Objects.CAP_WING], alreadyGot)

    M.activeMeta.hasCapRoute = true
    M.activeMeta.capType     = Objects.CAP_WING
    M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_WING]
    M.activeMeta.capVariant  = variant
    return { x = target.x, y = target.y, z = target.z, label = target.label or CAP_LABELS[Objects.CAP_WING] }
end

local function build_cap_route(ctx, helpers, objRng, biome, baseMat, waterY, starId, alreadyGot, forcedCap)
    if not helpers.can_spawn_local() then return nil end

    local order
    if forcedCap == "wing" then
        order = { "wing", "vanish", "metal" }
    elseif forcedCap == "metal" then
        order = { "metal", "vanish", "wing" }
    elseif forcedCap == "vanish" then
        order = { "vanish", "metal", "wing" }
    else
        local bias = biome and biome.archetypeBias and biome.archetypeBias.cap or nil
        order = { "vanish", "metal", "wing" }
        for i = #order, 2, -1 do
            local j = objRng:int(1, i)
            order[i], order[j] = order[j], order[i]
        end
        if bias and objRng:chance(0.55) then
            for idx, k in ipairs(order) do
                if k == bias then
                    table.remove(order, idx)
                    table.insert(order, 1, bias)
                    break
                end
            end
        end
    end

    for _, capKind in ipairs(order) do
        local res = nil
        if capKind == "wing" then
            res = build_wing_route(ctx, helpers, objRng, biome, starId, alreadyGot)
        elseif capKind == "metal" then
            res = build_metal_route(ctx, helpers, objRng, waterY, starId, alreadyGot)
        else
            res = build_vanish_route(ctx, helpers, objRng, baseMat, starId, alreadyGot)
        end
        if res then return res end
    end
    return nil
end

-- ============================================================
-- 4) CANON VANILLA REAL (LARGA DISTANCIA + RETORNO / SECTOR SECUNDARIO)
-- ============================================================
local function build_cannon_route(ctx, helpers, objRng, biome, starId, alreadyGot)
    if not helpers.can_spawn_local() then return nil end
    if biome and biome.archetypeBias and biome.archetypeBias.allowCannon == false then
        return nil
    end

    local baseSpot = helpers.pick_flat_spot(175, true, 800)
    if not baseSpot then return nil end

    local isMacroSector = objRng:chance(0.48)

    for _ = 1, 10 do
        local yaw  = PRNGMod.wrap_s16(objRng:int(-32768, 32767))
        local fx, fz, rx, rz = Setpieces.basis_from_yaw(yaw)
        local dist = objRng:range(2250, 3550) -- Lejos de verdad: imposible saltando
        local dy   = objRng:range(320, 740)
        local tx   = baseSpot.x + fx * dist
        local ty   = baseSpot.y + dy
        local tz   = baseSpot.z + fz * dist

        local clearRad = isMacroSector and 760 or 540
        if Setpieces.in_arena_bounds(tx, tz, 820) and ctx.is_space_clear(tx, ty, tz, clearRad, -280, 360) then
            -- Canon de lanzamiento vanilla abierto
            queue_vanilla_cannon(baseSpot.x, baseSpot.y + 10, baseSpot.z, yaw)

            -- Isla principal de aterrizaje (amplia para apuntado humano comodo)
            ctx.spawn_octa(tx, ty, tz, 2.35, 3.2, yaw)

            -- Canon de retorno obligatorio (si no hay suelo firme debajo, Mario nunca queda atrapado)
            local backYaw = PRNGMod.wrap_s16(yaw + 0x8000)
            local needReturn = (not biome) or (biome.grounded ~= true) or (not helpers.has_floor_support(tx, ty - 900, tz, 50))
            if needReturn then
                queue_vanilla_cannon(tx - fx * 340, ty + 10, tz - fz * 340, backYaw)
            end

            -- Anillo guia flotando a mitad de trayectoria para facilitar el apuntado visual
            spawn_coin_ring(helpers, baseSpot.x + fx * (dist * 0.55), baseSpot.y + dy + 220, baseSpot.z + fz * (dist * 0.55), 185, yaw, 4, false)

            local starX, starY, starZ, label
            if isMacroSector then
                -- Sector secundario: puente + segunda isla con enemigos y recompensas
                local secX = tx + rx * 1180
                local secZ = tz + rz * 1180
                local secY = ty + 140
                if Setpieces.in_arena_bounds(secX, secZ, 680) and ctx.is_space_clear(secX, secY, secZ, 500, -240, 280) then
                    ctx.spawn_block(secX, secY, secZ, 2.05, 3.0, 2.05, yaw)
                    Setpieces.connect_ramp(ctx, tx + rx * 560, ty, tz + rz * 560, secX - rx * 480, secY, secZ - rz * 480, 380)
                    ctx.queue_enemy(tx + fx * 180, ty, tz + fz * 180, 1.4, "ground")
                    ctx.queue_enemy(secX, secY, secZ, 1.4, "ground")
                    ctx.add_detour_spot(tx + fx * 220, ty, tz + fz * 220, 220, true)
                    starX, starY, starZ = secX, secY + 205, secZ
                    label = "Sector de Canon"
                else
                    starX, starY, starZ = tx + fx * 160, ty + 205, tz + fz * 160
                    label = "Isla Remota de Canon"
                end
            else
                -- Isla remota con pequena torre/columna para la estrella
                ctx.spawn_pillar(tx + fx * 210, ty, tz + fz * 210, 0.90, 0.42, yaw)
                starX, starY, starZ = tx + fx * 210, ty + 430, tz + fz * 210
                label = "Isla Remota de Canon"
            end

            helpers.spawn_physical_star(starId, starX, starY, starZ, label, alreadyGot)
            M.activeMeta.hasCannon     = true
            M.activeMeta.cannonVariant = isMacroSector and "macro_sector" or "remote_island"
            return { x = starX, y = starY, z = starZ, label = label }
        end
    end

    return nil
end

-- ============================================================
-- 5) INTERRUPTOR DE MONEDAS AZULES VANILLA (SIN BARRA HUD, MONEDAS SEPARADAS)
-- ============================================================
function M.build_blue_coin_switch(helpers, objRng)
    local swSpot = helpers.pick_flat_spot(155, true, 750)
    if not swSpot then return 0 end

    local coins = {}
    local curX, curY, curZ = swSpot.x, swSpot.y, swSpot.z
    local yaw = PRNGMod.wrap_s16(objRng:int(-32768, 32767))

    -- Cadena de 5..7 monedas bien separadas (320..440u entre si) para exigir velocidad real
    local wantCount = objRng:int(5, 7)
    for _ = 1, wantCount do
        local placed = false
        for try = 1, 6 do
            local testYaw = PRNGMod.wrap_s16(yaw + (try - 1) * 0x1E00 * ((try % 2 == 0) and 1 or -1))
            local ux, uz = Setpieces.dir_from_yaw(testYaw)
            local stepD  = objRng:range(320, 440)
            local nx, nz = curX + ux * stepD, curZ + uz * stepD
            local ok, sy = helpers.has_floor_support(nx, curY, nz, 60)
            if ok and sy and math.abs(sy - curY) <= 185 and Setpieces.in_arena_bounds(nx, nz, 320) then
                local tooClose = (dist2d(nx, nz, swSpot.x, swSpot.z) < 290)
                if not tooClose then
                    for _, prev in ipairs(coins) do
                        if dist2d(nx, nz, prev.x, prev.z) < 280 then
                            tooClose = true; break
                        end
                    end
                end
                if not tooClose then
                    table.insert(coins, { x = nx, y = sy + 68, z = nz })
                    curX, curY, curZ = nx, sy, nz
                    yaw = PRNGMod.wrap_s16(testYaw + objRng:int(-0x1600, 0x1600))
                    placed = true
                    break
                end
            end
        end
        if not placed then break end
    end

    if #coins < 4 then return 0 end

    M.pendingBlueSwitch = {
        x = swSpot.x, y = swSpot.y, z = swSpot.z,
        coins = coins,
    }
    M.activeMeta.hasBlueSwitch = true
    M.activeMeta.blueSwitchCnt = #coins
    return #coins * 5
end

-- ============================================================
-- 6) INTERRUPTOR TEMPORAL EXIGENTE + CAMARA DE 1.5s (3 RETOS DE PRECISION)
-- ============================================================
local function build_timed_star(ctx, helpers, objRng, starId, alreadyGot)
    if not helpers.can_spawn_local() then return nil end

    local swSpot = helpers.pick_flat_spot(160, true, 750)
    if not swSpot then return nil end

    local variant = objRng:pick({ "ephemeral_stairs", "long_sprint", "vertical_dash" })
    local starX, starY, starZ, durTicks, label
    local timedBlocks = {}

    if variant == "ephemeral_stairs" then
        -- 5 bloques efimeros en ascenso/salto largo que aparecen al tocar el interruptor
        for _ = 1, 8 do
            local yaw = PRNGMod.wrap_s16(objRng:int(-32768, 32767))
            local fx, fz = Setpieces.dir_from_yaw(yaw)
            local steps = 5
            local stepD = 475
            local stepH = 85
            local okChain = true
            local cand = {}
            for s = 1, steps do
                local bx = swSpot.x + fx * (340 + s * stepD)
                local by = swSpot.y + s * stepH
                local bz = swSpot.z + fz * (340 + s * stepD)
                if not Setpieces.in_arena_bounds(bx, bz, 550) or not ctx.is_space_clear(bx, by, bz, 280, -140, 220) then
                    okChain = false; break
                end
                table.insert(cand, { x = bx, y = by, z = bz, yaw = yaw })
            end
            if okChain then
                timedBlocks = cand
                local last = cand[#cand]
                starX, starY, starZ = last.x, last.y + 185, last.z
                -- Tiempo exigente: ~2,715u + 425u de ascenso -> ~7.8s (1.5-2.5s de margen de error)
                durTicks = 235
                label = "Escalera Efimera"
                break
            end
        end
    end

    if not starX then
        -- Variante Sprint Largo o Ascenso Rapido sobre el mapa existente (1,650..2,550u)
        local targetSpot = helpers.pick_spot_at_distance(swSpot.x, swSpot.y, swSpot.z, 1650, 2550, 560)
        if not targetSpot then
            targetSpot = helpers.pick_spot_at_distance(swSpot.x, swSpot.y, swSpot.z, 1250, 2750, 620)
        end
        if not targetSpot then return nil end

        local d  = dist2d(swSpot.x, swSpot.z, targetSpot.x, targetSpot.z)
        local dy = math.max(0, targetSpot.y - swSpot.y)
        -- 2 bloques temporales intermedios para abrir un atajo de precision si hay hueco o desnivel
        local yaw = PRNGMod.wrap_s16(atan2s(targetSpot.z - swSpot.z, targetSpot.x - swSpot.x))
        for k = 1, 2 do
            local t = k / 3.0
            local mx = swSpot.x + (targetSpot.x - swSpot.x) * t
            local my = swSpot.y + (targetSpot.y - swSpot.y) * t + 35
            local mz = swSpot.z + (targetSpot.z - swSpot.z) * t
            if not helpers.has_floor_support(mx, my, mz, 55) then
                table.insert(timedBlocks, { x = mx, y = my, z = mz, yaw = yaw })
            end
        end

        starX, starY, starZ = targetSpot.x, targetSpot.y + 185, targetSpot.z
        -- Calibracion ajustada: velocidad sprint/long-jump ~285u/s + penalizacion vertical + solo ~2.2s de margen
        local estSec = (d / 275.0) + (dy / 165.0) + 2.2
        durTicks = math.floor(PRNGMod.clamp_val(estSec, 6.0, 13.5) * 30)
        variant  = (dy >= 240) and "vertical_dash" or "long_sprint"
        label    = (dy >= 240) and "Ascenso Contrarreloj" or "Carrera al Interruptor"
    end

    switchIdSeq = switchIdSeq + 1
    local swId = switchIdSeq

    Objects.timedSwitchData[swId] = {
        starId        = starId,
        label         = label:upper(),
        durationTicks = durTicks,
        previewX      = starX,
        previewY      = starY,
        previewZ      = starZ,
    }

    local swMdl = E_MODEL_PURPLE_SWITCH or E_MODEL_METAL_BOX
    spawn_non_sync_object(Objects.id_bhvInfTimedSwitch, swMdl, swSpot.x, swSpot.y + 8, swSpot.z, function(o)
        o.oBehParams        = swId
        o.oBehParams2ndByte = math.max(5, math.floor(durTicks / 30))
        o.oHomeX            = starId
        Objects.track_local_obj(o, "switch")
    end)

    for _, tb in ipairs(timedBlocks) do
        if not helpers.can_spawn_local() then break end
        spawn_non_sync_object(Objects.id_bhvInfTimedBlock, Objects.E_MODEL_INF_BLOCK, tb.x, tb.y, tb.z, function(o)
            o.oBehParams    = swId
            o.oHomeX        = 1.05
            o.oHomeY        = 0.95
            o.oHomeZ        = 1.05
            o.oFaceAngleYaw = tb.yaw
            o.oMoveAngleYaw = tb.yaw
            obj_scale_xyz(o, 1.05, 0.95, 1.05)
            Objects.configure_surface_obj(o, "block", Objects.SURF_DEFAULT, Objects.MAT_ICE, 265, 265, "tblock")
        end)
    end

    local mdl = alreadyGot and E_MODEL_TRANSPARENT_STAR or E_MODEL_STAR
    spawn_non_sync_object(Objects.id_bhvInfTimedStar, mdl, starX, starY, starZ, function(o)
        o.oBehParams        = starId
        o.oBehParams2ndByte = swId
        o.oHomeX            = starX
        o.oHomeY            = starY
        o.oHomeZ            = starZ
        Objects.track_local_obj(o, "star")
    end)

    M.activeMeta.hasTimedSwitch = true
    M.activeMeta.timedVariant   = variant
    return { x = starX, y = starY, z = starZ, label = label }
end

-- ============================================================
-- 7) MINI-JEFE EN SU BASTION + DIALOGO PROPIO + MUSICA DE BOSS
-- ============================================================
local function reserve_mini_boss(ctx, helpers, objRng, biome, starId)
    -- Prioridad 1: usar el Bastion del Soberano construido por topologies.lua
    local arena = helpers.get_boss_arena()
    if not arena then
        -- Respaldo: levantar un Bastion dedicado en un espacio abierto
        local spot = helpers.pick_wide_flat_spot(460, true, 1050)
        if not spot then return nil end
        local bYaw = PRNGMod.wrap_s16(atan2s(-spot.z, -spot.x))
        Setpieces.spawn_boss_bastion(ctx, spot.x, spot.y + 18, spot.z, bYaw, { compact = true, thick = 1.6 })
        arena = { x = spot.x, y = spot.y + 18, z = spot.z, radius = 480, yaw = bYaw, label = "Bastion del Soberano" }
    end

    local pref = biome and biome.archetypeBias and biome.archetypeBias.boss or nil
    local pool = { "king_bobomb", "whomp_king", "big_bully" }
    local chosenId = (pref and BOSS_DEFS[pref] and objRng:chance(0.65)) and pref or objRng:pick(pool)
    local def = BOSS_DEFS[chosenId] or BOSS_DEFS.king_bobomb

    if not def.getBhv() or not def.getModel() then
        for _, altId in ipairs(pool) do
            local alt = BOSS_DEFS[altId]
            if alt.getBhv() and alt.getModel() then def = alt; break end
        end
    end
    if not def.getBhv() or not def.getModel() then return nil end

    -- Stand-in visual local antes de iniciar la pelea (abre dialogo DJUI sin softlock vanilla)
    local standIn = spawn_non_sync_object(Objects.id_bhvInfWater, def.getModel(), arena.x, arena.y + 10, arena.z, function(o)
        o.oHomeY        = arena.y + 10
        o.oFaceAngleYaw = PRNGMod.wrap_s16(arena.yaw or 0)
        o.oMoveAngleYaw = o.oFaceAngleYaw
        safe_set_anim(o, def.animKey, def.animIdx)
        Objects.track_local_obj(o, "boss_intro")
    end)

    M.pendingBoss = {
        def        = def,
        starId     = starId,
        x          = arena.x,
        y          = arena.y + 10,
        z          = arena.z,
        homeY      = arena.y,
        yaw        = arena.yaw or 0,
        arenaRad   = math.max(460, arena.radius or 500),
        phase      = "intro", -- "intro" -> "dialog" -> "fighting" -> "defeated"
        standInObj = standIn,
        seenAlive  = false,
    }
    M.activeMeta.hasBoss  = true
    M.activeMeta.bossName = def.name
    return { x = arena.x, y = arena.y + 190, z = arena.z, label = "Soberano: " .. def.name }
end

-- Detecta cuando Mario sube al Bastion para iniciar el dialogo propio del jefe
function M.check_boss_intro_trigger(m)
    local b = M.pendingBoss
    if not b or b.phase ~= "intro" or not m then return nil end

    if b.standInObj and b.standInObj.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
        local dx = m.pos.x - b.standInObj.oPosX
        local dz = m.pos.z - b.standInObj.oPosZ
        b.standInObj.oFaceAngleYaw = PRNGMod.wrap_s16(atan2s(dz, dx))
        b.standInObj.oMoveAngleYaw = b.standInObj.oFaceAngleYaw
    end

    local d  = dist2d(m.pos.x, m.pos.z, b.x, b.z)
    local dy = math.abs(m.pos.y - b.homeY)
    if d <= 520 and dy <= 210 then
        b.phase = "dialog"
        return {
            speaker     = b.def.name,
            roleTag     = b.def.roleTag,
            roleRgb     = b.def.roleRgb,
            lines       = b.def.introLines,
            targetObj   = b.standInObj,
            isBossIntro = true,
        }
    end
    return nil
end

-- Llamado al cerrar el dialogo introductorio del jefe: inicia SEQ_EVENT_BOSS y spawnea el jefe activo
function M.start_boss_fight()
    local b = M.pendingBoss
    if not b or b.phase == "fighting" or b.phase == "defeated" then return end

    b.phase = "fighting"
    if b.standInObj and b.standInObj.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
        obj_mark_for_deletion(b.standInObj)
        b.standInObj = nil
    end

    -- Soundtrack oficial de pelea contra jefe
    if play_secondary_music and SEQ_EVENT_BOSS then
        pcall(play_secondary_music, SEQ_EVENT_BOSS, 0, 75, 20)
        bossMusicActive = true
    end

    if network_is_server() then
        local bhv = b.def.getBhv()
        local mdl = b.def.getModel()
        if bhv and mdl then
            spawn_sync_object(bhv, mdl, b.x, b.y, b.z, function(o)
                o.oHomeX = b.x
                o.oHomeY = b.y
                o.oHomeZ = b.z
                o.oFaceAngleYaw = PRNGMod.wrap_s16(b.yaw or 0)
                o.oMoveAngleYaw = o.oFaceAngleYaw
                o.oBehParams = 0
                o.oBehParams2ndByte = 0
                if b.def.fightAct and b.def.fightAct > 0 then
                    o.oAction = b.def.fightAct
                end
            end)
        end
    end
end

function M.clear_sync_archetypes()
    if not network_is_server() then return end
    local bhvs = {
        id_bhvCannon, id_bhvCannonBarrel,
        id_bhvBlueCoinSwitch, id_bhvHiddenBlueCoin,
    }
    for _, def in pairs(BOSS_DEFS) do
        table.insert(bhvs, def.getBhv())
    end
    for _, bhv in ipairs(bhvs) do
        if bhv then
            local o = obj_get_first_with_behavior_id(bhv)
            while o ~= nil do
                local nxt = obj_get_next_with_same_behavior_id(o)
                obj_mark_for_deletion(o)
                o = nxt
            end
        end
    end
end

function M.spawn_sync_archetypes()
    if not network_is_server() then return end

    -- 1) Cajas de gorras vanilla (tamano 2.0 real)
    for _, cb in ipairs(M.pendingCapBoxes) do
        if id_bhvExclamationBox and E_MODEL_EXCLAMATION_BOX then
            spawn_sync_object(id_bhvExclamationBox, E_MODEL_EXCLAMATION_BOX, cb.x, cb.y + 185, cb.z, function(o)
                o.oBehParams2ndByte = cb.capType
                o.oBehParams        = (cb.capType << 16)
                o.oAnimState        = cb.capType
            end)
        end
    end

    -- 2) Canones vanilla abiertos
    for _, cn in ipairs(M.pendingCannons) do
        if id_bhvCannon and E_MODEL_CANNON_BASE then
            spawn_sync_object(id_bhvCannon, E_MODEL_CANNON_BASE, cn.x, cn.y, cn.z, function(o)
                o.oFaceAngleYaw = cn.yaw
                o.oMoveAngleYaw = cn.yaw
                o.oBehParams    = 0
                o.oBehParams2ndByte = 0
            end)
        end
    end

    -- 3) Interruptor Azul vanilla + monedas azules ocultas separadas
    if M.pendingBlueSwitch and id_bhvBlueCoinSwitch and id_bhvHiddenBlueCoin then
        local bs = M.pendingBlueSwitch
        spawn_sync_object(id_bhvBlueCoinSwitch, E_MODEL_PURPLE_SWITCH, bs.x, bs.y, bs.z, function(o)
            o.oBehParams = 0
        end)
        for _, c in ipairs(bs.coins) do
            spawn_sync_object(id_bhvHiddenBlueCoin, E_MODEL_BLUE_COIN, c.x, c.y, c.z, function(o)
                o.oBehParams = 0
            end)
        end
    end

    -- 4) Peligros de pasillo blindado (Metal Cap)
    for _, hz in ipairs(M.pendingHazards) do
        if hz.kind == "amp" and id_bhvCirclingAmp and E_MODEL_AMP then
            spawn_sync_object(id_bhvCirclingAmp, E_MODEL_AMP, hz.x, hz.y, hz.z, function(o)
                o.oHomeX = hz.x; o.oHomeY = hz.y; o.oHomeZ = hz.z
            end)
        elseif hz.kind == "flame" and id_bhvFlame and E_MODEL_RED_FLAME then
            spawn_sync_object(id_bhvFlame, E_MODEL_RED_FLAME, hz.x, hz.y, hz.z, function(_) end)
        end
    end
end

-- Vigila pelea contra jefe: suprime dialogos del Castillo y estrellas vanilla, detecta victoria y apaga musica
function M.update_boss_watch(m, onBossDefeatedFn)
    local vanillaStarBhvs = { id_bhvStar, id_bhvStarSpawnCoordinates, id_bhvSpawnedStar, id_bhvSpawnedStarNoLevelExit }
    for _, vBhv in ipairs(vanillaStarBhvs) do
        if vBhv then
            local st = obj_get_first_with_behavior_id(vBhv)
            while st ~= nil do
                local nxt = obj_get_next_with_same_behavior_id(st)
                obj_mark_for_deletion(st)
                st = nxt
            end
        end
    end

    local b = M.pendingBoss
    if not b or b.phase ~= "fighting" then return end

    local bhv = b.def.getBhv()
    if not bhv then return end

    local bossObj = obj_get_first_with_behavior_id(bhv)
    if bossObj ~= nil and bossObj.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
        b.seenAlive = true

        -- Evitar que King Bob-omb o Whomp King caigan jamas en su dialogo vanilla del Castillo
        if b.def.introAct >= 0 and bossObj.oAction == b.def.introAct then
            bossObj.oAction = b.def.fightAct
        end

        local isDefeatAct = b.def.defeatActs[bossObj.oAction] == true
        local fellOff     = (bossObj.oPosY < (b.homeY - 290))
        local bullyOut    = (b.def.id == "big_bully") and (dist2d(bossObj.oPosX, bossObj.oPosZ, b.x, b.z) > (b.arenaRad + 220))
        local zeroHealth  = (b.def.id ~= "big_bully") and (bossObj.oHealth ~= nil and bossObj.oHealth <= 0)

        if isDefeatAct or fellOff or bullyOut or zeroHealth then
            b.phase = "defeated"
            M.stop_boss_music()
            spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, bossObj.oPosX, bossObj.oPosY + 80, bossObj.oPosZ, function(_) end)
            obj_mark_for_deletion(bossObj)
            if onBossDefeatedFn then
                onBossDefeatedFn(m, b)
            end
        end
    elseif b.seenAlive then
        b.phase = "defeated"
        M.stop_boss_music()
        if onBossDefeatedFn then
            onBossDefeatedFn(m, b)
        end
    end
end

function M.mark_boss_defeated_remote()
    if M.pendingBoss then
        M.pendingBoss.phase = "defeated"
        if M.pendingBoss.standInObj and M.pendingBoss.standInObj.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
            obj_mark_for_deletion(M.pendingBoss.standInObj)
            M.pendingBoss.standInObj = nil
        end
    end
    M.stop_boss_music()
end

-- ============================================================
-- ORQUESTACION DE ARQUETIPOS POR SEMILLA
-- ============================================================
function M.build_seed_archetypes(ctx, helpers, objRng, biome, baseMat, waterY, reservedSlots, hasStarFn, opts)
    M.reset()
    opts = opts or {}
    local placed = {}

    -- Interruptor de Monedas Azules vanilla (~58% de las semillas)
    local blueSwitchCoins = 0
    if objRng:chance(0.58) then
        blueSwitchCoins = M.build_blue_coin_switch(helpers, objRng)
    end

    if reservedSlots.capStarId then
        local spot = build_cap_route(ctx, helpers, objRng, biome, baseMat, waterY, reservedSlots.capStarId, hasStarFn(reservedSlots.capStarId), opts.forcedCap)
        if spot then placed[reservedSlots.capStarId] = spot end
    end

    if reservedSlots.cannonStarId then
        local spot = build_cannon_route(ctx, helpers, objRng, biome, reservedSlots.cannonStarId, hasStarFn(reservedSlots.cannonStarId))
        if spot then placed[reservedSlots.cannonStarId] = spot end
    end

    if reservedSlots.timedStarId then
        local spot = build_timed_star(ctx, helpers, objRng, reservedSlots.timedStarId, hasStarFn(reservedSlots.timedStarId))
        if spot then placed[reservedSlots.timedStarId] = spot end
    end

    if reservedSlots.bossStarId then
        local spot = reserve_mini_boss(ctx, helpers, objRng, biome, reservedSlots.bossStarId)
        if spot then placed[reservedSlots.bossStarId] = spot end
    end

    return placed, blueSwitchCoins, M.activeMeta
end

return M
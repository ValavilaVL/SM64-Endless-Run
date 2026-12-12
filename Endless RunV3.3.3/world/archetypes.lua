-- world/archetypes.lua
-- Arquetipos vanilla redisenados (Fase 3.6):
-- Canones empotrados en inf_cannon_pit, Wing Cap muy alto y lejano, Vanish Cap dinamico
-- (4 variantes a 2900..5200u), Metal Cap (fosa/viento/peligro), Interruptor Azul con
-- E_MODEL_BLUE_COIN_SWITCH, Interruptor Temporal calibrado a velocidad real de Mario,
-- Rey Bob-omb sin duplicacion, Rey Whomp gigante variable y Gran Bully anti-suicidio.

local M = {}

local PRNGMod   = nil
local Objects   = nil
local Setpieces = nil

local CAP_LABELS = {
    [0] = "Vuelo de Wing Cap",
    [1] = "Prueba de Metal Cap",
    [2] = "Prueba de Vanish Cap",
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
        id           = "king_bobomb",
        name         = "Rey Bob-omb",
        roleTag      = "SOBERANO",
        roleRgb      = { 255, 120, 95 },
        getBhv       = function() return Objects.id_bhvInfKingBobomb end,
        getModel     = function() return E_MODEL_KING_BOBOMB end,
        animKeys     = { "king_bobomb_seg5_anims_0500fe30" },
        animIdx      = 5,
        standInScale = 1.0,
        introLines   = {
            "Asi que otro errante de la Periferia viene a reclamar este fragmento...",
            "Este bastion ya me pertenece. Si quieres mi estrella, tendras que agarrarme por la espalda y derribarme tres veces!",
        },
        defeatBanner = "REY BOB-OMB DERROTADO! SALTA POR LA ESTRELLA",
    },
    whomp_king = {
        id           = "whomp_king",
        name         = "Rey Whomp",
        roleTag      = "SOBERANO",
        roleRgb      = { 195, 205, 225 },
        getBhv       = function() return id_bhvWhompKingBoss end,
        getModel     = function() return E_MODEL_WHOMP end,
        animKeys     = { "whomp_seg6_anims_06020a04" },
        animIdx      = 0,
        fightAct     = 2,
        introAct     = 1,
        defeatActs   = { [8] = true },
        introLines   = {
            "Me arrojaron a esta realidad olvidada para levantar sus murallas... ahora mando yo!",
            "Demuestra si resistes mi peso antes de atreverte a reclamar la estrella de este bastion!",
        },
        defeatBanner = "REY WHOMP DERROTADO! SALTA POR LA ESTRELLA",
    },
    big_bully = {
        id           = "big_bully",
        name         = "Gran Bully",
        roleTag      = "SOBERANO",
        roleRgb      = { 255, 165, 80 },
        getBhv       = function() return id_bhvBigBully end,
        getModel     = function() return E_MODEL_BULLY_BOSS or E_MODEL_BULLY end,
        animKeys     = { "bully_seg5_anims_0500470c" },
        animIdx      = 0,
        standInScale = 2.0,
        fightAct     = 0,
        introAct     = -1,
        defeatActs   = { [3] = true, [101] = true },
        introLines   = {
            "Nadie cruza mi arena sin salir volando directo al foso!",
            "Si de verdad eres digno de sellar esta semilla, empujame fuera del borde tu mismo!",
        },
        defeatBanner = "GRAN BULLY DERROTADO! SALTA POR LA ESTRELLA",
    },
}

local switchIdSeq     = 0
local kingBobombSeq   = 0
local bossMusicActive = false

M.pendingCapBoxes   = {} -- { x, y, z, capType }
M.pendingCannons    = {} -- { x, y, z, yaw } (empotrados dentro de inf_cannon_pit)
M.pendingBlueSwitch = nil -- { x, y, z, coins = { {x,y,z}, ... } }
M.pendingHazards    = {} -- { kind, x, y, z }
M.pendingBoss       = nil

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
    bossScale      = nil,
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
        if stop_secondary_music then pcall(stop_secondary_music, 25) end
    end
end

function M.reset()
    M.stop_boss_music()
    switchIdSeq         = 0
    kingBobombSeq       = 0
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
        bossScale      = nil,
    }
end

local function dist2d(ax, az, bx, bz)
    local dx, dz = bx - ax, bz - az
    return math.sqrt(dx * dx + dz * dz)
end

-- Permite a setpieces.lua (ej. Altar Sellado) encolar cajas de gorras vanilla
function M.queue_cap_box(x, y, z, capType)
    table.insert(M.pendingCapBoxes, { x = x, y = y, z = z, capType = capType })
end

-- Instala bunker con hueco abierto inf_cannon_pit + canon vanilla empotrado a +60u bajo el brocal (+170u)
function M.can_place_cannon_at(x, z, helpers)
    -- 1) Nunca cerca de otro canon (evita doble bunker pegado)
    for _, cn in ipairs(M.pendingCannons) do
        if dist2d(x, z, cn.x, cn.z) < 1200 then
            return false
        end
    end
    -- 2) Nunca dentro ni en el borde de la arena del jefe
    local arena = helpers and helpers.get_boss_arena and helpers.get_boss_arena() or nil
    if arena then
        local safeR = (arena.radius or 1300) + 820
        if dist2d(x, z, arena.x, arena.z) < safeR then
            return false
        end
    end
    return true
end

-- Instala bunker con hueco abierto inf_cannon_pit + canon vanilla empotrado a +60u bajo el brocal (+170u)
function M.place_recessed_cannon(ctx, x, y, z, yaw, baseMat, helpers, skipSpacingCheck)
    if (not skipSpacingCheck) and (not M.can_place_cannon_at(x, z, helpers)) then
        return false
    end
    local mat = (baseMat == Objects.MAT_ICE and 2) or (baseMat == Objects.MAT_SAND and 3)
        or (baseMat == Objects.MAT_LAVA and 4) or (baseMat == Objects.MAT_STONE and 1) or 0
    local aimYaw = PRNGMod.wrap_s16(yaw or 0)
    if ctx.spawn_cannon_pit then
        ctx.spawn_cannon_pit(x, y - 2, z, aimYaw, mat)
    elseif Objects.E_MODEL_INF_CANNON_PIT and Objects.E_MODEL_INF_CANNON_PIT ~= E_MODEL_NONE then
        spawn_non_sync_object(Objects.id_bhvInfCannonPit, Objects.E_MODEL_INF_CANNON_PIT, x, y - 2, z, function(o)
            o.oFaceAngleYaw = aimYaw
            o.oMoveAngleYaw = aimYaw
            Objects.configure_surface_obj(o, "cannon_pit", Objects.SURF_DEFAULT, mat, 520, 520, "cannon_pit")
        end)
    end
    table.insert(M.pendingCannons, { x = x, y = y + 60, z = z, yaw = aimYaw })
    return true
end

local function place_recessed_cannon(ctx, x, y, z, yaw, baseMat, helpers)
    return M.place_recessed_cannon(ctx, x, y, z, yaw, baseMat, helpers, false)
end

local function spawn_coin_ring(helpers, cx, cy, cz, radius, yaw, count, isBlue)
    local _, _, rx, rz = Setpieces.basis_from_yaw(yaw)
    local n = count or 5
    for i = 0, n - 1 do
        if not helpers.can_spawn_local() then break end
        local ang = (i / n) * math.pi * 2.0
        local dx  = math.cos(ang) * radius
        local dy  = math.sin(ang) * radius
        helpers.spawn_coin_direct(cx + rx * dx, cy + dy, cz + rz * dx, isBlue == true)
    end
end

local function spawn_vanish_cage(px, py, pz, pyaw, sx, sy, style)
    spawn_non_sync_object(Objects.id_bhvInfVanishCage, Objects.E_MODEL_INF_CAGE, px, py, pz, function(o)
        o.oFaceAngleYaw = PRNGMod.wrap_s16(pyaw)
        o.oMoveAngleYaw = o.oFaceAngleYaw
        o.oAnimState    = style
        obj_scale_xyz(o, sx or 1.0, sy or 1.0, 1.0)
        Objects.configure_surface_obj(o, "cage", Objects.SURF_DEFAULT, style, 250 * (sx or 1.0), 32, "cage")
    end)
end

-- ============================================================
-- 1) VANISH CAP DINAMICO Y LEJOS (2,900..5,200u, 4 VARIANTES) (#13)
-- ============================================================
local function pick_far_vanish_box(helpers, tx, ty, tz)
    local boxSpot = helpers.pick_spot_at_distance(tx, ty, tz, 3100, 5200, 780)
    if not boxSpot then boxSpot = helpers.pick_spot_at_distance(tx, ty, tz, 2300, 5800, 900) end
    if not boxSpot then boxSpot = helpers.pick_spot_at_distance(tx, ty, tz, 1650, 6400, 1100) end
    return boxSpot
end

local function build_vanish_route(ctx, helpers, objRng, baseMat, waterY, starId, alreadyGot)
    local variants = { "colossal_barrier", "wallkick_vanish_shaft", "camo_mountain_vault" }
    if waterY ~= nil then
        table.insert(variants, "underwater_grate")
    end
    for i = #variants, 2, -1 do
        local j = objRng:int(1, i)
        variants[i], variants[j] = variants[j], variants[i]
    end

    for _, variant in ipairs(variants) do
        -- A) REJA SUBMARINA BAJO EL AGUA
        if variant == "underwater_grate" and waterY ~= nil then
            local subSpot = helpers.pick_deep_spot(waterY)
            if subSpot then
                local boxSpot = helpers.pick_spot_at_distance(subSpot.x, waterY, subSpot.z, 2600, 4800, 680)
                if not boxSpot then boxSpot = helpers.pick_dry_spot(155, 1100) end
                if boxSpot then
                    M.queue_cap_box(boxSpot.x, boxSpot.y, boxSpot.z, Objects.CAP_VANISH)
                    local yaw = PRNGMod.wrap_s16(atan2s(boxSpot.z - subSpot.z, boxSpot.x - subSpot.x))
                    local fx, fz = Setpieces.dir_from_yaw(yaw)
                    local cx, cy, cz = subSpot.x, subSpot.y, subSpot.z
                    if ctx.spawn_mountain_cave then
                        ctx.spawn_mountain_cave(cx, cy, cz, 1.20, 1.15, 1.20, yaw, 1)
                    else
                        ctx.spawn_block(cx, cy + 480, cz, 1.5, 0.8, 1.5, yaw, nil, Objects.MAT_STONE)
                    end
                    spawn_vanish_cage(cx + fx * 425, cy, cz + fz * 425, yaw, 1.65, 1.15, Objects.CAGE_BARS)
                    local starY = cy + 175
                    helpers.spawn_physical_star(starId, cx, starY, cz, "Gruta Sumergida (Vanish)", alreadyGot)
                    M.activeMeta.hasCapRoute = true; M.activeMeta.capType = Objects.CAP_VANISH
                    M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_VANISH]; M.activeMeta.capVariant = variant
                    return { x = cx, y = starY, z = cz, label = "Gruta Sumergida (Vanish)" }
                end
            end

        -- B) POZO DE WALL-KICK CON BARRERA DE CRISTAL AL FINAL (SALTAR PAREDES CON VANISH CAP)
        elseif variant == "wallkick_vanish_shaft" then
            local spot = helpers.pick_wide_flat_spot(460, true, 1200)
            if spot then
                local boxSpot = pick_far_vanish_box(helpers, spot.x, spot.y, spot.z)
                if boxSpot then
                    local yaw = PRNGMod.wrap_s16(atan2s(spot.z - boxSpot.z, spot.x - boxSpot.x))
                    local fx, fz, rx, rz, _, rightYaw = Setpieces.basis_from_yaw(yaw)
                    local topY, ex, ez = Setpieces.spawn_stone_wallkick_shaft(ctx, spot.x, spot.y, spot.z, yaw, 2.05, 380)
                    if Setpieces.in_arena_bounds(ex, ez, 520) then
                        M.queue_cap_box(boxSpot.x, boxSpot.y, boxSpot.z, Objects.CAP_VANISH)
                        -- Camara acristalada alta arriba del pozo (imposible saltar por encima)
                        ctx.spawn_wall(ex + fx * 305, topY, ez + fz * 305, 1.32, 1.35, 0.70, yaw, nil, Objects.MAT_STONE)
                        ctx.spawn_wall(ex + rx * 305, topY, ez + rz * 305, 1.32, 1.35, 0.70, rightYaw, nil, Objects.MAT_STONE)
                        ctx.spawn_wall(ex - rx * 305, topY, ez - rz * 305, 1.32, 1.35, 0.70, rightYaw, nil, Objects.MAT_STONE)
                        ctx.spawn_block(ex, topY + 675, ez, 1.45, 0.85, 1.45, yaw, nil, Objects.MAT_STONE)
                        spawn_vanish_cage(ex - fx * 305, topY, ez - fz * 305, yaw, 1.30, 1.35, Objects.CAGE_GLASS)
                        local starY = topY + 205
                        helpers.spawn_physical_star(starId, ex, starY, ez, "Pozo Acristalado (Vanish)", alreadyGot)
                        M.activeMeta.hasCapRoute = true; M.activeMeta.capType = Objects.CAP_VANISH
                        M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_VANISH]; M.activeMeta.capVariant = variant
                        return { x = ex, y = starY, z = ez, label = "Pozo Acristalado (Vanish)" }
                    end
                end
            end

        -- C) BARRERA COLOSAL DE REJA (1,300u DE ALTO, IMPOSIBLE DE SALTAR POR ARRIBA)
        elseif variant == "colossal_barrier" then
            local spot = helpers.pick_wide_flat_spot(460, true, 1200)
            if spot then
                local boxSpot = pick_far_vanish_box(helpers, spot.x, spot.y, spot.z)
                if boxSpot then
                    local yaw = PRNGMod.wrap_s16(atan2s(spot.z - boxSpot.z, spot.x - boxSpot.x))
                    local fx, fz, rx, rz, _, rightYaw = Setpieces.basis_from_yaw(yaw)
                    local endX, endZ = spot.x + fx * 1150, spot.z + fz * 1150
                    if Setpieces.in_arena_bounds(endX, endZ, 620)
                       and ctx.is_space_clear(endX, spot.y, endZ, 440, -220, 420) then
                        M.queue_cap_box(boxSpot.x, boxSpot.y, boxSpot.z, Objects.CAP_VANISH)
                        -- Pasarela sobre vacio/acantilado cortada por una reja monumental de 1300u de altura con pilares laterales
                        Setpieces.connect_bridge(ctx, spot.x + fx * 220, spot.y, spot.z + fz * 220, endX - fx * 220, spot.y, endZ - fz * 220, 440)
                        ctx.spawn_octa(endX, spot.y, endZ, 1.65, 2.8, yaw, nil, Objects.MAT_STONE)

                        local midX, midZ = spot.x + fx * 540, spot.z + fz * 540
                        ctx.spawn_pillar(midX + rx * 320, spot.y - 60, midZ + rz * 320, 1.05, 2.30, yaw, nil, Objects.MAT_STONE)
                        ctx.spawn_pillar(midX - rx * 320, spot.y - 60, midZ - rz * 320, 1.05, 2.30, yaw, nil, Objects.MAT_STONE)
                        ctx.spawn_block(midX, spot.y + 1310, midZ, 1.80, 0.90, 0.70, yaw, nil, Objects.MAT_STONE)
                        spawn_vanish_cage(midX, spot.y, midZ, yaw, 1.35, 2.60, Objects.CAGE_BARS)
                        ctx.queue_enemy(spot.x + fx * 320, spot.y, spot.z + fz * 320, 1.4, "ground")

                        local starY = spot.y + 195
                        helpers.spawn_physical_star(starId, endX, starY, endZ, "Puerta Colosal (Vanish)", alreadyGot)
                        M.activeMeta.hasCapRoute = true; M.activeMeta.capType = Objects.CAP_VANISH
                        M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_VANISH]; M.activeMeta.capVariant = variant
                        return { x = endX, y = starY, z = endZ, label = "Puerta Colosal (Vanish)" }
                    end
                end
            end

        -- D) GRUTA CAMUFLADA EN ROCA/MONTANA + ENEMIGOS CUSTODIOS
        else
            local spot = helpers.pick_wide_flat_spot(460, true, 1200)
            if spot then
                local boxSpot = pick_far_vanish_box(helpers, spot.x, spot.y, spot.z)
                if boxSpot then
                    M.queue_cap_box(boxSpot.x, boxSpot.y, boxSpot.z, Objects.CAP_VANISH)
                    local yaw = PRNGMod.wrap_s16(atan2s(boxSpot.z - spot.z, boxSpot.x - spot.x))
                    local fx, fz, rx, rz = Setpieces.basis_from_yaw(yaw)
                    local cx, cy, cz = spot.x, spot.y, spot.z
                    local caveMat = (baseMat == Objects.MAT_ICE and 2) or (baseMat == Objects.MAT_SAND and 3) or (baseMat == Objects.MAT_STONE and 1) or 0
                    if ctx.spawn_mountain_cave then
                        ctx.spawn_mountain_cave(cx, cy, cz, 1.15, 1.15, 1.15, yaw, caveMat)
                    else
                        ctx.spawn_block(cx, cy + 480, cz, 1.6, 0.9, 1.6, yaw, nil, baseMat or Objects.MAT_STONE)
                    end
                    spawn_non_sync_object(Objects.id_bhvInfVanishWall, Objects.E_MODEL_INF_WALL, cx + fx * 410, cy, cz + fz * 410, function(o)
                        o.oBehParams    = 1 -- Camuflaje puro con el entorno
                        o.oFaceAngleYaw = yaw
                        o.oMoveAngleYaw = yaw
                        obj_scale_xyz(o, 1.55, 1.10, 0.70)
                        Objects.configure_surface_obj(o, "wall", Objects.SURF_DEFAULT, baseMat or Objects.MAT_STONE, 390, 35, "vanish")
                    end)
                    for k = 1, 3 do
                        if helpers.can_spawn_local() then
                            helpers.spawn_coin_direct(cx + fx * (490 + k * 115), cy + 85, cz + fz * (490 + k * 115), false)
                        end
                    end
                    ctx.queue_enemy(cx + fx * 580 + rx * 160, cy, cz + fz * 580 + rz * 160, 1.4, "ground")
                    ctx.queue_enemy(cx + fx * 580 - rx * 160, cy, cz + fz * 580 - rz * 160, 1.4, "ground")

                    local starY = cy + 185
                    helpers.spawn_physical_star(starId, cx, starY, cz, "Gruta Ilusoria (Vanish)", alreadyGot)
                    M.activeMeta.hasCapRoute = true; M.activeMeta.capType = Objects.CAP_VANISH
                    M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_VANISH]; M.activeMeta.capVariant = "camo_mountain_vault"
                    return { x = cx, y = starY, z = cz, label = "Gruta Ilusoria (Vanish)" }
                end
            end
        end
    end
    return nil
end

-- ============================================================
-- 2) METAL CAP (FOSA ABISAL / CORREDOR DE VIENTO / PASILLO BLINDADO)
-- ============================================================
local function build_metal_route(ctx, helpers, objRng, waterY, starId, alreadyGot)
    local deepSpot = (waterY ~= nil) and helpers.pick_deep_spot(waterY) or nil
    if deepSpot then
        local boxSpot = helpers.pick_dry_spot(155, 900)
        if boxSpot then
            M.queue_cap_box(boxSpot.x, boxSpot.y, boxSpot.z, Objects.CAP_METAL)
            local starY = deepSpot.y + 140
            helpers.spawn_physical_star(starId, deepSpot.x, starY, deepSpot.z, "Fosa Abisal (Metal Cap)", alreadyGot)
            if helpers.can_spawn_local() then
                helpers.spawn_coin_direct(deepSpot.x + 210, starY, deepSpot.z, true)
                helpers.spawn_coin_direct(deepSpot.x - 210, starY, deepSpot.z, true)
            end
            M.activeMeta.hasCapRoute = true; M.activeMeta.capType = Objects.CAP_METAL
            M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_METAL]; M.activeMeta.capVariant = "deep_water"
            return { x = deepSpot.x, y = starY, z = deepSpot.z, label = "Fosa Abisal (Metal Cap)" }
        end
    end

    local anchor = helpers.pick_flat_spot(160, true, 900)
    if not anchor then return nil end

    local variant = objRng:chance(0.62) and "wind_corridor" or "hazard_gauntlet"
    for _ = 1, 10 do
        local yaw = PRNGMod.wrap_s16(objRng:int(-32768, 32767))
        local fx, fz, rx, rz, _, rightYaw = Setpieces.basis_from_yaw(yaw)
        local corrLen = 1480
        local startX, startZ = anchor.x + fx * 360, anchor.z + fz * 360
        local midX, midZ     = startX + fx * (corrLen * 0.5), startZ + fz * (corrLen * 0.5)
        local endX, endZ     = startX + fx * (corrLen + 320), startZ + fz * (corrLen + 320)
        local y              = anchor.y

        if Setpieces.in_arena_bounds(endX, endZ, 680)
           and ctx.is_space_clear(midX, y, midZ, 400, -180, 280)
           and ctx.is_space_clear(endX, y, endZ, 420, -200, 280) then
            local boxSpot = helpers.pick_spot_at_distance(anchor.x, anchor.y, anchor.z, 1100, 2200, 420) or anchor
            M.queue_cap_box(boxSpot.x, boxSpot.y, boxSpot.z, Objects.CAP_METAL)
            Setpieces.connect_bridge(ctx, anchor.x + fx * 220, y, anchor.z + fz * 220, endX - fx * 220, y, endZ - fz * 220, 440)
            ctx.spawn_octa(endX, y, endZ, 1.55, 2.8, yaw, nil, Objects.MAT_STONE)

            if variant == "wind_corridor" then
                ctx.spawn_wall(midX + rx * 245, y, midZ + rz * 245, 2.75, 0.55, 0.55, rightYaw, nil, Objects.MAT_STONE)
                ctx.spawn_wall(midX - rx * 245, y, midZ - rz * 245, 2.75, 0.55, 0.55, rightYaw, nil, Objects.MAT_STONE)
                Objects.add_wind_zone(midX, y, midZ, PRNGMod.wrap_s16(yaw + 0x8000), 460, corrLen + 120, 400, 27.0)
                local starY = y + 195
                helpers.spawn_physical_star(starId, endX, starY, endZ, "Tunel del Vendaval (Metal)", alreadyGot)
                M.activeMeta.hasCapRoute = true; M.activeMeta.capType = Objects.CAP_METAL
                M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_METAL]; M.activeMeta.capVariant = "wind_corridor"
                return { x = endX, y = starY, z = endZ, label = "Tunel del Vendaval (Metal)" }
            else
                for s = 1, 4 do
                    local hx, hz = startX + fx * (s * 300), startZ + fz * (s * 300)
                    table.insert(M.pendingHazards, { kind = "amp",   x = hx, y = y + 95, z = hz })
                    table.insert(M.pendingHazards, { kind = "flame", x = hx + rx * 120, y = y + 25, z = hz + rz * 120 })
                    table.insert(M.pendingHazards, { kind = "flame", x = hx - rx * 120, y = y + 25, z = hz - rz * 120 })
                end
                local starY = y + 195
                helpers.spawn_physical_star(starId, endX, starY, endZ, "Pasillo Blindado (Metal)", alreadyGot)
                M.activeMeta.hasCapRoute = true; M.activeMeta.capType = Objects.CAP_METAL
                M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_METAL]; M.activeMeta.capVariant = "hazard_gauntlet"
                return { x = endX, y = starY, z = endZ, label = "Pasillo Blindado (Metal)" }
            end
        end
    end
    return nil
end

-- ============================================================
-- 3) WING CAP EN ESPACIO AEREO MUY ALTO Y MUY ALEJADO (#2)
-- ============================================================
local function build_wing_route(ctx, helpers, objRng, biome, baseMat, starId, alreadyGot)
    if biome and biome.id == "cuevas" then return nil end

    local launch = helpers.pick_wing_launch()
    if not launch then
        local base = helpers.pick_wide_flat_spot(480, true, 900) or helpers.pick_flat_spot(175, true, 800)
        if not base then return nil end
        launch = { x = base.x, y = base.y, z = base.z, yaw = atan2s(-base.z, -base.x), label = "Lanzadera Aerea", needsCannon = true }
    end

    -- Buscar destino MUY lejano (3,800..6,000u) y MUY alto (+1,300..+2,350u) en espacio aereo despejado
    local target, variant = nil, nil
    local preferSky = objRng:chance(0.68)

    if not preferSky then
        local wfTarget = helpers.pick_wing_target("waterfall_cave", launch.x, launch.z, 2500)
        if wfTarget then
            target, variant = wfTarget, "waterfall_cave"
        end
    end

    if not target then
        for _ = 1, 16 do
            local ang    = PRNGMod.wrap_s16((launch.yaw or 0) + objRng:int(-0x6000, 0x6000))
            local ux, uz = Setpieces.dir_from_yaw(ang)
            local dist   = objRng:range(3850, 5950)
            local dy     = objRng:range(1350, 2300)
            local tx     = launch.x + ux * dist
            local tz     = launch.z + uz * dist
            local ty     = launch.y + dy
            if Setpieces.in_arena_bounds(tx, tz, 900)
               and ctx.is_space_clear(tx, ty, tz, 760, -350, 450) then
                -- Gran isla celeste o cumbre aerea remota
                ctx.spawn_octa(tx, ty, tz, 2.75, 3.2, ang, nil, Objects.MAT_STONE)
                local _, _, rx, rz = Setpieces.basis_from_yaw(ang)
                -- Canon de retorno empotrado mirando de vuelta hacia el centro
                place_recessed_cannon(ctx, tx + rx * 380, ty, tz + rz * 380, PRNGMod.wrap_s16(ang + 0x8000), baseMat, helpers)
                target  = { x = tx, y = ty + 235, z = tz, label = "Santuario del Espacio Aereo (Wing)" }
                variant = "high_airspace"
                break
            end
        end
    end

    if not target then
        target  = helpers.pick_wing_target(nil, launch.x, launch.z, 2200)
        variant = target and target.kind or "high_airspace"
    end
    if not target then return nil end

    -- Caja de Wing Cap en la lanzadera + Canon empotrado separado (520u a un lado) apuntando directo al destino
    local flightYaw = PRNGMod.wrap_s16(atan2s(target.z - launch.z, target.x - launch.x))
    local _, _, lrx, lrz = Setpieces.basis_from_yaw(flightYaw)
    M.queue_cap_box(launch.x, launch.y, launch.z, Objects.CAP_WING)

    -- Siempre colocar canon empotrado si el destino esta alto o el terreno es bajo
    local needCannon = launch.needsCannon or (target.y > launch.y + 180) or objRng:chance(0.75)
    if needCannon then
        local cX, cZ = launch.x + lrx * 560, launch.z + lrz * 560
        local okC, cY = helpers.has_floor_support(cX, launch.y, cZ, 120)
        if not okC then
            cX, cZ = launch.x - lrx * 560, launch.z - lrz * 560
            okC, cY = helpers.has_floor_support(cX, launch.y, cZ, 120)
        end
        if not okC then
            -- Construir pequena plataforma anexa para el bunker del canon sin solapar la caja
            cX, cY, cZ = launch.x + lrx * 640, launch.y, launch.z + lrz * 640
            if Setpieces.in_arena_bounds(cX, cZ, 620) then
                ctx.spawn_octa(cX, cY, cZ, 2.35, 3.0, flightYaw, nil, Objects.MAT_STONE)
                okC = true
            end
        end
        if okC and cY and M.can_place_cannon_at(cX, cZ, helpers) then
            local exactAim = PRNGMod.wrap_s16(atan2s(target.z - cZ, target.x - cX))
            place_recessed_cannon(ctx, cX, cY, cZ, exactAim, baseMat, helpers)
        end
    end

    -- 3 anillos de monedas a gran altitud marcando la ruta aerea real
    local arcTop = math.max(launch.y + 1250, target.y + 420)
    for ring = 1, 3 do
        local t = ring * 0.25
        local rxP = launch.x + (target.x - launch.x) * t
        local rzP = launch.z + (target.z - launch.z) * t
        local ryP = launch.y + (target.y - launch.y) * t + math.sin(t * math.pi) * (arcTop - math.max(launch.y, target.y))
        spawn_coin_ring(helpers, rxP, ryP, rzP, 210, flightYaw, 5, ring == 3)
    end

    helpers.spawn_physical_star(starId, target.x, target.y, target.z, target.label or CAP_LABELS[Objects.CAP_WING], alreadyGot)
    M.activeMeta.hasCapRoute = true; M.activeMeta.capType = Objects.CAP_WING
    M.activeMeta.capTypeName = CAP_NAMES[Objects.CAP_WING]; M.activeMeta.capVariant = variant
    return { x = target.x, y = target.y, z = target.z, label = target.label or CAP_LABELS[Objects.CAP_WING] }
end

local function build_cap_route(ctx, helpers, objRng, biome, baseMat, waterY, starId, alreadyGot, forcedCap)
    if not helpers.can_spawn_local() then return nil end
    local order
    if forcedCap == "wing" then order = { "wing", "vanish", "metal" }
    elseif forcedCap == "metal" then order = { "metal", "vanish", "wing" }
    elseif forcedCap == "vanish" then order = { "vanish", "metal", "wing" }
    else
        local bias = biome and biome.archetypeBias and biome.archetypeBias.cap or nil
        order = { "vanish", "metal", "wing" }
        for i = #order, 2, -1 do
            local j = objRng:int(1, i)
            order[i], order[j] = order[j], order[i]
        end
        if bias and objRng:chance(0.55) then
            for idx, k in ipairs(order) do
                if k == bias then table.remove(order, idx); table.insert(order, 1, bias); break end
            end
        end
    end

    for _, capKind in ipairs(order) do
        local res = nil
        if capKind == "wing" then res = build_wing_route(ctx, helpers, objRng, biome, baseMat, starId, alreadyGot)
        elseif capKind == "metal" then res = build_metal_route(ctx, helpers, objRng, waterY, starId, alreadyGot)
        else res = build_vanish_route(ctx, helpers, objRng, baseMat, waterY, starId, alreadyGot) end
        if res then return res end
    end
    return nil
end

-- ============================================================
-- 4) CANON VANILLA EMPOTRADO (LARGA DISTANCIA + RETORNO / SECTOR) (#1)
-- ============================================================
local function build_cannon_route(ctx, helpers, objRng, biome, baseMat, starId, alreadyGot)
    if not helpers.can_spawn_local() then return nil end
    if biome and biome.archetypeBias and biome.archetypeBias.allowCannon == false then return nil end

    local baseSpot = helpers.pick_wide_flat_spot(460, true, 900) or helpers.pick_flat_spot(190, true, 850)
    if not baseSpot then return nil end

    if not M.can_place_cannon_at(baseSpot.x, baseSpot.z, helpers) then
        baseSpot = helpers.pick_wide_flat_spot(460, true, 1400)
        if not baseSpot or not M.can_place_cannon_at(baseSpot.x, baseSpot.z, helpers) then return nil end
    end

    local isMacroSector = objRng:chance(0.50)

    for _ = 1, 14 do
        local yaw    = PRNGMod.wrap_s16(objRng:int(-32768, 32767))
        local fx, fz, rx, rz = Setpieces.basis_from_yaw(yaw)
        local dist   = objRng:range(2950, 4450)
        local dy     = objRng:range(580, 1250) -- Siempre mas alto que el canon para apuntado limpio
        local tx     = baseSpot.x + fx * dist
        local ty     = baseSpot.y + dy
        local tz     = baseSpot.z + fz * dist

        if Setpieces.in_arena_bounds(tx, tz, 950)
           and ctx.is_space_clear(tx, ty, tz, isMacroSector and 860 or 640, -320, 420) then
            -- Bunker con hueco real + canon vanilla empotrado orientado directo a (tx, tz)
            place_recessed_cannon(ctx, baseSpot.x, baseSpot.y, baseSpot.z, yaw, baseMat, helpers)

            ctx.spawn_octa(tx, ty, tz, 2.85, 3.4, yaw, nil, Objects.MAT_STONE)

            -- Canon de retorno empotrado obligatorio si no hay piso seguro debajo
            local backYaw = PRNGMod.wrap_s16(yaw + 0x8000)
            local needReturn = (not biome) or (biome.grounded ~= true) or (not helpers.has_floor_support(tx, ty - 1100, tz, 50))
            if needReturn then
                place_recessed_cannon(ctx, tx - fx * 380, ty, tz - fz * 380, backYaw, baseMat, helpers)
            end

            -- Anillo guia elevado a mitad del disparo
            spawn_coin_ring(helpers, baseSpot.x + fx * (dist * 0.52), baseSpot.y + dy + 280, baseSpot.z + fz * (dist * 0.52), 205, yaw, 5, false)

            local starX, starY, starZ, label
            if isMacroSector then
                local secX, secZ, secY = tx + rx * 1420, tz + rz * 1420, ty + 180
                if Setpieces.in_arena_bounds(secX, secZ, 740) and ctx.is_space_clear(secX, secY, secZ, 560, -260, 300) then
                    ctx.spawn_block(secX, secY, secZ, 2.35, 3.2, 2.35, yaw, nil, Objects.MAT_STONE)
                    Setpieces.connect_ramp(ctx, tx + rx * 680, ty, tz + rz * 680, secX - rx * 560, secY, secZ - rz * 560, 440)
                    ctx.queue_enemy(tx + fx * 220, ty, tz + fz * 220, 1.4, "ground")
                    ctx.queue_enemy(secX, secY, secZ, 1.4, "ground")
                    ctx.add_detour_spot(tx + fx * 250, ty, tz + fz * 250, 260, true)
                    starX, starY, starZ, label = secX, secY + 215, secZ, "Sector Remoto de Canon"
                else
                    starX, starY, starZ, label = tx + fx * 220, ty + 215, tz + fz * 220, "Isla Remota de Canon"
                end
            else
                ctx.spawn_pillar(tx + fx * 260, ty, tz + fz * 260, 0.95, 0.52, yaw, nil, Objects.MAT_STONE)
                starX, starY, starZ, label = tx + fx * 260, ty + 495, tz + fz * 260, "Isla Remota de Canon"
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
-- 5) INTERRUPTOR DE MONEDAS AZULES VANILLA (MODELO AZUL PURO) (#10)
-- ============================================================
function M.build_blue_coin_switch(helpers, objRng)
    local swSpot = helpers.pick_flat_spot(160, true, 800)
    if not swSpot then return 0 end

    local coins = {}
    local curX, curY, curZ = swSpot.x, swSpot.y, swSpot.z
    local yaw = PRNGMod.wrap_s16(objRng:int(-32768, 32767))
    local wantCount = objRng:int(5, 7)

    for _ = 1, wantCount do
        local placed = false
        for try = 1, 7 do
            local testYaw = PRNGMod.wrap_s16(yaw + (try - 1) * 0x1D00 * ((try % 2 == 0) and 1 or -1))
            local ux, uz  = Setpieces.dir_from_yaw(testYaw)
            local stepD   = objRng:range(380, 520)
            local nx, nz  = curX + ux * stepD, curZ + uz * stepD
            local ok, sy  = helpers.has_floor_support(nx, curY, nz, 60)
            if ok and sy and math.abs(sy - curY) <= 210 and Setpieces.in_arena_bounds(nx, nz, 360) then
                local tooClose = (dist2d(nx, nz, swSpot.x, swSpot.z) < 340)
                if not tooClose then
                    for _, prev in ipairs(coins) do
                        if dist2d(nx, nz, prev.x, prev.z) < 330 then tooClose = true; break end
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

    M.pendingBlueSwitch = { x = swSpot.x, y = swSpot.y, z = swSpot.z, coins = coins }
    M.activeMeta.hasBlueSwitch = true
    M.activeMeta.blueSwitchCnt = #coins
    return #coins * 5
end

-- ============================================================
-- 6) INTERRUPTOR TEMPORAL CALIBRADO A VELOCIDAD REAL DE MARIO (#7)
-- ============================================================
local function build_timed_star(ctx, helpers, objRng, starId, alreadyGot)
    if not helpers.can_spawn_local() then return nil end
    local swSpot = helpers.pick_flat_spot(165, true, 800)
    if not swSpot then return nil end

    local variant = objRng:pick({ "ephemeral_stairs", "long_sprint", "vertical_dash" })
    local starX, starY, starZ, durTicks, label
    local timedBlocks = {}

    if variant == "ephemeral_stairs" then
        -- 7..9 bloques efimeros espaciados para long jump / salto encadenado con margen de 1.5..2.5s
        for _ = 1, 10 do
            local yaw = PRNGMod.wrap_s16(objRng:int(-32768, 32767))
            local curveSign = objRng:chance(0.5) and 1 or -1
            local steps = objRng:int(7, 9)
            local okChain = true
            local cand = {}
            local bx, by, bz, curYaw = swSpot.x, swSpot.y, swSpot.z, yaw
            for s = 1, steps do
                local fx, fz = Setpieces.dir_from_yaw(curYaw)
                local stepD  = (s == 1) and 480 or 585
                local stepH  = 115
                bx, by, bz = bx + fx * stepD, by + stepH, bz + fz * stepD
                if not Setpieces.in_arena_bounds(bx, bz, 600) or not ctx.is_space_clear(bx, by, bz, 290, -140, 240) then
                    okChain = false; break
                end
                table.insert(cand, { x = bx, y = by, z = bz, yaw = curYaw })
                if s % 3 == 0 then curYaw = PRNGMod.wrap_s16(curYaw + curveSign * 0x1600) end
            end
            if okChain then
                timedBlocks = cand
                local last = cand[#cand]
                starX, starY, starZ = last.x, last.y + 195, last.z
                -- ~0.82s por salto encadenado + solo 1.8s de margen de error
                local estSec = (steps * 0.82) + 1.8
                durTicks = math.floor(PRNGMod.clamp_val(estSec, 6.2, 9.8) * 30)
                label = "Escalera Efimera"
                break
            end
        end
    end

    if not starX then
        -- Carrera larga o ascenso exigente (2,600..4,500u) con reloj calibrado al moveset real de Mario
        local targetSpot = helpers.pick_spot_at_distance(swSpot.x, swSpot.y, swSpot.z, 2650, 4550, 950)
        if not targetSpot then
            targetSpot = helpers.pick_spot_at_distance(swSpot.x, swSpot.y, swSpot.z, 1950, 5200, 1050)
        end
        if not targetSpot then return nil end

        local d   = dist2d(swSpot.x, swSpot.z, targetSpot.x, targetSpot.z)
        local dy  = math.max(0, targetSpot.y - swSpot.y)
        local yaw = PRNGMod.wrap_s16(atan2s(targetSpot.z - swSpot.z, targetSpot.x - swSpot.x))

        -- Hasta 4 bloques efimeros formando atajo aereo si hay vacios entre origen y destino
        for k = 1, 4 do
            local t = k / 5.0
            local mx = swSpot.x + (targetSpot.x - swSpot.x) * t
            local my = swSpot.y + (targetSpot.y - swSpot.y) * t + 45
            local mz = swSpot.z + (targetSpot.z - swSpot.z) * t
            if not helpers.has_floor_support(mx, my, mz, 55) then
                table.insert(timedBlocks, { x = mx, y = my, z = mz, yaw = yaw })
            end
        end

        starX, starY, starZ = targetSpot.x, targetSpot.y + 195, targetSpot.z
        -- Mario en long jump/dive recorre ~950..1350u/s; damos 840u/s + penalizacion vertical + 2.0s de margen
        local estSec = (d / 840.0) + (dy / 340.0) + 2.0
        durTicks = math.floor(PRNGMod.clamp_val(estSec, 4.8, 9.8) * 30)
        variant  = (dy >= 340) and "vertical_dash" or "long_sprint"
        label    = (dy >= 340) and "Ascenso Contrarreloj" or "Carrera al Interruptor"
    end

    switchIdSeq = switchIdSeq + 1
    local swId = switchIdSeq

    Objects.timedSwitchData[swId] = {
        starId = starId, label = label:upper(), durationTicks = durTicks,
        previewX = starX, previewY = starY, previewZ = starZ,
    }

    local swMdl = E_MODEL_PURPLE_SWITCH or E_MODEL_METAL_BOX
    spawn_non_sync_object(Objects.id_bhvInfTimedSwitch, swMdl, swSpot.x, swSpot.y + 8, swSpot.z, function(o)
        o.oBehParams        = swId
        o.oBehParams2ndByte = math.max(4, math.floor(durTicks / 30))
        o.oHomeX            = starId
        Objects.track_local_obj(o, "switch")
    end)

    for _, tb in ipairs(timedBlocks) do
        if not helpers.can_spawn_local() then break end
        spawn_non_sync_object(Objects.id_bhvInfTimedBlock, Objects.E_MODEL_INF_BLOCK, tb.x, tb.y, tb.z, function(o)
            o.oBehParams = swId
            o.oHomeX = 1.08; o.oHomeY = 0.95; o.oHomeZ = 1.08
            o.oFaceAngleYaw = tb.yaw; o.oMoveAngleYaw = tb.yaw
            obj_scale_xyz(o, 1.08, 0.95, 1.08)
            Objects.configure_surface_obj(o, "block", Objects.SURF_DEFAULT, Objects.MAT_ICE, 270, 270, "tblock")
        end)
    end

    local mdl = alreadyGot and E_MODEL_TRANSPARENT_STAR or E_MODEL_STAR
    spawn_non_sync_object(Objects.id_bhvInfTimedStar, mdl, starX, starY, starZ, function(o)
        o.oBehParams = starId; o.oBehParams2ndByte = swId
        o.oHomeX = starX; o.oHomeY = starY; o.oHomeZ = starZ
        Objects.track_local_obj(o, "star")
    end)

    M.activeMeta.hasTimedSwitch = true
    M.activeMeta.timedVariant   = variant
    return { x = starX, y = starY, z = starZ, label = label }
end

-- ============================================================
-- 7) MINI-JEFES EN ARENA MONUMENTAL (BOB-OMB / WHOMP GIGANTE / BULLY ANTI-SUICIDIO)
-- ============================================================
local function reserve_mini_boss(ctx, helpers, objRng, biome, starId, forcedBoss, hasMastery)
    local pref     = biome and biome.archetypeBias and biome.archetypeBias.boss or nil
    local pool     = { "king_bobomb", "whomp_king", "big_bully" }
    local chosenId = forcedBoss or ((pref and BOSS_DEFS[pref] and objRng:chance(0.65)) and pref or objRng:pick(pool))
    local def      = BOSS_DEFS[chosenId] or BOSS_DEFS.king_bobomb

    if not def.getBhv() or not def.getModel() then
        for _, altId in ipairs(pool) do
            local alt = BOSS_DEFS[altId]
            if alt.getBhv() and alt.getModel() then def = alt; break end
        end
    end
    if not def.getBhv() or not def.getModel() then return nil end

    local arena = helpers.get_boss_arena()
    if not arena then
        local spot = helpers.pick_wide_flat_spot(480, true, 1200)
        if not spot then return nil end
        local bYaw = PRNGMod.wrap_s16(atan2s(-spot.z, -spot.x))
        arena = Setpieces.spawn_boss_bastion(ctx, objRng, spot.x, spot.y + 40, spot.z, bYaw, {
            allowMountainSummit = false, bossKind = def.id,
        })
    end

    -- Escala dinamica del Rey Whomp: de tamano jefe clasico (1.85x) hasta coloso gigante (3.55x)
    local bossScale = def.standInScale or 1.0
    if def.id == "whomp_king" then
        bossScale = math.floor(objRng:range(1.85, 3.55) * 100) / 100.0
    end

    local standIn = spawn_non_sync_object(Objects.id_bhvInfWater, def.getModel(), arena.x, arena.y + 6, arena.z, function(o)
        o.oHomeY          = arena.y + 6
        o.oFaceAngleYaw   = PRNGMod.wrap_s16(arena.yaw or 0)
        o.oMoveAngleYaw   = o.oFaceAngleYaw
        o.oFaceAnglePitch = 0
        o.oFaceAngleRoll  = 0
        obj_scale(o, bossScale)
        Objects.apply_object_anim(o, def.animKeys, def.animIdx)
        Objects.track_local_obj(o, "boss_intro")
    end)

    M.pendingBoss = {
        def                = def,
        starId             = starId,
        x                  = arena.x,
        y                  = arena.y + 6,
        z                  = arena.z,
        homeY              = arena.y,
        yaw                = arena.yaw or 0,
        arenaRad           = math.max(1080, arena.radius or 1280),
        moatMode           = arena.moatMode or (hasMastery and "water" or "lava"),
        bossScale          = bossScale,
        phase              = "intro",
        standInObj         = standIn,
        seenAlive          = false,
        kingBobombId       = nil,
        lastKnockbackTicks = 0,
    }
    M.activeMeta.hasBoss   = true
    M.activeMeta.bossName  = def.name
    M.activeMeta.bossScale = bossScale
    return { x = arena.x, y = arena.y + 220, z = arena.z, label = "Soberano: " .. def.name }
end

function M.check_boss_intro_trigger(m)
    local b = M.pendingBoss
    if not b or b.phase ~= "intro" or not m then return nil end

    if b.standInObj and b.standInObj.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
        local dx, dz = m.pos.x - b.standInObj.oPosX, m.pos.z - b.standInObj.oPosZ
        b.standInObj.oFaceAngleYaw   = PRNGMod.wrap_s16(atan2s(dz, dx))
        b.standInObj.oMoveAngleYaw   = b.standInObj.oFaceAngleYaw
        b.standInObj.oFaceAnglePitch = 0
        b.standInObj.oFaceAngleRoll  = 0
    end

    local d  = dist2d(m.pos.x, m.pos.z, b.x, b.z)
    local dy = math.abs(m.pos.y - b.homeY)
    if d <= 780 and dy <= 280 then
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

function M.start_boss_fight()
    local b = M.pendingBoss
    if not b or b.phase == "fighting" or b.phase == "defeated" then return end

    b.phase = "fighting"
    if b.standInObj and b.standInObj.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
        obj_mark_for_deletion(b.standInObj)
        b.standInObj = nil
    end

    if play_secondary_music and SEQ_EVENT_BOSS then
        pcall(play_secondary_music, SEQ_EVENT_BOSS, 0, 75, 20)
        bossMusicActive = true
    end

    -- Rey Bob-omb usa nuestro behavior dedicado en Lua (cero clonacion ni bloqueo al agarrar/lanzar)
    if b.def.id == "king_bobomb" then
        kingBobombSeq = kingBobombSeq + 1
        local kId = kingBobombSeq
        b.kingBobombId = kId
        Objects.kingBobombData[kId] = {
            id = kId, buildId = Objects.activeBuildId,
            homeX = b.x, homeY = b.homeY, homeZ = b.z,
            arenaRad = b.arenaRad, starId = b.starId, defeated = false,
        }
        spawn_non_sync_object(Objects.id_bhvInfKingBobomb, E_MODEL_KING_BOBOMB, b.x, b.y, b.z, function(o)
            o.oBehParams    = kId
            o.oFaceAngleYaw = PRNGMod.wrap_s16(b.yaw or 0)
            o.oMoveAngleYaw = o.oFaceAngleYaw
            Objects.track_local_obj(o, "boss_kb", true)
        end)
        return
    end

    -- Rey Whomp (gigante variable) y Gran Bully (sincronizados por Host)
    if network_is_server() then
        local bhv = b.def.getBhv()
        local mdl = b.def.getModel()
        if bhv and mdl then
            spawn_sync_object(bhv, mdl, b.x, b.y, b.z, function(o)
                o.oHomeX = b.x; o.oHomeY = b.y; o.oHomeZ = b.z
                o.oFaceAngleYaw = PRNGMod.wrap_s16(b.yaw or 0)
                o.oMoveAngleYaw = o.oFaceAngleYaw
                if b.def.id == "whomp_king" then
                    o.oBehParams2ndByte = 1 -- Fuerza inicializacion real de Rey Whomp (no Whomp pequeno)
                    o.oBehParams        = (1 << 16)
                    obj_scale(o, b.bossScale or 2.2)
                    if b.def.fightAct then o.oAction = b.def.fightAct end
                else
                    o.oBehParams        = 0
                    o.oBehParams2ndByte = 0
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
        id_bhvKingBobomb, id_bhvWhompKingBoss, id_bhvBigBully,
    }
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

    -- 2) Canones vanilla empotrados dentro de inf_cannon_pit y orientados al objetivo
    for _, cn in ipairs(M.pendingCannons) do
        if id_bhvCannon and E_MODEL_CANNON_BASE then
            spawn_sync_object(id_bhvCannon, E_MODEL_CANNON_BASE, cn.x, cn.y, cn.z, function(o)
                o.oFaceAngleYaw     = cn.yaw
                o.oMoveAngleYaw     = cn.yaw
                o.oBehParams        = 0
                o.oBehParams2ndByte = 0
            end)
        end
    end

    -- 3) Interruptor Azul vanilla con modelo AZUL puro (fix #10)
    if M.pendingBlueSwitch and id_bhvBlueCoinSwitch and id_bhvHiddenBlueCoin then
        local bs = M.pendingBlueSwitch
        local blueSwMdl = E_MODEL_BLUE_COIN_SWITCH or E_MODEL_PURPLE_SWITCH
        spawn_sync_object(id_bhvBlueCoinSwitch, blueSwMdl, bs.x, bs.y, bs.z, function(o)
            o.oBehParams        = 0
            o.oBehParams2ndByte = 0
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

-- Vigila pelea contra jefes, aplica escala de Rey Whomp gigante y blindaje anti-suicidio de Gran Bully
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

    -- Rey Bob-omb notifica su derrota directamente mediante Objects.callbacks.onKingBobombDefeat
    if b.def.id == "king_bobomb" then
        local kb = b.kingBobombId and Objects.kingBobombData[b.kingBobombId] or nil
        if kb and kb.defeated then
            b.phase = "defeated"
            M.stop_boss_music()
            if onBossDefeatedFn then onBossDefeatedFn(m, b) end
        end
        return
    end

    local bhv = b.def.getBhv()
    if not bhv then return end

    local bossObj = obj_get_first_with_behavior_id(bhv)
    if bossObj ~= nil and bossObj.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
        b.seenAlive = true

        if b.def.id == "whomp_king" then
            if b.def.introAct >= 0 and bossObj.oAction == b.def.introAct then
                bossObj.oAction = b.def.fightAct
            end
            -- Mantener escala gigante variable (1.85x..3.55x) y hitbox proporcionada
            local sc = b.bossScale or 2.2
            obj_scale(bossObj, sc)
            local ratio = sc / 2.0
            bossObj.hitboxRadius = math.floor(110 * ratio)
            bossObj.hitboxHeight = math.floor(220 * ratio)

            local isDead = b.def.defeatActs[bossObj.oAction] == true
                or (bossObj.oHealth ~= nil and bossObj.oHealth <= 0)
                or (bossObj.oPosY < (b.homeY - 380))
            if isDead then
                b.phase = "defeated"
                M.stop_boss_music()
                spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, bossObj.oPosX, bossObj.oPosY + 90, bossObj.oPosZ, function(_) end)
                obj_mark_for_deletion(bossObj)
                if onBossDefeatedFn then onBossDefeatedFn(m, b) end
            end

        elseif b.def.id == "big_bully" then
            -- Rastrear si Mario golpeo recientemente al Gran Bully (BULLY_ACT_KNOCKBACK == 2)
            if bossObj.oAction == 2 then
                b.lastKnockbackTicks = 65
            elseif (b.lastKnockbackTicks or 0) > 0 then
                b.lastKnockbackTicks = b.lastKnockbackTicks - 1
            end

            local dCenter  = dist2d(bossObj.oPosX, bossObj.oPosZ, b.x, b.z)
            local safeEdge = b.arenaRad - 125

            -- ANTI-SUICIDIO (#4): mientras persigue o patrulla (no empujado), jamas se arroja solo al foso
            if (bossObj.oAction == 0 or bossObj.oAction == 1) and (b.lastKnockbackTicks or 0) == 0 then
                if dCenter > safeEdge then
                    local ux = (bossObj.oPosX - b.x) / math.max(1, dCenter)
                    local uz = (bossObj.oPosZ - b.z) / math.max(1, dCenter)
                    bossObj.oPosX = b.x + ux * safeEdge
                    bossObj.oPosZ = b.z + uz * safeEdge
                    if bossObj.oPosY < b.homeY then bossObj.oPosY = b.homeY end
                    bossObj.oForwardVel   = 0
                    bossObj.oMoveAngleYaw = PRNGMod.wrap_s16(atan2s(b.z - bossObj.oPosZ, b.x - bossObj.oPosX))
                    bossObj.oFaceAngleYaw = bossObj.oMoveAngleYaw
                end
            end

            local lavaDeath      = (b.def.defeatActs[bossObj.oAction] == true)
            local pushedIntoMoat = ((b.lastKnockbackTicks or 0) > 0) and (dCenter > (b.arenaRad + 40)) and (bossObj.oPosY < (b.homeY - 30))
            local pushedOffVoid  = ((b.lastKnockbackTicks or 0) > 0) and (bossObj.oPosY < (b.homeY - 260))

            if lavaDeath or pushedIntoMoat or pushedOffVoid then
                b.phase = "defeated"
                M.stop_boss_music()
                spawn_non_sync_object(id_bhvGoldenCoinSparkles, E_MODEL_SPARKLES, bossObj.oPosX, bossObj.oPosY + 80, bossObj.oPosZ, function(_) end)
                obj_mark_for_deletion(bossObj)
                if onBossDefeatedFn then onBossDefeatedFn(m, b) end
            end
        end
    elseif b.seenAlive then
        b.phase = "defeated"
        M.stop_boss_music()
        if onBossDefeatedFn then onBossDefeatedFn(m, b) end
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

    local blueSwitchCoins = 0
    if objRng:chance(0.62) then
        blueSwitchCoins = M.build_blue_coin_switch(helpers, objRng)
    end

    if reservedSlots.capStarId then
        local spot = build_cap_route(ctx, helpers, objRng, biome, baseMat, waterY, reservedSlots.capStarId, hasStarFn(reservedSlots.capStarId), opts.forcedCap)
        if spot then placed[reservedSlots.capStarId] = spot end
    end

    if reservedSlots.cannonStarId then
        local spot = build_cannon_route(ctx, helpers, objRng, biome, baseMat, reservedSlots.cannonStarId, hasStarFn(reservedSlots.cannonStarId))
        if spot then placed[reservedSlots.cannonStarId] = spot end
    end

    if reservedSlots.timedStarId then
        local spot = build_timed_star(ctx, helpers, objRng, reservedSlots.timedStarId, hasStarFn(reservedSlots.timedStarId))
        if spot then placed[reservedSlots.timedStarId] = spot end
    end

    if reservedSlots.bossStarId then
        local spot = reserve_mini_boss(ctx, helpers, objRng, biome, reservedSlots.bossStarId, opts.forcedBoss, opts.hasMastery == true)
        if spot then placed[reservedSlots.bossStarId] = spot end
    end

    return placed, blueSwitchCoins, M.activeMeta
end

return M
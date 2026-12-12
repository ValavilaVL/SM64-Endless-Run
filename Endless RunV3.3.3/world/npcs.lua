-- world/npcs.lua
-- Habitantes de "La Periferia del Vacio" (Fase 3.6):
-- - Cosechador seguro de animaciones C (fix definitivo del Pinguino y stand-in de Gran Bully).
-- - Persecuciones fisicas reales: MIPS (agarre en brazos) y Ukiki (roba una estrella tuya
--   y solo la devuelve + entrega la estrella de la semilla al atraparlo).
-- - Modelos desacoplados para NPCs dialogables (vanilla + Character Select + Widdle Pets).
-- - NPC con estrella: determinista por Level_Seed; Ambientales: doble compuerta;
--   Casa Rustica + Ermitano: exclusivo de Hash(Level_Seed + Host_ID).

local M = {}

local PRNGMod   = nil
local Objects   = nil
local Setpieces = nil

M.ROLE_ERMITANO   = "ermitano"
M.ROLE_INCURSOR   = "incursor"
M.ROLE_RECLAMADOR = "reclamador"
M.ROLE_TESTIGO    = "testigo"
M.ROLE_MIPS       = "mips"
M.ROLE_UKIKI      = "ukiki"

local ROLE_META = {
    ermitano   = { tag = "AISLADO",    rgb = { 165, 225, 175 } },
    incursor   = { tag = "INCURSOR",   rgb = { 130, 210, 255 } },
    reclamador = { tag = "RECLAMADOR", rgb = { 255, 175, 105 } },
    testigo    = { tag = "ECO",        rgb = { 210, 170, 255 } },
    mips       = { tag = "LIEBRE",     rgb = { 255, 230, 115 } },
    ukiki      = { tag = "LADRON",     rgb = { 255, 145,  90 } },
}

local ROLE_ALIASES = {
    ermitano = M.ROLE_ERMITANO, aislado = M.ROLE_ERMITANO, hermit = M.ROLE_ERMITANO,
    incursor = M.ROLE_INCURSOR, viajero = M.ROLE_INCURSOR, scout = M.ROLE_INCURSOR,
    reclamador = M.ROLE_RECLAMADOR, rival = M.ROLE_RECLAMADOR, chase = M.ROLE_RECLAMADOR,
    testigo = M.ROLE_TESTIGO, eco = M.ROLE_TESTIGO, witness = M.ROLE_TESTIGO,
    mips = M.ROLE_MIPS, conejo = M.ROLE_MIPS, liebre = M.ROLE_MIPS,
    ukiki = M.ROLE_UKIKI, mono = M.ROLE_UKIKI, ladron = M.ROLE_UKIKI,
}

local NAMES_POOL = {
    "Vael", "Nori", "Kaelen", "Sora", "Bram", "Lira", "Orin", "Talo",
    "Mirel", "Ciro", "Fenn", "Yara", "Dax", "Elia", "Ruko", "Sable",
    "Kivo", "Nema", "Toren", "Vex", "Auren", "Zila",
}

local CAP_NAMES = {
    [0] = "Gorra Alada (Wing Cap)",
    [1] = "Gorra de Metal (Metal Cap)",
    [2] = "Gorra Invisible (Vanish Cap)",
}

local CABIN_CHANCE = 0.08 -- 8% por combinacion (Level_Seed + Host_ID) en biomas compatibles

local activeNpcs      = {}
local npcIdSeq        = 0
local mipsIdSeq       = 0
local ukikiIdSeq      = 0
local cachedAnimPtrs  = {} -- [cacheKey] = oAnimations cosechado directamente de C
local pendingHarvests = {} -- { targetObj, dummyObj, cacheKey, animIdx, ticks }

local statsCache = {
    total             = 0,
    starNpcs          = 0,
    ambientNpcs       = 0,
    hasCabin          = false,
    chaseKind         = nil,
    externalPoolCount = 0,
}

function M.init(prngModule, objectsModule, setpiecesModule)
    PRNGMod   = prngModule
    Objects   = objectsModule
    Setpieces = setpiecesModule
end

local function clear_pending_harvests()
    for _, h in ipairs(pendingHarvests) do
        if h.dummyObj and h.dummyObj.activeFlags ~= ACTIVE_FLAG_DEACTIVATED then
            obj_mark_for_deletion(h.dummyObj)
        end
    end
    pendingHarvests = {}
end

function M.reset()
    clear_pending_harvests()
    activeNpcs = {}
    npcIdSeq   = 0
    mipsIdSeq  = 0
    ukikiIdSeq = 0
    statsCache = {
        total             = 0,
        starNpcs          = 0,
        ambientNpcs       = 0,
        hasCabin          = false,
        chaseKind         = nil,
        externalPoolCount = 0,
    }
end

function M.resolve_role(input)
    if not input or input == "" then return nil end
    local k = tostring(input):lower():match("^%s*(.-)%s*$")
    if k == "auto" or k == "none" or k == "reset" then return nil end
    return ROLE_ALIASES[k]
end

function M.get_stats()
    return statsCache
end

function M.get_rec(npcId)
    return activeNpcs[npcId]
end

-- ============================================================
-- COSECHADOR SEGURO DE ANIMACIONES VANILLA EN C (FIX PINGUINO Y BULLY)
-- ============================================================
function M.request_anim_harvest(targetObj, cacheKey, donorBhv, animIdx)
    if Objects and Objects.request_anim_harvest then
        Objects.request_anim_harvest(targetObj, cacheKey, donorBhv, animIdx)
    end
end

function M.poll_pending_anims()
    if Objects and Objects.poll_pending_anims then
        Objects.poll_pending_anims()
    end
end

-- ============================================================
-- POOL UNIFICADO DE APARIENCIAS (VANILLA + CHARACTER SELECT + WIDDLE PETS)
-- ============================================================
local function build_appearance_pool()
    local pool = {}
    local extCount = 0

    local function add_vanilla(model, label, animKeys, animIdx, scale, yOff, donorBhv, cacheKey)
        if model and model ~= E_MODEL_NONE then
            table.insert(pool, {
                model    = model,
                label    = label,
                source   = "vanilla",
                animKeys = animKeys,
                animIdx  = animIdx or 0,
                scale    = scale or 1.0,
                yOffset  = yOff or 0,
                donorBhv = donorBhv,
                cacheKey = cacheKey,
            })
        end
    end

    add_vanilla(E_MODEL_TOAD,             "Toad",     { "toad_seg6_anims_0600fb58" },                                  6, 1.00, 0, id_bhvToadMessage,  "toad")
    add_vanilla(E_MODEL_BOBOMB_BUDDY,     "Bob-omb",  { "bobomb_seg8_anims_0802396c" },                                0, 1.00, 0, id_bhvBobombBuddy,  "bobomb")
    add_vanilla(E_MODEL_PENGUIN,          "Pinguino", { "penguin_seg5_anims_05008b74", "penguins_seg5_anims_05008b74" }, 3, 1.00, 0, id_bhvSmallPenguin, "penguin")
    add_vanilla(E_MODEL_KOOPA_WITH_SHELL, "Koopa",    { "koopa_seg6_anims_06011364" },                                 7, 1.00, 0, id_bhvKoopa,        "koopa")
    add_vanilla(E_MODEL_YOSHI,            "Yoshi",    { "yoshi_seg5_anims_05024100" },                                 0, 0.92, 0, id_bhvYoshi,        "yoshi")

    -- 1) Deteccion segura de Character Select
    local cs = _G.charSelect
    if type(cs) == "table" then
        local ok, fullTbl = pcall(function()
            if type(cs.character_get_full_table) == "function" then return cs.character_get_full_table()
            elseif type(cs.get_full_table) == "function" then return cs.get_full_table() end
            return nil
        end)
        if ok and type(fullTbl) == "table" then
            local addedCs = 0
            for _, ch in pairs(fullTbl) do
                if addedCs >= 12 then break end
                if type(ch) == "table" then
                    local mdl = ch.model or ch.modelId
                    if type(mdl) == "number" and mdl > 0 and mdl ~= E_MODEL_NONE and mdl ~= E_MODEL_MARIO then
                        local cname = (type(ch.name) == "string" and ch.name ~= "") and ch.name or "Forastero"
                        table.insert(pool, {
                            model = mdl, label = cname, source = "char_select",
                            csAnims = ch.anims, scale = 1.0, yOffset = 0,
                        })
                        addedCs  = addedCs + 1
                        extCount = extCount + 1
                    end
                end
            end
        end
    end

    -- 2) Deteccion segura de Widdle Pets
    local wp = _G.widdlePets or _G.WiddlePets or _G.wpets
    if type(wp) == "table" then
        local ok, petList = pcall(function()
            if type(wp.get_pet_table) == "function" then return wp.get_pet_table() end
            if type(wp.pets) == "table" then return wp.pets end
            return wp
        end)
        if ok and type(petList) == "table" then
            local addedWp = 0
            for _, pet in pairs(petList) do
                if addedWp >= 10 then break end
                if type(pet) == "table" then
                    local mdl = pet.model or pet.modelID or pet.modelId
                    if type(mdl) == "number" and mdl > 0 and mdl ~= E_MODEL_NONE then
                        local pname = (type(pet.name) == "string" and pet.name ~= "") and pet.name or "Companero"
                        table.insert(pool, {
                            model = mdl, label = pname, source = "widdle_pets",
                            customAnim = (type(pet.anim) == "string") and pet.anim or nil,
                            scale = (type(pet.scale) == "number" and pet.scale > 0.2 and pet.scale < 3.0) and pet.scale or 1.0,
                            yOffset = 12,
                        })
                        addedWp  = addedWp + 1
                        extCount = extCount + 1
                    end
                end
            end
        end
    end

    if #pool == 0 and E_MODEL_GOOMBA then
        add_vanilla(E_MODEL_GOOMBA, "Errante", { "goomba_seg8_anims_0801da4c" }, 0, 1.0, 0, id_bhvGoomba, "goomba")
    end

    statsCache.externalPoolCount = extCount
    return pool
end

local function apply_npc_animation(o, app)
    if not o or not app then return end
    if app.scale and app.scale ~= 1.0 then obj_scale(o, app.scale) end
    o.oFaceAnglePitch = 0
    o.oFaceAngleRoll  = 0

    if app.source == "vanilla" then
        local ok = Objects.apply_object_anim(o, app.animKeys, app.animIdx or 0)
        if not ok and app.cacheKey then
            M.request_anim_harvest(o, app.cacheKey, app.donorBhv, app.animIdx or 0)
        end
    elseif app.source == "widdle_pets" then
        if app.customAnim and smlua_anim_util_set_animation then
            pcall(smlua_anim_util_set_animation, o, app.customAnim)
        end
    elseif app.source == "char_select" then
        if type(app.csAnims) == "table" and smlua_anim_util_set_animation then
            local idleAnim = app.csAnims[CHAR_ANIM_IDLE_HEAD_LEFT] or app.csAnims[CHAR_ANIM_FIRST_PERSON]
            if type(idleAnim) == "string" then pcall(smlua_anim_util_set_animation, o, idleAnim) end
        end
        if o.header and o.header.gfx and o.header.gfx.animInfo and o.header.gfx.animInfo.curAnim == nil then
            local mObj = gMarioStates[0] and gMarioStates[0].marioObj
            if mObj and mObj.header and mObj.header.gfx and mObj.header.gfx.animInfo then
                o.header.gfx.animInfo.curAnim = mObj.header.gfx.animInfo.curAnim
            end
        end
    end
end

-- ============================================================
-- GENERADOR DE PISTAS DINAMICAS Y DIALOGOS DE LA PERIFERIA
-- ============================================================
local function build_seed_hints(seedMeta)
    local hints = {}
    if seedMeta.hasLinkedSeed then
        table.insert(hints, "Dicen que hay un pasaje oculto aqui que conecta directo con otra semilla de la Periferia.")
    end
    if seedMeta.hasRedCoins then
        table.insert(hints, "Note 8 destellos carmesi repartidos por bordes, puentes y columnas de esta semilla.")
    end
    if seedMeta.hasSecrets then
        table.insert(hints, "Hay 5 ecos luminosos ocultos en rincones altos o apartados de este lugar.")
    end
    if seedMeta.hasBlueSwitch then
        table.insert(hints, "Escondieron un interruptor azul por aqui; si lo aplastas, corre rapido por la fila de monedas.")
    end
    if seedMeta.hasCapRoute then
        if seedMeta.capVariant == "waterfall_cave" then
            table.insert(hints, "Detras de la cascada de la montana hay una gruta oculta; planea con Wing Cap para alcanzarla.")
        elseif seedMeta.capVariant == "high_airspace" then
            table.insert(hints, "Muy arriba en el espacio aereo lejano flota un santuario; busca la Wing Cap y el canon.")
        elseif seedMeta.capVariant == "deep_water" then
            table.insert(hints, "En el fondo de la fosa abisal descansa una estrella; solo la Metal Cap te dejara caminar ahi.")
        elseif seedMeta.capVariant == "wind_corridor" then
            table.insert(hints, "Un vendaval empuja a cualquiera que cruce el corredor; sin Metal Cap no podras avanzar.")
        elseif seedMeta.capVariant == "hazard_gauntlet" then
            table.insert(hints, "Hay un pasillo repleto de chispas y fuego; la Metal Cap te permitira atravesarlo intacto.")
        elseif seedMeta.capVariant == "underwater_grate" then
            table.insert(hints, "Hay una gruta enrejada bajo el agua; la caja azul de Vanish Cap esta lejos en tierra firme.")
        elseif seedMeta.capVariant == "wallkick_vanish_shaft" then
            table.insert(hints, "Al final de un pozo de saltos en pared hay una camara de cristal; necesitaras Vanish Cap a tiempo.")
        elseif seedMeta.capVariant == "colossal_barrier" then
            table.insert(hints, "Una reja colosal bloquea un puente remoto; imposible saltarla por arriba, busca la Vanish Cap.")
        elseif seedMeta.capVariant == "camo_mountain_vault" then
            table.insert(hints, "Unas monedas apuntan hacia una gruta cerrada... prueba atravesarla con Vanish Cap.")
        elseif seedMeta.capTypeName then
            table.insert(hints, "Alguien dejo una caja de " .. tostring(seedMeta.capTypeName) .. " conectada a un reto lejano.")
        end
    end
    if seedMeta.hasCannon then
        table.insert(hints, "Hay un canon empotrado en el suelo apuntando a un sector muy lejano; entra y apunta con calma.")
    end
    if seedMeta.hasBoss and seedMeta.bossName then
        table.insert(hints, "Cuidado: " .. tostring(seedMeta.bossName) .. " domina su bastion aqui y defiende su estrella.")
    end
    if seedMeta.hasTimedSwitch then
        table.insert(hints, "Hay un interruptor temporal que abre una ruta fugaz; no puedes permitirte ni un tropezon.")
    end
    if seedMeta.targetStarCount >= 11 then
        table.insert(hints, "Esta semilla es inusualmente densa. Guarda muchas mas estrellas de lo habitual.")
    elseif seedMeta.targetStarCount <= 4 then
        table.insert(hints, "Esta semilla es pequena y silenciosa; no tardaras en hallar todas sus estrellas.")
    else
        table.insert(hints, "Esta semilla conserva varias estrellas dispersas; explora mas alla del camino obvio.")
    end
    return hints
end

local function make_npc_name(rng, app)
    if app.source ~= "vanilla" and app.label and app.label ~= "Forastero" and app.label ~= "Companero" then
        return app.label
    end
    return rng:pick(NAMES_POOL) or "Errante"
end

-- ============================================================
-- CASA RUSTICA DEL ERMITANO (EXCLUSIVA DE Hash(Level_Seed + Host_ID))
-- ============================================================
local function spawn_rustic_cabin(ctx, cx, cy, cz, yaw)
    local fx, fz, rx, rz, leftYaw, rightYaw = Setpieces.basis_from_yaw(yaw)
    local floorY = cy + 8

    local fObj = ctx.spawn_block(cx, floorY, cz, 1.45, 1.0, 1.45, yaw, Objects.SURF_DEFAULT, Objects.MAT_GRASS)
    if not fObj then return false end

    ctx.spawn_wall(cx - fx * 325, floorY, cz - fz * 325, 1.45, 0.74, 0.65, yaw,      Objects.SURF_DEFAULT, Objects.MAT_STONE)
    ctx.spawn_wall(cx + rx * 325, floorY, cz + rz * 325, 1.45, 0.74, 0.65, rightYaw, Objects.SURF_DEFAULT, Objects.MAT_STONE)
    ctx.spawn_wall(cx - rx * 325, floorY, cz - rz * 325, 1.45, 0.74, 0.65, rightYaw, Objects.SURF_DEFAULT, Objects.MAT_STONE)
    ctx.spawn_ramp(cx - rx * 200, floorY + 362, cz - rz * 200, 1.60, 0.75, 0.82, rightYaw, Objects.SURF_DEFAULT, Objects.MAT_SAND)
    ctx.spawn_ramp(cx + rx * 200, floorY + 362, cz + rz * 200, 1.60, 0.75, 0.82, leftYaw,  Objects.SURF_DEFAULT, Objects.MAT_SAND)
    ctx.queue_prop(cx + fx * 390 + rx * 240, cy, cz + fz * 390 + rz * 240, "flame_red", yaw)
    return true
end

-- ============================================================
-- SPAWN DE HABITANTES (DIALOGABLES, MIPS REAL Y UKIKI LADRON)
-- ============================================================
local function spawn_talk_npc(rec, x, y, z, yaw)
    npcIdSeq = npcIdSeq + 1
    local id = npcIdSeq
    rec.id   = id

    local meta = ROLE_META[rec.role] or ROLE_META.testigo
    Objects.npcData[id] = {
        id = id, name = rec.name, role = rec.role, roleTag = meta.tag,
        hasStar = rec.starId ~= nil, completed = rec.completed or false,
    }
    activeNpcs[id] = rec

    local obj = spawn_non_sync_object(Objects.id_bhvInfNpc, rec.appearance.model, x, y + (rec.appearance.yOffset or 0), z, function(o)
        o.oBehParams    = id
        o.oHomeX        = x
        o.oHomeY        = y + (rec.appearance.yOffset or 0)
        o.oHomeZ        = z
        o.oFaceAngleYaw = PRNGMod.wrap_s16(yaw or 0)
        o.oMoveAngleYaw = o.oFaceAngleYaw
        apply_npc_animation(o, rec.appearance)
        Objects.track_local_obj(o, "npc")
    end)
    return obj ~= nil and id or nil
end

local function spawn_mips_chase(rec, x, y, z, yaw, patrolRad)
    if not E_MODEL_MIPS or not Objects.id_bhvInfMips then return nil end
    npcIdSeq  = npcIdSeq + 1
    mipsIdSeq = mipsIdSeq + 1
    local nid, mid = npcIdSeq, mipsIdSeq
    rec.id = nid
    activeNpcs[nid] = rec

    Objects.mipsData[mid] = {
        id = mid, buildId = Objects.activeBuildId, npcId = nid,
        homeX = x, homeY = y, homeZ = z,
        patrolRadius = math.max(680, patrolRad or 1050),
        chaseSpeed   = 21.5,
        completed    = rec.completed or false,
    }

    local obj = spawn_non_sync_object(Objects.id_bhvInfMips, E_MODEL_MIPS, x, y + 6, z, function(o)
        o.oBehParams    = mid
        o.oHomeX        = x; o.oHomeY = y + 6; o.oHomeZ = z
        o.oFaceAngleYaw = PRNGMod.wrap_s16(yaw or 0)
        o.oMoveAngleYaw = o.oFaceAngleYaw
        obj_scale(o, 1.15)
        if o.oAnimations == nil then
            M.request_anim_harvest(o, "mips", id_bhvMips, 0)
        end
        Objects.track_local_obj(o, "mips", true)
    end)
    return obj ~= nil and nid or nil
end

local function spawn_ukiki_thief(rec, x, y, z, yaw, patrolRad)
    if not E_MODEL_UKIKI or not Objects.id_bhvInfUkiki then return nil end
    npcIdSeq   = npcIdSeq + 1
    ukikiIdSeq = ukikiIdSeq + 1
    local nid, uid = npcIdSeq, ukikiIdSeq
    rec.id = nid
    activeNpcs[nid] = rec

    Objects.ukikiData[uid] = {
        id = uid, buildId = Objects.activeBuildId, npcId = nid,
        homeX = x, homeY = y, homeZ = z,
        patrolRadius  = math.max(780, patrolRad or 1250),
        chaseSpeed    = 22.5,
        hasStolen     = false,
        holdingStolen = false,
        completed     = rec.completed or false,
    }

    local obj = spawn_non_sync_object(Objects.id_bhvInfUkiki, E_MODEL_UKIKI, x, y + 6, z, function(o)
        o.oBehParams    = uid
        o.oHomeX        = x; o.oHomeY = y + 6; o.oHomeZ = z
        o.oFaceAngleYaw = PRNGMod.wrap_s16(yaw or 0)
        o.oMoveAngleYaw = o.oFaceAngleYaw
        obj_scale(o, 1.05)
        if o.oAnimations == nil then
            M.request_anim_harvest(o, "ukiki", id_bhvUkiki, 4)
        end
        Objects.track_local_obj(o, "ukiki", true)
    end)
    return obj ~= nil and nid or nil
end

-- ============================================================
-- GENERACION PRINCIPAL DE NPCS POR SEMILLA
-- ============================================================
function M.build_seed_npcs(ctx, helpers, streams, seedMeta)
    M.reset()

    local objRng     = streams.obj_rng
    local anomalyRng = streams.anomaly_rng
    local pool       = build_appearance_pool()
    if #pool == 0 then return end

    local hints      = build_seed_hints(seedMeta)
    local bName      = (seedMeta.biome and seedMeta.biome.tag) or "este fragmento"
    local forcedRole = M.resolve_role(seedMeta.forceNpcRole)

    -- A) NPC CON ESTRELLA (100% Level_Seed / obj_rng -> SIEMPRE APARECE)
    if seedMeta.starNpcStarId and helpers.can_spawn_local() then
        local starRoles = { M.ROLE_ERMITANO, M.ROLE_INCURSOR, M.ROLE_RECLAMADOR, M.ROLE_MIPS, M.ROLE_UKIKI }
        local role = (forcedRole and forcedRole ~= M.ROLE_TESTIGO) and forcedRole or objRng:pick(starRoles)

        -- 1) Persecucion fisica real: MIPS
        if role == M.ROLE_MIPS then
            local spot = helpers.pick_patrol_spot(520) or helpers.pick_flat_spot(160, true, 900)
            if spot then
                local rec = {
                    name = "MIPS", role = M.ROLE_MIPS, condKind = "mips_catch",
                    starId = seedMeta.starNpcStarId, hint = objRng:pick(hints),
                    biomeName = bName, completed = seedMeta.starNpcAlreadyGot == true,
                }
                if spawn_mips_chase(rec, spot.x, spot.y, spot.z, objRng:int(-32768, 32767), (spot.radius or 750) * 1.45) then
                    statsCache.total     = statsCache.total + 1
                    statsCache.starNpcs  = statsCache.starNpcs + 1
                    statsCache.chaseKind = "mips"
                end
            end

        -- 2) Persecucion fisica real: Ukiki ladron de estrellas
        elseif role == M.ROLE_UKIKI then
            local spot = helpers.pick_patrol_spot(520) or helpers.pick_flat_spot(160, true, 900)
            if spot then
                local rec = {
                    name = "Ukiki", role = M.ROLE_UKIKI, condKind = "ukiki_catch",
                    starId = seedMeta.starNpcStarId, hint = objRng:pick(hints),
                    biomeName = bName, completed = seedMeta.starNpcAlreadyGot == true,
                }
                if spawn_ukiki_thief(rec, spot.x, spot.y, spot.z, objRng:int(-32768, 32767), (spot.radius or 850) * 1.55) then
                    statsCache.total     = statsCache.total + 1
                    statsCache.starNpcs  = statsCache.starNpcs + 1
                    statsCache.chaseKind = "ukiki"
                end
            end

        -- 3) Habitante dialogable con modelo desacoplado (Ermitano / Incursor / Reclamador)
        else
            local app  = objRng:pick(pool)
            local name = make_npc_name(objRng, app)
            local spot, condKind, condVal

            if role == M.ROLE_RECLAMADOR then
                spot     = helpers.pick_flat_spot(155, true, 950)
                condKind = "stars"
                condVal  = math.min(2, math.max(1, seedMeta.targetStarCount - 2))
            elseif role == M.ROLE_INCURSOR then
                spot     = helpers.pick_flat_spot(155, true, 900)
                condKind = objRng:chance(0.60) and "coins" or "talk"
                condVal  = (condKind == "coins") and objRng:pick({ 25, 35, 45 }) or 0
            else
                spot     = helpers.pick_flat_spot(150, true, 1300)
                if seedMeta.hasCapRoute and seedMeta.capType ~= nil and objRng:chance(0.38) then
                    condKind = "cap"; condVal = seedMeta.capType
                else
                    condKind = "talk"; condVal = 0
                end
            end

            if spot then
                local rec = {
                    name = name, role = role, appearance = app,
                    starId = seedMeta.starNpcStarId, condKind = condKind, condVal = condVal,
                    hint = objRng:pick(hints), biomeName = bName,
                    isHostUnique = false, hasCabin = false,
                    completed = seedMeta.starNpcAlreadyGot == true,
                }
                if spawn_talk_npc(rec, spot.x, spot.y, spot.z, objRng:int(-32768, 32767)) then
                    statsCache.total    = statsCache.total + 1
                    statsCache.starNpcs = statsCache.starNpcs + 1
                end
            end
        end
    end

    -- B) NPCS AMBIENTALES (Gate 1: Level_Seed | Gate 2: Hash(Seed + Host_ID))
    local seedAllowsAmbient = objRng:chance(0.72)
    local candidateSlots    = seedAllowsAmbient and (objRng:chance(0.38) and 2 or 1) or 0
    local ambientCandidates = {}

    for _ = 1, candidateSlots do
        local s = helpers.pick_flat_spot(145, true, 800)
        if s then
            table.insert(ambientCandidates, {
                spot = s, baseYaw = objRng:int(-32768, 32767), hintLine = objRng:pick(hints),
            })
        end
    end

    local talkRoles = { M.ROLE_TESTIGO, M.ROLE_INCURSOR, M.ROLE_ERMITANO, M.ROLE_RECLAMADOR }
    local forcedTalkRole = (forcedRole and forcedRole ~= M.ROLE_MIPS and forcedRole ~= M.ROLE_UKIKI) and forcedRole or nil

    for _, cand in ipairs(ambientCandidates) do
        if not helpers.can_spawn_local() then break end
        if anomalyRng:chance(0.56) then
            local role = forcedTalkRole or anomalyRng:pick(talkRoles)
            local app  = anomalyRng:pick(pool)
            local name = make_npc_name(anomalyRng, app)
            local rec = {
                name = name, role = role, appearance = app,
                starId = nil, condKind = "ambient", condVal = 0,
                hint = cand.hintLine, biomeName = bName,
                isHostUnique = true, hasCabin = false, completed = false,
                hostFlavor = anomalyRng:int(1, 5),
            }
            if spawn_talk_npc(rec, cand.spot.x, cand.spot.y, cand.spot.z, cand.baseYaw) then
                statsCache.total       = statsCache.total + 1
                statsCache.ambientNpcs = statsCache.ambientNpcs + 1
            end
        end
    end

    -- C) CASA RUSTICA + ERMITANO PROPIO (100% Hash(Level_Seed + Host_ID))
    local allowCabin = (seedMeta.allowCabin == true)
    local rollCabin  = seedMeta.forceCabin or (allowCabin and anomalyRng:chance(CABIN_CHANCE))

    if rollCabin and helpers.can_spawn_local() then
        local cabinSpot = helpers.pick_cabin_spot(anomalyRng)
        if cabinSpot then
            local yaw = anomalyRng:pick({ 0, 0x4000, -0x8000, -0x4000 })
            if spawn_rustic_cabin(ctx, cabinSpot.x, cabinSpot.y, cabinSpot.z, yaw) then
                local fx, fz = Setpieces.dir_from_yaw(yaw)
                local app    = anomalyRng:pick(pool)
                local name   = make_npc_name(anomalyRng, app)
                local rec = {
                    name = name, role = M.ROLE_ERMITANO, appearance = app,
                    starId = nil, condKind = "cabin", condVal = 0,
                    hint = anomalyRng:pick(hints), biomeName = bName,
                    isHostUnique = true, hasCabin = true, completed = false,
                    hostFlavor = anomalyRng:int(1, 3),
                }
                if spawn_talk_npc(rec, cabinSpot.x + fx * 100, cabinSpot.y + 8, cabinSpot.z + fz * 100, yaw) then
                    statsCache.total       = statsCache.total + 1
                    statsCache.ambientNpcs = statsCache.ambientNpcs + 1
                    statsCache.hasCabin    = true
                end
            end
        end
    end
end

-- ============================================================
-- INTERACCION Y RESOLUCION DE DIALOGOS / RECOMPENSAS
-- ============================================================
local function has_required_cap(m, capType)
    if capType == 0 then return (m.flags & MARIO_WING_CAP) ~= 0 end
    if capType == 1 then return (m.flags & MARIO_METAL_CAP) ~= 0 end
    if capType == 2 then return (m.flags & MARIO_VANISH_CAP) ~= 0 end
    return false
end

function M.interact(m, npcId, actionKind, runtimeCtx)
    local rec = activeNpcs[npcId]
    if not rec then return nil end

    local meta = ROLE_META[rec.role] or ROLE_META.testigo
    local res = {
        npcId            = npcId,
        speaker          = rec.name,
        roleTag          = meta.tag,
        roleRgb          = meta.rgb,
        lines            = {},
        awardStarId      = nil,
        returnStolenStar = false,
        rewardCoins      = 0,
        completed        = rec.completed,
    }

    -- 1) Captura fisica de MIPS en brazos
    if actionKind == "mips_catch" then
        local alreadyOwned = runtimeCtx and runtimeCtx.hasStarFn and runtimeCtx.hasStarFn(rec.starId)
        rec.completed = true
        for _, md in pairs(Objects.mipsData) do
            if md.npcId == npcId then md.completed = true end
        end
        if not alreadyOwned then
            res.awardStarId = rec.starId
            res.lines = {
                "Basta, basta! Que reflejos... nadie lograba alcanzarme en " .. rec.biomeName .. "!",
                "Sueltame y llevate esta estrella que encontre perdida en los corredores de la Periferia.",
            }
        else
            res.lines = {
                "Me atrapaste otra vez! Ya te di mi estrella de esta semilla, dejame descansar un rato.",
                rec.hint,
            }
        end
        return res
    end

    -- 2) Captura fisica de Ukiki ladron en brazos (devuelve la estrella robada + entrega estrella de la semilla)
    if actionKind == "ukiki_catch" then
        local alreadyOwned = runtimeCtx and runtimeCtx.hasStarFn and runtimeCtx.hasStarFn(rec.starId)
        local hadStolen    = runtimeCtx and (runtimeCtx.hadStolenStar == true)
        rec.completed = true
        for _, ud in pairs(Objects.ukikiData) do
            if ud.npcId == npcId then ud.completed = true; ud.holdingStolen = false end
        end
        res.returnStolenStar = hadStolen
        if not alreadyOwned then
            res.awardStarId = rec.starId
        end
        if hadStolen then
            local stolenFrom = (runtimeCtx and runtimeCtx.stolenSeedLabel) or "tu Diario"
            res.lines = {
                "Uuu-ki-ki! De acuerdo, de acuerdo, aqui tienes de vuelta la estrella que te robe de " .. tostring(stolenFrom) .. "!",
                alreadyOwned
                    and "Ya te di tambien mi otra estrella, asi que estamos en paz!"
                    or "Y toma esta estrella extra de " .. rec.biomeName .. " por haberme alcanzado... uki!",
            }
        else
            res.lines = {
                "Uki! Ni siquiera me dejaste robarte una estrella antes de atraparme!",
                alreadyOwned
                    and "Ya tienes la mia de esta semilla, que velocidad!"
                    or "Te ganaste la estrella que escondia aqui en " .. rec.biomeName .. ".",
            }
        end
        return res
    end

    -- 3) Casa Rustica del Ermitano (exclusiva de este Host_ID)
    if rec.hasCabin then
        if not rec.completed then
            rec.completed = true
            if Objects.npcData[npcId] then Objects.npcData[npcId].completed = true end
            res.rewardCoins = 10
            res.lines = {
                "No esperaba visitas... Levante estas paredes con restos de " .. rec.biomeName .. ".",
                "Dicen que esta casa ni siquiera existe si entras desde otro corredor de la Periferia.",
                rec.hint,
                "Toma estas 10 monedas para el camino; prefiero quedarme aqui lejos del ruido.",
            }
        else
            res.lines = {
                "Mi refugio sigue en pie mientras nadie reclame esta semilla por completo.",
                rec.hint,
            }
        end
        return res
    end

    -- 4) NPCs dialogables con Estrella (cupo 3..15)
    if rec.starId ~= nil then
        local alreadyOwned = runtimeCtx and runtimeCtx.hasStarFn and runtimeCtx.hasStarFn(rec.starId)
        if rec.completed or alreadyOwned then
            rec.completed = true
            if Objects.npcData[npcId] then Objects.npcData[npcId].completed = true end
            res.lines = {
                "Esa estrella ya es tuya. Sigue explorando si buscas la Estrella Maestra.",
                rec.hint,
            }
            return res
        end

        if rec.condKind == "coins" then
            local curCoins = (m and m.numCoins) or 0
            if curCoins >= rec.condVal then
                rec.completed = true
                if Objects.npcData[npcId] then Objects.npcData[npcId].completed = true end
                res.awardStarId = rec.starId
                res.lines = {
                    "Llevas " .. tostring(curCoins) .. " monedas... Sabes leer bien las rutas de este fragmento.",
                    "Como incursor respeto eso. Toma esta estrella, te acercara a sellar la semilla.",
                }
            else
                res.lines = {
                    "Vengo mapeando " .. rec.biomeName .. " desde los corredores de la Periferia.",
                    "Demuestrame que exploraste de verdad: reune al menos " .. tostring(rec.condVal) .. " monedas y vuelve.",
                    rec.hint,
                }
            end
            return res
        end

        if rec.condKind == "stars" then
            local gotStars = (runtimeCtx and runtimeCtx.seedStarsGot) or 0
            if gotStars >= rec.condVal then
                rec.completed = true
                if Objects.npcData[npcId] then Objects.npcData[npcId].completed = true end
                res.awardStarId = rec.starId
                res.lines = {
                    "Ya reuniste " .. tostring(gotStars) .. " estrellas aqui... Veo que vas en serio por esta semilla.",
                    "Me rindo. Toma la mia y reclama el dominio de este lugar.",
                }
            else
                res.lines = {
                    "Esta semilla no tiene dueno todavia, y pienso reclamarla antes que tu.",
                    "Si al menos consigues " .. tostring(rec.condVal) .. " estrellas de aqui, aceptare cederte la mia.",
                }
            end
            return res
        end

        if rec.condKind == "cap" then
            if has_required_cap(m, rec.condVal) then
                rec.completed = true
                if Objects.npcData[npcId] then Objects.npcData[npcId].completed = true end
                res.awardStarId = rec.starId
                res.lines = {
                    "Conseguiste la " .. tostring(CAP_NAMES[rec.condVal] or "gorra") .. " solo para llegar hasta mi.",
                    "Pocas realidades descartadas ven tanta determinacion. Llevate esta estrella.",
                }
            else
                res.lines = {
                    "Me aparte aqui para escapar del vacio... Solo hablo en serio con quien domine las herramientas del lugar.",
                    "Vuelve llevando la " .. tostring(CAP_NAMES[rec.condVal] or "gorra especial") .. " y te entregare lo que guardo.",
                }
            end
            return res
        end

        rec.completed = true
        if Objects.npcData[npcId] then Objects.npcData[npcId].completed = true end
        res.awardStarId = rec.starId
        if rec.role == M.ROLE_ERMITANO then
            res.lines = {
                "Llegaste hasta mi rincon en " .. rec.biomeName .. ". Aqui caemos los que sobramos en otras realidades.",
                "No necesito esta estrella para vivir en paz. Llevatela contigo.",
            }
        else
            res.lines = {
                "Otro visitante desde la Periferia! Ya termine de cartografiar esta zona.",
                rec.hint,
                "Toma esta estrella que aparte antes de marcharme.",
            }
        end
        return res
    end

    -- 5) NPCs Ambientales
    if rec.role == M.ROLE_INCURSOR then
        res.lines = { "Paso por " .. rec.biomeName .. " tomando notas para mi diario de la Periferia.", rec.hint }
    elseif rec.role == M.ROLE_RECLAMADOR then
        res.lines = { "Llegue tarde... solo estoy vigilando si alguien logra invocar la Estrella Maestra aqui.", rec.hint }
    elseif rec.role == M.ROLE_ERMITANO then
        res.lines = {
            "En los corredores todo cambia sin avisar. Prefiero quedarme quieto en este fragmento olvidado.",
            "Si te vas vivo por el portal del inicio, tu diario recordara cuantas estrellas dejaste atras.",
        }
    else
        local echoLines = {
            "Juraria que la ultima vez que pise esta semilla el cielo y las sombras no eran iguales...",
            "Algunos pasajes hacia otras semillas solo se abren segun quien sostenga este mundo.",
            "Sientes eso? Como si este lugar hubiera sido arrancado de un juego que nadie termino.",
            "A veces las paredes de la Periferia ceden cuando uno se vuelve invisible. Solo digo.",
            "Si vuelves con otro anfitrion, puede que ni siquiera me encuentres aqui.",
        }
        res.lines = { echoLines[((rec.hostFlavor or 1) - 1) % #echoLines + 1], rec.hint }
    end

    return res
end

return M
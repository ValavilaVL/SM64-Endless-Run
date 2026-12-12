-- world/hub.lua
-- Hub Minimo (Sala Ancla de la Periferia del Vacio) + Portal de Salida Voluntaria en semillas.
-- Construido 100% en Lua sobre LEVEL_INF_ARENA reutilizando los actores C existentes.

local M = {}

local PRNGMod = nil
local Objects = nil
local Storage = nil

local portalIdSeq   = 0
local terminalIdSeq = 0

function M.init(prngModule, objectsModule, storageModule)
    PRNGMod = prngModule
    Objects = objectsModule
    Storage = storageModule
end

local function spawn_hub_block(x, y, z, sx, sy, sz, yaw, mat)
    return spawn_non_sync_object(Objects.id_bhvInfBlock, Objects.E_MODEL_INF_BLOCK, x, y, z, function(o)
        o.oFaceAngleYaw = PRNGMod.wrap_s16(yaw or 0)
        o.oMoveAngleYaw = o.oFaceAngleYaw
        obj_scale_xyz(o, sx, sy, sz)
        Objects.configure_surface_obj(o, "block", Objects.SURF_DEFAULT, mat or Objects.MAT_STONE, 250 * sx, 250 * sz, "block")
    end)
end

local function spawn_hub_wall(x, y, z, sx, sy, sz, yaw, mat)
    return spawn_non_sync_object(Objects.id_bhvInfWall, Objects.E_MODEL_INF_WALL, x, y, z, function(o)
        o.oFaceAngleYaw = PRNGMod.wrap_s16(yaw or 0)
        o.oMoveAngleYaw = o.oFaceAngleYaw
        obj_scale_xyz(o, sx, sy, sz)
        Objects.configure_surface_obj(o, "wall", Objects.SURF_DEFAULT, mat or Objects.MAT_STONE, 250 * sx, 50 * sz, "wall")
    end)
end

local function spawn_hub_pillar(x, y, z, sRad, sy, mat)
    return spawn_non_sync_object(Objects.id_bhvInfPillar, Objects.E_MODEL_INF_PILLAR, x, y, z, function(o)
        obj_scale_xyz(o, sRad, sy, sRad)
        Objects.configure_surface_obj(o, "pillar", Objects.SURF_DEFAULT, mat or Objects.MAT_STONE, 160 * sRad, 160 * sRad, "pillar")
    end)
end

local function spawn_decor_flame(model, x, y, z)
    if not model then return end
    spawn_non_sync_object(Objects.id_bhvInfWater, model, x, y, z, function(o)
        o.oHomeY = y
        obj_scale(o, 1.35)
        Objects.track_local_obj(o, "decor")
    end)
end

-- ============================================================
-- SALA DE ESTAR (HUB MINIMO DE FASE 3)
-- ============================================================
function M.build_hub()
    portalIdSeq   = 0
    terminalIdSeq = 0

    -- Secar cualquier agua residual
    Objects.apply_water_level(nil, Objects.WATER_COASTAL)

    -- 1) Suelo principal de la sala de estar (1800 x 1800u, a ras con el spawn en y=0)
    spawn_hub_block(0, -2, 0, 3.6, 3.0, 3.6, 0, Objects.MAT_STONE)

    -- Alfombra / plataforma central sutil de descanso
    spawn_non_sync_object(Objects.id_bhvInfOcta, Objects.E_MODEL_INF_OCTA, 0, 4, -80, function(o)
        obj_scale_xyz(o, 1.55, 0.25, 1.55)
        Objects.configure_surface_obj(o, "octa", Objects.SURF_DEFAULT, Objects.MAT_GRASS, 405, 405, "octa")
    end)

    -- 2) Cuatro muros perimetrales cerrados (sala de +-850u, alto 750u)
    spawn_hub_wall(0,    -20,  850, 3.6, 1.55, 1.1, 0,       Objects.MAT_STONE) -- Sur
    spawn_hub_wall(0,    -20, -850, 3.6, 1.55, 1.1, 0,       Objects.MAT_STONE) -- Norte
    spawn_hub_wall(850,  -20,    0, 3.6, 1.55, 1.1, 0x4000,  Objects.MAT_STONE) -- Este (pared del Cuadro)
    spawn_hub_wall(-850, -20,    0, 3.6, 1.55, 1.1, 0x4000,  Objects.MAT_STONE) -- Oeste (zona del Diario)

    -- 3) Cuatro columnas de esquina + braseros calidos
    local corners = {
        {  680,  680 }, { -680,  680 },
        {  680, -680 }, { -680, -680 },
    }
    for idx, c in ipairs(corners) do
        spawn_hub_pillar(c[1], 0, c[2], 0.85, 1.25, Objects.MAT_STONE)
        local fx = (c[1] > 0) and (c[1] - 115) or (c[1] + 115)
        local fz = (c[2] > 0) and (c[2] - 115) or (c[2] + 115)
        spawn_decor_flame((idx <= 2) and E_MODEL_RED_FLAME or E_MODEL_BLUE_FLAME, fx, 65, fz)
    end

    -- 4) Mobiliario minimo de sala de estar (bancas y mesa baja en el lado Norte)
    spawn_hub_block(-260, 58, -560, 0.95, 0.65, 0.42, 0, Objects.MAT_SAND)
    spawn_hub_block( 260, 58, -560, 0.95, 0.65, 0.42, 0, Objects.MAT_SAND)
    spawn_hub_block(   0, 52, -420, 0.72, 0.58, 0.48, 0, Objects.MAT_GRASS)

    -- 5) EL CUADRO (lado Este: marco + lienzo oscuro + portal interactivo)
    -- Lienzo oscuro del cuadro pegado a la pared Este
    spawn_hub_block(785, 290, 0, 0.14, 3.4, 1.05, 0, Objects.MAT_VOID)
    -- Marco del cuadro (superior, inferior y laterales)
    spawn_hub_block(772, 470,    0, 0.18, 0.36, 1.22, 0, Objects.MAT_SAND)
    spawn_hub_block(772, 110,    0, 0.18, 0.36, 1.22, 0, Objects.MAT_SAND)
    spawn_hub_block(772, 290,  285, 0.18, 3.60, 0.16, 0, Objects.MAT_SAND)
    spawn_hub_block(772, 290, -285, 0.18, 3.60, 0.16, 0, Objects.MAT_SAND)
    -- Escaloncito bajo el cuadro
    spawn_hub_block(685, 36, 0, 0.48, 0.45, 1.15, 0, Objects.MAT_STONE)

    portalIdSeq = portalIdSeq + 1
    local paintId = portalIdSeq
    Objects.portalData[paintId] = {
        kind          = Objects.PORTAL_HUB_PAINTING,
        label         = "Salta al Cuadro o pulsa [B] para entrar a una Semilla",
        requireButton = false,
        param         = nil,
    }
    spawn_non_sync_object(Objects.id_bhvInfPortal, E_MODEL_STAR, 695, 210, 0, function(o)
        o.oBehParams = paintId
        obj_scale(o, 0.65)
        Objects.track_local_obj(o, "portal")
    end)

    -- 6) ATRIL DEL DIARIO (lado Oeste)
    spawn_hub_block(-540, 72, 80, 0.46, 0.80, 0.46, 0, Objects.MAT_STONE)
    terminalIdSeq = terminalIdSeq + 1
    local termId = terminalIdSeq
    Objects.terminalData[termId] = {
        kind  = Objects.TERM_JOURNAL,
        label = "[B] Abrir Diario de Semillas",
    }
    spawn_non_sync_object(Objects.id_bhvInfTerminal, E_MODEL_BLUE_FLAME or E_MODEL_SPARKLES, -540, 128, 80, function(o)
        o.oBehParams = termId
        obj_scale(o, 1.45)
        Objects.track_local_obj(o, "terminal")
    end)

    -- Trofeo simbolico sobre la mesa si el jugador ya sello al menos 1 semilla
    if Storage and Storage.get_journal_stats().sealedSeeds > 0 then
        spawn_decor_flame(E_MODEL_STAR, 0, 125, -420)
    end
end

-- ============================================================
-- PORTAL DE SALIDA VOLUNTARIA SEGURA EN SEMILLAS (JUNTO AL SPAWN ACTIVO)
-- ============================================================
function M.spawn_seed_exit_portal(sx, sy, sz)
    portalIdSeq = portalIdSeq + 1
    local exitId = portalIdSeq
    Objects.portalData[exitId] = {
        kind          = Objects.PORTAL_SEED_EXIT,
        label         = "[B] Volver a la Sala de Estar (Revelar estrellas faltantes)",
        requireButton = true,
        param         = nil,
    }

    local px = (sx or 0) - 245
    local py = (sy or 0)
    local pz = (sz or 0) - 245

    spawn_hub_block(px, py + 24, pz, 0.34, 0.32, 0.34, 0, Objects.MAT_STONE)
    spawn_non_sync_object(Objects.id_bhvInfPortal, E_MODEL_BLUE_FLAME or E_MODEL_SPARKLES, px, py + 76, pz, function(o)
        o.oBehParams = exitId
        obj_scale(o, 1.45)
        Objects.track_local_obj(o, "portal")
    end)
end

return M
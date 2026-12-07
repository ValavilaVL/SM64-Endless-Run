-- ui/hud_menus.lua
-- HUD de exploracion Non-Stop (opacidad progresiva lista para Fase 3) + overlay /debug.

local M = {}

local PRNGMod  = nil
local Storage  = nil
local Objects  = nil
local WorldGen = nil
local LivesRun = nil

local function format_timer(ticks)
    local totalSec = math.max(0, (ticks or 0) / 30.0)
    local mins = math.floor(totalSec / 60)
    local secs = math.floor(totalSec % 60)
    return string.format("%02d:%02d", mins, secs)
end

local function draw_shadow_text(text, x, y, scale, r, g, b, a)
    djui_hud_set_color(0, 0, 0, math.floor((a or 255) * 0.75))
    djui_hud_print_text(text, x + 2, y + 2, scale)
    djui_hud_set_color(r, g, b, a or 255)
    djui_hud_print_text(text, x, y, scale)
end

local function on_hud_render()
    if gNetworkPlayers[0].currLevelNum ~= LEVEL_INF_ARENA then return end

    if hud_set_value and HUD_DISPLAY_FLAGS and HUD_DISPLAY_FLAG_CAMERA_AND_POWER then
        hud_set_value(HUD_DISPLAY_FLAGS, HUD_DISPLAY_FLAG_CAMERA_AND_POWER)
    end

    djui_hud_set_resolution(RESOLUTION_DJUI)
    djui_hud_set_font(FONT_NORMAL)

    local sw = djui_hud_get_screen_width()
    local sh = djui_hud_get_screen_height()

    -- Panel superior izquierdo: Semilla, Bioma, Topologia y Cronometro opcional
    local leftH = gGlobalSyncTable.timerActive and 96 or 74
    djui_hud_set_color(10, 14, 22, 165)
    djui_hud_render_rect(14, 14, 265, leftH)

    local bTag = (WorldGen.currentBiome and WorldGen.currentBiome.tag) or "DESCONOCIDO"
    local tTag = tostring(WorldGen.currentTopology or "?"):upper()
    if WorldGen.is_override_active() then
        tTag = tTag .. " DBG"
    end
    draw_shadow_text("SEMILLA: " .. tostring(gGlobalSyncTable.seed or 1), 24, 18, 0.56, 160, 215, 255, 255)
    draw_shadow_text(bTag .. "  [" .. tTag .. "]", 24, 42, 0.48, 225, 240, 230, 255)

    if gGlobalSyncTable.timerActive then
        draw_shadow_text("TIEMPO: " .. format_timer(gGlobalSyncTable.timerTicks), 24, 66, 0.54, 255, 195, 95, 255)
    end

    -- Panel superior derecho: Estrellas en semilla (total oculto por opacidad), Total, Monedas y Vidas
    djui_hud_set_color(10, 14, 22, 165)
    djui_hud_render_rect(sw - 224, 14, 210, 88)

    local seedStars  = WorldGen.get_current_seed_star_count(gGlobalSyncTable.seed or 1)
    local totalStars = Storage.get_total_stars()
    local myCoins    = gMarioStates[0].numCoins or 0

    draw_shadow_text(string.format("SEMILLA: * %d / ???", seedStars), sw - 212, 18, 0.55, 255, 230, 80, 255)
    draw_shadow_text(string.format("TOTAL: * %d   VIDAS: %d", totalStars, LivesRun.localLives), sw - 212, 42, 0.48, 225, 235, 245, 255)
    draw_shadow_text(string.format("MONEDAS: %03d / 100", myCoins), sw - 212, 66, 0.50, 255, 200, 90, 255)

    -- Overlay opcional de diagnostico (/debug)
    if LivesRun.localDebugHud then
        local st = WorldGen.stats
        djui_hud_set_color(10, 14, 22, 175)
        djui_hud_render_rect(14, sh - 86, 360, 72)
        draw_shadow_text(string.format("DBG | Plat: %d | C(R:%d E:%d Az:%d B:%d = %d)",
            st.platformsSpawned, st.mainPathCoins, st.detourCoins, st.blueCoinValue, st.boxCoins, st.totalCoins),
            22, sh - 78, 0.43, 150, 255, 175, 255)
        draw_shadow_text(string.format("HostID: %s | Anom: %d | Drop: %.2f%%",
            PRNGMod.format_hex_id(gGlobalSyncTable.hostId or 1), st.anomalyPreview, st.dropRollPct),
            22, sh - 54, 0.44, 195, 175, 255, 255)
        draw_shadow_text("Cmds: /seed /next /biome /topo /stats /hostid /timer",
            22, sh - 32, 0.40, 200, 210, 225, 230)
    end

    if LivesRun.bannerTimer > 0 and LivesRun.bannerText ~= "" then
        local bw = djui_hud_measure_text(LivesRun.bannerText) * 0.66
        draw_shadow_text(LivesRun.bannerText, (sw - bw) * 0.5, sh - 112, 0.66, 255, 240, 120, 255)
    end
end

function M.init(prngModule, storageModule, objectsModule, worldGenModule, livesRunModule)
    PRNGMod  = prngModule
    Storage  = storageModule
    Objects  = objectsModule
    WorldGen = worldGenModule
    LivesRun = livesRunModule

    hook_event(HOOK_ON_HUD_RENDER, on_hud_render)
end

return M
-- HUD: Brujula superior, Cronometro, Semilla, Tipo de Mapa y Tabla de Resultados

local function format_race_time(ticks)
    local totalSec = (ticks or 0) / 30.0
    local mins = math.floor(totalSec / 60)
    local secs = math.floor(totalSec % 60)
    local cs   = math.floor((totalSec * 100) % 100)
    return string.format("%02d:%02d.%02d", mins, secs, cs)
end

local function draw_shadow_text(text, x, y, scale, r, g, b, a)
    djui_hud_set_color(0, 0, 0, math.floor((a or 255) * 0.75))
    djui_hud_print_text(text, x + 2, y + 2, scale)
    djui_hud_set_color(r, g, b, a or 255)
    djui_hud_print_text(text, x, y, scale)
end

local function render_compass(sw)
    local m = gMarioStates[0]
    local dx = gMainStarPos.x - m.pos.x
    local dy = gMainStarPos.y - (m.pos.y + 80)
    local dz = gMainStarPos.z - m.pos.z
    local dist2d = math.sqrt(dx * dx + dz * dz)

    local camDx = gLakituState.focus.x - gLakituState.pos.x
    local camDz = gLakituState.focus.z - gLakituState.pos.z
    local camYaw = atan2s(camDz, camDx)
    local starYaw = atan2s(dz, dx)
    local rel = wrap_s16(starYaw - camYaw)

    local barW = 240
    local barH = 24
    local barX = (sw - barW) * 0.5
    local barY = 14

    djui_hud_set_color(10, 14, 22, 185)
    djui_hud_render_rect(barX, barY, barW, barH)

    djui_hud_set_color(255, 255, 255, 80)
    djui_hud_render_rect(sw * 0.5 - 1, barY + 2, 2, barH - 4)

    local norm = clamp_val(-rel / 16384.0, -1.0, 1.0)
    local markerX = (sw * 0.5) + norm * (barW * 0.44)

    local elevTag = ""
    if dy > 220 then
        elevTag = "^"
    elseif dy < -220 then
        elevTag = "v"
    end

    local icon = "*" .. elevTag
    local iw = djui_hud_measure_text(icon) * 0.88
    draw_shadow_text(icon, markerX - iw * 0.5, barY - 2, 0.88, 255, 220, 50, 255)

    local distMeters = math.floor(dist2d / 100)
    local distText = string.format("ESTRELLA: %dm", distMeters)
    local dw = djui_hud_measure_text(distText) * 0.52
    draw_shadow_text(distText, (sw - dw) * 0.5, barY + barH + 3, 0.52, 235, 235, 245, 235)
end

local function render_results_scoreboard(sw, sh)
    local players = {}
    for i = 0, MAX_PLAYERS - 1 do
        local np = gNetworkPlayers[i]
        if np and np.connected then
            local pst = gPlayerSyncTable[i]
            table.insert(players, {
                name       = np.name,
                stars      = (pst and pst.stars) or 0,
                roundStars = (pst and pst.roundStars) or 0,
                isWinner   = (np.globalIndex == gGlobalSyncTable.winnerGlobal),
            })
        end
    end

    table.sort(players, function(a, b)
        if a.stars ~= b.stars then return a.stars > b.stars end
        return a.name < b.name
    end)

    local boxW = 520
    local rowH = 34
    local boxH = 175 + (#players * rowH)
    local boxX = (sw - boxW) * 0.5
    local boxY = (sh - boxH) * 0.5

    djui_hud_set_color(12, 16, 26, 225)
    djui_hud_render_rect(boxX, boxY, boxW, boxH)
    djui_hud_set_color(255, 215, 60, 230)
    djui_hud_render_rect(boxX, boxY, boxW, 4)

    local title = "NIVEL COMPLETADO!"
    local tw = djui_hud_measure_text(title) * 1.15
    draw_shadow_text(title, (sw - tw) * 0.5, boxY + 14, 1.15, 255, 225, 70, 255)

    local winnerName = "Desconocido"
    local wLocal = network_local_index_from_global(gGlobalSyncTable.winnerGlobal)
    if wLocal >= 0 and gNetworkPlayers[wLocal] then
        winnerName = gNetworkPlayers[wLocal].name
    end

    local sub = string.format("Ganador: %s   |   Tiempo: %s", winnerName, format_race_time(gGlobalSyncTable.finishTicks))
    local subW = djui_hud_measure_text(sub) * 0.65
    draw_shadow_text(sub, (sw - subW) * 0.5, boxY + 58, 0.65, 130, 255, 150, 255)

    local seedStr = "Semilla: " .. tostring(gGlobalSyncTable.seed) .. "  (" .. tostring(gCurrentBiomeTag) .. ")"
    local sW = djui_hud_measure_text(seedStr) * 0.55
    draw_shadow_text(seedStr, (sw - sW) * 0.5, boxY + 84, 0.55, 185, 210, 240, 240)

    local y = boxY + 118
    djui_hud_set_color(255, 255, 255, 45)
    djui_hud_render_rect(boxX + 20, y - 4, boxW - 40, 2)
    draw_shadow_text("JUGADOR", boxX + 30, y, 0.6, 200, 200, 210, 255)
    draw_shadow_text("ESTRELLAS", boxX + boxW - 155, y, 0.6, 255, 220, 80, 255)

    y = y + 28
    for idx, p in ipairs(players) do
        if idx % 2 == 1 then
            djui_hud_set_color(255, 255, 255, 18)
            djui_hud_render_rect(boxX + 20, y - 3, boxW - 40, rowH - 4)
        end

        local r, g, b = 240, 240, 245
        if p.isWinner then
            r, g, b = 255, 230, 90
        end

        local rankText = string.format("%d. %s", idx, p.name)
        draw_shadow_text(rankText, boxX + 30, y, 0.68, r, g, b, 255)

        local starStr = string.format("* %d", p.stars)
        if p.roundStars > 0 then
            starStr = starStr .. string.format(" (+%d)", p.roundStars)
        end
        draw_shadow_text(starStr, boxX + boxW - 155, y, 0.68, 255, 220, 70, 255)
        y = y + rowH
    end

    local nextSec = math.max(1, math.ceil((gGlobalSyncTable.stateTimer or 0) / 30.0))
    local footer = string.format("Siguiente semilla aleatoria en %d...", nextSec)
    local fw = djui_hud_measure_text(footer) * 0.6
    draw_shadow_text(footer, (sw - fw) * 0.5, boxY + boxH - 28, 0.6, 175, 215, 255, 255)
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

    render_compass(sw)

    -- Panel superior izquierdo: Cronometro, Semilla, Tipo y Enemigos
    djui_hud_set_color(10, 14, 22, 165)
    djui_hud_render_rect(14, 14, 242, 92)

    local timeStr = format_race_time(gGlobalSyncTable.raceTicks)
    draw_shadow_text("TIEMPO: " .. timeStr, 24, 18, 0.64, 255, 255, 255, 255)
    draw_shadow_text("SEMILLA: " .. tostring(gGlobalSyncTable.seed), 24, 42, 0.52, 160, 215, 255, 255)

    local enemyTag = gGlobalSyncTable.enemiesEnabled and "ON" or "OFF"
    local er, eg, eb = 120, 245, 140
    if not gGlobalSyncTable.enemiesEnabled then er, eg, eb = 240, 130, 130 end
    draw_shadow_text("MAPA: " .. tostring(gCurrentBiomeTag) .. " | ENEM: " .. enemyTag, 24, 66, 0.46, er, eg, eb, 255)

    -- Panel superior derecho: Estrellas propias y Monedas
    djui_hud_set_color(10, 14, 22, 165)
    djui_hud_render_rect(sw - 205, 14, 191, 60)

    local myStars = gPlayerSyncTable[0].stars or 0
    local myCoins = gMarioStates[0].numCoins or 0
    draw_shadow_text(string.format("ESTRELLAS: * %d", myStars), sw - 193, 20, 0.65, 255, 225, 70, 255)
    draw_shadow_text(string.format("MONEDAS: %03d / 100", myCoins), sw - 193, 45, 0.56, 255, 200, 90, 255)

    if gGlobalSyncTable.state == STATE_COUNTDOWN then
        local sec = math.max(1, math.ceil((gGlobalSyncTable.stateTimer or 1) / 30.0))
        local numStr = tostring(sec)
        local nw = djui_hud_measure_text(numStr) * 2.6
        draw_shadow_text(numStr, (sw - nw) * 0.5, sh * 0.34, 2.6, 255, 225, 65, 255)

        local hint = tostring(gCurrentBiomeTag) .. " - SEMILLA " .. tostring(gGlobalSyncTable.seed)
        local hw = djui_hud_measure_text(hint) * 0.68
        draw_shadow_text(hint, (sw - hw) * 0.5, sh * 0.34 + 92, 0.68, 230, 240, 255, 255)
    end

    if gGlobalSyncTable.state == STATE_RESULTS then
        render_results_scoreboard(sw, sh)
    end

    if gBannerTimer > 0 and gBannerText ~= "" then
        local bw = djui_hud_measure_text(gBannerText) * 0.7
        draw_shadow_text(gBannerText, (sw - bw) * 0.5, sh - 88, 0.7, 255, 240, 120, 255)
    end

    draw_shadow_text("D-Izq: Guardar CP | D-Arr: Ir a CP | D-Abj: Inicio", 16, sh - 28, 0.48, 215, 220, 230, 210)
end

hook_event(HOOK_ON_HUD_RENDER, on_hud_render)
-- ui/hud_menus.lua
-- HUD responsivo (movil + PC), opacidad progresiva, Hub, temporizador local del Interruptor
-- Temporal (sin barra para Interruptor Azul), Diario completo paginado/filtrable y caja de
-- dialogo DJUI con disparo diferido de recompensas/jefes al cierre.

local M = {}

local PRNGMod  = nil
local Storage  = nil
local Net      = nil
local Objects  = nil
local Biomes   = nil
local WorldGen = nil
local LivesRun = nil

local FILTERS = {
    { id = "all",        label = "TODAS"       },
    { id = "incomplete", label = "INCOMPLETAS" },
    { id = "sealed",     label = "SELLADAS"    },
}
local PAGE_ROWS = 6 -- 6 filas amplias con tipografia grande y legible en movil y PC

local journalOpen    = false
local journalFilter  = 1
local journalCursor  = 1
local journalPage    = 1
local dialogueState  = nil -- { speaker, roleTag, roleRgb, lines, index }
local navCooldown    = 0
local unlockCooldown = 0

local function get_ui_scale(sw, sh)
    local raw = math.min((sh or 720) / 600.0, (sw or 1280) / 1040.0)
    return PRNGMod.clamp_val(raw, 0.80, 2.15)
end

local function format_timer(ticks)
    local totalSec = math.max(0, (ticks or 0) / 30.0)
    local mins = math.floor(totalSec / 60)
    local secs = math.floor(totalSec % 60)
    return string.format("%02d:%02d", mins, secs)
end

local function draw_shadow_text(text, x, y, scale, r, g, b, a)
    local off = math.max(2, math.floor(scale * 2.5))
    djui_hud_set_color(0, 0, 0, math.floor((a or 255) * 0.80))
    djui_hud_print_text(text, x + off, y + off, scale)
    djui_hud_set_color(r, g, b, a or 255)
    djui_hud_print_text(text, x, y, scale)
end

local function draw_panel(x, y, w, h, bgA, br, bg, bb, borderPx)
    local b = borderPx or 2
    djui_hud_set_color(10, 14, 22, bgA or 190)
    djui_hud_render_rect(x, y, w, h)
    djui_hud_set_color(br or 95, bg or 130, bb or 185, 220)
    djui_hud_render_rect(x, y, w, b)
    djui_hud_render_rect(x, y + h - b, w, b)
    djui_hud_render_rect(x, y, b, h)
    djui_hud_render_rect(x + w - b, y, b, h)
end

local function play_ui_sound(snd)
    local m = gMarioStates[0]
    if m and m.marioObj and snd then
        play_sound(snd, m.marioObj.header.gfx.cameraToObject)
    end
end

local function wrap_text(text, maxWidthPx, scale)
    local out = {}
    local line = ""
    for word in tostring(text or ""):gmatch("%S+") do
        local trial = (line == "") and word or (line .. " " .. word)
        if (djui_hud_measure_text(trial) * scale) <= maxWidthPx then
            line = trial
        else
            if line ~= "" then table.insert(out, line) end
            line = word
        end
    end
    if line ~= "" then table.insert(out, line) end
    if #out == 0 then table.insert(out, "") end
    return out
end

local function truncate_text(text, maxWidthPx, scale)
    local s = tostring(text or "")
    if (djui_hud_measure_text(s) * scale) <= maxWidthPx then
        return s
    end
    while #s > 3 and (djui_hud_measure_text(s .. "...") * scale) > maxWidthPx do
        s = s:sub(1, #s - 1)
    end
    return s .. "..."
end

-- ============================================================
-- CONTROL DE MENUS Y ENTRADA (DIARIO + DIALOGOS)
-- ============================================================
local function sync_lock_state()
    if Objects then
        Objects.interactionLocked = journalOpen or (dialogueState ~= nil) or (unlockCooldown > 0)
    end
end

-- Cierre silencioso (usado al cambiar de semilla o volver al Hub)
function M.close_all_menus()
    journalOpen    = false
    dialogueState  = nil
    unlockCooldown = 12
    sync_lock_state()
end

-- Cierre normal de dialogo: dispara recompensas diferidas o inicio de combate contra Jefe
local function finish_dialogue()
    dialogueState  = nil
    unlockCooldown = 16
    sync_lock_state()
    if LivesRun and LivesRun.on_dialogue_closed then
        LivesRun.on_dialogue_closed()
    end
end

function M.open_journal()
    if dialogueState ~= nil then return end
    journalOpen   = true
    journalCursor = 1
    journalPage   = 1
    navCooldown   = 10
    sync_lock_state()
    play_ui_sound(SOUND_MENU_CLICK_FILE_SELECT or SOUND_GENERAL_COIN)
end

function M.toggle_journal()
    if dialogueState ~= nil then return end
    if journalOpen then
        M.close_all_menus()
        play_ui_sound(SOUND_MENU_CHANGE_SELECT or SOUND_GENERAL_COIN)
    else
        M.open_journal()
    end
end

function M.open_dialogue(res)
    if not res or not res.lines or #res.lines == 0 then
        if LivesRun and LivesRun.on_dialogue_closed then
            LivesRun.on_dialogue_closed()
        end
        return
    end
    journalOpen   = false
    dialogueState = {
        speaker = res.speaker or "Habitante",
        roleTag = res.roleTag or "PERIFERIA",
        roleRgb = res.roleRgb or { 190, 215, 255 },
        lines   = res.lines,
        index   = 1,
    }
    navCooldown = 14
    sync_lock_state()
    play_ui_sound(SOUND_MENU_READ_SIGN or SOUND_MENU_CHANGE_SELECT or SOUND_GENERAL_COIN)
end

local function handle_menu_input(m)
    if navCooldown > 0 then navCooldown = navCooldown - 1 end
    if unlockCooldown > 0 then unlockCooldown = unlockCooldown - 1 end
    sync_lock_state()

    local bp = m.controller.buttonPressed or 0
    local sx = m.controller.stickX or 0
    local sy = m.controller.stickY or 0

    -- 1) Dialogo activo (NPC o Soberano)
    if dialogueState ~= nil then
        if navCooldown == 0 and ((bp & (A_BUTTON | B_BUTTON | START_BUTTON)) ~= 0) then
            if (bp & START_BUTTON) ~= 0 then
                play_ui_sound(SOUND_MENU_CHANGE_SELECT or SOUND_GENERAL_COIN)
                finish_dialogue()
            elseif dialogueState.index < #dialogueState.lines then
                dialogueState.index = dialogueState.index + 1
                navCooldown = 11
                play_ui_sound(SOUND_MENU_CHANGE_SELECT or SOUND_GENERAL_COIN)
            else
                play_ui_sound(SOUND_MENU_CHANGE_SELECT or SOUND_GENERAL_COIN)
                finish_dialogue()
            end
        end
        return true
    end

    -- 2) Diario abierto
    if journalOpen then
        local filterId = FILTERS[journalFilter].id
        local entries  = Storage.get_journal_entries(filterId)
        local total    = #entries
        local maxPage  = math.max(1, math.ceil(total / PAGE_ROWS))

        if journalPage > maxPage then journalPage = maxPage end
        local pageStart = (journalPage - 1) * PAGE_ROWS + 1
        local pageEnd   = math.min(total, journalPage * PAGE_ROWS)
        local pageCount = math.max(0, pageEnd - pageStart + 1)
        if pageCount == 0 then
            journalCursor = 1
        elseif journalCursor > pageCount then
            journalCursor = pageCount
        end

        if navCooldown == 0 then
            if (bp & (B_BUTTON | START_BUTTON | L_TRIG)) ~= 0 then
                M.close_all_menus()
                play_ui_sound(SOUND_MENU_CHANGE_SELECT or SOUND_GENERAL_COIN)
                return true
            end

            if (bp & (R_TRIG | Z_TRIG)) ~= 0 then
                journalFilter = (journalFilter % #FILTERS) + 1
                journalPage   = 1
                journalCursor = 1
                navCooldown   = 10
                play_ui_sound(SOUND_MENU_CHANGE_SELECT or SOUND_GENERAL_COIN)
                return true
            end

            if (bp & L_JPAD) ~= 0 or sx < -45 then
                if journalPage > 1 then
                    journalPage   = journalPage - 1
                    journalCursor = 1
                    navCooldown   = 10
                    play_ui_sound(SOUND_MENU_CHANGE_SELECT or SOUND_GENERAL_COIN)
                end
                return true
            elseif (bp & R_JPAD) ~= 0 or sx > 45 then
                if journalPage < maxPage then
                    journalPage   = journalPage + 1
                    journalCursor = 1
                    navCooldown   = 10
                    play_ui_sound(SOUND_MENU_CHANGE_SELECT or SOUND_GENERAL_COIN)
                end
                return true
            end

            if pageCount > 0 then
                if (bp & U_JPAD) ~= 0 or sy > 45 then
                    journalCursor = (journalCursor <= 1) and pageCount or (journalCursor - 1)
                    navCooldown   = 8
                    play_ui_sound(SOUND_MENU_CHANGE_SELECT or SOUND_GENERAL_COIN)
                    return true
                elseif (bp & D_JPAD) ~= 0 or sy < -45 then
                    journalCursor = (journalCursor >= pageCount) and 1 or (journalCursor + 1)
                    navCooldown   = 8
                    play_ui_sound(SOUND_MENU_CHANGE_SELECT or SOUND_GENERAL_COIN)
                    return true
                end
            end

            if (bp & A_BUTTON) ~= 0 and pageCount > 0 then
                local chosen = entries[pageStart + journalCursor - 1]
                if chosen then
                    navCooldown = 14
                    local ok = LivesRun.enter_seed_from_journal(chosen.seed)
                    if ok then
                        M.close_all_menus()
                    end
                end
                return true
            end
        end
        return true
    end

    -- 3) Atajo rapido [L] para abrir el Diario (bloqueado durante camara preview o canon)
    local inCannon = (m.action == ACT_IN_CANNON or m.action == ACT_SHOT_FROM_CANNON)
    if (not inCannon) and (not Objects.activePreview) and unlockCooldown == 0 and navCooldown == 0 and ((bp & L_TRIG) ~= 0) then
        M.open_journal()
        return true
    end

    return false
end

-- ============================================================
-- RENDERIZADO DE COMPONENTES UI (ESCALADO RESPONSIVO)
-- ============================================================

-- Unicamente para el Interruptor Temporal local (el Interruptor Azul usa audio vanilla sin barra)
local function render_timed_switch_bar(sw, u)
    local lt = Objects.activeLocalTimer
    if not lt or (lt.ticks or 0) <= 0 then return end

    local barW = math.min(math.floor(330 * u), math.floor(sw * 0.44))
    local barH = math.floor(62 * u)
    local x    = (sw - barW) * 0.5
    local y    = math.floor(14 * u)
    local pad  = math.floor(12 * u)
    local isPreview = (lt.previewTicks or 0) > 0

    local r, g, b = 205, 135, 255
    if isPreview then
        r, g, b = 255, 225, 115
    elseif lt.ticks <= 90 and ((Objects.worldTick % 8) < 4) then
        r, g, b = 255, 105, 85
    end

    draw_panel(x, y, barW, barH, 195, r, g, b, math.max(2, math.floor(2 * u)))
    local lblScale = 0.58 * u
    local header = isPreview
        and "OBSERVA EL OBJETIVO..."
        or (tostring(lt.label or "TEMPORAL") .. "  " .. string.format("%.1fs", lt.ticks / 30.0))
    header = truncate_text(header, barW - pad * 2, lblScale)
    draw_shadow_text(header, x + pad, y + math.floor(8 * u), lblScale, r, g, b, 255)

    local ratio = isPreview and 1.0 or math.max(0.0, math.min(1.0, lt.ticks / math.max(1, lt.maxTicks or 240)))
    local trackY = y + math.floor(38 * u)
    local trackH = math.max(6, math.floor(12 * u))
    djui_hud_set_color(30, 38, 52, 225)
    djui_hud_render_rect(x + pad, trackY, barW - pad * 2, trackH)
    djui_hud_set_color(r, g, b, 245)
    djui_hud_render_rect(x + pad, trackY, math.floor((barW - pad * 2) * ratio), trackH)
end

local function render_extraction_card(sw, u)
    if (LivesRun.extractionTimer or 0) <= 0 then return end
    local ex = LivesRun.lastExtractionSummary
    if not ex then return end

    local w = math.min(math.floor(560 * u), math.floor(sw * 0.84))
    local h = math.floor(118 * u)
    local x = (sw - w) * 0.5
    local y = math.floor(124 * u)
    local pad = math.floor(16 * u)
    local br, bg, bb = ex.mastery and 110 or 255, ex.mastery and 245 or 210, ex.mastery and 165 or 95

    draw_panel(x, y, w, h, 212, br, bg, bb, math.max(2, math.floor(2.5 * u)))
    local dbgTag = ex.isDebug and " [DEBUG]" or ""
    local s1 = 0.56 * u
    local s2 = 0.64 * u
    local s3 = 0.54 * u

    draw_shadow_text(
        truncate_text(string.format("EXTRACCION — SEMILLA #%d%s", ex.seed, dbgTag), w - pad * 2, s1),
        x + pad, y + math.floor(10 * u), s1, 175, 220, 255, 255
    )
    draw_shadow_text(
        truncate_text(string.format("%s [%s]  |  * %d / %d", ex.biomeTag, ex.topology, ex.starsGot, ex.targetStars), w - pad * 2, s2),
        x + pad, y + math.floor(42 * u), s2, 245, 248, 252, 255
    )

    if ex.mastery then
        draw_shadow_text(
            truncate_text("SEMILLA SELLADA! Reingreso gratis desde el Diario.", w - pad * 2, s3),
            x + pad, y + math.floor(78 * u), s3, 120, 255, 175, 255
        )
    else
        draw_shadow_text(
            truncate_text(string.format("Faltaron %d estrella(s). Consulta el Diario [L].", ex.missing), w - pad * 2, s3),
            x + pad, y + math.floor(78 * u), s3, 255, 220, 110, 255
        )
    end
end

local function render_dialogue(sw, sh, u)
    local dlg = dialogueState
    if not dlg then return end

    local w = math.min(math.floor(760 * u), math.floor(sw * 0.88))
    local h = math.min(math.floor(215 * u), math.floor(sh * 0.40))
    local x = (sw - w) * 0.5
    -- Elevado sobre los botones tactiles inferiores en Android
    local y = sh - h - math.floor(sh * 0.14)
    local pad = math.floor(22 * u)

    local cr = dlg.roleRgb[1] or 180
    local cg = dlg.roleRgb[2] or 215
    local cb = dlg.roleRgb[3] or 255

    draw_panel(x, y, w, h, 232, cr, cg, cb, math.max(2, math.floor(3 * u)))

    local headScale = 0.72 * u
    local pageScale = 0.56 * u
    local bodyScale = 0.64 * u
    local footScale = 0.52 * u

    local header = string.format("%s  [%s]", tostring(dlg.speaker), tostring(dlg.roleTag))
    draw_shadow_text(truncate_text(header, w - pad * 2 - math.floor(90 * u), headScale), x + pad, y + math.floor(14 * u), headScale, cr, cg, cb, 255)

    local pageTag = string.format("%d / %d", dlg.index, #dlg.lines)
    local pw = djui_hud_measure_text(pageTag) * pageScale
    draw_shadow_text(pageTag, x + w - pw - pad, y + math.floor(18 * u), pageScale, 195, 210, 230, 240)

    local text = dlg.lines[dlg.index] or ""
    local wrapped = wrap_text(text, w - pad * 2, bodyScale)
    local lineStep = math.floor(32 * u)
    for i = 1, math.min(3, #wrapped) do
        draw_shadow_text(wrapped[i], x + pad, y + math.floor(58 * u) + (i - 1) * lineStep, bodyScale, 245, 248, 252, 255)
    end

    local foot = (dlg.index < #dlg.lines) and "[A / B] Siguiente   |   [START] Saltar" or "[A / B] Continuar"
    local fw = djui_hud_measure_text(foot) * footScale
    draw_shadow_text(foot, x + w - fw - pad, y + h - math.floor(34 * u), footScale, 255, 230, 125, 245)
end

local function render_journal(sw, sh, u)
    local w = math.min(math.floor(920 * u), math.floor(sw * 0.94))
    local h = math.min(math.floor(525 * u), math.floor(sh * 0.88))
    local x = (sw - w) * 0.5
    local y = (sh - h) * 0.5
    local pad = math.floor(20 * u)

    draw_panel(x, y, w, h, 238, 125, 190, 255, math.max(2, math.floor(3 * u)))

    local js = Storage.get_journal_stats()
    local titleScale = 0.76 * u
    local subScale   = 0.54 * u
    local tabScale   = 0.54 * u
    local colScale   = 0.50 * u
    local rowScale   = 0.56 * u
    local footScale  = 0.50 * u

    draw_shadow_text("DIARIO DE LA PERIFERIA DEL VACIO", x + pad, y + math.floor(14 * u), titleScale, 255, 230, 115, 255)
    draw_shadow_text(
        truncate_text(
            string.format("Semillas: %d  |  Selladas: %d  |  Estrellas: * %d  |  Tickets: %d",
                js.totalSeeds, js.sealedSeeds, js.totalStars, Storage.get_tickets()),
            w - pad * 2, subScale
        ),
        x + pad, y + math.floor(50 * u), subScale, 195, 220, 245, 255
    )

    -- Pestanas de filtro
    local tabX = x + pad
    local tabY = y + math.floor(84 * u)
    local tabH = math.floor(32 * u)
    for i, f in ipairs(FILTERS) do
        local active = (i == journalFilter)
        local tw = math.max(math.floor(135 * u), math.floor(djui_hud_measure_text(f.label) * tabScale + 28 * u))
        if active then
            djui_hud_set_color(60, 108, 170, 235)
            djui_hud_render_rect(tabX, tabY, tw, tabH)
            draw_shadow_text(f.label, tabX + math.floor(14 * u), tabY + math.floor(5 * u), tabScale, 255, 245, 150, 255)
        else
            djui_hud_set_color(24, 30, 44, 215)
            djui_hud_render_rect(tabX, tabY, tw, tabH)
            draw_shadow_text(f.label, tabX + math.floor(14 * u), tabY + math.floor(5 * u), tabScale, 170, 184, 204, 225)
        end
        tabX = tabX + tw + math.floor(10 * u)
    end

    local filterId = FILTERS[journalFilter].id
    local entries  = Storage.get_journal_entries(filterId)
    local total    = #entries
    local maxPage  = math.max(1, math.ceil(total / PAGE_ROWS))
    local pageStr  = string.format("Pag. %d / %d", journalPage, maxPage)
    local psw      = djui_hud_measure_text(pageStr) * tabScale
    draw_shadow_text(pageStr, x + w - psw - pad, tabY + math.floor(5 * u), tabScale, 190, 210, 235, 245)

    -- Columnas proporcionales al ancho del panel
    local colSeed  = x + pad + math.floor(8 * u)
    local colBiome = x + math.floor(w * 0.25)
    local colStars = x + math.floor(w * 0.62)
    local colState = x + math.floor(w * 0.80)
    local biomeMaxW = math.max(80, colStars - colBiome - math.floor(16 * u))

    local listY = y + math.floor(126 * u)
    local headH = math.floor(28 * u)
    djui_hud_set_color(30, 40, 58, 220)
    djui_hud_render_rect(x + pad, listY, w - pad * 2, headH)
    draw_shadow_text("SEMILLA",   colSeed,  listY + math.floor(4 * u), colScale, 175, 205, 240, 255)
    draw_shadow_text("BIOMA",     colBiome, listY + math.floor(4 * u), colScale, 175, 205, 240, 255)
    draw_shadow_text("ESTRELLAS", colStars, listY + math.floor(4 * u), colScale, 175, 205, 240, 255)
    draw_shadow_text("ESTADO",    colState, listY + math.floor(4 * u), colScale, 175, 205, 240, 255)

    local rowY = listY + headH + math.floor(6 * u)
    local rowH = math.floor(46 * u)
    local rowStep = math.floor(50 * u)

    if total == 0 then
        draw_shadow_text("No hay semillas registradas en este filtro.", colSeed, rowY + math.floor(34 * u), rowScale, 185, 195, 210, 235)
        draw_shadow_text("Salta al Cuadro de la Sala de Estar para entrar a un mundo.", colSeed, rowY + math.floor(74 * u), subScale, 155, 185, 220, 230)
    else
        local startIdx = (journalPage - 1) * PAGE_ROWS + 1
        local endIdx   = math.min(total, journalPage * PAGE_ROWS)

        for idx = startIdx, endIdx do
            local rowNum = idx - startIdx + 1
            local e = entries[idx]
            local selected = (rowNum == journalCursor)
            local ry = rowY + (rowNum - 1) * rowStep

            if selected then
                djui_hud_set_color(55, 92, 148, 230)
                djui_hud_render_rect(x + pad, ry, w - pad * 2, rowH)
            elseif (rowNum % 2) == 0 then
                djui_hud_set_color(18, 24, 36, 170)
                djui_hud_render_rect(x + pad, ry, w - pad * 2, rowH)
            end

            local bObj = Biomes.resolve(e.biome)
            local bTag = truncate_text((bObj and bObj.tag) or tostring(e.biome):upper(), biomeMaxW, rowScale)
            local starStr
            if e.mastery or (e.revealed and (e.targetStars or 0) > 0) then
                starStr = string.format("* %d / %d", e.starsGot, e.targetStars)
            else
                starStr = string.format("* %d / ???", e.starsGot)
            end

            local statusStr, sr, sg, sb
            if e.mastery then
                statusStr, sr, sg, sb = "SELLADA", 115, 255, 170
            elseif e.revealed and e.missing >= 0 then
                statusStr, sr, sg, sb = string.format("FALTAN %d", e.missing), 255, 210, 100
            else
                statusStr, sr, sg, sb = "EN CURSO", 165, 195, 235
            end

            local prefix = selected and "> " or "  "
            local textY = ry + math.floor(10 * u)
            draw_shadow_text(prefix .. "#" .. tostring(e.seed), x + pad + math.floor(4 * u), textY, rowScale, 235, 242, 255, 255)
            draw_shadow_text(bTag, colBiome, textY, rowScale, 218, 234, 228, 255)
            draw_shadow_text(starStr, colStars, textY, rowScale, 255, 232, 108, 255)
            draw_shadow_text(statusStr, colState, textY, rowScale, sr, sg, sb, 255)
        end
    end

    -- Pie de controles
    local footH = math.floor(34 * u)
    local footY = y + h - footH - math.floor(12 * u)
    djui_hud_set_color(20, 26, 38, 225)
    djui_hud_render_rect(x + pad, footY, w - pad * 2, footH)
    draw_shadow_text(
        truncate_text("[A] Entrar  |  [R/Z] Filtro  |  [Izq/Der] Pagina  |  [B/L] Cerrar", w - pad * 2 - 16, footScale),
        x + pad + math.floor(10 * u), footY + math.floor(7 * u), footScale, 215, 230, 248, 255
    )
end

-- ============================================================
-- RENDER PRINCIPAL DEL HUD
-- ============================================================
local function on_hud_render()
    if gNetworkPlayers[0].currLevelNum ~= LEVEL_INF_ARENA then return end

    if hud_set_value and HUD_DISPLAY_FLAGS and HUD_DISPLAY_FLAG_CAMERA_AND_POWER then
        hud_set_value(HUD_DISPLAY_FLAGS, HUD_DISPLAY_FLAG_CAMERA_AND_POWER)
    end

    djui_hud_set_resolution(RESOLUTION_DJUI)
    djui_hud_set_font(FONT_NORMAL)

    local sw = djui_hud_get_screen_width()
    local sh = djui_hud_get_screen_height()
    local u  = get_ui_scale(sw, sh)
    local inHub = Net.is_in_hub()

    local margin = math.floor(14 * u)
    local padX   = math.floor(12 * u)
    local sTitle = 0.66 * u
    local sSub   = 0.56 * u
    local sMini  = 0.50 * u
    local lineH  = math.floor(29 * u)

    if inHub then
        local js = Storage.get_journal_stats()
        local lw = math.min(math.floor(380 * u), math.floor(sw * 0.46))
        local lh = math.floor(102 * u)
        draw_panel(margin, margin, lw, lh, 175, 95, 135, 195, math.max(2, math.floor(2 * u)))
        draw_shadow_text("PERIFERIA DEL VACIO", margin + padX, margin + math.floor(8 * u), sTitle, 175, 220, 255, 255)
        draw_shadow_text("SALA DE ESTAR  |  [L] DIARIO", margin + padX, margin + math.floor(40 * u), sSub, 225, 240, 248, 255)
        draw_shadow_text("HostID: " .. PRNGMod.format_hex_id(Net.get_active_host_id()), margin + padX, margin + math.floor(70 * u), sMini, 185, 175, 245, 240)

        local rw = math.min(math.floor(300 * u), math.floor(sw * 0.42))
        local rh = math.floor(104 * u)
        local rx = sw - rw - margin
        draw_panel(rx, margin, rw, rh, 175, 95, 135, 195, math.max(2, math.floor(2 * u)))
        draw_shadow_text(string.format("TOTAL: * %d", js.totalStars), rx + padX, margin + math.floor(8 * u), sTitle, 255, 232, 95, 255)
        draw_shadow_text(string.format("SELLOS: %d / %d", js.sealedSeeds, js.totalSeeds), rx + padX, margin + math.floor(40 * u), sSub, 120, 255, 175, 255)
        draw_shadow_text(string.format("TICKETS: %d", Storage.get_tickets()), rx + padX, margin + math.floor(70 * u), sSub, 185, 220, 255, 255)

        render_extraction_card(sw, u)
    else
        local seed = gGlobalSyncTable.seed or 1
        local m    = gMarioStates[0]

        local capLabel = nil
        if m and (m.capTimer or 0) > 0 then
            local sec = math.ceil(m.capTimer / 30.0)
            if (m.flags & MARIO_WING_CAP) ~= 0 then
                capLabel = "WING CAP: " .. tostring(sec) .. "s"
            elseif (m.flags & MARIO_METAL_CAP) ~= 0 then
                capLabel = "METAL CAP: " .. tostring(sec) .. "s"
            elseif (m.flags & MARIO_VANISH_CAP) ~= 0 then
                capLabel = "VANISH CAP: " .. tostring(sec) .. "s"
            end
        end

        local leftRows = 2 + (gGlobalSyncTable.timerActive and 1 or 0) + (capLabel and 1 or 0)
        local lw = math.min(math.floor(385 * u), math.floor(sw * 0.46))
        local lh = math.floor(16 * u) + leftRows * lineH
        draw_panel(margin, margin, lw, lh, 175, 90, 130, 190, math.max(2, math.floor(2 * u)))

        local bTag = (WorldGen.currentBiome and WorldGen.currentBiome.tag) or "DESCONOCIDO"
        local tTag = tostring(WorldGen.currentTopology or "?"):upper()
        if WorldGen.is_override_active() then
            tTag = tTag .. " DBG"
        end
        draw_shadow_text(truncate_text("SEMILLA: " .. tostring(seed), lw - padX * 2, sTitle), margin + padX, margin + math.floor(8 * u), sTitle, 165, 220, 255, 255)
        draw_shadow_text(truncate_text(bTag .. " [" .. tTag .. "]", lw - padX * 2, sSub), margin + padX, margin + math.floor(8 * u) + lineH, sSub, 230, 242, 235, 255)

        local rowIdx = 2
        if gGlobalSyncTable.timerActive then
            draw_shadow_text("TIEMPO: " .. format_timer(gGlobalSyncTable.timerTicks), margin + padX, margin + math.floor(8 * u) + rowIdx * lineH, sSub, 255, 195, 95, 255)
            rowIdx = rowIdx + 1
        end
        if capLabel then
            draw_shadow_text(capLabel, margin + padX, margin + math.floor(8 * u) + rowIdx * lineH, sSub, 140, 240, 255, 255)
        end

        -- Panel superior derecho: Opacidad progresiva
        local seedStars  = WorldGen.get_current_seed_star_count(seed)
        local hasMastery = WorldGen.has_current_mastery(seed)
        local isRevealed = (not WorldGen.is_override_active()) and Storage.is_seed_revealed(seed)
        local totalStars = Storage.get_total_stars()
        local myCoins    = (m and m.numCoins) or 0
        local redGot     = Objects.count_collected(Objects.collectedRedCoins)
        local secGot     = Objects.count_collected(Objects.collectedSecrets)
        local showExtra  = (redGot > 0 and WorldGen.redCoinStarId ~= nil) or (secGot > 0 and WorldGen.secretStarId ~= nil)

        local rightRows = showExtra and 4 or 3
        local rw = math.min(math.floor(330 * u), math.floor(sw * 0.44))
        local rh = math.floor(16 * u) + rightRows * lineH
        local rx = sw - rw - margin
        draw_panel(rx, margin, rw, rh, 175, 90, 130, 190, math.max(2, math.floor(2 * u)))

        if hasMastery then
            local theme = Biomes.get_master_theme(WorldGen.currentBiome)
            local rgb = (theme and theme.rgb) or { 120, 255, 175 }
            local starLine = string.format("* %d/%d SELLO", seedStars, WorldGen.targetStarCount)
            draw_shadow_text(starLine, rx + padX, margin + math.floor(8 * u), sTitle, rgb[1], rgb[2], rgb[3], 255)
        elseif isRevealed then
            local starLine = string.format("SEMILLA: * %d / %d", seedStars, WorldGen.targetStarCount)
            draw_shadow_text(starLine, rx + padX, margin + math.floor(8 * u), sTitle, 255, 228, 115, 255)
        else
            local starLine = string.format("SEMILLA: * %d / ???", seedStars)
            draw_shadow_text(starLine, rx + padX, margin + math.floor(8 * u), sTitle, 255, 232, 85, 255)
        end

        draw_shadow_text(string.format("TOTAL: * %d  VIDAS: %d", totalStars, LivesRun.localLives), rx + padX, margin + math.floor(8 * u) + lineH, sSub, 230, 238, 248, 255)
        draw_shadow_text(string.format("MONEDAS: %03d / 100", myCoins), rx + padX, margin + math.floor(8 * u) + lineH * 2, sSub, 255, 205, 95, 255)

        if showExtra then
            local parts = {}
            if redGot > 0 and WorldGen.redCoinStarId then
                table.insert(parts, string.format("ROJAS:%d/8", redGot))
            end
            if secGot > 0 and WorldGen.secretStarId then
                table.insert(parts, string.format("SEC:%d/5", secGot))
            end
            draw_shadow_text(table.concat(parts, "  "), rx + padX, margin + math.floor(8 * u) + lineH * 3, sMini, 255, 125, 125, 255)
        end

        render_timed_switch_bar(sw, u)
    end

    -- Prompt interactivo cercano ([B] Hablar / Diario / Portal) — elevado sobre controles tactiles
    local prompt = Objects.get_nearby_prompt()
    if prompt and (not journalOpen) and (dialogueState == nil) and (not Objects.activePreview) then
        local pScale = 0.62 * u
        local maxPw  = math.floor(sw * 0.82)
        local pText  = truncate_text(prompt, maxPw - math.floor(32 * u), pScale)
        local pw     = math.floor(djui_hud_measure_text(pText) * pScale + 34 * u)
        local ph     = math.floor(44 * u)
        local px     = (sw - pw) * 0.5
        local py     = sh - ph - math.floor(sh * 0.16)
        draw_panel(px, py, pw, ph, 205, 140, 210, 255, math.max(2, math.floor(2 * u)))
        draw_shadow_text(pText, px + math.floor(17 * u), py + math.floor(10 * u), pScale, 248, 252, 255, 255)
    end

    -- Overlay opcional de diagnostico (/debug) — compacto arriba-izquierda debajo del panel principal
    if LivesRun.localDebugHud and (not journalOpen) and (dialogueState == nil) then
        local st = WorldGen.stats
        local ds = 0.46 * u
        local dw = math.min(math.floor(475 * u), math.floor(sw * 0.62))
        local dh = math.floor(104 * u)
        local dy = margin + math.floor(146 * u)
        djui_hud_set_color(10, 14, 22, 175)
        djui_hud_render_rect(margin, dy, dw, dh)

        if inHub then
            draw_shadow_text("DBG | SALA DE ESTAR (HUB) | [L] Diario", margin + 10, dy + math.floor(8 * u), ds, 150, 225, 255, 255)
            draw_shadow_text("HostID: " .. PRNGMod.format_hex_id(gGlobalSyncTable.hostId or 1), margin + 10, dy + math.floor(34 * u), ds, 195, 175, 255, 255)
            draw_shadow_text("Cmds: /seed /next /hub /diario /arch /biome /topo /npc /cabin", margin + 10, dy + math.floor(62 * u), ds * 0.92, 200, 210, 225, 235)
        else
            local seedStars = WorldGen.get_current_seed_star_count(gGlobalSyncTable.seed or 1)
            local meta = WorldGen.activeArchMeta or {}
            draw_shadow_text(string.format("DBG | * %d/%d (T%d) | Plat:%d | Arq:%d | NPC:%d %s",
                seedStars, WorldGen.targetStarCount, st.scaleTier, st.platformsSpawned,
                st.archetypeStars or 0, st.npcTotal or 0, st.hasCabin and "[CASA]" or ""),
                margin + 10, dy + math.floor(6 * u), ds, 255, 230, 110, 255)
            draw_shadow_text(string.format("Arq | Cap:%s | Can:%s | Tmp:%s | Boss:%s",
                tostring(meta.capVariant or "-"), tostring(meta.cannonVariant or "-"),
                tostring(meta.timedVariant or "-"), tostring(meta.bossName or "-")),
                margin + 10, dy + math.floor(30 * u), ds, 150, 255, 175, 255)
            draw_shadow_text(string.format("Monedas | R:%d E:%d Az:%d Rj:%d B:%d = %d",
                st.mainPathCoins, st.detourCoins, st.blueCoinValue, st.redCoinValue, st.boxCoins, st.totalCoins),
                margin + 10, dy + math.floor(54 * u), ds, 195, 175, 255, 255)
            draw_shadow_text("Cmds: /hub /diario /arch /biome /topo /stars /npc /cabin /stats",
                margin + 10, dy + math.floor(78 * u), ds * 0.92, 200, 210, 225, 235)
        end
    end

    -- Banner central de eventos (elevado sobre el prompt)
    if LivesRun.bannerTimer > 0 and LivesRun.bannerText ~= "" and (not journalOpen) and (dialogueState == nil) then
        local bScale = 0.76 * u
        local bText  = truncate_text(LivesRun.bannerText, math.floor(sw * 0.90), bScale)
        local bw     = djui_hud_measure_text(bText) * bScale
        draw_shadow_text(bText, (sw - bw) * 0.5, sh - math.floor(sh * 0.27), bScale, 255, 240, 120, 255)
    end

    -- Capas superiores: Dialogo de NPC/Jefe o Diario completo
    if dialogueState ~= nil then
        render_dialogue(sw, sh, u)
    elseif journalOpen then
        render_journal(sw, sh, u)
    end
end

function M.init(prngModule, storageModule, netModule, objectsModule, biomesModule, worldGenModule, livesRunModule)
    PRNGMod  = prngModule
    Storage  = storageModule
    Net      = netModule
    Objects  = objectsModule
    Biomes   = biomesModule
    WorldGen = worldGenModule
    LivesRun = livesRunModule

    LivesRun.uiCallbacks.openJournal     = M.open_journal
    LivesRun.uiCallbacks.toggleJournal   = M.toggle_journal
    LivesRun.uiCallbacks.openDialogue    = M.open_dialogue
    LivesRun.uiCallbacks.closeAllMenus   = M.close_all_menus
    LivesRun.uiCallbacks.handleMenuInput = handle_menu_input

    hook_event(HOOK_ON_HUD_RENDER, on_hud_render)
end

return M
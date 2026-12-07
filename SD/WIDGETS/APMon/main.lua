-- =============================================================================
-- APMon - EdgeTX Monitor for ArduPilot
-- File: SD/WIDGETS/APMon/main.lua
-- Purpose: Render the color dashboard, full-screen project menu and language selection.
-- Project version: 1.6.0
-- Updated: 2026-12-07
-- Authors: Christian Baun
-- Development assistance: OpenAI Codex CLI (code, tests and documentation)
-- SPDX-License-Identifier: Apache-2.0
-- License: Apache License, Version 2.0 (https://www.apache.org/licenses/LICENSE-2.0)
-- See LICENSE in the repository or SCRIPTS/APMON/LICENSE.txt in SD packages.
-- =============================================================================

-- Color widget, classic EdgeTX LCD API (2.x).
local function module(name, ...)
  local path = '/SCRIPTS/APMON/' .. name .. '.lua'
  local chunk, reason = loadScript(path)
  if not chunk then error('APMon: ' .. path .. ': ' .. tostring(reason or 'nicht ladbar')) end
  return chunk(...)
end
local core = module('core')
local config = module('config')
local tracker = module('armed_summary').new(config.relativeAltitudeSensor)
local summary = module('summary_view')
local receiver = module('pass', 32, tracker, true)
local i18n = module('i18n')
local project = module('project')
local diagnostics = module('diagnostics')
local setup = module('setup_check', module)
local gpsDetails = module('gps_details')
local profile = module('fc_profile')
local batterySetup = module('battery_setup')
local drawHUD, hudReadings
local options = {
  { 'Language', CHOICE, 1, i18n.choices }, { 'Clock', BOOL, 0 },
  { 'Display', CHOICE, 1, {'Standard', 'Compact'} },
}
local logo
local function drawLogo(zone, headerHeight)
  if not (Bitmap and Bitmap.open and lcd.drawBitmap) then return end
  -- Load once across instances. EdgeTX draws nothing for a missing or
  -- invalid bitmap, so older SD installs still work.
  if logo == nil then logo = Bitmap.open('/WIDGETS/APMon/logo.png') or false end
  if logo then lcd.drawBitmap(logo, zone.x + zone.w - 44, zone.y + math.floor((headerHeight - 32) / 2)) end
end
local function create(zone, opts)
  return { zone = zone, options = opts, monitor = core.new(config, receiver, tracker, profile) }
end
local function update(widget, opts)
  widget.options, widget.sessionLanguage, widget.sessionClock = opts, nil, nil
end
local function background(widget)
  if widget.arming and widget.arming.probe then
    widget.arming.result, widget.arming.probe = widget.arming.probe.cancel(), nil
  end
  widget.monitor:sample()
end
local function languageOf(widget)
  local index = widget.sessionLanguage or (widget.options and widget.options.Language)
  return i18n.languages[index] and index or 1
end
local function clockEnabled(widget)
  if widget.sessionClock ~= nil then return widget.sessionClock end
  return widget.options and widget.options.Clock == 1
end
local function setView(widget, view, focus)
  if widget.firmwareProbe and view ~= 'firmware' then
    widget.firmwareProbe.cancel()
    widget.firmwareProbe = nil
  end
  if widget.arming and view ~= 'arming' then
    if widget.arming.probe then widget.arming.probe.cancel() end
    widget.arming = nil
  end
  widget.view, widget.focus = view, focus
end
local menuW, warningW = 148, 196
local function menuCount(widget) return widget.monitor.betaflight and 9 or 8 end
local regularFont = SMLSIZE or 0
local headingFont = MIDSIZE or regularFont
local repoAddress = project.repo[1] .. project.repo[2]
local versionLabel = 'APMon ' .. project.version
local function layoutFor(widget, z, language)
  local layout = widget.menuLayout
  local choices = menuCount(widget)
  if layout and layout.width == z.w and layout.height == z.h and layout.choices == choices
      and layout.language == language then return layout end

  local regularFlags = regularFont + CUSTOM_COLOR
  local headingFlags = headingFont + CUSTOM_COLOR
  local _, smallHeight = lcd.sizeText('Ag', regularFlags)
  local _, largeHeight = lcd.sizeText('Ag', headingFlags)
  local inner = z.w - 24
  local subtitle, firmwares = i18n.text(language, 'EdgeTX-Telemetrie:'), 'ArduPilot & Betaflight'
  local combined = subtitle .. ' ' .. firmwares
  local subtitles = lcd.sizeText(combined, regularFlags) <= inner and {combined} or {subtitle, firmwares}
  local repo = lcd.sizeText(repoAddress, regularFlags) <= inner and {repoAddress} or project.repo
  -- EdgeTX devices can use different pixel sizes for the same font flag.
  -- Keep the full font box on the colored bar, with padding above and below.
  local header = math.max(38, largeHeight + 16)
  local clockFont = DBLSIZE or headingFont
  local clockWidth, clockHeight = lcd.sizeText('88:88', clockFont + CUSTOM_COLOR)
  local titleWidth = lcd.sizeText(project.title, headingFlags)
  local clockMaxWidth = z.w - 2 * (math.max(12 + titleWidth, 44) + 8)
  -- Allow a few extra header pixels, but prefer a smaller font over moving the telemetry rows down further.
  if clockHeight > header or clockWidth > clockMaxWidth then
    clockFont = headingFont
    _, clockHeight = lcd.sizeText('88:88', headingFlags)
  end
  header = math.max(header, clockHeight + 6)
  local subtitleY, step = header + 6, smallHeight + 4
  local repoY = math.max(108, subtitleY + #subtitles * step + 4)
  local versionWidth = lcd.sizeText(versionLabel, regularFlags)
  local versionInline = lcd.sizeText(repo[#repo], regularFlags) + versionWidth + 12 <= inner
  local versionY = repoY + (#repo - (versionInline and 1 or 0)) * step
  local divider = math.max(132, versionY + step + 4)
  local rowHeight = math.max(28, smallHeight + 9)
  local menuTop = divider + 10
  local menuRowHeight = math.max(smallHeight + 5, math.min(rowHeight, math.floor((z.h - menuTop + 3) / choices)))
  local languageTop = header + 14
  local messageStep = math.max(20, smallHeight + 2)
  layout = {
    width = z.w, height = z.h, header = header, choices = choices, language = language,
    clockFont = clockFont,
    subtitles = subtitles, subtitleY = subtitleY, repo = repo, repoY = repoY,
    versionY = versionY, versionWidth = versionWidth,
    divider = divider, menuTop = menuTop, languageTop = languageTop,
    smallHeight = smallHeight, step = step, rowHeight = rowHeight,
    menuRowHeight = menuRowHeight,
    menuRows = math.max(1, math.min(choices, math.floor((z.h - menuTop + 3) / menuRowHeight))),
    languageRows = math.max(1, math.min(5, math.floor((z.h - smallHeight - 16 - languageTop) / rowHeight))),
    footerY = z.h - messageStep - smallHeight - 6, messageStep = messageStep,
    buttonHeight = math.max(24, smallHeight + 6),
  }
  widget.menuLayout = layout
  return layout
end
local function rows(widget, layout)
  if widget.view == 'menu' then
    return layout.menuTop, math.max(1, widget.focus - layout.menuRows + 1), menuCount(widget), layout.menuRows
  end
  if widget.view == 'battery' then return layout.languageTop + 2 * layout.step, 1, batterySetup.count, batterySetup.count end
  local count = widget.view == 'profile' and 4 or #i18n.languages + 1
  return layout.languageTop, math.max(1, widget.focus - layout.languageRows + 1), count, layout.languageRows
end
local function messagePage(widget)
  return widget.view == 'messages' or widget.view == 'messageDetail' or widget.view == 'warningDetail'
end
local function diagnosticPage(widget)
  return widget.view == 'diagnostics' or widget.view == 'sensors'
end
local function summaryPage(widget)
  return widget.view == 'summary' or widget.view == 'summaryDetail'
end
local function diagnosticWindow(widget, z, layout)
  local top, back = layout.header + 8, z.h - layout.rowHeight - 12
  local listTop = top + layout.smallHeight + 6
  local visible = math.max(1, math.floor((back - layout.rowHeight - listTop) / layout.rowHeight))
  local count = #widget.monitor.sensorList
  local last = math.max(1, count - visible + 1)
  local first = math.min(widget.sensorFirst or 1, last)
  return top, back, listTop, visible, count, first, last
end
local diagnosticLabels = {'Sensoren', 'Bericht speichern', 'Einrichtungscheck', 'Zurück'}
local diagnosticBounds = {0, 21, 53, 83, 100}
local function diagnosticButton(z, index)
  local inner = z.w - 24
  local x = math.floor(inner * diagnosticBounds[index] / 100)
  local right = math.floor(inner * diagnosticBounds[index + 1] / 100)
  return 12 + x, right - x - (index < #diagnosticLabels and 4 or 0)
end
local function armingWindow(z, layout)
  local top, back = layout.header + 10, z.h - layout.rowHeight - 12
  local list = top + layout.step
  local step = layout.step
  return top, back, list, math.max(1, math.floor((back - step * 2 - list) / step))
end
local function armingElapsed(result)
  return result and result.time and getTime() - result.time
end
local function armingCanPage(result, visible, elapsed)
  return elapsed and elapsed >= 0 and elapsed < 1000 and #result.reasons > visible
end
local function messageBack(z, layout)
  return z.h - layout.rowHeight - 16
end
local function warningTop(layout)
  return layout.footerY - 5 - layout.buttonHeight - 4
end
local function messageWindow(widget, z, layout)
  local top, back = layout.header + 9 + layout.rowHeight, messageBack(z, layout)
  local visible = math.max(1, math.floor((back - layout.rowHeight - top) / layout.rowHeight))
  widget.messageList = receiver.timeline(widget.messageList, widget.warningsOnly == true)
  local index, count = receiver.timelineIndex(widget.messageList, widget.selectedMessage), #widget.messageList
  local first = math.max(1, index - visible + 1)
  return top, back, first, index, count, math.min(visible, count - first + 1)
end
local function closeFullScreen(widget)
  setView(widget)
  widget.hud = nil
  widget.messageDetail, widget.selectedMessage, widget.messageList = nil, nil, nil
end
local function handleInput(widget, z, layout, event, touch)
  if event == nil then closeFullScreen(widget); return end
  local enter = event == EVT_VIRTUAL_ENTER
  local exit = event == EVT_VIRTUAL_EXIT
  local tap = event == EVT_TOUCH_TAP and touch
  local function inButton(top, height)
    return tap and tap.x >= 12 and tap.x < z.w - 12 and tap.y >= top and tap.y < top + height
  end
  if widget.view == 'firmware' then
    local probe = widget.firmwareProbe
    local result
    if exit or inButton(z.h - layout.rowHeight - 12, layout.rowHeight - 3) then result = probe.cancel()
    else result = probe.step() end
    if result then
      widget.firmwareResult, widget.firmwareProbe = result, nil
      widget.monitor:sample(true)
      widget.uiBetaflight = widget.monitor.betaflight
      setView(widget, 'profile', widget.monitor.betaflight and 3 or 2)
    end
    return
  end
  if widget.view == 'arming' then
    local state = widget.arming
    local _, back, _, visible = armingWindow(z, layout)
    local button = inButton(back, layout.rowHeight - 3)
    if state.probe then
      local result
      if exit or enter or button then result = state.probe.cancel() else result = state.probe.step() end
      if result then state.result, state.probe = result, nil end
    else
      local canPage = armingCanPage(state.result, visible, armingElapsed(state.result))
      local count = canPage and 4 or 2
      -- Keep the two primary actions first, then the optional page controls.
      widget.focus = widget.focus <= count and widget.focus or 1
      local step = (event == EVT_VIRTUAL_NEXT or event == EVT_ROT_RIGHT) and 1
        or (event == EVT_VIRTUAL_PREV or event == EVT_ROT_LEFT) and -1 or 0
      widget.focus = (widget.focus - 1 + step) % count + 1
      local choice = enter and widget.focus
      if button then choice = tap.x < z.w / 2 and 1 or 2
      elseif canPage and inButton(back - 2 * layout.step, layout.step - 1) then
        choice = tap.x < z.w / 2 and 3 or 4
      end
      if exit or choice == 2 then
        setView(widget, 'diagnostics', 5)
      elseif choice == 1 then
        local ok, probe = pcall(module, 'arming_check', receiver, profile)
        state.result = not ok and {title='Abfrage nicht verfügbar'} or nil
        state.probe, state.first, widget.focus = ok and probe or nil, 1, 1
      elseif choice then
        local last = #state.result.reasons - visible + 1
        state.first = math.max(1, math.min(last, state.first + (choice == 3 and -visible or visible)))
        widget.focus = choice
      end
    end
    return
  end
  if event == 0 then return end
  if not widget.view then
    local top = layout.footerY - 5
    local nextPage = event == EVT_VIRTUAL_NEXT or event == EVT_ROT_RIGHT
    local prevPage = event == EVT_VIRTUAL_PREV or event == EVT_ROT_LEFT
    if enter or (inButton(top, layout.buttonHeight) and tap.x >= z.w - 12 - menuW) then
      setView(widget, 'menu', 1)
    elseif nextPage then
      widget.hud = true
    elseif prevPage or exit then
      widget.hud = nil
    elseif not widget.hud and inButton(warningTop(layout), layout.buttonHeight) and tap.x >= z.w - 12 - warningW then
      local warning = receiver.latestWarning()
      if warning then
        widget.messageDetail = warning
        setView(widget, 'warningDetail', 1)
      end
    end
    return
  end
  local rowHeight = layout.rowHeight
  if widget.view == 'unsupported' then
    if exit or enter or inButton(z.h - rowHeight - 12, rowHeight - 3) then
      setView(widget, 'menu', widget.focus)
    end
    return
  end
  if widget.view == 'setup' then
    local back = z.h - rowHeight - 12
    local step = event == EVT_VIRTUAL_NEXT and 1 or event == EVT_VIRTUAL_PREV and -1 or 0
    if inButton(back, rowHeight - 3) then
      step = tap.x < z.w / 3 and -1 or tap.x >= z.w * 2 / 3 and 1 or 0
      exit = step == 0
    end
    if exit or enter then setView(widget, 'diagnostics', 3)
    else widget.focus = (widget.focus - 1 + step) % setup.pages + 1 end
    return
  end
  if widget.view == 'gps' then
    if exit or enter or inButton(z.h - rowHeight - 12, rowHeight - 3) then setView(widget, 'menu', 6) end
    return
  end
  if widget.view == 'report' then
    local back = z.h - rowHeight - 12
    if exit or inButton(back, rowHeight - 3) or (enter and widget.reportSaved ~= nil) then
      setView(widget, 'diagnostics', 2)
    elseif widget.reportSaved == nil then
      if not widget.monitor.betaflight and (event == EVT_VIRTUAL_NEXT or event == EVT_VIRTUAL_PREV) then
        widget.focus = 3 - widget.focus
      end
      local choice = inButton(back - 2 * rowHeight, rowHeight - 3) and 1
        or not widget.monitor.betaflight and inButton(back - rowHeight, rowHeight - 3) and 2
        or enter and widget.focus
      if choice then
        local function save()
          local timed, timestamp = pcall(module, 'report_time')
          return module('diagnostic_report', project.reportPath, project.version, config,
            widget.monitor, receiver, function(key) return i18n.text(languageOf(widget), key) end,
            choice == 2, timed and timestamp or nil, profile.getDetection())
        end
        local ok, saved = pcall(save)
        widget.reportSaved = ok and saved == true
      end
    end
    return
  end
  if summaryPage(widget) then
    local back = z.h - rowHeight - 12
    local button = inButton(back, rowHeight - 3)
    if widget.view == 'summaryDetail' then
      if exit or enter or button then setView(widget, 'summary', tracker.last and 1 or 2) end
    else
      if not tracker.last then widget.focus = 2
      elseif event == EVT_VIRTUAL_NEXT or event == EVT_VIRTUAL_PREV then widget.focus = 3 - widget.focus end
      if exit or (enter and widget.focus == 2) or (button and (not tracker.last or tap.x >= z.w / 2)) then
        setView(widget, 'menu', 5)
      elseif tracker.last and (enter or button) then
        setView(widget, 'summaryDetail', 1)
      end
    end
    return
  end
  if diagnosticPage(widget) then
    local _, back, _, visible, _, first, last = diagnosticWindow(widget, z, layout)
    if widget.view == 'sensors' then
      if exit or enter or inButton(back, rowHeight - 3) then
        setView(widget, 'diagnostics', 1)
      else
        local step = event == EVT_VIRTUAL_NEXT and 1 or event == EVT_VIRTUAL_PREV and -1 or 0
        if inButton(back - rowHeight, rowHeight - 3) then
          step = tap.x < z.w / 2 and -visible or visible
        end
        widget.sensorFirst = math.max(1, math.min(last, first + step))
      end
    else
      local n = #diagnosticLabels + (widget.monitor.betaflight and 1 or 0)
      if event == EVT_VIRTUAL_NEXT then widget.focus = widget.focus % n + 1
      elseif event == EVT_VIRTUAL_PREV then widget.focus = (widget.focus - 2) % n + 1 end
      local choice = enter and widget.focus
      if widget.monitor.betaflight and inButton(back - rowHeight, rowHeight - 3) then
        choice = 5
      elseif inButton(back, rowHeight - 3) then
        for i = 1, #diagnosticLabels do
          local x, width = diagnosticButton(z, i)
          if tap.x >= x and tap.x < x + width then choice = i; break end
        end
      end
      if exit or choice == 4 then
        setView(widget, 'menu', 4)
      elseif choice == 1 then
        widget.sensorFirst = 1
        setView(widget, 'sensors', 1)
      elseif choice == 2 then
        widget.reportSaved = nil
        setView(widget, 'report', 1)
      elseif choice == 3 then
        setView(widget, 'setup', 1)
      elseif choice == 5 then
        widget.arming = {model=profile.modelFilename(), first=1}
        setView(widget, 'arming', 1)
      end
    end
    return
  end
  if messagePage(widget) then
    if widget.view ~= 'messages' then
      if enter or exit or inButton(messageBack(z, layout), rowHeight - 3) then
        widget.messageDetail = nil
        if widget.view == 'warningDetail' then setView(widget)
        else setView(widget, 'messages', 1) end
      end
      return
    end
    local top, back, first, index, count, visible = messageWindow(widget, z, layout)
    if exit or inButton(back, rowHeight - 3) then
      setView(widget, 'menu', 2)
      widget.selectedMessage, widget.messageList = nil, nil
      return
    end
    local filter = widget.filterFocus or index == 0
    if inButton(top - rowHeight, rowHeight - 3) or (enter and filter) then
      widget.warningsOnly, widget.filterFocus, widget.selectedMessage = not widget.warningsOnly, true, nil
      return
    end
    local step = 0
    if event == EVT_VIRTUAL_NEXT then step = 1
    elseif event == EVT_VIRTUAL_PREV then step = -1
    elseif not filter and inButton(back - rowHeight, rowHeight - 3) then
      step = tap.x < z.w / 2 and -1 or 1
    end
    if inButton(top, visible * rowHeight) then
      local row = tap.y - top
      if row % rowHeight < rowHeight - 3 then
        index = first + math.floor(row / rowHeight)
        widget.filterFocus, enter = false, true
      end
    elseif filter then
      if step > 0 and count > 0 then widget.filterFocus, widget.selectedMessage = false, nil end
      return
    elseif event == EVT_VIRTUAL_PREV and index == 1 then
      widget.filterFocus = true
      return
    else
      index = math.max(1, math.min(count, index + step))
    end
    local message = widget.messageList[index]
    widget.selectedMessage = index > 1 and message or nil
    if enter and message then
      widget.messageDetail, widget.selectedMessage = message, message
      setView(widget, 'messageDetail', 1)
    end
    return
  end
  if exit then
    if widget.view == 'menu' then setView(widget)
    elseif widget.view == 'profile' then setView(widget, 'menu', 7)
    elseif widget.view == 'battery' then
      widget.batteryDraft = nil
      setView(widget, 'menu', 8)
    else setView(widget, 'menu', 1) end
    return
  end
  local top, first, count, visibleChoices = rows(widget, layout)
  if widget.view == 'menu' then rowHeight = layout.menuRowHeight end
  local draft = widget.view == 'battery' and widget.batteryDraft
  if draft and (event == EVT_VIRTUAL_NEXT or event == EVT_VIRTUAL_PREV) then
    local step = event == EVT_VIRTUAL_NEXT and 1 or -1
    if draft.editing then batterySetup.adjust(draft, step)
    else widget.focus = batterySetup.move(draft, widget.focus, step) end
    return
  elseif event == EVT_VIRTUAL_NEXT then widget.focus = widget.focus % count + 1
  elseif event == EVT_VIRTUAL_PREV then widget.focus = (widget.focus - 2) % count + 1 end
  if tap then
    if not inButton(top, math.min(visibleChoices, count - first + 1) * rowHeight) then return end
    local row = tap.y - top
    if row % rowHeight >= rowHeight - 3 then return end
    local choice = first + math.floor(row / rowHeight)
    if draft and not batterySetup.selectable(draft, choice) then return end
    widget.focus, enter = choice, true
    if draft and draft.editing then
      if widget.focus == 2 and (tap.x < 60 or tap.x >= z.w - 60) then
        batterySetup.adjust(draft, tap.x < 60 and -1 or 1)
        return
      end
      if widget.focus ~= 2 then draft.editing = false end
    end
  end
  if not enter then return end
  if widget.view == 'menu' then
    if widget.focus == 1 then setView(widget, 'language', languageOf(widget))
    elseif widget.focus == 2 then
      widget.selectedMessage, widget.filterFocus = nil, false
      if widget.monitor.betaflight then setView(widget, 'unsupported', 2)
      else setView(widget, 'messages', 1) end
    elseif widget.focus == 3 then
      -- Like the language menu, this overrides the saved widget setting for this session.
      widget.sessionClock = not clockEnabled(widget)
    elseif widget.focus == 4 then
      setView(widget, 'diagnostics', 1)
    elseif widget.focus == 5 then
      if widget.monitor.betaflight then setView(widget, 'unsupported', 5)
      else setView(widget, 'summary', tracker.last and 1 or 2) end
    elseif widget.focus == 6 then
      setView(widget, 'gps', 1)
    elseif widget.focus == 7 then
      widget.profileError, widget.firmwareResult = nil, nil
      setView(widget, 'profile', widget.monitor.betaflight and 3 or 2)
    elseif widget.focus == 8 and widget.monitor.betaflight then
      widget.batteryDraft = batterySetup.open(widget.monitor, profile)
      setView(widget, 'battery', 1)
    else setView(widget) end
  elseif widget.view == 'language' then
    -- EdgeTX persists widget options only via its own settings screen.
    if widget.focus <= #i18n.languages then widget.sessionLanguage = widget.focus end
    setView(widget, 'menu', 1)
  elseif widget.view == 'profile' then
    widget.firmwareResult = nil
    if widget.focus == 4 then setView(widget, 'menu', 7)
    elseif widget.focus == 1 then
      local ok, probe = pcall(module, 'firmware_detect', receiver, profile)
      widget.profileError = nil
      if ok then
        widget.firmwareProbe = probe
        setView(widget, 'firmware', 1)
      else
        widget.firmwareResult = {state='unavailable', title='Abfrage nicht verfügbar', detail='Profil bleibt unverändert'}
        profile.rememberDetection(profile.modelFilename(), widget.firmwareResult)
      end
    elseif profile.set(widget.focus == 3 and 'Betaflight' or 'ArduPilot', getTime()) then
      widget.monitor:sample(true)
      widget.uiBetaflight = widget.monitor.betaflight
      widget.messageDetail, widget.selectedMessage, widget.messageList = nil, nil, nil
      setView(widget, 'menu', 7)
    else
      widget.profileError = true
    end
  elseif draft then
    local result = batterySetup.choose(draft, widget.focus, profile)
    if result then
      if result == 'saved' then widget.monitor:sample(true) end
      widget.batteryDraft = nil
      setView(widget, 'menu', 8)
    end
  end
end
local function refresh(widget, event, touch)
  local z, m = widget.zone, widget.monitor
  if event ~= nil then z = { x = 0, y = 0, w = LCD_W, h = LCD_H } end
  local bg = lcd.RGB(12, 20, 30)
  local normal = lcd.RGB(225, 234, 243)
  local warn = lcd.RGB(255, 192, 70)
  local info = lcd.RGB(70, 215, 240)
  local panel = lcd.RGB(27, 43, 60)
  local language = languageOf(widget)
  local function tr(value) return i18n.text(language, value) end
  local function rect(x, y, w, h, color)
    lcd.setColor(CUSTOM_COLOR, color)
    lcd.drawFilledRectangle(x, y, w, h, CUSTOM_COLOR)
  end
  local function fit(value, maxWidth, flags)
    while #value > 0 do
      local w = lcd.sizeText(value, flags)
      if w <= maxWidth then break end
      -- Remove a complete UTF-8 character, preserving labels such as Höhe.
      local start = #value
      while start > 1 and string.byte(value, start) >= 128
          and string.byte(value, start) < 192 do start = start - 1 end
      value = string.sub(value, 1, start - 1)
    end
    return value
  end
  local function literal(x, y, value, color, maxWidth, font)
    lcd.setColor(CUSTOM_COLOR, color)
    local flags = (font or SMLSIZE or 0) + CUSTOM_COLOR
    value = fit(value, maxWidth, flags)
    if #value > 0 then lcd.drawText(x, y, value, flags) end
  end
  local function text(x, y, value, color, maxWidth, font)
    literal(x, y, tr(value), color, maxWidth, font)
  end
  m:sample()
  if widget.arming and (widget.arming.model ~= profile.modelFilename() or not m.betaflight) then
    setView(widget, 'diagnostics', 1)
  end
  if widget.uiBetaflight ~= nil and widget.uiBetaflight ~= m.betaflight then
    if widget.firmwareProbe then
      widget.firmwareResult, widget.firmwareProbe = widget.firmwareProbe.cancel(), nil
      setView(widget, 'profile', m.betaflight and 3 or 2)
    else setView(widget) end
    widget.messageDetail, widget.selectedMessage, widget.messageList = nil, nil, nil
  end
  widget.uiBetaflight = m.betaflight
  rect(z.x, z.y, z.w, z.h, bg)
  if event == nil and widget.options and widget.options.Display == 2 then
    closeFullScreen(widget)
    local left, right, gap = z.x + 6, z.x + z.w - 6, 8
    local width = right - left
    local mode, voltage, link = m:format('mode'), m:format('voltage'), m:format('lq')
    local function drawCompactHeader(font, height, fontHeight, titleWidth, modeWidth)
      local flags = font + CUSTOM_COLOR
      local label = mode
      if lcd.sizeText(label, flags) > modeWidth then
        local clipped = fit(label, modeWidth - lcd.sizeText('...', flags), flags)
        label = clipped == '' and '--' or clipped .. '...'
      end
      local mw = lcd.sizeText(label, flags)
      local y = z.y + math.floor((height - fontHeight) / 2)
      rect(z.x, z.y, z.w, height, info)
      literal(left, y, project.title, bg, titleWidth, font)
      literal(right - mw, y, label, bg, modeWidth, font)
    end
    if z.w >= 180 and z.h >= 150 then
      local cards = {
        {tr(m:batteryLabel()), voltage}, {'LQ', link},
        {tr('Strom'), m:format('current')}, {tr('Verbr.'), m:format('used')},
      }
      local font = headingFont
      local titleWidth, headerHeight = lcd.sizeText(project.title, font + CUSTOM_COLOR)
      if titleWidth + gap + lcd.sizeText(mode, font + CUSTOM_COLOR) > width then
        font = regularFont
        titleWidth, headerHeight = lcd.sizeText(project.title, font + CUSTOM_COLOR)
      end
      local header, inset = headerHeight + 10, 7
      local cardWidth = math.floor((width - gap) / 2)
      local cardHeight = math.floor((z.h - header - 12 - gap) / 2)
      local available = cardWidth - 2 * inset
      local labelFlags = regularFont + CUSTOM_COLOR
      local _, labelHeight = lcd.sizeText('Ag', labelFlags)
      local function fitsCards(valueFont)
        local flags = valueFont + CUSTOM_COLOR
        if labelHeight + select(2, lcd.sizeText('Ag', flags)) + 6 > cardHeight then return false end
        for _, card in ipairs(cards) do
          if lcd.sizeText(card[1], labelFlags) > available
              or lcd.sizeText(card[2], flags) > available then return false end
        end
        return true
      end
      local valueFont = DBLSIZE or headingFont
      if not fitsCards(valueFont) then valueFont = headingFont end
      if not fitsCards(valueFont) then valueFont = regularFont end
      local modeWidth = width - titleWidth - gap
      if modeWidth >= lcd.sizeText('--', font + CUSTOM_COLOR) and fitsCards(valueFont) then
        drawCompactHeader(font, header, headerHeight, titleWidth, modeWidth)
        local _, valueHeight = lcd.sizeText('Ag', valueFont + CUSTOM_COLOR)
        for i, card in ipairs(cards) do
          local x = left + ((i - 1) % 2) * (cardWidth + gap)
          local y = z.y + header + 6 + math.floor((i - 1) / 2) * (cardHeight + gap)
          local labelY = y + math.floor((cardHeight - labelHeight - valueHeight - 4) / 2)
          rect(x, y, cardWidth, cardHeight, panel)
          literal(x + inset, labelY, card[1], info, available, regularFont)
          literal(x + inset, labelY + labelHeight + 4, card[2], normal, available, valueFont)
        end
        return
      end
    end
    local lq = 'LQ ' .. link
    if voltage ~= '--' and m.betaflight and m.batteryKind ~= 'pack' then
      voltage = tr(m:batteryLabel()) .. ' ' .. voltage
    end
    local function drawCompact(headerFont, valueFont)
      local headerFlags, valueFlags = headerFont + CUSTOM_COLOR, valueFont + CUSTOM_COLOR
      local titleWidth, headerHeight = lcd.sizeText(project.title, headerFlags)
      local _, valueHeight = lcd.sizeText('Ag', valueFlags)
      local modeWidth = width - titleWidth - gap
      local lqWidth = lcd.sizeText(lq, valueFlags)
      if modeWidth < lcd.sizeText('--', headerFlags) or z.h < headerHeight + valueHeight + 10
          or lcd.sizeText(voltage, valueFlags) + lqWidth + gap > width then return false end
      local header = headerHeight + 6
      local y = z.y + header + math.floor((z.h - header - valueHeight) / 2)
      drawCompactHeader(headerFont, header, headerHeight, titleWidth, modeWidth)
      literal(left, y, voltage, normal, width - lqWidth - gap, valueFont)
      literal(right - lqWidth, y, lq, normal, lqWidth, valueFont)
      return true
    end
    if not drawCompact(regularFont, headingFont) and not drawCompact(regularFont, regularFont)
        and not (TINSIZE and drawCompact(TINSIZE, TINSIZE))
        and z.h >= select(2, lcd.sizeText('Ag', regularFont + CUSTOM_COLOR)) + 4 then
      text(z.x + 3, z.y + 2, 'Zone zu klein', warn, z.w - 6)
    end
    return
  end
  if z.w < 440 or z.h < 252 then
    if event == nil then
      setView(widget)
      widget.hud = nil
    end
    if z.h >= 22 then text(z.x + 3, z.y + 2, 'APMon: große Zone wählen', warn, z.w - 6) end
    return
  end
  local layout = layoutFor(widget, z, language)
  handleInput(widget, z, layout, event, touch)
  language = languageOf(widget)
  if layout.language ~= language or layout.choices ~= menuCount(widget) then
    layout = layoutFor(widget, z, language)
  end
  local left, inner = z.x + 12, z.w - 24
  local hudPage = not widget.view and widget.hud
  rect(z.x, z.y, z.w, layout.header, info)
  local heading = widget.view == 'language' and 'Sprache'
    or widget.view == 'profile' and 'Flugcontroller'
    or widget.view == 'firmware' and 'Firmware erkennen'
    or widget.view == 'arming' and 'Armsperren'
    or widget.view == 'battery' and 'Akku'
    or widget.view == 'unsupported' and (widget.focus == 2 and 'FC-Meldungen' or 'Letzte Armed-Phase')
    or widget.view == 'warningDetail' and 'Letzte FC-Warnung'
    or messagePage(widget) and 'FC-Meldungen'
    or widget.view == 'diagnostics' and 'Telemetrie-Diagnose'
    or widget.view == 'setup' and 'Einrichtungscheck'
    or widget.view == 'report' and 'Diagnosebericht'
    or widget.view == 'summary' and 'Letzte Armed-Phase'
    or widget.view == 'summaryDetail' and 'Bilanzdetails'
    or widget.view == 'gps' and 'GPS-Details'
    or widget.view == 'sensors' and 'Sensoren' or hudPage and 'HUD' or project.title
  text(left, z.y + 8, heading, bg, inner - 40, headingFont)
  if widget.view == 'firmware' then
    local y = layout.header + 12
    for i, line in ipairs({'Firmware wird geprüft', 'MSP_FC_VARIANT per CRSF',
        'ArduPilot-Versionsmeldung und FC-Status prüfen', 'Nur am Boden, nur lesend'}) do
      text(left, y + (i - 1) * layout.step, line, i == 1 and info or normal, inner)
    end
    local back = z.h - layout.rowHeight - 12
    rect(left, back, inner, layout.rowHeight - 3, panel)
    text(left + 8, back + 4, 'Abbrechen', info, inner - 16)
    return
  end
  if widget.view == 'arming' then
    local state = widget.arming
    local result = state.result
    local top, back, list, visible = armingWindow(z, layout)
    local height, step = layout.rowHeight - 3, layout.step
    local half = math.floor(inner / 2)
    local function button(x, y, w, label, active, h)
      rect(x, y, w, h or height, active and info or panel)
      text(x + 8, y + (h and 1 or 4), label, active and bg or info, w - 16)
    end
    if state.probe then
      text(left, top, 'Armsperren werden gelesen', info, inner)
      button(left, back, inner, 'Abbrechen', true)
      return
    end
    if not result then
      text(left, top, 'Nur am Boden, nur lesend', info, inner)
      text(left, top + step, 'Propeller abnehmen', normal, inner)
      text(left, top + 2 * step, 'CRSF-Werkzeuge schließen', normal, inner)
    else
      local elapsed = armingElapsed(result)
      local noClearanceY = back - step
      if not elapsed then
        text(left, top, 'Status nicht verfügbar', warn, inner)
        text(left, list, result.title, normal, inner)
        if result.found then
          literal(left, list + step, result.found, normal, inner)
          text(left, list + 2 * step, 'Versionen: siehe README', info, inner)
        end
      elseif elapsed < 0 or elapsed >= 1000 then
        text(left, top, 'Momentaufnahme veraltet', warn, inner)
      else
        local count = #result.reasons
        local age = string.format(tr('vor %d s'), math.floor(elapsed / 100))
        local last = math.min(count, state.first + visible - 1)
        local position
        if count > visible then
          position = string.format(tr('%d-%d von %d'), state.first, last, count)
        elseif count == 1 then position = tr('1 Sperrgrund')
        elseif count > 1 then position = string.format(tr('%d Sperrgründe'), count) end
        literal(left, top, position and position .. ' - ' .. age or age, info, inner)
        if count == 0 then
          text(left, list, 'FC meldet keine Armsperre', normal, inner)
          noClearanceY = list + step
        end
        for i = state.first, last do
          local reason = result.reasons[i]
          local label = reason.name or tr('Unbekanntes Bit:') .. ' ' .. reason.bit
          if reason.detail then label = label .. ' - ' .. tr(reason.detail) end
          literal(left, list + (i - state.first) * step, label, normal, inner)
        end
        if count > visible then
          button(left, back - 2 * step, half - 2, '< Vorige', widget.focus == 3, step - 1)
          button(left + half + 2, back - 2 * step, inner - half - 2, 'Weitere >', widget.focus == 4, step - 1)
        end
      end
      text(left, noClearanceY, 'Keine Flugfreigabe', info, inner)
    end
    button(left, back, half - 2, result and 'Erneut abfragen' or 'Abfrage starten', widget.focus == 1)
    button(left + half + 2, back, inner - half - 2, 'Zurück', widget.focus == 2)
    return
  end
  local clockRight = z.w
  if not widget.view then
    local counter = hudPage and '2/2' or '1/2'
    local w, h = lcd.sizeText(counter, regularFont + CUSTOM_COLOR)
    literal(z.x + z.w - 52 - w, z.y + math.floor((layout.header - h) / 2), counter, bg, w, regularFont)
    clockRight = z.w - 60 - w
  end
  if not widget.view and clockEnabled(widget) then
    local clock = project.clock()
    local font = layout.clockFont
    local w, h = lcd.sizeText(clock, font + CUSTOM_COLOR)
    local clockLeft = 24 + lcd.sizeText(heading, headingFont + CUSTOM_COLOR)
    if w > clockRight - clockLeft then
      font = regularFont
      w, h = lcd.sizeText(clock, font + CUSTOM_COLOR)
    end
    local x = math.max(clockLeft, math.min(math.floor((z.w - w) / 2), clockRight - w))
    literal(z.x + x, z.y + math.floor((layout.header - h) / 2),
      clock, bg, math.min(w, clockRight - x), font)
  end
  drawLogo(z, layout.header)
  if widget.view == 'unsupported' then
    local back = z.h - layout.rowHeight - 12
    text(left, layout.header + 10, 'Nur mit ArduPilot', info, inner)
    rect(left, back, inner, layout.rowHeight - 3, info)
    text(left + 8, back + 4, 'Zurück', bg, inner - 16)
    return
  end
  if hudPage then
    if drawHUD == nil then
      local ok, renderer = pcall(module, 'hud')
      drawHUD = ok and renderer or false
      ok, renderer = pcall(module, 'hud_readings')
      hudReadings = ok and renderer or false
    end
    local top, readouts = layout.header + 12, layout.footerY - layout.step - 6
    local side = math.floor(inner * 0.22)
    local x, w, h = left + side + 8, inner - 2 * side - 16, readouts - top - 8
    rect(x, top, w, h, panel)
    local rowHeight = math.floor(h / 3)
    local average = m:cellAverage()
    local readings = {
      m:format('voltage'), m:format('current'), m:format('lq'),
      hudReadings and hudReadings.gpsFix(m, tr) or '--', m:format('satellites'),
      average or (not m.betaflight and (hudReadings and hudReadings.ekf(receiver) or '--') or nil),
    }
    local function fits(font)
      for _, value in ipairs(readings) do
        local tw, th = lcd.sizeText(value, font + CUSTOM_COLOR)
        if tw > side or th > rowHeight - layout.step - 2 then return false end
      end
      return true
    end
    -- Keep the values aligned at one size, enlarging them only when every
    -- reading fits its column and leaves room for the next caption.
    local valueFont = DBLSIZE and fits(DBLSIZE) and DBLSIZE
      or fits(headingFont) and headingFont or regularFont
    local function reading(col, row, key, value)
      local y = top + (row - 1) * rowHeight
      text(col, y, key, info, side)
      literal(col, y + layout.step, value, normal, side, valueFont)
    end
    reading(left, 1, m:batteryLabel(), readings[1])
    reading(left, 2, 'Strom', readings[2])
    local right = x + w + 8
    reading(right, 1, 'GPS Fix', readings[4])
    reading(right, 2, 'Satelliten', readings[5])
    if m.betaflight then
      if average then reading(left, 3, 'Zell-MW', average) end
      reading(right, 3, 'LQ', readings[3])
    else
      reading(left, 3, 'LQ', readings[3])
      reading(right, 3, 'EKF', readings[6])
    end
    local roll, pitch, frozen
    if hudReadings then
      if drawHUD then roll, pitch, frozen = hudReadings.horizon(m)
      else roll, pitch = hudReadings.attitude(m) end
    end
    if drawHUD and roll and pitch then
      drawHUD(roll, pitch, x, top, w, h, function(x1, y1, x2, y2, kind)
        lcd.setColor(CUSTOM_COLOR, kind == 'aircraft' and warn or kind == 'horizon' and info or normal)
        lcd.drawLine(x1, y1, x2, y2, kind == 'ladder' and (DOTTED or 0x55) or (SOLID or 255), CUSTOM_COLOR)
      end)
      if frozen then literal(x + 6, top + 4, 'HOLD', warn, w - 12, regularFont) end
    else
      local notice = tr(drawHUD and hudReadings and 'Lagedaten fehlen' or 'Werkzeug nicht ladbar')
      local textW = lcd.sizeText(notice, regularFont + CUSTOM_COLOR)
      literal(x + math.max(4, math.floor((w - textW) / 2)), top + math.floor(h / 2), notice, warn, w - 8)
    end
    for i, name in ipairs({'Roll', 'Pitch'}) do
      local value = i == 1 and roll or i == 2 and pitch
      if value and math.abs(value) < 0.05 then value = 0 end
      literal(x + (i - 1) * math.floor(w / 2), readouts,
        name .. ': ' .. (value and string.format('%.1f°', value) or '--'), normal, math.floor(w / 2) - 8)
    end
    text(left, layout.footerY, 'Rad links: Übersicht', info, inner - menuW - 12)
    local buttonX = z.w - 12 - menuW
    rect(buttonX, layout.footerY - 5, menuW, layout.buttonHeight, panel)
    text(buttonX + 8, layout.footerY - 2, 'Menü', info, menuW - 16)
    return
  end
  if widget.view == 'setup' then
    local top, height, step = layout.header + 8, layout.rowHeight, layout.step
    local back = z.h - height - 12
    local en = i18n.language(languageOf(widget)).code == 'en'
    local title, status, source, tip, sourceLabel, configured = setup.page(widget.focus, m, receiver, config)
    literal(left, top, setup.text(title, tr, en), info, inner - 60, headingFont)
    literal(left + inner - 55, top + 2, widget.focus .. '/' .. setup.pages, info, 55)
    local y = top + math.max(step, select(2, lcd.sizeText('Ag', headingFont + CUSTOM_COLOR)) + 6)
    rect(left, y, inner, 4 * step, panel)
    literal(left + 8, y + 4, setup.text(status, tr, en),
      tip and status ~= 'Basiswerte vorhanden' and warn or normal, inner - 16)
    if configured then
      literal(left + 8, y + 4 + step, setup.text('Konfiguriert:', tr, en) .. ' ' .. configured, normal, inner - 16)
    end
    if source then
      literal(left + 8, y + 4 + 2 * step, setup.text(sourceLabel, tr, en) .. ' ' .. source, normal, inner - 16)
    end
    if tip then literal(left + 8, y + 4 + 3 * step, setup.text(tip, tr, en), info, inner - 16) end
    local third = math.floor(inner / 3)
    for i, label in ipairs({'Vorige', 'Zurück', 'Weitere'}) do
      local x = left + (i - 1) * third
      rect(x, back, third - 4, height - 3, panel)
      text(x + 8, back + 4, label, info, third - 20)
    end
    return
  end
  if widget.view == 'report' then
    local height = layout.rowHeight
    local top, back = layout.header + 8, z.h - height - 12
    local function button(y, label, selected)
      rect(left, y, inner, height - 3, selected and info or panel)
      literal(left + 8, y + 4, label, selected and bg or info, inner - 16)
    end
    if widget.reportSaved == nil then
      literal(left, top, project.reportPath, normal, inner)
      text(left, top + layout.step, 'Ersetzt alten Bericht', normal, inner)
      local save = tr('Speichern') .. ': '
      button(back - 2 * height, save .. tr('Ohne FC-Klartext'), widget.focus == 1)
      if not m.betaflight then
        text(left, top + 2 * layout.step, 'Klartext evtl. mit GPS', warn, inner)
        button(back - height, save .. tr('Mit FC-Klartext'), widget.focus == 2)
      end
    else
      text(left, top, widget.reportSaved and 'Bericht gespeichert' or 'Schreibfehler',
        widget.reportSaved and info or warn, inner)
      if widget.reportSaved then literal(left, top + layout.step, project.reportPath, normal, inner) end
    end
    button(back, tr('Zurück'), widget.reportSaved ~= nil)
    return
  end
  if widget.view == 'gps' then
    local details, live, age = gpsDetails(m)
    local top, back = layout.header + 8, z.h - layout.rowHeight - 12
    local status = tr(live and 'Live' or 'Nicht live')
    if age then status = status .. '  |  ' .. string.format(tr('vor %ds'), age) end
    literal(left, top, status, live and info or warn, inner)
    local step = math.min(layout.rowHeight, math.floor((back - top - 4) / 6))
    for i, row in ipairs(details) do
      local y = top + i * step
      rect(left, y, inner, step - 2, panel)
      text(left + 8, y + 1, row[1], info, math.floor(inner / 2) - 8)
      text(left + math.floor(inner / 2), y + 1, row[2], normal, math.floor(inner / 2) - 8)
    end
    rect(left, back, inner, layout.rowHeight - 3, info)
    text(left + 8, back + 4, 'Zurück', bg, inner - 16)
    return
  end
  if summaryPage(widget) then
    local phase, back = tracker.last, z.h - layout.rowHeight - 12
    local top, half = layout.header + 8, math.floor(inner / 2)
    local function button(x, w, label, selected)
      rect(x, back, w, layout.rowHeight - 3, selected and info or panel)
      text(x + 8, back + 4, label, selected and bg or info, w - 16)
    end
    if not phase then
      text(left, top, 'Keine Bilanz vorhanden', info, inner)
      if tracker.active then text(left, top + layout.step, 'Aufzeichnung läuft', normal, inner) end
    elseif widget.view == 'summaryDetail' then
      local notes, altitudeNote = summary.notes(phase, true)
      if #notes == 0 and not altitudeNote then notes[1] = 'Keine Datenlücke erkannt' end
      local width = #notes > 5 and half - 4 or inner
      for i, note in ipairs(notes) do
        local x = left + (i > 5 and half + 4 or 0)
        local y = top + ((i - 1) % 5) * layout.step
        if type(note) == 'table' then
          local count = lcd.sizeText(note[2], regularFont + CUSTOM_COLOR)
          text(x, y, note[1], normal, width - count - 6)
          literal(x + width - count, y, note[2], warn, count)
        else
          text(x, y, note, normal, width)
        end
      end
      if altitudeNote then
        text(left, top + math.min(#notes, 5) * layout.step, altitudeNote, normal, inner)
      end
      text(left, back - layout.step, phase.gaps and 'Kein Beleg für RC-Ausfall'
        or 'Armed-Zeit, nicht Flugzeit', info, inner)
    else
      local status = tr(phase.partial and 'Aufzeichnung unvollständig' or 'Aufzeichnung vollständig')
      local caption = tr('Armed-Zeit, nicht Flugzeit')
      local font = regularFont
      local captionWidth = lcd.sizeText(caption, font + CUSTOM_COLOR)
      if TINSIZE and lcd.sizeText(status, font + CUSTOM_COLOR) + captionWidth + 8 > inner then
        font = TINSIZE
        captionWidth = lcd.sizeText(caption, font + CUSTOM_COLOR)
      end
      literal(left, top, status, phase.partial and warn or info, inner - captionWidth - 8, font)
      literal(left + inner - captionWidth, top, caption, info, captionWidth, font)
      local cardTop = top + layout.step
      local stride = math.floor((back - cardTop - 3) / 3)
      local cardHeight = stride - 4
      local _, bigHeight = lcd.sizeText('Ag', headingFont + CUSTOM_COLOR)
      local valueFont = cardHeight >= layout.smallHeight + bigHeight + 7 and headingFont or regularFont
      for i, row in ipairs(summary.rows(phase)) do
        local col = (i - 1) % 2
        local y = cardTop + math.floor((i - 1) / 2) * stride
        local w = col == 0 and half - 2 or inner - half - 2
        local x = left + (col == 0 and 0 or half + 2)
        rect(x, y, w, cardHeight, panel)
        text(x + 8, y + 3, row[1], info, w - 16)
        literal(x + 8, y + 4 + layout.smallHeight, row[2], normal, w - 16, valueFont)
      end
    end
    if phase and widget.view == 'summary' then
      button(left, half - 2, 'Details', widget.focus == 1)
      button(left + half + 2, inner - half - 2, 'Zurück', widget.focus == 2)
    else
      button(left, inner, 'Zurück', true)
    end
    return
  end
  if diagnosticPage(widget) then
    local top, back, listTop, visible, count, first, last = diagnosticWindow(widget, z, layout)
    local height, half = layout.rowHeight, math.floor(inner / 2)
    local function button(x, y, w, label, selected)
      rect(x, y, w, height - 3, selected and info or panel)
      text(x + 8, y + 4, label, selected and bg or info, w - 16)
    end
    local function rightText(right, y, label, color, limit, font)
      local w = math.min(lcd.sizeText(label, font + CUSTOM_COLOR), limit)
      literal(right - w, y, label, color, w, font)
    end
    local state = diagnostics.stateLabel
    if widget.view == 'diagnostics' then
      local data = diagnostics.summary(m, receiver)
      local link = data.link
      local linkValue = link and (link.state == 'valid' and m:formatSensor(link) or tr(state[link.state])) or '--'
      local counts = m.api and string.format(tr('%d/%d gültig'), data.valid, data.total) or tr(state.noapi)
      local issue, optional = data.issue, data.optional
      local noFC = m.api and not data.hasFC
      local function sensorState(entry) return tr(state[entry.state]) end
      local sensorNote = noFC and tr('FC-Sensorwerte fehlen')
        or issue and (issue.name .. ': ' .. sensorState(issue))
        or optional and string.format(tr('Optional: %s (%s)'), optional.name, sensorState(optional))
      local age = data.fcAge and string.format(tr('vor %ds'), data.fcAge) or ''
      local message, messageAge = data.message, data.messageAge
      local rows = {
        { 'RC-Link', linkValue, link and link.name, link and link.state ~= 'valid' },
        { 'EdgeTX-Sensoren', counts, sensorNote, not m.api or noFC or issue ~= nil },
      }
      if m.betaflight then
        rows[3] = {'FC-Status und -Text', tr('Nur mit ArduPilot')}
      else
        rows[3] = {'FC-Status (Passthrough)', tr(state[data.fcState]), age, data.fcState ~= 'valid'}
        rows[4] = {'Letzte FC-Textmeldung', messageAge and string.format(tr('vor %ds'), messageAge)
          or tr(data.fcState == 'noapi' and state.noapi or state.unreceived),
          message and message.value, message and message.severity <= 4}
      end
      text(left, top, 'Datenquellen', info, inner)
      local noteY = back - layout.smallHeight - 4 - (m.betaflight and layout.rowHeight or 0)
      local stride = math.floor((noteY - listTop) / #rows)
      local font = stride < layout.smallHeight * 2 + 7 and (TINSIZE or regularFont) or regularFont
      local _, line = lcd.sizeText('Ag', font + CUSTOM_COLOR)
      for i, row in ipairs(rows) do
        local y = listTop + (i - 1) * stride
        local statusWidth = math.min(lcd.sizeText(row[2], font + CUSTOM_COLOR), math.floor(inner * 0.42))
        rect(left, y, inner, stride - 3, panel)
        local rowY = y + math.max(2, math.floor((stride - 3 - 2 * line) / 2))
        text(left + 8, rowY, row[1], normal, inner - statusWidth - 24, font)
        rightText(left + inner - 8, rowY, row[2], row[4] and warn or normal, statusWidth, font)
        if row[3] then literal(left + 8, rowY + line, row[3], row[4] and warn or info, inner - 16, font) end
      end
      text(left, noteY, 'Gültige Sensordaten sind keine Flugfreigabe.', info, inner)
      if m.betaflight then button(left, back - layout.rowHeight, inner, 'Armsperren', widget.focus == 5) end
      for i, label in ipairs(diagnosticLabels) do
        local x, width = diagnosticButton(z, i)
        local font = lcd.sizeText(tr(label), regularFont + CUSTOM_COLOR) > width - 12
          and (TINSIZE or regularFont) or regularFont
        local active = widget.focus == i
        rect(x, back, width, height - 3, active and info or panel)
        text(x + 6, back + math.floor((height - 3 - select(2, lcd.sizeText('Ag', font + CUSTOM_COLOR))) / 2),
          label, active and bg or info, width - 12, font)
      end
    else
      local nameWidth, valueWidth = math.floor(inner * 0.25), math.floor(inner * 0.43)
      local statusRight, statusWidth = left + inner - 8, inner - nameWidth - valueWidth - 8
      text(left + 8, top, 'Sensor', info, nameWidth - 8)
      text(left + nameWidth, top, 'Letzter Wert', info, valueWidth - 8)
      rightText(statusRight, top, 'Status', info, statusWidth, regularFont)
      if count == 0 then text(left + 8, listTop, 'Keine Sensoren konfiguriert', info, inner - 16) end
      for i = first, math.min(count, first + visible - 1) do
        local entry = m.sensorList[i]
        local y = listTop + (i - first) * height
        rect(left, y, inner, height - 3, panel)
        literal(left + 8, y + 4, entry.name, normal, nameWidth - 16)
        literal(left + nameWidth, y + 4, m:formatSensor(entry), normal, valueWidth - 8)
        local label, confirmed = diagnostics.sensorLabel(m, entry)
        local color = confirmed and info
          or (entry.state == 'valid' or entry.state == 'missing' and diagnostics.isOptional(entry)) and normal or warn
        rightText(statusRight, y + 4, tr(label), color, statusWidth, regularFont)
      end
      if first > 1 then button(left, back - height, half - 2, 'Vorige') end
      if first < last then button(left + half + 2, back - height, inner - half - 2, 'Weitere') end
      button(left, back, inner, 'Zurück')
      if count > 0 then
        local range = string.format('%d-%d / %d', first, math.min(count, first + visible - 1), count)
        rightText(left + inner - 8, back + 4, range, info, half - 16, regularFont)
      end
    end
    return
  end
  if messagePage(widget) then
    local back = messageBack(z, layout)
    local height = layout.rowHeight
    local flags = regularFont + CUSTOM_COLOR
    local function messageText(x, y, value, color)
      lcd.setColor(CUSTOM_COLOR, color)
      lcd.drawText(x, y, value, flags)
    end
    local function button(x, y, w, label, selected)
      rect(x, y, w, height - 3, selected and info or panel)
      text(x + 8, y + 4, label, selected and bg or info, w - 16)
    end
    button(left, back, inner, 'Zurück')
    if widget.view ~= 'messages' then
      local message = widget.messageDetail
      local age = receiver.age(message)
      local top = layout.header + 9
      if message.armed ~= nil then
        text(left, top, message.armed == 1 and 'Armen bestätigt' or 'Entarmen bestätigt', info, inner)
        if age then text(left, top + layout.step, string.format(tr('vor %ds'), age), normal, inner) end
        return
      end
      local label = string.format(tr('Schweregrad %d'), message.severity)
      if age then label = label .. '  |  ' .. string.format(tr('vor %ds'), age) end
      if message.repeats > 1 then label = label .. '  |  x' .. message.repeats end
      text(left, top, label, message.severity <= 4 and warn or info, inner)
      local value = message.value
      for y = top + layout.smallHeight + 9, back - layout.smallHeight - 8, layout.step do
        if value == '' then break end
        local part = fit(value, inner, flags)
        messageText(left, y, part, message.severity <= 4 and warn or normal)
        value = string.sub(value, #part + 1)
      end
    else
      local top, _, first, index, total, visible = messageWindow(widget, z, layout)
      local filter = widget.filterFocus or index == 0
      button(left, top - height, inner, widget.warningsOnly and 'Filter: Warnungen & Fehler' or 'Filter: Alle', filter)
      if total == 0 then text(left, top, widget.warningsOnly and 'Keine Warnungen' or 'Keine FC-Meldungen', info, inner) end
      for i = first, first + visible - 1 do
        local entry = widget.messageList[i]
        local marker = entry.armed ~= nil
        local y, selected = top + (i - first) * height, not filter and i == index
        local age = receiver.age(entry)
        local meta = marker and (age and age .. 's' or '')
          or ('S' .. entry.severity .. (entry.repeats > 1 and ' x' .. entry.repeats or '')
            .. (age and ' ' .. age .. 's' or ''))
        local metaWidth = math.min(lcd.sizeText(meta, flags), math.floor(inner / 2))
        rect(left, y, inner, height - 3, selected and info or panel)
        local fg = selected and bg or marker and info or entry.severity <= 4 and warn or normal
        local value = marker and (entry.armed == 1 and '[ARMED]' or '[DISARMED]') or entry.value
        local preview, available = (selected and '> ' or '') .. value, inner - metaWidth - 24
        if lcd.sizeText(preview, flags) > available then
          preview = fit(preview, available - lcd.sizeText('...', flags), flags) .. '...'
        end
        messageText(left + 8, y + 4, preview, fg)
        text(left + inner - metaWidth - 8, y + 4, meta, fg, metaWidth)
      end
      local half, nav = math.floor(inner / 2), back - height
      if not filter and index > 1 then button(left, nav, half - 2, 'Neuere') end
      if not filter and index < total then button(left + half + 2, nav, inner - half - 2, 'Ältere') end
      if total > 0 then
        local position = index .. '/' .. total
        local w = lcd.sizeText(position, flags)
        text(left + inner - w - 8, back + 4, position, info, w)
      end
    end
    return
  end
  if widget.view then
    if widget.view == 'menu' then
      for i, line in ipairs(layout.subtitles) do
        literal(left, layout.subtitleY + (i - 1) * layout.step, line, normal, inner)
      end
      for i, line in ipairs(layout.repo) do
        text(left, layout.repoY + (i - 1) * layout.step, line, info, inner)
      end
      text(left + inner - layout.versionWidth, layout.versionY, versionLabel, normal, layout.versionWidth)
      rect(left, layout.divider, inner, 1, info)
    end
    local top, first, count, visibleChoices = rows(widget, layout)
    local rowHeight = widget.view == 'menu' and layout.menuRowHeight or layout.rowHeight
    if widget.view == 'language' then
      text(left, z.h - layout.smallHeight - 8, 'Nur für diese Sitzung', info, inner)
    elseif widget.view == 'profile' then
      local result = widget.firmwareResult
      if result then
        local y = z.h - (result.apStatusOnly and 3 or 2) * layout.step - 8
        literal(left, y, tr(result.title) .. (result.suffix and ' ' .. result.suffix or ''), info, inner)
        if result.apStatusOnly then
          y = y + layout.step
          text(left, y, 'ArduPilot-Statuspaket empfangen', normal, inner)
        end
        text(left, y + layout.step, result.detail, result.state == 'saved' and normal or warn, inner)
      elseif widget.profileError then
        text(left, z.h - layout.smallHeight - 8, 'Profil nicht gespeichert', warn, inner)
      end
    end
    local draft = widget.view == 'battery' and widget.batteryDraft
    if draft then
      local label = batterySetup.reportLabel(m, tr)
      local voltage = m:format('voltage')
      local valueWidth = lcd.sizeText(voltage, regularFont + CUSTOM_COLOR)
      literal(left, layout.languageTop, label, info, inner - valueWidth - 8)
      literal(left + inner - valueWidth, layout.languageTop, voltage, normal, valueWidth, regularFont)
      local average = m:cellAverage(draft.kind, draft.cells)
      if average then
        literal(left, layout.languageTop + layout.step,
          tr('Zell-MW (Vorschau)') .. ': ' .. average, info, inner)
      end
      if draft.error then text(left, z.h - layout.smallHeight - 8, 'Akku nicht gespeichert', warn, inner) end
    end
    for i = first, math.min(count, first + visibleChoices - 1) do
      local label, batteryWarning
      if widget.view == 'menu' then
        label = i == 1 and tr('Sprache') .. ': ' .. i18n.language(language).name
          or i == 2 and 'FC-Meldungen'
          or i == 3 and tr('Uhr') .. ': ' .. tr(clockEnabled(widget) and 'An' or 'Aus')
          or i == 4 and 'Telemetrie-Diagnose'
          or i == 5 and 'Letzte Armed-Phase'
          or i == 6 and 'GPS-Details'
          or i == 7 and 'Flugcontroller'
          or i == 8 and m.betaflight and 'Akku'
          or 'Zurück'
      elseif widget.view == 'profile' and i == 1 then label = 'Firmware erkennen'
      elseif widget.view == 'profile' and i <= 3 then
        local name = i == 2 and 'ArduPilot' or 'Betaflight'
        label = name .. ((i == 3) == m.betaflight and ' *' or '')
      elseif draft then label, batteryWarning = batterySetup.label(draft, i, tr, false, m)
      else
        label = widget.view == 'language' and i <= #i18n.languages and i18n.languages[i].name or 'Zurück'
      end
      local y, selected = top + (i - first) * rowHeight, i == widget.focus
      rect(left, y, inner, rowHeight - 3, selected and info or panel)
      local inset = math.min(4, math.floor((rowHeight - 3 - layout.smallHeight) / 2))
      if draft and draft.editing and i == 2 then
        literal(left + 12, y + inset, '-', bg, 32)
        literal(left + 48, y + inset, label, bg, inner - 96)
        literal(left + inner - 22, y + inset, '+', bg, 20)
      else
        local note = draft and not batterySetup.selectable(draft, i)
        text(left + 8, y + inset, (selected and '> ' or '') .. tr(label),
          selected and bg or batteryWarning and warn or note and info or normal, inner - 16)
      end
    end
    return
  end
  local function yesno(key)
    local v = m.values[key]
    return v == 1 and 'Ja' or v == 0 and 'Nein' or '--'
  end
  local yaw = m.values.yaw
  local directions = i18n.language(language).directions or i18n.language(1).directions
  local direction = yaw and directions[math.floor(((yaw % 360) + 22.5) / 45) % 8 + 1] or '--'
  local altitudeKey, showAltitude = m:flightAltitude()
  local groups = {
    {
      { 'AKKU / STATUS / GPS' },
      { 'Flugmodus', m:format('mode') },
      { m.betaflight and m:batteryLabel() or 'Akku (Spannung)', m:format('voltage') },
      { 'Akku (Strom)', m:format('current') },
      { 'Akku (Rest laut FC)', m:format('remaining') },
      { 'Akku (Verbrauch)', m:format('used') },
      { 'RC-Linkqualität', m:format('lq') },
      { 'GPS Fix', m.fix ~= nil and ({ [0]='Kein GPS', 'Nein', 'Ja 2D', 'Ja 3D', 'Ja DGPS', 'Ja RTK flt', 'Ja RTK fix' })[m.fix] or yesno('gpsfix') },
      { 'Satelliten', m:format('satellites') },
       not m.betaflight and { 'EKF zuletzt',
         receiver.ekf and tostring(receiver.ekf.value) .. ' / ' .. tostring(receiver.age(receiver.ekf) or 0) .. 's' or '--' } or nil,
    },
    {
      { 'FLUG' },
       { altitudeKey == 'altitude' and 'Höhe' or 'GPS-Höhe',
         showAltitude and m:format(altitudeKey) or '--' },
      { 'Roll', m:format('roll') },
      { 'Pitch', m:format('pitch') },
      { 'Yaw', m:format('yaw') },
       { 'H-Tempo GPS', m:flightSpeed() },
      { 'Richtung', direction },
      { 'Steigen', m:format('climb') },
    },
  }
  if not m.betaflight then
    local armed = m.values.armed
    table.insert(groups[1], 3, { 'Motoren', armed == 1 and 'ARMED' or armed == 0 and 'DISARMED' or '--' })
  else
    local average, hint = m:cellAverage(), m:fcModeHint()
    if average then table.insert(groups[1], 4, { 'Zell-MW', average }) end
    if hint then table.insert(groups[1], 3, { 'FC-Hinweis', tr(hint), true }) end
  end
  local cellWidth = math.floor(z.w / 2)
  local firstY, footer = z.y + layout.header + 4, z.y + layout.footerY
  local rowHeight = math.floor((footer - firstY - 2) / #groups[1])
  -- At the minimum widget size, keep all rows readable under the shared header.
  local bodyFont = rowHeight < layout.smallHeight and (TINSIZE or regularFont) or regularFont
  local bodyFlags = bodyFont + CUSTOM_COLOR
  for col, rows in ipairs(groups) do
    local x = z.x + (col - 1) * cellWidth + 8
    for slot, field in ipairs(rows) do
      local y = firstY + (slot - 1) * rowHeight
      if not field[2] then
        text(x, y, field[1], info, cellWidth - 16, bodyFont)
      else
        local value = tr(field[2])
        local valueWidth = math.min(lcd.sizeText(value, bodyFlags), cellWidth - 80)
        text(x, y, field[1], normal, cellWidth - 24 - valueWidth, bodyFont)
        text(x + cellWidth - 16 - valueWidth, y, value,
          (field[3] or string.find(value, '--', 1, true)) and warn or normal, valueWidth, bodyFont)
      end
    end
  end
  local status, severity = m:status()
  if severity == 'warn' then
    text(z.x + cellWidth + 8, firstY + #groups[2] * rowHeight, status, warn, cellWidth - 12, bodyFont)
  end
  local message, age = receiver.message, receiver.age(receiver.message)
  local messageColor = message and message.severity <= 4 and warn or normal
  local label = m.betaflight and 'Betaflight'
    or message and string.format(tr('FC-Meldung / vor %ds'), age or 0) or tr('FC-Meldung: --')
  local buttonX = z.x + z.w - 12 - menuW
  local hudHint = event ~= nil and tr('Rad: HUD')
  local hintW = hudHint and lcd.sizeText(hudHint, regularFont + CUSTOM_COLOR) + 16 or 0
  text(z.x + 8, footer, label, info, z.w - menuW - 24 - hintW)
  if event ~= nil then
    literal(buttonX - hintW, footer, hudHint, info, hintW - 8)
    rect(buttonX, footer - 5, menuW, layout.buttonHeight, panel)
    text(buttonX + 8, footer - 2, 'Menü', info, menuW - 16)
    if receiver.latestWarning() then
      local x, y = z.x + z.w - 12 - warningW, z.y + warningTop(layout)
      rect(x, y, warningW, layout.buttonHeight, panel)
      text(x + 8, y + math.floor((layout.buttonHeight - layout.smallHeight) / 2),
        'Letzte FC-Warnung', warn, warningW - 16)
    end
  else
    text(buttonX, footer, 'Vollbild: Menü', info, menuW)
  end
  if message then text(z.x + 8, footer + layout.messageStep, message.value, messageColor, z.w - 16) end

end
return { name = 'APMon', options = options, create = create, update = update,
  background = background, refresh = refresh }

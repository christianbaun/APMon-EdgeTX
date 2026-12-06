-- =============================================================================
-- APMon - EdgeTX Monitor for ArduPilot
-- File: SD/SCRIPTS/TELEMETRY/APMon.lua
-- Purpose: Render the GX12/Boxer telemetry pages, menus and saved language choice.
-- Project version: 1.6.0
-- Updated: 2026-12-01
-- Authors: Christian Baun
-- Development assistance: OpenAI Codex CLI (code, tests and documentation)
-- SPDX-License-Identifier: Apache-2.0
-- License: Apache License, Version 2.0 (https://www.apache.org/licenses/LICENSE-2.0)
-- See LICENSE in the repository or SCRIPTS/APMON/LICENSE.txt in SD packages.
-- =============================================================================

-- GX12 / Boxer: 128x64 telemetry application, classic EdgeTX 2.x LCD API.
local standalone = ... == true -- Set only by the SYS → Tools launcher.
local function reclaim()
  if type(collectgarbage) == 'function' then pcall(collectgarbage, 'collect') end
end
local function module(name, ...)
  -- Reclaim temporary bytecode/compiler objects from the preceding load.
  reclaim()
  local path = '/SCRIPTS/APMON/' .. name .. '.lua'
  local chunk, reason = loadScript(path)
  if not chunk then error('APMon: ' .. path .. ': ' .. tostring(reason or 'not loadable')) end
  return chunk(...)
end
local i18n = module('i18n', 'compact')
local core, config = module('core'), module('config')
local tracker = module('armed_summary').new(config.relativeAltitudeSensor)
local receiver = module('pass', 12, tracker)
local project = module('project')
local profile = module('fc_profile')
local batterySetup = module('battery_setup')
local batteryDraft
local firmwareProbe, firmwareResult
local arming
local monitor = core.new(config, receiver, tracker, profile)
local page, language, menuItem, languageItem = 1, 1, 1, 1
local showClock, saveError, selectedMessage, messageDetail = false, nil, nil, nil
local warningsOnly, filterFocus, messageList = false, false, nil
local view = 'data'
local sensorIndex = 1
local toolRenderer, toolError, toolPhase
local reportSaved
local uiBetaflight
local radioLanguage = type(getGeneralSettings) == 'function' and getGeneralSettings().language
local nativeUmlauts = not radioLanguage or string.upper(radioLanguage) == 'DE'
local preference = '/SCRIPTS/APMON/mono.cfg'
local function readPreferences()
  if not io or not io.open then return end
  local f = io.open(preference, 'r')
  if not f then return end
  local ok, code = pcall(io.read, f, 16)
  io.close(f)
  if ok and type(code) == 'string' then
    local languageCode, clockFlag = string.match(code, '^(%a+)%s*(1?)%s*$')
    showClock = clockFlag == '1'
    for i, entry in ipairs(i18n.languages) do
      if languageCode == entry.code then language = i; return end
    end
  end
end
readPreferences()
local function savePreferences()
  if not io or not io.open then return false end
  local f = io.open(preference, 'w')
  if not f then return false end
  local ok, result = pcall(io.write, f, i18n.language(language).code .. (showClock and '\n1' or ''))
  io.close(f)
  return ok and result ~= nil
end
local function tr(value) return i18n.text(language, value) end
local function match(event, ...)
  if not event or event == 0 then return false end
  for i = 1, select('#', ...) do
    if event == select(i, ...) then return true end
  end
  return false
end
local small = SMLSIZE or 0
local medium, large = MIDSIZE or small, DBLSIZE or MIDSIZE or small
local function textWidth(value, flags)
  if lcd.sizeText then return (lcd.sizeText(value, flags)) end
  -- EdgeTX 2.x monochrome has no sizeText. Budget glyph advances including
  -- spacing, with exceptions for common wide and narrow SMLSIZE glyphs.
  local _, count = string.gsub(value, '[^\128-\191]', '')
  if flags == small and small ~= 0 then
    local _, wide = string.gsub(value, '[#$+MWmw]', '')
    local _, spaces = string.gsub(value, ' ', '')
    local _, narrow = string.gsub(value, "[.!':|]", '')
    return count * 5 + wide - spaces * 2 - narrow * 3
  end
  local advance = flags == large and large ~= medium and 11 or flags == medium and medium ~= small and 9 or 6
  return count * advance
end
-- Trim UTF-8 as whole characters; labels are deliberately short on this LCD.
local function fit(value, width, flags)
  local size = textWidth(value, flags)
  while #value > 0 and size > width do
    local start = #value
    while start > 1 and string.byte(value, start) >= 128
        and string.byte(value, start) < 192 do start = start - 1 end
    value = string.sub(value, 1, start - 1)
    size = textWidth(value, flags)
  end
  return value, size
end
-- The monochrome EdgeTX font selects its non-ASCII glyphs by radio language.
-- Draw the missing German letters in the small font's cell (4 pixels plus
-- spacing), without changing the translated string or the radio settings.
local german = {['ä']='9061797', ['ö']='9069996', ['ü']='9099997',
  ['Ä']='9069F99', ['Ö']='9699996', ['Ü']='9099996', ['ß']='698A998'}
local germanPattern = '\195[\132\150\156\159\164\182\188]'
local function drawMono(x, y, value, flags, inverse, right)
  local style = flags + (inverse and (INVERS or 0) or 0)
  local first = not nativeUmlauts and flags == small and string.find(value, germanPattern)
  if not first then
    if right and RIGHT then lcd.drawText(x, y, value, style + RIGHT)
    else lcd.drawText(right and x - textWidth(value, flags) or x, y, value, style) end
    return
  end
  local function span(a, b)
    if a > b then return end
    local s = string.sub(value, a, b)
    if right then
      local left = x - textWidth(s, flags)
      lcd.drawText(RIGHT and x or left, y, s, style + (RIGHT or 0))
      x = RIGHT and lcd.getLastLeftPos and lcd.getLastLeftPos() or left
    else
      lcd.drawText(x, y, s, style)
      local last = lcd.getLastRightPos or lcd.getLastPos
      x = last and last() or x + textWidth(s, flags)
    end
  end
  local function glyph(at)
    if right then x = x - 5 end
    if inverse then lcd.drawFilledRectangle(x, y, 5, 7, FORCE or 0) end
    local rows = german[string.sub(value, at, at + 1)]
    local ink = inverse and (ERASE or 0) or (FORCE or 0)
    for row = 1, 7 do
      local bits = tonumber(string.sub(rows, row, row), 16)
      for col = 0, 3 do
        if math.floor(bits / 2 ^ (3 - col)) % 2 == 1 then
          lcd.drawFilledRectangle(x + col, y + row - 1, 1, 1, ink)
        end
      end
    end
    if not right then x = x + 5 end
  end
  if right then
    local offsets, n = {}, 0
    for at in string.gmatch(value, '()' .. germanPattern) do n = n + 1; offsets[n] = at end
    local stop = #value
    for i = n, 1, -1 do
      local at = offsets[i]
      span(at + 2, stop)
      glyph(at)
      stop = at - 1
    end
    span(1, stop)
  else
    local start = 1
    for at in string.gmatch(value, '()' .. germanPattern) do
      span(start, at - 1)
      glyph(at)
      start = at + 2
    end
    span(start, #value)
  end
end
local function rightText(x, y, value, flags, inverse)
  drawMono(x, y, value, flags, inverse, true)
end
local function filled(x, y, w, h)
  lcd.drawFilledRectangle(x, y, w, h, FORCE or 0)
end
local function dataHeader(width, title, counter)
  local right = width - 2
  local counterWidth = textWidth(counter, small)
  local clock = showClock and project.clock()
  local clockRight = right - counterWidth - 4
  local titleRight = clock and clockRight - textWidth(clock, small) - 4 or right - counterWidth - 2
  filled(0, 0, width, 9)
  drawMono(2, 2, fit(title == 'HUD' and title or 'APMon ' .. title, titleRight - 2, small), small, true)
  rightText(right, 2, counter, small, true)
  if clock then rightText(clockRight, 2, clock, small, true) end
end
local function instrument(x, right, key, alignRight, hidden)
  local value = hidden and '--' or string.match(monitor:format(key), '^%S+')
  local unit, unitWidth = fit(not hidden and config.sensors[key].unit or '', math.floor((right - x) / 3), small)
  local numberRight = right - (unitWidth > 0 and unitWidth + 2 or 0)
  local available = numberRight - x
  local flags, y = large, 18
  if flags == medium or textWidth(value, flags) > available then flags, y = medium, 22 end
  if flags == small or textWidth(value, flags) > available then flags, y = small, 27 end
  if textWidth(value, flags) > available then value = '--' end
  if alignRight then
    rightText(numberRight, y, value, flags)
    if unitWidth > 0 then rightText(right, 27, unit, small) end
  else
    lcd.drawText(x, y, value, flags)
    if unitWidth > 0 then
      local endX = lcd.getLastRightPos and lcd.getLastRightPos() or x + textWidth(value, flags)
      lcd.drawText(endX + 2, 27, unit, small)
    end
  end
end
local function field(x, right, y, label, value)
  local valueWidth = textWidth(value, small)
  if valueWidth > right - x then value, valueWidth = '--', textWidth('--', small) end
  label = fit(tr(label), right - x - valueWidth - 1, small)
  if label ~= '' then drawMono(x, y, label, small) end
  rightText(right, y, value, small)
end
local function menuOption(width, y, label, selected)
  if selected then
    filled(2, y, width - 4, 7)
    lcd.drawText(4, y, '>', small + (INVERS or 0))
  end
  drawMono(12, y, fit(label, width - 15, small), small, selected)
end
-- The same telemetry pulse as the color logo, reduced to a 14-pixel path.
local pulse = {0, 4, 3, 4, 5, 1, 7, 6, 9, 3, 10, 4, 13, 4}
local function menuHeader(width, title)
  local x, y = width - 18, 1
  filled(0, 0, width, 9)
  drawMono(2, y, fit(title, x - 4, small), small, true)
  for i = 1, #pulse - 2, 2 do
    lcd.drawLine(x + pulse[i], y + pulse[i + 1], x + pulse[i + 2], y + pulse[i + 3], SOLID or 255, ERASE or 0)
  end
end
local function projectMenu(width)
  menuHeader(width, project.title)
  for i, line in ipairs(project.repo) do
    lcd.drawText(2, 10 + (i - 1) * 7, fit(line, width - 4, small), small)
  end
  local version = fit(project.version, width - textWidth(project.repo[2], small) - 8, small)
  rightText(width - 2, 17, version, small)
  filled(2, 23, width - 4, 1)
  local labels = { tr('Sprache') .. ': ' .. i18n.language(language).name, tr('FC-Meldungen'),
    tr('Uhr') .. ': ' .. tr(showClock and 'An' or 'Aus'), tr('Telemetrie-Diagnose'),
     tr('Letzte Armed-Phase'), tr('GPS-Details'), tr('Flugcontroller') }
  if monitor.betaflight then labels[8] = tr('Akku') end
  local first = math.max(1, menuItem - 4)
  for i = first, first + 4 do menuOption(width, 25 + (i - first) * 8, labels[i], menuItem == i) end
end
local function summaryData(phase)
  -- Keep the formatted data, not the formatter, in the SW tool's memory.
  local summary = module('summary_view')
  return summary.rows(phase), summary.notes(phase)
end
local function saveReport(includeText)
  local timed, timestamp = pcall(module, 'report_time')
  local ok, saved = pcall(module, 'diagnostic_report', project.reportPath, project.version,
    config, monitor, receiver, tr, includeText, timed and timestamp or nil, profile.getDetection())
  return ok and saved == true
end
local function loadHud(draw)
  return module('mono_hud', monitor, receiver, dataHeader, field, tr, rightText, small,
    draw, module('hud_readings'))
end
local function loadTools(isDiagnostics)
  if view == 'data' then
    local ok, draw = pcall(module, 'hud')
    if ok then
      local ready, renderer = pcall(loadHud, draw)
      if ready then return renderer end
      draw = nil -- leave room for the numeric HUD on constrained radios
    end
    return loadHud()
  end
  if view == 'setup' then
    local check = module('setup_check', module)
    return module('mono_setup', {check = check, config = config, monitor = monitor, receiver = receiver,
      tr = tr, monoText = tr, english = i18n.language(language).code == 'en',
      header = menuHeader, field = field, rightText = rightText, small = small, fit = fit, textWidth = textWidth})
  end
  local rows, notes
  if toolPhase then rows, notes = summaryData(toolPhase) end
  return module(view == 'sensors' and 'mono_sensors' or isDiagnostics and 'mono_tools' or view == 'gps' and 'mono_gps'
    or view == 'messageDetail' and 'mono_message'
    or view == 'report' and 'mono_report' or 'mono_summary', {
    tr = tr, monoText = tr, header = menuHeader, field = field, drawText = drawMono,
    rightText = rightText, small = small, option = menuOption, fit = fit, textWidth = textWidth,
    monitor = monitor, receiver = receiver, tracker = tracker,
    rows = rows, notes = notes, message = messageDetail,
    diagnostics = isDiagnostics and module('diagnostics') or nil,
    gpsDetails = view == 'gps' and module('gps_details') or nil,
    reportPath = view == 'report' and project.reportPath or nil,
  })
end
local function closeArming()
  if arming.probe then arming.probe.cancel() end
  arming = nil
end
local function background()
  if arming and arming.probe then
    arming.result, arming.probe = arming.probe.cancel(), nil
  end
  monitor:sample()
end
local function run(event)
  local exitEvent = match(event, EVT_VIRTUAL_EXIT or EVT_EXIT_BREAK)
  if standalone and view == 'data' and exitEvent then return 1 end
  monitor:sample()
  if arming and (arming.model ~= profile.modelFilename() or not monitor.betaflight) then
    closeArming()
    view, sensorIndex = 'diagnostics', 1
  end
  if uiBetaflight ~= nil and uiBetaflight ~= monitor.betaflight then
    if firmwareProbe then
      firmwareResult, firmwareProbe = firmwareProbe.cancel(), nil
      view, sensorIndex = 'profile', monitor.betaflight and 3 or 2
    elseif view ~= 'data' then view = 'menu' end
    if not monitor.betaflight and menuItem == 8 then menuItem = 7 end
    batteryDraft = nil
    toolRenderer, messageDetail, messageList, selectedMessage = nil, nil, nil, nil
  end
  uiBetaflight = monitor.betaflight
  local nextEvent = match(event, EVT_VIRTUAL_NEXT, EVT_PLUS_FIRST, EVT_ROT_RIGHT)
  local prevEvent = match(event, EVT_VIRTUAL_PREV, EVT_MINUS_FIRST, EVT_ROT_LEFT)
  local enterEvent = match(event, EVT_VIRTUAL_ENTER or EVT_ENTER_BREAK or EVT_ENTER_FIRST)
  local step = nextEvent and 1 or prevEvent and -1 or 0
  if view == 'summary' then
    if exitEvent then view = 'menu'
    elseif enterEvent and tracker.last and toolRenderer then view, sensorIndex = 'summaryDetail', 1 end
  elseif view == 'summaryDetail' then
    if enterEvent or exitEvent then view = 'summary' end
    if step ~= 0 then sensorIndex = 3 - sensorIndex end
  elseif view == 'gps' then
    if exitEvent then view = 'menu' end
  elseif view == 'diagnostics' then
    if step ~= 0 then sensorIndex = (sensorIndex - 1 + step) % (monitor.betaflight and 4 or 3) + 1 end
    if exitEvent then view = 'menu'
    elseif enterEvent and toolRenderer then
      if sensorIndex == 1 then view, toolRenderer = 'sensors', nil
      elseif sensorIndex == 3 then view, toolRenderer = 'setup', nil
      elseif sensorIndex == 4 then
        view, toolRenderer = 'arming', nil
        arming = {model=profile.modelFilename(), index=1}
      else view, toolRenderer, enterEvent, reportSaved = 'report', nil, false, nil end
    end
  elseif view == 'arming' then
    if arming.probe then
      local result
      if exitEvent then result = arming.probe.cancel() else result = arming.probe.step() end
      if result then arming.result, arming.probe = result, nil end
    elseif exitEvent then
      closeArming()
      view, sensorIndex = 'diagnostics', 4
    elseif enterEvent then
      local ok, probe = pcall(module, 'arming_check', receiver, profile)
      arming.result = not ok and {title='Abfrage nicht verfügbar'} or nil
      arming.probe, arming.index = ok and probe or nil, 1
    elseif arming.result and arming.result.reasons and #arming.result.reasons > 0 then
      arming.index = (arming.index - 1 + step) % #arming.result.reasons + 1
    end
  elseif view == 'sensors' or view == 'setup' then
    if enterEvent or exitEvent then
      view, sensorIndex, toolRenderer = 'diagnostics', view == 'sensors' and 1 or 3, nil
    elseif view == 'sensors' and step ~= 0 then
      local count = #monitor.sensorList
      if count > 0 then sensorIndex = (sensorIndex - 1 + step) % count + 1 end
    end
  elseif view == 'report' then
    if exitEvent then view, sensorIndex, toolRenderer = 'diagnostics', 2, nil end
  elseif view == 'messageDetail' then
    if enterEvent or exitEvent then view, messageDetail = 'messages', nil end
  elseif view == 'messages' then
    if exitEvent then
      view, selectedMessage, messageList = 'menu', nil, nil
    else
      messageList = receiver.timeline(messageList, warningsOnly)
      local index = receiver.timelineIndex(messageList, selectedMessage)
      if index == 0 then filterFocus = true end
      if filterFocus then
        if nextEvent and index > 0 then filterFocus, selectedMessage = false, nil end
        if enterEvent then warningsOnly, selectedMessage = not warningsOnly, nil end
      elseif prevEvent and index == 1 then
        filterFocus = true
      else
        index = math.max(1, math.min(#messageList, index + step))
        local message = messageList[index]
        selectedMessage = index > 1 and message or nil
        if enterEvent then view, messageDetail, selectedMessage = 'messageDetail', message, message end
      end
    end
  elseif view == 'language' then
    local count = #i18n.languages
    if nextEvent then languageItem = languageItem % count + 1 end
    if prevEvent then languageItem = (languageItem - 2) % count + 1 end
    if exitEvent then view = 'menu' end
    if enterEvent then
      language = languageItem
      saveError = not savePreferences() and 'Sprache nicht gespeichert' or nil
      view = 'menu'
    end
  elseif view == 'profile' then
    if step ~= 0 then sensorIndex = (sensorIndex - 1 + step) % 3 + 1 end
    if exitEvent then view, saveError = 'menu', nil
    elseif enterEvent then
      firmwareResult = nil
      if sensorIndex == 1 then
        local ok, probe = pcall(module, 'firmware_detect', receiver, profile)
        if ok then view, firmwareProbe, saveError = 'firmware', probe, nil
        else
          firmwareResult = {state='unavailable', title='Abfrage nicht verfügbar', detail='Profil bleibt unverändert'}
          profile.rememberDetection(profile.modelFilename(), firmwareResult)
        end
      elseif profile.set(sensorIndex == 3 and 'Betaflight' or 'ArduPilot', getTime()) then
        monitor:sample(true)
        uiBetaflight = monitor.betaflight
        view, saveError, selectedMessage, messageDetail, messageList = 'menu', nil, nil, nil, nil
      else
        saveError = 'Profil nicht gespeichert'
      end
    end
  elseif view == 'firmware' then
    local result
    if exitEvent then result = firmwareProbe.cancel() else result = firmwareProbe.step() end
    if result then
      firmwareResult, firmwareProbe = result, nil
      monitor:sample(true)
      uiBetaflight = monitor.betaflight
      view, sensorIndex = 'profile', monitor.betaflight and 3 or 2
    end
  elseif view == 'battery' then
    if exitEvent then view, batteryDraft = 'menu', nil
    elseif step ~= 0 then
      if batteryDraft.editing then batterySetup.adjust(batteryDraft, step)
      else sensorIndex = batterySetup.move(batteryDraft, sensorIndex, step) end
    elseif enterEvent then
      local result = batterySetup.choose(batteryDraft, sensorIndex, profile)
      if result then
        if result == 'saved' then monitor:sample(true) end
        view, batteryDraft = 'menu', nil
      end
    end
  elseif view == 'unsupported' then
    if enterEvent or exitEvent then view = 'menu' end
  elseif view == 'menu' then
    if step ~= 0 then menuItem = (menuItem - 1 + step) % (monitor.betaflight and 8 or 7) + 1 end
    if exitEvent then view = 'data' end
    if enterEvent then
      if menuItem == 1 then view, languageItem = 'language', language
      elseif menuItem == 2 then view, selectedMessage, filterFocus = monitor.betaflight and 'unsupported' or 'messages', nil, false
      elseif menuItem == 3 then
        showClock = not showClock
        saveError = not savePreferences() and 'Uhr nicht gespeichert' or nil
      elseif menuItem == 4 then
        view, sensorIndex = 'diagnostics', 1
      elseif menuItem == 5 then
        view = monitor.betaflight and 'unsupported' or 'summary'
      elseif menuItem == 6 then
        view = 'gps'
      elseif menuItem == 7 then
        view, sensorIndex, saveError, firmwareResult = 'profile', monitor.betaflight and 3 or 2, nil, nil
      elseif menuItem == 8 and monitor.betaflight then
        view, sensorIndex, batteryDraft = 'battery', 1, batterySetup.open(monitor, profile)
      end
    end
  elseif enterEvent then
    view, menuItem = 'menu', 1
  elseif step ~= 0 then page = (page - 1 + step) % 3 + 1 end
  local width = LCD_W or 128
  lcd.clear()
  local function text(y, value, inverse)
    drawMono(0, y, fit(value, width, small), small, inverse)
  end
  local diagnosticsPage = view == 'diagnostics' or view == 'sensors'
  local summaryPage = view == 'summary' or view == 'summaryDetail'
  local hudPage = view == 'data' and page == 3
  if diagnosticsPage or summaryPage or view == 'gps' or (view == 'report' and reportSaved == nil)
      or view == 'messageDetail' or view == 'setup' or hudPage then
    local phase = summaryPage and tracker.last or nil
    if toolPhase ~= phase then toolRenderer, toolPhase = nil, phase end
    if toolRenderer == nil then
      local ok, render = pcall(loadTools, diagnosticsPage)
      toolRenderer = ok and render or false
      if not ok then
        toolError = string.find(string.lower(tostring(render)), 'memory', 1, true)
          and 'Speicher knapp' or 'Werkzeug nicht ladbar'
      end
    end
    if toolRenderer then
      local includeText = toolRenderer(view, width, sensorIndex, text, step, enterEvent)
      if view == 'report' and includeText ~= nil then
        -- Do not keep the dialog or diagnostics resident during the export.
        toolRenderer = nil
        reportSaved = saveReport(includeText)
      end
    else
      if hudPage then dataHeader(width, 'HUD', '3/3')
      else
        menuHeader(width, tr(view == 'sensors' and 'Sensoren' or diagnosticsPage and 'Telemetrie-Diagnose' or view == 'gps' and 'GPS-Details'
          or view == 'report' and 'Diagnosebericht' or view == 'setup' and 'Einrichtungscheck'
          or view == 'messageDetail' and 'FC-Meldungen' or 'Letzte Armed-Phase'))
      end
      text(11, tr(toolError))
      text(57, tr(hudPage and 'Rad: Seite' or (view == 'report' or view == 'sensors' or view == 'setup') and 'RTN: Diagnose'
        or view == 'messageDetail' and 'RTN: Liste' or 'RTN: Menü'))
    end
    if view ~= 'report' or reportSaved == nil then return 0 end
  end
  toolRenderer, toolError, toolPhase = nil, nil, nil
  if view == 'arming' then
    menuHeader(width, tr('Armsperren'))
    local result = arming.result
    if arming.probe then
      text(12, tr('Armsperren werden gelesen'))
      text(57, tr('RTN: Abbruch'))
    elseif not result then
      text(12, tr('Nur am Boden, nur lesend'))
      text(22, tr('Propeller abnehmen'))
      text(32, tr('CRSF-Werkzeuge schließen'))
      text(57, tr('ENT: Abfrage starten'))
    else
      local hint, continuation = tr('ENT: Erneut abfragen'), nil
      local noClearanceY
      local elapsed = result.time and getTime() - result.time
      if not elapsed then
        text(12, tr('Status nicht verfügbar'))
        text(22, tr(result.title))
        if result.found then
          text(30, result.found)
          text(38, tr('Versionen: siehe README'))
        end
      elseif elapsed < 0 or elapsed >= 1000 then
        text(12, tr('Momentaufnahme veraltet'))
      else
        local count = #result.reasons
        if count == 1 then
          local label, detail = tr('ENT: Update'), tr('(erneut abfragen)')
          local full = label .. ' ' .. detail
          if textWidth(full, small) <= width then hint = full
          else hint, continuation = label, detail end
        elseif count > 1 then
          hint = tr('Rad: blättern') .. '  ' .. tr('ENT: Update')
        end
        local position = count == 1 and tr('1 Sperrgrund')
          or count > 1 and arming.index .. '/' .. count or nil
        local age = string.format(tr('vor %d s'), math.floor(elapsed / 100))
        text(12, position and position .. '  ' .. age or age)
        local reason = result.reasons[arming.index]
        if reason then
          text(22, reason.name or tr('Unbekanntes Bit:') .. ' ' .. reason.bit)
          if reason.detail then text(32, tr(reason.detail)) end
        else
          text(22, tr('FC meldet keine Armsperre'))
          noClearanceY = 32
        end
      end
      text(noClearanceY or (continuation and 43 or 46), tr('Keine Flugfreigabe'))
      if continuation then text(50, hint) end
      text(57, continuation or hint)
    end
    return 0
  end
  if view == 'report' then
    menuHeader(width, tr('Diagnosebericht'))
    text(11, tr(reportSaved and 'Bericht gespeichert' or 'Schreibfehler'), not reportSaved)
    if reportSaved then text(20, project.reportPath) end
    text(57, tr('RTN: Diagnose'))
    return 0
  end
  if view == 'menu' then
    projectMenu(width)
    return 0
  end
  if view == 'battery' then
    menuHeader(width, tr('Akku'))
    field(0, width - 2, 11, batterySetup.reportLabel(monitor, tr), monitor:format('voltage'))
    local average = monitor:cellAverage(batteryDraft.kind, batteryDraft.cells)
    if average then field(0, width - 2, 18, 'Zell-MW (Vorschau)', average) end
    for i = 1, batterySetup.count do
      local label = batterySetup.label(batteryDraft, i, tr, true, monitor)
      if i == 2 and batteryDraft.editing then label = '< ' .. label .. ' >' end
      menuOption(width, 25 + (i - 1) * 7, label, sensorIndex == i)
    end
    if batteryDraft.error then text(55, tr('Akku nicht gespeichert'))
    elseif batteryDraft.editing then text(55, tr('Rad: Wert, ENT: OK'))
    elseif sensorIndex == 1 then text(55, tr('ENT: Art wechseln'))
    elseif sensorIndex == 2 and batteryDraft.kind == 'pack' then text(55, tr('ENT: Zahl bearbeiten')) end
    return 0
  end
  if view == 'profile' then
    menuHeader(width, tr('Flugcontroller'))
    menuOption(width, 11, tr('Firmware erkennen'), sensorIndex == 1)
    menuOption(width, 20, 'ArduPilot' .. (monitor.betaflight and '' or ' *'), sensorIndex == 2)
    menuOption(width, 29, 'Betaflight' .. (monitor.betaflight and ' *' or ''), sensorIndex == 3)
    if firmwareResult and firmwareResult.apStatusOnly then
      text(39, tr('AP-Status empfangen'))
      text(47, tr('Firmware unbestätigt'))
      text(55, tr('Profil unverändert'))
      return 0
    elseif firmwareResult then
      text(39, tr(firmwareResult.title) .. (firmwareResult.suffix and ' ' .. firmwareResult.suffix or ''))
      text(47, tr(firmwareResult.detail))
    elseif saveError then text(40, tr(saveError), true) end
    text(55, tr('Enter: wählen'))
    return 0
  end
  if view == 'firmware' then
    menuHeader(width, tr('Firmware erkennen'))
    text(11, tr('Firmware wird geprüft'))
    text(21, tr('MSP_FC_VARIANT per CRSF'))
    text(30, tr('ArduPilot-Versionsmeldung'))
    text(39, tr('und FC-Status prüfen'))
    text(47, tr('Nur am Boden, nur lesend'))
    text(57, tr('RTN: Abbruch'))
    return 0
  end
  if view == 'unsupported' then
    menuHeader(width, tr(menuItem == 2 and 'FC-Meldungen' or 'Letzte Armed-Phase'))
    text(15, tr('Nur mit ArduPilot'))
    text(57, tr('RTN: Menü'))
    return 0
  end
  if view == 'language' then
    menuHeader(width, 'APMon / ' .. tr('Sprache'))
    local top = math.max(1, languageItem - 3)
    for i = top, math.min(#i18n.languages, top + 3) do
      menuOption(width, 12 + (i - top) * 10, i18n.languages[i].name, languageItem == i)
    end
    text(54, tr('Enter: wählen'), false)
    return 0
  end
  local v = monitor.values
  local function fmt(key) return monitor:format(key) end
  if view == 'messages' then
    menuHeader(width, tr('FC-Meldungen'))
    messageList = receiver.timeline(messageList, warningsOnly)
    local index, count = receiver.timelineIndex(messageList, selectedMessage), #messageList
    local filter = filterFocus or index == 0
    menuOption(width, 10, tr(warningsOnly and 'Filter: Warnungen' or 'Filter: Alle'), filter)
    if count == 0 then text(21, tr(warningsOnly and 'Keine Warnungen' or 'Keine FC-Meldungen')) end
    local first = math.max(1, index - 3)
    for i = first, math.min(count, first + 3) do
      local entry = messageList[i]
      local label
      if entry.armed ~= nil then
        local age = receiver.age(entry)
        label = (entry.armed == 1 and '[ARMED]' or '[DISARMED]') .. (age and ' ' .. age .. 's' or '')
      else
        label = 'S' .. entry.severity .. ' ' .. entry.value
      end
      if textWidth(label, small) > width - 15 then
        label = fit(label, width - 15 - textWidth('...', small), small) .. '...'
      end
      menuOption(width, 19 + (i - first) * 9, label, not filter and i == index)
    end
    text(57, tr(filter and 'ENT: Filter' or 'ENT: Details'))
    if count > 0 then rightText(width - 2, 57, index .. '/' .. count, small) end
    return 0
  end

  local right, split = width - 2, math.floor(width / 2)
  dataHeader(width, tr(page == 1 and 'Übersicht' or 'Flugwerte'), page .. '/3')

  -- The voltage card keeps the same position and size on both data pages.
  local boxLeft, legendX = split - 2, split + 4
  local legend, legendWidth = fit(tr(monitor:batteryLabel()), right - legendX - 3, small)
  local topRight = legendX + legendWidth + 2
  filled(boxLeft, 13, legendX - boxLeft - 2, 1)
  filled(topRight, 13, width - topRight, 1)
  filled(boxLeft, 14, 1, 20)
  filled(width - 1, 14, 1, 20)
  filled(2, 34, width - 2, 1)
  lcd.drawText(legendX, 10, legend, small)
  instrument(boxLeft + 2, right, 'voltage', true)

  local leftRight, rightX = split - 3, split - 1
  local function compact(key) return (string.gsub(fmt(key), ' ', '')) end
  if page == 1 then
    lcd.drawText(2, 10, fit(tr('Flugmodus'), leftRight - 2, small), small)
    local mode = fmt('mode')
    local modeFont = textWidth(mode, 0) <= leftRight - 2 and 0 or small
    lcd.drawText(2, 18, fit(mode, leftRight - 2, modeFont), modeFont)
    if not monitor.betaflight then
      lcd.drawText(2, 27, v.armed == 1 and 'ARMED' or v.armed == 0 and 'DISARMED' or '--', small)
    else
      local hint = monitor:fcModeHint()
      if hint then drawMono(2, 27, fit(tr(hint), leftRight - 2, small), small) end
    end
    local fixes = {[0]='Keins', 'Nein', '2D', '3D', 'DGPS', 'RTKflt', 'RTKfix'}
    local fix = monitor.fix ~= nil and tr(fixes[monitor.fix] or '--')
      or v.gpsfix == 1 and tr('Ja') or v.gpsfix == 0 and tr('Nein') or '--'
    field(2, leftRight, 35, 'Strom', compact('current'))
    field(2, leftRight, 42, 'Rest', compact('remaining'))
    field(2, leftRight, 49, 'Verbr.', compact('used'))
    field(rightX, right, 35, 'LQ', compact('lq'))
    field(rightX, right, 42, 'GPS', fix .. '/' .. fmt('satellites'))
    if not monitor.betaflight then
      local ekf = receiver.ekf and tostring(receiver.ekf.value) .. '/'
        .. tostring(receiver.age(receiver.ekf) or 0) .. 's' or '--'
      field(rightX, right, 49, 'EKF', ekf)
    else
      local average = monitor:cellAverage()
      if average then field(rightX, right, 49, 'Zell-MW', (string.gsub(average, ' ', ''))) end
    end
  else
    local altitude = tr('Höhe')
    local key, show = monitor:flightAltitude()
    drawMono(2, 10, key == 'gpsaltitude' and v.gpsaltitude ~= nil and 'GAlt' or altitude, small)
    instrument(2, leftRight, key, false, not show)
    local function angle(key) return (string.gsub(compact(key), 'deg$', '°')) end
    -- Put the unit in the caption so a GPS reading cannot be mistaken for fix status.
    local speed = monitor:flightSpeed()
    local unit = config.sensors.speed.unit
    local number = string.match(speed, '^%S+')
    local label = unit and unit ~= '' and 'GPS ' .. unit or 'GPS-Tempo'
    if textWidth(tr(label), small) + textWidth(number, small) + 1 > leftRight - 2 then
      label = unit and unit ~= '' and 'GPS' .. unit or 'GSpd'
    end
    if textWidth(label, small) + textWidth(number, small) + 1 > leftRight - 2 then
      label = 'GSpd'
    end
    field(2, leftRight, 35, label, number)
    field(2, leftRight, 42, 'Vario', compact('climb'))
    field(rightX, right, 35, 'Roll', angle('roll'))
    field(rightX, right, 42, 'Pitch', angle('pitch'))
    local yaw = angle('yaw')
    if v.yaw then
      local directions = i18n.language(language).directions or i18n.language(1).directions
      local direction = directions[math.floor(((v.yaw % 360) + 22.5) / 45) % 8 + 1]
      local combined = yaw .. ' ' .. direction
      if textWidth('Yaw', small) + textWidth(combined, small) + 1 <= right - rightX then
        yaw = combined
      else
        field(2, leftRight, 49, 'Dir', direction)
      end
    end
    field(rightX, right, 49, 'Yaw', yaw)
  end
  local _, severity = monitor:status()
  local footer = saveError and tr(saveError)
    or severity == 'warn' and tr('FC-Daten fehlen')
  if footer then
    text(57, footer, true)
  else
    lcd.drawText(2, 57, tr('Rad: Seite'), small)
    local menu = tr('ENT: Menu')
    rightText(right, 57, menu, small)
    if receiver.message then
      local badge = receiver.message.severity <= 4 and 'FC!' or 'FC'
      local x = math.floor((width - textWidth(badge, small)) / 2)
      if x > 2 + textWidth(tr('Rad: Seite'), small) and x + textWidth(badge, small) < right - textWidth(menu, small) then
        lcd.drawText(x, 57, badge, small)
      end
    end
  end
  return 0
end
return { run = run, background = not standalone and background or nil }

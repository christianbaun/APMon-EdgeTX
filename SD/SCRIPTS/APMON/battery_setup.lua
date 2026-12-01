-- SPDX-License-Identifier: Apache-2.0
-- APMon: local Betaflight battery editor shared by SW and COLOR.
-- Project version: 1.5.1
local M = {count=4}
local nextKind = {unknown='pack', pack='cell', cell='unknown'}
local kinds = {unknown='Unbekannt', pack='Packspannung vom FC', cell='Zellmittel vom FC'}
local shortKinds = {unknown='Unbekannt', pack='Packspannung', cell='Zellmittel'}
function M.open(monitor, profile)
  return {filename=profile.modelFilename(), kind=monitor.batteryKind or 'unknown', cells=monitor.batteryCells or 0}
end
function M.adjust(draft, step)
  if draft.editing then draft.cells = (draft.cells + step) % 33 end
end
function M.selectable(draft, index)
  return index ~= 2 or draft.kind == 'pack'
end
function M.move(draft, index, step)
  index = (index - 1 + step) % M.count + 1
  if not M.selectable(draft, index) then index = (index - 1 + step) % M.count + 1 end
  return index
end
function M.reportLabel(monitor, tr)
  local source = monitor.sources.voltage
  return tr('Gemeldet:') .. (source and source.state == 'valid' and ' ' .. source.name or '')
end
function M.choose(draft, index, profile)
  if index == 1 then draft.kind = nextKind[draft.kind]
  elseif index == 2 then draft.editing = draft.kind == 'pack' and not draft.editing
  elseif index == 3 then
    if profile.setBattery(draft.filename, draft.kind, draft.cells, getTime()) then return 'saved' end
    draft.error = true
  else return 'back' end
end
function M.label(draft, index, tr, compact, monitor)
  if index == 1 then
    return (compact and 'FC' or tr('Spannungsart')) .. ': ' .. tr((compact and shortKinds or kinds)[draft.kind])
  end
  if index == 2 then
    if draft.kind == 'cell' then
      if monitor:cellVoltageTooHigh() then
        local source = monitor.sources.voltage
        if source and source.name == 'RxBt' then
          return tr(compact and 'RxBt prüfen: zu hoch' or 'RxBt prüfen – Wert passt nicht zum Zellmittel'), true
        end
        return tr(compact and 'Spannung zu hoch' or 'Spannungsquelle prüfen – Wert passt nicht zum Zellmittel'), true
      end
      return tr('Keine Berechnung nötig')
    end
    if draft.kind == 'unknown' then
      return (compact and '' or 'Betaflight CLI: ') .. 'get report_cell_voltage'
    end
    local value = draft.cells == 0 and tr('Aus') or draft.cells .. 'S'
    return tr('Zellenzahl') .. ': ' .. value
  end
  return tr(index == 3 and 'Speichern' or 'Abbrechen')
end
return M

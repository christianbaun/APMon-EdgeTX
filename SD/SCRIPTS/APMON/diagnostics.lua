-- =============================================================================
-- APMon - EdgeTX Monitor for ArduPilot
-- File: SD/SCRIPTS/APMON/diagnostics.lua
-- Purpose: Summarize EdgeTX sensor and FC passthrough status for both displays.
-- Project version: 1.6.0
-- Updated: 2026-12-01
-- Authors: Christian Baun
-- Development assistance: OpenAI (code, tests and documentation)
-- SPDX-License-Identifier: Apache-2.0
-- License: Apache License, Version 2.0 (https://www.apache.org/licenses/LICENSE-2.0)
-- See LICENSE in the repository or SCRIPTS/APMON/LICENSE.txt in SD packages.
-- =============================================================================

local M = {}
M.stateLabel = { valid = 'Gültig', missing = 'Nicht gefunden', stale = 'Veraltet',
  invalid = 'Ungültig', noapi = 'API fehlt', unknown = 'Unbekannt', unreceived = 'Nicht empfangen',
  unsupported = 'Nicht verfügbar' }

-- Match the setup check's basic telemetry and HUD sources. Other sources
-- can be absent, for example Alt on a Betaflight build without a barometer.
local basic = {voltage=true, roll=true, pitch=true}
local fcSensor = {voltage=true, current=true, remaining=true, used=true, mode=true, roll=true,
  pitch=true, yaw=true, altitude=true, gpsaltitude=true, climb=true, gps=true,
  heading=true, speed=true, satellites=true}
function M.isOptional(entry)
  return entry.key ~= 'lq' and not basic[entry.key]
end

function M.sensorLabel(monitor, entry)
  if entry.key ~= 'gps' or entry.state ~= 'valid' then
    return M.stateLabel[entry.state], entry.state == 'valid'
  end
  -- A current, well-formed coordinate is not evidence of a GNSS fix.
  local fix = monitor.gpsFixLabel
  if not fix then return 'Fix unbestätigt', false end
  if fix == 'Kein Fix' or fix == 'Kein GPS' then return fix, false end
  return 'Fix bestätigt', true
end

function M.summary(monitor, receiver)
  local sources, valid = monitor.sensorList, 0
  local hasFC, issue, optional
  for _, entry in ipairs(sources) do
    if entry.state == 'valid' then
      valid = valid + 1
      if fcSensor[entry.key] then hasFC = true end
    elseif entry.state ~= 'noapi' then
      if basic[entry.key] then issue = issue or entry
      elseif M.isOptional(entry) then optional = optional or entry end
    end
  end
  local fcState, fcAge = 'unsupported', nil
  if not monitor.betaflight then fcState, fcAge = receiver.status('armed') end
  return {
    link = monitor.sources.lq, valid = valid, total = #sources, hasFC = hasFC,
    issue = issue, optional = optional,
    fcState = fcState, fcAge = fcAge,
    message = receiver.message, messageAge = receiver.age(receiver.message),
  }
end
return M

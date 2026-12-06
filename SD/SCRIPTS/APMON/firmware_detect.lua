-- SPDX-License-Identifier: Apache-2.0
-- Foreground-only, read-only firmware identity probe. EdgeTX validates the
-- outer CRSF CRC. MSP-over-CRSF framing: Betaflight telemetry/msp_shared.c.
-- Project version: 1.6.0
-- Updated: 2026-11-30
local receiver, profile = ...
local transport = assert(loadScript('/SCRIPTS/APMON/msp_read.lua'))()
local start = getTime()
local filename = profile.modelFilename()
local old = profile.get(start)
local variant = 2
local timeout, budget = 400, 12 -- EdgeTX ticks are 10 ms.
local probe = {}
local owned = receiver.claimProbe(probe, start, start + timeout)
local listening, sent, nextSend, attempts = false, false, start, 0
local msId, conflicting, apBanner, apStatus
local readVariant = transport.reader(variant, 4, 4)
local function readMSP(p)
  local value = readVariant(p)
  if value and string.match(value, '^[A-Z0-9]+$') then
    if msId and msId ~= value then conflicting = true end
    msId = value
  end
end
local apNames = {ArduCopter=true, ArduPlane=true, Rover=true, ArduRover=true,
  ArduSub=true, ArduHeli=true, AntennaTracker=true, Blimp=true, ArduPilot=true}
local function readAP(p)
  if p[1] == 0xF0 and #p >= 7 and p[2] == 1 and p[3] == 0x50 then
    apStatus = true
  elseif p[1] == 0xF2 and p[2] and p[2] >= 1 and p[2] <= 9 and #p >= 2 + p[2] * 6 then
    for i = 3, 3 + (p[2] - 1) * 6, 6 do
      if p[i] == 1 and p[i + 1] == 0x50 then apStatus = true; break end
    end
  elseif p[1] == 0xF1 and #p >= 3 and p[2] <= 7 then
    local text = ''
    for i = 3, math.min(#p, 52) do
      if p[i] == 0 then break end
      text = text .. string.char(p[i])
    end
    local name = string.match(text, '^(%a+) V%d+%.%d+%.%d+')
    if apNames[name] then apBanner = true end
  end
end
local function finish(result, name, id, apStatusOnly)
  receiver.releaseProbe(probe)
  local title = name and 'Erkannt:' or (result == 'unsupported' and 'Fremde Kennung:'
    or result == 'conflict' and 'Widersprüchliche Kennung'
    or result == 'cancelled' and 'Abgebrochen'
    or result == 'unavailable' and 'Abfrage nicht verfügbar' or 'Nicht eindeutig erkannt')
  local detail = result == 'saved' and 'Profil gespeichert'
    or result == 'notSaved' and 'Profil nicht gespeichert' or 'Profil bleibt unverändert'
  local outcome = {state=result, name=name, id=id, title=title, detail=detail, suffix=name or id,
    method=id and 'msp' or name and 'passthrough' or nil, apStatusOnly=apStatusOnly}
  if profile.rememberDetection then profile.rememberDetection(filename, outcome) end
  return outcome
end
local function decide()
  local ap = apBanner and apStatus
  if conflicting or (ap and msId and msId ~= 'ARDU') then return finish('conflict') end
  local name = msId == 'BTFL' and 'Betaflight' or (msId == 'ARDU' or ap) and 'ArduPilot' or nil
  if not name then
    -- Status packets alone are evidence of telemetry, not firmware identity.
    if msId then return finish('unsupported', nil, msId) end
    return finish('unknown', nil, nil, apStatus == true)
  end
  -- The model file is checked again in step before persisting anything.
  if not profile.set(name, getTime()) then return finish('notSaved', name, msId) end
  return finish('saved', name, msId)
end
function probe.cancel() return finish('cancelled') end
function probe.step()
  local now = getTime()
  if not filename or profile.modelFilename() ~= filename or profile.get(now) ~= old or now < start then
    return finish('unknown')
  end
  if now - start >= timeout then return decide() end
  if not owned or type(crossfireTelemetryPop) ~= 'function' then
    if now - start >= 50 then return finish('unavailable') end
    return
  end
  for _ = 1, budget do
    local command, p = crossfireTelemetryPop()
    if not command then listening = true; break end
    if command == 0x80 and transport.validBytes(p) then
      if old == 'ArduPilot' then receiver.decode(command, p, now) end
      if listening then readAP(p) end
    elseif command == transport.response and sent then readMSP(p) end
  end
  if listening and not msId and not (apBanner and apStatus) and now >= nextSend and attempts < 2
      and type(crossfireTelemetryPush) == 'function' then
    -- Start frame, MSPv1, empty read request, command 2 and its legacy XOR.
    local queued = transport.push(variant, attempts)
    if queued then
      sent, attempts, nextSend = true, attempts + 1, now + 150
    else
      nextSend = now + 20
      if queued == nil then attempts = 2 end -- No CRSF transport available.
    end
  end
end
return probe

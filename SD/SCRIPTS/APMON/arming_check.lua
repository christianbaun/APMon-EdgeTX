-- SPDX-License-Identifier: Apache-2.0
-- Project version: 1.5.0
-- Updated: 2026-11-30
-- Authors: Christian Baun
-- Development assistance: OpenAI Codex (code and tests)
-- Explicit, one-shot Betaflight bench query. Nothing leaves this view or is saved.
local receiver, profile = ...
local transport = assert(loadScript('/SCRIPTS/APMON/msp_read.lua'))()
local commands, minimum, maximum = {2, 1, 3, 101}, {4, 3, 3, 24}, {4, 3, 3, 39}
-- Betaflight 4.5.0, MSP API 1.46: msp/msp.c and fc/runtime_config.{h,c}.
-- Use the same names as CLI status, in wire bit order.
local flags = {'NOGYRO', 'FAILSAFE', 'RXLOSS', 'NOT_DISARMED', 'BOXFAILSAFE',
  'RUNAWAY', 'CRASH', 'THROTTLE', 'ANGLE', 'BOOTGRACE', 'NOPREARM', 'LOAD',
  'CALIB', 'CLI', 'CMS', 'BST', 'MSP', 'PARALYZE', 'GPS', 'RESCUE_SW',
  'DSHOT_TELEM', 'REBOOT_REQD', 'DSHOT_BBANG', 'NO_ACC_CAL', 'MOTOR_PROTO', 'ARMSWITCH'}
local descriptions = {
  NOGYRO='Kein Gyro erkannt', FAILSAFE='Failsafe aktiv', RXLOSS='RC-Signal fehlt',
  NOT_DISARMED='Arm an nach RC-Ausfall', BOXFAILSAFE='Failsafe-Modus aktiv',
  RUNAWAY='Startschutz ausgelöst', CRASH='Absturz erkannt', THROTTLE='Gas nicht unten',
  ANGLE='Neigung zu groß', BOOTGRACE='FC startet noch', NOPREARM='Prearm fehlt',
  LOAD='FC-Last zu hoch', CALIB='Kalibrierung läuft', CLI='CLI aktiv',
  CMS='Konfigurationsmenü aktiv', BST='BST sperrt Armen', MSP='MSP sperrt Armen',
  PARALYZE='Paralyze aktiv', GPS='GPS-Fix unzureichend', RESCUE_SW='Rescue-Schalter aktiv',
  DSHOT_TELEM='DShot-Telemetrie fehlt', REBOOT_REQD='Neustart erforderlich',
  DSHOT_BBANG='DShot-Bitbang-Fehler', NO_ACC_CAL='ACC nicht kalibriert',
  MOTOR_PROTO='Motorprotokoll fehlt', ARMSWITCH='Arm-Schalterstellung',
}
local labels = {unavailable='Abfrage nicht verfügbar', unsupported='Firmware nicht unterstützt',
  timeout='Keine MSP-Antwort', invalid='Ungültige MSP-Antwort', cancelled='Abgebrochen'}
local start, filename = getTime(), profile.modelFilename()
local deadline = start + 600 -- 10 ms ticks, including all transactions.
local probe, owned = {}
local stage, listening, read, sent, nextPush = 1, false, nil, nil, start
local done, partial

local function finish(state, reasons, now)
  if not done then
    receiver.releaseProbe(probe)
    done = {state=state, title=labels[state], reasons=reasons, time=now}
  end
  return done
end

local function decodeStatus(payload, now)
  -- The low nibble at byte 16 is the number of additional mode bytes.
  -- No high bits are defined in this layout. Three trailing bytes follow the mask.
  local extra = string.byte(payload, 16)
  local countAt = 17 + extra
  if extra > 15 or #payload ~= 24 + extra or string.byte(payload, countAt) ~= #flags then
    return finish('invalid')
  end
  local reasons = {}
  for bit = 0, 31 do
    local byte = string.byte(payload, countAt + 1 + math.floor(bit / 8))
    if math.floor(byte / 2 ^ (bit % 8)) % 2 == 1 then
      local name = flags[bit + 1]
      reasons[#reasons + 1] = {name=name, bit=bit, detail=descriptions[name]}
    end
  end
  return finish('valid', reasons, now)
end

function probe.cancel() return finish('cancelled') end
function probe.step()
  if done then return done end
  local now = getTime()
  if not filename or profile.modelFilename() ~= filename or profile.get(now) ~= 'Betaflight'
      or now < start then return finish('cancelled') end
  if not owned then return finish('unavailable') end
  if now >= deadline or (sent and now - sent >= 150) then return finish(partial and 'invalid' or 'timeout') end
  for _ = 1, 12 do
    local frame, p = crossfireTelemetryPop()
    if not frame then listening = true; break end
    if read and frame == transport.response then
      local payload, fragment = read(p)
      if fragment then partial = true end
      if payload == false then return finish('invalid') end
      if payload then
        if stage == 1 and payload ~= 'BTFL' then return finish('unsupported') end
        if stage == 2 and payload ~= string.char(0, 1, 46) then return finish('unsupported') end
        if stage == 3 and payload ~= string.char(4, 5, 0) then return finish('unsupported') end
        if stage == 4 then return decodeStatus(payload, now) end
        stage, listening, read, sent, nextPush, partial = stage + 1, false, nil, nil, now, nil
      end
    end
  end
  if listening and not read and now >= nextPush then
    local command = commands[stage]
    local queued = transport.push(command, stage - 1)
    if queued then
      read, sent = transport.reader(command, minimum[stage], maximum[stage]), now
    elseif queued == nil then return finish('unavailable')
    else nextPush = now + 20 end
  end
end

if filename and type(crossfireTelemetryPop) == 'function' and type(crossfireTelemetryPush) == 'function' then
  owned = receiver.claimProbe(probe, start, deadline)
end
return probe

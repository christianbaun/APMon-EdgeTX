-- SPDX-License-Identifier: Apache-2.0
-- Project version: 1.5.1
-- Updated: 2026-11-30
-- Authors: Christian Baun
-- Development assistance: OpenAI Codex (code and tests)
-- Explicit, one-shot Betaflight bench query. Nothing leaves this view or is saved.
local receiver, profile = ...
local transport = assert(loadScript('/SCRIPTS/APMON/msp_read.lua'))()
local commands = {2, 1, 3, 101}
-- Verified against the release tags' msp/msp.c and fc/runtime_config.{h,c}.
-- CalVer sends year minus 2000, then month, patch and a Pascal version string.
-- Status lengths include the fixed fields and trailer but not extra mode bytes.
local layouts = {
  [46]={major=4, minor=5, first=0, last=5, length=24, tail={'ARMSWITCH'}},
  [47]={major=25, minor=12, first=1, last=5, calendar=true, length=25,
    tail={'FLIP_SWITCH', 'ALT_HOLD_SW', 'POS_HOLD_SW', 'ARM_SWITCH'}},
  [48]={major=26, minor=6, first=1, last=2, calendar=true, length=27,
    tail={'FLIP_SWITCH', 'ALT_HOLD_SW', 'POS_HOLD_SW', 'AUTOPILOT_SW', 'ARM_SWITCH'}},
}
-- Bits 0–24 have the same CLI names in all audited releases.
local flags = {'NOGYRO', 'FAILSAFE', 'RXLOSS', 'NOT_DISARMED', 'BOXFAILSAFE',
  'RUNAWAY', 'CRASH', 'THROTTLE', 'ANGLE', 'BOOTGRACE', 'NOPREARM', 'LOAD',
  'CALIB', 'CLI', 'CMS', 'BST', 'MSP', 'PARALYZE', 'GPS', 'RESCUE_SW',
  'DSHOT_TELEM', 'REBOOT_REQD', 'DSHOT_BBANG', 'NO_ACC_CAL', 'MOTOR_PROTO'}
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
  ARM_SWITCH='Arm-Schalterstellung', FLIP_SWITCH='Flip-Schalter aktiv',
  ALT_HOLD_SW='Höhenhalten aktiv', POS_HOLD_SW='Position halten aktiv',
  AUTOPILOT_SW='Autopilot-Schalter aktiv',
}
local labels = {unavailable='Abfrage nicht verfügbar', unsupported='Firmware nicht unterstützt',
  timeout='Keine MSP-Antwort', invalid='Ungültige MSP-Antwort', cancelled='Abgebrochen'}
local start, filename = getTime(), profile.modelFilename()
local deadline = start + 600 -- 10 ms ticks, including all transactions.
local probe, owned = {}
local stage, listening, read, sent, nextPush = 1, false, nil, nil, start
local done, partial, layout

local function finish(state, reasons, now, found)
  if not done then
    receiver.releaseProbe(probe)
    done = {state=state, title=labels[state], reasons=reasons, time=now, found=found}
  end
  return done
end

local function decodeStatus(payload, now)
  -- The low nibble at byte 16 is the number of additional mode bytes.
  -- No high bits are defined in the audited layouts.
  local extra = string.byte(payload, 16)
  local countAt = 17 + extra
  if extra > 15 or #payload ~= layout.length + extra or string.byte(payload, countAt) ~= #flags + #layout.tail then
    return finish('invalid')
  end
  local reasons = {}
  for bit = 0, 31 do
    local byte = string.byte(payload, countAt + 1 + math.floor(bit / 8))
    if math.floor(byte / 2 ^ (bit % 8)) % 2 == 1 then
      local name = flags[bit + 1] or layout.tail[bit + 1 - #flags]
      reasons[#reasons + 1] = {name=name, bit=bit, detail=descriptions[name]}
    end
  end
  return finish('valid', reasons, now)
end

local function checkVersion(payload)
  local major, minor, patch = string.byte(payload, 1, 3)
  local numeric = (layout.calendar and major + 2000 or major) .. '.' .. minor .. '.' .. patch
  local version = numeric
  if layout.calendar then
    version = string.sub(payload, 5)
    if string.byte(payload, 4) ~= #version then return finish('invalid') end
    if version ~= numeric then
      local suffix = string.sub(version, #numeric + 1)
      if string.sub(version, 1, #numeric) ~= numeric or not string.match(suffix, '^%-[%w_.%-]+$') then
        return finish('invalid')
      end
    end
  end
  if major ~= layout.major or minor ~= layout.minor or patch < layout.first or patch > layout.last
      or version ~= numeric then
    return finish('unsupported', nil, nil, 'Betaflight ' .. version)
  end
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
        if stage == 1 and payload ~= 'BTFL' then
          if not string.match(payload, '^[A-Z0-9]+$') then return finish('invalid') end
          return finish('unsupported', nil, nil, 'MSP: ' .. payload)
        end
        if stage == 2 then
          local protocol, major, minor = string.byte(payload, 1, 3)
          layout = protocol == 0 and major == 1 and layouts[minor]
          if not layout then
            local found = protocol ~= 0 and 'MSP-Prot.: ' .. protocol or 'MSP API: ' .. major .. '.' .. minor
            return finish('unsupported', nil, nil, found)
          end
        end
        if stage == 3 then
          local failure = checkVersion(payload)
          if failure then return failure end
        end
        if stage == 4 then return decodeStatus(payload, now) end
        stage, listening, read, sent, nextPush, partial = stage + 1, false, nil, nil, now, nil
      end
    end
  end
  if listening and not read and now >= nextPush then
    local command = commands[stage]
    local queued = transport.push(command, stage - 1)
    if queued then
      local lo, hi = 3, 3
      if stage == 1 then lo, hi = 4, 4
      elseif stage == 3 and layout.calendar then lo, hi = 5, 48
      elseif stage == 4 then lo, hi = layout.length, layout.length + 15 end
      read, sent = transport.reader(command, lo, hi), now
    elseif queued == nil then return finish('unavailable')
    else nextPush = now + 20 end
  end
end

if filename and type(crossfireTelemetryPop) == 'function' and type(crossfireTelemetryPush) == 'function' then
  owned = receiver.claimProbe(probe, start, deadline)
end
return probe

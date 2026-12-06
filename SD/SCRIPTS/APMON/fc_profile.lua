-- SPDX-License-Identifier: Apache-2.0
-- Local APMon preference, keyed by the EdgeTX model file, not its display name.
-- Project version: 1.6.0
local current, checked = 'ArduPilot', nil
local battery, batteryModel, batteryChecked
local detection, detectionModel
local function modelFilename()
  if not model or type(model.getInfo) ~= 'function' then return end
  local info = model.getInfo()
  local name = type(info) == 'table' and info.filename
  if type(name) ~= 'string' or #name == 0 or #name > 64 then return end
  return name
end
local function path(prefix, name)
  if not name then return end
  name = string.gsub(name, '[^%w_.-]', function(c) return string.format('~%02x', string.byte(c)) end)
  return '/SCRIPTS/APMON/' .. prefix .. '-' .. name .. '.cfg'
end
local function read(filePath)
  if not filePath or not io or not io.open then return end
  local file = io.open(filePath, 'r')
  if not file then return end
  local ok, value = pcall(io.read, file, 24)
  io.close(file)
  if ok then return value end
end
local function get(now)
  -- Share changes between Tools and already loaded COLOR widgets without
  -- reading the SD card on every telemetry sample.
  local refresh = not checked or now < checked or now - checked >= 200
  local filename
  if refresh or detection then filename = modelFilename() end
  if detection and (filename ~= detectionModel or checked and now < checked) then
    detection, detectionModel = nil, nil
  end
  if refresh then
    checked = now
    current = read(path('fc', filename)) == 'bf\n' and 'Betaflight' or 'ArduPilot'
  end
  return current
end
local function rememberDetection(filename, result)
  if not filename or filename ~= modelFilename() then return end
  detectionModel = filename
  -- Deliberately keep only status metadata, never FC text or raw frames.
  detection = {state=result.state, name=result.name, id=result.id, method=result.method,
    apStatusOnly=result.state == 'unknown' and result.apStatusOnly == true}
end
local function getDetection()
  if detection and modelFilename() ~= detectionModel then detection, detectionModel = nil, nil end
  return detection
end
local function write(filePath, value)
  if not filePath or not io or not io.open then return false end
  if read(filePath) ~= value then
    local file = io.open(filePath, 'w')
    if not file then return false end
    local ok, result = pcall(io.write, file, value)
    local closed, closing, reason = pcall(io.close, file)
    if not ok or not result or not closed or closing == false or reason or read(filePath) ~= value then
      return false
    end
  end
  return true
end
local function set(name, now)
  if name ~= 'ArduPilot' and name ~= 'Betaflight' then return false end
  if not write(path('fc', modelFilename()), name == 'Betaflight' and 'bf\n' or 'ap\n') then return false end
  current, checked = name, now
  return true
end
local function getBattery(filename, now)
  if not batteryChecked or filename ~= batteryModel or now < batteryChecked or now - batteryChecked >= 200 then
    local value = read(path('battery', filename))
    battery, batteryModel, batteryChecked = nil, filename, now
    if value then
      -- Keep voltage and cell count from builds that also saved a battery type.
      local base = string.match(value, '^([^\n]+) lipo\n$')
        or string.match(value, '^([^\n]+) liion\n$')
        or string.match(value, '^([^\n]+)\n$')
      if base == 'cell' or base == 'unknown' then
        battery = {voltage=base}
      elseif base then
        local count = tonumber(string.match(base, '^pack (%d%d?)$'))
        if count and count <= 32 then battery = {voltage='pack', cells=count} end
      end
    end
  end
  return battery
end
local function setBattery(filename, voltage, cells, now)
  if not filename or filename ~= modelFilename() then return false end
  local value
  if voltage == 'pack' then
    if type(cells) ~= 'number' or not (cells >= 0 and cells <= 32 and cells % 1 == 0) then return false end
    value = string.format('pack %d\n', cells)
  elseif voltage == 'cell' or voltage == 'unknown' then
    value = voltage .. '\n'
  else return false end
  if not write(path('battery', filename), value) then return false end
  battery, batteryModel, batteryChecked = {voltage=voltage, cells=voltage == 'pack' and cells or nil}, filename, now
  return true
end
return { get = get, set = set, modelFilename = modelFilename, getBattery = getBattery, setBattery = setBattery,
  rememberDetection = rememberDetection, getDetection = getDetection }

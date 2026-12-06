-- SPDX-License-Identifier: Apache-2.0
-- Scripted APMon replay using the real Lua entry points and a host EdgeTX API subset.
local profile, lang = assert(os.getenv('APMON_PROFILE')), assert(os.getenv('APMON_LANG'))
local display, w, h = string.match(profile, '^(%a+)%-(%d+)x(%d+)$')
local color, de = display == 'color', lang == 'de'
LCD_W, LCD_H = tonumber(w), tonumber(h)
local clock, data, fifo, used, ops, draws = 100, {}, {}, 0, {}, {}
local sd, reportPath = {}, '/APMon-report.txt'
local hostIO = io
debug.setmetatable('', nil)
local function localize(en, german) return de and german or en end
local function op(...)
  local args = {...}
  for i, v in ipairs(args) do args[i] = string.gsub(tostring(v), '[\t\r\n]', ' ') end
  ops[#ops + 1] = table.concat(args, '\t')
end
local function measure(text, flags)
  local font = flags & 0xF00
  local _, n = string.gsub(text, '[^\128-\191]', '')
  if color then
    if font == 0x100 then return n * 6, 12 end
    if LCD_W >= 800 then
      if font == 0x400 then return n * 23, 48 end
      if font == 0x300 then return n * 16, 36 end
      return n * 10, 24
    end
    if font == 0x400 then return n * 17, 32 end
    if font == 0x300 then return n * 11, 22 end
    return n * 8, 16
  end
  if font == 0x200 then
    local _, wide = string.gsub(text, '[#$+MWmw]', '')
    local _, spaces = string.gsub(text, ' ', '')
    local _, narrow = string.gsub(text, "[.!':|]", '')
    return n * 5 + wide - spaces * 2 - narrow * 3, 7
  end
  if font == 0x300 then return n * 9, 12 end
  if font == 0x400 then return n * 11, 16 end
  return n * 6, 8
end

SMLSIZE, MIDSIZE, DBLSIZE, TINSIZE = 0x200, 0x300, 0x400, 0x100
INVERS, RIGHT, FORCE, ERASE, CUSTOM_COLOR = 2, 4, 2, 4, 0x10000
VALUE, BOOL, CHOICE = 0, 2, 3
EVT_VIRTUAL_NEXT, EVT_VIRTUAL_PREV, EVT_VIRTUAL_ENTER, EVT_VIRTUAL_EXIT = 10, 11, 12, 13
EVT_TOUCH_TAP = 16
local ink = 0xFFFFFF
lcd = {
  clear = function() end,
  RGB = function(r, g, b) return r * 65536 + g * 256 + b end,
  setColor = function(_, v) ink = v end,
  sizeText = color and function(value, flags) return measure(value, flags or 0) end or nil,
  drawText = function(x, y, value, flags)
    flags = flags or 0
    local width, height = measure(value, flags)
    if not color and flags & RIGHT ~= 0 then x = x - width end
    assert(x >= 0 and y >= 0 and x + width <= LCD_W and y + height <= LCD_H,
      'text outside display: ' .. value)
    draws[value] = {x=x, y=y, flags=flags, h=height, color=ink}
    op('text', x, y, width, height, color and ink or flags & INVERS ~= 0 and 0 or 0xFFFFFF,
      not color and flags & INVERS ~= 0 and 1 or 0, value)
  end,
  drawFilledRectangle = function(x, y, width, height, flags)
    assert(x >= 0 and y >= 0 and x + width <= LCD_W and y + height <= LCD_H, 'rectangle outside display')
    op('rect', x, y, width, height, color and ink or flags == ERASE and 0 or 0xFFFFFF)
  end,
  drawLine = function(x1, y1, x2, y2, _, flags)
    assert(x1 >= 0 and x1 < LCD_W and x2 >= 0 and x2 < LCD_W
      and y1 >= 0 and y1 < LCD_H and y2 >= 0 and y2 < LCD_H, 'line outside display')
    op('line', x1, y1, x2, y2, color and ink or flags == ERASE and 0 or 0xFFFFFF)
  end,
  drawBitmap = function(_, x, y) op('logo', x, y) end,
}
Bitmap = {open = function(path) return assert(path == '/WIDGETS/APMon/logo.png') end}
getTime = function() return clock end
getDateTime = function() return {year=2026,mon=11,day=23,hour=12,min=34,sec=56} end
getVersion = function() return '2.12.5', 'host-simulator' end
getGeneralSettings = function() return {language='DE'} end
getFieldInfo = function(name) if data[name] then return {id=name} end end
getSourceValue = function(name)
  local sensor = data[name]
  return sensor[1], sensor.current ~= false, sensor.fresh ~= false
end
crossfireTelemetryPop = function()
  used = used + 1
  local p = fifo[used]
  if p and p.command then return p.command, p.payload end
  if p then return 0x80, p end
end
crossfireTelemetryPush = function() error('APMon must not transmit') end
sportTelemetryPush = crossfireTelemetryPush
local function noModelAccess() error('APMon must not mutate or access other model settings') end
model = setmetatable({getInfo=function() return {filename='model01.yml'} end},
  {__index=noModelAccess, __newindex=noModelAccess})
local batterySettings = {}
loadScript = function(path)
  local loader = assert(loadfile('SD' .. path))
  if path == '/SCRIPTS/APMON/config.lua' then
    return function()
      local cfg = loader()
      cfg.betaflightBattery = batterySettings
      return cfg
    end
  end
  return loader
end
local profilePath = '/SCRIPTS/APMON/fc-model01.yml.cfg'
local batteryPath = '/SCRIPTS/APMON/battery-model01.yml.cfg'
io = {
  open = function(path, mode)
    if path == '/SCRIPTS/APMON/VERSION' and mode == 'r' then return assert(hostIO.open('VERSION', 'r')) end
    if path == '/SCRIPTS/APMON/mono.cfg' and mode == 'r' then return {content=lang .. '\n1'} end
    if path == profilePath or path == batteryPath then
      if mode == 'r' then return sd[path] and {content=sd[path]} end
      return {content='', key=path}
    end
    assert(path == reportPath and mode == 'w', 'unexpected SD write: ' .. path)
    return {content=''}
  end,
  read = function(f, n) return type(f) == 'table' and f.content or f:read(n) end,
  write = function(f, text) f.content = f.content .. text; return f end,
  close = function(f)
    if type(f) ~= 'table' then return f:close() end
    if f.key then sd[f.key] = f.content end
    if string.match(f.content, '^APMon ') then sd[reportPath] = f.content end
  end,
}
fstat = function(path) if sd[path] then return {size=#sd[path]} end end

local app = assert(loadScript(color and '/WIDGETS/APMon/main.lua' or '/SCRIPTS/TELEMETRY/APMon.lua'))()
local widget = color and app.create({x=0,y=0,w=LCD_W,h=LCD_H}, {Language=de and 2 or 1, Clock=1})
local enter, exit, nextEvent, prev = EVT_VIRTUAL_ENTER, EVT_VIRTUAL_EXIT, EVT_VIRTUAL_NEXT, EVT_VIRTUAL_PREV
local touch, input, count = nil, '', 0
local function render(event, point)
  ops, draws, touch = {}, {}, nil
  local names = {[0]='', [enter]='ENTER', [exit]='RTN', [nextEvent]='NEXT', [prev]='PREV',
    [EVT_TOUCH_TAP]=localize('Touch', 'Touch')}
  input = names[event]
  if color then app.refresh(widget, event, point) else assert(app.run(event) == 0) end
end
local function has(en, german)
  return draws[localize(en, german)] or draws['> ' .. localize(en, german)]
end
local function expect(en, german)
  assert(has(en, german or en), 'expected ' .. localize(en, german or en) .. ' on screen')
end
local function frame(en, german, ms)
  count = count + 1
  for _, row in ipairs(ops) do hostIO.write(row, '\n') end
  hostIO.write('frame\t', ms or 1250, '\t', input, '\t', localize(en, german), '\n')
  if touch then hostIO.write('touch\t', touch.x, '\t', touch.y, '\n') end
end
local function tap(en, german)
  local p = assert(has(en, german), 'missing button ' .. en)
  touch, input = p, 'Touch'
  frame('Tap ' .. en, german .. ' antippen', 800)
  render(EVT_TOUCH_TAP, p)
end
local function packet(id, value)
  return {0xF0, id % 256, math.floor(id / 256), value % 256,
    math.floor(value / 256) % 256, 0, 0}
end
local function message(text, severity)
  local p = {0xF1, severity}
  for i = 1, #text do p[#p + 1] = string.byte(text, i) end
  return p
end
local function tick(delta, ...)
  clock, fifo, used = clock + delta, {...}, 0
  render(0)
end
local function openMenu()
  render(enter)
  expect('APMon')
  if color then expect('EdgeTX telemetry: ArduPilot & Betaflight', 'EdgeTX-Telemetrie: ArduPilot & Betaflight') end
end
local function choose(n, en, german)
  if color and has(en, german) then tap(en, german)
  else
    for _ = 2, n do render(nextEvent) end
    expect(en, german)
    frame('Select ' .. en, german .. ' auswählen', 1000)
    render(enter)
  end
end

data = {RxBt={16.1}, Curr={1}, ['Bat%']={94}, Capa={100}, Alt={24.6}, GAlt={25},
  GSpd={29}, VSpd={2.2}, Sats={12}, Hdg={274}, FM={'LOIT'}, RQly={96},
  GPS={{lat=0.123456,lon=-0.654321}}, Yaw={-0.4}, Roll={math.pi / 6}, Ptch={math.pi / 18}}
tick(20, packet(0x5001,0), packet(0x5002,48), message('Using EKF Source Set 2',6))
expect(color and 'APMon' or 'APMon Overview', color and 'APMon' or 'APMon Übersicht')
frame('Overview and live telemetry', 'Übersicht und Live-Telemetrie')
if not color then
  render(nextEvent)
  expect('APMon Flight','APMon Flugwerte')
  frame('Second telemetry page', 'Zweite Telemetrieseite')
else
  expect('Wheel: HUD','Rad: HUD')
  expect('1/2')
end
render(nextEvent)
expect('HUD')
expect(color and '2/2' or '3/3')
expect('12:34')
expect(color and '16.10 V' or '16.10V')
expect(color and '1.00 A' or '1.00A')
expect('96 %')
expect('2/0s')
if color then expect('3D'); expect('12') else expect('3D/12') end
expect(color and 'Roll: 30.0°' or '30°')
expect(color and 'Pitch: 10.0°' or '10°')
if not color then
  expect('Bat')
  expect('GPS:')
  assert(draws.Bat.x == 2 and draws['16.10V'].y == 40 and draws['1.00A'].y == 40 and draws['96 %'].y == 40)
  assert(draws['3D/12'].y == 49 and draws['2/0s'].y == 49)
else
  local voltage = draws['16.10 V']
  local font = voltage.flags & 0xF00
  if LCD_W >= 480 then assert(font == MIDSIZE or font == DBLSIZE, 'HUD readings should have a larger font') end
  for _, value in ipairs({'1.00 A', '96 %', '3D', '12', '2/0s'}) do
    assert(draws[value].flags & 0xF00 == font, 'HUD readings should use a consistent font')
  end
  assert(voltage.y + voltage.h <= assert(has('Curr.', 'Strom')).y, 'HUD value overlaps next caption')
end
frame('HUD with fresh roll and pitch', 'HUD mit frischen Roll- und Nickdaten')
data.Ptch.fresh = false
tick(20, packet(0x5001,0))
expect(color and 'Pitch: 10.0°' or '10°')
assert(not has('No attitude data','Lagedaten fehlen'))
data.Roll.fresh, data.Ptch.fresh = false, true
tick(20, packet(0x5001,0))
expect(color and 'Roll: 30.0°' or '30°')
assert(not has('No attitude data','Lagedaten fehlen'))
frame('Alternating updates keep the horizon visible', 'Versetzte Updates lassen den Horizont sichtbar')
local function plot()
  local segments = {}
  for _, value in ipairs(ops) do
    if string.sub(value, 1, 5) == 'line\t' then segments[#segments + 1] = value end
  end
  return table.concat(segments, '\n')
end
local previousPlot = plot()
data.Ptch.fresh, data.Roll.fresh, data.Roll[1], data.RxBt[1] = false, true, 0, 15.9
tick(110, packet(0x5001,0))
expect('HOLD')
expect(color and 'Roll: 30.0°' or '30°')
expect(color and 'Pitch: 10.0°' or '10°')
expect(color and '15.90 V' or '15.90V')
assert(plot() == previousPlot, 'the drawn attitude changed during HOLD')
assert(not has('No attitude data','Lagedaten fehlen'))
frame('HOLD keeps the last horizon during a dropout', 'HOLD hält den letzten Horizont bei einem Ausfall fest')
data.Roll.fresh, data.Ptch.fresh = true, true
data.RxBt[1] = 16.1
tick(20, packet(0x5001,0))
expect(color and 'Pitch: 10.0°' or '10°')
assert(not has('HOLD') and plot() ~= previousPlot)
render(enter)
expect('APMon')
render(exit)
expect('HUD') -- menu round trip retains the page
render(prev)
if not color then expect('APMon Flight','APMon Flugwerte'); render(prev) end
expect(color and 'APMon' or 'APMon Overview', color and 'APMon' or 'APMon Übersicht')
if color then expect('1/2') end
tick(100, packet(0x5001,256))
expect('ARMED')
if color then expect('Motors', 'Motoren') end
frame('Confirmed arming', 'Bestätigtes Armen')
data.Curr.current, data.RQly[1], data.Capa[1] = false, 82, 110
tick(100, packet(0x5001,256), message('Battery warning',4))
data.Curr.current, data.Curr[1], data.Capa[1], data.RQly[1] = true, 12, 117, 95
tick(100, packet(0x5001,256))
tick(100, packet(0x5001,0), packet(0x5002,48))
expect('DISARMED')
frame('Confirmed disarm', 'Bestätigtes Entarmen')

if color then
  tap('Last FC warning', 'Letzte FC-Warnung')
  expect('Battery warning')
  frame('Read the last FC warning directly', 'Letzte FC-Warnung direkt lesen')
  render(exit)
  expect('APMon')
end

openMenu()
frame('Open the project menu', 'Projektmenü öffnen')
choose(2, 'FC messages', 'FC-Meldungen')
expect('Filter: All', 'Filter: Alle')
frame('FC messages and armed markers', 'FC-Meldungen und Armed-Markierungen')
if color then tap('Filter: All','Filter: Alle')
else
  render(prev)
  frame('Move to the filter', 'Zum Filter wechseln', 1000)
  render(enter)
end
expect(color and 'Filter: Warnings & errors' or 'Filter: Warnings',
  color and 'Filter: Warnungen & Fehler' or 'Filter: Warnungen')
frame('Show warnings and errors', 'Warnungen und Fehler filtern')
render(exit); render(exit)

openMenu()
choose(6, 'GPS details', 'GPS-Details')
expect('Live')
expect('0.123456')
frame('GPS details with a confirmed fix', 'GPS-Details mit bestätigtem Fix')
data.GPS.fresh = false
tick(250)
expect(color and 'Not live  |  2s ago' or 'Not live',
  color and 'Nicht live  |  vor 2s' or 'Nicht live')
expect('0.123456')
frame('Position retained after a gap', 'Letzte Position nach einer Datenlücke')
render(exit); render(exit)

openMenu()
choose(5, 'Last armed period', 'Letzte Armed-Phase')
expect('82 %')
expect('Min. RC LQ', 'RC-LQ min.')
frame('Armed summary with minimum RC link quality', 'Armed-Bilanz mit niedrigster RC-Linkqualität')
if color then tap('Details','Details') else render(enter) end
expect('Current missing', 'Stromsensor fehlt')
expect('1x')
frame('Separate sensor gaps in the details', 'Sensordatenlücken getrennt in den Details')
render(exit); render(exit); render(exit)

openMenu()
choose(4, 'Telemetry diagnostics', 'Telemetrie-Diagnose')
expect('Telemetry diagnostics', 'Telemetrie-Diagnose')
frame('Check the telemetry sources', 'Telemetriequellen prüfen')
if color then tap('Setup check','Einrichtungscheck') else render(prev); render(enter) end
expect('Setup check', 'Einrichtungscheck')
expect('1/9')
expect('Next step', 'Nächster Schritt')
expect('Profile: ArduPilot', 'Profil: ArduPilot')
frame('Start with a next step for the active profile', 'Einstieg mit nächstem Schritt für das aktive Profil')
for _ = 1, 3 do
  if color then tap('Next','Weitere') else render(nextEvent) end
end
expect('GPS coordinates', 'GPS-Koordinaten')
expect('Valid', 'Gültig')
frame('GPS coordinates are available', 'GPS-Koordinaten sind verfügbar')
tick(100, packet(0x5001,0))
if color then tap('Next','Weitere') else render(nextEvent) end
expect('GPS fix type', 'GPS-Fixtyp')
expect('Stale', 'Veraltet')
expect('Check ELRS MAVLink', 'ELRS MAVLink prüfen')
frame('The FC fix type is checked separately', 'Der FC-Fixtyp wird getrennt geprüft')
data.Curr = {-1}
tick(20)
if color then tap('Next','Weitere'); tap('Next','Weitere')
else render(nextEvent); render(nextEvent) end
expect('Current sensor', 'Stromsensor')
expect('Invalid', 'Ungültig')
expect('Configured: Curr', 'Konfiguriert: Curr')
expect('Detected: Curr', 'Erkannt: Curr')
expect('Check source and unit', 'Quelle/Einheit prüfen')
frame('Invalid readings have a setup hint', 'Ungültige Werte mit Einrichtungshinweis')
if color then tap('Next','Weitere'); tap('Next','Weitere')
else render(nextEvent); render(nextEvent) end
expect('Relative altitude', 'Relative Höhe')
expect('Not mapped', 'Nicht zugeordnet')
expect('Map relative altitude', 'Höhe zuordnen')
frame('Relative altitude needs an explicit mapping', 'Relative Höhe braucht eine ausdrückliche Zuordnung')
data.Curr = nil
render(exit)
if color then tap('Save report','Bericht speichern')
else
  render(prev)
  frame('Select Save report', 'Bericht speichern auswählen', 1000)
  render(enter)
end
expect('Diagnostic report','Diagnosebericht')
assert(sd[reportPath] == nil, 'report written before confirmation')
frame('Confirm a local report without FC text', 'Lokalen Bericht ohne FC-Klartext bestätigen')
render(enter)
expect('Report saved','Bericht gespeichert')
expect(reportPath)
assert(string.find(sd[reportPath], 'S4 | ', 1, true))
assert(string.find(sd[reportPath], localize('Last firmware detection: No result this session',
  'Letzte Firmware-Erkennung: Kein Ergebnis dieser Sitzung'), 1, true))
assert(string.find(sd[reportPath], localize('Radio time:', 'Senderzeit:') .. ' 2026-11-23 12:34:56', 1, true))
for _, secret in ipairs({'0.123456','-0.654321','Battery warning'}) do
  assert(not string.find(sd[reportPath], secret, 1, true), 'sensitive data in default report')
end
frame('Report saved to the simulated SD card', 'Bericht auf der simulierten SD-Karte gespeichert', 2400)

render(exit); render(exit); render(exit)
openMenu()
choose(7, 'Flight Controller', 'Flugcontroller')
expect('ArduPilot *')
expect('Betaflight')
frame('Choose the flight controller profile', 'Flugcontroller-Profil auswählen')
render(nextEvent)
render(enter)
assert(sd[profilePath] == 'bf\n')
render(exit)
data.FM = {'STAB*'}
local savedUsed = used
clock = clock + 20
render(0)
assert(used == savedUsed, 'Betaflight must not read the ArduPilot queue')
expect('ANGLE')
assert(not has('ARMED') and not has('DISARMED'))
assert(not has('Motors', 'Motoren'))
assert(not has('EKF') and not has('Last EKF set', 'EKF zuletzt'))
frame('Betaflight mode from standard CRSF telemetry', 'Betaflight-Modus aus normaler CRSF-Telemetrie')
expect('Batt?', 'Akku?')
assert(not has('Arm blocked', 'Arm gesperrt') and not has('Cell avg', 'Zell-MW'))
data.FM, data.RxBt = {'ANGL!'}, {15.2}
batterySettings['model01.yml'] = {voltage='pack', cells=4}
tick(20)
expect('ANGLE')
expect('Arm blocked', 'Arm gesperrt')
expect('Battery', 'Akku')
expect('Cell avg', 'Zell-MW')
expect(color and '3.80 V' or '3.80V')
frame('FC hint and reported pack voltage', 'FC-Hinweis und gemeldete Packspannung')
data.FM, data.RxBt = {'HOR?'}, {3.8}
batterySettings['model01.yml'] = {voltage='cell', cells=4}
tick(20)
expect('HORIZON')
expect('No Rescue', 'Kein Rescue')
expect('Cell avg', 'Zell-MW')
expect(color and '3.80 V' or '3.80')
assert(not has('Battery', 'Akku') and not has('Arm blocked', 'Arm gesperrt'))
frame('Direct mean cell voltage is not divided again', 'Gemeldetes Zellmittel wird nicht erneut geteilt')
data.Alt, data.GAlt, data.GSpd = nil, {25.7}, {0}
tick(20)
if not color then render(nextEvent) end
expect(color and 'GPS altitude' or 'GAlt', color and 'GPS-Höhe' or 'GAlt')
assert(not has('25.7') and not has('25.7 m'))
expect(color and 'GPS horiz. speed' or 'GPS km/h', color and 'H-Tempo GPS' or 'GPS km/h')
assert(not has('0.0km/h') and not has('0.0 km/h'))
frame('No GPS altitude or speed without a verified fix', 'Keine GPS-Höhe oder GPS-Geschwindigkeit ohne bestätigten Fix')
render(nextEvent)
expect('HUD')
assert(not has('EKF'))
render(prev)
if not color then render(prev) end
openMenu()
choose(4, 'Telemetry diagnostics', 'Telemetrie-Diagnose')
assert(not has('Unavailable', 'Nicht verfügbar'))
if color then
  expect('Only with ArduPilot', 'Nur mit ArduPilot')
  local warning = lcd.RGB(255, 192, 70)
  local optional = assert(has('Optional: Alt (Not found)', 'Optional: Alt (Nicht gefunden)'))
  assert(optional.color ~= warning)
  local roll = data.Roll
  data.Roll = nil
  tick(20)
  assert(assert(has('Roll: Not found', 'Roll: Nicht gefunden')).color == warning)
  assert(not has('Optional: Alt (Not found)', 'Optional: Alt (Nicht gefunden)'))
  data.Roll = roll
  tick(20)
else
  expect('FC status/text: AP only', 'FC-Status/Text: Nur AP')
  assert(not has('FC status', 'FC-Status') and not has('FC text', 'FC-Text'))
  frame('One full-width note for ArduPilot-only data', 'Ein Hinweis in voller Breite für ArduPilot-Daten')
end
do
  local oldGPS = data.GPS
  data.GPS = {{lat=0, lon=0}}
  tick(20)
  if color then tap('Sensors', 'Sensoren')
  else render(enter); for _ = 1, 3 do render(nextEvent) end end
  expect('Fix unverified', 'Fix unbestätigt')
  if color then
    expect('0.000000, 0.000000')
    assert(has('Fix unverified', 'Fix unbestätigt').y == has('0.000000, 0.000000').y)
  else
    expect('Lat 0.000000')
    expect('Lon 0.000000')
  end
  data.GPS = oldGPS
  tick(20)
  render(exit)
end
if color then tap('Setup check','Einrichtungscheck') else render(prev); render(prev); render(enter) end
expect('Basic readings available', 'Basiswerte vorhanden')
expect('Check fix for live GPS', 'Fix für Live-GPS prüfen')
frame('Basic readings are available before GPS is confirmed', 'Basiswerte liegen auch ohne bestätigten GPS-Fix vor')
for _ = 1, 5 do render(nextEvent) end
expect('Mean cell voltage', 'Zellmittelspannung')
expect('Source: RxBt', 'Quelle: RxBt')
batterySettings['model01.yml'] = nil
tick(20)
expect('Battery voltage', 'Akkuspannung')
expect('Menu > Battery: check type', 'Menü > Akku: Art prüfen')
frame('Check what the battery source reports', 'Prüfen, welche Spannung die Quelle meldet')
for _ = 1, 5 do render(prev) end
data = {RQly={96}}
tick(20)
expect('No FC sensor readings', 'FC-Sensorwerte fehlen')
expect('Check EdgeTX sensor list', 'EdgeTX-Sensorliste prüfen')
frame('Only link readings: check EdgeTX sensors first', 'Nur Funkwerte: zuerst die EdgeTX-Sensorliste prüfen')
render(nextEvent); render(nextEvent)
expect('Unavailable', 'Nicht verfügbar')
expect('Only with ArduPilot', 'Nur mit ArduPilot')
frame('ArduPilot-specific status is unavailable', 'ArduPilot-spezifischer Status ist nicht verfügbar')
render(exit)
local noFC = assert(has('No FC sensor readings', 'FC-Sensorwerte fehlen'))
if color then
  assert(noFC.color == lcd.RGB(255, 192, 70))
  assert(not has('Optional: Alt (Not found)', 'Optional: Alt (Nicht gefunden)'))
end
render(exit); render(exit)
data.RxBt = {15.2}
tick(20)
openMenu()
choose(8, 'Battery', 'Akku')
local enType, deType = color and 'Voltage type: ' or 'FC: ', color and 'Spannungsart: ' or 'FC: '
local enPack, dePack = color and 'Pack voltage from FC' or 'Pack voltage', color and 'Packspannung vom FC' or 'Packspannung'
expect(enType .. 'Unknown', deType .. 'Unbekannt')
expect(color and 'Betaflight CLI: get report_cell_voltage' or 'get report_cell_voltage')
render(nextEvent)
if color then assert(draws['> ' .. localize('Save', 'Speichern')])
else assert(draws['>'].y == draws[localize('Save', 'Speichern')].y) end
render(prev)
expect('Reported: RxBt', 'Gemeldet: RxBt')
expect('15.20 V')
local previewEN = color and 'Cell avg (preview): 3.80 V' or 'Cell avg (preview)'
local previewDE = color and 'Zell-MW (Vorschau): 3.80 V' or 'Zell-MW (Vorschau)'
assert(not has(previewEN, previewDE))
assert(not has('Battery type: Unknown', 'Akkutyp: Unbekannt'))
render(enter)
expect(enType .. enPack, deType .. dePack)
render(nextEvent); render(enter)
assert(sd[batteryPath] == nil)
if color then
  tap('+', '+')
  tap('+', '+')
  tap('-', '-')
else
  render(nextEvent)
end
render(nextEvent); render(nextEvent); render(nextEvent); render(enter)
expect('Cell count: 4S', 'Zellenzahl: 4S')
expect(previewEN, previewDE)
if not color then expect('3.80 V') end
frame('Choose the Betaflight battery settings', 'Betaflight-Akkueinstellungen wählen')
assert(sd[batteryPath] == nil)
render(nextEvent); render(enter)
assert(sd[batteryPath] == 'pack 4\n')
render(enter)
expect(enType .. enPack, deType .. dePack)
expect('Cell count: 4S', 'Zellenzahl: 4S')
render(enter)
expect(enType .. (color and 'Cell average from FC' or 'Cell average'),
  deType .. (color and 'Zellmittel vom FC' or 'Zellmittel'))
local warningEN = color and 'Check RxBt - too high for a cell average' or 'Check RxBt: too high'
local warningDE = color and 'RxBt prüfen - Wert passt nicht zum Zellmittel' or 'RxBt prüfen: zu hoch'
expect(warningEN, warningDE)
assert(not has('No calculation needed', 'Keine Berechnung nötig'))
assert(not has('Cell count: --', 'Zellenzahl: --'))
expect('15.20 V')
assert(not has(previewEN, previewDE))
frame('A pack-sized voltage does not fit a cell average', 'Eine Packspannung passt nicht zum Zellmittel')
data.RxBt = {3.8}
tick(20)
expect('3.80 V')
expect('No calculation needed', 'Keine Berechnung nötig')
assert(not has(warningEN, warningDE))
render(exit)
assert(sd[batteryPath] == 'pack 4\n', 'cancel changed the stored battery')
render(exit)
data.RxBt = {15.2}
tick(20)
expect('Battery', 'Akku')
expect('Cell avg', 'Zell-MW')
expect(color and '3.80 V' or '3.80V')
render(nextEvent)
if not color then render(nextEvent) end
expect('HUD')
expect('Cell avg', 'Zell-MW')
expect(color and '3.80 V' or '3.80V')
local cellLabel, linkLabel = has('Cell avg', 'Zell-MW'), assert(has('LQ'))
assert(cellLabel.x < LCD_W / 2 and linkLabel.x >= LCD_W / 2,
  'Betaflight HUD must keep cell average on the left and link quality on the right')
frame('Mean cell voltage in the HUD', 'Zellmittel im HUD')
local queries = 0
crossfireTelemetryPush = function(command, payload)
  assert(command == 0x7A and payload[1] == 0xC8 and payload[2] == 0xEA
    and (payload[3] == 0x30 or payload[3] == 0x31) and payload[4] == 0
    and payload[5] == 2 and payload[6] == 2 and #payload == 6, 'only MSP_FC_VARIANT may be sent')
  queries = queries + 1
  return true
end
local function detect(current)
  if color then tap('Detect Firmware', 'Firmware erkennen')
  else
    render(current == 'Betaflight' and nextEvent or prev)
    expect('Detect Firmware', 'Firmware erkennen')
    render(enter)
  end
  expect('Checking firmware', 'Firmware wird geprüft')
  expect('MSP_FC_VARIANT over CRSF', 'MSP_FC_VARIANT per CRSF')
  if color then
    expect('ArduPilot version message and FC status', 'ArduPilot-Versionsmeldung und FC-Status prüfen')
  else
    expect('ArduPilot version message', 'ArduPilot-Versionsmeldung')
    expect('and FC status', 'und FC-Status prüfen')
  end
end
openMenu()
choose(7, 'Flight Controller', 'Flugcontroller')
detect('Betaflight')
frame('Read the FC identity without changing settings', 'FC-Kennung lesen, ohne Einstellungen am FC zu ändern')
assert(queries == 0)
tick(20)
assert(queries == 1)
tick(20, message('ArduCopter V4.6.3',6), packet(0x5001, 0))
assert(sd[profilePath] == 'bf\n', 'profile must not change until the result is decided')
tick(360)
expect('Detected: ArduPilot', 'Erkannt: ArduPilot')
expect('Profile saved', 'Profil gespeichert')
expect('ArduPilot *')
assert(sd[profilePath] == 'ap\n')
detect('ArduPilot')
tick(20)
tick(20, {command=0x7B,payload={0xEA,0xC8,0x30,4,2,66,84,70,76}})
tick(360)
expect('Detected: Betaflight', 'Erkannt: Betaflight')
expect('Betaflight *')
assert(sd[profilePath] == 'bf\n')
frame('The identified firmware is selected', 'Die erkannte Firmware ist ausgewählt')
detect('Betaflight')
tick(20)
tick(380)
expect('Not identified', 'Nicht eindeutig erkannt')
expect('Profile unchanged', 'Profil bleibt unverändert')
expect('Betaflight *')
assert(sd[profilePath] == 'bf\n')
detect('Betaflight')
tick(20)
tick(20, packet(0x5001, 0))
tick(360)
if color then
  expect('Not identified', 'Nicht eindeutig erkannt')
  expect('ArduPilot status packet received', 'ArduPilot-Statuspaket empfangen')
else
  expect('AP status received', 'AP-Status empfangen')
  expect('Firmware unconfirmed', 'Firmware unbestätigt')
end
expect('Profile unchanged', color and 'Profil bleibt unverändert' or 'Profil unverändert')
expect('Betaflight *')
assert(sd[profilePath] == 'bf\n')
frame('Status packets alone do not identify the firmware', 'Statuspakete allein bestätigen die Firmware nicht')
detect('Betaflight')
local previousQueries = queries
if color then tap('Cancel', 'Abbrechen') else render(exit) end
expect('Cancelled', 'Abgebrochen')
expect('Profile unchanged', 'Profil bleibt unverändert')
assert(queries == previousQueries and sd[profilePath] == 'bf\n')
local oldReport = sd[reportPath]
detect('Betaflight')
tick(20)
tick(20, {command=0x7B,payload={0xEA,0xC8,0x30,4,2,73,78,65,86,99,111,111,114,100}})
tick(360)
expect('Unsupported ID: INAV', 'Fremde Kennung: INAV')
assert(sd[reportPath] == oldReport and sd[profilePath] == 'bf\n')
previousQueries = queries
render(exit)
for _ = 1, 3 do render(prev) end
render(enter)
expect('Telemetry diagnostics', 'Telemetrie-Diagnose')
if color then tap('Save report','Bericht speichern') else render(nextEvent); render(enter) end
expect('Diagnostic report', 'Diagnosebericht')
assert(sd[reportPath] == oldReport and queries == previousQueries)
render(enter)
expect('Report saved','Bericht gespeichert')
assert(queries == previousQueries)
local report = assert(sd[reportPath])
assert(string.find(report, localize('Flight Controller: Betaflight', 'Flugcontroller: Betaflight'), 1, true))
assert(string.find(report, localize('Last firmware detection: Unsupported firmware / MSP: INAV / Profile unchanged',
  'Letzte Firmware-Erkennung: Firmware nicht unterstützt / MSP: INAV / Profil bleibt unverändert'), 1, true))
assert(not string.find(report, 'coord', 1, true) and not string.find(report, '15.20 V', 1, true))
frame('Export the result without starting another query', 'Ergebnis exportieren, ohne erneut abzufragen')
render(exit)
local armQueries = 0
local function openArming()
  if color then tap('Arming blocks', 'Armsperren')
  else render(nextEvent); render(nextEvent); render(enter) end
  expect('Remove propellers', 'Propeller abnehmen')
end
local function startArming()
  render(enter)
  expect('Reading arming blocks', 'Armsperren werden gelesen')
  tick(20)
end
crossfireTelemetryPush = function(command, p)
  local id = ({2,1,3,101})[armQueries % 4 + 1]
  assert(command == 0x7A and id == p[5] and p[4] == 0 and p[6] == id and #p == 6)
  armQueries = armQueries + 1
  return true
end
local function reply(command, ...)
  local bytes = {...}
  local p = {0xEA, 0xC8, 0x30, #bytes, command}
  for _, b in ipairs(bytes) do p[#p + 1] = b end
  tick(20, {command=0x7B,payload=p})
end
local function status(lowByte, b, c, d)
  reply(2, 66, 84, 70, 76)
  reply(1, 0, 1, 46)
  reply(3, 4, 5, 3)
  reply(101, 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0, 26,lowByte,b or 0,c or 0,d or 0,0,0,0)
end
openArming()
assert(armQueries == 0)
if color then tap('Start query', 'Abfrage starten'); tick(20) else startArming() end
status(132)
assert(armQueries == 4)
if color then
  expect('2 arming blocks - 0 s ago', '2 Sperrgründe - vor 0 s')
  expect('RXLOSS - RC signal missing', 'RXLOSS - RC-Signal fehlt')
  expect('THROTTLE - Throttle not low', 'THROTTLE - Gas nicht unten')
else
  expect('RXLOSS')
  render(nextEvent)
  expect('THROTTLE')
  expect('Throttle not low', 'Gas nicht unten')
  expect('Wheel: browse  ENT: Update', 'Rad: blättern  ENT: Update')
end
expect('Not flight clearance', 'Keine Flugfreigabe')
frame('The FC reports why arming is blocked', 'Der FC meldet die Armsperrgründe')
tick(1000)
expect('Snapshot stale', 'Momentaufnahme veraltet')
assert(not has('FC reports no blocks', 'FC meldet keine Armsperre') and armQueries == 4)
startArming()
status(128)
expect(color and '1 arming block - 0 s ago' or '1 arming block  0 s ago',
  color and '1 Sperrgrund - vor 0 s' or '1 Sperrgrund  vor 0 s')
if not color then
  expect('THROTTLE')
  assert(not has('Wheel: browse  ENT: Update', 'Rad: blättern  ENT: Update'))
  if de and LCD_W == 128 then
    expect('ENT: Update')
    expect('(erneut abfragen)')
  else expect('ENT: Update (query again)', 'ENT: Update (erneut abfragen)') end
end
startArming()
status(0)
expect('0 s ago', 'vor 0 s')
expect('FC reports no blocks', 'FC meldet keine Armsperre')
expect('Not flight clearance', 'Keine Flugfreigabe')
do
  local result = has('FC reports no blocks', 'FC meldet keine Armsperre')
  local notice = has('Not flight clearance', 'Keine Flugfreigabe')
  assert(notice.x == result.x and notice.y > result.y and notice.y <= result.y + result.h + 4)
end
startArming()
assert(not has('FC reports no blocks', 'FC meldet keine Armsperre'))
tick(150)
expect('Status unavailable', 'Status nicht verfügbar')
expect('No MSP response', 'Keine MSP-Antwort')
assert(armQueries == 13)
render(enter)
if color then tap('Cancel', 'Abbrechen') else render(exit) end
expect('Cancelled', 'Abgebrochen')
assert(armQueries == 13)
render(exit)
expect('Telemetry diagnostics', 'Telemetrie-Diagnose')
assert(armQueries == 13 and sd[profilePath] == 'bf\n' and sd[reportPath] == report)
if color then tap('Arming blocks', 'Armsperren') else render(enter) end
render(enter)
if color then app.background(widget) else app.background() end
tick(20)
expect('Cancelled', 'Abgebrochen')
assert(armQueries == 13, 'leaving the foreground must not send MSP')
armQueries = 0
startArming()
reply(2, 66, 84, 70, 76)
reply(1, 0, 1, 49)
expect('Status unavailable', 'Status nicht verfügbar')
expect('Unsupported firmware', 'Firmware nicht unterstützt')
expect('MSP API: 1.49')
expect('Versions: see README', 'Versionen: siehe README')
if color then
  render(nextEvent)
  render(enter)
  expect('Telemetry diagnostics', 'Telemetrie-Diagnose')
  assert(armQueries == 2, 'selecting Back must not start another query')
  openArming()
  armQueries = 0
  startArming()
  status(255, 255, 255, 3)
  expect('NOGYRO - Gyro not detected', 'NOGYRO - Kein Gyro erkannt')
  local range
  for label in pairs(draws) do
    if string.match(label, localize('^1%-%d+ of 26 %- 0 s ago$', '^1%-%d+ von 26 %- vor 0 s$')) then range = true end
  end
  assert(range, 'the reason range is needed when the list spans multiple pages')
  render(prev)
  render(enter)
  assert(not has('NOGYRO - Gyro not detected', 'NOGYRO - Kein Gyro erkannt'))
  tap('< Previous', '< Vorige')
  expect('NOGYRO - Gyro not detected', 'NOGYRO - Kein Gyro erkannt')
  assert(armQueries == 4, 'browsing reasons must not start another query')
end
hostIO.write('done\t', count, '\n')

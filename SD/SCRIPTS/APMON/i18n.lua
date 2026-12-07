-- =============================================================================
-- APMon - EdgeTX Monitor for ArduPilot
-- File: SD/SCRIPTS/APMON/i18n.lua
-- Purpose: Provide the extensible GUI language registry, translations and fallback rules.
-- Project version: 1.6.0
-- Updated: 2026-12-07
-- Authors: Christian Baun
-- Development assistance: OpenAI Codex CLI (code, tests and documentation)
-- SPDX-License-Identifier: Apache-2.0
-- License: Apache License, Version 2.0 (https://www.apache.org/licenses/LICENSE-2.0)
-- See LICENSE in the repository or SCRIPTS/APMON/LICENSE.txt in SD packages.
-- =============================================================================

-- GUI translations only. Sensor names and incoming FC messages stay unchanged.
-- Compile one string rather than many string constants. SW looks up labels
-- directly in it, without allocating a translation hash table at startup.
local catalogue = [[

Enter: wählen|ENTER:select RTN:back
Rest|Left
Verbr.|Used
FC-Meldungen|FC messages
Sprache|Language
Flugcontroller|Flight Controller
Firmware erkennen|Detect Firmware
Firmware wird geprüft|Checking firmware
MSP_FC_VARIANT per CRSF|MSP_FC_VARIANT over CRSF
ArduPilot-Versionsmeldung|ArduPilot version message
und FC-Status prüfen|and FC status
Nur am Boden, nur lesend|Bench only, read only
Erkannt:|Detected:
Fremde Kennung:|Unsupported ID:
Profil gespeichert|Profile saved
Profil bleibt unverändert|Profile unchanged
Widersprüchliche Kennung|Conflicting identity
Nicht eindeutig erkannt|Not identified
ArduPilot-Statuspaket empfangen|ArduPilot status packet received
AP-Status empfangen|AP status received
Firmware unbestätigt|Firmware unconfirmed
Profil unverändert|Profile unchanged
Abfrage nicht verfügbar|Query unavailable
Abgebrochen|Cancelled
Armsperren|Arming blocks
1 Sperrgrund|1 arming block
vor %d s|%d s ago
FC-Sensorwerte fehlen|No FC sensor readings
Armsperren werden gelesen|Reading arming blocks
Propeller abnehmen|Remove propellers
CRSF-Werkzeuge schließen|Close raw CRSF tools
Abfrage starten|Start query
Erneut abfragen|Query again
ENT: Abfrage starten|ENT: start query
ENT: Erneut abfragen|ENT: query again
ENT: Update|ENT: Update
(erneut abfragen)|(query again)
Rad: blättern|Wheel: browse
Status nicht verfügbar|Status unavailable
Versionen: siehe README|Versions: see README
FC-Status/Text: Nur AP|FC status/text: AP only
Keine MSP-Antwort|No MSP response
Ungültige MSP-Antwort|Invalid MSP response
Momentaufnahme veraltet|Snapshot stale
FC meldet keine Armsperre|FC reports no blocks
Keine Flugfreigabe|Not flight clearance
Unbekanntes Bit:|Unknown bit:
Gas nicht unten|Throttle not low
RC-Signal fehlt|RC signal missing
Kalibrierung läuft|Calibrating
Neigung zu groß|Tilt too high
Failsafe aktiv|Failsafe active
Kein Gyro erkannt|Gyro not detected
Arm an nach RC-Ausfall|Arm on after RC loss
Failsafe-Modus aktiv|Failsafe mode active
Startschutz ausgelöst|Runaway prevention
Absturz erkannt|Crash detected
FC startet noch|Startup delay
Prearm fehlt|Prearm missing
FC-Last zu hoch|FC load too high
CLI aktiv|CLI active
Konfigurationsmenü aktiv|Config menu active
BST sperrt Armen|BST blocks arming
MSP sperrt Armen|MSP blocks arming
Paralyze aktiv|Paralyze active
GPS-Fix unzureichend|Insufficient GPS fix
Rescue-Schalter aktiv|Rescue switch active
DShot-Telemetrie fehlt|DShot telemetry missing
Neustart erforderlich|Reboot required
DShot-Bitbang-Fehler|DShot bitbang error
ACC nicht kalibriert|ACC not calibrated
Motorprotokoll fehlt|Motor protocol missing
Arm-Schalterstellung|Arm switch position
Flip-Schalter aktiv|Flip switch active
Höhenhalten aktiv|Altitude Hold active
Position halten aktiv|Position Hold active
Autopilot-Schalter aktiv|Autopilot switch active
Letzte Firmware-Erkennung|Last firmware detection
Kein Ergebnis dieser Sitzung|No result this session
Firmware nicht unterstützt|Unsupported firmware
ArduPilot-Kennung per Passthrough|ArduPilot identity via passthrough
RTN: Abbruch|RTN: cancel
Profil nicht gespeichert|Profile not saved
Nur mit ArduPilot|Only with ArduPilot
Rad: Seite|Wheel: page
ENT: Menu|ENT: menu
Übersicht|Overview
Akku|Battery
Arm gesperrt|Arm blocked
Kein Rescue|No Rescue
Akku?|Batt?
Zell-MW|Cell avg
Spannungsart|Voltage type
Packspannung|Pack voltage
Packspannung vom FC|Pack voltage from FC
Zellmittel|Cell average
Zellmittel vom FC|Cell average from FC
Keine Berechnung nötig|No calculation needed
RxBt prüfen: zu hoch|Check RxBt: too high
Spannung zu hoch|Voltage too high
Zellenzahl|Cell count
Speichern|Save
Abbrechen|Cancel
Gemeldet:|Reported:
Zell-MW (Vorschau)|Cell avg (preview)
Akku nicht gespeichert|Battery not saved
Rad: Wert, ENT: OK|Wheel: value, ENT: OK
ENT: Art wechseln|ENT: cycle type
ENT: Zahl bearbeiten|ENT: edit count
Flugwerte|Flight
Lagedaten fehlen|No attitude data
FC-Status|FC status
Strom|Curr.
Breite|Latitude
Länge|Longitude
GPS-Kurs|GPS course
GPS-Details|GPS details
Nicht live|Not live
Kein Fix|No fix
Bestätigt|Confirmed
Sprache nicht gespeichert|Language not saved
Uhr nicht gespeichert|Clock not saved
Uhr|Clock
An|On
Aus|Off
ENT: Details|ENT: details
RTN: Liste|RTN: list
Keine FC-Meldungen|No FC messages
Keine Warnungen|No warnings
Filter: Alle|Filter: All
Filter: Warnungen|Filter: Warnings
ENT: Filter|ENT: filter
Armen bestätigt|Arming confirmed
Entarmen bestätigt|Disarming confirmed
vor %ds|%ds ago
FC-Daten fehlen|FC data missing
Flugmodus|Flight mode
GPS Fix|GPS fix
Satelliten|Satellites
Höhe|Altitude
Vario|Climb
Ja|Yes
Nein|No
Kein GPS|No GPS
Keins|None
Telemetrie-Diagnose|Telemetry diagnostics
Diagnosebericht|Diagnostic report
Senderzeit|Radio time
Nicht verfügbar|Unavailable
Einrichtungscheck|Setup check
Quelle:|Source:
Bericht speichern|Save report
ENT: Speichern|ENT: save
Ohne FC-Klartext|Without FC text
Mit FC-Klartext|Include FC text
Klartext evtl. mit GPS|Text may include GPS
Ersetzt alten Bericht|Replaces old report
Bericht gespeichert|Report saved
Schreibfehler|Write failed
Zuordnung / Erkannt / Status|Mapping / Detected / Status
Sensoren|Sensors
RC-Link|RC link
FC-Text|FC text
FC-Status und -Text|FC status and text
FC-Status (Passthrough)|FC status (passthrough)
Gültig|Valid
Fix unbestätigt|Fix unverified
Fix bestätigt|Fix confirmed
Ungültig|Invalid
Unbekannt|Unknown
Nicht gefunden|Not found
Veraltet|Stale
Nicht empfangen|Not received
API fehlt|API unavailable
%d/%d gültig|%d/%d valid
Keine Sensoren konfiguriert|No sensors configured
Letzter Wert|Last value
RTN: Menü|RTN: menu
RTN: Diagnose|RTN: diagnostics
Letzte Armed-Phase|Last armed period
Armed-Zeit|Time armed
RC-LQ min.|Min. RC LQ
Akku min.|Min. voltage
Strom max.|Peak current
Höhe rel. max.|Max. rel. alt.
Akkuverbrauch|Charge used
Keine Bilanz vorhanden|No summary yet
Aufzeichnung läuft|Recording
Aufzeichnung vollständig|Recording complete
Aufzeichnung unvollständig|Recording incomplete
Aufz.: vollst.|Rec.: complete
Aufz.: teils|Rec.: partial
Bilanzdetails|Summary details
RTN: Bilanz|RTN: summary
Start nicht erfasst|Start not observed
FC-Status fehlt|FC status missing
Spannung fehlt|Voltage missing
Stromsensor fehlt|Current missing
Höhensensor fehlt|Alt. sensor missing
mAh-Sensor fehlt|mAh sensor missing
Kein Beleg für RC-Ausfall|Not proof of RC loss
Messwerte unvollständig|Incomplete readings
mAh-Zähler unterbrochen|mAh counter interrupted
Kein mAh-Verbrauch|Charge used unavailable
Rel. Höhe: nicht zugew.|Rel. alt.: not mapped
Rel. Höhe: keine Werte|Rel. alt.: no readings
Relative Höhe: keine Quelle zugeordnet|Relative altitude: no source configured
Relative Höhe: keine Werte aufgezeichnet|Relative altitude: no readings recorded
Keine Datenlücke erkannt|No data gap detected
Speicher knapp|Not enough memory
Werkzeug nicht ladbar|Tool could not be loaded
]]
local lookupEnglish
if ... == 'compact' then
  lookupEnglish = function(value)
    if type(value) ~= 'string' or string.find(value, '[|\n]') then return end
    local _, stop = string.find(catalogue, '\n' .. value .. '|', 1, true)
    if stop then return string.sub(catalogue, stop + 1, string.find(catalogue, '\n', stop + 1, true) - 1) end
  end
else
  local english = {}
  for key, value in string.gmatch(catalogue, '([^\n|]+)|([^\n]+)') do english[key] = value end
  -- These labels are only used by COLOR. SW does not retain this string.
  for key, value in string.gmatch([[
EdgeTX-Telemetrie:|EdgeTX telemetry:
%d Sperrgründe|%d arming blocks
%d-%d von %d|%d-%d of %d
Optional: %s (%s)|Optional: %s (%s)
ArduPilot-Versionsmeldung und FC-Status prüfen|ArduPilot version message and FC status
Zurück|Back
Menü|Menu
Vollbild: Menü|Full screen: menu
Letzte FC-Warnung|Last FC warning
Nur für diese Sitzung|For this session only
Filter: Warnungen & Fehler|Filter: Warnings & errors
Schweregrad %d|Severity %d
Neuere|Newer
Ältere|Older
RC-Linkqualität|RC link quality
APMon: große Zone wählen|APMon: select a large zone
Zone zu klein|Zone too small
AKKU / STATUS / GPS|BATTERY / STATUS / GPS
FLUG|FLIGHT
Motoren|Motors
FC-Hinweis|FC hint
RxBt prüfen - Wert passt nicht zum Zellmittel|Check RxBt - too high for a cell average
Spannungsquelle prüfen - Wert passt nicht zum Zellmittel|Check voltage source - too high for a cell average
Akku (Spannung)|Battery (voltage)
Akku (Strom)|Battery (current)
Akku (Rest laut FC)|Battery (left, FC)
Akku (Verbrauch)|Battery (used)
EKF zuletzt|Last EKF set
GPS-Höhe|GPS altitude
H-Tempo GPS|GPS horiz. speed
GPS-Tempo|GPS speed
Richtung|Direction
Steigen|Climb rate
Ja 2D|Yes 2D
Ja 3D|Yes 3D
Ja DGPS|Yes DGPS
Ja RTK flt|Yes RTK flt
Ja RTK fix|Yes RTK fix
API fehlt: getSourceValue|Missing getSourceValue API
Keine aktuellen FC-Daten|No current FC data
FC-Meldung: --|FC message: --
FC-Meldung / vor %ds|FC message / %ds ago
Datenquellen|Data sources
EdgeTX-Sensoren|EdgeTX sensors
Letzte FC-Textmeldung|Last FC text message
Gültige Sensordaten sind keine Flugfreigabe.|Valid sensor data is not flight clearance.
Vorige|Previous
Weitere|Next
< Vorige|< Previous
Weitere >|Next >
Rad: HUD|Wheel: HUD
Rad links: Übersicht|Wheel left: Overview
Armed-Zeit, nicht Flugzeit|Time armed, not flight time
]], '([^\n|]+)|([^\n]+)') do english[key] = value end
  lookupEnglish = function(value) return english[value] end
  catalogue = nil
end
-- Append languages here; keep existing entries in order (EdgeTX stores indices).
-- Missing translations fall back to English. German source labels remain keys.
local languages = {
  { code = 'en', name = 'English',
    directions = { 'N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW' } },
  { code = 'de', name = 'Deutsch', texts = { ['ENT: Menu'] = 'ENT: Menü' },
    directions = { 'N', 'NO', 'O', 'SO', 'S', 'SW', 'W', 'NW' } },
}
local function language(index)
  return languages[index] or languages[1]
end
local choices = {}
for i, entry in ipairs(languages) do choices[i] = entry.name end
return {
  languages = languages,
  choices = choices,
  language = language,
  text = function(index, value)
    local entry = language(index)
    local translated = entry.texts and entry.texts[value]
    if translated then return translated end
    if entry.code == 'de' then return value end
    return lookupEnglish(value) or value
  end,
}

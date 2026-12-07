<img align="right" src="images/apmon-logo.svg" width="88" height="88" alt="APMon-Logo mit Telemetrie-Puls">

# APMon — ArduPilot (and Betaflight) Telemetry Monitor for EdgeTX radios

[English](https://github.com/christianbaun/APMon-EdgeTX#readme) | **Deutsch**

[![License: Apache-2.0](https://img.shields.io/badge/License-Apache--2.0-blue.svg)](LICENSE)

**Telemetrie für ArduPilot und Betaflight auf EdgeTX-Sendern.** APMon zeigt
Akkudaten, Linkqualität und Flugwerte direkt am Sender. Das **ArduPilot-Profil**
nutzt EdgeTX-Sensoren und ausgewählte ArduPilot-Passthrough-Daten von
ExpressLRS im MAVLink-Modus. Das **Betaflight-Profil** liest die normalen
CRSF-Sensoren, die EdgeTX bereitstellt. APMon läuft von der SD-Karte und
benötigt zur Laufzeit weder einen Laptop noch ein Skript im Flight Controller.

Der aktuelle Projektstand ist **Version 1.6.0**, siehe [VERSION](VERSION).
Das Update erklärt in der Armed-Bilanz den Aufzeichnungsstatus und die relative Höhe klarer.
Für das COLOR-Widget gibt es außerdem eine optionale Kompaktansicht.
Siehe [Versionsnotizen zu v1.6.0](releases/v1.6.0.md).

Die GUI unterstützt **Englisch und Deutsch**. Englisch ist die Standardsprache.

**Entwicklung mit KI-Unterstützung:** OpenAI Codex CLI half bei der Erstellung
und Überarbeitung von Quellcode, Tests und Dokumentation. Das ersetzt keine
Hardwaretests. Der aktuelle Prüfstand steht im Abschnitt zur Kompatibilität.

## Inhalt

- [Flugcontroller-Profil wählen](#flugcontroller-profil-wählen)
- [Passende Displayvariante wählen](#passende-displayvariante-wählen)
- [Screenshots](#screenshots)
- [Funktionen](#funktionen)
- [Kompatibilität und Voraussetzungen](#kompatibilität-und-voraussetzungen)
- [Betaflight-Telemetrie über CRSF](#betaflight-telemetrie-über-crsf)
- [Installation](#installation)
- [Bedienung](#bedienung)
- [Sensoren konfigurieren](#sensoren-konfigurieren)
- [Bedeutung und Gültigkeit der Daten](#bedeutung-und-gültigkeit-der-daten)
- [Fehlersuche](#fehlersuche)
- [Entwicklung und Tests](#entwicklung-und-tests)
- [Mitwirken](#mitwirken)
- [Lizenz](#lizenz)

## Flugcontroller-Profil wählen

| Funktion | ArduPilot + ELRS MAVLink | Betaflight + ELRS-CRSF |
| --- | --- | --- |
| Akku, Flugmodus, RC-Link und Flugwerte | Mit aktuellen EdgeTX-Quellen | Mit aktuellen EdgeTX-Quellen |
| Lage-HUD | Mit Roll und Nick | Mit Roll und Nick |
| GPS-Position | Mit geprüftem Fix, normalerweise aus ArduPilot-Passthrough | Mit separat zugeordneter, geprüfter Fixquelle |
| Bestätigter Armed-Status, Armed-Bilanz, FC-Meldungen und EKF-Verlauf | Mit ArduPilot-Passthrough | Nicht verfügbar |
| Einrichtungscheck und lokaler Diagnosebericht | Verfügbar | Verfügbar, ohne ArduPilot-spezifische Daten wie FC-Text |

**ArduPilot:** [Passendes ZIP installieren](#installation) → **ELRS MAVLink**
verwenden → unter **Modell → Telemetrie** Sensoren suchen → im APMon-Menü
**ArduPilot** prüfen → einen aktuellen FC-Sensor und den FC-Status prüfen.
Siehe [ArduPilot-Einrichtung im Wiki](https://github.com/christianbaun/APMon-EdgeTX/wiki/Installation-und-Telemetrie-DE).

**Betaflight:** [Passendes ZIP installieren](#installation) → **ELRS Normal**
und einen Betaflight-Build mit CRSF und aktivierter Telemetrie verwenden →
EdgeTX-Sensoren suchen → im APMon-Menü **Betaflight** wählen → `RxBt`, `Roll`
und `Ptch` prüfen. Siehe [Betaflight-Einrichtung im Wiki](https://github.com/christianbaun/APMon-EdgeTX/wiki/Betaflight-CRSF-DE).

Das [zweisprachige Wiki](https://github.com/christianbaun/APMon-EdgeTX/wiki)
bietet auch einen [Schnellstart am Sender](https://github.com/christianbaun/APMon-EdgeTX/wiki/Schnellstart-DE),
[Fehlersuche nach Symptomen](https://github.com/christianbaun/APMon-EdgeTX/wiki/Fehlersuche-DE)
und eine [Sensorreferenz](https://github.com/christianbaun/APMon-EdgeTX/wiki/Sensorreferenz-DE).

## Passende Displayvariante wählen

| Paket | Display / Oberfläche | Referenzsender |
| --- | --- | --- |
| [APMon-SW.zip](APMon-SW.zip) | Telemetrieskript mit Übersicht, Flugwerten und HUD für Schwarzweißdisplays (128 × 64 Pixel) | RadioMaster GX12, Zorro und Boxer |
| [APMon-COLOR.zip](APMon-COLOR.zip) | Dashboard-Widget für Farbdisplays (Standardansicht ab 440 × 252 Pixeln, optionale Kompaktansicht für kleinere Zonen) | RadioMaster GX15 und TX15 (480 × 320), TX16S MK3 (800 × 480) |

**SW** steht für *Schwarzweiß*. Paket und Deployment-Option richten sich nach
dem **Displaytyp**, nicht nach dem Sendernamen: `--display sw` installiert das
Telemetrieskript, `--display color` das Farbwidget. Andere RadioMaster-Sender
können funktionieren, wenn sie die unten genannten Voraussetzungen erfüllen.
Ein passendes Display allein bedeutet nicht, dass der Sender getestet wurde.

## Screenshots

Echte Aufnahmen von GX12, Zorro, GX15 und TX16S MK3.
Die Werte zeigen den Aufnahmezustand und sind keine Aussage zur Flugbereitschaft.

**Schwarzweiß — GX12 (128 × 64, APMon v1.0.0)**

Die Bilder sind zur besseren Lesbarkeit vergrößert. In beiden Aufnahmen ist
die Senderuhr eingeblendet.

| Übersicht (1/3) | Flugwerte (2/3) |
| --- | --- |
| <img src="images/screenshots/apmon-sw-gx12-overview-de-v1.0.0-2026-11-23-105922.png" width="384" alt="Übersicht auf der GX12 mit Senderuhr und Seitennummer 1/3"> | <img src="images/screenshots/apmon-sw-gx12-flight-de-v1.0.0-2026-11-23-105923.png" width="384" alt="Flugwerte auf der GX12 mit Senderuhr und Seitennummer 2/3"> |

**Kompaktes Projektmenü:**

<img src="images/screenshots/apmon-sw-gx12-menu-de-v1.0.0-2026-11-23-105919.png" width="384" alt="Deutsches Projektmenü auf der GX12 mit APMon v1.0.0">

Weitere GX12-Aufnahmen: [HUD](#hud), [FC-Meldungsfilter](#senderuhr-und-fc-meldungsverlauf),
[GPS-Details](#gps-details),
[Telemetrie-Diagnose](#telemetrie-diagnose),
[Einrichtungscheck](#einrichtungscheck-für-telemetriequellen),
[Diagnosebericht](#diagnosebericht) und
[Zusammenfassung nach dem Entarmen](#zusammenfassung-nach-dem-entarmen).

Aufnahmen von APMon v1.1.0 auf GX12 und GX15 stehen unter
[Betaflight-Telemetrie über CRSF](#betaflight-telemetrie-über-crsf).

**Schwarzweiß — RadioMaster Zorro (128 × 64, APMon v1.0.0)**

| Übersicht (1/3) | HUD (3/3) |
| --- | --- |
| <img src="images/screenshots/apmon-sw-zorro-overview-de-v1.0.0-2026-11-25-204304.png" width="384" alt="Übersicht auf der Zorro mit aktuellen Akkudaten und 3D-GPS-Fix"> | <img src="images/screenshots/apmon-sw-zorro-hud-level-de-v1.0.0-2026-11-25-204306.png" width="384" alt="HUD auf der Zorro mit aktuellen Roll-, Nick- und Akkudaten"> |

Weitere Beispiele: [Flugwerte (2/3)](images/screenshots/apmon-sw-zorro-flight-de-v1.0.0-2026-11-25-204305.png),
[Projektmenü](images/screenshots/apmon-sw-zorro-menu-de-v1.0.0-2026-11-25-204238.png) und
[Einrichtung der Zorro im Wiki](https://github.com/christianbaun/APMon-EdgeTX/wiki/Installation-und-Telemetrie-DE).

**Farbdisplay — GX15 (480 × 320, APMon v1.0.0)**

| Übersicht (1/2) mit Senderuhr | Projektmenü |
| --- | --- |
| ![Übersicht auf der GX15 mit Senderuhr und Seitennummer 1/2](images/screenshots/apmon-color-gx15-overview-de-v1.0.0-2026-11-23-111014.png) | ![Deutsches Projektmenü auf der GX15 mit APMon v1.0.0](images/screenshots/apmon-color-gx15-menu-de-v1.0.0-2026-11-23-111010.png) |

Weitere GX15-Aufnahmen: [HUD](#hud), [FC-Meldungsfilter](#senderuhr-und-fc-meldungsverlauf),
[GPS-Details](#gps-details),
[Telemetrie-Diagnose](#telemetrie-diagnose),
[Einrichtungscheck](#einrichtungscheck-für-telemetriequellen),
[Diagnosebericht](#diagnosebericht) und
[Zusammenfassung nach dem Entarmen](#zusammenfassung-nach-dem-entarmen).

**Farbdisplay — TX16S MK3 (800 × 480, APMon v1.0.0)**

| Übersicht (1/2) mit Senderuhr | Projektmenü |
| --- | --- |
| ![Übersicht auf der TX16S MK3 mit Senderuhr und Seitennummer 1/2](images/screenshots/apmon-color-tx16s-mk3-overview-de-v1.0.0-2026-11-23-111728.png) | ![Deutsches Projektmenü auf der TX16S MK3 mit APMon v1.0.0](images/screenshots/apmon-color-tx16s-mk3-menu-de-v1.0.0-2026-11-23-111726.png) |

Weitere TX16S-MK3-Aufnahmen: [HUD](#hud), [Armed-Bilanz](#zusammenfassung-nach-dem-entarmen),
[GPS-Details](#gps-details), [FC-Meldungen](#senderuhr-und-fc-meldungsverlauf),
[Telemetrie-Diagnose](#telemetrie-diagnose),
[Einrichtungscheck](#einrichtungscheck-für-telemetriequellen) und [Diagnosebericht](#diagnosebericht).

**Sprache wechseln:** Auf SW-Displays **ENTER** drücken und **Sprache /
Language** auswählen. Auf COLOR-Displays APMon im Vollbild öffnen und
**Menü → Sprache** wählen. Dauerhaft gilt dort **Widget-Einstellungen → Language**.

## Funktionen

Welche Daten verfügbar sind, hängt vom gewählten Flugcontroller-Profil und
den aktuellen EdgeTX-Sensoren ab. Die [Betaflight-Funktionen](#betaflight-telemetrie-über-crsf)
sind ohne ArduPilot-Passthrough nutzbar.

- **Akku:** Spannung, Strom, vom FC gemeldete Restladung und verbrauchte mAh.
- **Flug:** ausgeschriebener Flugmodus, Armed/Disarmed, Höhe, Roll, Pitch, Yaw,
  horizontales GPS-Tempo, Steigen und Himmelsrichtung aus Yaw.
- **[GPS-Details](#gps-details):** Koordinaten, bestätigter Fixtyp, Satellitenzahl
  und GPS-Kurs. Nach einem Ausfall bleibt die letzte bestätigte Position sichtbar.
- **FC-Status (ArduPilot):** letzte Textmeldung und zuletzt gemeldeter EKF-Quellensatz,
  jeweils mit Alter der Meldung.
- **RC-Linkqualität:** Anteil empfangener Steuerpakete in Prozent.
- **Telemetrie-Diagnose:** Zustand von RC-Link, EdgeTX-Sensoren und FC-Status
  getrennt prüfen, den [Einrichtungscheck](#einrichtungscheck-für-telemetriequellen)
  öffnen oder einen [Diagnosebericht speichern](#diagnosebericht).
- **Letzte Armed-Phase (ArduPilot):** Dauer und gemessene Extremwerte nach dem Entarmen
  im Projektmenü nachsehen.
- **Sprachwahl:** direkt am Sender. Weitere Sprachen können zentral ergänzt werden.

APMon sendet **keine Flugbefehle oder Parameteränderungen**. Die Überwachung
ist passiv. Nur die manuell gestartete Firmware-Erkennung und Armsperrenabfrage
senden lesende Anfragen. APMon verändert keine EdgeTX-Modell- oder
FC-Einstellungen. Es speichert eigene Einstellungen auf der SD-Karte und
schreibt Berichte nur auf ausdrücklichen Wunsch.

**Grenzen:** LiDAR-Bodenabstand, Optical-Flow-Rohdaten, VTX-Frequenz, Band/Kanal
und PIT werden derzeit nicht angezeigt. Die vorhandenen Konfigurationseinträge
allein schaffen dafür keinen Transport vom FC zur Fernsteuerung.
APMon ist eine Telemetrieanzeige, keine Flugfreigabe und kein Ersatz für die
PreArm-Prüfungen des Flugcontrollers.

## Alternativen und Abgrenzung

APMon ist ein **rein lesender Monitor direkt am Sender**, keine
Bodenstation (Ground Control Station, GCS). Es nutzt EdgeTX-Sensoren und im
ArduPilot-Profil ausgewählte Passthrough-Daten, nicht den vollständigen
MAVLink-Datenstrom. APMon plant oder überträgt keine
Missionen, konfiguriert keinen Flugcontroller, flasht keine Firmware und
wertet keine Fluglogs aus. Für diese Aufgaben ergänzt eine GCS APMon.

| Lösung | Plattform und typischer Einsatz | Schwerpunkt |
| --- | --- | --- |
| **APMon** | EdgeTX 2.x auf SW- und Farbsendern, ArduPilot mit ELRS im MAVLink-Modus oder Betaflight mit ELRS über CRSF | Telemetrie, Lage-HUD und lokale Diagnose am Sender. FC-Meldungen und Armed-Bilanz erfordern ArduPilot-Passthrough. |
| [FM2M ToolBox](https://fm2m.online/) | EdgeTX- oder ETHOS-Farbsender, vor allem Betaflight und INAV mit kompatibler CRSF- oder FrSky-S.Port-Telemetrie | Status, Telemetrie und Diagnose am Sender, je nach Edition und Aufbau auch Geräte- und VTX-Konfiguration |
| [Yaapu Telemetry Script](https://github.com/yaapu/frskytelemetryscript) | OpenTX, EdgeTX oder ETHOS, ArduPilot-Passthrough je nach Aufbau über FrSky S.Port, TBS Crossfire oder ExpressLRS | ArduPilot-Telemetrie als Skript oder Widget für mehr Sender und Telemetrieverbindungen |
| [EdgeDeck](https://github.com/ehpankaj/edgedeck) | RadioMaster TX16S, TX16S MK2 oder TX16S MK3 mit EdgeTX und Betaflight über ELRS/CRSF | FPV-Telemetrie im Vollbild mit Ton- und Vibrationswarnungen, Protokollen pro Akku auf der SD-Karte und QR-Code für die zuletzt gespeicherte GPS-Position |
| [INAV Lua Telemetry](https://github.com/iNavFlight/OpenTX-Telemetry-Widget) | OpenTX oder EdgeTX mit INAV und kompatibler Telemetrie | Status, Akku, GPS und Flugdaten direkt am Sender für INAV statt ArduPilot |
| [ArduDeck](https://ardudeck.com/) | Plattformübergreifende GCS für ArduPilot und PX4 mit optionalem EdgeTX-HUD | Kartenbasierte Überwachung, Missions- und Vermessungsplanung, Parameterverwaltung und Log-Auswertung |
| [Mission Planner](https://ardupilot.org/planner/docs/mission-planner-overview.html) von Michael Oborne | Windows-GCS für ArduPilot | Einrichtung und Abstimmung, Firmware-Installation, Missionsplanung und Log-Auswertung |
| [MicoPilot](https://micoair.com/en/tools/micopilot) von MicoAir | GCS für ArduPilot und PX4, Android-Beta und weitere Plattformen im Test | Live-Telemetrie, FC-Konfiguration, Sensorkalibrierung und Missionsplanung |
| [QGroundControl](https://qgroundcontrol.com/) | MAVLink-GCS für PX4 und ArduPilot auf Desktop- und Mobilgeräten | Einrichtung, kartenbasierte Flugüberwachung und -steuerung sowie Missionsplanung |
| [MAVProxy](https://ardupilot.org/mavproxy/) | MAVLink-Bodenstation für die Kommandozeile | Skriptgestützter Zugriff auf das Modell und Weiterleitung von Telemetrie an andere Bodenstationen |
| [UgCS](https://ugcs.com/supported_drones_autopilots) | Kommerzieller Desktop-Missionsplaner für unterstützte Fluggeräte, darunter kompatible ArduPilot- und PX4-Aufbauten | Planung von Vermessungsrouten für Photogrammetrie, LiDAR und Korridorkartierung |
| [ArduPilot UAV Log Viewer](https://plot.ardupilot.org/) | Browserwerkzeug für vorhandene ArduPilot-DataFlash- (`.bin`) und MAVLink-Logs (`.tlog`) | Diagramme, Karten und Flugwiedergabe im Nachhinein statt Live-Anzeige am Sender |
| [AirData UAV](https://airdata.com/supported-apps) | Cloud-Dienst mit Import für unterstützte ArduPilot-Fluglogs (`.bin` und `.tlog`) | Flugauswertung, Akkuzustand, Wartung und Flottenverwaltung |
| [DroneLogbook](https://www.dronelogbook.com/hp/1/features.html) | Cloud-Dienst für Flugbücher mit Import unterstützter Logformate | Flugbuch, Ausrüstung, Inspektionen, Wartung und Nachweisdokumentation |

Ob Sender, Firmware und Telemetrieverbindung zusammenpassen, steht in der
Dokumentation des jeweiligen Projekts. Nicht jede Alternative funktioniert
ohne Änderungen mit demselben Aufbau wie APMon.

Cloud-Dienste verarbeiten Daten außerhalb des Senders. Ihr Fluglog-Import
ist vom lokalen APMon-Diagnosebericht getrennt. APMon lädt keine Daten zu
diesen Diensten hoch und exportiert keine Fluglogs.

## Kompatibilität und Voraussetzungen

Zielplattform ist **EdgeTX 2.x mit Lua-LCD-API**. Eine Oberfläche für
EdgeTX 3.x/LVGL ist nicht enthalten. SW ist für 128 × 64 Pixel ausgelegt.
Die COLOR-Standardansicht benötigt eine Widget-Zone von mindestens
440 × 252 Pixeln. Andere
Auflösungen, Tastenbelegungen, Speicherbudgets und Firmwarestände müssen
separat geprüft werden.

Die Tabelle nennt die auf Hardware getesteten APMon-Versionen. Ein Strich bedeutet, dass kein Test dokumentiert ist.

| Sender (Displaytyp, Auflösung) | ArduPilot über MAVLink | Betaflight über CRSF |
| --- | --- | --- |
| GX15 (Farbe, 480 × 320) | 1.2.0, 1.5.2 | 1.1.0, 1.2.0 |
| TX15 (Farbe, 480 × 320) | 1.2.0 | 1.4.1, 1.5.0, 1.5.1, 1.5.2, 1.6.0 |
| TX16S MK3 (Farbe, 800 × 480) | 1.2.0, 1.5.2, 1.6.0 | 1.5.2 |
| GX12 (S/W, 128 × 64) | 1.2.0, 1.6.0 | 1.1.0, 1.4.1, 1.5.2 |
| RadioMaster Zorro (S/W, 128 × 64) | 1.0.0 | — |
| Boxer (S/W, 128 × 64) | — | 1.5.2 |
| Andere Sender (je nach Modell) | — | — |

Der ArduPilot-Referenzaufbau nutzt **EdgeTX 2.12.5** und **ExpressLRS 4.1.0**
im MAVLink-Modus. Die Hardwaretests treffen keine Aussage zur Flugbereitschaft
oder zu anderen Firmwarekombinationen.

Für den vollständigen Funktionsumfang mit ArduPilot werden benötigt:

1. ArduPilot mit funktionierender ExpressLRS-Verbindung im **MAVLink-Modus**.
2. Im EdgeTX-Modell entdeckte Telemetriesensoren mit passenden Namen und Einheiten.
3. Die Lua-API `getSourceValue()` mit dem Gültigkeitsflag `isCurrent`.
4. Für GPS-Fix, Armed und FC-Meldungen: die von **ELRS 4.1.0** erzeugten
   ArduPilot-Passthrough-Pakete und `crossfireTelemetryPop()`.

Fehlt Passthrough, bleiben die normalen EdgeTX-Sensoranzeigen nutzbar.
Die zusätzlichen Statusanzeigen können dann unbekannt bleiben.

### Datenweg

```text
ArduPilot FC → ELRS-Empfänger → Funk → ELRS-Sendemodul
                                      ├─ CRSF-Sensoren → EdgeTX → APMon
                                      ├─ ArduPilot-Passthrough → APMon
                                      └─ MAVLink → Backpack → GCS/Laptop (separat)
```

Der vollständige MAVLink-Datenstrom am Backpack steht einem EdgeTX-Lua-Skript
nicht automatisch zur Verfügung. APMon wertet die EdgeTX-Sensoren und eine
begrenzte Auswahl der Passthrough-Pakete aus.

## Betaflight-Telemetrie über CRSF

Im normalen Betrieb liest APMon Betaflight-CRSF-Werte über EdgeTX ohne MSP-Abfragen.
Die [Wiki-Anleitung](https://github.com/christianbaun/APMon-EdgeTX/wiki/Betaflight-CRSF-DE)
beschreibt Firmware-Build, FC-UART, Empfängereinstellungen und Sensorsuche.

- **Akku und RC-Link:** Spannung, Strom, gemeldeter Akkustand,
  verbrauchte mAh und Linkqualität, sofern EdgeTX die Quellen bereitstellt.
  LQ allein bestätigt keine FC-Telemetrie. `Akku?` kennzeichnet eine nicht
  zugeordnete Spannungsart. Die Zuordnung erfolgt über [Menü → Akku](#betaflight-akkuspannung).
- **Flugwerte und HUD:** Roll, Nick und Gier in Grad. Das HUD nutzt Roll
  und Nick und kennzeichnet eine eingefrorene Lage mit **HOLD**. `STAB`
  und `ANGL` erscheinen als **ANGLE**, `HOR` als **HORIZON**, `WAIT` als
  **GPS WAIT** und `!FS!` als **FAILSAFE**. Bei bekannten Moduscodes erscheint
  ein abschließendes `!` oder `?` separat als FC-Hinweis. Er bestätigt weder
  Armed-Status noch GPS-Fix oder Flugbereitschaft. **Sensoren** zeigt den
  unveränderten `FM`-Text.
- **GPS und Höhe:** Ohne bestätigten Fix zeigt APMon bei Betaflight weder
  eine Live-Position noch GPS-Tempo oder den Höhenersatz `GAlt` an. In der
  Sensorliste bleiben die gemeldeten Werte sichtbar. Ohne separate
  Fixinformation steht bei der GPS-Quelle **Fix unbestätigt**. Weder
  Satellitenzahl noch Nullkoordinaten belegen einen Fix. Auf TX15 und GX12 stand
  bei `0.000000, 0.000000` entsprechend **Fix unbestätigt**. Ein gültiger
  `Alt`-Wert hat weiter Vorrang.
  `GAlt` bedeutet nicht automatisch Höhe über Home.
  [GX12-Flugwerte ohne bestätigten Fix](images/screenshots/apmon-sw-gx12-flight-betaflight-no-gps-fix-de-v1.3.1-2026-11-27-160154.png).
- **Diagnose:** Der [Einrichtungscheck](#einrichtungscheck-für-telemetriequellen)
  schlägt einen nächsten Schritt vor. Fehlt nur eine optionale Quelle wie `Alt`,
  bedeutet das keinen Ausfall der FC-Telemetrie. FC-Meldungen, bestätigter
  Armed-Status, Armed-Bilanz und EKF-Verlauf sind in diesem Profil nicht verfügbar. Auf SW
  fasst die Diagnose FC-Status und -Text unter **Nur mit ArduPilot** zusammen.

| TX15 COLOR: Übersicht | TX16S MK3 COLOR: Lage-HUD |
| --- | --- |
| ![APMon 1.5.0 mit Betaflight auf der TX15: GPS WAIT, Akkudaten und Linkqualität](images/screenshots/apmon-color-tx15-overview-betaflight-gps-wait-cell-average-de-v1.5.0-2026-12-01-125545.png) | ![APMon 1.5.2 Betaflight-HUD auf der TX16S MK3 mit Akkuwerten links sowie GPS und Linkqualität rechts](images/screenshots/apmon-color-tx16s-mk3-hud-betaflight-cell-average-de-v1.5.2-2026-12-01-175812.png) |

Auf der GX12: [Übersicht](images/screenshots/apmon-sw-gx12-overview-de-v1.1.0-2026-11-26-210700.png),
[Flugwerte](images/screenshots/apmon-sw-gx12-flight-de-v1.1.0-2026-11-26-210702.png)
und [HUD](images/screenshots/apmon-sw-gx12-hud-level-de-v1.1.0-2026-11-26-210704.png).

### Betaflight-Armsperren

Am Boden mit abgenommenen Propellern andere Raw-CRSF-Werkzeuge schließen
und **Menü → Telemetrie-Diagnose → Armsperren → Abfrage starten** wählen.
APMon liest einmal `MSP_STATUS` über ELRS/CRSF. Der Decoder unterstützt
Betaflight 4.5.0–4.5.5 (MSP-API 1.46), 2025.12.1–2025.12.5 (1.47) und
2026.6.1–2026.6.2 (1.48). Andere Firmwareversionen werden nicht
ausgewertet. Mit dem Drehgeber oder auf COLOR per Touch durch die Gründe
blättern. Nach 10 Sekunden ist die Momentaufnahme veraltet. Sie wird weder
gespeichert noch exportiert. **FC meldet keine Armsperre** ist keine
Flugfreigabe. Ohne verwertbare Antwort bleibt der **Status nicht verfügbar**.
Beim CRSF-Bodentest auf der TX15 zeigte APMon 1.5.2 `THROTTLE` und `ANGLE`
gleichzeitig. Bei einer weiteren Abfrage stand
[**Keine Flugfreigabe** direkt unter **FC meldet keine Armsperre**](images/screenshots/apmon-color-tx15-arming-blocks-betaflight-none-reported-de-v1.5.2-2026-12-01-152338.png).
Auf der GX12 ließen sich beide Gründe durchblättern. Auch dort stand
[**Keine Flugfreigabe** direkt unter dem Ergebnis ohne gemeldete Sperre](images/screenshots/apmon-sw-gx12-arming-blocks-betaflight-none-reported-de-v1.5.2-2026-12-01-152855.png).

### Betaflight-Akkuspannung

Für die Standardquelle `RxBt` im Betaflight-Configurator per CLI
`get report_cell_voltage` prüfen. `OFF` steht für Packspannung, `ON` für
mittlere Zellspannung. In APMon das Profil **Betaflight** auswählen und bis
**Menü → Akku** unterhalb von **Flugcontroller** blättern. Auf COLOR zuerst
APMon im Vollbild öffnen. Vorschaubeispiele: [Boxer SW, 6S (1.5.2, Englisch)](images/screenshots/apmon-sw-boxer-battery-setup-betaflight-6s-preview-en-v1.5.2-2026-12-03-005644.png) · [TX15 COLOR, 3S (1.4.1)](images/screenshots/apmon-color-tx15-battery-setup-betaflight-3s-preview-de-v1.4.1-2026-11-30-122859.png).

1. **Spannungsart** (**FC** auf SW) antippen oder mit **ENTER** wechseln.
   **Packspannung vom FC** entspricht `OFF`, **Zellmittel vom FC** entspricht
   `ON`. Auf SW sind die Bezeichnungen kürzer. **Unbekannt** lässt den
   Messwert unverändert und zeigt den CLI-Befehl. Bei **Zellmittel vom FC**
   steht statt der Zellenzahl **Keine Berechnung nötig**. Bei einem Messwert
   über **5 V** empfiehlt APMon stattdessen, die Spannungsquelle zu prüfen.
   Das ist keine Akkuwarnung. Messwert und eingestellte Spannungsart bleiben
   unverändert.
2. Bei Packspannung optional **Zellenzahl** wählen. Mit dem Drehgeber oder
   auf COLOR mit **−/+** einstellen. **ENTER** oder ein Tipp zwischen den
   Tasten beendet die Bearbeitung. **Aus** deaktiviert die Berechnung.
3. **Speichern** übernimmt die Auswahl für das aktive EdgeTX-Modell. APMon
   zeigt die aktive Spannungsquelle und vor dem Speichern eine Vorschau des
   berechneten Zellmittels. Es ändert keine FC-Einstellungen.

Aus Packspannung in Volt und eingetragener Zellenzahl kann APMon das
Zellmittel für Übersicht und HUD berechnen. Ein gemeldetes Zellmittel wird
nicht erneut geteilt.
Keines der beiden Mittel misst die schwächste Zelle. Vorhandene
`betaflightBattery`-Einträge in `config.lua` gelten als Vorgabe, bis im
Menü gespeichert wird.

## Installation

### Paket auf die SD-Karte kopieren

1. Das zum Display passende Paket aus der Tabelle oben herunterladen.
2. Den Sender per USB im **SD-Karten-/Speichermodus** verbinden oder die
   SD-Karte in einen Kartenleser einsetzen.
3. Das ZIP **direkt im Stammverzeichnis der SD-Karte** entpacken. Bestehende
   Ordner zusammenführen und APMon-Dateien bei einem Update ersetzen.
4. Bei einem manuellen Update alte `.luac`-Dateien der aktualisierten
   APMon-Module entfernen. Das Deployment-Skript übernimmt diesen Schritt.
5. SD-Karte sauber auswerfen, USB trennen und den Sender neu starten.

Die Struktur auf der SD-Karte muss so aussehen:

```text
SCRIPTS/
├── APMON/
│   ├── armed_summary.lua
│   ├── config.lua
│   ├── core.lua
│   ├── diagnostics.lua
│   ├── i18n.lua
│   ├── mono_tools.lua      # nur im SW-Paket
│   ├── pass.lua
│   ├── project.lua
│   ├── VERSION
│   └── LICENSE.txt
├── TELEMETRY/             # nur im SW-Paket
│   ├── APMon.lua
│   └── APDiag.lua
└── TOOLS/                 # in beiden Paketen
    └── APMon.lua          # Start über SYS → Tools
WIDGETS/                   # nur im COLOR-Paket
└── APMon/
    ├── main.lua
    └── logo.png
```

**Keinen zusätzlichen Paketordner anlegen:**
`/SCRIPTS/TELEMETRY/APMon.lua` ist richtig,
`/APMon-SW/SCRIPTS/TELEMETRY/APMon.lua` ist falsch.

### Farbdisplay (COLOR): Widget hinzufügen

1. In der Hauptansicht das EdgeTX-Menü öffnen und **Screen settings /
   Bildschirmeinstellungen** auswählen.
2. Ein Layout mit einer großen Zone wählen. Die Standardansicht benötigt mindestens
   **440 × 252 Pixel**.
3. **Setup widgets / Widgets einrichten** öffnen, die Zone auswählen und
   **APMon** hinzufügen.
4. Mit RTN zur Hauptansicht zurückkehren.

Für eine kleinere Zone dasselbe **APMon**-Widget hinzufügen und in den
EdgeTX-Widget-Einstellungen **Display → Compact** wählen. **Standard** bleibt
die Voreinstellung. Kleine Kacheln zeigen Akkuspannung, RC-Linkqualität und
Flugmodus. Hohe Kacheln mit ausreichend Platz zeigen zusätzlich Strom und
verbrauchte mAh in eigenen Feldern. Siehe [Viertel- und Halbfenster nebeneinander auf der TX15 (Englisch)](images/screenshots/apmon-color-tx15-compact-tiles-betaflight-quarter-and-half-four-cards-en-v1.6.0-2026-12-07-104540.png).
Fehlende oder veraltete Werte erscheinen als `--`. Im Vollbild stehen wie gewohnt
Übersicht, HUD und Diagnose zur Verfügung. Beim Zurückgehen erscheint wieder
die Kachel. Wie gut kleine Zonen lesbar sind, hängt von Senderlayout und Schriftgrößen ab.

### Schwarzweißdisplay (SW): Telemetrieskript auswählen

1. Das gewünschte Modell öffnen.
2. Unter **Modell → Anzeige/Display** einen Telemetriebildschirm auf
   **Script → APMon** einstellen.
3. Die Telemetrieansicht öffnen.

### APMon über SYS → Tools starten

Beide Pakete, SW und COLOR, ergänzen **APMon** im EdgeTX-Menü **SYS → Tools**.
Zuerst das gewünschte Modell öffnen, dann unter **Tools** den Eintrag
**APMon** wählen. Dafür muss weder eine Telemetrieseite noch ein Widget
eingerichtet sein. **RTN** geht zurück und schließt das Tool auf der
Übersicht. Auf COLOR nutzt das Tool direkt die gesamte Anzeige, ohne in den
Vollbildmodus eines Widgets zu wechseln.

Diesen Einstieg für Tests am Boden verwenden, nicht im Flug. EdgeTX setzt
währenddessen andere Lua-Skripte aus, darunter auch Lua-Mischerskripte.
Das Tool startet mit eigenem Meldungsverlauf und eigener Armed-Bilanz. Für
die Erfassung im Hintergrund die Telemetrieseite des Modells auf SW oder
das Widget auf COLOR verwenden. Auf SW lädt EdgeTX die Lua-Skripte des
Modells nach dem Schließen neu. Der bisherige Meldungsverlauf und die
Armed-Bilanz der Telemetrieseite gehen dabei verloren. Änderungen an Sprache
und Uhr gelten im COLOR-Tool nur bis zum Schließen und ändern keine
Widget-Einstellungen.

<img src="images/screenshots/edgetx-sw-zorro-tools-en-2026-11-25-112609.png" width="384" alt="APMon in der englischen EdgeTX-Tools-Liste auf einer RadioMaster Zorro">

### Flugcontroller-Profil

Das gewünschte EdgeTX-Modell öffnen, dann im **APMon-Menü → Flugcontroller**
**ArduPilot** oder **Betaflight** auswählen. Mit **ENTER** oder per Touch
bestätigen. Ein Sternchen markiert die aktive Auswahl. APMon speichert sie
anhand des EdgeTX-Modelldateinamens als `fc-*.cfg` unter `/SCRIPTS/APMON/`.
SW-Telemetrieseite, COLOR-Widget und **SYS → Tools** nutzen dieselbe
Auswahl. Standard ist ArduPilot. APMon ändert dabei keine Einstellungen
in EdgeTX, ExpressLRS oder am Flight Controller.

Empfängereinstellungen, Sensorsuche und verfügbare Funktionen stehen unter
[Betaflight-Telemetrie über CRSF](#betaflight-telemetrie-über-crsf).

**Firmware erkennen:** Am Boden mit abgenommenen Propellern **Menü →
Flugcontroller → Firmware erkennen** öffnen. Andere Werkzeuge schließen,
die CRSF-Rohtelemetrie lesen. APMon sendet die reine Leseabfrage
`MSP_FC_VARIANT` über CRSF und achtet auf eine ausdrückliche
ArduPilot-Versionsmeldung zusammen mit dem FC-Status aus Passthrough.
Ein eindeutiges, unterstütztes Ergebnis wird für das aktive EdgeTX-Modell
gespeichert. Ohne Kennung, bei anderer Firmware oder widersprüchlichen
Daten bleibt die bisherige Auswahl erhalten. Über MAVLink kann während
der kurzen Abfrage die Versionsmeldung ausbleiben. Empfängt APMon
ArduPilot-Statuspakete, kann die Firmware aber nicht bestätigen, meldet es
den Empfang separat und lässt das Profil unverändert. Beim GX12-Test mit
APMon 1.6.0 kamen ArduPilot-Statuspakete an, während noch das Betaflight-Profil
ausgewählt war. Das bekannte Profil beibehalten oder manuell wählen. Die normale
Überwachung bleibt passiv. APMon ändert keine FC-Einstellungen.
[GX12: Status empfangen, Firmware unbestätigt, Profil unverändert (Englisch)](images/screenshots/apmon-sw-gx12-firmware-detect-ardupilot-status-only-profile-unchanged-en-v1.6.0-2026-12-07-111705.png) ·
[TX15: Betaflight erkannt, Profil gespeichert](images/screenshots/apmon-color-tx15-fc-profile-betaflight-detected-de-v1.5.0-2026-12-01-143334.png).

### Automatisches Deployment unter Linux

Python **3.9 oder neuer** sowie eine Lua-5.3-/5.4-Systembibliothek werden für
die lokalen Hilfsprogramme benötigt. Python läuft nur auf dem Computer.

Im Projektverzeichnis zuerst eine Vorschau anzeigen:

```bash
python3 deploy.py --display color
```

Anschließend genau den zum Display passenden Befehl ausführen:

```bash
python3 deploy.py --display color --apply
# oder
python3 deploy.py --display sw --apply
```

`--display` ist erforderlich. Die frühere `--radio`-Option von `deploy.py`
entfällt. Eine automatische Modellfreigabe findet nicht statt.
Das Skript erkennt eine eingebundene EdgeTX-SD-Karte anhand der Verzeichnisse
`MODELS`, `RADIO` und `SCRIPTS`. Bei mehreren Karten das Ziel angeben:

```bash
python3 deploy.py --display color --sd /run/media/USER/KARTE --apply
```

Mit `--apply` führt es die Tests aus, erzeugt beide ZIP-Pakete, kopiert die zum
Display passenden Lua-Dateien, prüft deren Inhalt und entfernt zugehörige alte
`.luac`-Dateien. **Es erstellt kein Backup.** Andere Anwendungen und
Modelldateien werden nicht verändert.

`config.lua` wird ebenfalls durch die Projektversion ersetzt. Eigene
Sensorzuordnungen deshalb vor einem Update in
[SD/SCRIPTS/APMON/config.lua](SD/SCRIPTS/APMON/config.lua) übernehmen.
Die gespeicherten SW-Einstellungen für Sprache und Uhr in `mono.cfg` bleiben erhalten.
Die Lizenz liegt in beiden ZIP-Paketen. Das direkte Deployment kopiert sie nicht.

### Screenshots importieren

Auf dem Sender mit der EdgeTX-Spezialfunktion **Screenshot** eine Aufnahme
machen und den Sender dann im USB-Speichermodus anschließen.
`import_screenshots.py` erkennt die SD-Karte wie `deploy.py`. Bei mehreren
Karten hilft `--sd PFAD`. Für Vorschau und Import wird Pillow ab 9.1
benötigt (`python3-pil` unter Debian), für die Dateiliste nicht.

```bash
python3 import_screenshots.py --list
python3 import_screenshots.py --display sw --radio gx12 --view overview --lang de --scale 4
python3 import_screenshots.py --display sw --radio gx12 --view overview --lang de --scale 4 --apply
```

Ohne Dateiauswahl übernimmt das Skript **alle neuen Aufnahmen** aus
`SCREENSHOTS`. Bereits importierte Aufnahmen erkennt es an Aufnahmezeit
und Bildinhalt, auch bei anderen Metadaten oder anderer Vergrößerung.
Die angegebene Ansicht und Sprache gelten für den ganzen Import. Bei
gemischten Aufnahmen die Dateien mit `--file NAME` auswählen. Die Option
kann für mehrere Aufnahmen mit gleichen Metadaten wiederholt werden.
Für das englische GX15-Menü beispielsweise
`--display color --radio gx15 --view menu --lang en` angeben. Falls auf dem
Sender eine andere Version als in [VERSION](VERSION) läuft, `--version` setzen.
Weitere Ansichten heißen `flight`, `language`, `messages` und `diagnostics`.

BMP- und PNG-Aufnahmen landen zum Beispiel als
`images/screenshots/apmon-sw-gx12-overview-de-v0.2.1-2026-11-20-090305-4x.png`
im Repository. Datum und Uhrzeit stammen aus dem EdgeTX-Dateinamen oder,
bei umbenannten Aufnahmen, aus der lokalen Dateiänderungszeit. Ohne
`--scale` bleiben die Originalmaße erhalten. Identische Importe werden
übersprungen, Namenskollisionen nummeriert. Standardmäßig bleibt die SD-Karte
unverändert.

Mit **`--erase-screenshots-on-radio`** zusätzlich zu `--apply` löscht das
Skript die ausgewählten Originale aus `SCREENSHOTS`, nachdem alle lokalen
Kopien geprüft wurden. Das gilt auch für passende Kopien aus einem früheren
Import. Mit `--file NAME` lässt sich die Auswahl begrenzen. Schlägt das
Konvertieren, Schreiben oder Prüfen fehl, beginnt das Skript nicht mit dem Löschen.

## Bedienung

### Farbdisplay / COLOR

Eine Gesamtansicht zeigt links Flugmodus, Motoren, Akku, RC-Linkqualität,
GPS-Fix, Satelliten und die letzte EKF-Umschaltmeldung. Rechts stehen Höhe,
Fluglage, horizontales GPS-Tempo, Richtung und Steigen. Die letzte FC-Meldung
erscheint unten mit Altersangabe. Langer Text wird auf die verfügbare Breite
gekürzt.

- **Vollbild öffnen:** In EdgeTX 2.12.5 für den Bildschirm das Layout
  **App mode** wählen und APMon als einziges Widget zuweisen. Auf diesem
  Bildschirm führt ein langer Druck auf **ENTER** direkt ins Vollbild.
  In einem normalen Layout führt das Widget-Kontextmenü über **Vollbild**
  dorthin. EdgeTX steuert den Modus und erlaubt einem Lua-Widget keinen
  automatischen Vollbildstart. Im Vollbild auf **Menü** tippen oder
  **ENTER** drücken, um das Projektmenü zu öffnen.
- Unter **APMon** steht **ArduPilot Telemetry Monitor for EdgeTX radios**.
  Darunter stehen die GitHub-Adresse und die installierte APMon-Version.
  **Sprache** und **FC-Meldungen** lassen sich per Touch oder mit Drehgeber
  und **ENTER** öffnen. **RTN** geht eine Ebene zurück. **RTN** lang gedrückt
  verlässt das Vollbild.
- Die Sprachwahl im APMon-Menü gilt für dieses Widget in der aktuellen
  Sitzung. Für die dauerhafte Einstellung in den EdgeTX-Bildschirmeinstellungen
  unter **Widgets einrichten** die **Widget-Einstellungen → Language** öffnen.
- **Menü → Uhr** schaltet die größere Senderuhr mittig in der Kopfzeile des
  Dashboards für die aktuelle Sitzung ein oder aus. Den dauerhaften Standard
  pro Widget legt **Widget-Einstellungen → Clock** fest.

### Schwarzweißdisplay / SW

| Ansicht | Inhalt |
| --- | --- |
| Übersicht | Flugmodus und Armed links, darunter Akkustrom, Restladung, Verbrauch, RC-Linkqualität, GPS-Fix mit Satellitenzahl und letzte EKF-Umschaltmeldung |
| Flugwerte | Höhe groß links, darunter horizontales GPS-Tempo, Steigen, Roll, Pitch und Yaw mit Himmelsrichtung |
| [HUD](#hud) | Künstlicher Horizont mit Roll- und Nickwinkel auf Seite 3 |

Die **Akkuspannung in Volt steht in der Übersicht und bei den Flugwerten oben rechts**.
Ohne gültigen Wert zeigt das Feld `--`.

- **Drehgeber, Plus/Minus oder NEXT/PREV:** Seite manuell wechseln.
- **ENTER / Drehgeber drücken:** Menü mit Projekttitel, GitHub-Adresse und
  installierter APMon-Version öffnen.
- Unter **Sprache** zwischen **Deutsch** und **English** wählen. **FC-Meldungen**
  öffnet den Verlauf. Mit **Uhr: Aus/An** direkt darunter und **ENTER** lässt
  sich die Uhr umschalten. Sie steht auf allen drei Telemetrieseiten
  links neben der Seitennummer. **RTN** geht eine Ebene zurück.

Sprache und Uhr werden in `/SCRIPTS/APMON/mono.cfg` gespeichert und gelten
für alle Modelle dieser SD-Karte. Bei einem Schreibfehler erscheint ein Hinweis.
Die Änderung bleibt für die aktuelle Sitzung aktiv.

Für das kleine Display werden kurze Labels verwendet:

| Label | Bedeutung |
| --- | --- |
| Akku / Strom | Akkuspannung (V) / Akkustrom (A) |
| Rest / Left | Restladung laut FC |
| Verbr. / Used | verbrauchte mAh |
| LQ | RC-Linkqualität |
| GAlt | Höhe aus dem gleichnamigen Sensor |
| GPS | Fix und Satellitenzahl auf der Übersicht (z. B. `3D/12`), horizontales GPS-Tempo auf der Flugseite |
| Vario / Climb | Steigen |
| Dir | Himmelsrichtung aus Yaw, falls sie nicht neben dem Winkel Platz findet |
| EKF | letzte EKF-Umschaltmeldung, z. B. `2/30s` = Set 2 vor 30 Sekunden gemeldet |

### HUD

Auf SW den Drehgeber von der **Übersicht** über **Flugwerte** bis zum **HUD**
nach rechts drehen. Auf COLOR das Widget im Vollbild öffnen und von der
Hauptansicht (**1/2**) nach rechts zum HUD (**2/2**) drehen. Nach links gelangt
man zurück. **ENTER**
öffnet auf beiden Displays weiterhin das Projektmenü.

Das HUD zeigt ein festes Flugzeugsymbol, einen beweglichen Horizont und
Nickmarken. Daneben stehen Akkuspannung, Strom, RC-Linkqualität, der letzte
EKF-Quellensatz, GPS-Fixtyp und Satellitenzahl. Die Kopfzeile zeigt die Uhr
nur, wenn sie auf der Hauptseite eingeschaltet ist.
Das HUD nutzt Roll- und Nickdaten der konfigurierten EdgeTX-Sensoren
(standardmäßig `Roll` und `Ptch`). Die Werte müssen nicht gleichzeitig
eintreffen. Das HUD überbrückt pro Achse Lücken von bis zu einer Sekunde,
solange EdgeTX die Quelle noch als aktuell meldet. Bei einem längeren
Ausfall oder einem ungültigen Wert bleibt die letzte vollständige Lage
mit dem Hinweis **HOLD** stehen. Wurde noch keine vollständige Lage
empfangen, erscheint kein Horizont. Die übrigen Sensorwerte werden weiter
aktualisiert und stehen auf SW in zwei Zeilen unter dem Horizont. Auf COLOR
werden die Werte neben dem Horizont größer dargestellt, wenn der Platz
ausreicht. Das HUD ist kein primäres Fluginstrument.

| GX12 mit v1.0.0: Live-HUD | Eingefrorener Horizont mit HOLD |
| --- | --- |
| <img src="images/screenshots/apmon-sw-gx12-hud-level-de-v1.0.0-2026-11-23-105925.png" width="384" alt="HUD auf der GX12 mit fast waagerechtem Horizont und zwei Zeilen Telemetriewerten"> | <img src="images/screenshots/apmon-sw-gx12-hud-hold-de-v1.0.0-2026-11-23-105932.png" width="384" alt="HUD auf der GX12 mit HOLD und eingefrorenem Nickwinkel von elf Grad"> |

[HOLD bei fast waagerechter Lage](images/screenshots/apmon-sw-gx12-hud-hold-de-v1.0.0-2026-11-23-105929.png).

| GX15 mit v1.0.0: HUD in Schräglage | HUD bei annähernd waagerechter Lage |
| --- | --- |
| ![HUD auf der GX15 mit geneigtem Horizont, Seitennummer 2/2 und vergrößerten Telemetriewerten](images/screenshots/apmon-color-gx15-hud-de-v1.0.0-2026-11-23-111021.png) | ![HUD auf der GX15 mit fast waagerechtem Horizont und daneben angeordneten Telemetriewerten](images/screenshots/apmon-color-gx15-hud-level-de-v1.0.0-2026-11-23-111012.png) |

| TX16S MK3 mit v1.5.2: ArduPilot-HUD mit 3D-Fix (Englisch) | Eingefrorener Horizont mit HOLD (v1.0.0) |
| --- | --- |
| ![ArduPilot-HUD auf der TX16S MK3 mit bestätigtem 3D-Fix, acht Satelliten und EKF-Quellensatz 1](images/screenshots/apmon-color-tx16s-mk3-hud-ardupilot-3d-fix-en-v1.5.2-2026-12-04-151634.png) | ![HUD auf der TX16S MK3 mit HOLD und einem eingefrorenen waagerechten Horizont](images/screenshots/apmon-color-tx16s-mk3-hud-hold-de-v1.0.0-2026-11-23-111731.png) |

### Senderuhr und FC-Meldungsverlauf

Die Uhr ist standardmäßig aus. Sie zeigt die EdgeTX-Senderzeit im 24-Stunden-Format
`HH:MM` auch ohne Verbindung zum Modell und unabhängig vom Kalenderdatum.
Wenn EdgeTX keine gültige Stunde oder Minute liefert, erscheint `--:--`.

**FC-Meldungen** zeigt eine Liste mit den neuesten Einträgen zuerst. Mit dem
Drehgeber oder **NEXT/PREV** blättern, auf COLOR auch mit **Ältere/Neuere**.
**ENTER** oder ein Tipp auf die Zeile (COLOR) öffnet den vollständigen Text
mit Schweregrad, Alter seit dem letzten Empfang und ggf. Wiederholungszähler
(`x3`). **RTN** führt zurück zur Liste. `S4` bedeutet MAVLink-Schweregrad 4.

Auf COLOR öffnet **Letzte FC-Warnung** unten rechts in der Vollbildübersicht
die jüngste noch im Verlauf gespeicherte Warnung oder Fehlermeldung (S0–S4).
Die Schaltfläche erscheint nur, wenn eine solche Meldung vorhanden ist.
**Zurück** oder **RTN** führt direkt zur Übersicht, ohne den Meldungsfilter
zu ändern.

| Letzte FC-Warnung auf der GX15 | Letzte FC-Warnung auf der TX16S MK3 |
| --- | --- |
| ![Warnungsdetails auf der GX15 mit Schweregrad, Alter und Wiederholungszahl](images/screenshots/apmon-color-gx15-last-fc-warning-de-v0.9.0-2026-11-23-091305.png) | ![Warnungsdetails auf der TX16S MK3 mit Schweregrad 4 und Alter der Meldung](images/screenshots/apmon-color-tx16s-mk3-last-fc-warning-de-v0.9.0-2026-11-23-092237.png) |

[Dieselbe Warnung in der Telemetrie-Diagnose](images/screenshots/apmon-color-gx15-diagnostics-de-v0.9.0-2026-11-23-091232.png).

Über **Filter: Alle** zwischen allen Meldungen und **Warnungen & Fehler**
wechseln. Mit dem Drehgeber oder **PREV** von der neuesten Zeile zum Filter
navigieren und **ENTER** drücken. Auf COLOR lässt sich der Filter direkt
antippen. Der Filter zeigt Schweregrade **S0 bis S4** und blendet andere
Meldungen nur aus.

| GX12 mit v0.6.0: Alle Meldungen | GX12 mit v0.6.0: Warnungen |
| --- | --- |
| <img src="images/screenshots/apmon-sw-gx12-messages-de-v0.6.0-2026-11-22-172713.png" width="384" alt="GX12-Meldungsliste mit dem Filter Alle und Armed-Markierungen"> | <img src="images/screenshots/apmon-sw-gx12-messages-de-v0.6.0-2026-11-22-172715.png" width="384" alt="GX12-Meldungsliste mit aktivem Warnungsfilter und weiterhin sichtbaren Armed-Markierungen"> |

| GX15 mit v0.6.0: Alle Meldungen | GX15 mit v0.6.0: Warnungen & Fehler |
| --- | --- |
| ![FC-Meldungsliste mit informativen Meldungen und Warnungen](images/screenshots/apmon-color-gx15-messages-de-v0.6.0-2026-11-22-183811.png) | ![FC-Meldungsliste mit aktivem Warnungsfilter](images/screenshots/apmon-color-gx15-messages-de-v0.6.0-2026-11-22-183813.png) |

Bestätigte Wechsel im FC-Status erscheinen als **`[ARMED]`** und
**`[DISARMED]`**. Die Markierungen bleiben auch im Warnungsfilter sichtbar.
Der erste empfangene Zustand, auch nach einer Lücke im FC-Status, erzeugt
keine Markierung. Die Übergänge werden nicht aus Schalterstellungen abgeleitet.
Der Verlauf hält **12 Meldungen und 4 Markierungen auf SW** bzw.
**32 Meldungen und 8 Markierungen auf COLOR** im Arbeitsspeicher. Markierungen
verdrängen keine Meldungen. Beim Neuladen wird der Verlauf geleert.

| TX16S MK3 mit v0.6.0: Alle Meldungen | TX16S MK3 mit v0.6.0: Warnungen & Fehler |
| --- | --- |
| ![FC-Meldungsliste mit informativen Meldungen und Warnungen](images/screenshots/apmon-color-tx16s-mk3-messages-de-v0.6.0-2026-11-22-185737.png) | ![FC-Meldungsliste mit aktivem Warnungsfilter](images/screenshots/apmon-color-tx16s-mk3-messages-de-v0.6.0-2026-11-22-185739.png) |

[Armed-Markierungen bei aktivem Warnungsfilter (v0.5.0)](images/screenshots/apmon-color-tx16s-mk3-messages-de-v0.5.0-2026-11-22-113025.png)

### GPS-Details

Im Projektmenü **GPS-Details** öffnen. Auf SW passen fünf Einträge gleichzeitig
auf den Bildschirm. Für **GPS-Details** hinter **Letzte Armed-Phase**
weiterdrehen und **ENTER** drücken. Auf COLOR lässt sich der Eintrag auch
antippen, sobald er sichtbar ist.

| GX12 (SW) | GX15 (COLOR) |
| --- | --- |
| <img src="images/screenshots/apmon-sw-gx12-gps-de-v0.6.0-2026-11-22-184742.png" width="384" alt="GPS-Details auf der GX12 mit Live-Position, 3D-Fix, elf Satelliten und GPS-Kurs"> | ![GPS-Details auf der GX15 mit Live-Position, 3D-Fix, elf Satelliten und GPS-Kurs](images/screenshots/apmon-color-gx15-gps-de-v0.6.0-2026-11-22-185053.png) |

**TX16S MK3 (COLOR, 800 × 480):**

![GPS-Details auf der TX16S MK3 mit Live-Position, 3D-Fix, elf Satelliten und GPS-Kurs](images/screenshots/apmon-color-tx16s-mk3-gps-de-v0.6.0-2026-11-22-185732.png)

*Alle drei Sender verwenden APMon 0.6.0. Die Koordinaten sind in den Screenshots abgedeckt.*

[RadioMaster Zorro mit APMon v1.0.0: GPS-Details mit abgedeckten Koordinaten](images/screenshots/apmon-sw-zorro-gps-masked-de-v1.0.0-2026-11-25-204300.png).

Die Koordinaten erscheinen in Dezimalgrad. Für **Live** braucht APMon einen
frischen, gültigen `GPS`-Wert und einen bestätigten Positionsfix. Damit die
Anzeige zwischen Updates nicht flackert, bleibt **Live** bis zu 1,5 Sekunden
nach dem letzten frischen Wert stehen, solange der GPS-Wert gültig und der
Fix bestätigt bleibt. ArduPilot-Passthrough meldet den Fixtyp (2D, 3D, DGPS,
RTK float oder RTK fix). Ein konfigurierter, überprüfter `gpsfix`-Sensor kann
einen Fix ohne Typangabe bestätigen. APMon leitet keinen Fix aus den
Koordinaten oder der Satellitenzahl ab. Bei einer Live-Position bleibt der
letzte frische Wert von `Sats` und `Hdg` jeweils bis zu 1,5 Sekunden sichtbar.
Ungültige, fehlende oder zu alte Werte erscheinen als `--`. `Hdg` bezeichnet
den GPS-Kurs über Grund, nicht die Ausrichtung des Modells (Yaw).

Wenn Positionsdaten oder Fixbestätigung ausfallen, kennzeichnet **Nicht live**
die letzten bestätigten Koordinaten und zeigt, wie lange sie nicht mehr live
gesehen wurden. Bis zur ersten bestätigten Position steht dort `--`.
Die Position bleibt nur im Arbeitsspeicher und verschwindet beim Neuladen
von APMon. Sie wird nicht auf die SD-Karte geschrieben. Einen Home-Pfeil
gibt es nicht.

### Telemetrie-Diagnose

Im Projektmenü **Telemetrie-Diagnose** öffnen. Auf SW ist der Eintrag unter
**Uhr** sichtbar. Auf COLOR lässt er sich auch
antippen. Die Übersicht trennt RC-Linkqualität, EdgeTX-Sensoren, FC-Statuspakete
und FC-Textmeldungen. Nur ein ArduPilot-Statuspaket aktualisiert das Alter des
FC-Status. Neue GPS-Daten oder Textmeldungen ersetzen kein Statuspaket.

Unter **Sensoren** stehen Name, Zustand und der zuletzt von APMon akzeptierte
Wert des jeweiligen Sensors. Auf COLOR heißt die rechte Spalte **Status**.
**NEXT/PREV** oder der Drehgeber blättern. Auf COLOR geht das auch per Touch.
Ein alter Wert bleibt nach einem Ausfall nur
als letzter Wert sichtbar und wird nicht als Live-Wert übernommen. Nicht
konfigurierte Sensoren zählen nicht mit. Die Werte sind keine Flugfreigabe.

| GX15 mit v0.9.0: Telemetrie-Diagnose | Sensorliste |
| --- | --- |
| ![Telemetrie-Diagnose mit RC-Link, Sensorzustand, FC-Status und Schaltflächen für Bericht und Einrichtungscheck](images/screenshots/apmon-color-gx15-diagnostics-de-v0.9.0-2026-11-23-091209.png) | ![Sensorliste mit letzten Werten und Gültigkeitsstatus für Roll, Satellitenzahl, Bodengeschwindigkeit, Kapazität, Empfängerspannung und Gierwinkel](images/screenshots/apmon-color-gx15-sensors-de-v0.9.0-2026-11-23-091214.png) |

| GX12 mit v0.9.0: Telemetrie-Diagnose | Sensordetails |
| --- | --- |
| <img src="images/screenshots/apmon-sw-gx12-diagnostics-de-v0.9.0-2026-11-23-091757.png" width="384" alt="Telemetrie-Diagnose auf der GX12 mit ausgewähltem Eintrag Sensoren"> | <img src="images/screenshots/apmon-sw-gx12-sensors-de-v0.9.0-2026-11-23-091803.png" width="384" alt="Sensordetails für Hdg mit dem letzten gültigen GPS-Kurs von 57 Grad"> |

| TX16S MK3 mit ArduPilot (v1.5.2): Telemetrie-Diagnose (Englisch) | Sensorliste (Englisch) |
| --- | --- |
| ![Telemetrie-Diagnose auf der TX16S MK3 mit gültigem FC-Passthrough ohne empfangenen FC-Text und fehlendem optionalen Sensor Alt](images/screenshots/apmon-color-tx16s-mk3-diagnostics-ardupilot-valid-passthrough-no-fc-text-en-v1.5.2-2026-12-04-152327.png) | ![Sensorliste auf der TX16S MK3 mit Statusspalte und bestätigtem GPS-Fix. Die Koordinaten sind geschwärzt.](images/screenshots/apmon-color-tx16s-mk3-sensors-ardupilot-3d-fix-redacted-en-v1.5.2-2026-12-04-151650.png) |

[Telemetrie-Diagnose auf der TX16S MK3 mit gültigem FC-Status und separater FC-Warnung](images/screenshots/apmon-color-tx16s-mk3-diagnostics-de-v0.9.0-2026-11-23-092353.png).

### Einrichtungscheck für Telemetriequellen

**Projektmenü → Telemetrie-Diagnose → Einrichtungscheck** öffnen. Seite
**1/9** zeigt das aktive Profil, den ersten relevanten Befund und den
**nächsten Schritt**. Sind nur Funkwerte und keine akzeptierten FC-Sensorwerte
vorhanden, verweist APMon auf die EdgeTX-Sensorliste. Fehlende Lagewerte
führen zur Prüfung von Roll und Nick. Fehlt bei Betaflight nur die
GPS-Bestätigung, bleibt **Basiswerte vorhanden** der Befund. Die Fixquelle
nur prüfen, wenn Live-GPS benötigt wird. Die Hinweise sind Prüfschritte,
keine Aussagen zur Ursache. Siehe [GX12-Beispiel aus 1.3.0](https://github.com/christianbaun/APMon-EdgeTX/wiki/Betaflight-CRSF-DE#3-werte-richtig-einordnen)
im Wiki.

| GX15 COLOR: Betaflight ohne FC-Sensorwerte | GX12 S/W: ArduPilot mit Basiswerten |
| --- | --- |
| ![Englischer Einrichtungscheck auf der GX15 mit Hinweis auf die EdgeTX-Sensorliste](images/screenshots/apmon-color-gx15-setup-check-next-step-betaflight-en-v1.2.0-2026-11-27-120319.png) | <img src="images/screenshots/apmon-sw-gx12-setup-check-next-step-ardupilot-en-v1.2.0-2026-11-27-121736.png" width="384" alt="Englischer Einrichtungscheck auf der GX12 mit vorhandenen ArduPilot-Basiswerten und Hinweis auf die Detailseiten"> |

[ArduPilot-Einrichtungscheck auf der TX16S MK3 (800 × 480, englische Oberfläche)](images/screenshots/apmon-color-tx16s-mk3-setup-check-next-step-ardupilot-en-v1.2.0-2026-11-27-122512.png).

Auf SW mit dem Drehgeber oder **NEXT/PREV** zu den acht Detailseiten
blättern, auf COLOR auch per **Vorige/Weitere**. Der Check prüft RC-Linkqualität, FC-Status,
GPS-Koordinaten, GPS-Fixtyp, Akkuspannung, Strom und mAh-Zähler. Er zeigt
Quelle und Status sowie bei Bedarf einen Hinweis zum nächsten Schritt.
Ist eine GPS-Quelle erkannt, ohne dass EdgeTX die Aktualität ihres Werts
meldet, steht dort **Status unbekannt**. **EdgeTX-Version prüfen** erscheint
nur, wenn die benötigte API fehlt.
So können GPS-Koordinaten gültig sein, obwohl noch kein Fixtyp empfangen
wurde. Der Fixtyp-Check wertet ArduPilot-Passthrough aus und leitet keinen
Fix aus Koordinaten oder Satellitenzahl ab. Der Check ändert keine
Sender- oder FC-Einstellungen und ist keine Flugfreigabe.

Ab v1.0.0 zeigt der Check zusätzlich die Namen aus
`config.lua` in Suchreihenfolge und unterscheidet erkannte von tatsächlich
verwendeten Quellen. Auf SW können lange Aliaslisten gekürzt sein.
**Relative Höhe** prüft die ausdrückliche Zuordnung für die Armed-Bilanz.
`relativeAltitudeSensor` erst setzen, wenn die Quelle nachweislich die Höhe
über Home liefert. APMon übernimmt dafür nicht automatisch die GPS-Höhe.

| GX12: 3D-Fix | GX15: Warten auf GPS-Fix |
| --- | --- |
| <img src="images/screenshots/apmon-sw-gx12-setup-check-de-v0.9.0-2026-11-23-091818.png" width="384" alt="Einrichtungscheck auf der GX12 mit 3D-Fix über ELRS MAVLink"> | ![Einrichtungscheck auf der GX15 mit dem Hinweis Auf GPS-Fix warten](images/screenshots/apmon-color-gx15-setup-check-de-v0.9.0-2026-11-23-091228.png) |

[RC-Link-Check auf der GX12 mit gültiger Quelle RQly](images/screenshots/apmon-sw-gx12-setup-check-rc-link-de-v0.9.0-2026-11-23-091815.png).

| RadioMaster Zorro mit v1.0.0: Telemetrie-Diagnose | Einrichtungscheck für Akkuspannung |
| --- | --- |
| <img src="images/screenshots/apmon-sw-zorro-diagnostics-de-v1.0.0-2026-11-25-204248.png" width="384" alt="Diagnose auf der Zorro mit 15 von 16 gültigen Sensoren und aktuellem FC-Status"> | <img src="images/screenshots/apmon-sw-zorro-setup-check-voltage-de-v1.0.0-2026-11-25-204255.png" width="384" alt="Einrichtungscheck auf der Zorro mit RxBt als konfigurierter und akzeptierter Spannungsquelle"> |
Auf der TX16S MK3: [RC-Link über RQly](images/screenshots/apmon-color-tx16s-mk3-setup-check-rc-link-de-v0.9.0-2026-11-23-092348.png)
und [gültiger FC-Status über ELRS MAVLink](images/screenshots/apmon-color-tx16s-mk3-setup-check-fc-status-de-v0.9.0-2026-11-23-092350.png).

### Diagnosebericht

**Projektmenü → Telemetrie-Diagnose → Bericht speichern** öffnen. Auf SW
mit dem Drehgeber und **ENTER** bedienen, auf COLOR auch per Touch. Mit
**Ohne FC-Klartext** bestätigen, um `/APMon-report.txt` auf die SD-Karte zu
schreiben. Der neue Bericht ersetzt den alten. APMon zeigt den Dateipfad
oder einen Schreibfehler an.

| GX15 mit v0.9.0: Speichern bestätigen | Bericht gespeichert |
| --- | --- |
| ![Bestätigungsdialog für den Diagnosebericht mit ausgewählter Option Ohne FC-Klartext](images/screenshots/apmon-color-gx15-report-confirm-de-v0.9.0-2026-11-23-091217.png) | ![Diagnosebericht unter /APMon-report.txt gespeichert](images/screenshots/apmon-color-gx15-report-saved-de-v0.9.0-2026-11-23-091223.png) |

| GX12 mit v0.9.0: Speichern bestätigen | Bericht gespeichert |
| --- | --- |
| <img src="images/screenshots/apmon-sw-gx12-report-confirm-de-v0.9.0-2026-11-23-091806.png" width="384" alt="Bestätigungsdialog auf der GX12 mit ausgewählter Option Ohne FC-Klartext"> | <img src="images/screenshots/apmon-sw-gx12-report-saved-de-v0.9.0-2026-11-23-091812.png" width="384" alt="Bestätigung auf der GX12, dass /APMon-report.txt gespeichert wurde"> |

Auf der TX16S MK3: [Menüpunkt Bericht speichern](images/screenshots/apmon-color-tx16s-mk3-diagnostics-de-v0.9.0-2026-11-23-092345.png),
[Bestätigung ohne FC-Klartext](images/screenshots/apmon-color-tx16s-mk3-report-confirm-de-v0.9.0-2026-11-23-092341.png)
und [erfolgreicher Export](images/screenshots/apmon-color-tx16s-mk3-report-saved-de-v0.9.0-2026-11-23-092343.png).

Der Bericht enthält APMon- und EdgeTX-Version, konfigurierte und erkannte
Sensorquellen samt Gültigkeitsstatus, den FC-Status mit Alter sowie
Schweregrad, Alter und Wiederholungszahl von bis zu acht letzten
FC-Meldungen. **Senderzeit** ist das lokale Datum und die Uhrzeit beim
Bestätigen (`JJJJ-MM-TT HH:MM:SS`). Liefert der Sender kein gültiges Datum
mit Uhrzeit im Bereich 2020–2099, steht dort **Nicht verfügbar**. Ein
plausibler Zeitstempel garantiert keine korrekt gestellte Senderuhr.
Der Bericht enthält auch das letzte Ergebnis der Firmware-Erkennung für
das aktive Modell, falls es in der aktuellen APMon-Sitzung vorliegt. Das
Ergebnis bleibt im Arbeitsspeicher und wird beim Modellwechsel verworfen.
Der Export startet keine neue Abfrage und enthält keine Telemetrie-Rohframes.
Sensorwerte und GPS-Koordinaten aus Sensoren fehlen bewusst.
**Mit FC-Klartext** muss bei jedem Export ausdrücklich gewählt werden.
Meldungstexte können selbst Standortdaten enthalten. Den Bericht vor dem
Teilen prüfen. Es gibt keine Hintergrundaufzeichnung und keinen
automatischen Upload.

[Bestätigungsdialog auf der GX12 mit ausgewählter Option Mit FC-Klartext](images/screenshots/apmon-sw-gx12-report-confirm-fc-text-de-v0.9.0-2026-11-23-091807.png).

### Zusammenfassung nach dem Entarmen

Unter **Projektmenü → Letzte Armed-Phase** steht die letzte abgeschlossene
Bilanz. Auf SW über **Telemetrie-Diagnose** hinaus weiterblättern, auf COLOR
den Eintrag auswählen oder antippen. Die Ansicht öffnet sich beim Entarmen
nicht automatisch. Die Bilanz bleibt bis zum Neuladen von APMon im Speicher.

- **Armed-Zeit:** Dauer zwischen bestätigtem Armen und Entarmen, auch am
  Boden. Wurde der Start nicht beobachtet oder gab es eine Lücke im FC-Status,
  steht `--` statt einer Schätzung.
- **RC-LQ min.:** niedrigster frischer, gültiger `RQly`-Wert bei bestätigtem
  Armed-Status. Ohne gültigen Messwert erscheint `--`. Ein tatsächlich
  gemeldetes `0 %` bleibt `0 %`. Das Minimum wird getrennt von den
  FC-Datenlücken gezeigt und belegt keinen RC-Verbindungsabbruch.
- **Messwerte:** Niedrigste Akkuspannung und Spitzenstrom aus frischen
  Messungen während der Phase. Der Verbrauch ist die Differenz des
  mAh-Zählers aus Messungen nahe dem Start und Ende (jeweils höchstens drei
  Sekunden entfernt). Fehlen diese Werte, wechselt die Quelle oder sinkt
  der Zähler, bleibt der Verbrauch unbekannt.
- **Maximale relative Höhe:** Standardmäßig `--`. In
  [`config.lua`](SD/SCRIPTS/APMON/config.lua) `relativeAltitudeSensor` erst
  dann auf den exakten Sensornamen (z. B. `GAlt`) setzen, wenn der Bezug
  **relativ zu Home** für dieses Setup geprüft ist. Die Bilanz verwendet
  keine andere Höhenquelle als Ersatz und schätzt keinen Bodenabstand.

**Aufzeichnung vollständig** bezieht sich auf den aufgezeichneten Zeitraum
und die erwarteten Daten, nicht auf die Verfügbarkeit aller optionalen Werte.
Steht bei der relativen Höhe `--`, unterscheidet **Details** zwischen einer
nicht zugeordneten Quelle und einer zugeordneten Quelle ohne aufgezeichnete Werte.

Bei **Aufzeichnung unvollständig** zeigt **Details**, warum Werte fehlen. Beispielsweise
bedeutet **FC-Status fehlt 2x**, dass der FC-Status zweimal unterbrochen war.
**Stromsensor fehlt 1x** kennzeichnet einen Zeitraum, in dem der Stromsensor
nicht verfügbar war. Aufeinanderfolgende Ausfälle derselben Quelle zählen
als eine Lücke. APMon zählt die Lücken im FC-Status, bei Spannung, Strom,
mAh-Zähler und relativer Höhe getrennt. Die relative Höhe wird nur geprüft,
wenn sie konfiguriert ist. Ohne bestätigten Armed-Status ordnet APMon
einen Ausfall nicht einzelnen Sensoren zu. Auf SW bei angezeigter zweiter
Detailseite mit dem Drehgeber oder **NEXT/PREV** weiterblättern.

Bereits erfasste Messwerte bleiben sichtbar. Eine Datenlücke ist **kein Beleg
für einen RC-Verbindungsabbruch**. Ein Telemetrieausfall zählt nie als Entarmen.

| GX12 mit v0.7.0: Vollständige Bilanz | Details derselben Phase |
| --- | --- |
| <img src="images/screenshots/apmon-sw-gx12-summary-de-v0.7.0-2026-11-22-192623.png" width="384" alt="Vollständige Armed-Bilanz auf der GX12 mit fünf Sekunden Armed-Zeit"> | <img src="images/screenshots/apmon-sw-gx12-summary-details-de-v0.7.0-2026-11-22-192626.png" width="384" alt="Bilanzdetails ohne erfasste Lücken und ohne konfigurierte relative Höhenquelle"> |

| GX15 mit v0.7.0: Vollständige Bilanz | Details derselben Phase |
| --- | --- |
| ![Vollständige Armed-Bilanz auf der GX15 mit sieben Sekunden Armed-Zeit](images/screenshots/apmon-color-gx15-summary-de-v0.7.0-2026-11-22-193156.png) | ![Bilanzdetails ohne erfasste Lücken und ohne konfigurierte relative Höhenquelle](images/screenshots/apmon-color-gx15-summary-details-de-v0.7.0-2026-11-22-193157.png) |

| TX16S MK3 mit v1.6.0: Aufzeichnung vollständig (Englisch) | Details derselben Phase (Englisch) |
| --- | --- |
| ![Vollständige Aufzeichnung auf der TX16S MK3 mit 1 Minute 48 Sekunden Armed-Zeit und einem Strich bei der maximalen relativen Höhe](images/screenshots/apmon-color-tx16s-mk3-summary-ardupilot-recording-complete-en-v1.6.0-2026-12-07-101647.png) | ![Bilanzdetails mit dem Hinweis, dass keine relative Höhenquelle zugeordnet war](images/screenshots/apmon-color-tx16s-mk3-summary-details-ardupilot-relative-altitude-not-mapped-en-v1.6.0-2026-12-07-101653.png) |

## Sensoren konfigurieren

Die Zuordnung liegt in [config.lua](SD/SCRIPTS/APMON/config.lua).
Sie gilt gemeinsam für alle Modelle derselben SD-Karte. Vor Benutzung die
Werte und Einheiten mit der FC-Anzeige vergleichen.

| Anzeige | Standardquelle | Erwartete Einheit / Bedeutung |
| --- | --- | --- |
| Akku (Spannung) | `RxBt` | Spannung in V. Prüfen, dass der Sensor den Flugakku und nicht das BEC oder den Empfänger misst. |
| Akku (Strom) | `Curr` | A |
| Akku (Rest laut FC) | `Bat%` | Prozent laut FC, keine Schätzung aus der Spannung |
| Akku (Verbrauch) | `Capa` | verbrauchte mAh |
| Höhe | `Alt`, ersatzweise `GAlt` | Meter. Höhenbezug der Quelle beachten. |
| Steigen | `VSpd` | m/s |
| Horizontales GPS-Tempo | `GSpd` | km/h |
| Roll / Pitch / Yaw | `Roll` / `Ptch` / `Yaw` | CRSF-Standard: Radiant, von APMon in Grad umgerechnet |
| Satelliten | `Sats` | Anzahl, kein alleiniger Fixnachweis |
| GPS-Kurs | `Hdg` | Bewegungsrichtung in Grad, nicht zwingend Ausrichtung der Fahrzeugnase |
| Flugmodus | `FM` | FC-Modustext |
| RC-Linkqualität | `RQly` | Prozent empfangener Steuerpakete |
| GPS-Position | `GPS` | Tabelle mit `lat` und `lon` |

Die GPS-Position und der GPS-Kurs werden im Adapter ausgewertet, sind aber in
den aktuellen kompakten Hauptansichten nicht als eigene Felder enthalten.

Beispiel für eine umbenannte Spannungsquelle:

```lua
voltage = { names = { 'Flugakku' }, unit = 'V', decimals = 2, min = 0.1 },
```

`names` kann mehrere, der Reihe nach geprüfte Aliasnamen enthalten. Bei anderen
Einheiten `scale` anpassen: z. B. `3.6` für m/s → km/h oder `1`, wenn ein
Winkelsensor bereits Grad liefert. Die unveränderten CRSF-Winkelsensoren
verwenden `180 / math.pi` zur Umrechnung in Grad.

Nur echte Rückmeldesensoren zuordnen. Kanal- oder Schalterstellungen bestätigen
weder Armed noch einen aktiven EKF-Quellensatz oder eine VTX-Einstellung.

## Bedeutung und Gültigkeit der Daten

### Fehlende und veraltete Werte

`--` bedeutet: nicht empfangen, nicht zugeordnet, ungültiger Datentyp oder
veraltete Daten. Gültige Nullwerte bleiben erhalten.

| Datenquelle | Gültigkeit |
| --- | --- |
| EdgeTX-Sensoren | `isCurrent` von EdgeTX. In der Zielversion können letzte Werte bei Ausfall noch ungefähr 20 Sekunden sichtbar bleiben. |
| Passthrough: GPS-Fix und Armed | etwa 3 Sekunden nach dem letzten entsprechenden Paket |
| FC-Text und letzte EKF-Umschaltmeldung | Historische Meldung mit angezeigtem Alter, keine kontinuierliche Zustandsbestätigung |

`isFresh` wird nicht als Anzeigevoraussetzung verwendet: Sein kurzes Zeitfenster
würde langsam eintreffende, noch aktuelle Sensoren ausblenden. APMon bietet
keine unabhängige MAVLink-Heartbeat-Überwachung. Eine gute RC-Linkqualität
bestätigt weder vollständige FC-Telemetrie noch Flugbereitschaft.

### GPS, Höhe und Richtung

- GPS-Fix wird aus Passthrough gelesen, nicht aus Satellitenzahl oder Koordinaten geschätzt.
- „Ja“ bedeutet mindestens 2D-Fix. DGPS ist ein eigener unterstützter Fix-Typ.
- **GAlt** steht für *GPS Altitude*. Im normalen ELRS-4.1.0-MAVLink-Build wird
  dieser Sensor jedoch mit `GLOBAL_POSITION_INT.relative_alt` befüllt, also
  Höhe relativ Home. Ein Build mit `USE_MAVLINK_GPS_ALTITUDE` verwendet
  stattdessen die GPS-Höhe über Meeresspiegel. Die GUI benennt die Sensorquelle.
  Daraus darf kein Bodenabstand abgeleitet werden.
- Die Himmelsrichtung stammt aus Yaw. GPS-Kurs und Fahrzeugausrichtung sind
  unterschiedliche Größen, besonders im Stillstand.

### Flugmodus und EKF

`STAB`, `LOIT` und `GUID` werden als `STABILIZE`, `LOITER` und `GUIDED`
ausgeschrieben. Ein abschließendes Sternchen wird aus dem Modustext entfernt.
Armed/Disarmed wird separat aus der Rückmeldung gelesen.

„EKF zuletzt“ wertet ausschließlich die FC-Textmeldung
`Using EKF Source Set 1/2/3` aus. Eine alte Meldung beweist nicht, dass der
Quellensatz noch aktiv ist, insbesondere nach einem FC-Neustart.

## Fehlersuche

| Problem | Prüfung |
| --- | --- |
| APMon fehlt in der Auswahl | Paketstruktur prüfen und Sender neu starten. Tools: `/SCRIPTS/TOOLS/APMon.lua`. SW-Telemetrieseite: `/SCRIPTS/TELEMETRY/APMon.lua`. COLOR-Widget: `/WIDGETS/APMon/main.lua`. |
| Fehler beim Laden eines Moduls | Gesamtes passendes Paket installieren, nicht nur die Hauptdatei. Alte APMon-`.luac`-Dateien entfernen. |
| SW meldet `not enough memory` | Aktuelles SW-Paket vollständig installieren, alte APMon-`.luac`-Dateien entfernen und den Sender neu starten. Tritt die Meldung weiter auf, andere Lua-Skripte im Modell vorübergehend deaktivieren und erneut testen. |
| Nur Modus und RC-Linkqualität kommen an | Zuerst Werte in EdgeTX → Telemetrie prüfen. Fehlen sie dort ebenfalls, liegt das Problem vor APMon. |
| GPS-Fix / Armed bleiben unbekannt | ELRS-Version, MAVLink-Modus und Passthrough-Empfang prüfen. |
| Spracheinstellung fehlt im COLOR-Widget | Nach dem Update neu starten. Nötigenfalls das Widget entfernen und erneut hinzufügen. |
| SW meldet „Language not saved“ | Schreibzugriff und freien Platz auf der SD-Karte prüfen. |
| Meldung „waiting for home“ oder GPS-/AHRS-Abweichung | Bei einem FC- oder EKF-Problem die vollständige PreArm-Meldung mit einer GCS prüfen. APMon zeigt die Meldung nur an. |

### Telemetrie fehlt nach FC-Neustart

APMon fordert keine Nachrichtenraten an. Eine zuvor verbundene GCS kann
Nachrichtenintervalle für eine Sitzung angefragt haben. Nach einem Neustart
muss der FC die benötigten Daten selbstständig senden.

Für den zugehörigen MAVLink-Kanal empfiehlt die
[ExpressLRS-Anleitung](https://www.expresslrs.org/software/mavlink/#flight-controller-setup)
SR-/MAV-Nachrichtengruppen mit 1 Hz, ausgenommen `ADSB`, `PARAMS` und
`RAW_CTRL` mit 0. Die Zuordnung des SR-Index zum Empfängeranschluss prüfen.
Der SR-Index entspricht nicht zwingend der SERIAL-Nummer.
Nach der Konfiguration ohne angeschlossene GCS neu starten und prüfen.

### Andere Lua-Telemetrieprogramme

APMon liest über `crossfireTelemetryPop()` die CRSF-Lua-Warteschlange.
Andere Rohdatenleser, beispielsweise Yaapu oder das ELRS-Konfigurationstool,
können mit dieser Nutzung konkurrieren. Während der Nutzung und Fehlersuche
keine anderen Rohdatenleser parallel betreiben.

### APDiag

Das SW-Paket enthält das unabhängige Diagnoseskript **APDiag**. Es kann auf
einem freien Telemetriebildschirm ausgewählt werden und zeigt für ausgewählte
Sensoren den Rückgabewert von `getSourceValue()`, dessen Gültigkeitsflags sowie
`getValue()`. Plus/Minus bzw. NEXT/PREV wechseln den Sensor. APDiag sendet
keine Anfragen und ersetzt keine MAVLink-Diagnose.

## Entwicklung und Tests

### Projektstruktur

```text
SD/SCRIPTS/APMON/        Gemeinsamer Adapter, Passthrough, Konfiguration, Sprachen
SD/SCRIPTS/TELEMETRY/    Schwarzweiß-Anwendung und APDiag
SD/SCRIPTS/TOOLS/        Einstieg über SYS → Tools für beide Displaytypen
SD/WIDGETS/APMon/        Farbwidget
tests/                  Simulierte EdgeTX-APIs und Lua-Testläufe
deploy.py               Vorschau und Deployment auf eine eingebundene SD-Karte
package_sd.py           Erzeugung und Prüfung beider Installationspakete
LICENSE                 Apache License 2.0
```

### Quellcode-Header und Versionierung

Alle Lua- und Python-Dateien enthalten einen einheitlichen Kommentarheader mit
Dateipfad, Zweck, Projektversion, Aktualisierungsdatum, Autorenangabe,
Codex-CLI-Unterstützung und SPDX-Lizenzkennung `Apache-2.0`. Unter `Authors`
steht Christian Baun. Codex CLI wird separat als Entwicklungsunterstützung
aufgeführt. Das Datum beschreibt den dokumentierten Änderungsstand, nicht ein
nachträglich angenommenes Erstellungsdatum.

[VERSION](VERSION) ist die zentrale Projektversionsnummer. Beide SD-Pakete und
`deploy.py` übernehmen sie als `SCRIPTS/APMON/VERSION` für die Menüanzeige.
Bei einer neuen Projektversion die Versionsangaben in den Quellcode-Headern
und in beiden READMEs gemeinsam aktualisieren. Bei Dateiänderungen das jeweilige Headerdatum
anpassen. Vor der Veröffentlichung beide Pakete mit `python3 package_sd.py`
neu bauen, damit sie die aktuellen Header enthalten.

### Tests ausführen

Vom Projektverzeichnis aus:

```bash
python3 tests/run.py
python3 -m unittest discover -s tests -p 'test_*.py'
```

Der Runner nutzt eine installierte Lua-5.3-/5.4-Systembibliothek über `ctypes`.
Alternativ mit einem Lua-Interpreter:

```bash
lua tests/check.lua
```

Geprüft werden unter anderem fehlende Sensoren, gültige Nullwerte,
veraltete Daten, Anzeigegrenzen, beide Skript-Lebenszyklen, Navigation,
Sprachwahl, SW-Speicherung, Passthrough-Paketformate, GPS-Fix einschließlich
DGPS, Armed, FC-/EKF-Meldungen und deren Zeitablauf. Die Tests berücksichtigen
auch eine eingeschränkte Lua-Umgebung ohne String-Methoden und ohne
`table`-Bibliothek für die SW-Anwendung.

Die Python-Tests prüfen die Dateiauswahl nach Displaytyp, die Vorschau und den
Erhalt fremder Dateien sowie der gespeicherten Sprache beim Deployment.

Das sind **Simulationstests**, keine vollständige Hardwarequalifikation.
Schriften, Tastenereignisse, Speicher- und Laufzeitbudget sowie Funkintegration
müssen auf dem jeweiligen Sender geprüft werden.

### APMon-Host-Simulator und GIF-Demos

Der Simulator in [`simulate.py`](simulate.py) führt den echten APMon-Lua-Code
mit synthetischen Sensoren, Passthrough-Paketen und geskripteten Drehgeber-,
Tasten- und Touch-Eingaben aus. Er prüft Meldungsfilter, GPS-Position nach
einem Ausfall, Armed-Bilanz und Diagnosebericht ohne Koordinaten oder
FC-Klartext. Die simulierte SD-Karte bleibt im Arbeitsspeicher.

```bash
python3 simulate.py --check
python3 simulate.py
python3 simulate.py --profile sw-128x64 --profile color-480x320 --lang de
```

Standardmäßig prüft das Skript beide Sprachen auf SW mit 128 × 64 und
experimentell 212 × 64 sowie COLOR mit 440 × 252, 480 × 320 und 800 × 480.
Der erste Befehl prüft nur. Für GIFs sind zusätzlich Pillow und eine
Unicode-TrueType-Schrift wie DejaVu Sans nötig. Mit `--font` lässt sich eine
Schriftdatei angeben. Die GIFs landen standardmäßig im von Git ignorierten
Ordner `simulator-output/`. Mit `--output-dir` lässt sich ein anderer Ordner
wählen. Beschriftungen und Touch-Markierungen erklären die Bedienung.

Das ist eine Nachbildung der Lua-LCD-API, nicht der offizielle
EdgeTX-Simulator. Die GIFs sind keine echten Senderaufnahmen und kein
Nachweis für die Unterstützung neuer Sender oder Auflösungen.

### Pakete bauen

```bash
python3 package_sd.py
```

Nach erfolgreichen Tests werden ausschließlich `APMon-SW.zip` und
`APMon-COLOR.zip` erzeugt. Beide enthalten den vollständigen Lizenztext.
Ein Gesamtpaket wird nicht mehr gebaut.

### Weitere Sprachen ergänzen

Das Register `languages` in [i18n.lua](SD/SCRIPTS/APMON/i18n.lua) enthält
Sprachcode, Anzeigename, Übersetzungen und Himmelsrichtungen. Einen Eintrag
am Ende ergänzen, beispielsweise:

```lua
{ code = 'fr', name = 'Français',
  texts = {
    ['Flugmodus'] = 'Mode de vol',
    ['Satelliten'] = 'Satellites',
    ['FC-Meldung / vor %ds'] = 'Message FC / il y a %ds',
    -- Weitere Schlüssel aus dem Übersetzungskatalog übersetzen.
  },
  directions = { 'N', 'NE', 'E', 'SE', 'S', 'SO', 'O', 'NO' },
},
```

Die Auswahlmenüs entstehen automatisch aus dem Register. Fehlende Texte und
Himmelsrichtungen verwenden Englisch. Platzhalter wie `%ds` erhalten und
lange Texte auf beiden Displaytypen prüfen. Bestehende Einträge nicht
umsortieren: EdgeTX speichert die COLOR-Auswahl als Index und SW speichert den
Sprachcode. Empfangene FC-Meldungen bleiben in ihrer Originalsprache.

## Mitwirken

Fehlerberichte sollten Sender, EdgeTX-/ELRS-/ArduPilot-Version, Paketvariante,
Sensornamen und Einheiten sowie die genaue Meldung oder einen Screenshot
enthalten. Bei fehlenden Werten bitte angeben, ob sie bereits unter
EdgeTX → Telemetrie fehlen.

Beiträge als Pull Request einreichen und die Tests vorab ausführen.
Neue Telemetriequellen müssen Einheit, Bedeutung und Datenalter nachvollziehbar
behandeln. Ein fehlender Wert darf nicht durch einen erfundenen Zustand ersetzt
werden. Beiträge werden unter der Projektlizenz Apache-2.0 bereitgestellt.

### Referenzen

- [EdgeTX Lua-Dokumentation](https://luadoc.edgetx.org/)
- [EdgeTX 2.12.5: Lua-API](https://github.com/EdgeTX/edgetx/blob/v2.12.5/radio/src/lua/api_general.cpp)
- [EdgeTX 2.12.5: CRSF-Sensoren](https://github.com/EdgeTX/edgetx/blob/v2.12.5/radio/src/telemetry/crossfire.cpp)
- [ExpressLRS: MAVLink](https://www.expresslrs.org/software/mavlink/)
- [ELRS 4.1.0: MAVLink-Konverter](https://github.com/ExpressLRS/ExpressLRS/blob/4.1.0/src/lib/MAVLink/MAVLink.cpp)
- [ELRS 4.1.0: Passthrough-Feldkodierung](https://github.com/ExpressLRS/ExpressLRS/blob/4.1.0/src/lib/MAVLink/ardupilot_custom_telemetry.cpp)
- [MAVLink-Nachrichten und GPS-Fix-Typen](https://mavlink.io/en/messages/common.html)

## Lizenz

APMon wird unter der **Apache License, Version 2.0** veröffentlicht.
Der vollständige Lizenztext steht in [LICENSE](LICENSE).

EdgeTX, ExpressLRS und ArduPilot sind eigenständige Projekte mit eigenen
Lizenzen. Verlinkte Dokumentation und Protokollreferenzen werden dadurch
nicht unter die APMon-Lizenz gestellt.

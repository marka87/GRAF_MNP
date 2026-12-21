# Projektübergabe GRAF MNP / MIMOT NPA

Stand: 21.12.2026 · Version **1.3.0** (Git-Tag `v1.3.0`)

Dieses Dokument erklärt, was das Projekt ist, wie man es baut, flasht und bedient, was läuft und was offen ist.

> **Nur benutzen, nichts ändern?** Ordner `Auslieferung/v1.3.0/` öffnen und `LIESMICH.txt` lesen: `PC-Software\MnpControl.exe` läuft ohne Installation, `Flash.bat` flasht die Firmware. Wie das Paket neu erzeugt wird, steht in Abschnitt 4a.

---

## 1. Worum geht es?

Ein Prüfstand für Nadeln mit Drucksensor (Mimot). Eine Z-Achse mit Motor und Encoder fährt die Nadel auf ein Bauteil. Der Drucksensor erkennt die Berührung. Daraus misst das System:

- **Test A:** Dauertest der Z-Achse (Auf/Ab-Zyklen, verlorene Schritte).
- **Test B:** Dauertest „Bestücken“. Die Nadel setzt viele Male auf, dabei werden Aufsetzposition und Streuung gemessen. Davor laufen eine sanfte Antastung und die Aufnahme der Sensorkennlinie (Federweg, Spitzenspannung).
- **SNO:** Prüfung der Lichtschranke (Schaltschwellen oben/unten, Hysterese, Nadel-oben-Position).
- **Mimot-Prüfbericht:** Die PC-Software erstellt daraus einen abnahmefähigen Bericht als TXT und HTML mit allen Toleranzen.

Das System besteht aus zwei Teilen:

| Teil | Ordner | Was |
|---|---|---|
| Firmware | `Software/GRAF_MNPA/` | Läuft auf dem Controller-Board (STM32F746NGH, Cortex-M7) |
| PC-Software „MnpControl“ | `SW_WIN/MnpControl/` | Windows-Oberfläche (WPF, .NET 8), steuert über USB-Seriell |

Weitere Ordner:

| Ordner | Inhalt |
|---|---|
| `Elektronik/` | Schaltpläne und Layouts: Controller, Netzteil, Steckerbelegung (Altium Designer, siehe `DXPPreferences1.DXPPrf`) |
| `DOKU-STUFF/` | Dokumentation und Fotos |
| `Gantt/` | Projektplan (`MIMOT_NPA.gan` für GanttProject, außerdem als PDF) |
| `CLAUDE.md`, `AGENTS.md` | Regeln für KI-Assistenten. `CLAUDE.md` listet auch die **geschützten Kernfunktionen und Grenzwerte** und ist für Menschen ebenso lesenswert. |

---

## 2. Benötigte Software

| Zweck | Software | Hinweis |
|---|---|---|
| Firmware bauen, debuggen | **STM32CubeIDE 2.2.0** | Installiert unter `C:\ST\STM32CubeIDE_2.2.0\`. Enthält den Compiler (GNU Tools for STM32 14.3, `arm-none-eabi-gcc`), `make` und den STM32CubeProgrammer. |
| Pins und Takt ändern | STM32CubeMX (in der CubeIDE enthalten) | Datei `GRAF_MNPA.ioc` |
| Flashen | **STM32CubeProgrammer** (in der CubeIDE enthalten, v2.23) | Alternativ J-Link-Software von SEGGER |
| Debug-Adapter | **SEGGER J-Link** (Hardware) und J-Link-Treiber | Am SWD-Anschluss des Boards |
| PC-Software bauen | **.NET 8 SDK** (`dotnet`) | Alternativ Visual Studio 2022 mit „.NET Desktop“; Projektmappe `MnpControl.sln` |
| Editor (optional) | VS Code | `.vscode/tasks.json` enthält fertige Build- und Flash-Tasks |
| Versionsverwaltung | Git | Repository: `https://github.com/marka87/GRAF_MNP` |
| USB-Seriell-Treiber | Treiber des USB-Seriell-Wandlers | Am Entwicklungs-PC erscheint er als „USB Serial Port (COM5)“ |

---

## 3. Firmware bauen und flashen

### Bauen
**Variante A, CubeIDE (am einfachsten):** Den Ordner `Software/GRAF_MNPA` als Projekt importieren und mit dem Hammer-Symbol bauen (Konfiguration „Debug“).

**Variante B, VS Code:** Task **„STM32: Build Debug (CubeIDE)“** ausführen. Er startet die CubeIDE ohne Oberfläche. Pfade stehen in `.vscode/settings.json` und müssen eventuell an den PC angepasst werden.

**Variante C, Kommandozeile:** Funktioniert erst, wenn der Ordner `Debug/` existiert, also nach Variante A oder B. Denn `Debug/` ist nicht im Git.
```powershell
$P="C:\ST\STM32CubeIDE_2.2.0\STM32CubeIDE\plugins"
$env:PATH="$P\com.st.stm32cube.ide.mcu.externaltools.gnu-tools-for-stm32.14.3.rel1.win32_1.0.100.202602081740\tools\bin;$P\com.st.stm32cube.ide.mcu.externaltools.make.win32_2.2.200.202604021615\tools\bin;$env:PATH"
make -C Software/GRAF_MNPA/Debug -j8 all
```
Erwartet werden **0 Fehler und 0 Warnungen**. Ergebnis ist `Software/GRAF_MNPA/Debug/GRAF_MNPA.elf`.

### Flashen
J-Link anschließen und die Versorgung des Boards einschalten. Dann:

- In VS Code den Task **„STM32: Flash Debug (CubeProgrammer)“** ausführen. Er baut, flasht, verifiziert und setzt das Board danach per Hardware-Reset zurück.
- Oder auf der Kommandozeile, als **zwei getrennte Aufrufe**:
  ```powershell
  STM32_Programmer_CLI.exe -c port=JLINK index=0 -d Software\GRAF_MNPA\Debug\GRAF_MNPA.elf -v
  ```
  ```powershell
  STM32_Programmer_CLI.exe -c port=JLINK index=0 -hardRst
  ```

> **Achtung:** Steht der Reset (`-rst` oder `-hardRst`) im **selben** Aufruf wie `-d`, bleibt der Kern über den J-Link angehalten und das Board startet nicht. Der Reset muss ein eigener Aufruf sein. Startet das Board nicht, den zweiten Befehl oben einfach noch einmal ausführen.

---

## 4. PC-Software bauen und starten

```powershell
dotnet build SW_WIN/MnpControl/MnpControl.csproj -c Release
```
Danach `SW_WIN\MnpControl\bin\Release\net8.0-windows\MnpControl.exe` starten. Der Fenstertitel zeigt die Version.

## 4a. Auslieferungspaket erzeugen

Das Paket in `Auslieferung/vX.Y.Z/` enthält die Firmware, eine EXE ohne Installationsbedarf, `Flash.bat` und `LIESMICH.txt`. Im Git stehen nur `Flash.bat` und `LIESMICH.txt`; EXE und Firmware sind zu groß (EXE ca. 70 MB) und werden aus dem Tag neu erzeugt:

```powershell
dotnet publish SW_WIN/MnpControl/MnpControl.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=true -p:DebugType=none -o Auslieferung/vX.Y.Z/PC-Software
```
```powershell
New-Item -ItemType Directory -Force Auslieferung/vX.Y.Z/Firmware; Copy-Item Software/GRAF_MNPA/Debug/GRAF_MNPA.elf Auslieferung/vX.Y.Z/Firmware/GRAF_MNPA_vX.Y.Z.elf
```
Bei einer neuen Version den Ordner kopieren und den Dateinamen der Firmware in `Flash.bat` anpassen. `Flash.bat` sucht den `STM32_Programmer_CLI.exe` erst in einer Einzelinstallation des CubeProgrammers, dann unter `C:\ST` (CubeIDE).

---

## 5. Bedienung (Kurzfassung)

1. Board einschalten und USB verbinden. In MnpControl den COM-Port wählen und verbinden (115200 Baud, 8N1).
2. **Referenzieren** (Referenzlauf). Ohne Referenzierung meldet der Controller „Bitte Referenzieren“.
3. Test A, Test B oder einen **Mimot-Test** starten. Beim Mimot-Test fragt ein Dialog Prüfling und mechanische Checkliste ab. Am Ende speichert die Software den Prüfbericht als TXT und HTML.
4. **Stopp** bricht ab. Die Achse wird dabei aktiv auf ihrer Position gehalten und sackt nicht ab.

Wichtige serielle Befehle, falls man ohne GUI testen will (jeweils mit `\n` abschließen):

| Befehl | Funktion |
|---|---|
| `s` | Referenzlauf starten |
| `TA=n` / `TB=n` | Test A / Test B mit n Zyklen |
| `CFG_TB:...` / `CFG_TB?` | Test-B-Parameter setzen / abfragen |
| `q` | Stopp |
| `SNO?` | SNO-Werte abfragen |
| `VER?` | Firmware-Version abfragen, Antwort `FW:1.3.0`. Die GUI fragt sie beim Verbinden ab und zeigt sie im Fenstertitel. |
| `PP?` `PV?` `V?` `L?` `CFG?` | Regler- und Statuswerte abfragen (nur lesen) |
| `Z1500` | Z-Achse auf Position 1500 fahren |
| `r` | Relais an/aus |
| `DUMP_TRACE` | Trace-Daten ausgeben |

Im Leerlauf schickt der Controller laufend Statuszeilen der Form `1;0.032;0;1;0;2.500`.

---

## 6. Wo steht was im Code?

**Firmware** (`Software/GRAF_MNPA/Core/Src/`):

| Datei | Inhalt |
|---|---|
| `main.c` | Hauptschleife, Auswertung der seriellen Befehle |
| `test_run.c/.h` | **Kernstück:** Test A und B, Antastung, Kalibrierung, Streuung, Schutzabschaltungen |
| `Z_PID_Control.c`, `PID_Control.c` | Positions- und Geschwindigkeitsregler der Z-Achse (Geschwindigkeitsstufen) |
| `Reference_Run.c` | Referenzfahrt |
| `encoder.c` | Encoder-Auswertung |
| `ADC_read.c` | Drucksensor und weitere Analogwerte |
| `AD5684RARUZ.c` | DAC-Ansteuerung |
| `d_mot_control.c` | Motoransteuerung |
| `display.c`, `handle_button.c` | Anzeige und Tasten am Gerät |
| `main.h` | `FIRMWARE_VERSION` |

**PC-Software** (`SW_WIN/MnpControl/`):

| Datei | Inhalt |
|---|---|
| `MainWindow.xaml(.cs)` | Hauptfenster, serielle Verbindung, Auswertung der Telegramme, Diagramme |
| `MimotTestDialog.xaml(.cs)` | Dialog vor dem Mimot-Test |
| `MimotReportGenerator.cs`, `MimotReportModel.cs` | Prüfbericht und Toleranzen |
| `HybridTuningWindow.xaml(.cs)` | Fenster zum Einstellen der Regler |

> **Wichtig:** Abschnitt 1 von `CLAUDE.md` listet Funktionen und Grenzwerte, die **nicht** entfernt werden dürfen: sanfte Antastung, Grenzen des Drucksensors (4700 mV, Headroom), Kalibrierung mit 4-facher Abschaltung, Toleranzen im Prüfbericht, Stall-Schutz. Vor jeder Änderung dort nachlesen.

---

## 6a. Stellschrauben

Wenn ein Nadelschlitten anders reagiert (schwergängiger, leichter, anderer Sensor), sind das die Werte, an denen man dreht. Erst die Werte probieren, die **ohne Flashen** gehen.

### Ohne Flashen (GUI oder serieller Befehl, gilt bis zum Ausschalten)

| Was | Wie | Standard | Wirkung |
|---|---|---|---|
| Geschwindigkeitsstufe (Test A/B) | GUI-Schieberegler bzw. Befehl `V=` | 8 | Schnellere Stufe = mehr Zyklen pro Minute, aber mehr Überschwingen oben |
| Schaltschwelle Drucksensor | GUI bzw. `CFG_TB:<dmot>;<mV>` | 1500 mV über Ruhewert | Kleiner = früheres Auslösen, empfindlicher gegen Rauschen. Grenzen 20 … 4700 mV (fest in der Firmware) |
| Druckmotor-Spannung | GUI bzw. `CFG_TB:<V>;<mV>` | 3,5 V | Gegendruck auf die Nadel, verhindert Fehlauslösung |
| Lage- und Geschwindigkeitsregler | Fenster „Kaskaden-Regelung (PID) Tuning“ bzw. `PP=kp,ki,kd`, `PV=kp,ki,kd` | Preset „Stabil (Empfohlen)“ | Regelverhalten der Z-Achse. Eigene Presets speichert die GUI in `%AppData%\MnpControl\pid_z_presets.json` |

### Mit Neu-Kompilieren (`#define` oben in `Core/Src/test_run.c`)

| `#define` | Wert | Bedeutung / was passiert bei Änderung |
|---|---|---|
| `TEST_B_LANDING_SPEED` | 5 | Stufe auf der „Landebahn“ kurz vor dem Kontakt. Höher = weniger Hängen bei schwergängigen Schlitten, aber härteres Aufsetzen. Mit 4 blieben schwergängige Schlitten hängen. |
| `TEST_B_LANDING_TARGET_DEPTH` | 95 | Wie weit unter dem Kontaktpunkt das Fahrziel liegt (Inkremente). Größer = Achse bremst vor dem Kontakt weniger ab. Mit 25 kroch die Nadel, mit 120 stieg die Streuung über 10 inc. |
| `TEST_B_FAST_SPEED_LEVEL` | 8 | Standardstufe der schnellen Zyklen, wenn die GUI keine schickt |
| `TEST_B_SETUP_PROBE_SPEED` | 3 | Stufe der ersten Suchfahrt zum Bauteil |
| `TEST_B_INITIAL_PROBE_SPEED` | 2 | Stufe beim Andrücken zur Kennlinienaufnahme und beim Zurückfahren |
| `TEST_B_INITIAL_SETTLE_MIN_MS` | 300 | Mindestwartezeit nach der Kennlinienaufnahme, bis der Sensor ruhig ist |
| `TEST_B_BASELINE_TOLERANCE_ADC` | 50 | Wie nah der Sensor am Ruhewert sein muss, bevor die schnellen Zyklen starten |
| `TEST_B_FINAL_BRAKE_SPEED` | 3 | Stufe der letzten Fahrt nach oben nach dem letzten Zyklus |
| `TEST_B_FINAL_TARGET_MARGIN` | 50 | Endposition über dem SNO-Sensor nach Testende (Inkremente) |
| `TEST_A_UP_TARGET_HEIGHT` | 250 | Test A: Zielhöhe über dem SNO-Sensor |
| `GO_UP_OVERSHOOT` | 350 | Wie weit über dem SNO gefahren werden darf, bevor „NO-Sen fehlt“ ausgelöst wird |
| `TEST_D_MOT_VOLTAGE_DEFAULT` | 3,5 V | Startwert der Druckmotor-Spannung (siehe oben, per GUI änderbar) |

Zonen in Test B (in `TestRun_Tick`, relativ zum Kontaktpunkt): Kontaktzone +35, Landezone +150, Bremszone `Stufe × 80` (mindestens 300), Startzone +1300 Inkremente.

> **Nicht ändern**, das sind geschützte Grenzen (siehe `CLAUDE.md`): Timeout der sanften Antastung (15 s), Grenzen der Kennlinienaufnahme (30 inc Federweg, 3890/3500 ADC), Schwelle mindestens 75 ADC, Headroom 4050 ADC, 4700-mV-Deckel, Blockierschutz, Toleranzen im Prüfbericht.

Nach jeder Änderung: bauen (0 Warnungen), flashen, mindestens einen Test B mit 100 Zyklen fahren, dabei auf Streuung ≤ 10 inc und sauberes Aufsetzen achten.

---

## 7. Programmstand

**Freigegebener Stand: v1.3.0** (Tag `v1.3.0`, Branch `main`). Das funktioniert:
- Referenzlauf, Test A, Test B mit Antastung, Kalibrierung und Streuungsmessung
- SNO-Prüfung
- Mimot-Prüfbericht als TXT und HTML
- Schutzfunktionen: Timeouts, Endlagen, Blockierschutz, Positionshaltung bei Stopp

**Neu in v1.3.0** (gegenüber v1.2.2):

| Datei | Änderung |
|---|---|
| `main.c` | Befehl `VER?` liefert die Firmware-Version (`FW:x.y.z`) |
| `MainWindow.xaml.cs` | Fragt beim Verbinden `VER?` ab und zeigt die Firmware-Version im Fenstertitel |

**Neu in v1.2.2** (gegenüber v1.2.1):

| Datei | Änderung |
|---|---|
| `test_run.c` | Test B: Landegeschwindigkeit von Stufe 4 auf 5, Landeziel 95 statt 25 Inkremente unter der Referenz, lineare Interpolation der Berührposition zwischen zwei Abtastungen, Aufsetzgeschwindigkeit je Zyklus als 9. Feld im Telegramm `TEST_B_CYCLE` |
| `MainWindow.xaml.cs` | Zeigt diese Geschwindigkeit im Test-B-Log an (`v: … inc/ms`) |
| `.vscode/tasks.json` | Flash-Tasks setzen das Board nach dem Flashen per Hard-Reset zurück (eigener Aufruf nach dem Download) |
| `Auslieferung/` | Paket zum direkten Benutzen (Abschnitt 4a) |

Test B mit dieser Firmware wurde an der Maschine mit **3 Nadelschlitten** erfolgreich gefahren.

---

## 8. Offene Punkte

1. Die Version wird an vier Stellen gepflegt: `main.h`, `MnpControl.csproj`, `MainWindow.xaml` (Fenstertitel und Fußzeile) und `MimotReportGenerator.cs`.
2. Die Messwerte von Test B mit Interpolation lassen sich **nicht direkt** mit älteren Messungen ohne Interpolation vergleichen.
3. **Zugang übergeben:** Das GitHub-Repository liegt im Account `marka87`. Den Nachfolger als Collaborator eintragen oder das Repository auf das Firmenkonto übertragen.
4. `.vscode/settings.json` enthält feste Pfade (CubeIDE-Version, Workspace `C:\temp\stm32_ws`). Auf einem neuen PC anpassen.

---

## 9. Arbeitsweise und Versionierung

- Kleine, gezielte Änderungen, keine großen Umbauten an funktionierenden Teilen.
- Vor jedem Commit beide Builds laufen lassen: Firmware mit 0 Fehlern und 0 Warnungen, PC-Software mit 0 Fehlern.
- Versionsnummern nach SemVer: Bugfix erhöht die letzte Stelle (1.2.1 → 1.2.2), neue Funktion die mittlere (1.2.x → 1.3.0). Danach `git tag -a vX.Y.Z` und Push mit `--tags`.

# Jarvis Setup Guide

Dein persoenlicher KI-Assistent — inspiriert von Iron Mans Jarvis.

**Was du bekommst:**
- Zweimal klatschen → dein komplettes Arbeits-Setup startet
- Jarvis begruesst dich mit Wetter und deinen Aufgaben
- Du sprichst frei mit Jarvis — er antwortet per Stimme
- Jarvis kann deinen Browser steuern (suchen, Seiten oeffnen)
- Jarvis kann deinen Bildschirm sehen und beschreiben

---

## Voraussetzungen

### macOS
- **macOS 13+** (Ventura oder neuer)
- **Google Chrome** (fuer Spracheingabe + Jarvis UI)
- **Homebrew** (https://brew.sh)
- **Claude Code** installiert
- Optional: **VS Code**, **Claude Desktop** (fuer Auto-Launch)

### Windows
- **Windows 10/11**
- **Google Chrome**
- **Claude Code** installiert

Python, alle Dependencies und Browser-Treiber werden automatisch von Claude Code installiert — du musst nichts manuell einrichten.

---

## Setup starten

Oeffne diesen Ordner in VS Code, starte Claude Code, und sag:

> Richte Jarvis fuer mich ein.

Claude Code fragt dich dann nach:

1. **Dein Name** und wie du angesprochen werden willst (z.B. "Sir")
2. **Taetigkeit/Rolle** (z.B. "Softwareentwickler") — wird in den Systemprompt eingebaut
3. **Anthropic API Key** — von https://console.anthropic.com (fuer Claude Haiku, das Gehirn)
4. **ElevenLabs API Key** — von https://elevenlabs.io (fuer die Stimme)
5. **Musik-Link** — YouTube Music / Spotify Link der beim Start gespielt werden soll
6. **Programme** — welche Apps sollen beim Doppelklatschen starten?
7. **Website** — welche Seite soll im Browser aufgehen?
8. **Stadt fuers Wetter** — z.B. Betzdorf
9. **Obsidian Vault** — optional, welcher Ordner soll Jarvis kennen?

API Keys werden in einer `.env`-Datei gespeichert (gitignored, niemals gepusht).

---

## Was Claude Code fuer dich einrichtet

### 1. Voraussetzungen installieren

**macOS:**
- **Python 3.10+** (vorinstalliert oder `brew install python`)
- **Python-Pakete**: `pip3 install -r requirements.txt`
- **Playwright Chromium**: `python3 -m playwright install chromium`
- **portaudio** (fuer Mikrofon/Klatscherkennung): `brew install portaudio`
- **SSL-Zertifikate**: `bash "/Applications/Python 3.x/Install Certificates.command"` (typisches Mac-Python-Problem)

**Windows:**
- **Python 3.10+** via `winget install Python.Python.3.12`
- **pip install -r requirements.txt**, **playwright install chromium**

### 2. config.json + .env erstellen
- `.env` enthaelt API Keys (gitignored)
- `config.json` enthaelt deine Personalisierung (gitignored)

```json
{
  "anthropic_api_key": "sk-ant-...",
  "elevenlabs_api_key": "sk_...",
  "elevenlabs_voice_id": "VOICE_ID",
  "user_name": "BRO",
  "user_address": "Sir",
  "city": "Betzdorf",
  "workspace_path": "/Users/DU/PROGRAMMING/jarvis-voice-assistant",
  "spotify_track": "https://music.youtube.com/...",
  "browser_url": "https://youtube.com",
  "obsidian_inbox_path": "",
  "apps": ["Visual Studio Code", "Claude"]
}
```

### 3. ElevenLabs Stimme
Aus den 21 Premade-Stimmen (Free-Plan-kompatibel) auswaehlen. Empfehlung: **George** (`JBFqnCBsd6RMkjVDRZzb`) — britischer Storyteller, passt zu Jarvis.

**Wichtig:** Library-, Professional- und Cloned-Voices sind im Free-Plan ueber die API gesperrt (HTTP 402 / 401). Nur Premade-Stimmen funktionieren.

### 4. Systemprompt
In `server.py` → Funktion `build_system_prompt()` werden alle Platzhalter aus der Config eingesetzt (Name, Anrede, Taetigkeit, Stadt).

---

## Architektur

```
Mikrofon (Chrome) → Web Speech API → WebSocket → FastAPI Server
                                                      ↓
                                                Claude Haiku (denkt)
                                                      ↓
                                    ┌─────────────────┼──────────────────┐
                                    ↓                 ↓                  ↓
                            ElevenLabs TTS     Playwright Browser   Screen Capture
                            (spricht)          (sucht/oeffnet)     (sieht Bildschirm)
                                    ↓
                            Audio → Browser Speaker
```

---

## Starten

### Jarvis manuell starten (macOS)
```bash
python3 server.py
```
Dann http://localhost:8340 in Chrome oeffnen, einmal in die Seite klicken (fuer Audio-Permission).

### Alles per Doppelklatschen starten (macOS)
```bash
python3 scripts/clap-trigger.py
```
Zweimal klatschen → YouTube Music, VS Code, Claude Desktop, Chrome mit Jarvis starten automatisch.

### Clap Trigger beim Mac-Login (LaunchAgent)
Eine `~/Library/LaunchAgents/com.jarvis.clap.plist` startet `clap-trigger.py` automatisch bei jedem Login. Beispiel-Plist:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.jarvis.clap</string>
    <key>ProgramArguments</key>
    <array>
        <string>/Library/Frameworks/Python.framework/Versions/3.14/bin/python3</string>
        <string>/Users/DU/PFAD/jarvis-voice-assistant/scripts/clap-trigger.py</string>
    </array>
    <key>WorkingDirectory</key>
    <string>/Users/DU/PFAD/jarvis-voice-assistant</string>
    <key>RunAtLoad</key><true/>
    <key>KeepAlive</key><true/>
    <key>ThrottleInterval</key><integer>5</integer>
    <key>StandardOutPath</key><string>/tmp/jarvis-clap.log</string>
    <key>StandardErrorPath</key><string>/tmp/jarvis-clap.log</string>
</dict>
</plist>
```

Aktivieren:
```bash
launchctl load ~/Library/LaunchAgents/com.jarvis.clap.plist
```

Beim ersten Mal fragt macOS nach **Mikrofon-Erlaubnis** fuer Python — erlauben.

Stoppen:
```bash
launchctl unload ~/Library/LaunchAgents/com.jarvis.clap.plist
```

### Clap Trigger beim Windows-Start (Task Scheduler)
1. `Win + R` → `taskschd.msc`
2. Aufgabe erstellen → Trigger: "Bei Anmeldung"
3. Aktion: `powershell -ExecutionPolicy Bypass -WindowStyle Hidden -Command "python C:\PFAD\scripts\clap-trigger.py"`

---

## Was Jarvis kann

- **"Wie ist das Wetter?"** → kennt das aktuelle Wetter
- **"Such nach MiroFish"** → oeffnet Browser, sucht, liest Ergebnisse
- **"Oeffne skool.com"** → oeffnet die Seite im Browser
- **"Was siehst du auf meinem Bildschirm?"** → macht Screenshot, beschreibt was er sieht
- **Jede Frage** → antwortet im Jarvis-Stil mit Stimme

---

## Fehlerbehebung

| Problem | Loesung |
|---|---|
| Jarvis spricht nicht | Pruefen ob Server laeuft (`python3 server.py`) und Chrome offen ist |
| "Verbindung verloren" | Server lehnt WebSocket mit 400 ab → `pip3 install 'websockets<14' wsproto` |
| Wetter ist `None` (Mac) | SSL-Zertifikate fehlen → `bash "/Applications/Python 3.x/Install Certificates.command"` |
| ElevenLabs HTTP 402 | Free Plan + Library-Voice → eine Premade-Stimme nehmen |
| Klatschen wird nicht erkannt | Threshold in `clap-trigger.py` anpassen (THRESHOLD-Variable) |
| Mikrofon stumm bei Auto-Launch | macOS → Systemeinstellungen → Datenschutz → Mikrofon → Python aktivieren |
| Browser-Suche geht nicht | `python3 -m playwright install chromium` |
| Kein Audio im Browser | Einmal auf die Seite klicken (Chrome Autoplay-Policy) |

**Server-Logs (Mac):** `tail -f /tmp/jarvis-server.log`
**Clap-Listener-Logs (Mac):** `tail -f /tmp/jarvis-clap.log`

---

## Fuer Claude Code: Setup-Anweisungen

Wenn ein Nutzer "Richte Jarvis ein" sagt, fuehre folgende Schritte aus:

**Schritt 0 — Voraussetzungen pruefen und installieren:**
- Plattform erkennen: `uname -s` (Darwin = macOS, Linux = Linux, MINGW/MSYS = Windows)
- Python 3.10+: `python3 --version`
  - macOS fehlt: `brew install python`
  - Windows fehlt: `winget install Python.Python.3.12`
- Chrome installiert? (macOS: `ls /Applications/ | grep -i chrome`)
- `pip3 install -r requirements.txt`
- `python3 -m playwright install chromium`
- macOS zusaetzlich: `brew install portaudio` und SSL-Certs (`Install Certificates.command`)

**Schritt 1 — Nutzerdaten abfragen:**
Frage nach: Name, Taetigkeit, Anrede, Anthropic Key, ElevenLabs Key, Musik-Link, Apps, Website, Stadt, Obsidian Vault Pfad.

**Schritt 2 — `.env` erstellen** mit Platzhaltern, Nutzer fuellt API Keys selbst ein.

**Schritt 3 — `config.json` erstellen:**
- API Keys aus `.env` uebernehmen
- `workspace_path` = aktueller Ordner (absoluter Pfad)
- macOS-Pfade: `/Users/...` ; Windows: `C:\\...`

**Schritt 4 — ElevenLabs-Stimme:**
- API listet alle Stimmen (`GET https://api.elevenlabs.io/v1/voices`)
- Nur **premade** Stimmen sind Free-Plan-kompatibel
- Default-Empfehlung: `JBFqnCBsd6RMkjVDRZzb` (George, British)

**Schritt 5 — Systemprompt anpassen:**
In `server.py` → `build_system_prompt()` ALLE Vorkommen ersetzen:
- "Julian" → Nutzername
- "KI-Berater und Automatisierungsexperte" → Taetigkeit
- "Sir" als Anrede pruefen (oder anpassen)
- "Hamburg" → Stadt
Auch oben bei den Defaults: `USER_NAME`, `CITY`.

**Schritt 6 — Plattform-spezifische Scripts:**
- macOS: `scripts/launch-session.sh` (Bash + AppleScript) ist vorhanden, ausfuehrbar machen (`chmod +x`)
- Windows: `scripts/launch-session.ps1` (PowerShell)
- `scripts/clap-trigger.py` erkennt Plattform via `platform.system()` und ruft das richtige Script

**Schritt 7 — Smoketest:**
- `python3 server.py` → HTTP 200 auf `/`
- WebSocket-Handshake testen (curl mit Upgrade-Header)
- Wenn 400: `pip3 install 'websockets<14' wsproto` und `ws="wsproto"` in `uvicorn.run()` setzen
- ElevenLabs TTS testen (curl) — bei 402 Voice ID auf premade umstellen

**Schritt 8 — Optional Autostart:**
- macOS: LaunchAgent-plist in `~/Library/LaunchAgents/com.jarvis.clap.plist`, dann `launchctl load`
- Windows: Task Scheduler

---

## Credits

Template von Julian — [Skool Community](https://skool.com/ki-automatisierung)
Mac-Anpassungen von Romi.

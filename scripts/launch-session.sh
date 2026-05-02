#!/bin/bash
# Jarvis — Launch Session (macOS)
# Liest config.json, startet Server (Hintergrund + Log), oeffnet Apps und Browser-Tabs.

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
WORKSPACE_PATH="$( cd "$SCRIPT_DIR/.." && pwd )"
CONFIG_PATH="$WORKSPACE_PATH/config.json"
LOG_FILE="/tmp/jarvis-server.log"

read_config() {
    python3 -c "import json,sys; print(json.load(open('$CONFIG_PATH')).get('$1',''))"
}

MUSIC_URL="$(read_config spotify_track)"
BROWSER_URL="$(read_config browser_url)"

# 1. Stale server killen (falls Port 8340 besetzt)
EXISTING="$(lsof -ti :8340 2>/dev/null)"
if [ -n "$EXISTING" ]; then
    echo "[launch] Stale server auf 8340 gefunden (PID $EXISTING) — beenden..."
    kill -9 $EXISTING 2>/dev/null
    sleep 1
fi

# 2. Server im Hintergrund starten, Logs in /tmp/jarvis-server.log
echo "[launch] Starte Jarvis-Server im Hintergrund (Logs: $LOG_FILE)"
cd "$WORKSPACE_PATH"
nohup python3 server.py > "$LOG_FILE" 2>&1 &
SERVER_PID=$!
echo "[launch] Server PID: $SERVER_PID"

# 3. Warten bis Server tatsaechlich antwortet (max. 15 Sek.)
echo "[launch] Warte auf Server..."
for i in {1..30}; do
    if curl -s -o /dev/null -w "%{http_code}" http://localhost:8340/ 2>/dev/null | grep -q 200; then
        echo "[launch] Server bereit nach $((i*500))ms."
        break
    fi
    sleep 0.5
    if [ "$i" = "30" ]; then
        echo "[launch] FEHLER: Server kam nicht hoch. Pruefe $LOG_FILE"
        echo "--- letzte 20 Zeilen des Logs: ---"
        tail -20 "$LOG_FILE"
        exit 1
    fi
done

# 4. Apps oeffnen
open -a "Google Chrome" "$MUSIC_URL"
open -a "Visual Studio Code" "$WORKSPACE_PATH"
open -a "Claude"

# 5. Chrome mit Jarvis-UI + YouTube
sleep 1
open -a "Google Chrome" "http://localhost:8340"
open -a "Google Chrome" "$BROWSER_URL"

# 6. Fenster-Snapping (best effort, Fehler ignorieren)
sleep 3
osascript <<'APPLESCRIPT' 2>/dev/null || true
tell application "Finder"
    set screenBounds to bounds of window of desktop
    set screenW to (item 3 of screenBounds) - (item 1 of screenBounds)
    set screenH to (item 4 of screenBounds) - (item 2 of screenBounds)
end tell

set halfW to screenW / 2
set halfH to screenH / 2

tell application "System Events"
    try
        tell process "Code"
            set position of window 1 to {0, 0}
            set size of window 1 to {halfW, halfH}
        end tell
    end try
    try
        tell process "Claude"
            set position of window 1 to {halfW, 0}
            set size of window 1 to {halfW, halfH}
        end tell
    end try
    try
        tell process "Google Chrome"
            set position of window 1 to {0, halfH}
            set size of window 1 to {halfW, halfH}
            try
                set position of window 2 to {halfW, halfH}
                set size of window 2 to {halfW, halfH}
            end try
        end tell
    end try
end tell
APPLESCRIPT

echo "[launch] Fertig. Server-Logs: tail -f $LOG_FILE"

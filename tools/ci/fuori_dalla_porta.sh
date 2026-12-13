#!/usr/bin/env bash
# Prova breve: chi insegue qualcuno chiuso in una casa d'altri aspetta fuori dalla porta
# invece di sbatterci contro (tests/soak/fuori_dalla_porta.gd). Uso: tools/ci/fuori_dalla_porta.sh godot
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/fuori_dalla_porta.gd >"$LOG" 2>&1
esito=$?
grep -E '^(Giocatore|cuccurullo|  |===)' "$LOG" | grep -vE 'ObjectDB|resources still|RID|^ +at:' | head -40
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Fuori dalla porta:" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

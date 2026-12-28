#!/usr/bin/env bash
# Tutte le scene scritte a mano nel paese vero: conseguenze di ogni finale, i tre modi di cominciare, chi parte. (tests/soak/scene_scritte.gd)
# Uso: tools/ci/scene_scritte.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/scene_scritte.gd >"$LOG" 2>&1
esito=$?
grep -E '^PROBLEMA|^Scene scritte' "$LOG" | head -40
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -qE "^Scene scritte: .* ok$" "$LOG"; then
	echo "::error::Le scene scritte non sono andate fino in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

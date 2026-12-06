#!/usr/bin/env bash
# La scena in Ink di Bill nella finestra di dialogo vera (tests/soak/scena_ink_in_gioco.gd).
# Uso: tools/ci/scena_ink.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/scena_ink_in_gioco.gd >"$LOG" 2>&1
esito=$?
grep -E '^  |^PROBLEMA|^Scena in Ink' "$LOG" | head -40
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "^Scena in Ink nel gioco: ok" "$LOG"; then
	echo "::error::La scena in Ink non è andata fino in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

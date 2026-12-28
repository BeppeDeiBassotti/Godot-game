#!/usr/bin/env bash
# Le bestie sulla scena vera: uccise, cadono come fantocci e restano sul terreno.
# Uso: tools/ci/animali_fantoccio.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/animali_fantoccio.gd >"$LOG" 2>&1
esito=$?
grep -E '^  (ok|NO)  |^=== Fantocci' "$LOG" | head -60
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Fantocci" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

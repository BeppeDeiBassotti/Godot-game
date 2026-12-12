#!/usr/bin/env bash
# Il cavallo cavalcabile: sulla scena vera la sella nella cascina, salire, camminare, galoppare, scendere.
# Uso: tools/ci/cavalcata.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/cavalcata.gd >"$LOG" 2>&1
esito=$?
grep -E '^  (ok|NO)  |^=== Cavalcata' "$LOG" | head -60
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Cavalcata degli zombie" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

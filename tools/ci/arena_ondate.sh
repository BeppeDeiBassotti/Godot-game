#!/usr/bin/env bash
# L'arena degli zombie a ondate: sulla scena di prova vera (world/arena_zombie.tscn) la leva
# fa partire l'orda, le ondate crescono, il premio arriva, uscendo l'orda si scioglie.
# Uso: tools/ci/arena_ondate.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/arena_ondate.gd >"$LOG" 2>&1
esito=$?
grep -E '^  (ok|NO)  |^=== Arena' "$LOG" | head -60
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Arena degli zombie" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

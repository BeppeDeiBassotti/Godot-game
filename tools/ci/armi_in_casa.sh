#!/usr/bin/env bash
# Armi in casa: sulla scena vera Ernesto prende la doppietta quando gli feriscono la moglie,
# avverte, spara a chi resta, la rimette nel baule e, se non c'è più, se ne accorge.
# Uso: tools/ci/armi_in_casa.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/armi_in_casa.gd >"$LOG" 2>&1
esito=$?
grep -E '^=== |^  (ok|NO|\()|^problemi' "$LOG"
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Armi in casa" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

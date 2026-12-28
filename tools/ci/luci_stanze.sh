#!/usr/bin/env bash
# Luci delle stanze: sulla scena vera chi è sveglio col buio sta in una stanza accesa,
# dove si dorme è spento e di giorno è tutto spento.
# Uso: tools/ci/luci_stanze.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/luci_stanze.gd >"$LOG" 2>&1
esito=$?
sed -n '/=== Luci delle stanze/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Luci delle stanze" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

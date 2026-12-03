#!/usr/bin/env bash
# Case dalla posizione: sulla scena vera controlla che "essere in casa di qualcuno" voglia
# dire stare tra i suoi muri. Un giro di punti a un metro da ogni edificio non deve
# risultare in casa di nessuno, e ogni casa con un padrone deve dare il suo padrone.
# Uso: tools/ci/case_dalla_posizione.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/case_dalla_posizione.gd >"$LOG" 2>&1
esito=$?
sed -n '/=== Case dalla posizione/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Case dalla posizione" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

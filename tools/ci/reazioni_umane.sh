#!/usr/bin/env bash
# Reazioni umane: sulla scena vera rifà le scene che facevano reagire male gli abitanti
# (fermarsi accanto all'orto di Ernesto, prendere in mano la sedia di Don Livio, portarla
# via, rimetterla a posto, Ernesto che avvisa Giulia) e pretende reazioni proporzionate.
# Uso: tools/ci/reazioni_umane.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/reazioni_umane.gd >"$LOG" 2>&1
esito=$?
sed -n '/=== Reazioni umane/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Reazioni umane" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

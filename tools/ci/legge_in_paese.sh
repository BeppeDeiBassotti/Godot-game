#!/usr/bin/env bash
# La legge: sulla scena vera l'appuntato arresta chi ha picchiato Rosa, fa la multa per un furto,
# la cauzione apre la cella, lo scasso è un'evasione, e anche Rosa può finire dentro.
# Uso: tools/ci/legge_in_paese.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/legge_in_paese.gd >"$LOG" 2>&1
esito=$?
sed -n '/=== La legge in paese/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== La legge in paese" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

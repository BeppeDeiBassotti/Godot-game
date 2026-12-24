#!/usr/bin/env bash
# Chi bussa: sulla scena vera chi è in giardino risponde da fuori senza rientrare, chi è
# in casa apre e dice dov'è il padrone, e dopo il sì la porta resta aperta finché si entra.
# Uso: tools/ci/chi_bussa.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/chi_bussa.gd >"$LOG" 2>&1
esito=$?
sed -n '/=== Chi bussa/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Chi bussa" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

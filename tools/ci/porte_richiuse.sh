#!/usr/bin/env bash
# Porte richiuse (scheda 24): sulla scena vera, tre ore di sera; ogni porta aperta da un abitante
# si richiude quando nessuno ci passa più, e alle 20 chi è in casa si è chiuso dentro a chiave
# Uso: tools/ci/porte_richiuse.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/porte_richiuse.gd -- ore=3 ora=17 >"$LOG" 2>&1
esito=$?
sed -n '/=== Porte richiuse/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Porte richiuse" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

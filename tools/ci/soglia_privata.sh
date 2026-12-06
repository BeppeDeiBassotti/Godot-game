#!/usr/bin/env bash
# Soglia privata: sulla scena vera, in ogni bottega o ufficio con una casa sopra, chi
# comincia a salire viene fermato da chi ci abita col dialogo "Dove vai?".
# Uso: tools/ci/soglia_privata.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/soglia_privata.gd >"$LOG" 2>&1
esito=$?
sed -n '/=== Soglia privata/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Soglia privata" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

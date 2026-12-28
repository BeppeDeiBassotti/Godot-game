#!/usr/bin/env bash
# Stanze di casa: sulla scena vera chi sta in una stanza d'altri viene prima avvertito e
# solo se resta passa per intruso; nel retro di una bottega viene rimandato di qua.
# Uso: tools/ci/stanze_di_casa.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/stanze_di_casa.gd >"$LOG" 2>&1
esito=$?
sed -n '/=== Stanze di casa/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Stanze di casa" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

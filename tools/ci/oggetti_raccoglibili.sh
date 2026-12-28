#!/usr/bin/env bash
# Oggetti raccoglibili: sulla scena vera, ogni oggetto posato su scaffali, tavoli e banchi si
# guarda e si prende davvero (o si afferra, se è ingombrante), e le pile non restano a mezz'aria
# Uso: tools/ci/oggetti_raccoglibili.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/oggetti_raccoglibili.gd >"$LOG" 2>&1
esito=$?
sed -n '/=== Oggetti raccoglibili/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Oggetti raccoglibili" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

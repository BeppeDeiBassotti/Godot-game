#!/usr/bin/env bash
# Segreti scopribili (scheda 18): sulla scena vera un'attività nascosta si scopre guardandola
# senza farsi vedere, e chi la fa rinuncia se si accorge del giocatore.
# Uso: tools/ci/segreti_scopribili.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/segreti_scopribili.gd >"$LOG" 2>&1
esito=$?
sed -n '/=== Segreti scopribili/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Segreti scopribili" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

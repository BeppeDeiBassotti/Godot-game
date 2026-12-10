#!/usr/bin/env bash
# Scene recitate (scheda 24): sulla scena vera rifà le scene del giocatore e pretende la reazione giusta
# (abitante terrorizzato che non apre il dialogo, terrore che arriva a dialogo aperto, maestra di fretta)
# Uso: tools/ci/scene_recitate.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/scene_recitate.gd >"$LOG" 2>&1
esito=$?
sed -n '/=== Scene recitate/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Scene recitate" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

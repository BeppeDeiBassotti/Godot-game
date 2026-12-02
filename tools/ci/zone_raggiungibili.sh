#!/usr/bin/env bash
# Zone raggiungibili: sulla scena vera porta il giocatore, camminando, in ogni luogo, ai
# piani di sopra, nella cantina di Ernesto, all'imbocco della miniera, in fondo a ogni
# sentiero, al cartello degli zombie e dentro ogni casa scavalcando la finestra; controlla
# che ogni postazione stia sulla navmesh. Fallisce se un posto non si raggiunge.
# Uso: tools/ci/zone_raggiungibili.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/zone_raggiungibili.gd >"$LOG" 2>&1
esito=$?
sed -n '/=== Zone raggiungibili/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Zone raggiungibili" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

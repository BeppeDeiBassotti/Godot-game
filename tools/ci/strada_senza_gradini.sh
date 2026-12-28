#!/usr/bin/env bash
# Strada senza gradini: con la capsula del giocatore attraversa strade, sentieri e bordo della piazza in 567 punti e pretende di non piantarsi mai

# Uso: tools/ci/strada_senza_gradini.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 60 --path . --script res://tests/soak/strada_senza_gradini.gd >"$LOG" 2>&1
esito=$?
grep -E 'Attraversamenti|^  ' "$LOG" | head -45
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "Attraversamenti:" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

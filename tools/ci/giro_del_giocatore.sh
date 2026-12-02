#!/usr/bin/env bash
# Giro di prova del giocatore: sulla scena vera parla con tutti scegliendo righe a caso,
# usa ogni mobile, apre contenitori e finestre, salva e ricarica. Fallisce se una
# battuta esce rotta, un menu resta vuoto o compare un errore di script.
# Uso: tools/ci/giro_del_giocatore.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
GIRI="${GIRI_PROVA:-9}"
LOG="$(mktemp)"
esito=0
for seme in 1 2; do
	"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/giro_del_giocatore.gd -- "giri=$GIRI" "seme=$seme" >"$LOG" 2>&1 || esito=1
	sed -n '/=== Giro del giocatore/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|^ +at: ' | head -40
	if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
		echo "::error::Errori di script durante il giro:"
		grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -30
		exit 1
	fi
	if ! grep -q "=== Giro del giocatore" "$LOG"; then
		echo "::error::Il giro non è arrivato in fondo."
		tail -20 "$LOG"
		exit 1
	fi
done
exit "$esito"

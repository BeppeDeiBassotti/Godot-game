#!/usr/bin/env bash
# Costo del pensiero del paese: sulla scena vera misura quanto costano i tick cognitivi di
# tutti gli abitanti e fallisce se superano il limite, misurato rispetto a un lavoro di
# riferimento fisso (così vale uguale su macchine più lente o più veloci). Pochi secondi.
# Uso: tools/ci/costo_dei_tick.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/costo_dei_tick.gd -- ore=24 >"$LOG" 2>&1
esito=$?
sed -n '/=== Costo dei tick/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|^ +at: |^$' | head -20
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Costo dei tick" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

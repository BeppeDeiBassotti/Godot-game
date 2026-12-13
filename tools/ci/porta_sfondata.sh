#!/usr/bin/env bash
# Porta chiusa e cosa urgente (BreakIn): sulla scena vera il giocatore si chiude in casa di Don Livio
# e lo ferisce con una lama. Pretende che chi arriva alla porta bussi e chiami, che qualcuno che può
# la sfondi (l'appuntato, o chi ha un attrezzo adatto), che l'appuntato lo cerchi e che non lo fermi
# finché la porta chiusa è tra loro. Dura circa un minuto.
# Uso: tools/ci/porta_sfondata.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/porta_sfondata.gd >"$LOG" 2>&1
esito=$?
sed -n '/^=== /,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: |^\[allarme\]' | head -80
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Porta sfondata:" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

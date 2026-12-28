#!/usr/bin/env bash
# Allarme di paese (scheda 26): sulla scena vera il giocatore va in piazza col fucile e spara a Giulia.
# Stampa il registro (chi vede, chi sente, chi grida cosa, chi sceglie quale parte) e pretende che
# ognuno si prenda una parte, che chi ha solo sentito venga a vedere e che l'appuntato lo venga a sapere.
# Altre scene: pugno (a mani nude a Gigi all'osteria: lui va a denunciare, l'appuntato si muove), katana.
# Uso: tools/ci/sparo_a_giulia.sh [percorso/di/godot] [sparo|pugno|katana]
set -u
GODOT="${1:-godot}"
SCENA="${2:-sparo}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/sparo_a_giulia.gd -- "scena=$SCENA" >"$LOG" 2>&1
esito=$?
sed -n '/^=== /,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: |^\[allarme\]' | head -150
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Sparo a Giulia:" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

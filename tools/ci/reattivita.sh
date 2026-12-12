#!/usr/bin/env bash
# Reattività (scheda 25): sulla scena vera un rumore, una cosa che cade e uno che finisce a terra
# devono far voltare chi è lì entro un secondo o poco più. Stampa i tempi canale per canale.
# Uso: tools/ci/reattivita.sh [percorso/di/godot]   (tutte le scene: aggiungi `tutte`)
set -u
GODOT="${1:-godot}"
SCENE="scene=rumore_forte,oggetto_ai_piedi,abitante_a_terra"
[ "${2:-}" = "tutte" ] && SCENE=""
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/reattivita.gd -- soggetti=3 riscaldamento=1.0 $SCENE >"$LOG" 2>&1
esito=$?
sed -n '/=== Reattività/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: |nessun abitante adatto|^$' | head -90
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Reattività" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

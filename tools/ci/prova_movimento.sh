#!/usr/bin/env bash
# Prova lunga del movimento: fa girare la scena vera del paese per ORE_PROVA ore di
# gioco (di serie una giornata, circa 6 minuti) e fallisce se un NPC resta bloccato
# o salta più di metà dei suoi impegni.
# Uso: tools/ci/prova_movimento.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
ORE="${ORE_PROVA:-24}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/paese_in_movimento.gd -- "ore=$ORE" >"$LOG" 2>&1
esito=$?
# Solo il rapporto finale (il resto del log può essere molto lungo).
sed -n '/=== Paese in movimento/,$p' "$LOG" | head -60
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A1 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Paese in movimento" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

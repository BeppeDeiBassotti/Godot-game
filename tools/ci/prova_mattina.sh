#!/usr/bin/env bash
# Prova corta e severa del movimento: tre ore di una mattina sulla scena vera del paese
# (circa 2 minuti reali). Fallisce per un solo RESCUE (il teletrasporto di soccorso), per
# chi resta sospeso, non a terra e fermo, più di 2 secondi, e per i blocchi della prova lunga.
# È la soglia "zero RESCUE" della revisione (C3, I10): Gigi appeso tra il lavello e il frigo di Rosa.
# Uso: tools/ci/prova_mattina.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/paese_in_movimento.gd -- ore=3 ora=6 severa=1 >"$LOG" 2>&1
esito=$?
sed -n '/=== Paese in movimento/,$p' "$LOG" | grep -v "sospeso e fermo più a lungo" | head -60
grep -E "RESCUE|PASS_THROUGH|GIVE_UP" "$LOG" | head -20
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

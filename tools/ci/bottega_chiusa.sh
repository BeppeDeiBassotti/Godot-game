#!/usr/bin/env bash
# Prova breve: chi va a pranzo e trova l'osteria chiusa a chiave aspetta un momento, poi
# rinuncia e fa altro (tests/soak/bottega_chiusa.gd). Uso: tools/ci/bottega_chiusa.sh godot
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/bottega_chiusa.gd >"$LOG" 2>&1
esito=$?
grep -E '^(aldo|  |===)' "$LOG" | grep -vE 'ObjectDB|resources still|RID|^ +at:' | head -40
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Bottega chiusa:" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

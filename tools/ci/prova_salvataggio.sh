#!/usr/bin/env bash
# Prova del salvataggio: fa girare il paese, salva, ricarica e controlla che lo stato
# torni identico e che non compaiano errori di script.
# Uso: tools/ci/prova_salvataggio.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/salva_e_carica.gd >"$LOG" 2>&1
esito=$?
grep -E '^(Salvato|Ricaricato|=== Salva|  |::error::)' "$LOG" | head -60
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -30
	exit 1
fi
if ! grep -q "=== Salva e carica" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

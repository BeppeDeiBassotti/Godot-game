#!/usr/bin/env bash
# Registro della partita (GameLog, F4/F8): sulla scena vera uno sparo e una nota segnata
# devono finire nel file del registro (chi ha sentito, da quanto lontano, la nota). Venti secondi.
# Uso: tools/ci/registro_partita.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/registro_partita.gd -- --registro >"$LOG" 2>&1
esito=$?
sed -n '/=== Registro/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|^ +at: |rumore \(porta\)' | head -60
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Esito" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

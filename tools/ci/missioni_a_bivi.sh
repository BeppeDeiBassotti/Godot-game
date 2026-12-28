#!/usr/bin/env bash
# Le missioni con i finali nel paese vero: proposta e finale nella finestra di dialogo, conseguenze di ogni finale, chiusure da sole. (tests/soak/missioni_a_bivi.gd)
# Uso: tools/ci/missioni_a_bivi.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/missioni_a_bivi.gd >"$LOG" 2>&1
esito=$?
grep -E '^PROBLEMA|^Missioni a bivi' "$LOG" | head -40
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -qE "^Missioni a bivi: .* ok$" "$LOG"; then
	echo "::error::Le missioni con i finali non sono andate fino in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

#!/usr/bin/env bash
# La ricaduta di Gigi nel paese vero: chi viene a saperlo, Rosa, Nino, il segreto che scappa, fuori di casa e ritorno. (tests/soak/ricaduta_di_gigi.gd)
# Uso: tools/ci/ricaduta_di_gigi.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/ricaduta_di_gigi.gd >"$LOG" 2>&1
esito=$?
grep -E '^PROBLEMA|^Ricaduta di Gigi' "$LOG" | head -40
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -qE "^Ricaduta di Gigi: .* ok$" "$LOG"; then
	echo "::error::La ricaduta di Gigi non è andata fino in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

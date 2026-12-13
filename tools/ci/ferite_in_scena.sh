#!/usr/bin/env bash
# Ferite in scena: spari alle gambe (zoppica, striscia, soccorso) e alla testa (attimo della morte, poi il fantoccio)

# Uso: tools/ci/ferite_in_scena.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/ferite_in_scena.gd >"$LOG" 2>&1
esito=$?
sed -n '/=== Ferite in scena/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: ' | head -70
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Ferite in scena" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

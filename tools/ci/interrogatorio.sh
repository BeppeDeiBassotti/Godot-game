#!/usr/bin/env bash
# L'interrogatorio (LawTalk, Defense): sulla scena vera l'appuntato contesta un fatto sentito dire; il
# giocatore dà un alibi vero (verificato: libero), poi uno falso (scoperto: ripreso, niente più difese),
# fa resistenza e viene interrogato in cella. Dura circa un minuto.
# Uso: tools/ci/interrogatorio.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG="$(mktemp)"
"$GODOT" --headless --fixed-fps 30 --path . --script res://tests/soak/interrogatorio.gd >"$LOG" 2>&1
esito=$?
sed -n '/^=== /,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: |^\[allarme\]' | head -80
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Fine:" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

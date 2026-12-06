#!/usr/bin/env bash
# Copertura delle voci (scheda 19): legge le voci di ogni abitante e dice dove non ha
# parole sue, dove ne ha una sola e quali frasi sono doppie. Fallisce per una situazione
# che nessun codice chiede (refuso), per una scena scritta a mano con un errore, e se la
# copertura totale scende sotto il minimo: una voce ha perso frasi.
# Uso: tools/ci/copertura_voci.sh [percorso/di/godot] [opzioni della prova, es. solo=rosa]
set -u
GODOT="${1:-godot}"
shift || true
# Il minimo sale insieme alle voci: chi alza la copertura alza anche questo numero
# (un punto sotto la misura, così un ritocco non fa fallire la CI).
MINIMO=80
LOG="$(mktemp)"
"$GODOT" --headless --path . --script res://tests/soak/copertura_voci.gd -- "minimo=$MINIMO" "$@" >"$LOG" 2>&1
esito=$?
sed -n '/=== Copertura delle voci/,$p' "$LOG" | grep -vE 'ObjectDB|resources still in use|RID allocations|PagedAllocator|instance dependency|^ +at: '
if grep -qE 'SCRIPT ERROR|Parse Error' "$LOG"; then
	echo "::error::Errori di script durante la prova:"
	grep -E -A2 'SCRIPT ERROR|Parse Error' "$LOG" | head -20
	exit 1
fi
if ! grep -q "=== Copertura totale" "$LOG"; then
	echo "::error::La prova non è arrivata in fondo."
	tail -20 "$LOG"
	exit 1
fi
exit "$esito"

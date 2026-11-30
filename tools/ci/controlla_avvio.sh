#!/usr/bin/env bash
# Controllo di avvio: importa il progetto, carica ogni script e scena come fa
# l'editor (tools/ci/carica_tutto.gd) e fa girare la scena principale per
# qualche secondo in headless. Fallisce se Godot segnala errori di script
# (file che non si caricano, errori di parse, errori a runtime).
# Uso: tools/ci/controlla_avvio.sh [percorso/di/godot]
set -u
GODOT="${1:-godot}"
LOG_DIR="$(mktemp -d)"
FRAMES="${FRAMES_AVVIO:-1500}"

# Righe che indicano un errore vero negli script del progetto.
PATTERN='SCRIPT ERROR|Parse Error|Failed to load script|Compile Error|Invalid call|Invalid access|Cannot call method'

"$GODOT" --headless --path . --import >"$LOG_DIR/import.log" 2>&1
"$GODOT" --headless --path . --quit-after "$FRAMES" >"$LOG_DIR/avvio.log" 2>&1

errori=0
if ! "$GODOT" --headless --path . --script res://tools/ci/carica_tutto.gd >"$LOG_DIR/carica.log" 2>&1; then
	echo "::error::Alcuni script o scene non si caricano:"
	grep -E "NON SI CARICA|$PATTERN" "$LOG_DIR/carica.log" | head -60
	errori=1
fi
# Avvisi di GDScript (variabili non tipizzate, divisioni intere, nomi che ne nascondono
# altri...): li si trasforma in errori con un override.cfg temporaneo e si ricarica
# tutto. Nell'editor restano avvisi gialli, ma in main non ne deve entrare nessuno.
if [ -e override.cfg ]; then
	echo "::error::C'è già un override.cfg nel progetto: toglilo (non va committato)."
	errori=1
else
	"$GODOT" --headless --path . --script res://tools/ci/elenca_avvisi.gd 2>/dev/null | grep -E '^\[debug\]$|^gdscript/warnings/' >override.cfg
	"$GODOT" --headless --path . --script res://tools/ci/carica_tutto.gd >"$LOG_DIR/avvisi.log" 2>&1
	rm -f override.cfg
	if grep -q "Warning treated as error" "$LOG_DIR/avvisi.log"; then
		echo "::error::Avvisi di GDScript (correggili, nell'editor sono i punti gialli nel Debugger):"
		grep -A1 "Warning treated as error" "$LOG_DIR/avvisi.log" | grep -v '^--$' | head -80
		errori=1
	fi
fi

for f in import avvio; do
	if grep -E "$PATTERN" "$LOG_DIR/$f.log" >"$LOG_DIR/$f.err"; then
		echo "::error::Errori di script durante $f:"
		# Ogni errore con la riga successiva (di solito dice file e riga).
		grep -E -A1 "$PATTERN" "$LOG_DIR/$f.log" | head -60
		errori=1
	fi
done

if ! grep -q "Navmesh del paese pronta" "$LOG_DIR/avvio.log"; then
	echo "::error::La scena del paese non è partita (manca 'Navmesh del paese pronta')."
	tail -30 "$LOG_DIR/avvio.log"
	errori=1
fi

if [ "$errori" -eq 0 ]; then
	echo "Avvio pulito: $(grep 'Navmesh del paese pronta' "$LOG_DIR/avvio.log")"
fi
exit "$errori"

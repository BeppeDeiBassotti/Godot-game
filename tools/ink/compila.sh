#!/usr/bin/env bash
# Compila le scene in Ink (data/dialogue/ink/*.ink) nel JSON che legge il gioco, come fa
# "File > Export to JSON" di Inky. Scarica inklecate (il compilatore di inkle) la prima volta.
# Uso: tools/ink/compila.sh            riscrive i .json
#      tools/ink/compila.sh --controlla  non scrive niente: fallisce se un .json è vecchio
set -euo pipefail
VERSIONE="v1.1.1"   # la stessa che legge addons/inkgd (inkVersion 21)
DIR_INK="data/dialogue/ink"
CACHE="${INKLECATE_DIR:-${TMPDIR:-/tmp}/inklecate-$VERSIONE}"
if [ ! -x "$CACHE/inklecate" ]; then
	mkdir -p "$CACHE"
	curl -sSL -o "$CACHE/inklecate.zip" "https://github.com/inkle/ink/releases/download/$VERSIONE/inklecate_linux.zip"
	unzip -qo "$CACHE/inklecate.zip" -d "$CACHE"
	chmod +x "$CACHE/inklecate"
fi
errori=0
for ink in "$DIR_INK"/*.ink; do
	[ -e "$ink" ] || continue
	json="${ink%.ink}.json"
	tmp="$(mktemp)"
	if ! "$CACHE/inklecate" -o "$tmp" "$ink" >"$tmp.log" 2>&1; then
		echo "::error::$ink non si compila:"
		cat "$tmp.log"
		errori=1
		continue
	fi
	if [ "${1:-}" = "--controlla" ]; then
		# confronto del contenuto (Inky e inklecate possono mettere spazi diversi)
		if ! python3 -I -c 'import json,sys; sys.exit(0 if json.load(open(sys.argv[1],encoding="utf-8-sig"))==json.load(open(sys.argv[2],encoding="utf-8-sig")) else 1)' "$tmp" "$json" 2>/dev/null; then
			echo "::error::$json non corrisponde a $ink: in Inky fai File > Export to JSON (o lancia tools/ink/compila.sh)."
			errori=1
		fi
	else
		cp "$tmp" "$json"
		echo "Scritto $json"
	fi
	rm -f "$tmp" "$tmp.log"
done
exit "$errori"

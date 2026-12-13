class_name EventLog
extends RefCounted
## Il registro della partita (scheda dei problemi di gioco): tutto quello che succede mentre
## si gioca, in righe brevi con l'ora del gioco e una categoria. Logica pura: tiene le
## ultime righe in memoria, raggruppa le ripetizioni e scrive il testo di ogni riga.
## Il file e la finestra a sinistra (F4) li fa l'autoload GameLog; qui niente nodi.

## VEDE, SENTE e VOCI sono i sensi degli abitanti: chi si accorge di chi (e con cosa in mano),
## chi sente un rumore e da che distanza, chi racconta cosa a chi. DIALOGO: i dialoghi col
## giocatore battuta per battuta (righe offerte, scelte, frasi scritte, risposte e la situazione).
enum Kind { ERRORE, AVVISO, BLOCCO, IA, PRESTAZIONI, NOTA, EVENTO, AZIONE, ORA, VEDE, SENTE, VOCI, SFERA, DIALOGO }

## Come si scrive la categoria nel file (larghezza fissa, così le righe si leggono in colonna).
const TAGS := {
	Kind.ERRORE: "ERRORE", Kind.AVVISO: "AVVISO", Kind.BLOCCO: "BLOCCO", Kind.IA: "IA",
	Kind.PRESTAZIONI: "LENTO", Kind.NOTA: "NOTA", Kind.EVENTO: "EVENTO", Kind.AZIONE: "AZIONE",
	Kind.ORA: "ORA", Kind.VEDE: "VEDE", Kind.SENTE: "SENTE", Kind.VOCI: "VOCI",
	Kind.SFERA: "SFERA", Kind.DIALOGO: "DIALOGO",
}
## I problemi: quelli che contano a fine partita nel riassunto.
const PROBLEMS: Array[Kind] = [Kind.ERRORE, Kind.AVVISO, Kind.BLOCCO, Kind.IA, Kind.PRESTAZIONI, Kind.NOTA]
## Le righe che restano nel file anche quando è diventato grande (i problemi e le
## domande alla sfera onnisciente, che servono a capire cosa non va).
const KEEP_WHEN_BIG: Array[Kind] = [Kind.ERRORE, Kind.AVVISO, Kind.BLOCCO, Kind.IA, Kind.PRESTAZIONI, Kind.NOTA, Kind.SFERA]
## La stessa riga entro tanti millisecondi non si ripete: sale il conto ("×3").
const REPEAT_MS := 10000
## Quante righe tiene in memoria per la finestra.
const KEEP := 200

## Una riga del registro.
class Entry:
	var kind: Kind
	var clock: String
	var text: String
	var at_ms: int
	var count: int = 1
	## Gli abitanti di cui parla la riga (per la finestra filtrata su uno solo).
	var who: Array[StringName] = []
	## Numero progressivo della riga (per chi legge solo quelle nuove: since()).
	var serial: int = 0

	func _init(k: Kind, c: String, t: String, ms: int, w: Array[StringName]) -> void:
		kind = k
		clock = c
		text = t
		at_ms = ms
		who = w


var entries: Array[Entry] = []
## Quante righe per categoria (contando le ripetizioni).
var totals: Dictionary = {}  # Kind -> int
var _last_by_text: Dictionary = {}  # "kind|testo" -> Entry
var _serial := 0


## Aggiunge una riga. Restituisce la riga nuova, oppure null se era la stessa di poco fa
## (allora sale solo il suo conto).
func add(kind: Kind, text: String, clock: String, now_ms: int, who: Array[StringName] = []) -> Entry:
	totals[kind] = int(totals.get(kind, 0)) + 1
	var key := "%d|%s" % [kind, text]
	var old: Entry = _last_by_text.get(key)
	if old != null and now_ms - old.at_ms < REPEAT_MS:
		old.count += 1
		old.at_ms = now_ms
		return null
	var e := Entry.new(kind, clock, text, now_ms, who)
	_serial += 1
	e.serial = _serial
	_last_by_text[key] = e
	entries.append(e)
	if entries.size() > KEEP:
		var gone: Entry = entries.pop_front()
		var gone_key := "%d|%s" % [gone.kind, gone.text]
		if _last_by_text.get(gone_key) == gone:
			_last_by_text.erase(gone_key)
	return e


## Le ultime `n` righe che la finestra mostra; con `with_actions` falso salta le azioni
## degli abitanti e i cambi d'ora (la vista "eventi"); con `only` solo le righe su quell'abitante.
func recent(n: int, with_actions: bool, only: StringName = &"") -> Array[Entry]:
	var out: Array[Entry] = []
	for i in range(entries.size() - 1, -1, -1):
		var e := entries[i]
		if not with_actions and (e.kind == Kind.AZIONE or e.kind == Kind.ORA):
			continue
		if only != &"" and not e.who.has(only):
			continue
		out.push_front(e)
		if out.size() >= n:
			break
	return out


## Le righe dopo il numero `serial` (0 = tutte quelle tenute), come dizionari semplici:
## {serial, ora, chi, tipo, testo, volte}. Per chi legge il registro da fuori.
func since(serial: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for e: Entry in entries:
		if e.serial > serial:
			out.append({"serial": e.serial, "ora": e.clock, "chi": e.who.duplicate(), "tipo": String(TAGS[e.kind]).to_lower(),
				"testo": e.text, "volte": e.count})
	return out


## Quanti problemi in tutto (errori, avvisi, blocchi, IA strana, lentezze, note).
func problem_count() -> int:
	var n := 0
	for k: Kind in PROBLEMS:
		n += int(totals.get(k, 0))
	return n


## La riga per il file: "g2 14:05  BLOCCO  testo".
static func file_line(e: Entry) -> String:
	return "%s  %-6s  %s" % [e.clock, TAGS[e.kind], e.text]


## La riga per la finestra: "14:05 testo ×3".
static func panel_line(e: Entry) -> String:
	var hour := e.clock.get_slice(" ", 1) if e.clock.contains(" ") else e.clock
	return "%s %s%s" % [hour, e.text, " ×%d" % e.count if e.count > 1 else ""]


## Il riassunto di fine partita: quante righe per categoria.
func summary() -> String:
	var parts: PackedStringArray = []
	for k: Kind in TAGS:
		if int(totals.get(k, 0)) > 0:
			parts.append("%s %d" % [TAGS[k], int(totals[k])])
	return ", ".join(parts) if not parts.is_empty() else "niente"


## Un abitante che cambia idea di continuo: tiene i cambi d'azione recenti e dice quando
## sono troppi in poco tempo (stesso tempo reale, in millisecondi).
class FlipWatch:
	const WINDOW_MS := 30000
	const LIMIT := 6
	var _changes: Dictionary = {}  # npc -> Array of [ms, nome azione]
	var _warned_at: Dictionary = {}  # npc -> ms

	## Segna che `npc` è passato all'azione `action`. Restituisce il giro di azioni
	## ("orto → osteria → orto …") se ha cambiato troppe volte, "" altrimenti.
	func changed(npc: StringName, action: String, now_ms: int) -> String:
		var list: Array = _changes.get(npc, [])
		list.append([now_ms, action])
		while not list.is_empty() and now_ms - int(list[0][0]) > WINDOW_MS:
			list.pop_front()
		_changes[npc] = list
		if list.size() < LIMIT:
			return ""
		if now_ms - int(_warned_at.get(npc, -WINDOW_MS)) < WINDOW_MS:
			return ""
		_warned_at[npc] = now_ms
		var names: PackedStringArray = []
		for item: Array in list:
			names.append(String(item[1]))
		return " → ".join(names)


## I fotogrammi: dice quando il gioco scatta (un fotogramma lunghissimo) o va lento
## per un po' (pochi fotogrammi al secondo di media).
class FrameWatch:
	const HITCH_SECONDS := 0.25
	const SLOW_FPS := 25.0
	const WINDOW_SECONDS := 5.0
	## Dopo un avviso dello stesso tipo, quanto aspettare prima del prossimo.
	const QUIET_SECONDS := 30.0
	var _sum := 0.0
	var _frames := 0
	var _since_hitch := QUIET_SECONDS
	var _since_slow := QUIET_SECONDS

	## Un fotogramma lungo `delta` secondi reali. Restituisce "" o il testo dell'avviso.
	func frame(delta: float) -> String:
		_since_hitch += delta
		_since_slow += delta
		if delta >= HITCH_SECONDS:
			# lo scatto non conta nella media: la media dice la lentezza che dura
			if _since_hitch >= 5.0:
				_since_hitch = 0.0
				return "scatto: un fotogramma di %d ms" % roundi(delta * 1000.0)
			return ""
		_sum += delta
		_frames += 1
		if _sum < WINDOW_SECONDS:
			return ""
		var fps := _frames / _sum
		_sum = 0.0
		_frames = 0
		if fps < SLOW_FPS and _since_slow >= QUIET_SECONDS:
			_since_slow = 0.0
			return "il gioco va lento: %.0f fotogrammi al secondo" % fps
		return ""

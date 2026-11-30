class_name DirectorLogic
extends RefCounted
## Il "regista" discreto: una volta all'ora misura il polso del paese (VillagePulse),
## decide in che stato è (piatto, vivo, teso) e se far scattare uno storylet. Logica
## pura, la usa l'autoload Director. Piano in docs/schede/09_regista.md.

## Piatto: serve una scossa. Vivo: va bene così. Teso: niente che divida.
enum State { FLAT, LIVELY, TENSE }

const STATE_NAMES := {State.FLAT: "piatto", State.LIVELY: "vivo", State.TENSE: "teso"}
## Sotto questa tensione il paese è calmo; sopra HIGH_TENSION è teso.
const BORED_TENSION := 20.0
const HIGH_TENSION := 60.0
## Ore di calma dopo le quali un paese calmo diventa piatto.
const FLAT_AFTER_HOURS := 48.0
## Un salto di tensione così in un'ora è un fatto notevole anche se non l'ha voluto
## il regista (un furto, una lite nata da sola): la calma riparte da zero.
const NOTABLE_JUMP := 8.0
## Quanti eventi tiene in memoria.
const HISTORY := 12

var pulse: VillagePulse
var state := State.LIVELY
## Ora di gioco dell'ultimo fatto notevole (evento del regista o salto di tensione).
var last_notable := 0.0
## Gli ultimi eventi scattati: {"id", "name", "hour"}.
var history: Array[Dictionary] = []
var storylets: Array[Storylet] = []

## La tensione dell'ora prima (-1 = mai misurata), per accorgersi dei salti.
var last_tension := -1.0


## La tensione misurata all'ultima ora.
var tension: float:
	get:
		return pulse.tension if pulse != null else 0.0


## Misura il paese e aggiorna stato e calma, senza far scattare niente.
func observe(minds: Dictionary, ctx: WorldContext) -> void:
	var now := ctx.total_hours()
	pulse = VillagePulse.measure(minds, ctx)
	if last_tension < 0.0:
		last_notable = now  # la partita comincia adesso: la calma si conta da qui
	elif pulse.tension - last_tension >= NOTABLE_JUMP:
		last_notable = now
	last_tension = pulse.tension
	if pulse.tension >= HIGH_TENSION:
		state = State.TENSE
	elif pulse.tension < BORED_TENSION and calm_hours(now) >= FLAT_AFTER_HOURS:
		state = State.FLAT
	else:
		state = State.LIVELY


## Chiamata una volta per ora di gioco. Attiva al massimo uno storylet.
func check(minds: Dictionary, ctx: WorldContext) -> Storylet:
	observe(minds, ctx)
	if state == State.TENSE:
		return null
	for s in storylets:
		if s.is_available() and s.can_trigger(minds, ctx):
			# TODO(milestone 5): scelta pesata secondo lo stato e il tipo di storylet (PR R2).
			s.apply(minds, ctx)
			_note(s, ctx.total_hours())
			return s
	return null


## Da quante ore non succede niente di notevole.
func calm_hours(now: float) -> float:
	return maxf(now - last_notable, 0.0)


func last_event() -> Dictionary:
	return history.back() if not history.is_empty() else {}


## Riga per F3: "paese: tensione 34 (vivo, calmo da 2 giorni), coesione +12, umore 61".
func line(now: float) -> String:
	if pulse == null:
		return "paese: -"
	var text := "paese: tensione %.0f (%s, calmo da %s), coesione %+.0f, umore %.0f" % [
		pulse.tension, STATE_NAMES[state], _span(calm_hours(now)), pulse.cohesion, pulse.mood]
	return text


## Riga di dettaglio per la vista completa di F3: da cosa viene la tensione e l'ultimo evento.
func detail(now: float) -> String:
	var parts: PackedStringArray = []
	if pulse != null and not pulse.causes.is_empty():
		parts.append("tensione da: " + pulse.why())
	var last := last_event()
	if not last.is_empty():
		parts.append("ultimo evento: %s, %s fa" % [last["name"], _span(now - float(last["hour"]))])
	return " · ".join(parts)


func to_dict() -> Dictionary:
	return {"last_notable": last_notable, "last_tension": last_tension, "history": history.duplicate(true),
		"fired": storylets.filter(func(s: Storylet) -> bool: return s.has_fired).map(func(s: Storylet) -> String: return String(s.id))}


func load_dict(d: Dictionary) -> void:
	last_notable = float(d.get("last_notable", 0.0))
	last_tension = float(d.get("last_tension", -1.0))
	history.clear()
	for e: Dictionary in d.get("history", []):
		history.append({"id": String(e.get("id", "")), "name": String(e.get("name", "")), "hour": float(e.get("hour", 0.0))})
	var fired: Array = d.get("fired", [])
	for s in storylets:
		s.has_fired = fired.has(String(s.id))
	pulse = null


func _note(s: Storylet, now: float) -> void:
	last_notable = now
	history.append({"id": String(s.id), "name": s.display_name, "hour": now})
	if history.size() > HISTORY:
		history.pop_front()


static func _span(hours: float) -> String:
	if hours < 1.0:
		return "poco"
	if hours < 24.0:
		return "%d ore" % int(hours)
	var days := int(hours / 24.0)
	return "1 giorno" if days == 1 else "%d giorni" % days

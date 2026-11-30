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
## Quanto conta la probabilità di uno storylet secondo lo stato del paese e il suo
## tipo: piatto = serve una scossa; teso = solo quello che ricuce.
const FACTORS := {
	State.FLAT: {Storylet.Kind.DIVIDES: 1.5, Storylet.Kind.UNITES: 0.5, Storylet.Kind.STRANGE: 1.5},
	State.LIVELY: {Storylet.Kind.DIVIDES: 0.5, Storylet.Kind.UNITES: 0.5, Storylet.Kind.STRANGE: 0.3},
	State.TENSE: {Storylet.Kind.DIVIDES: 0.0, Storylet.Kind.UNITES: 1.5, Storylet.Kind.STRANGE: 0.0},
}
## Un fatto brutto visto da qualcuno (un furto, una porta forzata, uno trovato in casa)
## conta come un evento se pesa almeno così: la calma riparte e il regista aspetta
## fino a REST_PER_FACT ore prima di aggiungere del suo.
const NOTABLE_WEIGHT := 20.0
const REST_PER_FACT := 12.0
## Quanti eventi tiene in memoria.
const HISTORY := 12

var pulse: VillagePulse
var state := State.LIVELY
## Ora di gioco dell'ultimo fatto notevole (evento del regista o salto di tensione).
var last_notable := 0.0
## Gli ultimi eventi scattati: {"id", "name", "hour"}.
var history: Array[Dictionary] = []
var storylets: Array[Storylet] = []
## Quando è scattato l'ultima volta ogni storylet: id -> ora di gioco.
var fired: Dictionary = {}
## Fino a che ora il regista non fa scattare altro.
var resting_until := 0.0
var world_events: Array[Dictionary] = []
## L'evento che dura ed è ancora in corso: {"id", "until", "cast"}; vuoto = nessuno.
var ongoing: Dictionary = {}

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


## Chiamata una volta per ora di gioco. Fa scattare al massimo uno storylet: tra
## quelli che possono, ognuno pesa la sua `chance` per il fattore dello stato del paese.
func check(minds: Dictionary, ctx: WorldContext) -> Storylet:
	observe(minds, ctx)
	var now := ctx.total_hours()
	if not ongoing.is_empty():
		if now < float(ongoing["until"]):
			return null
		_finish(minds, ctx)
	if now < resting_until:
		return null
	var ready: Array[Storylet] = []
	var weights: Array[float] = []
	var nothing := 1.0
	var casts := {}
	for s in storylets:
		var w := weight_of(s)
		if w <= 0.0 or not is_available(s, now):
			continue
		var found: Variant = s.try_cast(minds, ctx, state, ctx.rng)
		if found == null:
			continue
		casts[s.id] = found
		ready.append(s)
		weights.append(w)
		nothing *= 1.0 - minf(w, 1.0)
	if ready.is_empty() or ctx.rng.randf() >= 1.0 - nothing:
		return null
	var chosen := ready[ctx.rng.rand_weighted(PackedFloat32Array(weights))]
	var cast: Dictionary = casts[chosen.id]
	world_events.append_array(chosen.apply(minds, ctx, cast))
	_note(chosen, now, cast, minds)
	if chosen.duration_hours > 0.0:
		var saved := {}
		for role: StringName in cast:
			saved[String(role)] = String(cast[role])
		ongoing = {"id": String(chosen.id), "until": now + chosen.duration_hours, "cast": saved}
	return chosen


## Chiude l'evento in corso: effetti finali con i protagonisti di allora.
func _finish(minds: Dictionary, ctx: WorldContext) -> void:
	var cast := {}
	for role: String in ongoing.get("cast", {}):
		cast[StringName(role)] = StringName(ongoing["cast"][role])
	for s in storylets:
		if String(s.id) == String(ongoing["id"]):
			world_events.append_array(s.finish(minds, ctx, cast))
	last_notable = ctx.total_hours()
	ongoing = {}


## Quanto pesa uno storylet adesso: la sua probabilità per il fattore dello stato.
func weight_of(s: Storylet) -> float:
	return s.chance * float(FACTORS[state][s.kind])


## Falso se è già scattato e non può ancora (o mai più) scattare di nuovo.
func is_available(s: Storylet, now: float) -> bool:
	if not fired.has(String(s.id)):
		return true
	return not s.once and now - float(fired[String(s.id)]) >= s.cooldown_days * 24.0


## Le cose da far succedere nel mondo dopo l'ultimo evento (suoni...): le prende e le
## esegue l'autoload Director.
func take_world_events() -> Array[Dictionary]:
	var out := world_events.duplicate()
	world_events.clear()
	return out


## Per F3: ogni storylet e perché non scatta ("La campana: nebbioso").
func candidates(minds: Dictionary, ctx: WorldContext) -> PackedStringArray:
	var out: PackedStringArray = []
	var now := ctx.total_hours()
	for s in storylets:
		var why := "può scattare"
		if not ongoing.is_empty():
			why = "in corso" if String(ongoing["id"]) == String(s.id) else "c'è un altro evento in corso"
		elif now < resting_until:
			why = "il regista riposa ancora %s" % _span(resting_until - now)
		elif not is_available(s, now):
			why = "già successo"
		elif weight_of(s) <= 0.0:
			why = "non con il paese %s" % STATE_NAMES[state]
		else:
			var missing := s.blocked_by(minds, ctx, state)
			if missing != "":
				why = "manca " + missing
		out.append("%s: %s" % [s.display_name, why])
	return out


## È successo qualcosa che il regista non ha deciso (di solito l'ha fatto il giocatore):
## un fatto di peso `weight` (negativo = brutto) visto da qualcuno. Se è abbastanza
## grave il paese ha già di che parlare: il regista sta fermo per un po'.
func notable(now: float, weight: float) -> void:
	if weight > -NOTABLE_WEIGHT:
		return
	last_notable = now
	resting_until = maxf(resting_until, now + REST_PER_FACT * minf(absf(weight) / 60.0, 1.0))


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
		"fired": fired.duplicate(), "resting_until": resting_until, "ongoing": ongoing.duplicate(true)}


func load_dict(d: Dictionary) -> void:
	last_notable = float(d.get("last_notable", 0.0))
	last_tension = float(d.get("last_tension", -1.0))
	resting_until = float(d.get("resting_until", 0.0))
	history.clear()
	for e: Dictionary in d.get("history", []):
		history.append({"id": String(e.get("id", "")), "name": String(e.get("name", "")), "hour": float(e.get("hour", 0.0))})
	ongoing = (d.get("ongoing", {}) as Dictionary).duplicate(true)
	fired.clear()
	var saved: Dictionary = d.get("fired", {})
	for id: String in saved:
		fired[id] = float(saved[id])
	pulse = null


func _note(s: Storylet, now: float, cast: Dictionary = {}, minds: Dictionary = {}) -> void:
	last_notable = now
	fired[String(s.id)] = now
	resting_until = now + s.rest_hours
	var title := s.display_name
	var names: PackedStringArray = []
	for id: StringName in cast.values():
		names.append((minds[id] as NpcMind).display_name.get_slice(" ", 0) if minds.has(id) else String(id))
	if not names.is_empty():
		title += " (%s)" % ", ".join(names)
	history.append({"id": String(s.id), "name": title, "hour": now})
	if history.size() > HISTORY:
		history.pop_front()


static func _span(hours: float) -> String:
	if hours < 1.0:
		return "poco"
	if hours < 24.0:
		return "%d ore" % int(hours)
	var days := int(hours / 24.0)
	return "1 giorno" if days == 1 else "%d giorni" % days

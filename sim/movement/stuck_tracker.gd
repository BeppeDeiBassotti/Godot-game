class_name StuckTracker
extends RefCounted
## Si accorge che un personaggio vuole camminare ma non avanza, e dice quale
## rimedio provare, dal più leggero al più drastico (logica pura: il corpo la
## esegue, vedi actors/npc/npc_navigation.gd).
##
## "Non avanza" = resta entro `RADIUS` metri dal punto in cui è cominciato il
## guaio. Fare un passo indietro e tornare lì non conta come avanzare: così i
## rimedi salgono di grado invece di ripetersi all'infinito.

enum Step {
	NONE,
	REPATH,        ## ricalcola il percorso (e scavalca il gradino, se c'è)
	BACK_OFF,      ## torna indietro di qualche passo e riprova da un'altra parte
	PASS_THROUGH,  ## chiede permesso: per un momento passa attraverso gli altri personaggi
	RESCUE,        ## si rimette sul percorso (era finito fuori dalla zona camminabile)
	GIVE_UP,       ## chiede aiuto e rinuncia: la mente sceglie altro
}

## Raggio (m) entro cui il personaggio è considerato ancora fermo allo stesso punto.
const RADIUS := 1.2
## Avanzare verso la meta (scheda 24, A2): chi fa avanti e indietro di due metri, o gira
## attorno a un mobile, si muove ma non si avvicina. Se la strada che gli resta (lungo
## il percorso) non scende di almeno PROGRESS_STEP metri per NO_PROGRESS_GRACE secondi,
## da lì in poi il tempo conta come fermo e i rimedi salgono come per chi è piantato.
const PROGRESS_STEP := 0.5
const NO_PROGRESS_GRACE := 3.0
## Un percorso nuovo più lungo di tanto (m) è un giro diverso, non un'oscillazione.
const REPLAN_SLACK := 2.0
## Secondi senza avanzare dopo cui scatta ogni rimedio.
const AFTER_SECONDS := {
	Step.REPATH: 1.5,
	Step.BACK_OFF: 3.0,
	Step.PASS_THROUGH: 5.5,
	Step.RESCUE: 8.5,
	Step.GIVE_UP: 12.0,
}

## Secondi passati a voler camminare senza allontanarsi da `origin`.
var stalled := 0.0
## Dove è cominciato il guaio in corso.
var origin := Vector3.ZERO
## L'ultimo rimedio già proposto per il guaio in corso.
var last_step := Step.NONE
## Quante volte di fila ha dovuto rinunciare senza mai riuscire ad allontanarsi.
var give_ups := 0
## Secondi passati senza avvicinarsi alla meta (lungo il percorso), anche muovendosi.
var no_progress := 0.0
var _has_origin := false
var _best_remaining := INF


## Da chiamare a ogni passo di fisica. Restituisce un rimedio solo nel momento
## in cui scatta (una volta sola per grado), altrimenti NONE. `remaining` = metri di
## strada che gli restano lungo il percorso (negativo = non si sa: conta solo il fermo).
func update(delta: float, wants_to_move: bool, position: Vector3, remaining := -1.0) -> Step:
	var wandering := _track_progress(delta, wants_to_move, remaining)
	if not _has_origin or position.distance_to(origin) > RADIUS:
		if _has_origin and not wandering:
			give_ups = 0  # si è mosso davvero
		_has_origin = true
		origin = position
		if not wandering:
			stalled = 0.0
			last_step = Step.NONE
			return Step.NONE
	if not wants_to_move:
		return Step.NONE  # fermo apposta: il tempo non conta
	stalled += delta
	var due := Step.NONE
	for step: Step in AFTER_SECONDS:
		if stalled >= float(AFTER_SECONDS[step]) and step > due:
			due = step
	if due <= last_step:
		return Step.NONE
	last_step = due
	if due == Step.GIVE_UP:
		give_ups += 1
		stalled = 0.0
		last_step = Step.NONE  # se ci riprova, ricomincia dal rimedio più leggero
	return due


## Tiene il conto della strada che resta; true se si muove senza avvicinarsi da più di
## NO_PROGRESS_GRACE secondi (allora spostarsi di qualche metro non azzera il guaio).
func _track_progress(delta: float, wants_to_move: bool, remaining: float) -> bool:
	if remaining < 0.0 or not wants_to_move:
		return false
	if remaining < _best_remaining - PROGRESS_STEP:
		_best_remaining = remaining
		no_progress = 0.0
		return false
	no_progress += delta
	return no_progress >= NO_PROGRESS_GRACE


## Ha ricalcolato il percorso e la strada nuova è molto più lunga (una porta chiusa, un
## giro diverso): da lì si misura da capo, senza contare il tempo già perso come fermo.
## Una strada simile (chi oscilla ricalcola sempre la stessa) non azzera niente.
func replanned(remaining: float) -> void:
	if remaining >= 0.0 and remaining > _best_remaining + REPLAN_SLACK:
		_best_remaining = remaining


## La meta è cambiata: la strada che resta si misura da capo.
func new_goal() -> void:
	_best_remaining = INF
	no_progress = 0.0


## Vero se non avanza da abbastanza tempo da doversene preoccupare.
func is_stalled() -> bool:
	return stalled >= float(AFTER_SECONDS[Step.REPATH])


## Azzera tutto: è arrivato, o ha cambiato meta.
func reset() -> void:
	stalled = 0.0
	last_step = Step.NONE
	_has_origin = false
	new_goal()


func to_dict() -> Dictionary:
	return {
		"stalled": stalled,
		"origin": [origin.x, origin.y, origin.z],
		"last_step": Step.keys()[last_step],
		"give_ups": give_ups,
		"has_origin": _has_origin,
	}


static func from_dict(d: Dictionary) -> StuckTracker:
	var t := StuckTracker.new()
	t.stalled = float(d.get("stalled", 0.0))
	var o: Array = d.get("origin", [0.0, 0.0, 0.0])
	t.origin = Vector3(o[0], o[1], o[2])
	t.last_step = Step.keys().find(d.get("last_step", "NONE")) as Step
	t.give_ups = int(d.get("give_ups", 0))
	t._has_origin = bool(d.get("has_origin", false))
	return t

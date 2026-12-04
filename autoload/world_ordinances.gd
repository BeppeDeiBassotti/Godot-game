class_name WorldOrdinances
extends RefCounted
## Aiutante di WorldState (come WorldLaw): le ordinanze del sindaco nel paese vivo
## (scheda 17). Collega le regole pure (Ordinances) e lo stato (OrdinanceBook, in
## WorldState.ordinances) alle menti e ai ricordi (RumorBus). La multa poi la fa
## l'appuntato come sempre (WorldLaw, con le multe di OrdinanceBook.fines()).
##
## - post_all(): all'avvio affigge i manifesti di data/ordinanze/.
## - picked(): qualcuno ha raccolto un fungo; chi lo vede senza patentino se lo ricorda.
## - peed(): qualcuno ha fatto pipì all'aperto; chi lo vede nell'abitato ci resta male.
## - check(): a ogni tick della sua mente, l'appuntato nota chi gira armato nell'abitato.

const DIR := "res://data/ordinanze/"
## Da quanti metri l'appuntato nota un abitante armato (gli abitanti non hanno Awareness
## tra loro: conta la distanza, come per chi vede fare pipì).
const OFFICER_SIGHT := 14.0
## Da quanti metri un abitante si accorge di un altro che fa pipì.
const PEE_SIGHT := 12.0
## Chiave in NpcMind.reaction_watch: id -> giorno in cui l'appuntato ha già preso nota.
const ARMED_KEY := "ordinanza_armi"

var _w: Node  # WorldState


func _init(world: Node) -> void:
	_w = world


## Affigge le ordinanze dei dati (all'avvio: quali sono in vigore lo dicono i dati, non
## il salvataggio).
func post_all() -> void:
	var book: OrdinanceBook = _w.ordinances
	if not DirAccess.dir_exists_absolute(DIR):
		return
	for file in DirAccess.get_files_at(DIR):
		var path := DIR + file.trim_suffix(".remap")
		if path.ends_with(".tres"):
			book.post(load(path) as OrdinanceDefinition)


## `who` ha raccolto `item` in `pos`: se è un fungo e non ha il patentino, chi lo vede se
## lo ricorda (e l'appuntato lo multa, se lo sa).
func picked(who: StringName, item: ItemInstance, pos: Vector3) -> void:
	if item == null:
		return
	var def := Ordinances.forage_breach(_w.ordinances, who, item.definition, pos, GameClock.time.day(), GameClock.time.total_hours)
	if def == null:
		return
	var witnesses := _witnesses(who, pos, PEE_SIGHT)
	if witnesses.is_empty():
		return
	_report(who, def.verb, pos, witnesses)


## `who` ha fatto pipì all'aperto in `pos`. Nell'abitato è contro l'ordinanza: chi lo vede
## ci resta male, lo dice ad alta voce e se lo ricorda. Restituisce quanti l'hanno visto.
func peed(who: StringName, pos: Vector3, indoors: bool) -> int:
	var def := Ordinances.pee_breach(_w.ordinances, pos, indoors, GameClock.time.day())
	if def == null:
		return 0
	var witnesses := _witnesses(who, pos, PEE_SIGHT)
	if witnesses.is_empty():
		return 0
	var now: float = GameClock.time.total_hours
	var said := false
	for id: StringName in witnesses:
		var mind: NpcMind = _w.minds[id]
		var morality := mind.personality.morality if mind.personality != null else 50.0
		ReactionRules.react(mind, Reaction.Kind.ANGER if morality >= 50.0 else Reaction.Kind.PUZZLED, who, now)
		if not said:
			said = true
			_w.armed_seen.emit(id, &"mondo_pipi", {Challenge.LISTENER: who})
	_report(who, def.verb, pos, witnesses)
	return witnesses.size()


## A ogni tick della mente di `mind`: se è l'appuntato, sveglio e libero, prende nota di
## chi vede girare armato nell'abitato (una volta al giorno per persona).
func check(mind: NpcMind) -> void:
	if mind.npc_id != _w.policing.officer() or mind.is_asleep() or mind.is_knocked_out():
		return
	if (_w.law as LawBook).is_jailed(mind.npc_id):
		return
	var book: OrdinanceBook = _w.ordinances
	var day: int = GameClock.time.day()
	if not book.is_in_force(Ordinances.NO_ARMS, day):
		return
	var noted: Dictionary = mind.reaction_watch.get(ARMED_KEY, {})
	# il giocatore: lo vede se la sua percezione l'ha notato
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw != null and aw.detected and int(noted.get(String(AgentState.PLAYER_ID), 0)) != day:
		var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
		if Ordinances.arms_breach(book, player, _w.player_position, day) != null:
			_note_armed(mind, AgentState.PLAYER_ID, _w.player_position, noted, day)
	# gli abitanti: quelli vicini
	var here: Vector3 = _w.npc_positions.get(mind.npc_id, Vector3.INF)
	if here == Vector3.INF:
		return
	for id: StringName in _w.minds:
		if id == mind.npc_id or int(noted.get(String(id), 0)) == day:
			continue
		var pos: Vector3 = _w.npc_positions.get(id, Vector3.INF)
		if pos == Vector3.INF or pos.distance_to(here) > OFFICER_SIGHT:
			continue
		var other: NpcMind = _w.minds[id]
		if Ordinances.arms_breach(book, other.agent, pos, day) != null:
			_note_armed(mind, id, pos, noted, day)


func _note_armed(cop: NpcMind, who: StringName, pos: Vector3, noted: Dictionary, day: int) -> void:
	noted[String(who)] = day
	cop.reaction_watch[ARMED_KEY] = noted
	_report(who, Ordinances.VERB_ARMED, pos, [cop.npc_id] as Array[StringName])


## Chi vede `who` in `pos`: per il giocatore chi l'ha notato (Awareness), per un abitante
## chi è sveglio a meno di `radius` metri. Mai lui stesso.
func _witnesses(who: StringName, pos: Vector3, radius: float) -> Array[StringName]:
	var out: Array[StringName] = []
	if who == AgentState.PLAYER_ID:
		for m: NpcMind in _w.seeing(who):
			out.append(m.npc_id)
		return out
	for id: StringName in _w.minds:
		var m: NpcMind = _w.minds[id]
		if id == who or m.is_asleep() or m.is_knocked_out():
			continue
		var p: Vector3 = _w.npc_positions.get(id, Vector3.INF)
		if p != Vector3.INF and p.distance_to(pos) <= radius:
			out.append(id)
	return out


## Il fatto gira: ognuno dei testimoni se lo ricorda col peso giusto per lui.
func _report(who: StringName, verb: StringName, pos: Vector3, witnesses: Array[StringName]) -> void:
	var place: StringName = _w.place_at(pos, 6.0)
	for id: StringName in witnesses:
		var mind: NpcMind = _w.minds.get(id)
		var fact := RumorBus.make_fact(who, verb, &"", place, Ordinances.witness_weight(verb, mind))
		RumorBus.report(fact, [id] as Array[StringName])

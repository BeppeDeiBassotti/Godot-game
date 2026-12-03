class_name WorldLaw
extends RefCounted
## Aiutante di WorldState (come WorldCombat): la legge in paese (scheda 15). Collega le
## regole pure (Justice) e lo stato (LawBook, in WorldState.law) alle menti, ai corpi,
## alla porta della cella e ai ricordi (RumorBus).
##
## - check(): a ogni tick della sua mente l'appuntato apre il caso più pesante che sa.
## - confront(): il corpo (NpcLaw) è arrivato dal colpevole: multa o cella.
## - update(): ogni fotogramma, chi ha finito la pena esce e chi ha aperto la cella è evaso.
## - pay_bail(): il giocatore paga la cauzione dalla porta della cella.

var _w: Node  # WorldState


func _init(world: Node) -> void:
	_w = world


## L'appuntato adesso (&"" se non c'è o è morto).
func officer() -> StringName:
	return Justice.officer(_w.minds)


## Chi si può fermare: il giocatore e gli abitanti vivi, con l'età (per i bambini).
func _alive() -> Dictionary:
	var out := {AgentState.PLAYER_ID: true}
	for id: StringName in _w.minds:
		if not (_w.minds[id] as NpcMind).is_dead():
			out[id] = true
	return out


## A ogni tick della mente di `mind`: se è l'appuntato, sveglio e libero, apre il caso
## più pesante o tiene d'occhio quello aperto (rinuncia dopo Justice.GIVE_UP_HOURS).
func check(mind: NpcMind) -> void:
	if mind.npc_id != officer():
		return
	var book: LawBook = _w.law
	var now: float = GameClock.time.total_hours
	if mind.is_asleep() or mind.is_knocked_out() or book.is_jailed(mind.npc_id):
		return
	if book.pursuit != &"":
		var alive := _alive()
		if not alive.has(book.pursuit) or book.is_jailed(book.pursuit) or not _has_case(mind, book.pursuit):
			book.pursuit = &""
		elif now - book.pursuit_since > Justice.GIVE_UP_HOURS:
			book.give_up(now, Justice.RETRY_HOURS)
		return
	var who := Justice.next_culprit(mind, book, _alive(), _w.ages(), now)
	if who != &"":
		book.start_pursuit(who, now)


func _has_case(mind: NpcMind, who: StringName) -> bool:
	var c := Justice.case_for(mind, who, (_w.law as LawBook).settled_until(who), _w.ages())
	return c["sanction"] != Justice.Sanction.NONE


## L'appuntato ha raggiunto chi inseguiva: multa (se può pagarla) o cella. Restituisce la
## battuta da dire {situation, values}, o {} se non c'è più niente da fare.
func confront(culprit: StringName) -> Dictionary:
	var book: LawBook = _w.law
	var cop_id := officer()
	var cop: NpcMind = _w.minds.get(cop_id)
	book.pursuit = &""
	if cop == null or culprit == &"":
		return {}
	var now: float = GameClock.time.total_hours
	var c := Justice.case_for(cop, culprit, book.settled_until(culprit), _w.ages())
	if c["sanction"] == Justice.Sanction.NONE:
		return {}
	var names: Dictionary = RumorBus.names()
	var fact_text := MemoryText.describe(c["worst"], names) if c["worst"] != null else "ha combinato un guaio"
	var values := {"fatto": fact_text, Challenge.LISTENER: culprit}
	if c["sanction"] == Justice.Sanction.FINE:
		var fine: int = c["fine"]
		values["multa"] = Money.text(fine)
		if Money.pay(_w.agent_for(culprit), null, fine):
			book.settle(culprit, now)
			_report(Justice.VERB_FINED, culprit, Justice.WEIGHT_FINED, cop_id)
			_toast_player(culprit, "Multa dell'appuntato: %s." % Money.text(fine))
			return {"situation": &"legge_multa", "values": values}
		var hours := Justice.hours_for_fine(fine)
		jail(culprit, hours, Justice.BAIL_PER_HOUR)
		values["ore"] = str(int(hours))
		return {"situation": &"legge_multa_niente", "values": values}
	var h: float = c["hours"]
	values["ore"] = str(int(ceilf(h)))
	jail(culprit, h, c["bail"])
	return {"situation": &"legge_arresto", "values": values}


## `id` va in cella per `hours` ore (`bail_per_hour` = euro di cauzione per ora, 0 = niente).
## Il giocatore lo porta dentro qui; un abitante ci va da solo (NpcLaw).
func jail(id: StringName, hours: float, bail_per_hour: int) -> void:
	var book: LawBook = _w.law
	var now: float = GameClock.time.total_hours
	book.jail(id, now, hours, bail_per_hour)
	if id == AgentState.PLAYER_ID:
		var player := _w.get_tree().get_first_node_in_group(&"player") as Node3D
		if player != null:
			player.global_position = cell_position()
			if player is CharacterBody3D:
				(player as CharacterBody3D).velocity = Vector3.ZERO
		var bail := book.bail_for(id, now)
		_toast_player(id, "In cella per %d ore. %s" % [int(ceilf(hours)),
			"Sulla porta: E per pagare la cauzione (%s)." % Money.text(bail) if bail > 0 else "Niente cauzione: si aspetta (o si scassina)."])
	_shut_cell()
	_report(Justice.VERB_ARRESTED, id, Justice.WEIGHT_ARRESTED, officer())


## Il punto in mezzo alla cella.
func cell_position() -> Vector3:
	return _w.place_position(Justice.CELL_PLACE, Vector3.ZERO)


## Ogni fotogramma: chi ha finito la pena esce; se la porta della cella si apre (o la
## serratura cede) con qualcuno dentro, è un'evasione.
func update() -> void:
	var book: LawBook = _w.law
	if book.jailed.is_empty():
		return
	var now: float = GameClock.time.total_hours
	for id: StringName in book.due(now):
		release(id)
	if book.jailed.is_empty():
		return
	if not _w.locks.is_locked(Justice.CELL_LOCK) or _w.fixtures.is_door_open(Justice.CELL_DOOR):
		for id: StringName in book.jailed.keys():
			_escape(id)


## `id` esce dalla cella (pena finita o cauzione pagata). Se dentro non resta nessuno la
## porta si apre; altrimenti l'appuntato lo fa uscire e richiude (lo si ritrova in caserma).
func release(id: StringName) -> void:
	var book: LawBook = _w.law
	book.release(id)
	if book.jailed.is_empty():
		_w.locks.set_locked(Justice.CELL_LOCK, false)
		var door := _cell_door()
		if door != null:
			door.call(&"open")
	elif id == AgentState.PLAYER_ID:
		var player := _w.get_tree().get_first_node_in_group(&"player") as Node3D
		if player != null:
			player.global_position = _w.place_position(Justice.OFFICER_PLACE, player.global_position)
	_toast_player(id, "Pena scontata: sei libero.")
	var cop := officer()
	if cop != &"":
		RumorBus.lines_spoken.emit([{"who": cop, "situation": &"legge_rilascio", "fallback": String(Justice.LINES[&"legge_rilascio"]), "values": {Challenge.LISTENER: id}}] as Array[Dictionary])


## Il giocatore paga la cauzione dalla porta della cella. Vero se è uscito.
func pay_bail(by: Node) -> bool:
	var book: LawBook = _w.law
	var now: float = GameClock.time.total_hours
	if not book.is_jailed(AgentState.PLAYER_ID):
		return false
	var amount := book.bail_for(AgentState.PLAYER_ID, now)
	if amount <= 0:
		UsableFixture._toast(by, "Per quello che hai fatto non c'è cauzione. Si aspetta.")
		return false
	if not Money.pay(_w.agent_for(AgentState.PLAYER_ID), null, amount):
		UsableFixture._toast(by, "La cauzione è di %s: non li hai." % Money.text(amount))
		return false
	UsableFixture._toast(by, "Cauzione pagata: %s." % Money.text(amount))
	release(AgentState.PLAYER_ID)
	return true


## Il testo sulla porta della cella per chi è dentro, o "" se non è in cella.
func bail_hint() -> String:
	var book: LawBook = _w.law
	if not book.is_jailed(AgentState.PLAYER_ID):
		return ""
	var now: float = GameClock.time.total_hours
	var amount := book.bail_for(AgentState.PLAYER_ID, now)
	var left := int(ceilf(book.hours_left(AgentState.PLAYER_ID, now)))
	if amount <= 0:
		return "In cella ancora %d ore. Niente cauzione." % left
	return "E: paga la cauzione (%s, ancora %d ore)" % [Money.text(amount), left]


func _escape(id: StringName) -> void:
	(_w.law as LawBook).escape(id)
	var cop := officer()
	var witnesses: Array[StringName] = []
	if cop != &"":
		witnesses.append(cop)  # la cella è sua: se ne accorge
	RumorBus.report(RumorBus.make_fact(id, Justice.VERB_ESCAPED, Justice.OFFICER_PLACE, Justice.OFFICER_PLACE, Justice.WEIGHT_ESCAPED), witnesses)
	_toast_player(id, "Sei fuori dalla cella. Ma adesso sei un evaso.")
	if cop != &"":
		RumorBus.lines_spoken.emit([{"who": cop, "situation": &"legge_evaso", "fallback": String(Justice.LINES[&"legge_evaso"]), "values": {Challenge.LISTENER: id}}] as Array[Dictionary])


func _shut_cell() -> void:
	var door := _cell_door()
	if door != null:
		door.call(&"close")
	_w.locks.set_locked(Justice.CELL_LOCK, true)


func _cell_door() -> Node:
	for d in _w.get_tree().get_nodes_in_group(&"porte"):
		if d.get(&"door_id") == Justice.CELL_DOOR:
			return d
	return null


## Il fatto gira in paese: l'appuntato (soggetto) ha multato o arrestato `who`. Lo sanno
## lui, chi lo subisce e chi in quel momento vede la scena.
func _report(verb: StringName, who: StringName, weight: float, cop: StringName) -> void:
	if cop == &"":
		return
	var witnesses: Array[StringName] = [cop]
	if _w.minds.has(who):
		witnesses.append(who)
	for m: NpcMind in _w.seeing(who):
		if not witnesses.has(m.npc_id):
			witnesses.append(m.npc_id)
	RumorBus.report(RumorBus.make_fact(cop, verb, who, Justice.CELL_PLACE if verb == Justice.VERB_ARRESTED else &"", weight), witnesses)


func _toast_player(id: StringName, text: String) -> void:
	if id != AgentState.PLAYER_ID:
		return
	var player := _w.get_tree().get_first_node_in_group(&"player") as Node
	if player != null:
		UsableFixture._toast(player, text)

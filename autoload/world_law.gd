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
## - bars_forced() / broke_out(): le sbarre della finestrella (world/sbarre_cella.gd).

var _w: Node  # WorldState
## Contro chi l'appuntato ha la pistola puntata adesso (&"" = nessuno): i suoi colpi
## contro di lui sono in servizio (is_lawful).
var force_target: StringName = &""


func _init(world: Node) -> void:
	_w = world


## L'appuntato adesso (&"" se non c'è o è morto).
func officer() -> StringName:
	# lo chiede ogni abitante a ogni passo (NpcGun): si cerca una volta per passo di fisica
	var frame := Engine.get_physics_frames()
	if frame != _officer_frame:
		_officer_frame = frame
		_officer = Justice.officer(_w.minds)
	return _officer


var _officer: StringName = &""
var _officer_frame := -1


## Il colpo (o lo sparo, `victim_id` vuoto) di `attacker_id` è dell'appuntato in servizio.
func is_lawful(attacker_id: StringName, victim_id: StringName = &"") -> bool:
	if attacker_id == &"" or force_target == &"" or attacker_id != officer():
		return false
	return victim_id == &"" or victim_id == force_target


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
	if mind.is_knocked_out() or book.is_jailed(mind.npc_id):
		return
	if mind.is_asleep():
		# un sospettato da cercare lo butta giù dal letto: la ricerca è la priorità, anche
		# di notte (regola dell'utente del 13/12/2026)
		var wanted := book.pursuit != &"" or Justice.next_culprit(mind, book, _alive(), _w.ages(), now, fines()) != &""
		if not wanted or not mind.wake(_w.make_context(), Justice.GIVE_UP_HOURS):
			return
		_w.npc_event.emit(mind.npc_id, &"si_alza_per_cercare", {})
	if book.pursuit != &"":
		var alive := _alive()
		if not alive.has(book.pursuit) or book.is_jailed(book.pursuit) or not _has_case(mind, book.pursuit):
			book.pursuit = &""
		elif now - book.pursuit_since > Justice.GIVE_UP_HOURS:
			book.give_up(now, Justice.RETRY_HOURS)
		return
	var who := Justice.next_culprit(mind, book, _alive(), _w.ages(), now, fines())
	if who != &"":
		book.start_pursuit(who, now)


func _has_case(mind: NpcMind, who: StringName) -> bool:
	var c := Justice.case_for(mind, who, (_w.law as LawBook).settled_until(who), _w.ages(), fines())
	return c["sanction"] != Justice.Sanction.NONE


## Le multe delle ordinanze in vigore oggi (scheda 17): verbo -> euro.
func fines() -> Dictionary:
	var book: OrdinanceBook = _w.ordinances
	return book.fines(GameClock.time.day()) if book != null else {}


## L'appuntato ha raggiunto il giocatore: prima di multarlo o portarlo via gli contesta il
## fatto e lo lascia rispondere (LawTalk). Apre il colloquio in LawBook.hearing; false se
## non c'è niente da contestare.
func open_hearing(culprit: StringName, in_cell := false) -> bool:
	var book: LawBook = _w.law
	var cop_id := officer()
	var cop: NpcMind = _w.minds.get(cop_id)
	if cop == null or culprit == &"":
		return false
	var charge: Dictionary = {}
	var proven := false
	if in_cell:
		# in cella i conti sono già chiusi: si riparte dall'accusa dell'arresto
		charge = (book.charges.get(culprit, {}) as Dictionary).duplicate()
		if charge.is_empty():
			return false
	else:
		var c := Justice.case_for(cop, culprit, book.settled_until(culprit), _w.ages(), fines())
		if c["sanction"] == Justice.Sanction.NONE:
			return false
		var worst: Memory = c["worst"]
		proven = bool(c["proven"])
		charge = Defense.charge_from(worst, c["sanction"] == Justice.Sanction.ARREST,
			MemoryText.describe(worst, RumorBus.names()) if worst != null else "ha combinato un guaio",
			float(c["hours"]), int(c["fine"]), int(c["bail"]) > 0)
		book.charges[culprit] = charge.duplicate()
	var known := {}
	for place: StringName in _w.places:
		known[place] = true
	book.hearing = charge
	book.hearing.merge({
		"officer": cop_id, "culprit": culprit, "asked": false, "outcome": "", "said": "",
		"proven": proven, "in_cell": in_cell, "liar": book.is_liar(culprit) and not in_cell,
		"places": Defense.alibi_places(book.trail, charge, known),
		"people": Defense.people(_w.minds, charge, cop_id, _w.ages()),
	})
	return true


## Il colloquio è finito con una versione da verificare (alibi o testimone): l'appuntato
## ci mette Defense.CHECK_HOURS, e intanto non lo insegue (in cella: resta dentro).
func start_check(culprit: StringName, found: Dictionary, in_cell := false) -> void:
	var now: float = GameClock.time.total_hours
	(_w.law as LawBook).start_check(culprit, bool(found.get("holds", false)), found.get("by", &""), now, Defense.CHECK_HOURS, in_cell)
	_w.npc_event.emit(officer(), &"verifica_versione", {"di": culprit, "sente": found.get("by", &""), "coperto": bool(found.get("covered", false))})
	_toast_player(culprit, "L'appuntato va a verificare la tua versione.")


## Colto a mentire durante il colloquio: la pena cresce (in cella: quella che resta).
func caught_lying(culprit: StringName, in_cell := false) -> void:
	var book: LawBook = _w.law
	var now: float = GameClock.time.total_hours
	book.lied[culprit] = now
	_w.npc_event.emit(officer(), &"colto_a_mentire", {"chi": culprit})
	if in_cell:
		book.extend_jail(culprit, now, Defense.LIE_FACTOR)
		_toast_player(culprit, "Colto a mentire: la pena si allunga. Ancora %d ore." % int(ceilf(book.hours_left(culprit, now))))


## La verifica è finita: se la versione regge il conto è chiuso (in cella: esce), se no
## è colto a mentire e l'appuntato torna a cercarlo (in cella: la pena si allunga).
func _finish_check() -> void:
	var book: LawBook = _w.law
	var done := book.resolve_check(GameClock.time.total_hours)
	if done.is_empty():
		return
	var who: StringName = done["culprit"]
	var in_cell := bool(done["in_cell"]) and book.is_jailed(who)
	_w.npc_event.emit(officer(), &"versione_verificata", {"di": who, "regge": bool(done["holds"]), "da": done["by"]})
	if bool(done["holds"]):
		_toast_player(who, "L'appuntato ha verificato: la tua versione regge.")
		if in_cell:
			release(who, false)
	elif in_cell:
		caught_lying(who, true)
	else:
		_toast_player(who, "L'appuntato ha scoperto che hai mentito: ti sta cercando.")


## L'appuntato ha creduto alla spiegazione: per i fatti fino a adesso il conto è chiuso.
func excuse(culprit: StringName) -> void:
	(_w.law as LawBook).settle(culprit, GameClock.time.total_hours)


## L'appuntato ha raggiunto chi inseguiva: multa (se può pagarla) o cella. Restituisce la
## battuta da dire {situation, values}, o {} se non c'è più niente da fare.
func confront(culprit: StringName, confessed := false) -> Dictionary:
	var book: LawBook = _w.law
	var cop_id := officer()
	var cop: NpcMind = _w.minds.get(cop_id)
	book.pursuit = &""
	if cop == null or culprit == &"" or not _alive().has(culprit):
		return {}
	var now: float = GameClock.time.total_hours
	var c := Justice.case_for(cop, culprit, book.settled_until(culprit), _w.ages(), fines())
	if c["sanction"] == Justice.Sanction.NONE:
		return {}
	if book.is_liar(culprit):
		# colto a mentire: la pena cresce (Defense.LIE_FACTOR)
		c["hours"] = minf(float(c["hours"]) * Defense.LIE_FACTOR, Justice.MAX_HOURS)
		c["fine"] = int(ceilf(float(c["fine"]) * Defense.LIE_FACTOR))
	if not book.charges.has(culprit) and c["worst"] != null:
		book.charges[culprit] = Defense.charge_from(c["worst"], c["sanction"] == Justice.Sanction.ARREST, MemoryText.describe(c["worst"], RumorBus.names()), float(c["hours"]), int(c["fine"]), int(c["bail"]) > 0)
	var names: Dictionary = RumorBus.names()
	var fact_text := MemoryText.describe(c["worst"], names) if c["worst"] != null else "ha combinato un guaio"
	var values := {"fatto": fact_text, Challenge.LISTENER: culprit}
	_learn_ordinance(culprit, c["worst"], cop_id, now)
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
	if not bool(c.get("proven", true)) and not confessed and not book.is_liar(culprit):
		# solo sentito dire, non ha confessato e non è stato colto a mentire: senza prove
		# niente cella, una diffida (regola dell'utente del 15/12/2026)
		book.settle(culprit, now)
		_w.npc_event.emit(cop_id, &"diffida", {"chi": culprit, "fatto": fact_text})
		return {"situation": &"legge_diffida", "values": values}
	var h: float = c["hours"]
	values["ore"] = str(int(ceilf(h)))
	jail(culprit, h, c["bail"])
	return {"situation": &"legge_arresto", "values": values}


## Chi prende una multa per un'ordinanza (il giocatore) se la segna nel taccuino.
func _learn_ordinance(culprit: StringName, worst: Memory, cop_id: StringName, now: float) -> void:
	if culprit != AgentState.PLAYER_ID or worst == null or not Ordinances.is_breach_verb(worst.verb):
		return
	var book: OrdinanceBook = _w.ordinances
	for id: StringName in book.posted:
		if (book.posted[id] as OrdinanceDefinition).verb == worst.verb:
			_w.player_knowledge.learn(StringName("ordinanza_%s" % id), cop_id, now)


## `id` va in cella per `hours` ore (`bail_per_hour` = euro di cauzione per ora, 0 = niente).
## Il giocatore lo porta dentro qui; un abitante ci va da solo (NpcLaw).
func jail(id: StringName, hours: float, bail_per_hour: int) -> void:
	var book: LawBook = _w.law
	var now: float = GameClock.time.total_hours
	book.jail(id, now, hours, bail_per_hour)
	if id == AgentState.PLAYER_ID:
		var player := _body(id)
		if player != null:
			player.global_position = cell_position()
			if player is CharacterBody3D:
				(player as CharacterBody3D).velocity = Vector3.ZERO
		var bail := book.bail_for(id, now)
		_toast_player(id, "In cella per %d ore. %s" % [int(ceilf(hours)),
			"Sulla porta: E per pagare la cauzione (%s)." % Money.text(bail) if bail > 0 else "Niente cauzione: si aspetta (o si scassina)."])
	_shut_cell()
	_report(Justice.VERB_ARRESTED, id, Justice.WEIGHT_ARRESTED, officer())


## Dove l'appuntato va a cercare `culprit` quando non lo vede: dove è successo il fatto
## più grave che sa, poi casa sua (per un abitante). Lo sa chiunque in paese.
func search_points(culprit: StringName) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var cop: NpcMind = _w.minds.get(officer())
	if cop == null:
		return out
	var places: Array[StringName] = []
	var c := Justice.case_for(cop, culprit, (_w.law as LawBook).settled_until(culprit), _w.ages(), fines())
	if c["worst"] != null:
		places.append((c["worst"] as Memory).place)
	var mind: NpcMind = _w.minds.get(culprit)
	if mind != null and mind.household != null:
		places.append(mind.household.house_id)
	for p: StringName in places:
		var pos: Vector3 = _w.place_position(p, Vector3.INF)
		if p != &"" and pos != Vector3.INF and not out.has(pos):
			out.append(pos)
	return out


## Il giro di ricerca quando i posti di search_points sono finiti: di nuovo quelli, poi i
## luoghi di tutti (senza padrone) più vicini a dove si trova, dal più vicino. Lo ripete
## finché il caso è aperto.
const PATROL_PLACES := 6

func patrol_points(culprit: StringName, from: Vector3) -> Array[Vector3]:
	var out := search_points(culprit)
	var public: Array[Vector3] = []
	for id: StringName in _w.places:
		var p: PlaceInfo = _w.places[id]
		if p.owner_id == &"" and id != Justice.CELL_PLACE and not out.has(p.position):
			public.append(p.position)
	public.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(from) < b.distance_squared_to(from))
	out.append_array(public.slice(0, PATROL_PLACES))
	return out


## Il punto in mezzo alla cella.
func cell_position() -> Vector3:
	return _w.place_position(Justice.CELL_PLACE, Vector3.ZERO)


## Ogni fotogramma: chi ha finito la pena esce; se la porta della cella si apre (o la
## serratura cede) con qualcuno dentro, è un'evasione.
func update() -> void:
	var book: LawBook = _w.law
	if not book.check.is_empty():
		_finish_check()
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
## porta si apre; un abitante, o il giocatore se dentro resta qualcuno, lo fa uscire
## l'appuntato e lo si ritrova in caserma.
## `toast`: l'avviso "pena scontata" (chi ha pagato la cauzione ha già il suo).
func release(id: StringName, toast := true) -> void:
	var book: LawBook = _w.law
	book.release(id)
	if book.jailed.is_empty():
		_w.locks.set_locked(Justice.CELL_LOCK, false)
		var door := _cell_door()
		if door != null:
			door.call(&"open")
	# Un abitante lo fa uscire l'appuntato, sempre: la porta della cella gli abitanti non la
	# aprono da soli (npc_auto_open falso) e, aperta senza nessuno che passa, si richiude da
	# sola dopo poco (Door._close_forgotten). Bill restava chiuso dentro tutta la notte.
	if not (book.jailed.is_empty() and id == AgentState.PLAYER_ID):
		var body := _body(id)
		if body != null:
			body.global_position = _w.place_position(Justice.OFFICER_PLACE, body.global_position)
			if body is CharacterBody3D:
				(body as CharacterBody3D).velocity = Vector3.ZERO
	if toast:
		_toast_player(id, "Pena scontata: sei libero.")
	_officer_says(&"legge_rilascio", id)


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
	UsableFixture._toast(by, "Cauzione pagata: %s. Sei libero." % Money.text(amount))
	release(AgentState.PLAYER_ID, false)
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
	_officer_says(&"legge_evaso", id)


## L'appuntato dice `situation` a `listener` solo se è sveglio e in caserma (vicino alla
## cella): da di sopra, addormentato, non si sente.
func _officer_says(situation: StringName, listener: StringName) -> void:
	var cop := officer()
	var mind: NpcMind = _w.minds.get(cop)
	if mind == null or mind.is_asleep() or mind.is_knocked_out():
		return
	if not (_w.npc_places.get(cop, &"") in [Justice.OFFICER_PLACE, Justice.CELL_PLACE]):
		return
	RumorBus.lines_spoken.emit([{"who": cop, "situation": situation, "fallback": String(Justice.LINES[situation]), "values": {Challenge.LISTENER: listener}}] as Array[Dictionary])


## Chiude la cella. Se la serratura era stata forzata l'appuntato la fa aggiustare prima:
## altrimenti non si chiuderebbe più e ogni arresto sarebbe subito un'evasione.
func _shut_cell() -> void:
	var door := _cell_door()
	if door != null:
		door.call(&"close")
	_w.locks.repair(Justice.CELL_LOCK)
	_w.locks.set_locked(Justice.CELL_LOCK, true)
	# e rimette a posto le sbarre della finestrella, forzate o divelte
	(_w.fixtures as FixtureStates).set_level(BARS_ID, 0.0)


# --- La finestrella della cella ----------------------------------------------------

## L'id delle sbarre della finestrella in WorldState.fixtures (quanto sono forzate, 0..1).
const BARS_ID := &"sbarre_cella"
## Raggio (m) in cui si sente forzarle.
const BARS_NOISE_RADIUS := 9.0


## `by` ha dato uno strattone alle sbarre: chi è vicino sente il rumore; se l'appuntato
## è sveglio in caserma capisce chi è (la cella la vede dalla scrivania): lo sgrida e se
## lo segna, e quando sarà fuori gliene chiederà conto (Justice.ARREST_HOURS).
func bars_forced(by_id: StringName, pos: Vector3) -> void:
	_w.make_noise(pos, BARS_NOISE_RADIUS, &"sbarre", RumorBus.make_fact(LockRules.SOMEONE, Justice.VERB_FORCING_NOISE, Justice.CELL_PLACE, Justice.OFFICER_PLACE, -2.0))
	if not officer_on_watch():
		return
	var cop := officer()
	RumorBus.report(RumorBus.make_fact(by_id, Justice.VERB_TAMPERED, Justice.CELL_PLACE, Justice.OFFICER_PLACE, Justice.WEIGHT_TAMPERED), [cop] as Array[StringName])
	_officer_says(&"legge_sbarre", by_id)


## Vero se l'appuntato adesso sente chi forza le sbarre (sveglio e in caserma).
func officer_on_watch() -> bool:
	var cop := officer()
	var mind: NpcMind = _w.minds.get(cop)
	return mind != null and not mind.is_asleep() and not mind.is_knocked_out() \
		and _w.npc_places.get(cop, &"") in [Justice.OFFICER_PLACE, Justice.CELL_PLACE]


## `id` è uscito dalla finestrella con le sbarre divelte. Se era in cella è un'evasione
## (come aprire la porta) e in più le sbarre rotte: l'appuntato lo scopre subito, il paese
## dalle voci. Chi non era in cella (rientrato da fuori, o già evaso) ha solo rotto le sbarre.
func broke_out(id: StringName) -> void:
	var book: LawBook = _w.law
	var cop := officer()
	var witnesses: Array[StringName] = []
	if cop != &"":
		witnesses.append(cop)
	for m: NpcMind in _w.seeing(id):
		if not witnesses.has(m.npc_id):
			witnesses.append(m.npc_id)
	if book.is_jailed(id):
		_escape(id)
	if not witnesses.is_empty():
		RumorBus.report(RumorBus.make_fact(id, Justice.VERB_BROKE_BARS, Justice.CELL_PLACE, Justice.OFFICER_PLACE, Justice.WEIGHT_BROKE_BARS), witnesses)


## Il corpo di `id` (il giocatore o un abitante), o null.
func _body(id: StringName) -> Node3D:
	if id == AgentState.PLAYER_ID:
		return _w.get_tree().get_first_node_in_group(&"player") as Node3D
	for n in _w.get_tree().get_nodes_in_group(&"npc"):
		if n.get(&"character_id") == id:
			return n as Node3D
	return null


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

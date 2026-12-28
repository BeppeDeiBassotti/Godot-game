class_name WorldChecks
extends RefCounted
## Aiutante di WorldState (come WorldCombat): i controlli che seguono il tick cognitivo di
## ogni abitante, tolti da world_state.gd per tenerlo leggibile. Ognuno guarda una cosa
## (il giocatore armato, ubriaco o colpevole, chiavi e roba sparite, l'attività nascosta
## vista, il dispetto rimandato) e la fa passare dalle porte di sempre: RumorBus.report,
## i segnali di WorldState. Le regole stanno in sim/; qui solo la colla.

var _w: Node  # WorldState


func _init(world: Node) -> void:
	_w = world


## Dopo il tick di `mind`, nello stesso ordine di sempre: prima i suoi controlli, poi
## quelli degli altri aiutanti di WorldState.
func after_tick(mind: NpcMind) -> void:
	_missing_keys(mind)
	_armed(mind)
	_high(mind)
	_culprit(mind)
	_panic(mind)
	_feared(mind)
	_act_up(mind)
	_w.relapse.check(mind)
	_w.home_guns.check(mind)
	_stolen_items(mind)
	_w.property.check_denounce(mind)
	_w.combat.check_dead_animals(mind)
	_w.combat.check_corpses(mind)
	_sighting(mind)
	_w.policing.check(mind)
	_w.lending.check(mind)
	_covert_seen(mind)
	_spite_visit(mind)
	_w.ordinance_watch.check(mind)


## Chi vede il giocatore in questo momento se lo segna: dove e quando (Sightings, per
## gli alibi e i testimoni dell'interrogatorio).
func _sighting(mind: NpcMind) -> void:
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected or not aw.seeing or mind.is_asleep():
		return
	(_w.law as LawBook).trail.note(mind.npc_id, _w.player_place, GameClock.time.total_hours)


## Chi ha in agenda il dispetto e trova il padrone in casa (anche di sotto, al lavoro)
## ci rinuncia per oggi invece di salirgli in camera: riproverà un altro giorno.
func _spite_visit(mind: NpcMind) -> void:
	var now := GameClock.time.total_hours
	var due := mind.agenda.due(now)
	if due.is_empty() or due.get("goal", "") == "":
		return
	var def: GoalDefinition = mind.goals.definitions.get(StringName(due["goal"]))
	var goal := mind.goals.find(StringName(due["goal"]))
	if def == null or goal == null or def.intention != Intention.SPITE:
		return
	var victim: NpcMind = _w.minds.get(goal.about)
	if victim != null and not victim.is_asleep() and _w._owner_at_home(victim):
		Agenda.give_up(due, now)


## Un abitante che vede il giocatore armato (ArmedRules.notice): la prima volta del
## giorno resta il ricordo "girava armato", e lo dice ad alta voce.
func _armed(mind: NpcMind) -> void:
	# il contesto costa: prima i controlli che non ne hanno bisogno
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected or not ArmedRules.is_due(mind, GameClock.time.total_hours):
		return
	var seen := ArmedRules.notice(mind, _w._context())
	if seen.is_empty():
		return
	if seen["first"]:
		var fact := RumorBus.make_fact(AgentState.PLAYER_ID, ArmedRules.VERB, mind.npc_id, _w.npc_places.get(mind.npc_id, &""), seen["weight"])
		RumorBus.report(fact, [mind.npc_id] as Array[StringName])
	_w.armed_seen.emit(mind.npc_id, seen["situation"], {"arma": MemoryText.that(seen["item"].display_name)})


## Scheda 24, gioco punitivo: un abitante che vede il giocatore dopo una cosa grave (ha
## sparato in paese, ha ammazzato) torna terrorizzato (Terror.on_culprit_seen) e lo
## grida: chi è lì intorno e sa chi è si rinchiude anche lui. Chi ha fegato lo affronta.
func _culprit(mind: NpcMind) -> void:
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected:
		return
	var now := GameClock.time.total_hours
	if not Terror.on_culprit_seen(mind, AgentState.PLAYER_ID, now):
		return
	_w.armed_seen.emit(mind.npc_id, &"rivede_colpevole", {})
	var here: Vector3 = _w.npc_positions.get(mind.npc_id, Vector3.INF)
	for other: NpcMind in _w.minds.values():
		if other != mind and here.distance_to(_w.npc_positions.get(other.npc_id, Vector3.INF)) <= Terror.SHOUT_RADIUS:
			Terror.on_culprit_shouted(other, AgentState.PLAYER_ID, now)


## Appena uno va nel panico lo grida a modo suo; se è uno che raduna o protegge
## (Panic.leads) chi è lì intorno gli va dietro, e chi arriva dopo segue chi c'è già.
func _panic(mind: NpcMind) -> void:
	if not Panic.take_new(mind):
		return
	var now := GameClock.time.total_hours
	if not mind.is_asleep():
		_w.armed_seen.emit(mind.npc_id, &"panico_inizio", {})
	var here: Vector3 = _w.npc_positions.get(mind.npc_id, Vector3.INF)
	for other: NpcMind in _w.minds.values():
		if other == mind or here.distance_to(_w.npc_positions.get(other.npc_id, Vector3.INF)) > Panic.FOLLOW_METERS:
			continue
		if Panic.leads(mind):
			Panic.follow(other, mind, now, _has_parent_near(other))
		if Panic.leads(other):
			Panic.follow(mind, other, now, _has_parent_near(mind))


## Un genitore a portata di mano: allora il bambino va con lui.
func _has_parent_near(child: NpcMind) -> bool:
	var here: Vector3 = _w.npc_positions.get(child.npc_id, Vector3.INF)
	for id: StringName in child.family:
		if child.family[id] in [&"padre", &"madre"] and here.distance_to(_w.npc_positions.get(id, Vector3.INF)) <= Panic.FOLLOW_METERS:
			return true
	return false


## Vede il giocatore con in mano la cosa che lo spaventa (Fears.on_sight: una fiaccola
## accesa, una bicicletta trascinata): resta scosso e glielo dice.
func _feared(mind: NpcMind) -> void:
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected or not aw.seeing or mind.personality.fears.is_empty():
		return
	var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
	var body := _w.get_tree().get_first_node_in_group(&"player") as Character
	var held: Pickup = body.grabbed() if body != null else null
	var dragged: ItemDefinition = held.definition if held != null else null
	var fear := Fears.on_sight(mind, player, dragged, GameClock.time.total_hours)
	if fear != &"":
		_w.armed_seen.emit(mind.npc_id, Fears.situation(fear), {})


## Un abitante che vede il giocatore ubriaco o fatto (SubstanceSight.notice): la prima
## volta del giorno resta il ricordo "l'ho visto conciato", e lo dice ad alta voce
## (stesso segnale delle armi: NpcVoice cerca la battuta della situazione).
func _high(mind: NpcMind) -> void:
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	var player: AgentState = _w.agents.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected or player == null or player.condition.effects.is_empty():
		return
	if not SubstanceSight.is_due(mind, GameClock.time.total_hours):
		return
	var seen := SubstanceSight.notice(mind, _w._context())
	if seen.is_empty():
		return
	if seen["first"] and float(seen["weight"]) != 0.0:
		var fact := RumorBus.make_fact(AgentState.PLAYER_ID, SubstanceSight.VERB, mind.npc_id, _w.npc_places.get(mind.npc_id, &""), seen["weight"])
		RumorBus.report(fact, [mind.npc_id] as Array[StringName])
	_w.armed_seen.emit(mind.npc_id, seen["situation"], {})


## Un abitante ubriaco o strafatto combina qualcosa (SubstanceHabits.act_up): la scenata
## a chi gli sta antipatico, o canta e sproloquia; chi c'era se lo ricorda e lo racconta.
func _act_up(mind: NpcMind) -> void:
	if mind.agent.condition.effects.is_empty():
		return
	var ctx: WorldContext = _w._context()
	var done := SubstanceHabits.act_up(mind, ctx)
	if done.is_empty():
		return
	var witnesses: Array[StringName] = done["witnesses"]
	if done["kind"] == &"scenata":
		var other: NpcMind = _w.minds.get(done["with"])
		if other != null:
			SocialIntentions.outburst(mind, other, ctx.total_hours())
	else:
		_w.armed_seen.emit(mind.npc_id, done["situation"], {})
	if not witnesses.is_empty():
		var fact := RumorBus.make_fact(mind.npc_id, SubstanceSight.VERB, &"", _w.npc_places.get(mind.npc_id, &""), SubstanceHabits.WITNESS_WEIGHT)
		RumorBus.report(fact, witnesses)


## Un NPC a casa si accorge se una sua chiave non è più né addosso né nei suoi cassetti.
func _missing_keys(mind: NpcMind) -> void:
	var missing := LockRules.missing_keys(mind.npc_id, _w.locks, _w.items, _w.container_owners())
	var at_home: bool = mind.home_place != &"" and _w.npc_places.get(mind.npc_id, &"") == mind.home_place
	for key in LockRules.newly_noticed(missing, at_home, mind.noticed_missing_keys):
		var fact := RumorBus.make_fact(mind.npc_id, &"missing_key", key.item_id, mind.home_place, -30.0)
		RumorBus.report(fact, [mind.npc_id] as Array[StringName])


## Un NPC si accorge, ore dopo, che gli manca qualcosa: dalle tasche (TheftRules)
## o da casa quando ci torna (HomeTheft). Se sospetta di qualcuno, il ricordo ha il
## suo nome (e gira come voce); altrimenti "qualcuno".
func _stolen_items(mind: NpcMind) -> void:
	if mind.stolen_items.is_empty():
		return
	var now := GameClock.time.total_hours
	var at_home: bool = _w.is_at_home(mind.npc_id)
	var noticed := TheftRules.newly_noticed(mind, now)
	noticed.append_array(HomeTheft.newly_noticed(mind, now, at_home, _uids_owned_by(mind.npc_id)))
	for rec in noticed:
		var suspect: StringName = rec["suspect"]
		var fact := RumorBus.make_fact(suspect if suspect != &"" else &"qualcuno", &"missing_item", rec["item"], _w.npc_places.get(mind.npc_id, &""), HomeTheft.rumor_weight(suspect))
		if rec.get("seen", false):
			# l'aveva visto portarsela via: non è un sospetto, è un furto
			fact = RumorBus.make_fact(suspect, &"stole_from", mind.npc_id, _w.npc_places.get(mind.npc_id, &""), -60.0)
		RumorBus.report(fact, [mind.npc_id] as Array[StringName])
		_w.thing_missed.emit(mind.npc_id, rec["item"], suspect)


## uid degli oggetti che `owner_id` ha addosso o nei suoi contenitori.
func _uids_owned_by(owner_id: StringName) -> Dictionary:
	var out := {}
	var agent: AgentState = _w.agents.get(owner_id)
	if agent != null:
		for item: ItemInstance in agent.inventory.items:
			out[item.uid] = true
	for id: StringName in _w.containers:
		if _w.containers[id]["owner"] == owner_id:
			for item: ItemInstance in (_w.containers[id]["inventory"] as Inventory).items:
				out[item.uid] = true
	return out


## Un abitante che non c'entra si trova davanti `mind` mentre fa la sua cosa nascosta
## (è arrivato dopo: prima, lui avrebbe rinunciato): il fatto gira come ogni altro.
func _covert_seen(mind: NpcMind) -> void:
	var now: float = GameClock.time.total_hours
	if not CovertRules.is_doing(mind, now):
		return
	var s := mind.secret(CovertRules.current_secret(mind, now))
	if s == null or not s.has_fact():
		return
	var place: StringName = _w.npc_places.get(mind.npc_id, &"")
	for id: StringName in _w.minds:
		var other: NpcMind = _w.minds[id]
		if place == &"" or id == mind.npc_id or _w.npc_places.get(id, &"") != place or other.is_asleep():
			continue
		var m := CovertRules.fact_for_witness(other, s, now)
		if m != null:
			m.place = place
			RumorBus.report(m, [id] as Array[StringName])

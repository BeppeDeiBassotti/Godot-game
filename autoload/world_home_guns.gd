class_name WorldHomeGuns
extends RefCounted
## Aiutante di WorldState (come WorldChecks): le armi tenute in casa (HomeGuns) e il
## mondo. Dopo il tick di chi ne ha una guarda se c'è un motivo per prenderla; dice al
## corpo dov'è il mobile e dove mettersi, e agli altri (l'appuntato, WorldCombat) chi si
## sta difendendo. Le regole stanno in sim/combat/home_guns.gd.

## Entro questi metri da lui o da casa uno zombie è affar suo.
const ZOMBIE_METERS := 45.0
## Quello che ognuno difende per segreto: Tóni la fede sotto il larice (l'indizio, e da
## quanto vicino gli dà noia chi ci gira), Don Livio quello che fa di notte in chiesa.
const LARCH_CLUE := &"fede_sotto_il_larice"
const LARCH_METERS := 4.0
const CHURCH := &"chiesa"
## Per quante ore dopo l'inizio dell'attività nascosta il giocatore che l'ha scoperto conta.
const CAUGHT_HOURS := 1.5

var _w: Node  # WorldState


func _init(world: Node) -> void:
	_w = world


## Dopo il tick di `mind` (WorldChecks.after_tick).
func check(mind: NpcMind) -> void:
	if not HomeGuns.owns(mind.npc_id) or mind.is_asleep() or mind.is_dead():
		return
	var now: float = GameClock.time.total_hours
	var why := HomeGuns.motive(mind, _situation(mind, now), now)
	if HomeGuns.raise(mind, why, now):
		GameLog.add(EventLog.Kind.EVENTO, "%s va a prendere l'arma: %s" % [mind.first_name(), HomeGuns.MOTIVE_NAMES[why]], [mind.npc_id] as Array[StringName])


func _situation(mind: NpcMind, now: float) -> Dictionary:
	var home: Vector3 = _w.place_position(mind.home_place, Vector3.INF)
	return {"zombie": _zombie_near(mind, home), "home": home, "hour": fposmod(now, 24.0),
		"player_home": _player_intrudes(mind, home, now), "secret": _secret_at_risk(mind, now),
		"alarm": _w.alarms.alarm_for(mind.npc_id)}


func _zombie_near(mind: NpcMind, home: Vector3) -> bool:
	var here: Vector3 = _w.npc_positions.get(mind.npc_id, home)
	for z in _w.get_tree().get_nodes_in_group(&"zombie"):
		var body := z as Node3D
		if body == null or bool(body.call(&"is_dead")):
			continue
		if minf(body.global_position.distance_to(here), body.global_position.distance_to(home)) <= ZOMBIE_METERS:
			return true
	return false


## Il giocatore è tra i muri di casa sua e nessuno l'ha fatto entrare; lui se n'è accorto.
func _player_intrudes(mind: NpcMind, home: Vector3, now: float) -> bool:
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected or home == Vector3.INF:
		return false
	var house: StringName = _w.buildings.building_at(home + Vector3.UP)
	if house == &"" or _w.buildings.building_at(_w.player_position + Vector3.UP) != house:
		return false
	for id: StringName in [mind.npc_id] + mind.family.keys():
		var host: NpcMind = _w.minds.get(id)
		if host != null and VisitRules.is_guest(host, AgentState.PLAYER_ID, now):
			return false
	return true


func _secret_at_risk(mind: NpcMind, now: float) -> bool:
	match mind.npc_id:
		&"toni":
			var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
			if aw == null or not aw.detected:
				return false
			for n in _w.get_tree().get_nodes_in_group(&"indizi"):
				if n.get(&"thing") == LARCH_CLUE:
					return (n as Node3D).global_position.distance_to(_w.player_position) <= LARCH_METERS
		&"don_livio":
			var here: Vector3 = _w.npc_positions.get(mind.npc_id, Vector3.INF)
			if _w.buildings.building_at(here + Vector3.UP) != CHURCH or _w.buildings.building_at(_w.player_position + Vector3.UP) != CHURCH:
				return false
			for e: Dictionary in mind.agenda.entries:
				if String(e.get("covert", "")) != "" and String(e.get("scared_by", "")) == String(AgentState.PLAYER_ID) \
						and now >= float(e["start"]) - Agenda.LEAD_HOURS and now <= float(e["start"]) + CAUGHT_HOURS:
					return true
	return false


## Il mobile dove `npc_id` tiene l'arma (null se nella scena non c'è).
func keeping_place(npc_id: StringName) -> ItemContainer:
	var kept: StringName = HomeGuns.info(npc_id).get("kept", &"")
	for n in _w.get_tree().get_nodes_in_group(&"contenitori"):
		var box := n as ItemContainer
		if box != null and box.container_id == kept:
			return box
	return null


## Dove si mette a difendere casa: davanti alla sua porta d'ingresso.
func guard_point(mind: NpcMind) -> Vector3:
	var home: Vector3 = _w.place_position(mind.home_place, _w.npc_positions.get(mind.npc_id, Vector3.ZERO))
	var house: StringName = _w.buildings.building_at(home + Vector3.UP)
	for n in _w.get_tree().get_nodes_in_group(&"porte"):
		var door := n as Door
		if door != null and not door.is_inner() and door.house_owner() != &"" and door.building() == house:
			return door.outside_point(NpcHomeGun.DOOR_STEP)
	return home


## Ha l'arma di casa in mano per difendersi (non per un segreto): l'appuntato non lo
## prende per un pericolo e il paese non gli fa una colpa dello sparo. Con `victim` (chi si
## è preso il colpo) vale solo per il giocatore.
func is_defending(npc_id: StringName, victim := &"") -> bool:
	var mind: NpcMind = _w.minds.get(npc_id)
	if mind == null or not HomeGuns.owns(npc_id) or not HomeGuns.is_defence(HomeGuns.active(mind, GameClock.time.total_hours), victim):
		return false
	var held := mind.agent.equipped_in(AgentState.SLOT_MAIN)
	return held != null and held == HomeGuns.carried(mind.agent, npc_id)


func note_taken(mind: NpcMind) -> void:
	GameLog.add(EventLog.Kind.EVENTO, "%s ha preso l'arma" % mind.first_name(), [mind.npc_id] as Array[StringName])


func note_missing(mind: NpcMind) -> void:
	GameLog.add(EventLog.Kind.EVENTO, "%s cerca l'arma e non la trova" % mind.first_name(), [mind.npc_id] as Array[StringName])


## Per il salvataggio: solo il segno che in questa partita le armi sono già al loro posto.
func to_dict() -> Dictionary:
	return {"placed": true}


## Un salvataggio di prima delle armi ha i mobili pieni come allora: le mette dove vanno.
func load_dict(d: Dictionary) -> void:
	if bool(d.get("placed", false)):
		return
	for npc_id: StringName in HomeGuns.GUNS:
		var box := keeping_place(npc_id)
		var def := ItemDefinition.find(HomeGuns.info(npc_id)["item"])
		if box == null or def == null or HomeGuns.find_in(box.inventory, npc_id) != null:
			continue
		var item: ItemInstance = _w.items.create(def, npc_id)
		box.inventory.base_slots = maxi(box.inventory.base_slots, box.inventory.used_slots() + 4)
		box.inventory.base_weight = maxf(box.inventory.base_weight, box.inventory.total_weight() + def.weight + 1.0)
		Inventory.transfer(item, null, box.inventory, npc_id, GameClock.time.total_hours)

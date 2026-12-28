class_name WorldProperty
extends RefCounted
## Aiutante di WorldState (come WorldCombat): la roba d'altri presa in mano, portata via
## o rimessa a posto, chi si ferma attorno a casa d'altri, e l'abitante arrabbiato che
## convince chi ha vicino. Qui si collegano le regole pure (Offense, YardRules,
## HomeTheft) alle menti, ai ricordi (RumorBus) e ai segnali di WorldState.

## Ore di gioco tra due rimproveri dello stesso abitante per la stessa cosa.
const REBUKE_EVERY_HOURS := 2.0
## Entro questi metri un abitante sente quello che un altro gli dice a voce alta.
const DENOUNCE_RADIUS := 12.0
## Ore di gioco tra due "sta' attento a quello lì" dello stesso abitante.
const DENOUNCE_EVERY_HOURS := 0.15

var _w: Node  # WorldState
## id -> ora di gioco da cui può di nuovo mettere in guardia qualcuno (conto del momento).
var _denounce_from := {}
## id di chi abita di sopra -> ora di gioco in cui ha fermato il giocatore sulle scale
## (ThresholdRules; conto del momento, non si salva).
var _threshold_asked := {}


## Dopo un caricamento: le attese contate sull'orologio di prima non valgono più.
func reset() -> void:
	_denounce_from.clear()
	_threshold_asked.clear()


func _init(world: Node) -> void:
	_w = world


## Vero se `id` è adesso tra i muri della casa di questa porta (non in giardino o nell'orto:
## "in casa" vuol dire dentro i muri). Senza la pianta degli edifici vale il luogo.
func inside_house(id: StringName, door: Node3D) -> bool:
	var building: StringName = door.call(&"building") if door != null and door.has_method(&"building") else &""
	if building == &"" or not _w.npc_positions.has(id):
		return _w.is_at_home(id)
	return _w.buildings.building_at(_w.npc_positions[id] + Vector3(0.0, 1.0, 0.0)) == building


## Chi risponde a una bussata alla porta di casa di `owner_id` e come (VisitRules.who_answers):
## {"id", "reply"}. Chi è dentro apre; se dentro non c'è nessuno sveglio, chi è fuori lì
## vicino chiama da dov'è.
func door_answer(owner_id: StringName, door: Node3D) -> Dictionary:
	var order: Array[StringName] = [owner_id]
	var h: Household = _w.household_of(owner_id)
	if h != null:
		for id: StringName in h.members:
			if id not in order:
				order.append(id)
	var people: Array[Dictionary] = []
	for id in order:
		var m: NpcMind = _w.minds.get(id)
		if m == null or m.is_dead():
			continue
		people.append({"id": id, "inside": inside_house(id, door), "distance": _door_distance(id, door),
			"awake": not m.is_asleep() and not m.is_knocked_out() and not m.is_dying()})
	return VisitRules.who_answers(people)


## Dov'è `sought` per chi apre al posto suo la porta di casa (VisitRules.Whereabouts).
func whereabouts(sought: StringName, door: Node3D) -> VisitRules.Whereabouts:
	var m: NpcMind = _w.minds.get(sought)
	if m == null:
		return VisitRules.Whereabouts.AWAY
	return VisitRules.whereabouts(inside_house(sought, door), m.is_asleep(), _door_distance(sought, door))


func _door_distance(id: StringName, door: Node3D) -> float:
	if door == null or not _w.npc_positions.has(id):
		return INF
	var to: Vector3 = _w.npc_positions[id] - door.global_position
	return Vector2(to.x, to.z).length()


## Il locale aperto a tutti (bottega, ufficio) sotto la casa di `host`, se `pos` è tra i
## muri di quell'edificio e oltre la soglia della parte privata (ThresholdRules); null
## se no. Finché non ci sono le stanze vere il locale è il luogo con l'id dell'edificio.
func threshold_public(host: NpcMind, pos: Vector3) -> PlaceInfo:
	if host.home_place == &"" or _w.buildings.is_empty():
		return null
	var building: StringName = _w.buildings.building_at(pos + Vector3(0.0, 1.0, 0.0))
	var public: PlaceInfo = _w.places.get(building)
	var home: PlaceInfo = _w.places.get(host.home_place)
	if building == &"" or public == null or home == null or _w.buildings.building_at(home.position + Vector3(0.0, 1.0, 0.0)) != building:
		return null
	if not ThresholdRules.guards(public, home, GameClock.time.hour(), _w.is_shop_open(building)):
		return null
	return public if ThresholdRules.is_private_side(public, pos.y) else null


## Cosa fa `host` con `who` oltre la soglia di casa sua (ThresholdRules.step): se è ora
## di chiedere segna la domanda come fatta, e chi chiama apre il dialogo.
func threshold_step(host: NpcMind, who: StringName, noticed: bool) -> ThresholdRules.Step:
	var now: float = GameClock.time.total_hours
	var step := ThresholdRules.step(host, who, noticed, float(_threshold_asked.get(host.npc_id, -1.0)), now)
	if step == ThresholdRules.Step.ASK:
		_threshold_asked[host.npc_id] = now
	return step


## Chi in questo momento vede `id` (Awareness), sveglio e in piedi.
func seeing(id: StringName) -> Array[NpcMind]:
	var out: Array[NpcMind] = []
	for mind: NpcMind in _w.minds.values():
		if mind.npc_id == id or mind.is_asleep() or mind.is_knocked_out():
			continue
		var aw: Awareness = mind.awareness.get(id)
		if aw != null and aw.watching(GameClock.time.total_hours):
			out.append(mind)
	return out


## `taker_id` ha in mano una cosa d'altri e l'ha mossa dal suo posto (GrabRules): chi lo
## vede e sa di chi è lo rimprovera, e basta (Offense.on_meddling). True se qualcuno
## ha visto. Un rimprovero per cosa ogni REBUKE_EVERY_HOURS (NpcMind.rebukes).
func report_item_moved(taker_id: StringName, item: ItemInstance, place_id: StringName) -> bool:
	if not Challenge.is_foreign(item, taker_id):
		return false
	var now: float = GameClock.time.total_hours
	var lines := {}
	var saw := false
	for mind in seeing(taker_id):
		if not _knows_whose(mind, item):
			continue
		saw = true
		if now - float(mind.rebukes.get(item.uid, -INF)) < REBUKE_EVERY_HOURS:
			continue
		for uid: int in mind.rebukes.keys():
			if now - float(mind.rebukes[uid]) >= REBUKE_EVERY_HOURS:
				mind.rebukes.erase(uid)  # i rimproveri vecchi non servono più
		mind.rebukes[item.uid] = now
		Offense.on_meddling(mind, taker_id)
		lines[mind.npc_id] = &"roba_posa_mia" if _is_theirs(mind, item.owner_id) else &"roba_posa"
	if not lines.is_empty():
		var said: Array[StringName] = []
		said.assign(lines.keys())
		RumorBus.report(RumorBus.make_fact(taker_id, Offense.VERB_MOVED, item.owner_id, place_id, Offense.WEIGHT_MOVED), said)
		_w.thing_meddled.emit(taker_id, item.owner_id, item.item_id, lines)
	return saw


## `taker_id` si sta portando via una cosa d'altri (afferrata e allontanata dal suo
## posto). Non è ancora un furto: chi vede lo avverte ("riportala"), il padrone la dà
## per rubata solo se non torna (HomeTheft.CARRIED_GRACE_HOURS), o quando se ne
## accorge tornando a casa se nessuno ha visto.
func report_item_carried_off(taker_id: StringName, item: ItemInstance, place_id: StringName) -> void:
	var victim_id := HomeTheft.victim_of(item, taker_id, _w.minds)
	if victim_id == &"":
		return
	var victim: NpcMind = _w.minds[victim_id]
	var now: float = GameClock.time.total_hours
	var lines := {}
	var witnesses: Array[StringName] = []
	for mind in seeing(taker_id):
		if not _knows_whose(mind, item):
			continue
		witnesses.append(mind.npc_id)
		Offense.on_carried_off(mind, taker_id, victim_id)
		mind.rebukes[item.uid] = now
		lines[mind.npc_id] = &"roba_riporta_mia" if _is_theirs(mind, victim_id) else &"roba_riporta"
	HomeTheft.record(victim, item, now, taker_id if witnesses.has(victim_id) else &"")
	if witnesses.is_empty():
		return
	RumorBus.report(RumorBus.make_fact(taker_id, Offense.VERB_TOOK_AWAY, victim_id, place_id, Offense.WEIGHT_TOOK_AWAY), witnesses)
	_w.thing_meddled.emit(taker_id, victim_id, item.item_id, lines)


## Una cosa d'altri portata via afferrandola è stata rimessa al suo posto prima che il
## padrone la desse per rubata: per lui non è mai sparita (come HomeTheft quando un
## oggetto torna in casa), e chi l'aveva visto portarla via si calma.
func report_item_returned(item: ItemInstance, by_id: StringName) -> void:
	if item == null:
		return
	var owner_mind: NpcMind = _w.minds.get(item.owner_id)
	if owner_mind != null:
		owner_mind.stolen_items.erase(item.uid)
	if by_id == &"":
		return
	for mind: NpcMind in _w.minds.values():
		if mind.memory.knows("%s|%s|%s" % [by_id, Offense.VERB_TOOK_AWAY, item.owner_id]):
			Offense.on_returned(mind, by_id)
	for mind in seeing(by_id):
		if mind.rebukes.has(item.uid):
			_w.thing_meddled.emit(by_id, item.owner_id, item.item_id, {mind.npc_id: &"roba_tornata"})
			return


## `mind` capisce che `item` non è di chi lo ha in mano: è suo o di casa sua, lo
## riconosce (Ownership), oppure è un mobile (una sedia, una cassa: stanno dove stanno
## perché sono di qualcuno).
func _knows_whose(mind: NpcMind, item: ItemInstance) -> bool:
	if _is_theirs(mind, item.owner_id) or Ownership.recognises(mind, item):
		return true
	return item.definition != null and item.definition.is_bulky()


## `owner_id` è `mind` o uno di casa sua.
func _is_theirs(mind: NpcMind, owner_id: StringName) -> bool:
	return owner_id == mind.npc_id or Household.same_home(owner_id, mind.npc_id, _w.households)


# --- Attorno a casa (YardRules) ------------------------------------------------

## `pos` è nel cortile di casa di `mind` (o di uno di casa sua), all'aperto?
func in_yard_of(mind: NpcMind, pos: Vector3) -> bool:
	var place_id: StringName = _w.buildings.yard_at(pos)
	if place_id == &"":
		return false
	var place: PlaceInfo = _w.places.get(place_id)
	return place != null and place.owner_id != &"" and _is_theirs(mind, place.owner_id)


## Il padrone `owner_id` fa un passo con `who`, fermo da un pezzo nel suo cortile
## (YardRules.Event): mandarlo via lascia un ricordo. Il corpo dice la battuta.
func report_loitering(owner_id: StringName, who: StringName, event: YardRules.Event) -> void:
	if event == YardRules.Event.NONE:
		return
	var mind: NpcMind = _w.minds.get(owner_id)
	if mind == null:
		return
	if event == YardRules.Event.SEND_AWAY:
		RumorBus.report(RumorBus.make_fact(who, Offense.VERB_LOITERED, owner_id, mind.home_place, Offense.WEIGHT_LOITERED), [owner_id] as Array[StringName])
	_w.yard_event.emit(owner_id, who, YardRules.SITUATIONS[event])


# --- Le stanze di casa (RoomRules) ----------------------------------------------

## Il locale di questa stanza adesso è aperto davvero? (una bottega vuole qualcuno al banco)
func room_open(room: RoomInfo) -> bool:
	if room.kind == &"latrina":
		return true
	var place: PlaceInfo = _w.places.get(room.place_id)
	return place == null or not place.has_tag(&"bottega") or _w.is_shop_open(room.place_id)


## Di chi è la casa in cui si trova chi sta in questa stanza: &"" all'aperto e nei locali
## aperti a tutti (RoomRules.is_in_house, la sola definizione).
func house_of_room(room: RoomInfo) -> StringName:
	return room.owner_id if RoomRules.is_in_house(room, GameClock.time.hour(), room_open(room)) else &""


## Nello stesso edificio di questa stanza c'è adesso un locale aperto a tutti?
func public_open_beside(room: RoomInfo) -> bool:
	var hour: float = GameClock.time.hour()
	for r: RoomInfo in _w.rooms.rooms_of(room.building):
		if r.access == RoomInfo.Access.PUBLIC and r.is_open(hour) and room_open(r) and r.kind != &"latrina":
			return true
	return false


## Come sta `who` nella stanza `room` agli occhi di `host`, uno di casa.
func room_verdict(host: NpcMind, who: StringName, room: RoomInfo) -> RoomRules.Verdict:
	var law: LawBook = _w.law
	if who == AgentState.PLAYER_ID and room.building == Justice.OFFICER_PLACE and law.is_jailed(who):
		return RoomRules.Verdict.FREE  # in cella ce l'ha messo lui
	var now: float = GameClock.time.total_hours
	if not VisitRules.is_guest(host, who, now):
		_w.share_guest(host, who)  # l'ha fatto entrare un altro di casa
	var v := RoomRules.verdict(host, who, room, now, _w.household_of(host.npc_id), room_open(room))
	return RoomRules.from_counter(host, who, v, room, public_open_beside(room))


## `owner_id` fa un passo con `who`, visto dove non deve stare: le parole le dice il
## corpo (room_event), l'intrusione passa dalla porta di sempre.
func report_room(owner_id: StringName, who: StringName, event: RoomRules.Event, v: RoomRules.Verdict, room: RoomInfo) -> void:
	if event == RoomRules.Event.NONE:
		return
	if event == RoomRules.Event.OFFENSE:
		_w.report_intrusion(who, owner_id, v, room)
	_w.room_event.emit(owner_id, who, RoomRules.situation(event, v), room.title())


# --- Convincere chi si ha vicino (Offense.denounce) -------------------------------

## Un abitante che sa qualcosa di brutto sul giocatore, e ce l'ha davanti, lo dice a
## chi ha vicino: "sta' attenta a quello lì, è un ladro". Più il fatto è grave e
## personale, più ne ha voglia (Offense.spread_urge); chi ascolta ci crede secondo la
## stima che ha di chi parla e di quanto conosce il giocatore. Da chiamare a ogni tick.
func check_denounce(mind: NpcMind) -> void:
	var about := AgentState.PLAYER_ID
	var aw: Awareness = mind.awareness.get(about)
	if aw == null or not aw.detected or mind.is_asleep() or mind.is_knocked_out() or Childhood.is_child(mind):
		return
	var now: float = GameClock.time.total_hours
	if now < float(_denounce_from.get(mind.npc_id, -INF)) or PlayerTalk.is_busy(mind):
		return
	if Offense.grade(mind, about) < Offense.Grade.NUISANCE:
		return
	var here: Variant = _w.npc_positions.get(mind.npc_id)
	if not here is Vector3:
		return
	for id: StringName in _w.npc_positions:
		var listener: NpcMind = _w.minds.get(id)
		if listener == null or listener == mind or listener.is_asleep() or listener.is_knocked_out():
			continue
		var there: Vector3 = _w.npc_positions[id]
		if there.distance_to(here) > DENOUNCE_RADIUS or absf(there.y - (here as Vector3).y) > PerceptionRules.FLOOR_GAP:
			continue
		var m := Offense.to_tell(mind, listener, about)
		if m == null:
			continue
		_denounce_from[mind.npc_id] = now + DENOUNCE_EVERY_HOURS
		_denounce(mind, listener, m)
		return


func _denounce(accuser: NpcMind, listener: NpcMind, m: Memory) -> void:
	var names: Dictionary = RumorBus.names()
	var label := Offense.label_of(accuser, m)
	var res := Offense.denounce(accuser, listener, m, _w.rng)
	var heard: Memory = res["heard"]
	var fact := MemoryText.describe(m, names)
	var said := {"chi": listener.first_name(), "etichetta": label, "fatto": fact.left(1).to_upper() + fact.substr(1), Challenge.LISTENER: listener.npc_id}
	var answer := {"chi": accuser.first_name(), Challenge.LISTENER: accuser.npc_id}
	var verdict := Offense.verdict_situation(res["verdict"])
	var lines: Array[Dictionary] = [
		{"who": accuser.npc_id, "situation": &"denuncia", "fallback": String(Offense.LINES[&"denuncia"]), "values": said, "memory": heard},
		{"who": listener.npc_id, "situation": verdict, "fallback": String(Offense.LINES[verdict]), "values": answer},
	]
	RumorBus.lines_spoken.emit(lines)
	RumorBus.rumor_spread.emit(accuser.npc_id, listener.npc_id, heard)
	_w.denounced.emit(accuser.npc_id, listener.npc_id, m.subject, res["verdict"])

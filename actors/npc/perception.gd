extends Node3D
## Percezione di un NPC: vista (cono, luce, ostacoli) e udito (rumore dei passi),
## misurate qui nella scena e passate alle regole pure di sim/perception/.
## Il risultato vive nella mente: mind.awareness_of(id) (Awareness), così lo
## leggono furti, allerta, dialoghi e salvataggio (R1). Per ora osserva solo il giocatore.

## Ogni quanti secondi reali guarda e ascolta.
const UPDATE_SECONDS := 0.1
## Frugargli nelle tasche fa un po' di rumore (stimolo d'udito minimo).
const POCKET_HEARING := 0.3
## Quante persone in fila può avere davanti senza che gli nascondano il giocatore.
const SEE_PAST := 3

var _left := 0.0
var _last_hours := -1.0
## Già ricordato che il giocatore è entrato in casa (si azzera quando esce).
var _entry_reported := false
## Il giocatore, cercato una volta sola (non dieci volte al secondo per abitante).
var _target: Character


func _ready() -> void:
	GameClock.time_skipped.connect(_on_time_skipped)


## Dopo un salto di tempo si ricomincia a contare da adesso: le ore saltate non sono
## ore passate a guardarti (altrimenti ti scoprirebbe in un colpo).
func _on_time_skipped(_hours: float) -> void:
	_last_hours = GameClock.time.total_hours


func _physics_process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	_left = UPDATE_SECONDS
	var npc := get_parent() as Character
	var mind: NpcMind = npc.get(&"mind") if npc != null else null
	if mind == null or GameClock.paused:
		return
	var now := GameClock.time.total_hours
	var dt := 0.0 if _last_hours < 0.0 else now - _last_hours
	_last_hours = now
	if _target == null or not is_instance_valid(_target):
		_target = get_tree().get_first_node_in_group(&"player") as Character
	var target := _target
	if target == null or dt <= 0.0:
		return
	# svenuto, moribondo o morto non vede e non sente niente: non è un testimone
	if mind.is_knocked_out() or mind.is_dying() or mind.is_dead():
		var gone: Awareness = mind.awareness.get(target.character_id)
		if gone != null:
			gone.seeing = false
		return
	var sight := _sight_of(target, npc, mind)
	var hearing := 0.0
	var d := global_position.distance_to(target.global_position)
	hearing = PerceptionRules.hearing(d, target.noise_level(), mind.is_asleep(), PerceptionRules.attention(mind.personality))
	if target.get(&"pocket_victim") == npc:
		hearing = maxf(hearing, POCKET_HEARING)
	var aw: Awareness = mind.awareness.get(target.character_id)
	if aw == null:
		if sight <= 0.0 and hearing <= 0.0:
			return
		aw = mind.awareness_of(target.character_id)
	aw.update(sight, hearing, dt, now, target.current_house, mind.npc_id)
	var on_stairs := _watch_threshold(target, npc, mind, aw, sight > 0.0 or hearing > 0.0)
	if target.current_room != null:
		_watch_rooms(target, npc, mind, aw, on_stairs, dt, now)
	else:
		aw.room_watch.cool(dt * RoomRules.COOL_FACTOR)
		_remember_entry(target, mind, aw, on_stairs)
	_watch_yard(target, mind, aw, dt, now)


## Quanto vede il bersaglio adesso (0..1): cono, luce sul bersaglio, muri in mezzo.
func _sight_of(target: Character, npc: Character, mind: NpcMind) -> float:
	if mind.is_asleep():
		return 0.0
	var aim := target.global_position + Vector3(0.0, 0.8 if target.is_crouching else 1.4, 0.0)
	var to := aim - global_position
	# guarda dove guarda la testa (girata da un riflesso, verso chi parla), non il busto
	var forward: Vector3 = npc.call(&"gaze_forward") if npc.has_method(&"gaze_forward") else -npc.global_transform.basis.z
	var angle := rad_to_deg(Vector3(forward.x, 0.0, forward.z).angle_to(Vector3(to.x, 0.0, to.z)))
	if angle > PerceptionRules.PERIPHERAL_HALF_ANGLE or to.length() > PerceptionRules.VIEW_DISTANCE * 1.2:
		return 0.0
	var occluded := _occluded(aim, npc, target)
	var h: Household = WorldState.household_of(target.current_house)
	var light := PerceptionRules.light_at(GameClock.time.hour(), target.is_indoor, h != null and h.lights_on)
	return PerceptionRules.sight(to.length(), angle, light, target.is_crouching, occluded, PerceptionRules.attention(mind.personality))


## C'è un muro (o una porta chiusa) tra gli occhi e `aim`? Una mela sul tavolo non
## nasconde nessuno (gli oggetti stanno sul loro strato), e nemmeno un altro abitante in mezzo.
func _occluded(aim: Vector3, npc: Character, target: Character) -> bool:
	var query := PhysicsRayQueryParameters3D.create(global_position, aim)
	query.collision_mask = 0xFFFFFFFF & ~Pickup.ITEM_LAYER
	var skip: Array[RID] = [npc.get_rid(), target.get_rid()]
	for i in SEE_PAST:
		query.exclude = skip
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return false
		var body := hit.get("collider") as Character
		if body == null:
			return true
		skip.append(body.get_rid())
	return true


## Il giocatore in una stanza di casa sua (RoomRules): chi ci può stare è salutato una
## volta per visita, gli altri vengono prima rimandati di là, poi interrogati, poi messi
## alla porta; solo chi resta è un intruso. Mentre parlano il conto sta fermo.
func _watch_rooms(target: Character, npc: Character, mind: NpcMind, aw: Awareness, on_stairs: bool, dt: float, now: float) -> void:
	var room := target.current_room
	var who := target.character_id
	var ours := room.owner_id != &"" and (room.owner_id == mind.npc_id or Household.same_home(room.owner_id, mind.npc_id, WorldState.households))
	if on_stairs:
		return  # ci pensa la soglia (ThresholdRules)
	var v := WorldState.property.room_verdict(mind, who, room) if ours else RoomRules.Verdict.FREE
	if v == RoomRules.Verdict.FREE:
		_entry_reported = false
	elif RoomRules.allowed(v) and aw.detected and not _entry_reported:
		_entry_reported = true
		WorldState.report_intrusion(who, mind.npc_id)  # ospite o amico: lo saluta e basta
	var talking: bool = target.has_method(&"controls_locked") and target.call(&"controls_locked")
	if talking and not RoomRules.allowed(v):
		return
	var event := RoomRules.step(mind, who, aw.room_watch, v, room, aw.detected, dt, now)
	if TrespassTalk.asks(event, v):
		_ask_in_room(target, npc, mind, event, v, room)
	WorldState.property.report_room(mind.npc_id, who, event, v, room)


## L'ha trovato dove non deve stare: lo ferma da dove si trova (CallOut) e gli chiede
## conto (TrespassTalk). Se è troppo lontano, o ha altro per la testa, resta la battuta gridata.
func _ask_in_room(target: Character, npc: Character, mind: NpcMind, event: RoomRules.Event, v: RoomRules.Verdict, room: RoomInfo) -> void:
	if target.character_id != AgentState.PLAYER_ID or not npc.has_method(&"begin_conversation"):
		return
	if PlayerTalk.is_busy(mind) or Hostility.rank(mind.hostility_toward(target.character_id)) >= Hostility.rank(Hostility.Level.WARNING):
		return  # sta facendo altro di serio, o con lui non parla più
	if WorldState.law.pursuit == target.character_id:
		return  # l'appuntato gli corre dietro: non è il momento di fermarlo a spiegarsi
	if not CallOut.can_call(npc.global_position.distance_to(target.global_position), _same_building(npc, target)):
		return
	target.velocity = Vector3.ZERO
	if npc.has_method(&"face"):
		npc.call(&"face", target.global_position, 1.0)
	DialogueBox.open_for(npc, target, false, false, TrespassTalk.in_room(room, v, event == RoomRules.Event.ORDER_OUT))


func _same_building(a: Node3D, b: Node3D) -> bool:
	var up := Vector3(0.0, 1.0, 0.0)
	return WorldState.buildings.building_at(a.global_position + up) == WorldState.buildings.building_at(b.global_position + up)


## La prima volta che vede il giocatore in casa sua se lo ricorda (R10: una volta per visita).
func _remember_entry(target: Character, mind: NpcMind, aw: Awareness, on_stairs := false) -> void:
	if not Household.same_home(target.current_house, mind.npc_id, WorldState.households):
		# sulle scale di casa sua, già ripreso (ThresholdRules): è la stessa visita
		if not on_stairs:
			_entry_reported = false
		return
	if _entry_reported or not aw.detected:
		return
	_entry_reported = true
	# Ospite, amico o intruso: lo decide VisitRules (bussare, inviti, fiducia).
	WorldState.report_intrusion(target.character_id, mind.npc_id)


## Il giocatore comincia a salire verso casa sua da una bottega o da un ufficio aperti
## (ThresholdRules): se lui è lì dentro e se ne accorge lo chiama da dove si trova
## (CallOut, fino a CALL_DISTANCE: dal bancone va bene) e gli chiede dove va
## (ThresholdTalk); se dopo sale lo stesso è un intruso. True se è oltre la soglia.
func _watch_threshold(target: Character, npc: Character, mind: NpcMind, aw: Awareness, senses: bool) -> bool:
	if WorldState.property.threshold_public(mind, target.global_position) == null:
		return false
	var talking: bool = target.has_method(&"controls_locked") and target.call(&"controls_locked")
	var inside := _same_building(npc, target)
	# un salto tra gli scaffali non è salire le scale
	var grounded := target.is_on_floor() or not target.is_physics_processing()
	if talking or not inside or _entry_reported or not grounded:
		return true
	# lo chiama da dove si trova, anche dal bancone (CallOut): troppo lontano non lo ferma
	if not CallOut.can_call(npc.global_position.distance_to(target.global_position), inside):
		return true
	match WorldState.property.threshold_step(mind, target.character_id, senses or aw.detected):
		ThresholdRules.Step.ASK:
			target.velocity = Vector3.ZERO
			if npc.has_method(&"face"):
				npc.call(&"face", target.global_position, 1.0)
			DialogueBox.open_for(npc, target, false, true)
		ThresholdRules.Step.INTRUSION:
			_entry_reported = true
			WorldState.report_intrusion(target.character_id, mind.npc_id)
	return true


## Il giocatore fermo da un pezzo attorno a casa sua, sotto i suoi occhi (YardRules):
## un saluto se lo stima, altrimenti chiede, manda via, avverte. Mentre parla con
## qualcuno non conta.
func _watch_yard(target: Character, mind: NpcMind, aw: Awareness, dt: float, now: float) -> void:
	if mind.home_place == &"":
		return
	var talking: bool = target.has_method(&"controls_locked") and target.call(&"controls_locked")
	var in_yard := not talking and target.current_house == &"" and WorldState.property.in_yard_of(mind, target.global_position)
	WorldState.property.report_loitering(mind.npc_id, target.character_id, YardRules.step(mind, aw, in_yard, dt, now))

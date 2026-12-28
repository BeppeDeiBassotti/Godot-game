class_name Door
extends AnimatableBody3D
## Porta con il cardine nell'origine del nodo: l'anta va verso +X locale e si apre
## ruotando attorno a +Y locale (open_angle_deg > 0: l'anta va verso −Z locale).
##
## - E (interact) la apre e la chiude.
## - Se `lock_id` è chiusa a chiave (WorldState.locks) non si apre: il giocatore deve
##   prima aprire la serratura (F, vedi Character). Un lock_id sconosciuto conta come aperto.
## - Gli NPC che vanno verso la porta la aprono da soli (se è chiusa a chiave, solo
##   se hanno la chiave) e la richiudono quando si sono allontanati.
## - Chi è stato fatto entrare dopo aver bussato la trova aperta finché non è passato:
##   `hold_open()` la tiene (VisitRules.hold_over dice quando lasciarla andare).
## - Una porta `sealed` non si apre mai (la botola nella cantina di Ernesto).
## - Da dentro si apre sempre, anche chiusa a chiave: nessuno resta chiuso in casa d'altri.
## - Una porta con `shop_id` è quella di una bottega (ShopRules): si spalanca da sola
##   quando apre (c'è chi ci lavora) e si chiude quando chiude; chiusa, non entra nessuno
##   tranne chi ci lavora (con la chiave, se c'è la serratura).
## Generata da tools/modelli/genera_paese.py: si registra nel gruppo &"porte".

signal opened(by: Node)
signal closed(by: Node)
## Qualcuno ha provato ad aprirla ma è chiusa a chiave (o sigillata).
signal blocked(by: Node)

## È tra due stanze dello stesso edificio (lo scrive il generatore del paese).
@export var inner := false
@export var door_id: StringName
## Serratura (WorldState.locks). Vuoto = nessuna serratura.
@export var lock_id: StringName
var _building: StringName = &"_"  # cache di building(): &"_" = non ancora calcolato
@export var display_name := "Porta"
@export var open_angle_deg := 95.0
## Secondi per aprirsi o chiudersi del tutto.
@export var swing_time := 0.5
@export var start_open := false
## Non si apre in nessun modo.
@export var sealed := false
## Cosa si legge provando ad aprire una porta sigillata.
@export_multiline var sealed_text := "Non si apre."
## La bottega di cui è la porta (place_id con il tag &"bottega"); vuoto = nessuna.
@export var shop_id: StringName
## Gli NPC la aprono passando.
@export var npc_auto_open := true
## Secondi dopo che l'ultimo NPC si è allontanato prima di richiuderla.
@export var auto_close_delay := 1.2
## Profondità della zona davanti e dietro la porta in cui un NPC la apre.
@export var npc_sense_depth := 1.6

## Strato della porta aperta del tutto: lo stesso degli oggetti raccoglibili
## (Pickup.ITEM_LAYER), che chi cammina non urta ma il mirino del giocatore sì.
## Così l'anta spalancata non blocca nessuno e si può ancora richiudere con E.
const OPEN_LAYER := 4

var _open := false
var _t := 0.0  # 0 = chiusa, 1 = aperta
var _closed_basis: Basis
var _closed_layer := 1
var _width := 1.0
var _height := 2.0
## NPC vicini alla porta, e quelli che non sono riusciti ad aprirla (non riprovano finché restano lì).
var _npcs_near: Array[Node3D] = []
var _npcs_refused: Array[Node3D] = []
var _opened_by_npc := false
var _close_timer := 0.0
var _label: Label3D
var _label_time := 0.0
## Secondi dopo una bussata senza risposta prima di dire "Nessuno risponde".
const KNOCK_WAIT_SECONDS := 4.0
var _knock_wait := 0.0
var _answering := false
## L'invitato per cui la porta resta aperta (hold_open) e i secondi che restano.
var _held_for: Node3D
var _hold_left := 0.0
## Com'era la bottega l'ultima volta che la porta l'ha guardata (-1 = mai).
var _shop_state := -1


## Entro questi metri chi c'è sente la porta che si apre o si chiude e alza gli occhi.
const HEARD_METERS := 6.0

func _ready() -> void:
	add_to_group(&"porte")
	_closed_basis = transform.basis
	_closed_layer = collision_layer
	for child in get_children():
		var shape := child as CollisionShape3D
		if shape != null and shape.shape is BoxShape3D:
			var size: Vector3 = (shape.shape as BoxShape3D).size
			_width = size.x
			_height = size.y
			break
	if start_open:
		_open = true
		_t = 1.0
		_apply()
		_note_state()
	WorldState.loaded.connect(_on_world_loaded)
	if shop_id != &"":
		WorldState.shop_changed.connect(_on_shop_changed)
	if npc_auto_open and not sealed:
		_make_sensor.call_deferred()


func is_open() -> bool:
	return _open


func is_locked() -> bool:
	if lock_id == &"":
		return false
	var locks: Variant = WorldState.get(&"locks")
	return locks != null and locks.is_locked(lock_id)


## Suggerimento sotto il mirino (ui/interaction_prompt.gd).
func interaction_hint() -> String:
	if door_id == Justice.CELL_DOOR and not _open and WorldState.policing.bail_hint() != "":
		return WorldState.policing.bail_hint()  # da dentro la cella: la cauzione (scheda 15)
	if _open:
		return "E: chiudi %s" % display_name.to_lower()
	var text := "E: apri %s" % display_name.to_lower()
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if house_owner() != &"" and player != null and not _is_inside(player):
		text += "   ·   B: bussa"
	return text


## Di chi è la casa di questa porta (&"" = di nessuno, o non è una casa).
func house_owner() -> StringName:
	if lock_id == &"":
		return &""
	var def: LockDefinition = WorldState.locks.definition(lock_id)
	# solo la porta d'ingresso di casa (non la cantina o un ripostiglio)
	if def == null or not WorldState.minds.has(def.owner_id) or not WorldState.households.has(def.place_id):
		return &""
	return def.owner_id


## B davanti alla porta di una casa: si bussa. Il padrone, se è in casa e sveglio,
## viene ad aprire (VisitRules, NpcDoorVisit); altrimenti dopo un po' nessuno risponde.
func knock(by: Node) -> void:
	if _open:
		_say("È già aperta.")
		return
	var host := house_owner()
	Audio.play_at(&"bussa", _handle_position(), 0.0, 25.0)
	_say("Toc toc toc...")
	if host == &"" or not (by is Character) or (by as Character).character_id == host:
		return
	_knock_wait = KNOCK_WAIT_SECONDS
	WorldState.knock_on_door(host, by as Character, self)


## Il padrone sta venendo ad aprire (o ha finito). Finché risponde, la porta che ha
## aperto non si richiude da sola: sta parlando sulla soglia.
func answering(yes: bool) -> void:
	_answering = yes
	if yes:
		_knock_wait = 0.0
	elif _open and _held_for == null and _opened_by_npc:
		_close_timer = auto_close_delay


## Chi ha bussato ha avuto risposta da uno che è fuori: niente "Nessuno risponde".
func answered_from_outside() -> void:
	_knock_wait = 0.0


## Tiene la porta aperta per `visitor`, che è stato invitato a entrare: non si richiude
## finché non è passato, non se n'è andato o non è scaduto il tempo (VisitRules.hold_over).
func hold_open(visitor: Node3D, seconds := VisitRules.HOLD_SECONDS) -> void:
	_held_for = visitor
	_hold_left = seconds
	if not _open:
		open()


## Vero finché qualcuno la tiene aperta: il padrone sulla soglia o l'invito appena dato.
func is_held() -> bool:
	return _answering or _held_for != null


func _update_hold(delta: float) -> void:
	if _held_for == null:
		return
	_hold_left -= delta
	var over := not is_instance_valid(_held_for) or not _open
	if not over:
		var center := _center_position()
		var to := _held_for.global_position - center
		to.y = 0.0
		var inward := inside_point(1.0) - center
		inward.y = 0.0
		var inside_by := to.dot(inward.normalized()) if inward.length() > 0.01 else 0.0
		over = VisitRules.hold_over(inside_by, to.length(), _hold_left)
	if over:
		_held_for = null
		if _open and not start_open and not (shop_id != &"" and _shop_open()):
			# da qui in poi si comporta come una porta aperta da uno di casa: si richiude
			_opened_by_npc = true
			_close_timer = auto_close_delay
			_note_state()


## Un punto dalla parte di dentro, `distance` metri oltre la soglia.
func inside_point(distance: float) -> Vector3:
	var def: LockDefinition = WorldState.locks.definition(lock_id)
	var place: PlaceInfo = WorldState.places.get(def.place_id) if def != null else null
	var center := _center_position()
	if place == null:
		return center
	var inward := place.position - center
	inward.y = 0.0
	return center + inward.normalized() * distance


## E sulla porta: la apre o la chiude. Dalla cella, chi è dentro paga la cauzione.
func interact(by: Node) -> void:
	if door_id == Justice.CELL_DOOR and not _open and WorldState.law.is_jailed(AgentState.PLAYER_ID) and by != null and by.is_in_group(&"player"):
		WorldState.policing.pay_bail(by)
		return
	if _open:
		close(by)
	else:
		try_open(by)


## Prova ad aprirla: no se è sigillata o chiusa a chiave (gli NPC con la chiave passano).
func try_open(by: Node = null) -> bool:
	if _open:
		return true
	if sealed:
		_refuse(by, sealed_text)
		return false
	var inside := by is Node3D and _is_inside(by as Node3D)
	if shop_id != &"" and lock_id == &"" and not inside and not _shop_open() and not _works_here(by):
		_refuse(by, WorldState.shop_closed_text(shop_id))
		return false
	if is_locked() and not inside and not _npc_can_unlock(by):
		_refuse(by, WorldState.shop_closed_text(shop_id) if shop_id != &"" and not _shop_open() else "Chiusa a chiave.")
		return false
	open(by)
	return true


## Vero se `by` (un abitante) da fuori riuscirebbe a passare: porta aperta, o chiusa
## ma senza chiave o con la chiave sua. Non apre niente (vedi try_open).
func lets_through(by: Node) -> bool:
	if _open:
		return true
	if sealed:
		return false
	var inside := by is Node3D and _is_inside(by as Node3D)
	if shop_id != &"" and lock_id == &"" and not inside and not _shop_open() and not _works_here(by):
		return false
	return not is_locked() or inside or _npc_can_unlock(by)


## L'edificio a cui dà questa porta (BuildingZones), &"" se non si sa.
func building() -> StringName:
	if _building == &"_":
		_building = WorldState.buildings.building_at(inside_point(1.2) + Vector3.UP * 0.5)
	return _building


## Vero se è una porta tra due stanze dello stesso edificio: non fa entrare nessuno da fuori.
func is_inner() -> bool:
	return inner


## Un punto davanti alla porta, dalla parte di fuori, `distance` metri dalla soglia.
func outside_point(distance: float) -> Vector3:
	return inside_point(-distance)


## Vero se la bottega di questa porta è aperta adesso.
func _shop_open() -> bool:
	return shop_id == &"" or WorldState.is_shop_open(shop_id)


## Vero se `by` lavora nella bottega di questa porta (ci entra anche quando è chiusa).
func _works_here(by: Node) -> bool:
	var mind: Variant = by.get(&"mind") if by != null else null
	return mind is NpcMind and (mind as NpcMind).workplaces.has(shop_id)


## La bottega ha aperto (la porta si spalanca) o chiuso (la porta si chiude).
func _on_shop_changed(place_id: StringName, now_open: bool) -> void:
	if place_id != shop_id or _shop_state == int(now_open):
		return
	_shop_state = int(now_open)
	if now_open:
		_opened_by_npc = false  # resta spalancata: non la richiude chi passa
		if _open:
			_note_state()
		else:
			open()
	else:
		close()


## La apre senza controllare la serratura.
func open(by: Node = null) -> void:
	if _open:
		return
	_open = true
	_note_state()
	Audio.play_at(&"porta_apri", _handle_position(), -4.0, 18.0)
	WorldState.noise_made.emit(_handle_position(), HEARD_METERS, &"porta")  # chi è lì alza gli occhi (Reflex)
	opened.emit(by)


func close(by: Node = null) -> void:
	if not _open:
		return
	_open = false
	_opened_by_npc = false
	_held_for = null
	_note_state()
	Audio.play_at(&"porta_chiudi", _handle_position(), -4.0, 20.0)
	WorldState.noise_made.emit(_handle_position(), HEARD_METERS, &"porta")
	closed.emit(by)


## L'id con cui la porta sta in WorldState.fixtures: il suo `door_id`, o il nome del nodo.
func state_id() -> StringName:
	return door_id if door_id != &"" else StringName(name)


## Scrive in WorldState.fixtures com'è adesso (R1: lo stato sta in sim/, così si salva).
func _note_state() -> void:
	var state := FixtureStates.DoorState.CLOSED
	if _open:
		state = FixtureStates.DoorState.OPEN_BY_NPC if _opened_by_npc else FixtureStates.DoorState.OPEN
	WorldState.fixtures.set_door(state_id(), state)


## Dopo un caricamento: la porta si ritrova com'era, senza cigolii e già al suo posto.
func _on_world_loaded() -> void:
	var state := WorldState.fixtures.door(state_id())
	_open = state != FixtureStates.DoorState.CLOSED and not sealed
	_opened_by_npc = state == FixtureStates.DoorState.OPEN_BY_NPC
	_close_timer = auto_close_delay
	_t = 1.0 if _open else 0.0
	_apply()


func _physics_process(delta: float) -> void:
	var target := 1.0 if _open else 0.0
	if not is_equal_approx(_t, target):
		_t = move_toward(_t, target, delta / maxf(swing_time, 0.01))
		_apply()
	_update_npcs(delta)
	if _knock_wait > 0.0:
		_knock_wait -= delta
		if _knock_wait <= 0.0 and not _answering:
			_say("Nessuno risponde.")
	if _label != null and _label.visible:
		FloatingLabel.fit(_label)
		_label_time -= delta
		_label.modulate.a = clampf(_label_time, 0.0, 1.0)
		if _label_time <= 0.0:
			_label.visible = false


func _apply() -> void:
	var angle := deg_to_rad(open_angle_deg) * smoothstep(0.0, 1.0, _t)
	transform.basis = _closed_basis * Basis(Vector3.UP, angle)
	# Aperta del tutto, l'anta non fa più da muro: chi esce non resta incastrato
	# tra l'anta e lo stipite (Giulia restava bloccata dietro la sua porta). Non
	# spegne la collisione, però: passa su OPEN_LAYER, così il mirino la trova
	# ancora e si può richiudere (prima, spalancata, non si chiudeva più).
	set_deferred(&"collision_layer", OPEN_LAYER if _t > 0.95 else _closed_layer)


# --- NPC -------------------------------------------------------------------------

## Il turno per passare dal vano (DoorwayRules): chi lo tiene e da quando.
var _turn_holder: Node3D
var _turn_since := 0.0
var _turn_side := 0  # da che parte del vano era chi ha il turno quando l'ha preso


## `by` sta per passare: true se tocca a lui, false se deve farsi da parte e aspettare.
func claim(by: Node3D) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	var holder_id := &""
	var holder_distance := INF
	if _turn_holder != null and is_instance_valid(_turn_holder):
		holder_id = StringName(str(_turn_holder.get_instance_id()))
		holder_distance = _flat_to_center(_turn_holder)
	var asker_id := StringName(str(by.get_instance_id()))
	var winner := DoorwayRules.holder_after(holder_id, holder_distance, now - _turn_since, asker_id)
	if winner == asker_id and holder_id != asker_id:
		_turn_holder = by
		_turn_since = now
		_turn_side = _side_of(by)
	# chi va nello stesso verso gli va dietro senza aspettare (DoorwayRules.may_follow)
	return winner == asker_id or DoorwayRules.may_follow(_turn_side, _side_of(by))


## Da che parte del vano sta `body`: +1 / -1, 0 se è proprio sulla soglia.
func _side_of(body: Node3D) -> int:
	var normal: Vector3 = ((get_parent() as Node3D).global_transform.basis * _closed_basis).z
	var along := (body.global_position - _center_position()).dot(normal)
	if absf(along) < 0.15:
		return 0
	return 1 if along > 0.0 else -1


## Distanza in pianta di `body` dal centro del vano.
func distance_to_doorway(body: Node3D) -> float:
	return _flat_to_center(body)


## Il centro del vano, in pianta (dove si mette in fila chi aspetta).
func doorway_center() -> Vector3:
	return _center_position()


func _flat_to_center(body: Node3D) -> float:
	var to := body.global_position - _center_position()
	to.y = 0.0
	return to.length()

## Secondi con il giocatore lontano dopo cui una porta che ha lasciato aperta si chiude
## da sé (le porte di casa di base stanno chiuse: chi è in casa la richiude), e quanto
## lontano. Le botteghe aperte e le porte nate aperte (chiesa, uffici) restano come sono.
const FORGOTTEN_SECONDS := 15.0
const FORGOTTEN_DISTANCE := 6.0
var _forgotten := 0.0
## Sopra questa velocità (m/s) chi sta vicino alla porta la sta attraversando.
const PASSING_SPEED := 0.3
## Chi sta più vicino di così al centro del vano è nella porta: la tiene aperta anche fermo,
## e se la trova chiusa e spinge la apre da qualunque parte spinga.
const IN_DOORWAY := 0.9


func _close_forgotten(delta: float) -> void:
	if not _open or _opened_by_npc or start_open or (shop_id != &"" and _shop_open()):
		_forgotten = 0.0
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and player.global_position.distance_to(_center_position()) < FORGOTTEN_DISTANCE:
		_forgotten = 0.0
		return
	_forgotten += delta
	if _forgotten >= FORGOTTEN_SECONDS and (_npcs_near.is_empty() or not _anyone_moving()):
		close()


func _anyone_moving() -> bool:
	# conta solo chi sta passando: chi cammina o spinge per andare da qualche parte
	# (anche contro l'anta chiusa). Chi è arrivato e sta fermo lì vicino, in piedi al suo
	# posto dentro casa, seduto o a letto, non la tiene aperta: prima bastava stare in
	# piedi e chi si fermava appena dentro casa non la richiudeva mai (visto dall'utente
	# il 10/12/2026). Non si guarda la mente: chi va a letto ha già l'azione "dormire"
	# mentre cammina verso casa, e deve poter entrare.
	for npc in _npcs_near:
		if is_instance_valid(npc) and _is_passing(npc):
			return true
	return false


## Sta passando: si muove, o vuole muoversi (spinge contro l'anta o aspetta il turno).
func _is_passing(npc: Node3D) -> bool:
	if npc.get(&"seated") == true:
		return false
	if _flat_to_center(npc) < IN_DOORWAY:
		return true  # in mezzo al vano: la porta non gli si chiude addosso
	var body := npc as CharacterBody3D
	if body != null and Vector2(body.velocity.x, body.velocity.z).length() > PASSING_SPEED:
		return true
	var wish: Variant = npc.get(&"move_input")
	return wish is Vector3 and Vector2((wish as Vector3).x, (wish as Vector3).z).length() > 0.1


func _update_npcs(delta: float) -> void:
	_update_hold(delta)
	if _open and is_held():
		# sulla soglia si parla, o l'invitato sta entrando: nessuno la richiude
		_close_timer = auto_close_delay
		_forgotten = 0.0
		return
	_close_forgotten(delta)
	if _npcs_near.is_empty() or not _anyone_moving():
		# nessuno che passa (chi sta fermo lì vicino, seduto o a dormire, non la tiene aperta)
		if _opened_by_npc:
			_close_timer -= delta
			if _close_timer <= 0.0:
				close()
		return
	_close_timer = auto_close_delay
	if _open:
		return
	var center := _center_position()
	for npc in _npcs_near:
		if npc in _npcs_refused or not is_instance_valid(npc):
			continue
		# solo chi cammina verso la porta: chi passa davanti alla casa la lascia chiusa
		var to_door := center - npc.global_position
		to_door.y = 0.0
		var vel := (npc as CharacterBody3D).velocity if npc is CharacterBody3D else Vector3.ZERO
		vel.y = 0.0
		var wish: Variant = npc.get(&"move_input")
		if vel.length() < 0.3 and wish is Vector3:
			vel = (wish as Vector3) * 1.0  # schiacciato contro l'anta chiusa: conta dove vuole andare
			vel.y = 0.0
		var in_doorway := _flat_to_center(npc) < IN_DOORWAY and vel.length() >= 0.1
		if not in_doorway and (vel.length() < 0.3 or vel.normalized().dot(to_door.normalized()) < 0.5):
			continue
		if try_open(npc):
			_opened_by_npc = true
			_note_state()
			return
		_npcs_refused.append(npc)


func _npc_can_unlock(by: Node) -> bool:
	if by == null or by.get(&"mind") == null:
		return false  # il giocatore apre la serratura da sé (F)
	if _is_inside(by as Node3D):
		return true  # da dentro la serratura si gira a mano: nessuno resta chiuso in casa d'altri
	var mind: Variant = by.get(&"mind")
	if mind is NpcMind and (mind as NpcMind).household != null:
		var house: Household = (mind as NpcMind).household
		if house.house_id == lock_id and house.has_member((mind as NpcMind).npc_id):
			return true  # chi ci abita ha la sua chiave, anche i bambini
	var locks: Variant = WorldState.get(&"locks")
	var agent: Variant = by.get(&"agent")
	return locks != null and agent != null and locks.can_unlock(agent, lock_id)


## Vero se `body` è dalla parte di dentro: la stessa del luogo a cui la serratura (o
## la bottega) appartiene.
func _is_inside(body: Node3D) -> bool:
	var def: LockDefinition = WorldState.locks.definition(lock_id) if lock_id != &"" else null
	var place: PlaceInfo = WorldState.places.get(def.place_id if def != null else shop_id)
	if body == null or place == null:
		return false
	var center := _center_position()
	var inward := place.position - center
	var to_body := body.global_position - center
	inward.y = 0.0
	to_body.y = 0.0
	return inward.length() > 0.5 and to_body.dot(inward.normalized()) > 0.1


func _make_sensor() -> void:
	var area := Area3D.new()
	area.name = "%s_sensore" % name
	area.monitorable = false
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(_width + 0.6, 2.0, npc_sense_depth * 2.0)
	shape.shape = box
	area.add_child(shape)
	# la zona non ruota con l'anta: sta nel genitore, dove sta la porta chiusa
	get_parent().add_child(area)
	area.transform = Transform3D(_closed_basis, transform.origin) * Transform3D(Basis.IDENTITY, Vector3(_width / 2.0, 1.0, 0.0))
	area.body_entered.connect(_on_body_entered)
	area.body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node3D) -> void:
	if body.get(&"mind") != null and body not in _npcs_near:
		_npcs_near.append(body)


func _on_body_exited(body: Node3D) -> void:
	_npcs_near.erase(body)
	_npcs_refused.erase(body)


# --- aspetto ---------------------------------------------------------------------

func _refuse(by: Node, text: String) -> void:
	Audio.play_at(&"porta_bloccata", _handle_position(), -4.0, 15.0)
	blocked.emit(by)
	if by != null and by.has_method(&"door_blocked"):
		by.door_blocked(self)  # l'NPC rinuncia e sceglie altro
	if by != null and by.get(&"mind") == null:
		_say(text)


## Scritta che compare per un paio di secondi accanto alla maniglia.
func _say(text: String) -> void:
	if _label == null:
		_label = FloatingLabel.make()
		_label.no_depth_test = true
		_label.top_level = true
		add_child(_label)
	_label.text = text
	_label.global_position = _handle_position() + Vector3(0.0, 0.35, 0.0)
	_label.visible = true
	_label_time = 2.5


func _handle_position() -> Vector3:
	return global_transform * Vector3(_width - 0.1, minf(1.0, _height * 0.5), 0.0)


func _center_position() -> Vector3:
	return get_parent().global_transform * Transform3D(_closed_basis, transform.origin) * Vector3(_width / 2.0, 0.0, 0.0)

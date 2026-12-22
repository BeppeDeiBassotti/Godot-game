class_name CharacterMotion
extends RefCounted
## Lo spostamento del corpo a terra e dove si trova, tolti da character.gd per tenerlo
## leggibile: il passo con move_and_slide() (saltato da chi sta fermo), le spinte tra
## giocatore e abitanti, e ogni tanto "sono al chiuso? in casa di chi?" (R9). Il corpo
## lo espone con Character.shove(); il resto lo chiama da _physics_process().

## Ogni quanto (secondi) chi è fermo ricontrolla comunque il pavimento sotto i piedi.
const REST_RECHECK := 0.5
## Quanto forte si spinge camminando contro un abitante (m/s) e in quanto si spegne.
const SHOVE_SPEED := 1.3
const SHOVE_FADE := 6.0
## Ogni quanto (secondi) guarda se ha un soffitto sopra e di chi è la casa.
const HOUSE_CHECK := 0.3

var _body: Character
## Fermo a terra (scheda 24, prestazioni): dove si è fermato e da quanto non ricontrolla
## il pavimento. Finché nessuno lo sposta, move_and_slide() non serve.
var _rest_at := Vector3.INF
var _rest_check := 0.0
## Spinta leggera ricevuta da chi ci cammina contro (il giocatore che sposta un
## abitante incastrato, richiesta dell'utente del 12/12/2026): m/s, si spegne da sola.
var _shove := Vector3.ZERO
var _house_check_left := 0.0


func _init(body: Character) -> void:
	_body = body


## Muove il corpo. Chi sta fermo a terra (senza spinta, velocità nulla, nessuno l'ha
## spostato) salta move_and_slide(): con tutto il paese chiuso in casa a tremare, gli
## scontri con i muri di sedici corpi fermi costavano metà del fotogramma. Ogni
## REST_RECHECK secondi ricontrolla lo stesso, se il pavimento sparisse.
func move(on_floor: bool, dir: Vector3, delta: float) -> void:
	var still := on_floor and dir.length_squared() < 0.0001 and _body.velocity.length_squared() < 0.0001
	if still and _body.global_position == _rest_at and _shove.length_squared() <= 0.0001:
		_rest_check -= delta
		if _rest_check > 0.0:
			return
	_body.move_and_slide()
	_rest_check = REST_RECHECK
	_rest_at = _body.global_position if still else Vector3.INF
	if _body.pushes_npcs and dir.length_squared() > 0.01:
		_push_npcs(dir)
	if _shove.length_squared() > 0.0001:
		_apply_shove(delta)


## Una spinta leggera da fuori: un passo di lato, non un volo. Seduti, a terra o
## morti non si spostano.
func shove(v: Vector3) -> void:
	if _body.seated or _body.is_dead():
		return
	_shove = Vector3(v.x, 0.0, v.z).limit_length(SHOVE_SPEED)


## Spinge piano gli abitanti contro cui sta camminando, nella direzione del passo.
func _push_npcs(dir: Vector3) -> void:
	for i in _body.get_slide_collision_count():
		var other := _body.get_slide_collision(i).get_collider() as Character
		if other == null or other == _body or not other.is_in_group(&"npc"):
			continue
		var away := Vector3(dir.x, 0.0, dir.z).normalized()
		other.shove(away * SHOVE_SPEED)


func _apply_shove(delta: float) -> void:
	var keep := _body.velocity
	_body.velocity = _shove
	_body.move_and_slide()
	_body.velocity = keep
	_rest_at = Vector3.INF
	_shove = _shove.move_toward(Vector3.ZERO, SHOVE_FADE * delta)


## Ogni tanto guarda se ha un soffitto sopra (al chiuso) e di chi è la casa; `now` = subito.
func update_house(delta: float, now := false) -> void:
	_house_check_left = 0.0 if now else _house_check_left - delta
	if _house_check_left > 0.0 or not _body.is_inside_tree():
		return
	_house_check_left = HOUSE_CHECK
	var from := _body.global_position + Vector3(0.0, 1.0, 0.0)
	var space := _body.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, 8.0, 0.0))
	query.exclude = [_body.get_rid()]
	var ceiling := not space.intersect_ray(query).is_empty()
	# sotto una gronda c'è il tetto sopra ma i muri sono da una parte sola: si contano
	var walls := 0
	if ceiling:
		for i in PerceptionRules.WALL_DIRECTIONS:
			var a := TAU * i / PerceptionRules.WALL_DIRECTIONS
			query.to = from + Vector3(cos(a), 0.0, sin(a)) * PerceptionRules.WALL_PROBE
			if not space.intersect_ray(query).is_empty():
				walls += 1
	_body.is_indoor = PerceptionRules.is_indoor(ceiling, walls)
	# "al chiuso" resta com'era (vale anche in miniera, sotto una tettoia, alla fermata);
	# "in casa di qualcuno" invece solo tra i muri di un edificio, non sotto la sua gronda
	# o nell'orto accanto (BuildingZones)
	var in_walls := _body.is_indoor and (WorldState.buildings.is_empty() or WorldState.buildings.building_at(from) != &"")
	_body.current_room = WorldState.rooms.room_at(_body.global_position)
	if _body.current_room != null:
		_body.current_house = WorldState.property.house_of_room(_body.current_room)
	else:
		_body.current_house = PerceptionRules.house_owner_at(_body.global_position, WorldState.places, in_walls, _body.game_hour())
	if _body.character_id == AgentState.PLAYER_ID:
		WorldState.player_place = WorldState.place_at(_body.global_position, Character.PLAYER_PLACE_RADIUS)
		WorldState.player_position = _body.global_position

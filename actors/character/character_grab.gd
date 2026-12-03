class_name CharacterGrab
extends RefCounted
## Il gesto di afferrare un oggetto del mondo e portarlo davanti a sé (tasto E tenuto
## premuto per il giocatore), posarlo e lanciarlo. Tolto da character.gd per tenerlo
## leggibile: il corpo lo espone con grab(), release_grab(), throw_grabbed().
## Le regole stanno in sim/items/grab_rules.gd (GrabRules). L'oggetto resta un Pickup
## per terra che si muove con la fisica; nella simulazione lo dice AgentState.carrying.

## Quanto forte l'oggetto insegue il punto in cui lo si tiene (1/s) e la velocità massima.
const FOLLOW := 14.0
const MAX_SPEED := 9.0
## Quanto in fretta si raddrizza e gira con chi lo tiene (1/s).
const TURN := 10.0
## Secondi di fila lontano dalla presa prima di perderla (incastrato contro un muro).
const LOSE_AFTER := 0.35
## Ogni quanto (s) si guarda se la roba d'altri è stata portata via o rimessa a posto.
const CHECK_SECONDS := 0.5
## Le cose ingombranti si tengono più in basso degli occhi, per vederci oltre.
const BULKY_DROP := 0.55
## E almeno così sollevate da terra (m, sotto il fondo).
const LIFT_OFF_FLOOR := 0.15

var _body: Character
## L'oggetto afferrato (null = niente).
var target: Pickup
var _item: ItemInstance
var _yaw_offset := 0.0
var _tilt := Basis.IDENTITY
var _far_for := 0.0
var _check_left := 0.0
var _taken := false
## Già visto (e rimproverato) con questa cosa d'altri in mano, in questa presa.
var _meddled := false


func _init(body: Character) -> void:
	_body = body


func is_grabbing() -> bool:
	return target != null and is_instance_valid(target)


## Afferra `p`. Restituisce "" se ci riesce, altrimenti il motivo da mostrare
## (o "" anche quando non c'è niente da dire, es. troppo lontano).
func grab(p: Pickup) -> String:
	if is_grabbing():
		release()
	if p == null or not is_instance_valid(p) or not p.is_available() or _body.is_busy() or _body.is_knocked_out():
		return ""
	if _body.global_position.distance_to(p.global_position) > _body.reach + 0.6:
		return ""
	if not GrabRules.can_grab(p.definition):
		return GrabRules.LINES[&"troppo_pesante"]
	if p.has_sitter():
		return GrabRules.LINES[&"occupato"]
	p.start_hold(_body)
	if not p.home_house_known:
		# la prima volta: se era al suo posto, la casa dove sta il posto è quella di chi lo prende in mano adesso
		p.home_house_known = true
		p.home_house = _body.current_house if p.global_position.distance_to(p.home_position) < GrabRules.RETURNED_DISTANCE else &""
	target = p
	_item = p.preview_item()
	# già portato via da lui un'altra volta (e posato lontano): riportarlo indietro conta
	var last: Dictionary = _item.history[-1] if not _item.history.is_empty() else {}
	_taken = last.get("how", &"") == &"portato" and last.get("by", &"") == _body.character_id
	_far_for = 0.0
	_check_left = CHECK_SECONDS
	_meddled = false
	var b := p.global_basis.orthonormalized()
	var yaw := b.get_euler().y
	_yaw_offset = yaw - _body.global_rotation.y
	# le cose ingombranti si raddrizzano; le altre restano come le si è prese
	_tilt = Basis.IDENTITY if p.definition.is_bulky() else Basis(Vector3.UP, -yaw) * b
	if _body.agent != null:
		_body.agent.carrying = _item
		_body.agent.carrying_away = _taken
	return ""


## Lascia andare l'oggetto, con una spinta in avanti di `throw_speed` m/s (0 = posato).
func release(throw_speed: float = 0.0) -> void:
	var p := target
	target = null
	if _body.agent != null:
		_body.agent.drop_carried()
	if p == null or not is_instance_valid(p):
		_item = null
		return
	p.end_hold()
	if throw_speed > 0.0:
		var dir := -_body.grab_anchor().basis.z
		p.linear_velocity = dir.normalized() * throw_speed + _body.velocity
		p.angular_velocity = Vector3(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)) * (0.0 if p.definition.is_bulky() else 1.0)
	else:
		# posato: una cosa piccola segue un po' lo slancio, un mobile si appoggia e basta
		p.linear_velocity = Vector3.ZERO if p.definition.is_bulky() else p.linear_velocity.limit_length(1.5)
		p.angular_velocity = Vector3.ZERO
	# rimesso a posto conta solo se lo si posa: un lancio parte da qui ma finisce altrove
	if throw_speed <= 0.0:
		_check_ownership(p)
	_item = null


## Lancia l'oggetto: più pesa, meno va lontano (GrabRules.throw_speed).
func throw() -> void:
	if is_grabbing():
		release(GrabRules.throw_speed(target.definition.weight))


## Peso di quello che si tiene (0 = niente).
func carried_weight() -> float:
	return target.definition.weight if is_grabbing() and target.definition != null else 0.0


func carried_definition() -> ItemDefinition:
	return target.definition if is_grabbing() else null


## A ogni passo di fisica: l'oggetto insegue il punto davanti agli occhi.
func tick(delta: float) -> void:
	if target == null:
		return
	if not is_instance_valid(target) or target.is_queued_for_deletion() or not target.is_inside_tree():
		release()
		return
	if _body.is_knocked_out() or _body.is_busy() or _body.seated:
		release()
		return
	var anchor := _body.grab_anchor()
	var def := target.definition
	var want := anchor.origin - anchor.basis.z * GrabRules.hold_distance(def)
	if def.is_bulky():
		# più in basso degli occhi, ma mai contro il pavimento: un mobile spinto nel terreno si ribalta
		var half := (target.center() - target.global_position).length()
		want.y = maxf(want.y - BULKY_DROP, _body.global_position.y + half + LIFT_OFF_FLOOR)
	var err := want - target.center()
	_far_for = _far_for + delta if err.length() > GrabRules.LOSE_DISTANCE else 0.0
	if _far_for > LOSE_AFTER:
		release()
		return
	target.linear_velocity = (err * FOLLOW).limit_length(MAX_SPEED)
	var wanted := Basis(Vector3.UP, _body.global_rotation.y + _yaw_offset) * _tilt
	var q := (wanted * target.global_basis.orthonormalized().inverse()).get_rotation_quaternion()
	var angle := q.get_angle()
	if angle > PI:
		angle -= TAU
	target.angular_velocity = q.get_axis() * angle * TURN if absf(angle) > 0.001 else Vector3.ZERO
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_SECONDS
		_check_ownership(target)


## La roba d'altri portata lontano dal suo posto è presa (HomeTheft, da WorldState);
## rimessa a posto prima che il padrone se ne accorga, non è successo niente.
func _check_ownership(p: Pickup) -> void:
	if _item == null or _item.owner_id == &"" or _item.owner_id == _body.character_id:
		return
	var now_house := _body.current_house
	var place := WorldState.place_at(_body.global_position, 6.0) if _body.is_inside_tree() else &""
	if not _taken and p.is_held():
		if GrabRules.is_taken_away(_item.owner_id, _body.character_id, p.home_position, p.global_position, p.home_house, now_house):
			_taken = true
			if _body.agent != null:
				_body.agent.carrying_away = true
			# nella storia resta che l'ha portato via lui: è la riga che conta per HomeTheft
			_item.history.append({"by": _body.character_id, "from": &"mondo", "to": _body.character_id, "hour": _body.game_hour(), "how": &"portato"})
			# non è ancora un furto: chi vede lo avverte, e il padrone lo considera rubato
			# solo se non torna al suo posto (WorldState.report_item_carried_off)
			WorldState.report_item_carried_off(_body.character_id, _item, place)
		elif not _meddled and GrabRules.is_meddling(p.home_position, p.global_position):
			# ce l'ha in mano e basta: una stramberia, chi vede lo rimprovera
			_meddled = WorldState.report_item_moved(_body.character_id, _item, place)
	elif _taken and not p.is_held():
		if GrabRules.is_back_home(_item.owner_id, p.home_position, p.global_position, p.home_house, now_house):
			_taken = false
			if not _item.history.is_empty() and _item.history[-1].get("how", &"") == &"portato":
				_item.history.pop_back()
			WorldState.report_item_returned(_item, _body.character_id)

class_name Stalker
extends Node3D
## Il corpo del Lungo (regole in sim/horror/stalker_rules.gd, stato in
## WorldState.stalker). Uno solo, nella scena del paese. Non ha mente, non ha
## collisioni, non si può colpire né toccare: è un'apparizione.
## Di notte, quando il giocatore è nel bosco, ogni tanto ricompare dietro di lui tra gli
## alberi e sta lì a guardarlo, girando la testa. Se il giocatore lo fissa troppo, gli
## va incontro o spara, sparisce; se non lo guarda per un po', cambia posto più vicino
## (si sente un ramo spezzarsi). A paura alta a volte chiama con la voce di un abitante
## che il giocatore conosce, e una volta per notte si fa trovare davanti, vicino.
## Il modello lo genera tools/modelli/genera_creatura.py.

const MODEL := preload("res://assets/modelli/creature/lungo.glb")
## Perni del modello (uguali a HEAD_PIVOT e ARM_PIVOT in genera_creatura.py).
const HEAD_PIVOT := Vector3(0.0, 2.42, -0.62)
## Dove stanno gli occhi, nella testa (davanti alle orbite).
const EYES: Array[Vector3] = [Vector3(-0.125, 0.035, -0.255), Vector3(0.125, 0.035, -0.255)]
const EYE_COLOR := Color(0.95, 0.92, 0.68)
## Il lume degli occhi: un quadratino che resta di qualche pixel a ogni distanza (si vede
## da lontano, nel buio, ma gli alberi lo coprono).
const GLINT_SIZE := 0.0055
## Ogni quanto (secondi reali) controlla dove sei e fa salire l'inquietudine.
const CHECK_EVERY := 0.25
## Il cono di vista del giocatore conta un po' più stretto dello schermo (al bordo non lo noti).
const VIEW_SHRINK := 0.8
## Quando ricompare deve stare fuori dallo schermo almeno di tanto (gradi).
const HIDDEN_MARGIN_DEG := 12.0
## Davanti a te: quanto aspetta che lo guardi, e quanto resta quando lo vedi.
const FRONT_WAIT := 3.0
const FRONT_LOOK := 0.35
## Uno sparo entro tanto da te lo fa sparire.
const SHOT_SCARES := 80.0
## Prima comparsa possibile dopo un caricamento o l'avvio (secondi).
const FIRST_REST := 8.0
## Cerca un albero entro tanto dal punto scelto, e ci si mette di lato.
const TREE_SNAP := 7.0
const TREE_SIDE := 0.75

enum Phase { HIDDEN, WATCHING, FRONT }

var phase := Phase.HIDDEN
var haunting := false

var _rng := RandomNumberGenerator.new()
var _model: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _check_left := 0.0
var _last_hours := -1.0
var _rest_left := FIRST_REST
var _watch_from := 0.0
var _looked := 0.0
var _unseen := 0.0
var _seen_counted := false
var _time := 0.0
var _front_left := 0.0
var _tilt_target := 0.0
var _tilt_left := 0.0


func _ready() -> void:
	_rng.seed = 1974
	GameClock.time_skipped.connect(_on_time_skipped)
	_model = MODEL.instantiate()
	add_child(_model)
	_head = _model.get_node_or_null(^"Testa") as Node3D
	for n: NodePath in [^"BraccioS", ^"BraccioD"]:
		var arm := _model.get_node_or_null(n) as Node3D
		if arm != null:
			_arms.append(arm)
	_add_eyes()
	visible = false
	add_to_group(&"lungo")
	var world := get_node_or_null(^"/root/WorldState")
	if world != null:
		world.noise_made.connect(_on_noise)


func _process(delta: float) -> void:
	if GameClock.paused:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var cam := get_viewport().get_camera_3d()
	if player == null or cam == null:
		return
	if not WorldState.stalker_enabled:
		# spento dal menu di pausa: non esce, niente inquietudine né voci
		haunting = false
		if phase != Phase.HIDDEN:
			_vanish(false)
		WorldState.stalker.dread = 0.0
		return
	_check_left -= delta
	if _check_left <= 0.0:
		_check_left = CHECK_EVERY
		_check_place(player)
	if not haunting:
		if phase != Phase.HIDDEN:
			_vanish(false)
		return
	match phase:
		Phase.HIDDEN:
			_rest_left -= delta
			if _rest_left <= 0.0:
				if StalkerRules.may_appear(WorldState.stalker):
					_appear(player, cam)
				else:
					_rest_left = 2.0
		Phase.WATCHING, Phase.FRONT:
			_watch(delta, player, cam)


## Le ore saltate non contano come ore passate nel bosco: l'inquietudine riparte da adesso.
func _on_time_skipped(_hours: float) -> void:
	_last_hours = GameClock.time.total_hours


## Dove sei: nel bosco di notte (haunting) o no; fa scorrere l'inquietudine.
func _check_place(player: Node3D) -> void:
	var now: float = GameClock.time.total_hours
	var hours := 0.0 if _last_hours < 0.0 or now < _last_hours else now - _last_hours
	_last_hours = now
	var pos := player.global_position
	var terrain := TerrainZones.shared()
	var trees := terrain.trees_near(pos, StalkerRules.TREE_RADIUS).size() if terrain != null else 0
	var zone := terrain.zone_at(pos) if terrain != null else &""
	var from_village := Vector2(pos.x, pos.z).length()
	haunting = StalkerRules.haunts(GameClock.time.hour(), zone, trees, from_village) and not _indoors(player)
	WorldState.stalker_tick(hours, haunting)


func _indoors(player: Node3D) -> bool:
	var v: Variant = player.get(&"is_indoor")
	return v is bool and v


# --- Comparire, guardare, sparire --------------------------------------------

func _appear(player: Node3D, cam: Camera3D) -> void:
	var state: StalkerState = WorldState.stalker
	var now: float = GameClock.time.total_hours
	var forward := -cam.global_basis.z
	var front := StalkerRules.wants_front(state, now, _rng)
	var dist := StalkerRules.FRONT_DISTANCE if front else StalkerRules.watch_distance(state.dread)
	for attempt in 10:
		var spot := StalkerRules.spot_ahead(player.global_position, forward, dist, _rng) if front \
			else _beside_tree(StalkerRules.spot_behind(player.global_position, forward, dist, _rng), player.global_position)
		var ground: Variant = _ground(spot)
		if ground == null:
			continue
		var pos: Vector3 = ground
		if not front and StalkerRules.in_view(cam.global_position, forward, pos + Vector3.UP * 2.0, _half_fov(cam) + HIDDEN_MARGIN_DEG):
			continue
		if not _clear_line(cam.global_position, pos + Vector3.UP * 2.2, player):
			continue
		_show_at(pos, player.global_position)
		_watch_from = player.global_position.distance_to(pos)
		if front:
			phase = Phase.FRONT
			_front_left = FRONT_WAIT
			StalkerRules.note_front(state, now)
		else:
			phase = Phase.WATCHING
			Audio.play_at(&"lungo_ramo", pos + Vector3.UP, -2.0, 70.0)
			if StalkerRules.wants_mimic(state, _rng):
				_mimic(player, pos)
		return
	_rest_left = 3.0  # niente posto buono: riprova fra poco


func _watch(delta: float, player: Node3D, cam: Camera3D) -> void:
	_animate(delta, player)
	var eye := global_position + Vector3.UP * 2.3
	var seen := StalkerRules.in_view(cam.global_position, -cam.global_basis.z, eye, _half_fov(cam) * VIEW_SHRINK) \
		and _clear_line(cam.global_position, eye, player)
	var dist := Vector2(global_position.x - player.global_position.x, global_position.z - player.global_position.z).length()
	if seen:
		_looked += delta
		_unseen = 0.0
		if not _seen_counted and StalkerRules.counts_as_seen(_looked):
			_seen_counted = true
			WorldState.report_stalker_seen()
	else:
		_unseen += delta
	if phase == Phase.FRONT:
		_front_left -= delta
		if _looked >= FRONT_LOOK:
			Audio.play_at(&"lungo_stridio", global_position + Vector3.UP * 2.0, 2.0, 60.0)
			_vanish(false)
		elif _front_left <= 0.0:
			_vanish(false)
		return
	if dist < StalkerRules.vanish_distance(_watch_from) or _looked >= StalkerRules.look_limit(WorldState.stalker.dread):
		_vanish(true)
	elif _unseen >= StalkerRules.SHIFT_AFTER:
		# non lo guardi da un pezzo: cambia posto, più vicino (lo senti, non lo vedi)
		phase = Phase.HIDDEN
		visible = false
		_appear(player, cam)


## Sparisce. `close` = l'hai fissato o gli sei andato incontro: si sente il respiro.
func _vanish(close: bool) -> void:
	if close and visible:
		Audio.play_at(&"lungo_respiro", global_position + Vector3.UP * 2.0, 0.0, 40.0)
	visible = false
	phase = Phase.HIDDEN
	_rest_left = StalkerRules.rest_seconds(WorldState.stalker.dread, _rng)


func _show_at(pos: Vector3, look_to: Vector3) -> void:
	global_position = pos
	look_at(Vector3(look_to.x, pos.y, look_to.z), Vector3.UP)
	visible = true
	_looked = 0.0
	_unseen = 0.0
	_seen_counted = false
	_tilt_target = 0.0
	_tilt_left = 0.0


## Chiama con la voce di uno che conosci (o con la tua).
func _mimic(player: Node3D, pos: Vector3) -> void:
	var names: Array[String] = []
	for mind: NpcMind in WorldState.minds.values():
		if WorldState.player_knowledge.has_met(mind.npc_id):
			names.append(mind.first_name())
	names.sort()
	StalkerRules.note_mimic(WorldState.stalker)
	Audio.play_at(&"lungo_sussurro", pos + Vector3.UP * 2.0, 0.0, 70.0)
	var hud := player.get_node_or_null(^"Hud")
	if hud != null and hud.has_method(&"toast"):
		hud.toast(StalkerRules.mimic_line(names, _rng))


func _on_noise(pos: Vector3, _radius: float, kind: StringName) -> void:
	if phase == Phase.HIDDEN or kind not in [&"sparo", &"esplosione"]:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and pos.distance_to(player.global_position) <= SHOT_SCARES:
		_vanish(true)


# --- Corpo ------------------------------------------------------------------------

## Gira piano verso di te, inclina la testa a scatti, le braccia oscillano appena.
func _animate(delta: float, player: Node3D) -> void:
	_time += delta
	var to := player.global_position - global_position
	var want := atan2(-to.x, -to.z)
	rotation.y = lerp_angle(rotation.y, want, minf(1.0, delta * 0.8))
	if _head != null:
		_tilt_left -= delta
		if _tilt_left <= 0.0:
			_tilt_left = _rng.randf_range(0.6, 2.4)
			_tilt_target = _rng.randf_range(-0.55, 0.55) if _rng.randf() < 0.6 else 0.0
		# scatti: arriva quasi subito, non scivola
		_head.rotation.z = lerpf(_head.rotation.z, _tilt_target, minf(1.0, delta * 14.0))
		_head.rotation.x = 0.12 + sin(_time * 0.7) * 0.04
	for i in _arms.size():
		_arms[i].rotation.x = sin(_time * 0.9 + i * 1.7) * 0.05
		_arms[i].rotation.z = (1 if i == 0 else -1) * (0.04 + sin(_time * 0.5 + i) * 0.02)


func _add_eyes() -> void:
	if _head == null:
		return
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = EYE_COLOR
	mat.emission_enabled = true
	mat.emission = EYE_COLOR
	mat.emission_energy_multiplier = 2.0
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.045, 0.028, 0.02)
	var glint_mat := StandardMaterial3D.new()
	glint_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glint_mat.albedo_color = EYE_COLOR
	glint_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	glint_mat.fixed_size = true
	glint_mat.disable_fog = true
	var glint_mesh := QuadMesh.new()
	glint_mesh.size = Vector2(GLINT_SIZE, GLINT_SIZE * 0.7)
	for p: Vector3 in EYES:
		var eye := MeshInstance3D.new()
		eye.mesh = mesh
		eye.material_override = mat
		eye.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		eye.position = p
		_head.add_child(eye)
		var glint := MeshInstance3D.new()
		glint.mesh = glint_mesh
		glint.material_override = glint_mat
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glint.position = p + Vector3(0.0, 0.0, -0.02)
		_head.add_child(glint)


# --- Geometria ---------------------------------------------------------------------

func _half_fov(cam: Camera3D) -> float:
	# fov di Godot è verticale; in orizzontale lo schermo vede di più
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(1.0, size.y)
	return rad_to_deg(atan(tan(deg_to_rad(cam.fov) * 0.5) * aspect))


## Il punto accanto all'albero più vicino a `spot`, di lato rispetto a chi guarda.
func _beside_tree(spot: Vector3, viewer: Vector3) -> Vector3:
	var terrain := TerrainZones.shared()
	if terrain == null:
		return spot
	var trees := terrain.trees_near(spot, TREE_SNAP)
	if trees.is_empty():
		return spot
	var tp: Vector3 = trees[0]["position"]
	var to := Vector3(tp.x - viewer.x, 0.0, tp.z - viewer.z).normalized()
	var side := to.cross(Vector3.UP) * (1.0 if _rng.randf() < 0.5 else -1.0)
	return Vector3(tp.x, spot.y, tp.z) + side * TREE_SIDE


## Il terreno sotto `p` (raggio dall'alto), o null.
func _ground(p: Vector3) -> Variant:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 60.0, p + Vector3.DOWN * 60.0)
	q.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if not hit.is_empty() else null


## Niente muri o tronchi tra `from` e `to`.
func _clear_line(from: Vector3, to: Vector3, player: Node3D) -> bool:
	var q := PhysicsRayQueryParameters3D.create(from, to)
	q.collision_mask = 1
	if player is CollisionObject3D:
		q.exclude = [(player as CollisionObject3D).get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

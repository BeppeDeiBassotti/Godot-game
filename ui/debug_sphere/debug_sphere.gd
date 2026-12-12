class_name DebugSphere
extends Node
## La sfera onnisciente (strumento di debug): una pallina luminosa che fluttua accanto
## al giocatore e lo segue. F2 apre la finestra delle domande (SphereWindow): si scrive
## in italiano e Claude risponde guardando i dati vivi del gioco (ClaudeLink +
## SphereTools, sola lettura). Si crea da codice come figlio del giocatore
## (Player._ready). Guida per lo sviluppatore: docs/SFERA_ONNISCIENTE.md.

const LOCK_SOURCE := &"sfera"
## Dove sta rispetto alla testa del giocatore (destra, su, avanti: -Z è davanti).
const OFFSET := Vector3(0.75, 0.1, -1.15)
const FOLLOW_SPEED := 3.5
const BOB_HEIGHT := 0.06
const BOB_SPEED := 2.1
const RADIUS := 0.09
const COLOR_IDLE := Color(0.55, 0.85, 1.0)
const COLOR_BUSY := Color(1.0, 0.85, 0.45)
const COLOR_ERROR := Color(0.95, 0.45, 0.35)

var character: Character
var link: ClaudeLink
var window: SphereWindow

var _orb: Node3D
var _core_mat: StandardMaterial3D
var _halo_mat: StandardMaterial3D
var _time := 0.0
var _error_flash := 0.0
var _placed := false


func _ready() -> void:
	character = get_parent() as Character
	link = ClaudeLink.new()
	add_child(link)
	window = SphereWindow.new()
	window.link = link
	window.context_fn = _context
	window.closed.connect(_on_window_closed)
	window.sphere_toggled.connect(func(on: bool) -> void: _orb.visible = on)
	add_child(window)
	link.failed.connect(func(_t: String) -> void: _error_flash = 1.5)
	_build_orb()
	_orb.visible = link.show_sphere


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == KEY_F2:
		if window.is_open:
			window.close()
		else:
			_open()
		get_viewport().set_input_as_handled()


func _open() -> void:
	# Non sopra un'altra finestra (dialogo, inventario, taccuino) che ha già bloccato i comandi.
	if character != null and character.controls_locked():
		return
	window.open()
	if character != null:
		character.lock_controls(LOCK_SOURCE, true)


func _on_window_closed() -> void:
	if character != null:
		character.lock_controls(LOCK_SOURCE, false)


func _process(delta: float) -> void:
	_time += delta
	_error_flash = maxf(0.0, _error_flash - delta)
	if _orb == null or not _orb.visible:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	# Segue la testa girando solo con lo sguardo orizzontale, così non balla quando guardi su e giù.
	var yaw := Basis(Vector3.UP, cam.global_rotation.y)
	var target := cam.global_position + yaw * OFFSET
	target.y += sin(_time * BOB_SPEED) * BOB_HEIGHT
	if not _placed:
		_orb.global_position = target
		_placed = true
	else:
		_orb.global_position = _orb.global_position.lerp(target, 1.0 - exp(-FOLLOW_SPEED * delta))
	# Colore e pulsazione: azzurra a riposo, dorata mentre pensa, rossa se qualcosa va storto.
	var color := COLOR_IDLE
	var pulse := 1.0 + sin(_time * 1.3) * 0.05
	if link.busy:
		color = COLOR_BUSY
		pulse = 1.0 + sin(_time * 7.0) * 0.15
	elif _error_flash > 0.0:
		color = COLOR_ERROR
	_core_mat.albedo_color = color
	_core_mat.emission = color
	_halo_mat.albedo_color = Color(color, 0.18)
	_orb.scale = Vector3.ONE * pulse
	_orb.rotate_y(delta * 0.8)


func _build_orb() -> void:
	_orb = Node3D.new()
	_orb.name = "SferaOnnisciente"
	_orb.top_level = true
	add_child(_orb)
	var core := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	core.mesh = mesh
	_core_mat = StandardMaterial3D.new()
	_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_core_mat.emission_enabled = true
	_core_mat.albedo_color = COLOR_IDLE
	_core_mat.emission = COLOR_IDLE
	core.material_override = _core_mat
	core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orb.add_child(core)
	var halo := MeshInstance3D.new()
	var halo_mesh := SphereMesh.new()
	halo_mesh.radius = RADIUS * 1.7
	halo_mesh.height = RADIUS * 3.4
	halo_mesh.radial_segments = 12
	halo_mesh.rings = 6
	halo.mesh = halo_mesh
	_halo_mat = StandardMaterial3D.new()
	_halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_halo_mat.albedo_color = Color(COLOR_IDLE, 0.18)
	halo.material_override = _halo_mat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_orb.add_child(halo)


## Una riga di contesto che viaggia con la domanda: quando, dove sei, chi hai vicino
## (così "questo qui" o "lui" si capisce).
func _context() -> String:
	var parts: PackedStringArray = ["giorno %d, %s" % [GameClock.time.day(), GameClock.time.formatted()]]
	parts.append("il giocatore è a " + (String(WorldState.player_place) if WorldState.player_place != &"" else "nessun luogo preciso"))
	if character != null:
		var best: Character = null
		var best_d := INF
		for node in get_tree().get_nodes_in_group(&"npc"):
			var c := node as Character
			if c == null:
				continue
			var d := c.global_position.distance_to(character.global_position)
			if d < best_d:
				best_d = d
				best = c
		if best != null:
			parts.append("l'abitante più vicino è %s a %.0f m" % [best.character_id, best_d])
		var cam := get_viewport().get_camera_3d()
		var ray := character.get_node_or_null(^"Head/Camera3D/InteractRay") as RayCast3D
		if cam != null and ray != null and ray.is_colliding():
			var hit := ray.get_collider() as Node
			while hit != null and not hit is Character:
				hit = hit.get_parent()
			if hit != null:
				parts.append("sta guardando %s" % (hit as Character).character_id)
	return "; ".join(parts)

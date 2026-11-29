extends Node3D
## Le mani del giocatore in prima persona: mostrano davanti alla camera l'oggetto
## equipaggiato (Character.equipped) e lo usano.
##   E                  raccoglie (Character.pick_up); se le mani sono vuote, lo impugna
##   rotellina / Q      passa all'oggetto successivo dell'inventario (o alle mani vuote)
##   clic sinistro      usa: spara, colpisce o mangia
##   R                  ricarica, prendendo una scatola di munizioni dall'inventario se serve
##   G                  posa l'oggetto (lo fa Character.drop)
## Le armi leggono i numeri da data/armi/<item_id>.tres (WeaponData); lo stato di
## caricatore e scorta è un FirearmState (sim/items/) legato al singolo oggetto (uid),
## così un'arma posata e ripresa ha ancora gli stessi colpi.

signal shot_fired(origin: Vector3, item_id: StringName)
signal item_used(item_id: StringName)
## Un colpo con un'arma bianca parte (anche a vuoto): serve all'audio.
signal swung(item_id: StringName)
signal target_hit(target: Node, damage: float, item_id: StringName)

## Pose davanti alla camera (−Z è avanti) per categoria di oggetto.
var poses := {
	&"cibo": Transform3D(Basis.from_euler(Vector3(0.2, 0.4, 0.0)), Vector3(0.22, -0.2, -0.45)),
	&"munizioni": Transform3D(Basis.from_euler(Vector3(0.2, 0.4, 0.0)), Vector3(0.22, -0.22, -0.45)),
	&"attrezzo": Transform3D(Basis.from_euler(Vector3(-0.9, 0.15, -0.25)), Vector3(0.3, -0.32, -0.5)),
	&"arma_bianca": Transform3D(Basis.from_euler(Vector3(-0.9, 0.15, -0.25)), Vector3(0.3, -0.32, -0.5)),
	&"arma_da_fuoco": Transform3D(Basis(), Vector3(0.16, -0.17, -0.38)),
}
const MAX_MARKS := 60

var item_id: StringName
var display_name := ""
var category: StringName
var weapon: WeaponData
var firearm: FirearmState

var _scene: PackedScene
var _view: Node3D
var _muzzle := Vector3.ZERO
var _busy := 0.0
var _rng := RandomNumberGenerator.new()
var _character: Character
## Stato delle armi da fuoco per oggetto: uid di ItemInstance -> FirearmState.
var _firearms: Dictionary = {}
var _item: ItemInstance
var _camera: Camera3D
var _label: Label
var _marks: Array[Node3D] = []
var _off_view: Node3D


func _ready() -> void:
	_rng.randomize()
	_camera = get_parent() as Camera3D
	var n := get_parent()
	while n != null and not (n is Character):
		n = n.get_parent()
	_character = n as Character
	if _character != null:
		_character.equipped_changed.connect(_on_equipped_changed)
		_character.equipment_changed.connect(_on_equipment_changed)
		_character.picked_up.connect(_on_picked_up)
	_ensure_action(&"attack", _mouse(MOUSE_BUTTON_LEFT))
	_ensure_action(&"reload", _key(KEY_R))
	_ensure_action(&"next_item", _key(KEY_Q))
	_build_hud()
	_refresh_hud()


func _process(delta: float) -> void:
	_busy = maxf(0.0, _busy - delta)
	# l'inventario nasce nel _ready di Character, che arriva dopo quello dei figli
	if _character != null and _character.inventory != null and not _character.inventory.changed.is_connected(_refresh_hud):
		_character.inventory.changed.connect(_refresh_hud)
		_refresh_hud()
	if firearm != null:
		var was_reloading := firearm.is_reloading()
		firearm.tick(delta)
		if was_reloading != firearm.is_reloading() or was_reloading:
			_refresh_hud()


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event.is_action_pressed(&"attack"):
		use()
	elif event.is_action_pressed(&"reload"):
		reload()
	elif event.is_action_pressed(&"next_item"):
		cycle(1)
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle(1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle(-1)


# --- impugnare ---------------------------------------------------------------------------
## Mostra in mano l'oggetto di questa scena (una di assets/oggetti/).
## Di solito non serve chiamarlo: basta Character.equip(item).
func hold(scene: PackedScene, item: ItemInstance = null) -> void:
	clear()
	var sample := scene.instantiate()
	_scene = scene
	_item = item
	item_id = sample.get("item_id")
	display_name = sample.get("display_name")
	category = _category_of(sample.get("definition") as ItemDefinition)
	var holder := sample.get_node_or_null("Modello") as Node3D
	var model_path := holder.scene_file_path if holder != null else ""
	sample.queue_free()
	if model_path == "":
		return
	# una copia nuova del modello .glb, senza la fisica dell'oggetto
	var model := (load(model_path) as PackedScene).instantiate() as Node3D
	_view = Node3D.new()
	_view.name = "Impugnato"
	_view.transform = poses.get(category, poses[&"cibo"])
	add_child(_view)
	_view.add_child(model)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	weapon = WeaponData.for_item(item_id)
	firearm = null
	if weapon != null and weapon.is_firearm():
		var key: int = item.uid if item != null else -1
		if not _firearms.has(key):
			_firearms[key] = FirearmState.create(weapon)
		firearm = _firearms[key]
		_muzzle = _find_muzzle(model)
	_refresh_hud()


func clear() -> void:
	if _view != null:
		_view.queue_free()
	_view = null
	_scene = null
	_item = null
	item_id = &""
	weapon = null
	firearm = null
	_refresh_hud()


## Passa all'oggetto successivo (step = 1) o precedente (−1) dell'inventario;
## dopo l'ultimo ci sono le mani vuote.
func cycle(step: int) -> void:
	if _character == null or _busy > 0.0:
		return
	var choices: Array = [null]
	for it in _character.inventory.items:
		# salta ciò che è già nella mano secondaria o sulla schiena (zaino)
		var where := _character.slot_of(it)
		if where == &"" or where == AgentState.SLOT_MAIN:
			choices.append(it)
	var i := choices.find(_character.equipped)
	_character.equip(choices[posmod(i + step, choices.size())])


func _on_equipped_changed(item: ItemInstance) -> void:
	var path := _scene_path(item)
	if path == "":
		clear()
		return
	hold(load(path), item)


## La mano secondaria si limita a mostrare l'oggetto a sinistra (non si usa ancora).
## TODO(milestone 4): usare l'oggetto della mano secondaria (lanterna, scudo...).
func _on_equipment_changed(slot: StringName, item: ItemInstance) -> void:
	if slot != AgentState.SLOT_OFF:
		return
	if _off_view != null:
		_off_view.queue_free()
		_off_view = null
	var path := _scene_path(item)
	if path == "":
		return
	var sample := (load(path) as PackedScene).instantiate()
	var holder := sample.get_node_or_null("Modello") as Node3D
	var model_path := holder.scene_file_path if holder != null else ""
	sample.free()
	if model_path == "":
		return
	var model := (load(model_path) as PackedScene).instantiate() as Node3D
	_off_view = Node3D.new()
	_off_view.name = "ManoSecondaria"
	# la posa della mano destra, specchiata a sinistra
	_off_view.transform = Transform3D(Basis.from_euler(Vector3(0.2, -0.4, 0.0)), Vector3(-0.24, -0.22, -0.45))
	add_child(_off_view)
	_off_view.add_child(model)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Appena raccolto un oggetto, se le mani sono vuote lo si impugna.
func _on_picked_up(item: ItemInstance) -> void:
	if _character.equipped == null and _character.slot_of(item) == &"":
		_character.equip(item)
	else:
		_refresh_hud()


## Scena dell'oggetto nel mondo, o "" se il tipo non ne ha una valida.
static func _scene_path(item: ItemInstance) -> String:
	if item == null or item.definition == null:
		return ""
	var path := item.definition.scene_path
	return path if path != "" and ResourceLoader.exists(path) else ""


## Categoria dalle tag del tipo (data/items/<id>.tres): decide la posa e l'uso.
static func _category_of(def: ItemDefinition) -> StringName:
	if def == null:
		return &"attrezzo"
	for tag in [&"arma_da_fuoco", &"arma_bianca", &"attrezzo", &"munizioni", &"cibo"]:
		if def.has_tag(tag):
			return tag
	return &"attrezzo"


# --- usare ---------------------------------------------------------------------------------
func use() -> void:
	if _scene == null or _busy > 0.0:
		return
	if firearm != null:
		_shoot()
	elif weapon != null:
		_swing()
	elif category == &"cibo":
		_eat()


func reload() -> void:
	if firearm == null:
		return
	if firearm.reserve <= 0:
		_open_ammo_box()
	if firearm.start_reload():
		_refresh_hud()
		var t := create_tween()
		t.tween_property(_view, "rotation:x", -0.8, 0.25)
		t.tween_interval(maxf(0.0, weapon.reload_time - 0.5))
		t.tween_property(_view, "rotation:x", 0.0, 0.25)


## Se nell'inventario c'è una scatola di munizioni giuste, la apre: i colpi vanno nella scorta.
func _open_ammo_box() -> void:
	if _character == null or weapon.ammo_id == &"":
		return
	var box := _character.inventory.find(weapon.ammo_id)
	if box == null:
		return
	var rounds := 10
	var path := _scene_path(box)
	if path != "":
		var sample := (load(path) as PackedScene).instantiate()
		rounds = int(sample.get_meta(&"munizioni", rounds))
		sample.free()
	# la scatola si apre e sparisce: nella sua storia resta "consumato"
	if Inventory.consume(box, _character.inventory, _character.character_id, _character._game_hour()):
		firearm.add_ammo(rounds)


func _shoot() -> void:
	if firearm.magazine <= 0 and not firearm.is_reloading():
		reload()
		return
	var dirs := firearm.fire(_rng)
	if dirs.is_empty():
		return
	var origin := _camera.global_position
	for d in dirs:
		var dir := (_camera.global_basis * d).normalized()
		var hit := _ray(origin, origin + dir * weapon.range_m)
		if not hit.is_empty():
			_apply_hit(hit, dir, weapon.damage, weapon.impulse)
	_flash()
	_recoil()
	shot_fired.emit(origin, item_id)
	# TODO(milestone 3): far sentire lo sparo agli NPC (percezione). Il suono lo fa l'autoload Audio.
	_refresh_hud()


func _swing() -> void:
	_busy = weapon.fire_interval
	swung.emit(item_id)
	var rest := _view.transform
	var t := create_tween()
	t.tween_property(_view, "rotation", rest.basis.get_euler() + Vector3(-1.0, 0.6, 0.3), 0.12)
	t.tween_callback(_melee_hit)
	t.tween_property(_view, "transform", rest, weapon.fire_interval * 0.6)


func _melee_hit() -> void:
	var origin := _camera.global_position
	var dir := -_camera.global_basis.z
	var hit := _ray(origin, origin + dir * weapon.reach)
	if not hit.is_empty():
		_apply_hit(hit, dir, weapon.damage, weapon.impulse)


func _eat() -> void:
	_busy = 0.9
	var t := create_tween()
	t.tween_property(_view, "position", Vector3(0.0, -0.1, -0.2), 0.3)
	t.tween_property(_view, "scale", Vector3.ONE * 0.4, 0.4)
	t.tween_callback(_finish_eating)


func _finish_eating() -> void:
	item_used.emit(item_id)
	# TODO(milestone 3): il cibo riduce la fame del giocatore (quando il giocatore avrà dei bisogni).
	var item := _item
	if _character != null and _character.agent != null:
		# funghi velenosi e simili: l'effetto sta nei dati (data/natura/*.tres)
		FoodEffects.eat(_character.agent.condition, item_id, _character._game_hour())
	if _character != null and item != null:
		_character.equip(null)
		Inventory.consume(item, _character.inventory, _character.character_id, _character._game_hour())
	else:
		clear()


# --- colpi -------------------------------------------------------------------------------------
func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	if _character != null:
		query.exclude = [_character.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)


func _apply_hit(hit: Dictionary, dir: Vector3, damage: float, impulse: float) -> void:
	var target: Node = hit.collider
	if target.has_method("take_hit"):
		target.take_hit(damage, hit.position, dir, item_id)
	# TODO(milestone 3): danni e reazioni degli NPC colpiti (paura, ricordi, voci in paese).
	if target is RigidBody3D:
		var body := target as RigidBody3D
		body.apply_impulse(dir * impulse, hit.position - body.global_position)
	target_hit.emit(target, damage, item_id)
	_mark(hit)


## Segno dell'impatto: un quadratino scuro appoggiato alla superficie.
func _mark(hit: Dictionary) -> void:
	var mark := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.06, 0.05, 0.05)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	quad.material = mat
	mark.mesh = quad
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var parent: Node = hit.collider if hit.collider is Node3D else get_tree().current_scene
	parent.add_child(mark)
	var n: Vector3 = hit.normal
	var up := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	mark.global_transform = Transform3D(Basis.looking_at(-n, up), hit.position + n * 0.005)
	_marks.append(mark)
	while _marks.size() > MAX_MARKS:
		var old: Node3D = _marks.pop_front()
		if is_instance_valid(old):
			old.queue_free()


func _flash() -> void:
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.8, 0.45)
	light.light_energy = 4.0
	light.omni_range = 6.0
	light.position = _muzzle
	var spark := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.04
	mesh.height = 0.08
	mesh.radial_segments = 6
	mesh.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.85, 0.4)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	spark.mesh = mesh
	spark.position = _muzzle
	_view.add_child(light)
	_view.add_child(spark)
	get_tree().create_timer(0.05).timeout.connect(func() -> void:
		light.queue_free()
		spark.queue_free())


func _recoil() -> void:
	var rest: Transform3D = poses[&"arma_da_fuoco"]
	var kick := deg_to_rad(weapon.recoil_deg)
	var t := create_tween()
	t.tween_property(_view, "transform", Transform3D(Basis.from_euler(Vector3(kick * 2.0, 0, 0)), rest.origin + Vector3(0, 0.02, 0.06)), 0.04)
	t.tween_property(_view, "transform", rest, 0.18)
	# la vista si alza un po' a ogni colpo: tocca a chi gioca riportarla giù
	var head := _camera.get_parent() as Node3D
	if head != null:
		head.rotation.x = clampf(head.rotation.x + kick * 0.5, deg_to_rad(-85.0), deg_to_rad(85.0))


func _find_muzzle(model: Node3D) -> Vector3:
	# la bocca della canna è il punto più avanti (−Z) del modello
	var front := 0.0
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var aabb := (mi as MeshInstance3D).get_aabb()
		front = minf(front, aabb.position.z)
	return Vector3(0.0, 0.02, front - 0.03)


# --- interfaccia ------------------------------------------------------------------------------
func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HudMani"
	add_child(layer)
	_label = Label.new()
	_label.anchor_left = 1.0
	_label.anchor_right = 1.0
	_label.anchor_top = 1.0
	_label.anchor_bottom = 1.0
	_label.offset_left = -420.0
	_label.offset_top = -60.0
	_label.offset_right = -16.0
	_label.offset_bottom = -12.0
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	# Cresce verso sinistra e verso l'alto: un testo lungo non esce dallo schermo.
	_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_label.add_theme_font_size_override("font_size", 13)
	_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.85))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 4)
	layer.add_child(_label)


func _refresh_hud() -> void:
	if _label == null:
		return
	var others := ""
	if _character != null and _character.inventory != null:
		others = "   (%d nell'inventario · Q/rotellina: cambia)" % _character.inventory.items.size()
	if _scene == null:
		_label.text = "Mani vuote%s\nE: raccogli" % others
		return
	var hint := "clic: usa  ·  G: posa"
	if firearm != null:
		var boxes := _character.inventory.count(weapon.ammo_id) if _character != null else 0
		_label.text = "%s   %s   scatole: %d%s\nclic: spara  ·  R: ricarica  ·  G: posa" % [display_name, firearm.ammo_text(), boxes, others]
		return
	if category == &"cibo":
		hint = "clic: mangia  ·  G: posa"
	elif weapon == null:
		hint = "G: posa"
	_label.text = "%s%s\n%s" % [display_name, others, hint]


static func _ensure_action(action: StringName, event: InputEvent) -> void:
	# Azioni aggiunte a runtime se project.godot non le definisce già.
	# TODO(milestone 3): spostarle in project.godot.
	if InputMap.has_action(action):
		return
	InputMap.add_action(action)
	InputMap.action_add_event(action, event)


static func _key(code: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	return e


static func _mouse(button: MouseButton) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = button
	return e

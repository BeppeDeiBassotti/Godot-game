class_name Animal
extends CharacterBody3D
## Il corpo di un animale: cammina, scappa, segue il padrone, dorme, muore e
## lascia il bottino. Decide AnimalBrain (sim/nature/animal_brain.gd); il tipo
## (velocità, paura, bottino) è un AnimalDefinition in data/animali/*.tres.
## Reagisce alle armi come il bersaglio: take_hit(damage, point, dir, item_id).

signal died(animal: Animal)

@export var definition: AnimalDefinition
## Se ha un nome e un padrone (es. &"ginevra"): si registra in WorldState.animals e,
## quando lì risulta che manca, non si vede finché non torna. Vuoto = animale qualunque.
@export var animal_id: StringName
## Di chi è, per il registro (se vuoto vale `definition.owner_id`, che in più lo fa
## camminare dietro al padrone).
@export var keeper_id: StringName
## Il luogo dove sta di casa, per il registro (es. &"stalla").
@export var home_place: StringName
## Ogni quanto (secondi reali) il cervello ripensa.
@export var think_interval := 0.4

var brain: AnimalBrain
var _rng := RandomNumberGenerator.new()
var _think_left := 0.0
var _model: Node3D
## Le animazioni dello scheletro (vedi AnimalAnim); null se il modello non ne ha.
var _anim: AnimalAnim
## Il corpo che cade, quando è morto (null = vivo).
var ragdoll: AnimalRagdoll
var _step := 0.0
var _owner_node: Node3D
## Dove il padrone era l'ultima volta fuori da una casa privata (lì lo aspetta).
var _last_outside := Vector3.INF
var _last_attacker: Node3D
var _dig_left := 0.0
## Chi lo sta cavalcando adesso (null = nessuno): vedi la sezione "cavalcare".
var rider: Character
var _hours_since_dig := 0.0
var _label: Label3D
var _sound_left := 0.0
var _text_left := 0.0
## Quanto resta la scritta della carezza sopra la testa (s).
const TEXT_SECONDS := 3.0
@onready var _layer := collision_layer
@onready var _mask := collision_mask
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	add_to_group(&"animal")
	if definition == null:
		push_warning("%s: Animal senza AnimalDefinition" % name)
		set_physics_process(false)
		return
	_rng.seed = hash(name) ^ hash(definition.id)
	brain = AnimalBrain.create(definition, global_position)
	# una bestia con un padrone (Otto, la Contessa) è una bestia con un nome anche se la
	# scena non lo dice: senza registro la sua morte non si salvava e tornava viva
	if animal_id == &"" and definition.owner_id != &"":
		animal_id = definition.id
	if animal_id != &"":
		WorldState.animals.register(animal_id, keeper_id if keeper_id != &"" else definition.owner_id, home_place)
		if WorldState.animals.is_dead(animal_id):
			# morto in una partita salvata: non torna
			queue_free()
			return
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = definition.body_size
	shape.shape = box
	shape.position.y = definition.body_size.y / 2.0
	add_child(shape)
	var scene := load(definition.model_path) as PackedScene
	if scene != null:
		_model = scene.instantiate()
		add_child(_model)
		_anim = AnimalAnim.from_model(_model, definition.walk_speed)
	_label = FloatingLabel.make()
	_label.position.y = definition.body_size.y + 0.4
	_label.visible = false
	add_child(_label)
	var clock := NatureWorld.clock()
	if clock != null and definition.truffle_finder:
		clock.hour_changed.connect(_on_hour_changed)
	_snap_to_ground()


## Nella scena basta mettere x e z: all'avvio si appoggia sul terreno.
func _snap_to_ground() -> void:
	set_physics_process(false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var from := Vector3(global_position.x, 2000.0, global_position.z)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 4000.0)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		global_position = hit.position + Vector3.UP * 0.1
	brain.home = global_position
	brain.target = global_position
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if animal_id != &"" and _away():
		return
	if rider != null:
		_ride(delta)
		return
	if not is_on_floor():
		velocity.y -= gravity * delta
	if brain.mode == AnimalBrain.Mode.DEAD:
		# il corpo sta dove è finito il fantoccio, così chi lo cerca lo trova lì
		if ragdoll != null:
			var at := ragdoll.torso_position()
			global_position = Vector3(at.x, global_position.y, at.z)
			return
		velocity.x = move_toward(velocity.x, 0.0, 10.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 10.0 * delta)
		move_and_slide()
		return
	FloatingLabel.fit(_label)
	if _text_left > 0.0:
		_text_left -= delta
		if _text_left <= 0.0 and _dig_left <= 0.0:
			_label.visible = false
	_think_left -= delta
	if _think_left <= 0.0:
		_think_left = think_interval
		_think()
	var dir := Vector3.ZERO
	var spd := brain.speed()
	if _dig_left > 0.0:
		_dig_left -= delta
		spd = 0.0
		if _dig_left <= 0.0:
			_label.visible = false
	if spd > 0.0:
		dir = brain.target - global_position
		dir.y = 0.0
		if dir.length() < 0.4:
			dir = Vector3.ZERO
		else:
			dir = dir.normalized()
	velocity.x = move_toward(velocity.x, dir.x * spd, 12.0 * delta)
	velocity.z = move_toward(velocity.z, dir.z * spd, 12.0 * delta)
	move_and_slide()
	if dir != Vector3.ZERO:
		var yaw := atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, yaw, 1.0 - exp(-8.0 * delta))
		# contro un muro: cambia idea
		if get_real_velocity().length() < spd * 0.2 and is_on_wall():
			brain.target = global_position - dir * 4.0 + Vector3(_rng.randf_range(-3, 3), 0, _rng.randf_range(-3, 3))
	if brain.mode == AnimalBrain.Mode.CHARGE and _last_attacker != null \
			and global_position.distance_to(_last_attacker.global_position) < definition.body_size.z:
		_hit_attacker()
	_animate(delta)


func _think() -> void:
	var threat: Variant = null
	var best := INF
	brain.threat_crouching = false
	for c in get_tree().get_nodes_in_group(&"character"):
		var n := c as Node3D
		if n == null or n == _owner_node:
			continue
		var d := global_position.distance_to(n.global_position)
		if d < best:
			best = d
			threat = n.global_position
			brain.threat_crouching = n is Character and (n as Character).is_crouching
	if definition.owner_id != &"" and not is_instance_valid(_owner_node):
		_owner_node = _find_owner()
	var owner_pos: Variant = null
	if is_instance_valid(_owner_node):
		owner_pos = _owner_node.global_position
		if definition.follows_owner:
			_watch_owner()
	if brain.mode == AnimalBrain.Mode.CHARGE and _last_attacker != null:
		threat = _last_attacker.global_position
	var before := brain.mode
	brain.think(global_position, threat, owner_pos, NatureWorld.hour(), NatureWorld.now(),
		think_interval, _rng)
	# un verso ogni tanto, e subito quando si spaventa
	_sound_left -= think_interval
	var scared := brain.mode == AnimalBrain.Mode.FLEE and before != AnimalBrain.Mode.FLEE
	if brain.mode != AnimalBrain.Mode.SLEEP and (_sound_left <= 0.0 or scared):
		_sound_left = _rng.randf_range(20.0, 60.0)
		_play_sound()


## Per chi segue sempre il padrone: dorme? È dentro una casa privata? Allora la
## bestia lo aspetta dove l'ha visto l'ultima volta fuori (la soglia).
func _watch_owner() -> void:
	var mind: Variant = _owner_node.get(&"mind")
	brain.owner_asleep = mind != null and (mind as NpcMind).is_asleep()
	var house: StringName = _owner_node.get(&"current_house") if _owner_node.get(&"current_house") != null else &""
	if house == &"":
		_last_outside = _owner_node.global_position
		brain.owner_wait = null
	elif _last_outside != Vector3.INF:
		brain.owner_wait = _last_outside


func _play_sound(id: StringName = &"") -> void:
	var audio := get_node_or_null(^"/root/Audio")
	var sound := id if id != &"" else definition.sound
	if audio != null and sound != &"":
		audio.play_at(sound, global_position + Vector3.UP * definition.body_size.y * 0.7, 0.0, audio.DEFAULT_MAX_DISTANCE, 0.08, audio.BUS_ANIMALS)


# --- carezze ------------------------------------------------------------------------------
## Suggerimento sotto il mirino: solo le bestie che si lasciano toccare.
func interaction_hint() -> String:
	if brain == null or rider != null:
		return ""
	var act := _ride_action(_character_with_id(AgentState.PLAYER_ID))
	if act == RideRules.NEEDS_SADDLE:
		# senza la sella si può solo accarezzarlo: lo dice il suggerimento
		return "E: accarezza %s · serve una sella per montarlo" % definition.pet_name
	var pet := "E: accarezza %s" % definition.pet_name if brain.can_be_petted() else ""
	return RideRules.hint(act, pet, definition.pet_name)


## Il giocatore (o chiunque) preme E guardandolo: lo accarezza. Se si lascia fare si
## gira verso di lui, fa il verso e la sua reazione ("fa le fusa"); se no si scansa.
func interact(by: Node) -> void:
	if brain == null or rider != null:
		return
	var act := _ride_action(by)
	if act == RideRules.MOUNT or act == RideRules.SADDLE_AND_MOUNT:
		_mount(by as Character, act == RideRules.SADDLE_AND_MOUNT)
		return
	var result := brain.pet(NatureWorld.now(), _rng)
	if result == AnimalBrain.PetResult.NO:
		return
	var who := by as Node3D
	if result == AnimalBrain.PetResult.SHIES:
		_show_text("%s si scansa" % _capitalized(definition.pet_name))
		if who != null:
			var away := global_position - who.global_position
			away.y = 0.0
			brain.target = global_position + away.normalized() * 2.5
			brain.mode = AnimalBrain.Mode.WANDER
		return
	brain.target = global_position
	velocity = Vector3(0.0, velocity.y, 0.0)
	if who != null:
		var to := who.global_position - global_position
		rotation.y = atan2(-to.x, -to.z)
	_show_text("%s %s" % [_capitalized(definition.pet_name), definition.pet_reaction])
	_play_sound(definition.pet_sound)
	_sound_left = maxf(_sound_left, 10.0)
	if _model != null:
		var t := create_tween()
		t.tween_property(_model, "scale", Vector3(1.06, 0.94, 1.06), 0.15)
		t.tween_property(_model, "scale", Vector3.ONE, 0.25)


static func _capitalized(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## Una scritta sopra la testa per qualche secondo (come quando il maiale raspa).
func _show_text(text: String) -> void:
	_label.text = text
	_label.visible = true
	_text_left = TEXT_SECONDS


func _find_owner() -> Node3D:
	for c in get_tree().get_nodes_in_group(&"character"):
		if c.get("character_id") == definition.owner_id:
			return c
	return null


## Il passo dello scheletro; accucciato quando dorme (chi non ha un suo passo) e muso a
## terra quando raspa. Senza scheletro, solo dondolio.
func _animate(delta: float) -> void:
	if _model == null:
		return
	var v := Vector2(velocity.x, velocity.z).length()
	if _anim != null:
		_anim.update(v, definition.walk_speed, brain.mode == AnimalBrain.Mode.SLEEP)
		if _anim.native_walk:
			return
	_step += delta * v * 6.0
	var bob := 0.0 if _anim != null else absf(sin(_step)) * minf(v, 3.0) * 0.02
	if brain.mode == AnimalBrain.Mode.SLEEP:
		bob = -definition.body_size.y * 0.2  # accucciato
	if _dig_left > 0.0:
		_model.rotation.x = deg_to_rad(-15.0) + sin(_step + _dig_left * 20.0) * 0.08
	else:
		var pitch := 0.0 if _anim != null else sin(_step * 2.0) * minf(v, 3.0) * 0.03
		_model.rotation.x = lerpf(_model.rotation.x, pitch, 0.3)
	_model.position.y = lerpf(_model.position.y, bob, 0.3)


## Le armi chiamano questo (vedi actors/player/hands.gd, _apply_hit, e le esplosioni).
## `damage` è il danno base dell'arma: le bestie non hanno zone, la salute sta nel
## loro AnimalDefinition (`health`). Ferire o uccidere una bestia con un padrone è un
## fatto per il paese (WorldState.report_animal_hit → AnimalHarm).
func take_hit(damage: float, point: Vector3, dir: Vector3, _item_id: StringName, attacker_id: StringName = &"") -> void:
	if brain == null or brain.mode == AnimalBrain.Mode.DEAD:
		return
	var attacker := _character_with_id(attacker_id)
	if attacker != null:
		_last_attacker = attacker
	velocity += dir * 2.0
	var killed := brain.hurt(damage, NatureWorld.now())
	WorldState.report_animal_hit(attacker_id, animal_id, owner_id(), killed, global_position, definition.pet_name if definition.pet_name != "" else definition.display_name)
	if killed:
		_die(point, dir)


## Di chi è la bestia (&"" se è selvatica).
func owner_id() -> StringName:
	if animal_id != &"" and WorldState.animals.has(animal_id):
		return WorldState.animals.owner_of(animal_id)
	if keeper_id != &"":
		return keeper_id
	return definition.owner_id if definition != null else &""


func _character_with_id(id: StringName) -> Node3D:
	if id == &"":
		return null
	for c in get_tree().get_nodes_in_group(&"character"):
		if c.get("character_id") == id:
			return c as Node3D
	return null


func _hit_attacker() -> void:
	if _last_attacker.has_method("take_hit"):
		_last_attacker.take_hit(definition.charge_damage, global_position, -global_basis.z, definition.id)
	# La carica toglie salute come un colpo (Character.take_hit) e in più spinge via.
	if _last_attacker is CharacterBody3D:
		(_last_attacker as CharacterBody3D).velocity += (-global_basis.z + Vector3.UP * 0.5) * 6.0
	brain.angry_until = -1.0
	brain.mode = AnimalBrain.Mode.FLEE
	brain.target = global_position + global_basis.z * 15.0


## Cade come un fantoccio, spinto dalla parte del colpo (`point`, `dir`).
func _fall(point: Vector3, dir: Vector3) -> void:
	if _model == null:
		return
	_model.position = Vector3.ZERO
	_model.rotation = Vector3.ZERO
	var doll := AnimalRagdoll.new()
	doll.name = &"Fantoccio"
	add_child(doll)
	var push := dir.normalized()
	if doll.build(_model, velocity * 0.5 + push * 0.8, point, push * 2.0 + Vector3.UP * 0.5):
		ragdoll = doll
		velocity = Vector3.ZERO
	else:
		doll.queue_free()


func _die(point: Vector3, dir: Vector3) -> void:
	dismount()
	died.emit(self)
	collision_layer = 0
	_label.visible = false
	_fall(point, dir)
	for item_id: Variant in definition.loot:
		var def := ItemDefinition.find(StringName(item_id))
		if def == null:
			continue
		var scene := load(def.scene_path) as PackedScene
		for i in int(definition.loot[item_id]):
			var p := scene.instantiate() as Node3D
			# la roba di una bestia con un padrone è del padrone (il collare di Otto)
			if p is Pickup and animal_id != &"" and owner_id() != &"":
				(p as Pickup).owner_id = owner_id()
			get_parent().add_child(p)
			p.global_position = global_position + Vector3(_rng.randf_range(-0.4, 0.4), 0.4 + i * 0.1, _rng.randf_range(-0.4, 0.4))
	# una bestia qualunque sparisce dopo un po'; una con un nome e un padrone resta lì
	# dov'è caduta, perché il padrone la trovi (fino al prossimo caricamento)
	if animal_id == &"":
		get_tree().create_timer(90.0).timeout.connect(queue_free)


# --- cavalcare ------------------------------------------------------------------------------
## La sella è già sul cavallo (sta nel registro, quindi si salva con la partita).
func is_saddled() -> bool:
	return animal_id != &"" and WorldState.animals.is_saddled(animal_id)


func _ride_action(by: Node) -> StringName:
	var who := by as Character
	var has := who != null and who.inventory != null and who.inventory.count(RideRules.SADDLE_ID) > 0
	return RideRules.action(definition.rideable and animal_id != &"" and brain.mode != AnimalBrain.Mode.DEAD, is_saddled(), has)


## Il giocatore sale (mettendo prima la sella, se ce l'ha con sé). Una bestia che sta
## scappando o che è arrabbiata non si lascia montare.
func _mount(who: Character, with_saddle: bool) -> void:
	if who == null or not who.has_method(&"mount"):
		return
	if brain.mode == AnimalBrain.Mode.FLEE or brain.mode == AnimalBrain.Mode.CHARGE:
		_show_text("%s non si lascia avvicinare" % _capitalized(definition.pet_name))
		return
	if with_saddle:
		var saddle := who.inventory.find(RideRules.SADDLE_ID)
		if saddle == null or not Inventory.consume(saddle, who.inventory, who.character_id, GameClock.time.total_hours):
			return
		WorldState.animals.set_saddled(animal_id, true)
		_show_text("Metti la sella a %s" % definition.pet_name)
		_play_sound(definition.pet_sound)
	rider = who
	brain.target = global_position
	brain.mode = AnimalBrain.Mode.IDLE
	add_collision_exception_with(who)
	who.mount(self)


## Smonta chi è in sella (a mano o perché il cavallo muore). Il cavallo resta dov'è.
func dismount() -> void:
	if rider == null:
		return
	var who := rider
	rider = null
	remove_collision_exception_with(who)
	brain.home = global_position
	brain.target = global_position
	# scesa la sella, il cavallo si fida: per un po' non scappa da chi l'ha montato
	brain.calm_until = NatureWorld.now() + 1.0
	brain.mode = AnimalBrain.Mode.IDLE
	if is_instance_valid(who) and who.has_method(&"dismount"):
		who.dismount(global_position + global_basis.x * -RideRules.DISMOUNT_SIDE + Vector3.UP * 0.3)


## Ogni passo con qualcuno in sella: i tasti dicono dove andare, il cavallo cammina o galoppa.
func _ride(delta: float) -> void:
	if not is_instance_valid(rider) or rider.is_dead():
		dismount()
		return
	var dir := Vector3.ZERO
	var backwards := false
	var gallop := false
	if not rider.controls_locked():
		dir = rider.ride_input()
		backwards = rider.ride_backwards()
		gallop = rider.wants_sprint
	var want := RideRules.target_velocity(dir, backwards, gallop)
	if not is_on_floor():
		velocity.y -= gravity * delta
	velocity.x = move_toward(velocity.x, want.x, RideRules.ACCEL * delta)
	velocity.z = move_toward(velocity.z, want.z, RideRules.ACCEL * delta)
	move_and_slide()
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if flat.length() > 0.3:
		# il muso va dove si cammina; indietro invece guarda ancora avanti
		var heading := -flat if backwards else flat
		rotation.y = lerp_angle(rotation.y, atan2(-heading.x, -heading.z), 1.0 - exp(-6.0 * delta))
	if _anim != null:
		_anim.update_ridden(flat.length())


## Dove sta in sella il giocatore: sopra il cavallo, un po' indietro.
func seat_position() -> Vector3:
	return global_position + Vector3.UP * RideRules.SEAT_HEIGHT + global_basis.z * RideRules.SEAT_BACK


# --- tartufi -------------------------------------------------------------------------------
func _on_hour_changed(_day: int, _hour: int) -> void:
	_hours_since_dig += 1.0
	if brain.mode == AnimalBrain.Mode.DEAD or brain.mode == AnimalBrain.Mode.SLEEP or _hours_since_dig < 3.0:
		return
	var truffles: Array = NatureSpecies.all().filter(func(sp: NatureSpecies) -> bool:
		return sp.found_by == &"maiale_tartufo")
	if truffles.is_empty():
		return
	var h := NatureWorld.habitat_at(global_position)
	var c := ForageLogic.candidates(truffles, h, NatureWorld.month(), true)
	if c.is_empty() or _rng.randf() > 0.5:
		return
	var s: NatureSpecies = c.keys()[0]
	_hours_since_dig = 0.0
	_dig_left = 4.0
	_label.text = "Il maiale raspa la terra..."
	_label.visible = true
	get_tree().create_timer(4.0).timeout.connect(func() -> void:
		var def := ItemDefinition.find(s.item_id)
		if def == null or not is_inside_tree():
			return
		var p := (load(def.scene_path) as PackedScene).instantiate() as Node3D
		get_parent().add_child(p)
		p.global_position = global_position - global_basis.z * (definition.body_size.z * 0.7) + Vector3.UP * 0.2)


## Vero mentre per il registro l'animale manca: il corpo sparisce (niente urti, niente
## pensieri) e al ritorno ricompare dove sta di casa.
func _away() -> bool:
	var missing := WorldState.animals.is_missing(animal_id, GameClock.time.total_hours)
	if missing == visible:
		visible = not missing
		collision_layer = 0 if missing else _layer
		collision_mask = 0 if missing else _mask
		if not missing:
			global_position = brain.home
			brain.target = brain.home
			velocity = Vector3.ZERO
	return missing

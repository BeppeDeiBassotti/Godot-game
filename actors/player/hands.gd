class_name PlayerHands
extends Node3D
## Le mani del giocatore in prima persona: mostrano davanti alla camera l'oggetto
## equipaggiato (Character.equipped) e lo usano.
##   E                  raccoglie (Character.pick_up); se le mani sono vuote, lo impugna
##   1–6                prende in mano l'oggetto di quel posto della barra rapida (di nuovo: mani vuote);
##                      un posto vuoto si sceglie lo stesso (mani vuote)
##   rotellina / Q      passa al posto successivo della barra rapida, vuoti compresi
##   clic sinistro      usa: spara (tenendo premuto, a raffica con l'AK-47), colpisce
##                      (con un'arma bianca, tenendo premuto si carica un colpo più forte),
##                      lancia la granata o mangia; a mani vuote tira un pugno
##   clic destro        mira (con il fucile da cecchino, nel cannocchiale)
##   R                  ricarica, prendendo una scatola di munizioni dall'inventario se serve
##   G                  posa l'oggetto (lo fa Character.drop)
## Sparare, mirare, lanciare e il "come si sente" (rinculo, oscillazione, tremolio)
## stanno nell'aiutante HandsWeapons (hands_weapons.gd).
## Le armi leggono i numeri da data/armi/<item_id>.tres (WeaponData); lo stato di
## caricatore e scorta è un FirearmState (sim/items/) legato al singolo oggetto (uid),
## così un'arma posata e ripresa ha ancora gli stessi colpi.

# I segnali delle armi li emette l'aiutante HandsWeapons.
@warning_ignore("unused_signal")
signal shot_fired(origin: Vector3, item_id: StringName)
signal item_used(item_id: StringName)
## Un colpo con un'arma bianca parte (anche a vuoto): serve all'audio.
@warning_ignore("unused_signal")
signal swung(item_id: StringName)
@warning_ignore("unused_signal")
signal target_hit(target: Node, damage: float, item_id: StringName)
## Grilletto premuto con il caricatore vuoto (il clic a vuoto).
@warning_ignore("unused_signal")
signal dry_fired(item_id: StringName)
## Comincia una ricarica.
@warning_ignore("unused_signal")
signal reloading(item_id: StringName)
## Il caricatore pieno si incastra a metà ricarica (il "ciak").
@warning_ignore("unused_signal")
signal magazine_in(item_id: StringName)
## Una granata lanciata.
@warning_ignore("unused_signal")
signal thrown(item_id: StringName)
## Cambia qualcosa che l'HUD mostra (oggetto in mano, colpi, ricarica): lo ascolta ui/hud.gd.
signal hud_changed

## Pose davanti alla camera (−Z è avanti) per categoria di oggetto.
var poses := {
	&"cibo": Transform3D(Basis.from_euler(Vector3(0.2, 0.4, 0.0)), Vector3(0.22, -0.2, -0.45)),
	&"munizioni": Transform3D(Basis.from_euler(Vector3(0.2, 0.4, 0.0)), Vector3(0.22, -0.22, -0.45)),
	# lame e attrezzi (manico lungo +Y, filo verso +X): quasi dritti, il manico in basso a destra
	# con la mano che si vede; gli angoli sono in BLADE_ANGLES
	&"attrezzo": Transform3D(_blade(BLADE_ANGLES[&"attrezzo"]), Vector3(0.3, -0.3, -0.46)),
	&"arma_bianca": Transform3D(_blade(BLADE_ANGLES[&"arma_bianca"]), Vector3(0.3, -0.3, -0.46)),
	&"arma_da_fuoco": Transform3D(Basis(), Vector3(0.16, -0.17, -0.38)),
	&"esplosivo": Transform3D(Basis.from_euler(Vector3(0.1, 0.3, 0.0)), Vector3(0.2, -0.2, -0.42)),
}
## Come si tiene una lama o un attrezzo, in gradi: x = inclinazione verso sinistra sullo
## schermo (0 = dritta in su), y = quanto la punta va avanti, lontano dagli occhi, z = la lama
## girata su sé stessa in senso orario (guardandola dalla punta verso il manico). Le righe con il
## nome di un oggetto valgono solo per lui; le altre per la categoria. Si ritoccano qui a occhio.
const BLADE_ANGLES := {
	&"arma_bianca": Vector3(0.0, 14.0, 250.0),
	&"attrezzo": Vector3(0.0, 14.0, 250.0),
	# la testa larga di traverso, che si veda tutta
	&"pala": Vector3(0.0, 14.0, 340.0),
	&"forcone": Vector3(0.0, 14.0, 340.0),
	&"rastrello": Vector3(0.0, 14.0, 340.0),
}
## Spostamento della posa per oggetto (rispetto a quella della categoria), per chi ha il
## manico lungo sotto lo schermo (si vedrebbe solo la lama) o la testa fuori dallo schermo.
const ITEM_OFFSETS := {
	&"katana": Vector3(-0.04, 0.02, 0.0),
	&"spada": Vector3(-0.04, 0.02, 0.0),
	# manici lunghi: più in basso e più avanti, se no la testa esce dallo schermo
	&"pala": Vector3(-0.02, -0.16, -0.12),
	&"forcone": Vector3(-0.02, -0.2, -0.15),
	&"rastrello": Vector3(-0.02, -0.2, -0.15),
	&"piccone": Vector3(-0.02, -0.08, -0.06),
}
## La rotazione di una lama dagli angoli di BLADE_ANGLES (vedi sopra).
static func _blade(deg: Vector3) -> Basis:
	var lean := Basis(Vector3.BACK, deg_to_rad(deg.x))
	var pitch := Basis(Vector3.RIGHT, deg_to_rad(-deg.y))
	var twist := Basis(Vector3.UP, deg_to_rad(-deg.z))
	return lean * pitch * twist


## Fin dove (+Z, verso chi guarda) può arrivare il calcio di un'arma lunga in mano.
const LONG_GUN_BACK := 0.12
## Posa dell'oggetto nella mano secondaria (a sinistra).
var off_hand_pose := Transform3D(Basis.from_euler(Vector3(0.2, -0.4, 0.0)), Vector3(-0.24, -0.22, -0.45))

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
## Stato di un'arma impugnata senza oggetto (solo nelle anteprime e nei test).
var _loose_firearm: FirearmState
var _item: ItemInstance
var _camera: Camera3D
var _effects := HandsEffects.new()
var _off_view: Node3D
## Le luci in mano: torcia elettrica, lanterna, fiaccola e candela (hands_light.gd).
var _light := HandsLight.new()
var _weapons: HandsWeapons
## Si usa la mano sinistra (vedi _check_side).
var _left_handed := false


func _ready() -> void:
	_rng.randomize()
	_weapons = HandsWeapons.new(self)
	_camera = get_parent() as Camera3D
	var n := get_parent()
	while n != null and not (n is Character):
		n = n.get_parent()
	_character = n as Character
	if _character != null:
		_character.equipped_changed.connect(_on_equipped_changed)
		_character.equipment_changed.connect(_on_equipment_changed)
		_character.picked_up.connect(_on_picked_up)
		_character.blocked.connect(_weapons.on_blocked)
	_ensure_action(&"attack", _mouse(MOUSE_BUTTON_LEFT))
	_ensure_action(&"aim", _mouse(MOUSE_BUTTON_RIGHT))
	_ensure_action(&"reload", _key(KEY_R))
	_ensure_action(&"next_item", _key(KEY_Q))
	_ensure_action(&"light", _key(KEY_L))
	for i in Hotbar.SIZE:
		_ensure_action(StringName("hotbar_%d" % (i + 1)), _key(KEY_1 + i))
	add_to_group(&"mani")


func _process(delta: float) -> void:
	_busy = maxf(0.0, _busy - delta)
	_check_side()
	# l'inventario nasce nel _ready di Character, che arriva dopo quello dei figli
	if _character != null and _character.inventory != null and not _character.inventory.changed.is_connected(_refresh_hud):
		_character.inventory.changed.connect(_refresh_hud)
		_refresh_hud()
	if firearm != null:
		var was_reloading := firearm.is_reloading()
		firearm.tick(delta)
		if was_reloading != firearm.is_reloading() or was_reloading:
			_refresh_hud()
	_light.tick(self, _character, {AgentState.SLOT_MAIN: _view, AgentState.SLOT_OFF: _off_view}, delta)
	_weapons.tick(delta)


func _unhandled_input(event: InputEvent) -> void:
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		_weapons.on_mouse_motion((event as InputEventMouseMotion).relative)
		return
	if _character != null and _character.is_grabbing():
		# con un oggetto afferrato le mani sono occupate: il clic lo lancia
		if event.is_action_pressed(&"attack"):
			_character.throw_grabbed()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"attack"):
		use()
	elif event.is_action_pressed(&"reload"):
		reload()
	elif event.is_action_pressed(&"next_item"):
		cycle(1)
	elif event.is_action_pressed(&"light"):
		_toggle_light()
	elif event is InputEventKey:
		for i in Hotbar.SIZE:
			if event.is_action_pressed(StringName("hotbar_%d" % (i + 1))):
				select_hotbar(i)
	elif event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cycle(1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			cycle(-1)


## L: accende o spegne la candela che guarda, o la luce in mano (torcia elettrica, fiaccola,
## candela, lanterna).
func _toggle_light() -> void:
	var target: Node = _character.call(&"looked_at") if _character != null and _character.has_method(&"looked_at") else null
	var text := _light.toggle(_character, target)
	if text == "" or _character == null:
		return
	for c in _character.get_children():
		if c is GameHud:
			(c as GameHud).toast(text, true)
			return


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
	var model := HandsEffects.model_of(sample)
	sample.queue_free()
	if model == null:
		return
	var pose: Transform3D = poses.get(category, poses[&"cibo"])
	if BLADE_ANGLES.has(item_id):
		pose.basis = _blade(BLADE_ANGLES[item_id])
	pose.origin += ITEM_OFFSETS.get(item_id, Vector3.ZERO)
	if _left_handed:
		pose.origin.x = -pose.origin.x  # il braccio destro è fuori uso (Survival)
	if category == &"arma_da_fuoco":
		# le armi lunghe (fucili, lanciamissili) un po' più avanti: il calcio resta appena
		# fuori dalla vista invece di riempire mezzo schermo
		pose.origin.z -= maxf(0.0, HandsEffects.find_back(model) - LONG_GUN_BACK)
	var grip := HandsEffects.grip_of(model, category)
	if item_id == &"lanterna":
		# la lanterna si tiene alta, da sopra, per il manico
		pose = HandsLight.LANTERN_POSE
		grip = HandsLight.handle_grip(model)
	_view = HandsEffects.make_view("Impugnato", pose, model)
	_view.set_meta(&"posa", _view.transform)
	_view.add_child(HandsEffects.make_arm(pose.basis, grip))
	_weapons.rig.add_child(_view)
	weapon = WeaponData.for_item(item_id)
	firearm = null
	if weapon != null and weapon.is_firearm():
		# i colpi stanno nell'oggetto (ItemInstance.firearm): lo seguono se passa di mano e si salvano
		if item != null:
			firearm = item.firearm_for(weapon)
		else:
			if _loose_firearm == null or _loose_firearm.data != weapon:
				_loose_firearm = FirearmState.create(weapon)
			firearm = _loose_firearm
		_muzzle = HandsEffects.find_muzzle(model)
	_refresh_hud()


## Col braccio destro fuori uso (Survival, Wounds.arm_out) si usa la mano sinistra: le
## cose in mano passano dall'altra parte dello schermo.
func _check_side() -> void:
	var left := _character != null and _character.agent != null and _character.agent.condition.wounds.arm_out(Wounds.ARM_R)
	if left == _left_handed or _busy > 0.0:
		return
	_left_handed = left
	_on_equipped_changed(_character.equipped)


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


## Passa al posto successivo (step = 1) o precedente (−1) della barra rapida, anche
## ai posti vuoti: un posto vuoto vuol dire mani vuote.
func cycle(step: int) -> void:
	if _character == null or _busy > 0.0 or _character.agent == null:
		return
	select_hotbar(_character.agent.hotbar.step_from(step), false)


## Tasto 1–6: in mano l'oggetto di quel posto della barra; un posto vuoto si sceglie
## lo stesso (mani vuote). Di nuovo sullo stesso oggetto: lo si mette via.
func select_hotbar(index: int, toggle := true) -> void:
	if _character == null or _busy > 0.0 or _character.agent == null:
		return
	var bar := _character.agent.hotbar
	var held := _character.equipped if toggle else null
	var it := bar.choose(index, held)
	if it != _character.equipped and not _character.equip(it):
		_character.equip(null)
		_toast(_character.agent.why_not_hold(it, AgentState.SLOT_MAIN))
	_refresh_hud()


## Colpi di un'arma da fuoco ("7 / 16"), o "" se non è un'arma o non è mai stata impugnata.
func ammo_text(item: ItemInstance) -> String:
	if item == null or item.firearm == null:
		return ""
	return item.firearm.ammo_text().replace(" ", "")


## Quante scatole di munizioni ha nell'inventario per l'arma in mano.
func ammo_boxes() -> int:
	if weapon == null or weapon.ammo_id == &"" or _character == null or _character.inventory == null:
		return 0
	return _character.inventory.count(weapon.ammo_id)


func _on_equipped_changed(item: ItemInstance) -> void:
	if _character != null and _character.agent != null:
		_character.agent.hotbar.note_held(item)
	var path := _scene_path(item)
	if path == "":
		clear()
		return
	hold(load(path), item)


## La mano secondaria mostra l'oggetto a sinistra: si tiene e basta (le armi lì non
## sparano e non feriscono), salvo le luci (torcia, fiaccola, candela). F scambia le mani.
## TODO(0.11): altri usi della mano secondaria (scudo, lanterna da appendere...).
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
	var model := HandsEffects.model_of(sample)
	sample.free()
	if model == null:
		return
	# la posa della mano destra, specchiata a sinistra
	var pose := off_hand_pose
	var grip := HandsEffects.grip_of(model, _category_of(item.definition))
	if item.item_id == &"lanterna":
		# come a destra ma specchiata: alta, tenuta da sopra per il manico
		pose = Transform3D(Basis.from_euler(Vector3(0.05, -0.3, 0.0)), Vector3(-0.24, HandsLight.LANTERN_POSE.origin.y, HandsLight.LANTERN_POSE.origin.z))
		grip = HandsLight.handle_grip(model)
	_off_view = HandsEffects.make_view("ManoSecondaria", pose, model)
	_off_view.add_child(HandsEffects.make_arm(pose.basis, grip))
	add_child(_off_view)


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
	for tag: StringName in [&"esplosivo", &"arma_da_fuoco", &"arma_bianca", &"attrezzo", &"munizioni", &"cibo", &"sostanza", &"medicina"]:
		if def.has_tag(tag):
			return tag
	return &"attrezzo"


# --- usare ---------------------------------------------------------------------------------
func use() -> void:
	if _busy > 0.0 or _weapons.melee.is_charging() or (_character != null and (_character.is_blocking() or _character.is_staggered())):
		return
	if _scene == null:
		_punch()
		return
	if firearm != null:
		_weapons.trigger()
	elif weapon != null and weapon.is_thrown():
		_weapons.throw()
	elif weapon != null:
		_weapons.melee.begin_charge()  # il colpo parte al rilascio: tenendo premuto si carica
	elif category == &"cibo" or category == &"sostanza":
		_eat()
	elif category == &"medicina":
		_medicate()


func reload() -> void:
	_weapons.reload()


## A mani vuote: un pugno (le regole sono in Character.punch / CombatRules).
func _punch() -> void:
	if _character == null or not _character.can_punch():
		return
	_busy = CombatRules.PUNCH_INTERVAL
	var fist := HandsEffects.make_fist()
	if _left_handed:
		fist.position.x = -fist.position.x
	add_child(fist)
	# senza fiato il pugno parte più piano (il fiato lo spende Character.punch)
	var windup := 0.09 * (BlockRules.TIRED_WINDUP if _character.stamina() < BlockRules.swing_cost(null) else 1.0)
	_character.announce_swing(windup)
	var t := create_tween()
	t.tween_property(fist, "position", Vector3(-0.06 if _left_handed else 0.06, -0.12, -0.62), windup)
	t.tween_callback(_punch_hit)
	t.tween_property(fist, "position", fist.position, 0.18)
	t.tween_callback(fist.queue_free)


## Il pugno arriva: il suono e il colpo li fa Character (vale anche per gli NPC).
func _punch_hit() -> void:
	if _character.is_staggered():
		return
	_character.punch(_camera.global_position, -_camera.global_basis.z)


## Bende e stecca su di sé (FirstAid): si consumano solo se servono.
func _medicate() -> void:
	if _character == null or _character.agent == null:
		return
	_busy = 1.2
	var r := FirstAid.apply(_character.agent.condition, item_id)
	var said: String = r[1]
	if said != "":
		_toast(said)
	if not bool(r[0]):
		return
	item_used.emit(item_id)
	var item := _item
	if item != null:
		_character.equip(null)
		Inventory.consume(item, _character.inventory, _character.character_id, _character.game_hour())


func _eat() -> void:
	# il trinciato e le cime si fumano solo con la pipa (SubstanceRules.tool_for)
	var missing := SubstanceRules.missing_tool(item_id, _character.inventory) if _character != null else ""
	if missing != "":
		_toast(missing)
		_busy = 0.6
		return
	_busy = 0.9
	var t := create_tween()
	t.tween_property(_view, "position", Vector3(0.0, -0.1, -0.2), 0.3)
	t.tween_property(_view, "scale", Vector3.ONE * 0.4, 0.4)
	t.tween_callback(_finish_eating)


func _finish_eating() -> void:
	item_used.emit(item_id)
	var item := _item
	if _character != null and _character.agent != null:
		# il cibo sazia (e prima o poi bisognerà andare in bagno): sim/needs/need_rules.gd
		if item != null:
			NeedRules.eat(_character.agent, item.definition)
		# funghi velenosi e simili: l'effetto sta nei dati (data/natura/*.tres)
		FoodEffects.eat(_character.agent.condition, item_id, _character.game_hour())
		# alcol, tabacco e droghe: sim/substances/substance_rules.gd (scheda 16)
		SubstanceRules.take(_character.agent.condition, item_id, _character.game_hour())
	if _character != null and item != null:
		_character.equip(null)
		Inventory.consume(item, _character.inventory, _character.character_id, _character.game_hour())
	else:
		clear()


# --- colpi -------------------------------------------------------------------------------------
func ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to)
	if _character != null:
		query.exclude = [_character.get_rid()]
	return get_world_3d().direct_space_state.intersect_ray(query)


## La vista trema (un'esplosione vicina, la chiama Explosion): `amount` 0..1.
func shake(amount: float) -> void:
	_weapons.shake(amount)


# --- per l'aiutante HandsWeapons ----------------------------------------------------------------
func character() -> Character:
	return _character


func camera() -> Camera3D:
	return _camera


## Il modello impugnato davanti alla camera (null a mani vuote).
func view() -> Node3D:
	return _view


func muzzle() -> Vector3:
	return _muzzle


func rng() -> RandomNumberGenerator:
	return _rng


func effects() -> HandsEffects:
	return _effects


func held_item() -> ItemInstance:
	return _item


## Le mani non stanno facendo niente (né un colpo né un lancio né mangiare).
func idle() -> bool:
	return _busy <= 0.0


func set_busy(seconds: float) -> void:
	_busy = seconds


func scene_path_of(item: ItemInstance) -> String:
	return _scene_path(item)


func shooter_id() -> StringName:
	return _character.character_id if _character != null else AgentState.PLAYER_ID


func controls_locked() -> bool:
	if _character != null and _character.is_grabbing():
		return true  # le mani tengono un oggetto: niente colpi, mira o parata
	return _character != null and _character.has_method(&"controls_locked") and _character.call(&"controls_locked")


func refresh_hud() -> void:
	hud_changed.emit()


# --- interfaccia (la barra rapida e i colpi li disegna ui/hud.gd) ---------------------------
func _refresh_hud() -> void:
	hud_changed.emit()


static func _ensure_action(action: StringName, event: InputEvent) -> void:
	# Azioni aggiunte a runtime se project.godot non le definisce già.
	# Restano qui: così una cartella con un project.godot vecchio ha comunque i tasti.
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


## Un avviso breve nell'HUD del giocatore (ui/hud.gd), se c'è.
func _toast(text: String) -> void:
	if _character == null:
		return
	for c in _character.get_children():
		if c.has_method(&"toast"):
			c.toast(text)
			return

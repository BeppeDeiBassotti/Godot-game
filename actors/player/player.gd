extends Character
## Il giocatore: un Character il cui "cervello" sono tastiera e mouse.
## WASD muoversi, mouse guardarsi intorno, Shift correre, Ctrl accovacciarsi,
## Spazio saltare, E interagire/raccogliere (accovacciato su un NPC: rubare; tenuto premuto
## su un oggetto: afferrarlo e portarlo, E di nuovo o G per lasciarlo, clic per lanciarlo), G posare, B bussare alle porte, F serratura (chiave, grimaldello, forzare), Tab inventario, J taccuino, M missioni, 1–6 barra rapida, F10 impostazioni ed elenco dei tasti, Esc menu di pausa (ui/pause_menu.gd).
## Corpo, inventario e azioni sono gli stessi degli NPC (vedi actors/character/).

signal interacted(target: Node)

## Tutti i valori del feeling (velocità, salto, camera, mouse...) stanno in
## data/feeling/giocatore.tres: si ritoccano da lì.
@export var feel: FeelParams

var _face_target: Variant = null
var _since_floor := 0.0       # secondi da quando ha lasciato il suolo
var _since_jump_press := 99.0  # secondi dall'ultima pressione del salto
var _bob_phase := 0.0
var _fall_speed := 0.0
var _land_dip := 0.0           # abbassamento attuale della visuale all'atterraggio (m)

## Campo visivo mentre si mira con un'arma (lo scrive actors/player/hands.gd); 0 = non mira.
var aim_fov := 0.0
## Mirando si cammina più piano e non si corre.
const AIM_MOVE_FACTOR := 0.6

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay

var _locks: Dictionary = {}  # sorgente -> true (es. &"inventario", &"dialogo")
var _pause_menu: PauseMenu
## L'NPC a cui sta frugando nelle tasche (null = nessuno): intanto resta accovacciato.
var pocket_victim: Character
## Oltre questa distanza dalla vittima le tasche si chiudono.
const POCKET_EXTRA_REACH := 1.0
## Mira di cortesia per gli NPC: se il raggio del mirino non prende niente con cui
## interagire, vale l'NPC che passa entro AIM_TOLERANCE metri dalla linea di mira
## (fino a AIM_REACH metri) e che si vede. Serve per chi è seduto (senza collisione),
## dietro un tavolo o un bancone, o quando il mirino sfiora la capsula stretta.
const AIM_TOLERANCE := 0.45
const AIM_REACH := 2.8
const KNOCKED_OUT_EXTRA := 0.5
## Un mobile da usare (rubinetto, secchio, gabinetto) spesso ha la forma che coincide con
## quella del modello (il lavandino di pietra): se il raggio prende il modello, il mobile
## vale lo stesso purché sia entro questi metri dietro il punto colpito.
const FIXTURE_GRACE := 0.25

## E premuto su un oggetto: se lo si tiene premuto GrabRules.HOLD_SECONDS lo si afferra,
## se lo si lascia prima è un tocco (raccogli). null = E non è premuto su un oggetto.
## Vale anche per un cadavere: tenuto = trascinalo, tocco = fruga nelle tasche.
var _press_target: Node3D
## Il cadavere trascinato (actors/player/corpse_drag.gd).
var _drag := CorpseDrag.new(self)
var _press_time := 0.0
var _look_wait := 0.0


## Blocca i comandi (movimento, visuale, interazione) finché almeno una sorgente
## li tiene bloccati; il mouse è libero per l'interfaccia. Usato da inventario e dialoghi.
func lock_controls(source: StringName, locked: bool) -> void:
	if locked:
		_locks[source] = true
	else:
		_locks.erase(source)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if controls_locked() else Input.MOUSE_MODE_CAPTURED


func controls_locked() -> bool:
	return not _locks.is_empty()


## Come controls_locked(), ma senza contare il blocco `source` (il menu di pausa si
## apre anche mentre dormi sul materasso).
func controls_locked_except(source: StringName) -> bool:
	for k: StringName in _locks:
		if k != source:
			return true
	return false


## Apre il menu di pausa (anche da sdraiato sul materasso: UsableFixture).
func open_pause_menu() -> void:
	_pause_menu.open()


## Solo il riquadro del tempo (T), anche sdraiati sul materasso.
func open_time_menu() -> void:
	_pause_menu.open_time()


func _ready() -> void:
	if feel == null:
		feel = FeelParams.load_default()
	apply_feel()
	bends_to_pick_up = false  # il giocatore raccoglie al volo, senza chinarsi
	pushes_npcs = true  # camminando contro un abitante lo sposta un po'
	super._ready()
	# in prima persona il proprio corpo non c'è: la sua ombra era scura e dava fastidio (e con la
	# torcia in mano si illuminava da sola); le ombre degli altri e degli oggetti restano
	if model != null:
		model.visible = false  # niente corpo: né visibile né con l'ombra
	landed.connect(_on_landed)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	# Il raggio non deve colpire il proprio corpo.
	interact_ray.add_exception(self)
	interact_ray.collision_mask |= Pickup.ITEM_LAYER  # gli oggetti stanno su uno strato loro
	# Malesseri (funghi velenosi): effetti a schermo e morte.
	add_child(preload("res://ui/condition_overlay.gd").new())
	# Visto / nascosto: quanto gli NPC si stanno accorgendo di te.
	add_child(preload("res://ui/stealth_indicator.gd").new())
	# Barra rapida, salute, avvisi, ora (ui/hud.gd).
	add_child(GameHud.new())
	# Quando ti sparano o ti colpiscono: da che parte, fischi, scossone (ui/shot_hud.gd).
	add_child(ShotHud.new())
	# Fame, sete, sonno, igiene e bagno, accanto a salute e fiato (ui/needs_hud.gd).
	add_child(NeedsHud.new())
	# Taccuino (J): voci, persone, indizi, promesse e bugie (ui/notebook_screen.gd).
	add_child(NotebookScreen.new())
	# Missioni (M): cosa ti hanno chiesto e a che punto sei (ui/quest_screen.gd).
	add_child(QuestScreen.new())
	# F2: la sfera onnisciente di debug, che ti segue e risponde sul gioco (ui/debug_sphere/).
	add_child(DebugSphere.new())
	# Esc: menu di pausa (impostazioni, comandi, ricomincia, esci).
	_pause_menu = PauseMenu.new()
	add_child(_pause_menu)
	# Un oggetto preso (da terra o da un contenitore) diventa qualcosa che il
	# giocatore sa: sblocca argomenti di dialogo (es. la foto della squadra del '74).
	if inventory != null:
		inventory.changed.connect(_learn_items)


## Copia i valori del feeling sul corpo (anche quando il pannello F10 li cambia) (le variabili di Character) e sulla camera.
func apply_feel() -> void:
	walk_speed = feel.walk_speed
	sprint_speed = feel.sprint_speed
	crouch_speed = feel.crouch_speed
	acceleration = feel.acceleration
	braking = feel.braking
	air_control = feel.air_control
	jump_velocity = feel.jump_velocity
	action_speed = feel.action_speed
	camera.fov = feel.fov


func _on_landed() -> void:
	_land_dip = FeelRules.land_dip(_fall_speed, feel.land_dip_per_speed, feel.land_dip_max)


## Due volte al secondo: le postazioni a due passi contano come viste da vicino (il banco
## da intaglio di Ernesto), così poi se ne può chiedere (DialogueTopic.seen_things).
func _look_around(delta: float) -> void:
	_look_wait -= delta
	if _look_wait > 0.0:
		return
	_look_wait = 0.5
	for node in get_tree().get_nodes_in_group(&"postazioni"):
		var w := node as Workstation
		if w != null and w.global_position.distance_to(global_position) <= PlayerKnowledge.SEEN_RADIUS:
			WorldState.player_knowledge.see(PlayerKnowledge.thing_id(w.kind, w.place_id), GameClock.time.total_hours)
	_watch_covert()
	_announce_clues()


## Chi sta facendo una cosa di nascosto, a portata di vista e senza muri in mezzo: il
## giocatore l'ha visto fare (WorldState.player_witnessed): distanza secondo la luce
## (CovertRules.witness_reach) e niente muri in mezzo.
func _watch_covert() -> void:
	var now: float = GameClock.time.total_hours
	for node in get_tree().get_nodes_in_group(&"npc"):
		var npc := node as Npc
		if npc == null or npc.mind == null or not CovertRules.is_doing(npc.mind, now):
			continue
		var light := PerceptionRules.light_at(GameClock.time.hour(), false, false)
		if npc.global_position.distance_to(global_position) > CovertRules.witness_reach(light):
			continue
		var query := PhysicsRayQueryParameters3D.create(camera.global_position, npc.global_position + Vector3.UP * 1.2)
		query.exclude = [get_rid(), npc.get_rid()]
		if get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			WorldState.player_witnessed(npc.mind.npc_id)


## Un avviso per ogni indizio appena trovato (da qualunque strada: ClueBook).
func _announce_clues() -> void:
	var knowledge: PlayerKnowledge = WorldState.player_knowledge
	if knowledge.fresh_clues.is_empty():
		return
	var catalog := knowledge.secrets_catalog()
	for id in knowledge.fresh_clues:
		var clue := catalog.clue(id)
		UsableFixture._toast(self, "Indizio: %s" % clue.note if clue != null and clue.note != "" else "Indizio nuovo nel taccuino (J).")
	knowledge.fresh_clues.clear()
	Audio.play_ui(&"ui_apri")


func _learn_items() -> void:
	for item in inventory.items:
		var fresh := WorldState.player_knowledge.found_item(item.item_id, GameClock.time.total_hours)
		# la guida della biblioteca: sfogliata una volta, i funghi hanno un nome (MushroomLore)
		if fresh and item.item_id == MushroomLore.GUIDE_ITEM:
			UsableFixture._toast(self, "Sfogli la guida ai funghi: adesso sai riconoscerli.")


func _unhandled_input(event: InputEvent) -> void:
	if controls_locked():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# mirando (campo visivo stretto) la vista gira più piano: il mirino resta fermo
		var sens := feel.mouse_sensitivity * (camera.fov / maxf(feel.fov, 1.0) if aim_fov > 0.0 else 1.0)
		# troppa grappa: la visuale va al contrario (SubstanceRules.inverts_look, scheda 16)
		if agent != null and not agent.condition.effects.is_empty() and SubstanceRules.inverts_look(agent.condition, game_hour()):
			sens = -sens
		rotate_y(-event.relative.x * sens)
		head.rotate_x(-event.relative.y * sens)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-85.0), deg_to_rad(85.0))
	elif event.is_action_pressed("ui_cancel"):
		_pause_menu.open()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("time_skip"):
		# T: solo il riquadro "far passare il tempo". Nel dialogo i comandi sono bloccati
		# (e lì T apre la risposta scritta), quindi non arriva mai qui.
		_pause_menu.open_time()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("interact"):
		_on_interact_pressed()
	elif event.is_action_released("interact"):
		_on_interact_released()
	elif event.is_action_pressed("drop"):
		if _drag.is_dragging():
			_drag.stop()
		elif is_grabbing():
			release_grab()
		else:
			drop()
	elif event.is_action_pressed("use_lock"):
		# F guardando una serratura: chiave, grimaldello o forzare. Altrove: scambia le mani
		var target := looked_at()
		if target != null and Character.lock_id_of(target) != &"":
			use_lock(target)
		elif agent != null and not is_grabbing():
			if agent.condition.wounds.working_arms() < 2:
				UsableFixture._toast(self, "Quel braccio non lo usi: hai una mano sola.")
			else:
				agent.swap_hands()
	elif event.is_action_pressed("knock"):
		var door := looked_at()
		if door != null and door.has_method(&"knock"):
			door.knock(self)
	elif event.is_action_pressed("relieve"):
		_relieve()


## U: pipì all'aperto (scheda 17). Dice perché no, se non si può.
func _relieve() -> void:
	if is_indoor:
		UsableFixture._toast(self, "Qui dentro no: c'è il gabinetto.")
	elif not NeedRules.can_relieve_outdoors(agent):
		UsableFixture._toast(self, "Non ti scappa.")
	elif relieve_outdoors():
		UsableFixture._toast(self, "Ti liberi contro un muro." if Ordinances.in_village(global_position) else "Ti liberi dietro un albero.")


func _physics_process(delta: float) -> void:
	# Il cervello del giocatore: trasforma i tasti in intenzioni per Character.
	if steed != null:
		_ride_tick(delta)
		return
	_watch_pockets()
	if controls_locked():
		move_input = Vector3.ZERO
		wants_sprint = false
		climb_input = 0.0
		wants_crouch = pocket_victim != null  # chi fruga nelle tasche resta basso
	else:
		var input_dir := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		move_input = transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)
		wants_sprint = Input.is_action_pressed("sprint") and aim_fov <= 0.0
		if aim_fov > 0.0:
			move_input *= AIM_MOVE_FACTOR
		wants_crouch = Input.is_action_pressed("crouch")
		climb_input = -input_dir.y  # appeso alla corda: avanti sale, indietro scende
		if Input.is_action_just_pressed("jump"):
			if is_climbing():
				stop_climb()  # lascia la corda (e cade)
			else:
				_since_jump_press = 0.0
	_update_press(delta)
	_drag.tick()
	_update_jump(delta)
	_look_around(delta)
	_turn_to_face(delta)
	_fall_speed = maxf(-velocity.y, 0.0)
	super._physics_process(delta)
	var eye := feel.crouch_eye_height if is_crouching else feel.stand_eye_height
	head.position.y = move_toward(head.position.y, eye, delta * feel.crouch_transition)
	_update_camera(delta)


## In sella: il giocatore sta sopra il cavallo, che porta lui dove dicono i tasti
## (Animal._ride); qui restano visuale, camera e luogo in cui si trova. Il mouse guarda
## in giro; E smonta (_on_interact_pressed).
func _ride_tick(delta: float) -> void:
	if not is_instance_valid(steed):
		dismount(global_position)
		return
	move_input = Vector3.ZERO
	wants_crouch = false
	wants_sprint = Input.is_action_pressed("sprint") and not controls_locked()
	global_position = (steed as Animal).seat_position()
	velocity = Vector3.ZERO
	_combat.tick(delta)
	if _combat.is_knocked_out():
		(steed as Animal).dismount()  # a terra: giù dal cavallo
		return
	_look_around(delta)
	_turn_to_face(delta)
	update_house(delta)
	head.position.y = move_toward(head.position.y, feel.stand_eye_height, delta * feel.crouch_transition)
	_update_camera(delta)


func mount(animal: Node3D) -> void:
	super.mount(animal)
	interact_ray.add_exception(animal)
	_press_target = null
	UsableFixture._toast(self, "In sella. Maiusc galoppa, E smonta.")


func dismount(where: Vector3) -> void:
	if steed != null:
		interact_ray.remove_exception(steed)
	super.dismount(where)


## Dove vogliono andare i tasti, nello spazio del mondo (ruotati secondo la visuale).
func ride_input() -> Vector3:
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return transform.basis * Vector3(v.x, 0.0, v.y)


## Solo "indietro" premuto, senza lati: il cavallo arretra senza girarsi.
func ride_backwards() -> bool:
	var v := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	return v.y > 0.3 and absf(v.x) < 0.3


## Salto con un po' di tolleranza: si può ancora saltare un attimo dopo il bordo
## (coyote time) e un salto premuto un attimo prima di toccare terra parte lo stesso.
func _update_jump(delta: float) -> void:
	_since_floor = 0.0 if is_on_floor() else _since_floor + delta
	_since_jump_press += delta
	if controls_locked() or not FeelRules.jump_still_buffered(_since_jump_press, feel.jump_buffer):
		return
	if jump(FeelRules.can_jump(is_on_floor(), _since_floor, feel.coyote_time)):
		_since_jump_press = 99.0
		_since_floor = 99.0  # niente doppio salto con la tolleranza


## Oscillazione, atterraggio e campo visivo: tutto sulla camera, senza toccare la testa.
func _update_camera(delta: float) -> void:
	var speed := horizontal_speed() if is_on_floor() else 0.0
	_bob_phase = FeelRules.advance_bob(_bob_phase, speed, delta, feel.bob_frequency)
	var ratio := speed / maxf(feel.walk_speed, 0.1)
	_land_dip = move_toward(_land_dip, 0.0, delta * feel.land_recover * maxf(_land_dip, 0.02))
	var bob := Vector3(
		FeelRules.bob_x(_bob_phase, ratio, feel.bob_amount),
		FeelRules.bob_y(_bob_phase, ratio, feel.bob_amount) - _land_dip,
		0.0)
	camera.position = camera.position.lerp(bob, clampf(delta * 18.0, 0.0, 1.0))
	var sprinting := wants_sprint and not is_crouching and speed > feel.walk_speed * 1.1
	if aim_fov > 0.0:
		camera.fov = lerpf(camera.fov, aim_fov, clampf(delta * 14.0, 0.0, 1.0))
	else:
		camera.fov = move_toward(camera.fov, feel.sprint_fov if sprinting else feel.fov, delta * feel.fov_speed * 10.0 * (3.0 if camera.fov < feel.fov - 1.0 else 1.0))


## Gira dolcemente corpo e visuale verso un punto del mondo (es. la testa
## dell'NPC con cui si parla). null = smetti di girarti.
func face_point(world_pos: Variant) -> void:
	_face_target = world_pos


func _turn_to_face(delta: float) -> void:
	if _face_target == null:
		return
	var target: Vector3 = _face_target
	var to := target - head.global_position
	var flat := Vector2(to.x, to.z)
	if flat.length() < 0.05:
		return
	var weight := clampf(delta * feel.face_turn_speed, 0.0, 1.0)
	# Il corpo guarda verso -Z: l'angolo giusto è quello che porta -Z sul bersaglio.
	var yaw := atan2(-to.x, -to.z)
	rotation.y = lerp_angle(rotation.y, yaw, weight)
	var pitch := clampf(atan2(to.y, flat.length()), deg_to_rad(-60.0), deg_to_rad(60.0))
	head.rotation.x = lerp_angle(head.rotation.x, pitch, weight)


## Ciò che il giocatore sta guardando (entro la portata del raggio), o null.
func looked_at() -> Node:
	var hit: Node = interact_ray.get_collider() if interact_ray.is_colliding() else null
	if hit != null and hit.has_method("interact"):
		return hit
	if hit != null:
		var fixture := _fixture_behind_hit()
		if fixture != null:
			return fixture
	var npc := _npc_in_aim()
	return npc if npc != null else hit


## Il mobile da usare appena dietro quello che il raggio ha preso (il lavandino del
## rubinetto, il secchio): un secondo raggio che vede solo lo strato degli oggetti.
func _fixture_behind_hit() -> Node:
	var from := interact_ray.global_position
	var first := from.distance_to(interact_ray.get_collision_point())
	var to := interact_ray.to_global(interact_ray.target_position)
	var query := PhysicsRayQueryParameters3D.create(from, to, Pickup.ITEM_LAYER, [get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var node: Node = hit.get("collider")
	if node == null or not node.is_in_group(&"mobili_uso"):
		return null
	return node if from.distance_to(hit["position"]) <= first + FIXTURE_GRACE else null


## L'NPC più vicino alla linea di mira (vedi AIM_TOLERANCE), se non è dietro un muro.
func _npc_in_aim() -> Node:
	var from := camera.global_position
	var dir := -camera.global_basis.z
	var best: Node3D = null
	var best_point := Vector3.ZERO
	var best_off := AIM_TOLERANCE
	for node in get_tree().get_nodes_in_group(&"npc"):
		var npc := node as Node3D
		if npc == null or not npc.has_method("interact"):
			continue
		# il corpo come un segmento verticale dalle ginocchia alla testa; a terra è
		# disteso, quindi un punto basso con più tolleranza (non si sa da che parte è caduto)
		var down: bool = npc.has_method("is_knocked_out") and npc.is_knocked_out()
		var a := npc.global_position + Vector3.UP * (0.2 if down else 0.4)
		var b := npc.global_position + Vector3.UP * (0.2 if down else 1.7)
		var doll: Ragdoll = npc.get(&"ragdoll")
		var seg := Geometry3D.get_closest_points_between_segments(from, from + dir * AIM_REACH, a, b)
		var off: float = (seg[0] as Vector3).distance_to(seg[1]) - (KNOCKED_OUT_EXTRA if down else 0.0)
		if doll != null:  # di un morto caduto sappiamo dov'è ogni pezzo: niente margine in più
			seg = doll.closest_to_aim(from, from + dir * AIM_REACH)
			off = (seg[0] as Vector3).distance_to(seg[1]) + AIM_TOLERANCE - Ragdoll.AIM_RADIUS
		if off < best_off and (seg[0] as Vector3).distance_to(from) > 0.05:
			best_off = off
			best = npc
			best_point = seg[1] + (Vector3.UP * 0.12 if doll != null else Vector3.ZERO)  # un morto tocca terra: il controllo dei muri non deve finire nel terreno
	if best == null:
		return null
	var query := PhysicsRayQueryParameters3D.create(from, best_point)
	query.exclude = [get_rid(), (best as CollisionObject3D).get_rid()] if best is CollisionObject3D else [get_rid()]
	query.collision_mask = 0xFFFFFFFF & ~Ragdoll.LAYER  # i pezzi del fantoccio non coprono il morto stesso
	return best if get_world_3d().direct_space_state.intersect_ray(query).is_empty() else null


## Chiamata da un contenitore aperto col tasto E: mostra le sue caselle accanto all'inventario.
func show_container(p_inventory: Inventory, title: String) -> void:
	var screen := get_node_or_null(^"Inventario")
	if screen != null:
		screen.open_container(p_inventory, title)


## Accovacciato, E su un NPC: apre le sue tasche accanto all'inventario. Ogni
## oggetto preso è un tentativo di furto (Character.steal_from, regole in TheftRules).
func open_pockets(victim: Character) -> void:
	var mind: NpcMind = victim.get(&"mind")
	if mind == null:
		return
	var r := TheftRules.can_attempt(mind, character_id, is_crouching)
	if r != TheftRules.Result.OK:
		lock_message.emit(TheftRules.MESSAGES[r])
		return
	var screen := get_node_or_null(^"Inventario")
	if screen == null:
		return
	pocket_victim = victim
	screen.open_container(victim.inventory, "Tasche di %s" % mind.display_name, _take_from_pockets, mind.agent, _take_money)
	if not screen.is_open:
		pocket_victim = null


func _take_from_pockets(item: ItemInstance) -> String:
	if pocket_victim == null:
		return ""
	var r := steal_from(pocket_victim, item)
	if r == TheftRules.Result.CAUGHT:
		_close_pockets()
		lock_message.emit(TheftRules.MESSAGES[r])
		return ""
	return TheftRules.MESSAGES[r]


## "Prendi i soldi" nelle tasche aperte: il portafoglio intero, con lo stesso rischio
## di un oggetto leggero (TheftRules.attempt_money).
func _take_money() -> String:
	if pocket_victim == null:
		return ""
	var r := steal_money(pocket_victim)
	if r == TheftRules.Result.CAUGHT:
		_close_pockets()
		lock_message.emit(TheftRules.MESSAGES[r])
		return ""
	if r == TheftRules.Result.OK:
		return "Hai preso %s." % Money.text(last_stolen_money())
	return TheftRules.MESSAGES[r]


## Mentre fruga: se la vittima si allontana chiude, se lo vede è scoperto.
## Gira a ogni passo: appena la finestra non mostra più quelle tasche (chiusa con Tab
## o Esc, o riaperta sul solo inventario) la vittima si dimentica, così una volta
## riaperto il proprio inventario non compare "Si è allontanato.".
func _watch_pockets() -> void:
	if pocket_victim == null:
		return
	var screen := get_node_or_null(^"Inventario")
	if screen == null or not is_instance_valid(pocket_victim) or not screen.shows_container(pocket_victim.inventory):
		pocket_victim = null
		return
	var mind: NpcMind = pocket_victim.get(&"mind")
	var aw: Awareness = mind.awareness.get(character_id)
	if aw != null and aw.detected and not mind.is_knocked_out():
		caught_stealing(pocket_victim)
		lock_message.emit(TheftRules.MESSAGES[TheftRules.Result.CAUGHT])
	elif global_position.distance_to(pocket_victim.global_position) > reach + POCKET_EXTRA_REACH:
		_close_pockets()
		lock_message.emit("Si è allontanato.")


## Scoperto: prima si chiudono le tasche, poi la vittima reagisce.
func caught_stealing(victim: Node) -> void:
	if victim == pocket_victim:
		_close_pockets()
	super.caught_stealing(victim)


func _close_pockets() -> void:
	pocket_victim = null
	var screen := get_node_or_null(^"Inventario")
	if screen != null and screen.is_open:
		screen.close()


## E premuto: con qualcosa in mano lo lascia; su un oggetto aspetta di capire se è un
## tocco (raccogli) o una presa (afferra); su tutto il resto interagisce subito.
func _on_interact_pressed() -> void:
	if steed != null:
		(steed as Animal).dismount()
		return
	if is_grabbing():
		release_grab()
		return
	if _drag.is_dragging():
		_drag.stop()
		return
	var target := looked_at()
	if target is Pickup or (target is Character and (target as Character).ragdoll != null):
		_press_target = target
		_press_time = 0.0
		return
	_try_interact()


## E lasciato prima di GrabRules.HOLD_SECONDS: era un tocco.
func _on_interact_released() -> void:
	var target := _press_target
	_press_target = null
	if target != null and is_instance_valid(target) and looked_at() == target:
		target.call(&"interact", self)
		interacted.emit(target)


## E tenuto premuto abbastanza sullo stesso oggetto: lo afferra.
func _update_press(delta: float) -> void:
	if _press_target == null:
		return
	if controls_locked() or not is_instance_valid(_press_target) or not Input.is_action_pressed("interact"):
		_press_target = null
		return
	_press_time += delta
	if _press_time < GrabRules.HOLD_SECONDS:
		return
	var target := _press_target
	_press_target = null
	if looked_at() != target:
		return
	if target is Character:
		_drag.start(target as Character)
		return
	var why := grab(target as Pickup)
	if why != "":
		lock_message.emit(why)


## Il giocatore tiene le cose afferrate davanti alla camera, dove guarda.
func grab_anchor() -> Transform3D:
	return camera.global_transform


func _try_interact() -> void:
	var target := looked_at()
	if target != null and target.has_method("interact"):
		target.interact(self)
		interacted.emit(target)

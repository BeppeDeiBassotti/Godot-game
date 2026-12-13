class_name Character
extends CharacterBody3D
## La base comune di giocatore e NPC: lo stesso corpo, le stesse azioni fisiche
## (camminare, correre, accovacciarsi, saltare, raccogliere, posare, impugnare)
## e lo stesso inventario.
##
## Character NON decide cosa fare: esegue le "intenzioni" che gli dà un cervello.
## - Giocatore (actors/player/player.gd): le intenzioni vengono da tastiera e mouse.
## - NPC (actors/npc/npc.gd): le intenzioni vengono da NpcMind (sim/), l'IA.
## Così tutto ciò che sa fare uno, lo sa fare anche l'altro.

signal jumped
signal landed
signal picked_up(item: ItemInstance)
signal dropped(item: ItemInstance)
## Cambia l'oggetto nella mano principale (compatibilità: lo usano le mani in prima persona).
signal equipped_changed(item: ItemInstance)
## Cambia qualcosa in uno slot qualsiasi (mano principale, mano secondaria, schiena).
signal equipment_changed(slot: StringName, item: ItemInstance)
## Ha incassato un colpo (`down` = è finito a terra, svenuto). Vedi CharacterCombat.
@warning_ignore("unused_signal")
signal got_hit(attacker_id: StringName, damage: float, down: bool)
## Verso dove andava l'ultimo colpo incassato (serve a mostrare da dove è arrivato).
var last_hit_dir := Vector3.ZERO
## Ha parato un colpo di `attacker_id` (perfect = a tempo: l'altro resta scoperto).
@warning_ignore("unused_signal")
signal blocked(perfect: bool, attacker_id: StringName)
## Esito di un gesto su una serratura, da mostrare a schermo (solo il giocatore lo usa).
@warning_ignore("unused_signal")
signal lock_message(text: String)

## Entro quanti metri da un luogo il giocatore conta come "lì" per gli NPC.
const PLAYER_PLACE_RADIUS := 6.0
## Durata dell'animazione di raccolta (a velocità 1) e momento in cui la mano afferra.
const PICK_UP_TIME := 1.0
const GRAB_AT := 0.45

## Chi è: &"player" (AgentState.PLAYER_ID), &"ernesto", ...
@export var character_id: StringName = AgentState.PLAYER_ID
## Oggetti che ha addosso all'inizio (es. la chiave di casa). Per gli NPC
## arrivano da NpcDefinition.starting_items.
@export var starting_items: Array[ItemDefinition] = []
@export_group("Movimento")
@export var walk_speed := 3.5
@export var sprint_speed := 6.0
@export var crouch_speed := 1.8
@export var jump_velocity := 4.2
## Quanto in fretta raggiunge la velocità voluta (m/s²).
@export var acceleration := 25.0
## Quanto in fretta si ferma quando non vuole più muoversi (m/s²).
@export var braking := 25.0
## In aria il controllo del movimento è questa frazione di quello a terra.
@export var air_control := 0.3
## Se vero il corpo si gira da solo verso dove cammina (NPC). Il giocatore gira col mouse.
@export var face_movement := false
@export var turn_speed := 8.0
@export_group("Corpo")
@export var stand_height := 1.8
@export var crouch_height := 1.1
## Moltiplica la velocità delle azioni "una tantum" (raccogliere): il giocatore è più svelto.
@export var action_speed := 1.0
## Se si china per raccogliere (gli abitanti sì, il giocatore no: raccoglie al volo).
@export var bends_to_pick_up := true
## Distanza massima per raccogliere un oggetto (m).
@export var reach := 2.2

# --- Intenzioni: le scrive il cervello a ogni frame -------------------------
## Direzione in cui vuole camminare (spazio del mondo, lunghezza 0..1).
var move_input := Vector3.ZERO
var wants_sprint := false
var wants_crouch := false
## La bestia che sta cavalcando (un Animal), o null. Vedi RideRules.
var steed: Node3D
## Su o giù per una corda (-1..1), quando ci è appeso (start_climb).
var climb_input := 0.0
## Animazione dell'attività in corso quando sta fermo (es. &"intagliare"). &"" = nessuna.
var activity: StringName = &""
## Oggetto di scena da tenere mentre si fa `activity` (sim/activity_props.gd), &"" = niente.
## Oggi lo imposta solo npc.gd.
# TODO(milestone 3): il giocatore lo userà quando farà le stesse attività degli NPC (R3).
var activity_prop: StringName = &""
## Chi incassa meno di un abitante per certe armi (gli zombie: ZombieData), o null.
var resistance: ZombieData
## Non resta moribondo: a salute zero con un'arma che uccide muore subito (zombie).
var dies_at_once := false
## Non si può ferire (i bambini, Childhood): il colpo lo spinge e lo spaventa, ma non
## fa danno; il paese lo viene a sapere lo stesso (WorldState.report_hit).
var unharmable := false
## Non si stanca: niente fiato da spendere (gli zombie).
var tireless := false
## Le particelle dei colpi a segno su di lui (PixelFx.PRESETS).
var blood_fx: StringName = &"sangue"
## Seduto su un posto (Seat): fermo, senza collisione né gravità (vedi Npc._sit()).
var seated := false

# --- Stato ------------------------------------------------------------------
var is_crouching := false
## Lo stato in sim/ (inventario, in futuro bisogni). Il corpo ne tiene solo il
## riferimento: lo possiede WorldState (docs/ARCHITETTURA.md, R1).
var agent: AgentState
var inventory: Inventory:
	get:
		return agent.inventory if agent != null else null
## Oggetto nella mano principale (null = mano vuota). È anche nell'inventario.
var equipped: ItemInstance:
	get:
		return agent.equipped_in(AgentState.SLOT_MAIN) if agent != null else null
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
## Velocità massima di caduta (m/s), come l'aria che frena un corpo vero. Senza tetto, chi
## resta appeso a uno spigolo accumula velocità all'infinito e, quando lo spigolo lo lascia,
## può attraversare il pavimento (revisione C3: Gigi arrivava a −800 m/s).
const MAX_FALL_SPEED := 30.0
## Margine del corpo nelle collisioni: con quello di serie (1 mm) gli spigoli agganciano la capsula.
const BODY_SAFE_MARGIN := 0.02

var _busy_left := 0.0      # secondi di azione "una tantum" rimasti
var _grab_left := -1.0     # secondi al momento in cui la mano afferra
var _long_action := false  # il gesto in corso è lungo (start_long_action), non un raccogliere
var _pending_pickup: Pickup
var _after_busy: Callable  # cosa fare quando finisce un gesto lungo (es. scasso)
var _was_on_floor := true
## Fermo a terra (scheda 24, prestazioni): dove si è fermato e da quanto non ricontrolla
## il pavimento. Finché nessuno lo sposta, move_and_slide() non serve.
var _rest_at := Vector3.INF
var _rest_check := 0.0
## Ogni quanto (secondi) chi è fermo ricontrolla comunque il pavimento sotto i piedi.
const REST_RECHECK := 0.5
## Spinta leggera ricevuta da chi ci cammina contro (il giocatore che sposta un
## abitante incastrato, richiesta dell'utente del 12/12/2026): m/s, si spegne da sola.
var _shove := Vector3.ZERO
## Quanto forte si spinge camminando contro un abitante (m/s) e in quanto si spegne.
const SHOVE_SPEED := 1.3
const SHOVE_FADE := 6.0
## Il giocatore sposta un po' gli abitanti camminandoci contro; gli NPC tra loro no.
var pushes_npcs := false
## La velocità che aveva a terra: in aria non si accelera (Maiusc premuto in volo
## fa correre solo quando si ritocca terra), si può solo rallentare.
var _ground_speed := 0.0
## Di chi è la casa in cui si trova (&"" = fuori o luogo pubblico) e se è al chiuso:
## si ricavano dalla posizione (R9) e servono alla percezione degli NPC.
var current_house: StringName = &""
var is_indoor := false
var _house_check_left := 0.0
var _capsule: CapsuleShape3D
## Aiutanti che tengono i gesti più lunghi fuori da questo file.
var _lock_actions := CharacterLocks.new(self)
var _theft_actions := CharacterTheft.new(self)
var _combat := CharacterCombat.new(self)
var _grab := CharacterGrab.new(self)
var _climb := CharacterClimb.new(self)
## Da morto il corpo cade come un fantoccio (actors/character/ragdoll.gd). Il giocatore
## no: muore e si risveglia. Lo accendono Npc e Zombie.
var ragdoll_on_death := false
## Il fantoccio, quando è morto (null = vivo o senza fantoccio).
var ragdoll: Ragdoll
## L'attimo della morte prima del fantoccio (CharacterCombat._react → begin_death).
var _death_left := 0.0
var _death_bone := &""
var _death_kick := Vector3.ZERO
## Chi trascina un cadavere va più piano (Player.drag_corpse).
var drag_slow := 1.0
## L'andatura dello stato d'animo (MoodRules.gait): scosso più lento, arrabbiato più svelto.
var mood_pace := 1.0

@onready var model: CharacterModel = get_node_or_null("Model")
@onready var collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group(&"character")
	safe_margin = BODY_SAFE_MARGIN
	if agent == null:
		var world := get_node_or_null(^"/root/WorldState")
		agent = world.agent_for(character_id) if world != null else AgentState.create(character_id)
	agent.drop_carried()  # un corpo appena nato non tiene afferrato niente (l'agente può venire dalla scena di prima)
	agent.equipment_changed.connect(_on_equipment_changed)
	_give_starting_items()
	# Se l'AgentState aveva già qualcosa addosso (es. dopo un caricamento), mostralo.
	for slot in AgentState.SLOTS:
		if agent.equipped_in(slot) != null:
			_on_equipment_changed(slot, agent.equipped_in(slot))
	# Copia della forma: accovacciarsi non deve restringere gli altri personaggi.
	if collision.shape is CapsuleShape3D:
		_capsule = collision.shape.duplicate()
		collision.shape = _capsule
		_set_capsule_height(stand_height)


## La gravità di un fotogramma, con il tetto MAX_FALL_SPEED.
func _fall(delta: float) -> void:
	velocity.y = maxf(velocity.y - gravity * delta, -MAX_FALL_SPEED)


func _physics_process(delta: float) -> void:
	if ragdoll_on_death and model != null and is_dead():
		if _death_left > 0.0:
			_death_left -= delta  # l'attimo della morte: la posa, poi il fantoccio
			velocity.x = move_toward(velocity.x, 0.0, braking * delta)
			velocity.z = move_toward(velocity.z, 0.0, braking * delta)
			_fall(delta)
			move_and_slide()
			return
		_ragdoll_tick()
		return
	if seated:
		velocity = Vector3.ZERO
		if model != null:
			model.update_locomotion(0.0, false, true, 0.0, false, activity, activity_prop)
		return
	if _climb.is_active():
		_climb.tick(delta)
		_was_on_floor = false
		if model != null:
			model.update_locomotion(0.0, false, false, 0.0, false, &"", &"")
		return
	var on_floor := is_on_floor()
	if not on_floor:
		_fall(delta)
	_update_crouch()

	var dir := move_input
	dir.y = 0.0
	if dir.length() > 1.0:
		dir = dir.normalized()
	_combat.tick(delta)
	var down := _combat.is_knocked_out()
	if is_busy() or down:
		dir = Vector3.ZERO
	var speed := current_speed()
	if on_floor:
		_ground_speed = speed
	else:
		speed = minf(speed, _ground_speed)
	_combat.breathe(delta, dir.length() > 0.1 and speed >= sprint_speed and on_floor)
	var target := dir * speed
	var accel := acceleration if dir.length() > 0.01 else braking
	if not on_floor:
		accel *= air_control
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)

	if face_movement and dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(turn_speed * delta, 0.0, 1.0))

	_move(on_floor, dir, delta)
	_grab.tick(delta)
	if is_on_floor() and not _was_on_floor:
		landed.emit()
	_was_on_floor = is_on_floor()
	_update_busy(delta)
	_update_house(delta)
	if model != null:
		model.gait = _wound_gait()
		model.update_locomotion(horizontal_speed(), is_crouching, is_on_floor(), velocity.y, wants_sprint, (&"agonia" if is_dying() else &"a_terra") if down else activity, &"" if down else activity_prop)


## Il passo che le ferite impongono (CharacterModel.gait): zoppicare o strisciare.
func _wound_gait() -> StringName:
	var w := wounds()
	if w == null or w.is_empty() or _combat.is_knocked_out():
		return &""
	if not w.can_stand():
		return CharacterModel.GAIT_CRAWL
	if w.limps():
		return &"zoppica_dx" if w.bad_leg() == Wounds.LEG_R else &"zoppica_sx"
	return &""


## Muove il corpo. Chi sta fermo a terra (senza spinta, velocità nulla, nessuno l'ha
## spostato) salta move_and_slide(): con tutto il paese chiuso in casa a tremare, gli
## scontri con i muri di sedici corpi fermi costavano metà del fotogramma. Ogni
## REST_RECHECK secondi ricontrolla lo stesso, se il pavimento sparisse.
func _move(on_floor: bool, dir: Vector3, delta: float) -> void:
	var still := on_floor and dir.length_squared() < 0.0001 and velocity.length_squared() < 0.0001
	if still and global_position == _rest_at and _shove.length_squared() <= 0.0001:
		_rest_check -= delta
		if _rest_check > 0.0:
			return
	move_and_slide()
	_rest_check = REST_RECHECK
	_rest_at = global_position if still else Vector3.INF
	if pushes_npcs and dir.length_squared() > 0.01:
		_push_npcs(dir)
	if _shove.length_squared() > 0.0001:
		_apply_shove(delta)


## Spinge piano gli abitanti contro cui sta camminando, nella direzione del passo.
func _push_npcs(dir: Vector3) -> void:
	for i in get_slide_collision_count():
		var other := get_slide_collision(i).get_collider() as Character
		if other == null or other == self or not other.is_in_group(&"npc"):
			continue
		var away := Vector3(dir.x, 0.0, dir.z).normalized()
		other.shove(away * SHOVE_SPEED)


## Una spinta leggera da fuori: un passo di lato, non un volo. Seduti, a terra o
## morti non si spostano.
func shove(v: Vector3) -> void:
	if seated or is_dead():
		return
	_shove = Vector3(v.x, 0.0, v.z).limit_length(SHOVE_SPEED)


func _apply_shove(delta: float) -> void:
	var keep := velocity
	velocity = _shove
	move_and_slide()
	velocity = keep
	_rest_at = Vector3.INF
	_shove = _shove.move_toward(Vector3.ZERO, SHOVE_FADE * delta)


# --- Fantoccio da morto --------------------------------------------------------

## Da morto: crea il fantoccio la prima volta, poi il corpo segue il bacino (sta a
## terra sotto di lui), così chi lo cerca, lo mira o lo salva lo trova dov'è finito.
func _ragdoll_tick() -> void:
	if ragdoll == null:
		start_ragdoll()
	var hips := ragdoll.hips_position()
	global_position = Vector3(hips.x, hips.y - 0.15, hips.z)


func start_ragdoll() -> void:
	if ragdoll != null or model == null:
		return
	collision.disabled = true  # la capsula non serve più: urtano i pezzi del fantoccio
	ragdoll = Ragdoll.new()
	ragdoll.name = &"Fantoccio"
	add_child(ragdoll)
	ragdoll.build(model, velocity, _death_bone, _death_kick)
	velocity = Vector3.ZERO
	_death_kick = Vector3.ZERO


## Comincia a morire: `anim` (morte_testa, morte_busto…; &"" = subito fantoccio) per
## la sua durata, poi il fantoccio, con la spinta `kick` (m/s) sul pezzo `bone`.
func begin_death(anim: StringName, bone: StringName, kick: Vector3) -> void:
	_death_bone = bone
	_death_kick = kick
	_death_left = 0.0
	if anim != &"" and model != null and model.anim.has_animation(anim):
		_death_left = model.play_action(anim)


## Toglie il fantoccio (il caricamento sposta il corpo): rinasce dov'è il corpo adesso.
func reset_ragdoll() -> void:
	if ragdoll == null:
		return
	ragdoll.queue_free()
	ragdoll = null
	var anim := model.get_node_or_null(^"AnimationPlayer") as AnimationPlayer
	if anim != null:
		anim.active = true
	model.update_locomotion(0.0, false, true, 0.0, false, &"a_terra", &"")


# --- Azioni -----------------------------------------------------------------

## Salta, se è a terra, in piedi e non sta facendo altro. `from_air` = vale
## anche se ha appena lasciato il bordo (tolleranza del giocatore, vedi FeelParams).
func jump(from_air := false) -> bool:
	if not (is_on_floor() or from_air) or is_crouching or is_busy() or is_knocked_out():
		return false
	if not GrabRules.may_run(_grab.carried_definition()):
		return false  # con una sedia in braccio non si salta
	velocity.y = jump_velocity
	jumped.emit()
	return true


## Si aggrappa a una corda (world/corda_campana.gd): vedi CharacterClimb.
func start_climb(rope: BellRope) -> bool:
	if seated or is_busy() or is_knocked_out() or is_grabbing():
		return false
	_climb.start(rope)
	return true


func stop_climb() -> void:
	_climb.stop()


func is_climbing() -> bool:
	return _climb.is_active()


## Raccoglie un oggetto del mondo (chinandosi, se `bends_to_pick_up` e non è già accovacciato). Restituisce false se è troppo
## lontano, già preso da qualcun altro o troppo pesante.
func pick_up(target: Pickup) -> bool:
	if is_busy() or target == null or not is_instance_valid(target) or not target.is_available():
		return false
	if global_position.distance_to(target.global_position) > reach:
		return false
	if not inventory.can_add(target.preview_item()):
		return false
	target.reserve(self)
	_pending_pickup = target
	if face_movement:
		var to := target.global_position - global_position
		if Vector2(to.x, to.z).length() > 0.05:
			rotation.y = atan2(-to.x, -to.z)
	if bends_to_pick_up and not is_crouching:
		_start_action(&"raccogliere", PICK_UP_TIME)
		_grab_left = GRAB_AT / action_speed
	else:
		# niente piegata: chi è accovacciato resta giù, il giocatore prende al volo
		_finish_pick_up()
	return true


## Posa a terra davanti a sé un oggetto dell'inventario (di default quello in
## mano, altrimenti l'ultimo raccolto). Restituisce il nodo creato, o null.
func drop(item: ItemInstance = null) -> Pickup:
	if is_busy():
		return null
	if item == null:
		item = equipped if equipped != null else inventory.last()
	if item == null or item.definition == null or item.definition.scene_path == "" or not inventory.has(item):
		return null
	var scene: PackedScene = load(item.definition.scene_path)
	if scene == null:
		return null
	var node := scene.instantiate() as Pickup
	if node == null:
		push_warning("%s: la scena %s non ha uno script Pickup" % [name, item.definition.scene_path])
		return null
	if not Inventory.transfer(item, inventory, null, character_id, game_hour()):
		node.free()  # es. lo zaino non si toglie se le cose non ci starebbero più
		return null
	node.instance = item
	get_tree().current_scene.add_child(node)
	var forward := -global_transform.basis.z
	var from := global_position + Vector3.UP * 1.0
	var at := from + forward * 0.6
	# davanti a un muro lo si posa al di qua, non dentro o oltre il muro
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, at, 1, [get_rid()]))
	if not wall.is_empty():
		at = (wall["position"] as Vector3) - forward * 0.15
	node.global_position = at
	node.linear_velocity = forward * 1.5 + velocity
	dropped.emit(item)
	return node


## Afferra un oggetto del mondo e lo porta davanti a sé (il giocatore tenendo premuto E;
## regole in GrabRules, gesto in CharacterGrab). Restituisce "" se ci riesce, altrimenti
## il motivo (troppo pesante, qualcuno ci è seduto) o "" se semplicemente non si può.
func grab(target: Pickup) -> String:
	return _grab.grab(target)


## Lascia andare quello che tiene afferrato, posandolo dov'è.
func release_grab() -> void:
	_grab.release()


## Lancia quello che tiene afferrato.
func throw_grabbed() -> void:
	_grab.throw()


func is_grabbing() -> bool:
	return _grab.is_grabbing()


## L'oggetto che tiene afferrato (null = niente).
func grabbed() -> Pickup:
	return _grab.target if _grab.is_grabbing() else null


## Da dove e verso dove tiene le cose afferrate: per un NPC dal petto in avanti;
## il giocatore lo sostituisce con la camera (si tiene quello che si guarda).
func grab_anchor() -> Transform3D:
	return Transform3D(global_basis, global_position + Vector3.UP * 1.4)


## Prende in mano (o indossa) un oggetto dell'inventario; null = svuota lo slot.
## Di default la mano principale. Restituisce false se non si può (es. togliere
## lo zaino quando le cose non ci starebbero più).
func equip(item: ItemInstance, slot: StringName = AgentState.SLOT_MAIN) -> bool:
	return agent != null and agent.equip(item, slot)


## In quale slot è l'oggetto (&"" = solo nell'inventario).
func slot_of(item: ItemInstance) -> StringName:
	return agent.slot_of(item) if agent != null else &""


func _on_equipment_changed(slot: StringName, item: ItemInstance) -> void:
	if model != null:
		var path := item.definition.scene_path if item != null and item.definition != null else ""
		model.set_slot_item(slot, load(path) as PackedScene if path != "" and ResourceLoader.exists(path) else null)
	equipment_changed.emit(slot, item)
	if slot == AgentState.SLOT_MAIN:
		equipped_changed.emit(item)


# --- Serrature (porte, cantine, bauli): i gesti stanno in CharacterLocks --------

## Il gesto giusto sulla serratura di `target` (una porta o un contenitore con
## `lock_id`, o un suo figlio): chiave, scasso o forzatura. Vale per giocatore e
## NPC. Restituisce false se non può fare niente (il motivo arriva con lock_message).
func use_lock(target: Node) -> bool:
	return _lock_actions.use(target)


## Vero se qui vicino c'è un fabbro (un luogo con tag &"fabbro").
func can_copy_keys_here() -> bool:
	return _lock_actions.can_copy_keys_here()


## Fa fare dal fabbro una copia di una chiave che ha addosso. La copia è sua.
func copy_key(original: ItemInstance) -> ItemInstance:
	return _lock_actions.copy_key(original)


## Suggerimento a schermo per la serratura di `target` ("" se non ce l'ha).
func lock_hint(target: Node) -> String:
	return _lock_actions.hint(target)


## Il `lock_id` di un nodo o del primo dei suoi genitori che ce l'ha (&"" se nessuno).
static func lock_id_of(target: Node) -> StringName:
	return CharacterLocks.lock_id_of(target)


## Suono nel mondo (autoload Audio, se c'è: nei test no), sul nodo `holder` o su di sé.
func play_sound(id: StringName, holder: Node = null) -> void:
	var audio := get_node_or_null(^"/root/Audio")
	if audio != null:
		audio.play_at(id, (holder as Node3D).global_position if holder is Node3D else global_position)


func _give_starting_items() -> void:
	var world := get_node_or_null(^"/root/WorldState")
	var registry: ItemRegistry = world.items if world != null else ItemRegistry.new()
	for def in starting_items:
		if def != null:
			Inventory.transfer(registry.create(def, character_id), null, inventory, character_id, game_hour())


# --- Domande sullo stato ----------------------------------------------------

## Vero durante un'azione "una tantum" (raccogliere): non può camminare né saltare.
## Chi può cavalcare dice qui dove vuole andare (mondo) e se va indietro: il corpo del
## cavallo lo chiede a ogni passo. Il giocatore lo legge dai tasti (player.gd).
func ride_input() -> Vector3:
	return Vector3.ZERO


func ride_backwards() -> bool:
	return false


## Comandi bloccati da finestre e dialoghi: solo il giocatore li blocca (player.gd).
func controls_locked() -> bool:
	return false


## Sale in sella a `animal` (che ha già deciso di farsi montare: Animal._mount).
func mount(animal: Node3D) -> void:
	steed = animal
	velocity = Vector3.ZERO
	if collision != null:
		collision.set_deferred(&"disabled", true)


## Scende e si ritrova a `where`.
func dismount(where: Vector3) -> void:
	steed = null
	global_position = where
	velocity = Vector3.ZERO
	if collision != null:
		collision.set_deferred(&"disabled", false)


func is_riding() -> bool:
	return steed != null


func is_busy() -> bool:
	return _busy_left > 0.0


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func current_speed() -> float:
	var w := wounds()
	if w != null and not w.can_stand():
		return Wounds.CRAWL_SPEED * drag_slow  # le gambe non tengono: si trascina a terra
	var hurt := w.speed_factor() if w != null else 1.0
	return _base_speed() * hurt * substance_speed() * GrabRules.speed_factor(_grab.carried_weight()) * drag_slow * mood_pace


## Le ferite per parte del corpo (Wounds), o null se non è un agente.
func wounds() -> Wounds:
	return agent.condition.wounds if agent != null else null


func _base_speed() -> float:
	if is_crouching:
		return crouch_speed
	if _combat.blocking:
		return walk_speed * BlockRules.GUARD_MOVE
	if wants_sprint and _combat.may_sprint() and GrabRules.may_run(_grab.carried_definition()) and (agent == null or agent.condition.wounds.may_run()):
		return sprint_speed
	return walk_speed


## Quanto le sostanze prese lo fanno andare più svelto o più piano (1 = sobrio):
## cocaina ×2, metanfetamina ×3, canapa ×0,5, l'astinenza un po' meno (SubstanceRules, scheda 16).
func substance_speed() -> float:
	if agent == null or (agent.condition.effects.is_empty() and agent.condition.dependence.is_empty()):
		return 1.0
	return SubstanceRules.speed_factor(agent.condition, game_hour())


## Rumore che fa (0..1): servirà alla percezione degli NPC (milestone 3).
func noise_level() -> float:
	var speed := horizontal_speed()
	if speed < 0.1 or not is_on_floor():
		return 0.0
	if is_crouching:
		return 0.2
	return 1.0 if speed > walk_speed * 1.2 else 0.5


# --- Colpi: le mosse stanno in CharacterCombat -----------------------------------

## Tira un pugno da `origin` verso `dir`; restituisce chi ha colpito (null = a vuoto).
## `only`: colpisce solo quel bersaglio. Regole in CombatRules.
func punch(origin: Vector3, dir: Vector3, only: Node = null) -> Node:
	return _combat.punch(origin, dir, only)


## Un colpo con l'arma da corpo a corpo `weapon` (null = pugno), con la sua portata,
## cadenza e danno. Restituisce chi ha colpito.
func strike(origin: Vector3, dir: Vector3, weapon: WeaponData, only: Node = null) -> Node:
	return _combat.strike(origin, dir, weapon, only)


func can_punch() -> bool:
	return _combat.can_punch()


## Guardia (BlockRules): alzarla, saperlo, restare scoperti, il fiato. Stanno in CharacterCombat.
func set_blocking(on: bool) -> void:
	_combat.set_blocking(on)


func is_blocking() -> bool:
	return _combat.blocking


func stagger(seconds: float) -> void:
	_combat.stagger(seconds)


func is_staggered() -> bool:
	return _combat.is_staggered()


## Sta caricando un colpo che arriva tra `seconds`: chi lo guarda può parare.
func announce_swing(seconds: float) -> void:
	_combat.announce_swing(seconds)


## Secondi al colpo che sta caricando (−1 = niente).
func swing_coming() -> float:
	return _combat.swing_coming


## Spende il fiato di un fendente (null = pugno); false = era già senza fiato.
func spend_swing(weapon: WeaponData, charge := 0.0) -> bool:
	return _combat.spend_swing(weapon, charge)


func stamina() -> float:
	return _combat.stamina()


## Unica porta dei colpi su un personaggio (R6): armi del giocatore, pugni, animali.
## `attacker_id` = chi ha colpito (&"" se non si sa).
func take_hit(damage: float, point: Vector3, dir: Vector3, item_id: StringName, attacker_id: StringName = &"") -> void:
	_combat.take_hit(damage, point, dir, item_id, attacker_id)


## A terra, svenuto dopo una rissa (AgentCondition).
func is_knocked_out() -> bool:
	return _combat.is_knocked_out()


## A terra moribondo (lama, arma da fuoco, esplosione): senza soccorso muore.
func is_dying() -> bool:
	return agent != null and agent.condition.is_dying()


## Ha bisogno di soccorso: moribondo, o le gambe non lo reggono (Wounds).
func needs_rescue() -> bool:
	return agent != null and agent.condition.needs_rescue()


func is_dead() -> bool:
	return agent != null and agent.condition.is_dead()


## Soccorre un moribondo (giocatore e NPC, stessa azione): qualche secondo chinato su
## di lui, poi WorldState.rescue(). False se non c'è niente da soccorrere o è occupato.
func rescue(target: Character) -> bool:
	if target == null or not target.needs_rescue() or is_busy() or is_knocked_out():
		return false
	start_long_action(&"armeggiare", CombatRules.RESCUE_SECONDS, func() -> void:
		if is_instance_valid(target) and target.needs_rescue():
			WorldState.rescue(target.character_id, character_id))
	return true


# --- Furti: le mosse stanno in CharacterTheft -----------------------------------

## Prova a prendere `item` dalle tasche di `victim` (un NPC), di nascosto.
## Regole in TheftRules; se va bene l'oggetto passa con Inventory.transfer() (R6).
func steal_from(victim: Node, item: ItemInstance) -> TheftRules.Result:
	return _theft_actions.steal_from(victim, item)


## Prende i soldi dalle tasche di `victim` (regole in TheftRules.attempt_money).
func steal_money(victim: Node) -> TheftRules.Result:
	return _theft_actions.steal_money(victim)


## Gli euro presi con l'ultimo steal_money().
func last_stolen_money() -> int:
	return _theft_actions.last_money


## Ha preso `item` da terra o da un contenitore: se era di un NPC è un furto
## (chi lo vede reagisce, altrimenti il padrone se ne accorgerà: HomeTheft).
func took_item(item: ItemInstance) -> void:
	_theft_actions.took(item)


## Pipì all'aperto (scheda 17): solo fuori dalle case e se scappa. Il gesto dura
## Ordinances.PEE_SECONDS; alla fine il bisogno si svuota e, nell'abitato, chi l'ha visto
## se lo ricorda (WorldOrdinances.peed). Vale per il giocatore e per gli abitanti.
func relieve_outdoors() -> bool:
	if is_busy() or is_indoor or not NeedRules.can_relieve_outdoors(agent):
		return false
	Audio.play_at(&"pipi", global_position + Vector3.UP * 0.6, -10.0, 9.0)
	start_long_action(&"orinare", Ordinances.PEE_SECONDS, func() -> void:
		NeedRules.relieve_outdoors(agent)
		WorldState.ordinance_watch.peed(character_id, global_position, is_indoor))
	return true


## Sorpreso con le mani nelle tasche di `victim` (anche senza aver preso niente).
func caught_stealing(victim: Node) -> void:
	_theft_actions.caught_stealing(victim)


# --- Interni ----------------------------------------------------------------

## Ogni tanto guarda se ha un soffitto sopra (al chiuso) e di chi è la casa.
func _update_house(delta: float) -> void:
	_house_check_left -= delta
	if _house_check_left > 0.0 or not is_inside_tree():
		return
	_house_check_left = 0.3
	var from := global_position + Vector3(0.0, 1.0, 0.0)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, 8.0, 0.0))
	query.exclude = [get_rid()]
	var ceiling := not space.intersect_ray(query).is_empty()
	# sotto una gronda c'è il tetto sopra ma i muri sono da una parte sola: si contano
	var walls := 0
	if ceiling:
		for i in PerceptionRules.WALL_DIRECTIONS:
			var a := TAU * i / PerceptionRules.WALL_DIRECTIONS
			query.to = from + Vector3(cos(a), 0.0, sin(a)) * PerceptionRules.WALL_PROBE
			if not space.intersect_ray(query).is_empty():
				walls += 1
	is_indoor = PerceptionRules.is_indoor(ceiling, walls)
	# "al chiuso" resta com'era (vale anche in miniera, sotto una tettoia, alla fermata);
	# "in casa di qualcuno" invece solo tra i muri di un edificio, non sotto la sua gronda
	# o nell'orto accanto (BuildingZones)
	var in_walls := is_indoor and (WorldState.buildings.is_empty() or WorldState.buildings.building_at(from) != &"")
	current_house = PerceptionRules.house_owner_at(global_position, WorldState.places, in_walls, game_hour())
	if character_id == AgentState.PLAYER_ID:
		WorldState.player_place = WorldState.place_at(global_position, PLAYER_PLACE_RADIUS)
		WorldState.player_position = global_position


func _start_action(action: StringName, base_duration: float) -> void:
	_busy_left = base_duration / action_speed
	_long_action = false
	if model != null:
		model.play_action(action, action_speed)


## Un gesto lungo in loop (armeggiare, forzare): alla fine chiama `then`.
## Lo usano anche gli aiutanti del corpo (CharacterLocks).
func start_long_action(action: StringName, base_duration: float, then: Callable) -> void:
	_start_action(action, base_duration)
	_after_busy = then
	_long_action = true


## Sta facendo un gesto lungo in piedi (chiave, scasso, forzatura), non un raccogliere.
func in_long_action() -> bool:
	return _long_action and is_busy()


func _update_busy(delta: float) -> void:
	if _grab_left >= 0.0:
		_grab_left -= delta
		if _grab_left < 0.0:
			_finish_pick_up()
	if _busy_left > 0.0:
		_busy_left = maxf(_busy_left - delta, 0.0)
		if _busy_left == 0.0 and _after_busy.is_valid():
			var then := _after_busy
			_after_busy = Callable()
			if model != null:
				model.stop_action()
			then.call()


func _finish_pick_up() -> void:
	var target := _pending_pickup
	_pending_pickup = null
	if target == null or not is_instance_valid(target):
		return
	var item := target.preview_item()
	if Inventory.transfer(item, null, inventory, character_id, game_hour()):
		target.queue_free()
		# Uno zaino raccolto si indossa subito, se la schiena è libera.
		if item.definition != null and item.definition.is_backpack() and agent.equipped_in(AgentState.SLOT_BACK) == null:
			equip(item, AgentState.SLOT_BACK)
		picked_up.emit(item)
		took_item(item)
		# un fungo senza patentino è contro l'ordinanza (scheda 17)
		WorldState.ordinance_watch.picked(character_id, item, global_position)
	else:
		target.release()


## Accovacciarsi accorcia la capsula; per rialzarsi serve spazio sopra la testa.
func _update_crouch() -> void:
	# chi non sta più in piedi per le ferite alle gambe resta giù (Wounds.can_stand)
	var want := wants_crouch or (agent != null and not agent.condition.wounds.can_stand())
	if want == is_crouching:
		return
	if want:
		is_crouching = true
		_set_capsule_height(crouch_height)
	elif not test_move(global_transform, Vector3.UP * (stand_height - crouch_height)):
		is_crouching = false
		_set_capsule_height(stand_height)


func _set_capsule_height(h: float) -> void:
	if _capsule == null:
		return
	_capsule.height = h
	collision.position.y = h * 0.5


## Ora di gioco per la storia degli oggetti (0 se l'orologio non c'è, es. nei test).
func game_hour() -> float:
	var clock := get_node_or_null(^"/root/GameClock")
	return clock.time.total_hours if clock != null else 0.0

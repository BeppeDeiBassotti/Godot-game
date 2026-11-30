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
## Esito di un gesto su una serratura, da mostrare a schermo (solo il giocatore lo usa).
signal lock_message(text: String)

## Durata dell'animazione di raccolta (a velocità 1) e momento in cui la mano afferra.
const PICK_UP_TIME := 1.0
const GRAB_AT := 0.45
## Secondi per chiudere o aprire a chiave.
const KEY_TIME := 0.8
## Le copie delle chiavi si fanno vicino a un luogo con questo tag.
const LOCKSMITH_TAG := &"fabbro"
const LOCKSMITH_RADIUS := 6.0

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
## Se vero il corpo si gira da solo verso dove cammina (NPC). Il giocatore gira col mouse.
@export var face_movement := false
@export var turn_speed := 8.0
@export_group("Corpo")
@export var stand_height := 1.8
@export var crouch_height := 1.1
## Moltiplica la velocità delle azioni "una tantum" (raccogliere): il giocatore è più svelto.
@export var action_speed := 1.0
## Distanza massima per raccogliere un oggetto (m).
@export var reach := 2.2

# --- Intenzioni: le scrive il cervello a ogni frame -------------------------
## Direzione in cui vuole camminare (spazio del mondo, lunghezza 0..1).
var move_input := Vector3.ZERO
var wants_sprint := false
var wants_crouch := false
## Animazione dell'attività in corso quando sta fermo (es. &"intagliare"). &"" = nessuna.
var activity: StringName = &""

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

var _busy_left := 0.0      # secondi di azione "una tantum" rimasti
var _grab_left := -1.0     # secondi al momento in cui la mano afferra
var _pending_pickup: Pickup
var _after_busy: Callable  # cosa fare quando finisce un gesto lungo (es. scasso)
var _was_on_floor := true
## Di chi è la casa in cui si trova (&"" = fuori o luogo pubblico) e se è al chiuso:
## si ricavano dalla posizione (R9) e servono alla percezione degli NPC.
var current_house: StringName = &""
var is_indoor := false
var _house_check_left := 0.0
var _capsule: CapsuleShape3D

@onready var model: CharacterModel = get_node_or_null("Model")
@onready var collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group(&"character")
	if agent == null:
		var world := get_node_or_null(^"/root/WorldState")
		agent = world.agent_for(character_id) if world != null else AgentState.create(character_id)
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


func _physics_process(delta: float) -> void:
	var on_floor := is_on_floor()
	if not on_floor:
		velocity.y -= gravity * delta
	_update_crouch()

	var dir := move_input
	dir.y = 0.0
	if dir.length() > 1.0:
		dir = dir.normalized()
	if is_busy():
		dir = Vector3.ZERO
	var target := dir * current_speed()
	var accel := acceleration if on_floor else acceleration * 0.3
	velocity.x = move_toward(velocity.x, target.x, accel * delta)
	velocity.z = move_toward(velocity.z, target.z, accel * delta)

	if face_movement and dir.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(turn_speed * delta, 0.0, 1.0))

	move_and_slide()
	if is_on_floor() and not _was_on_floor:
		landed.emit()
	_was_on_floor = is_on_floor()
	_update_busy(delta)
	_update_house(delta)
	if model != null:
		model.update_locomotion(horizontal_speed(), is_crouching, is_on_floor(), velocity.y, wants_sprint, activity)


# --- Azioni -----------------------------------------------------------------

## Salta, se è a terra, in piedi e non sta facendo altro.
func jump() -> bool:
	if not is_on_floor() or is_crouching or is_busy():
		return false
	velocity.y = jump_velocity
	jumped.emit()
	return true


## Si china e raccoglie un oggetto del mondo. Restituisce false se è troppo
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
	_start_action(&"raccogliere", PICK_UP_TIME)
	_grab_left = GRAB_AT / action_speed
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
	if not Inventory.transfer(item, inventory, null, character_id, _game_hour()):
		node.free()  # es. lo zaino non si toglie se le cose non ci starebbero più
		return null
	node.instance = item
	get_tree().current_scene.add_child(node)
	var forward := -global_transform.basis.z
	node.global_position = global_position + forward * 0.6 + Vector3.UP * 1.0
	node.linear_velocity = forward * 1.5 + velocity
	dropped.emit(item)
	return node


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


# --- Domande sullo stato ----------------------------------------------------

## Vero durante un'azione "una tantum" (raccogliere): non può camminare né saltare.
# --- Serrature (porte, cantine, bauli) ----------------------------------------

## Il gesto giusto sulla serratura di `target` (una porta o un contenitore con
## `lock_id`, o un suo figlio): con la chiave la chiude o la apre; senza chiave,
## se è chiusa, la scassina con un grimaldello in mano o la forza con un
## attrezzo (piccone, accetta, martello...). Vale per giocatore e NPC.
## Restituisce false se non può fare niente (il motivo arriva con lock_message).
func use_lock(target: Node) -> bool:
	var locks := _lock_registry()
	var lock_id := lock_id_of(target)
	if is_busy() or locks == null or lock_id == &"" or not locks.has_lock(lock_id):
		return false
	var def := locks.definition(lock_id)
	var holder := _lock_holder(target)
	if locks.is_broken(lock_id):
		lock_message.emit("La serratura di %s è rotta: non si chiude più." % def.display_name)
		return false
	if locks.can_unlock(agent, lock_id):
		var lock_it := not locks.is_locked(lock_id)
		if lock_it and holder != null and holder.has_method(&"is_open") and holder.call(&"is_open"):
			if holder.has_method(&"close"):
				holder.call(&"close")
		_sound(&"chiave", holder)
		_start_long_action(&"armeggiare", KEY_TIME, _finish_key.bind(lock_id, lock_it))
		return true
	if not locks.is_locked(lock_id):
		lock_message.emit("Non hai la chiave di %s." % def.display_name)
		return false
	var tool := equipped
	if LockRules.pick_skill(tool) > 0.0:
		_sound(&"scasso", holder)
		_start_long_action(&"armeggiare", LockRules.PICK_SECONDS / LockRules.pick_skill(tool), _finish_pick.bind(lock_id, tool, holder))
		return true
	if LockRules.force_power(tool) > 0.0:
		_start_long_action(&"forzare", LockRules.FORCE_SECONDS / LockRules.force_power(tool), _finish_force.bind(lock_id, tool, holder))
		return true
	_sound(&"porta_bloccata", holder)
	var what := def.display_name
	lock_message.emit("%s è chiusa a chiave. Serve la chiave, un grimaldello in mano o un attrezzo per forzarla." % (what.left(1).to_upper() + what.substr(1)))
	return false


## Vero se qui vicino c'è un fabbro (un luogo con tag &"fabbro").
func can_copy_keys_here() -> bool:
	var world := get_node_or_null(^"/root/WorldState")
	return world != null and world.place_with_tag_near(global_position, LOCKSMITH_TAG, LOCKSMITH_RADIUS) != null


## Fa fare dal fabbro una copia di una chiave che ha addosso. La copia è sua.
func copy_key(original: ItemInstance) -> ItemInstance:
	if original == null or not inventory.has(original) or not can_copy_keys_here():
		return null
	var world := get_node_or_null(^"/root/WorldState")
	var copy := LockRules.copy_key(original, world.items, character_id)
	if copy == null or not Inventory.transfer(copy, null, inventory, character_id, _game_hour()):
		return null
	lock_message.emit("Il fabbro ti ha fatto una copia: %s." % original.display_name)
	return copy


## Suggerimento a schermo per la serratura di `target` ("" se non ce l'ha).
func lock_hint(target: Node) -> String:
	var locks := _lock_registry()
	var lock_id := lock_id_of(target)
	if locks == null or lock_id == &"" or not locks.has_lock(lock_id):
		return ""
	if locks.is_broken(lock_id):
		return "serratura rotta"
	if locks.can_unlock(agent, lock_id):
		return "F: apri con la chiave" if locks.is_locked(lock_id) else "F: chiudi a chiave"
	if not locks.is_locked(lock_id):
		return ""
	if LockRules.pick_skill(equipped) > 0.0:
		return "chiusa a chiave  ·  F: scassina"
	if LockRules.force_power(equipped) > 0.0:
		return "chiusa a chiave  ·  F: forza (rumoroso)"
	return "chiusa a chiave"


## Il `lock_id` di un nodo o del primo dei suoi genitori che ce l'ha (&"" se nessuno).
static func lock_id_of(target: Node) -> StringName:
	var holder := _lock_holder(target)
	return StringName(holder.get(&"lock_id")) if holder != null else &""


static func _lock_holder(target: Node) -> Node:
	var n := target
	for i in 4:
		if n == null:
			return null
		var v: Variant = n.get(&"lock_id")
		if v != null and StringName(v) != &"":
			return n
		n = n.get_parent()
	return null


func _finish_key(lock_id: StringName, lock_it: bool) -> void:
	var locks := _lock_registry()
	if locks.set_locked(lock_id, lock_it):
		lock_message.emit(("Hai chiuso a chiave %s." if lock_it else "Hai aperto %s.") % locks.definition(lock_id).display_name)


func _finish_pick(lock_id: StringName, tool: ItemInstance, holder: Node) -> void:
	var locks := _lock_registry()
	var world := get_node_or_null(^"/root/WorldState")
	var result := LockRules.try_pick(locks, lock_id, tool, world.rng if world != null else RandomNumberGenerator.new())
	_noise(LockRules.PICK_NOISE_RADIUS, &"scasso", &"picked_lock", lock_id, holder)
	if result["ok"]:
		lock_message.emit("Click. Hai aperto %s." % locks.definition(lock_id).display_name)
	elif result["tool_broken"]:
		Inventory.consume(tool, inventory, character_id, _game_hour())
		lock_message.emit("Il %s si è spezzato." % tool.display_name.to_lower())
	else:
		lock_message.emit("Niente da fare, la serratura resiste. Riprova.")


func _finish_force(lock_id: StringName, tool: ItemInstance, holder: Node) -> void:
	var locks := _lock_registry()
	if LockRules.force(locks, lock_id, tool):
		# TODO(milestone 4): un suono dedicato allo scasso con un attrezzo.
		_sound(&"scasso", holder)
		_sound(&"porta_apri", holder)
		_noise(LockRules.FORCE_NOISE_RADIUS, &"forzare", &"forced_lock", lock_id, holder)
		lock_message.emit("Hai sfondato %s. Il rumore si è sentito lontano." % locks.definition(lock_id).display_name)


## Un rumore sentito dagli NPC vicini: chi lo sente non sa chi è stato.
## TODO(milestone 3): con la percezione, chi vede la scena saprà chi è stato.
func _noise(radius: float, kind: StringName, verb: StringName, lock_id: StringName, holder: Node) -> void:
	var world := get_node_or_null(^"/root/WorldState")
	var bus := get_node_or_null(^"/root/RumorBus")
	if world == null or bus == null:
		return
	var pos: Vector3 = (holder as Node3D).global_position if holder is Node3D else global_position
	var place: StringName = world.locks.definition(lock_id).place_id
	var fact: Memory = bus.make_fact(LockRules.SOMEONE, verb, lock_id, place, -40.0 if verb == &"forced_lock" else -15.0)
	world.make_noise(pos, radius, kind, fact)


## Suono nel mondo (autoload Audio, se c'è: nei test no).
func _sound(id: StringName, holder: Node) -> void:
	var audio := get_node_or_null(^"/root/Audio")
	if audio != null:
		audio.play_at(id, (holder as Node3D).global_position if holder is Node3D else global_position)


func _lock_registry() -> LockRegistry:
	var world := get_node_or_null(^"/root/WorldState")
	return world.locks if world != null else null


func _give_starting_items() -> void:
	var world := get_node_or_null(^"/root/WorldState")
	var registry: ItemRegistry = world.items if world != null else ItemRegistry.new()
	for def in starting_items:
		if def != null:
			Inventory.transfer(registry.create(def, character_id), null, inventory, character_id, _game_hour())


func is_busy() -> bool:
	return _busy_left > 0.0


func horizontal_speed() -> float:
	return Vector2(velocity.x, velocity.z).length()


func current_speed() -> float:
	if is_crouching:
		return crouch_speed
	if wants_sprint:
		return sprint_speed
	return walk_speed


## Rumore che fa (0..1): servirà alla percezione degli NPC (milestone 3).
func noise_level() -> float:
	var speed := horizontal_speed()
	if speed < 0.1 or not is_on_floor():
		return 0.0
	if is_crouching:
		return 0.2
	return 1.0 if speed > walk_speed * 1.2 else 0.5


## Prova a prendere `item` dalle tasche di `victim` (un NPC), di nascosto.
## Le regole sono in TheftRules (accovacciato, non visto, non "sa che sei in casa");
## se va bene l'oggetto passa con Inventory.transfer() (R6), se ti scopre il fatto
## diventa un ricordo suo e di chi ti sta vedendo (RumorBus.report()).
func steal_from(victim: Node, item: ItemInstance) -> TheftRules.Result:
	var mind: NpcMind = victim.get(&"mind") if victim != null else null
	if mind == null or mind.agent == null:
		return TheftRules.Result.NOT_THERE
	var result := TheftRules.attempt(mind, character_id, is_crouching, item, _game_hour(), WorldState.rng)
	if result == TheftRules.Result.OK:
		if not Inventory.transfer(item, mind.agent.inventory, inventory, character_id, _game_hour()):
			mind.stolen_items.erase(item.uid)
			return TheftRules.Result.NOT_THERE
		picked_up.emit(item)
	elif result == TheftRules.Result.CAUGHT:
		_report_theft(victim, mind, item.item_id)
	return result


## Sorpreso con le mani nelle tasche di `victim` (anche senza aver preso niente).
func caught_stealing(victim: Node) -> void:
	var mind: NpcMind = victim.get(&"mind") if victim != null else null
	if mind == null:
		return
	TheftRules.caught(mind, character_id)
	_report_theft(victim, mind, &"")


func _report_theft(victim: Node, mind: NpcMind, _item_id: StringName) -> void:
	var witnesses: Array[StringName] = [mind.npc_id]
	for other: NpcMind in WorldState.minds.values():
		var aw: Awareness = other.awareness.get(character_id)
		if other != mind and aw != null and aw.detected:
			witnesses.append(other.npc_id)
	var place: StringName = WorldState.npc_places.get(mind.npc_id, &"")
	var fact := RumorBus.make_fact(character_id, &"stole_from", mind.npc_id, place, -60.0)
	# TODO(milestone 4): ricordare anche quale oggetto (Memory ha un solo "object").
	RumorBus.report(fact, witnesses)
	if victim.has_method("on_caught_stealing"):
		victim.on_caught_stealing(self)


# --- Interni ----------------------------------------------------------------

## Ogni tanto guarda se ha un soffitto sopra (al chiuso) e di chi è la casa.
func _update_house(delta: float) -> void:
	_house_check_left -= delta
	if _house_check_left > 0.0 or not is_inside_tree():
		return
	_house_check_left = 0.3
	var from := global_position + Vector3(0.0, 1.0, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, from + Vector3(0.0, 8.0, 0.0))
	query.exclude = [get_rid()]
	is_indoor = not get_world_3d().direct_space_state.intersect_ray(query).is_empty()
	current_house = PerceptionRules.house_owner_at(global_position, WorldState.places, is_indoor)


func _start_action(action: StringName, base_duration: float) -> void:
	_busy_left = base_duration / action_speed
	if model != null:
		model.play_action(action, action_speed)


## Un gesto lungo in loop (armeggiare, forzare): alla fine chiama `then`.
func _start_long_action(action: StringName, base_duration: float, then: Callable) -> void:
	_start_action(action, base_duration)
	_after_busy = then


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
	if Inventory.transfer(item, null, inventory, character_id, _game_hour()):
		target.queue_free()
		# Uno zaino raccolto si indossa subito, se la schiena è libera.
		if item.definition != null and item.definition.is_backpack() and agent.equipped_in(AgentState.SLOT_BACK) == null:
			equip(item, AgentState.SLOT_BACK)
		picked_up.emit(item)
	else:
		target.release()


## Accovacciarsi accorcia la capsula; per rialzarsi serve spazio sopra la testa.
func _update_crouch() -> void:
	if wants_crouch == is_crouching:
		return
	if wants_crouch:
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
func _game_hour() -> float:
	var clock := get_node_or_null(^"/root/GameClock")
	return clock.time.total_hours if clock != null else 0.0

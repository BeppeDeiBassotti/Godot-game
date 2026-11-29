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

## Durata dell'animazione di raccolta (a velocità 1) e momento in cui la mano afferra.
const PICK_UP_TIME := 1.0
const GRAB_AT := 0.45

## Chi è: &"player" (AgentState.PLAYER_ID), &"ernesto", ...
@export var character_id: StringName = AgentState.PLAYER_ID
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
var _was_on_floor := true
var _capsule: CapsuleShape3D

@onready var model: CharacterModel = get_node_or_null("Model")
@onready var collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	add_to_group(&"character")
	if agent == null:
		var world := get_node_or_null(^"/root/WorldState")
		agent = world.agent_for(character_id) if world != null else AgentState.create(character_id)
	agent.equipment_changed.connect(_on_equipment_changed)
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


# --- Interni ----------------------------------------------------------------

func _start_action(action: StringName, base_duration: float) -> void:
	_busy_left = base_duration / action_speed
	if model != null:
		model.play_action(action, action_speed)


func _update_busy(delta: float) -> void:
	if _grab_left >= 0.0:
		_grab_left -= delta
		if _grab_left < 0.0:
			_finish_pick_up()
	if _busy_left > 0.0:
		_busy_left = maxf(_busy_left - delta, 0.0)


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

class_name Pickup
extends RigidBody3D
## Un oggetto del mondo che chiunque (giocatore o NPC) può raccogliere.
## Una scena oggetto = RigidBody3D con questo script + CollisionShape3D + mesh,
## con `definition` che punta al suo tipo in data/items/*.tres.
## Il giocatore lo raccoglie premendo E; un NPC con Character.pick_up().
## Tenendo premuto E lo si afferra e lo si porta davanti a sé (Character.grab(),
## regole in GrabRules); gli oggetti ingombranti (sedie, casse) si possono solo spostare.

## Il tipo di oggetto (nome, peso, scena): data/items/mela.tres, ...
@export var definition: ItemDefinition
## Proprietario legittimo (&"" = di nessuno). Prenderlo non lo rende tuo.
@export var owner_id: StringName = &""

## L'oggetto "vero" (con id e storia). Creato la prima volta che serve, oppure
## già presente se l'oggetto era stato raccolto e poi posato.
var instance: ItemInstance
var _reserved_by: Node

## Strato di collisione degli oggetti raccoglibili (il 3). I personaggi non lo hanno
## nella maschera: un oggetto per terra non ferma chi cammina, che lo sposta col piede.
const ITEM_LAYER := 4
## Margine sopra la superficie dove si rimette un oggetto che l'ha attraversata.
const LIFT := 0.12
## Metri sotto l'ultimo punto dove stava fermo oltre i quali un oggetto è caduto
## fuori dal mondo e torna lì.
const FELL_OUT := 15.0
## Sotto questa velocità (m/s) un oggetto conta come fermo.
const AT_REST := 0.2
## Secondi da fermo dopo i quali un mobile (oggetto ingombrante) si blocca dov'è.
const STILL_TO_FREEZE := 0.6
## Un oggetto poggia su un altro (free_above) se il suo fondo sta al più tanto sopra la
## cima dell'altro, o tanto sotto (la frutta dentro il bordo della cassetta); si guarda
## solo entro NEAR_ABOVE metri.
const RESTS_ON := 0.05
const SINKS_IN := 0.08
const NEAR_ABOVE := 1.5

## Dove era il centro al passo di fisica prima e dove è stato fermo l'ultima volta:
## i piccoli oggetti, con la fisica di Godot, a volte passano attraverso il terreno
## (una maglia di triangoli) e finiscono sotto la mappa. Qui li si riprende.
var _prev := Vector3.INF
var _rest := Vector3.INF

## Chi lo tiene afferrato adesso (null = nessuno): CharacterGrab.
var holder: Node
## Il suo posto: dove stava all'inizio della partita (o al caricamento). Se è roba
## d'altri, portarlo lontano da qui è prenderlo (GrabRules.is_taken_away).
var home_position := Vector3.INF
## Di chi è la casa in cui sta il suo posto (&"" = fuori o non si sa ancora): lo
## annota chi lo afferra la prima volta, dalla casa in cui si trova.
var home_house: StringName = &""
var home_house_known := false
var _still_for := 0.0
## Una cosa che cade e batte per terra fa un piccolo rumore: chi è lì vicino si volta
## (Reflex, stimolo `caduta`). Conta lo scossone: la velocità che cambia di colpo di più
## di IMPACT_SPEED m/s da un passo all'altro (anche se rimbalza o rotola via su un pendio,
## dove la velocità non cala quasi); al massimo una volta al secondo.
const IMPACT_SPEED := 1.8
const IMPACT_RADIUS := 6.0
var _last_velocity := Vector3.ZERO
var _impact_quiet := 0.0


var item_id: StringName:
	get:
		return definition.id if definition != null else &""

var display_name: String:
	get:
		# il nome come lo vede il giocatore: un fungo senza la guida è "Fungo sconosciuto"
		return MushroomLore.shown_name(definition, WorldState.player_knowledge) if definition != null else String(name)


func _ready() -> void:
	add_to_group(&"pickup")
	collision_layer = ITEM_LAYER
	collision_mask = 1 | ITEM_LAYER  # mondo, personaggi e altri oggetti
	# Scene condivise (es. chiave.tscn) prendono il tipo dall'oggetto posato.
	if definition == null and instance != null:
		definition = instance.definition
	if definition == null:
		push_warning("%s: Pickup senza ItemDefinition" % name)


func _physics_process(delta: float) -> void:
	if freeze or not is_inside_tree():
		return
	if home_position == Vector3.INF:
		home_position = global_position
	if holder != null:
		_prev = center()  # lo guida chi lo tiene (CharacterGrab)
		return
	_impact_quiet -= delta
	# (andava già forte: un lancio che parte da fermo non è un urto)
	if _last_velocity.length() > IMPACT_SPEED and (linear_velocity - _last_velocity).length() > IMPACT_SPEED and _impact_quiet <= 0.0:
		_impact_quiet = 1.0
		WorldState.noise_made.emit(global_position, IMPACT_RADIUS, &"caduta")
	_last_velocity = linear_velocity
	# un mobile (sedia, cassa) fermo resta fermo: chi ci passa attraverso non lo spinge
	# via e chi ci si siede lo trova dove l'ha lasciato. Si sblocca quando lo si afferra.
	if definition != null and definition.is_bulky():
		# fermo (o quasi: sul terreno a triangoli un mobile può tremolare senza addormentarsi) per un po'
		var still := sleeping or (linear_velocity.length() < AT_REST and angular_velocity.length() < AT_REST * 2.0)
		_still_for = _still_for + delta if still else 0.0
		if _still_for >= STILL_TO_FREEZE:
			freeze = true
			_still_for = 0.0
			return
	# si guarda il centro della forma: l'origine di un mobile sta a terra, sotto le gambe
	var pos := center()
	if _rest == Vector3.INF or (sleeping or linear_velocity.length() < AT_REST) and pos.y >= _rest.y - 1.0:
		_rest = pos
	if not sleeping and _prev != Vector3.INF:
		var motion := pos - _prev
		if motion.length_squared() > 0.000001:
			var query := PhysicsRayQueryParameters3D.create(_prev, pos, 1, [get_rid()])
			var hit := get_world_3d().direct_space_state.intersect_ray(query)
			# il centro ha attraversato una superficie dal suo lato di fuori
			if not hit.is_empty() and (hit["normal"] as Vector3).dot(motion) < 0.0:
				_put_back((hit["position"] as Vector3) + (hit["normal"] as Vector3) * LIFT)
				return
	if pos.y < _rest.y - FELL_OUT:
		_put_back(_rest + Vector3.UP * LIFT)
		return
	_prev = pos


## Rimette il centro della forma in `at`.
func _put_back(at: Vector3) -> void:
	global_position += at - center()
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	_prev = at


## La sua scatola nel mondo (quanto occupa adesso).
func world_box() -> AABB:
	var col := get_node_or_null(^"Collisione") as CollisionShape3D
	if col == null or not (col.shape is BoxShape3D):
		return AABB(center() - Vector3.ONE * 0.05, Vector3.ONE * 0.1)
	var size := (col.shape as BoxShape3D).size
	return col.global_transform * AABB(-size / 2.0, size)


## Chi lo porta via toglie l'appoggio a quello che ci sta sopra: gli oggetti fermi
## (`freeze`) posati qui si sbloccano, e così quelli sopra di loro. Senza, tolto il libro
## in fondo alla pila gli altri resterebbero sospesi a mezz'aria.
func free_above() -> void:
	var mine := world_box()
	for node in get_tree().get_nodes_in_group(&"pickup"):
		var p := node as Pickup
		if p == null or p == self or not p.freeze or p.is_queued_for_deletion() \
				or p.global_position.distance_squared_to(global_position) > NEAR_ABOVE * NEAR_ABOVE:
			continue
		var other := p.world_box()
		var gap := other.position.y - mine.end.y
		if gap < -SINKS_IN or gap > RESTS_ON or other.position.x > mine.end.x or other.end.x < mine.position.x \
				or other.position.z > mine.end.z or other.end.z < mine.position.z:
			continue
		p.freeze = false
		p.sleeping = false
		p.free_above()


## Chiamato dal giocatore quando preme E guardandolo (un tocco: tenuto premuto è
## Character.grab()). Una cosa ingombrante non va in tasca: lo dice e basta.
func interact(who: Node) -> void:
	if not who is Character:
		return
	if not GrabRules.can_pocket(definition):
		(who as Character).lock_message.emit(GrabRules.LINES[&"ingombrante"])
		return
	(who as Character).pick_up(self)


## Testo per il suggerimento a schermo.
func interaction_hint() -> String:
	if is_held():
		return "E: lascia · Clic: lancia"
	if not GrabRules.can_pocket(definition):
		return "Tieni E: sposta %s" % display_name
	return "E: raccogli %s · Tieni E: afferra" % display_name


## Vero se nessuno lo sta già raccogliendo o tenendo in mano.
func is_available() -> bool:
	return definition != null and (_reserved_by == null or not is_instance_valid(_reserved_by)) and not is_held()


## Vero se qualcuno lo tiene afferrato.
func is_held() -> bool:
	return holder != null and is_instance_valid(holder)


## Vero se qualcuno ci è seduto sopra (una sedia con il suo Seat occupato).
func has_sitter() -> bool:
	for child in get_children():
		if child is Seat and (child as Seat).has_occupant():
			return true
	return false


## Il punto in mezzo all'oggetto (il centro della sua forma), nel mondo.
func center() -> Vector3:
	var shape := get_node_or_null(^"Collisione") as Node3D
	return shape.global_position if shape != null else global_position


## Comincia a essere tenuto da `by` (CharacterGrab): niente gravità, niente urti con
## chi lo tiene, mai addormentato.
func start_hold(by: Node) -> void:
	if home_position == Vector3.INF:
		home_position = global_position
	free_above()
	holder = by
	freeze = false
	gravity_scale = 0.0
	can_sleep = false
	sleeping = false
	if by is PhysicsBody3D:
		add_collision_exception_with(by)


## Lasciato andare: torna a cadere e, se è un mobile, a fermarsi dove resta.
func end_hold() -> void:
	if holder is PhysicsBody3D and is_instance_valid(holder):
		remove_collision_exception_with(holder)
	holder = null
	gravity_scale = 1.0
	can_sleep = true
	_rest = center()


func reserve(by: Node) -> void:
	_reserved_by = by


func release() -> void:
	_reserved_by = null


## L'ItemInstance che finirà nell'inventario. L'id lo assegna il registro
## degli oggetti di WorldState, così resta stabile nei salvataggi.
func preview_item() -> ItemInstance:
	if instance == null:
		var world := get_node_or_null(^"/root/WorldState")
		var registry: ItemRegistry = world.items if world != null else ItemRegistry.new()
		instance = registry.create(definition, owner_id)
	return instance

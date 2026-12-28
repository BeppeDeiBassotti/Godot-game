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
## Una cosa grossa al suo posto (una botte, una balla, i ciocchi di una catasta): finché
## nessuno la tocca ferma chi cammina, come un mobile. Appena la si muove torna un oggetto
## come gli altri, che i corpi attraversano: così nessuno chiude una porta con una botte.
@export var solid := false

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
## Da lontano un oggetto non si disegna: metri per litro di volume, da VIEW_MIN a VIEW_MAX.
## Sono più di mille: una candela a cento metri costa come una casa e non si vede.
const VIEW_PER_LITRE := 3.0
const VIEW_MIN := 35.0
const VIEW_MAX := 140.0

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
	collision_layer = ITEM_LAYER | (1 if solid else 0)
	collision_mask = 1 | ITEM_LAYER  # mondo, personaggi e altri oggetti
	# Scene condivise (es. chiave.tscn) prendono il tipo dall'oggetto posato.
	if definition == null and instance != null:
		definition = instance.definition
	if definition == null:
		push_warning("%s: Pickup senza ItemDefinition" % name)
		return
	var view := clampf(ItemSize.volume(definition) * VIEW_PER_LITRE, VIEW_MIN, VIEW_MAX)
	for mesh: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		mesh.visibility_range_end = view
	Flame.attach(self, instance, true)  # posata (o caricata) accesa


## Una candela: con L si accende e si spegne dov'è, senza prenderla.
func is_candle() -> bool:
	return definition != null and definition.has_tag(FireRules.CANDLE)


func is_lit() -> bool:
	return instance != null and FireRules.is_lit(instance, GameClock.time.total_hours)


## Accende o spegne la candela posata; dice cosa è successo.
func toggle_flame(by: AgentState, lantern_lit: bool) -> String:
	var now: float = GameClock.time.total_hours
	if is_lit():
		FireRules.put_out(instance, now)
		return "Candela spenta."
	if global_basis.y.normalized().y < Flame.UPRIGHT:
		return "È rovesciata: tieni premuto E e rimettila dritta."
	var text := FireRules.light(by, preview_item(), now, false, lantern_lit)
	Flame.attach(self, instance, true)
	return text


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


## La sua scatola (quanto occupa adesso) vista da `frame`.
func box_in(frame: Transform3D) -> AABB:
	for child in get_children():
		var col := child as CollisionShape3D
		if col != null and col.shape != null:
			return frame.affine_inverse() * col.global_transform * col.shape.get_debug_mesh().get_aabb()
	return frame.affine_inverse() * AABB(center() - Vector3.ONE * 0.05, Vector3.ONE * 0.1)


## Chi lo porta via toglie l'appoggio a quello che ci sta sopra: gli oggetti fermi
## (`freeze`) posati qui si sbloccano, e così quelli sopra di loro. Senza, tolto il libro
## in fondo alla pila gli altri resterebbero sospesi a mezz'aria. Le scatole si confrontano
## girate come questo oggetto: in una catasta di traverso i ciocchi accanto restano fermi.
func free_above() -> void:
	var frame := Transform3D(Basis(Vector3.UP, global_rotation.y), global_position)
	var mine := box_in(frame)
	for node in get_tree().get_nodes_in_group(&"pickup"):
		var p := node as Pickup
		if p == null or p == self or not p.freeze or p.is_queued_for_deletion() \
				or p.global_position.distance_squared_to(global_position) > NEAR_ABOVE * NEAR_ABOVE:
			continue
		var other := p.box_in(frame)
		var gap := other.position.y - mine.end.y
		if gap < -SINKS_IN or gap > RESTS_ON or other.position.x > mine.end.x or other.end.x < mine.position.x \
				or other.position.z > mine.end.z or other.end.z < mine.position.z:
			continue
		p.loosen()
		p.free_above()


## Smette di stare fermo al suo posto: da qui in poi cade, rotola e non ferma chi passa.
func loosen() -> void:
	freeze = false
	sleeping = false
	solid = false
	collision_layer = ITEM_LAYER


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
	var text := "E: raccogli %s · Tieni E: afferra" % display_name
	if is_candle():
		text += " · L: spegni" if is_lit() else " · L: accendi"
	return text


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
	loosen()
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

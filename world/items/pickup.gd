class_name Pickup
extends RigidBody3D
## Un oggetto del mondo che chiunque (giocatore o NPC) può raccogliere.
## Una scena oggetto = RigidBody3D con questo script + CollisionShape3D + mesh,
## con `definition` che punta al suo tipo in data/items/*.tres.
## Il giocatore lo raccoglie premendo E; un NPC con Character.pick_up().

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


var item_id: StringName:
	get:
		return definition.id if definition != null else &""

var display_name: String:
	get:
		return definition.display_name if definition != null else String(name)


func _ready() -> void:
	add_to_group(&"pickup")
	collision_layer = ITEM_LAYER
	collision_mask = 1 | ITEM_LAYER  # mondo, personaggi e altri oggetti
	# Scene condivise (es. chiave.tscn) prendono il tipo dall'oggetto posato.
	if definition == null and instance != null:
		definition = instance.definition
	if definition == null:
		push_warning("%s: Pickup senza ItemDefinition" % name)


## Chiamato dal giocatore quando preme E guardandolo.
func interact(who: Node) -> void:
	if who is Character:
		(who as Character).pick_up(self)


## Testo per il suggerimento a schermo.
func interaction_hint() -> String:
	return "E: raccogli %s" % display_name


## Vero se nessuno lo sta già raccogliendo.
func is_available() -> bool:
	return definition != null and (_reserved_by == null or not is_instance_valid(_reserved_by))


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

class_name Pickup
extends RigidBody3D
## Un oggetto del mondo che chiunque (giocatore o NPC) può raccogliere.
## Una scena oggetto = RigidBody3D con questo script + CollisionShape3D + mesh.
## Il giocatore lo raccoglie premendo E; un NPC con Character.pick_up().

## Tipo di oggetto, in italiano minuscolo: &"mela", &"legna", &"martello", ...
@export var item_id: StringName
@export var display_name: String
## Peso in kg.
@export var weight: float = 0.5
## Proprietario legittimo (&"" = di nessuno). Prenderlo non lo rende tuo.
@export var owner_id: StringName = &""

## L'oggetto "vero" (con la sua storia), se era già stato raccolto e poi posato.
var instance: ItemInstance
var _reserved_by: Node


func _ready() -> void:
	add_to_group(&"pickup")


## Chiamato dal giocatore quando preme E guardandolo.
func interact(who: Node) -> void:
	if who is Character:
		(who as Character).pick_up(self)


## Testo per il suggerimento a schermo.
func interaction_hint() -> String:
	return "E: raccogli %s" % display_name


## Vero se nessuno lo sta già raccogliendo.
func is_available() -> bool:
	return _reserved_by == null or not is_instance_valid(_reserved_by)


func reserve(by: Node) -> void:
	_reserved_by = by


func release() -> void:
	_reserved_by = null


## L'ItemInstance che finirà nell'inventario (creata la prima volta).
func preview_item() -> ItemInstance:
	if instance == null:
		instance = ItemInstance.create(item_id, display_name, weight, owner_id, scene_file_path)
	return instance

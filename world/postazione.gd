class_name Workstation
extends Marker3D
## Postazione di un'attività: davanti ai fornelli, dietro il banco, al tavolo delle carte,
## sullo sgabello della stalla, dietro l'altare, alla corda della campana...
## Generata da tools/modelli/genera_paese.py (nodo "Postazioni" di paese.tscn) dai
## punti["postazioni"] degli edifici. L'origine è sul pavimento dove sta chi lavora;
## −Z locale = dove guarda (verso il fornello, la mucca, i banchi della chiesa).
## Tipi: cucina, dietro_banco, carte, mungere, altare, campana.

## Che attività ci si fa (&"cucina").
@export var kind: StringName
## Il luogo a cui appartiene (&"osteria", &"casa_rosa", &"stalla").
@export var place_id: StringName

## Chi la occupa adesso (null = libera).
var occupant: Node3D


func _ready() -> void:
	add_to_group(&"postazioni")
	# quelle all'aperto fanno "cortile" della casa a cui appartengono (YardRules)
	# (senza nominare l'autoload: lo script si carica anche nei test, senza il paese)
	var world := get_node_or_null(^"/root/WorldState")
	if world != null:
		world.get("buildings").call("add_spot", place_id, global_position)


func is_free() -> bool:
	return occupant == null or not is_instance_valid(occupant)


## La postazione libera di tipo `kind` più vicina a `pos` nel luogo `place` (entro
## `radius` metri), o null. `place` vuoto = in qualunque luogo.
static func nearest_free(tree: SceneTree, pos: Vector3, p_kind: StringName, place: StringName = &"", radius: float = 30.0) -> Workstation:
	var best: Workstation = null
	var best_d := radius
	for node in tree.get_nodes_in_group(&"postazioni"):
		var w := node as Workstation
		if w == null or w.kind != p_kind or not w.is_free() or (place != &"" and w.place_id != place):
			continue
		var d := w.global_position.distance_to(pos)
		if d < best_d:
			best_d = d
			best = w
	return best

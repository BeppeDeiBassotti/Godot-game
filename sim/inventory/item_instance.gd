class_name ItemInstance
extends RefCounted
## Un oggetto preciso del mondo (questa mela, non "le mele"): ha un'identità,
## un proprietario legittimo, uno stato e una storia di passaggi di mano.
## La storia servirà alla percezione (furti, prestiti) e alle voci.

static var _next_uid: int = 1

## Identificatore unico della singola istanza.
var uid: int
## Tipo di oggetto: &"mela", &"legna", ...
var item_id: StringName
var display_name: String
## Peso in kg.
var weight: float = 0.5
## Proprietario legittimo (&"" = di nessuno). Non cambia quando qualcuno lo raccoglie.
var owner_id: StringName = &""
## Stato di conservazione 0..100.
var condition: float = 100.0
## Scena da usare per rimettere l'oggetto nel mondo (posarlo, lanciarlo).
var scene_path: String = ""
## Passaggi di mano: {"by": chi, "from": da chi/dove, "to": a chi, "hour": ora di gioco}.
var history: Array[Dictionary] = []


static func create(p_item_id: StringName, p_display_name: String, p_weight: float, p_owner_id: StringName = &"", p_scene_path: String = "") -> ItemInstance:
	var item := ItemInstance.new()
	item.uid = _next_uid
	_next_uid += 1
	item.item_id = p_item_id
	item.display_name = p_display_name
	item.weight = p_weight
	item.owner_id = p_owner_id
	item.scene_path = p_scene_path
	return item


## Chi ha avuto in mano l'oggetto per ultimo (&"" se non è mai stato raccolto).
func last_holder() -> StringName:
	if history.is_empty():
		return &""
	return history[-1]["to"]

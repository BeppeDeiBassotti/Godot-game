class_name ItemInstance
extends RefCounted
## Un oggetto preciso del mondo (questa mela, non "le mele"): ha un'identità,
## un proprietario legittimo, uno stato e una storia di passaggi di mano.
## Nome, peso e scena NON sono copiati qui: stanno nel suo tipo (ItemDefinition).
## Gli id li assegna ItemRegistry (WorldState.items), non crearli a mano nel gioco.

## Identificatore unico e stabile della singola istanza.
var uid: int
## Il tipo (modello condiviso, sola lettura).
var definition: ItemDefinition
## Proprietario legittimo (&"" = di nessuno). Non cambia quando qualcuno lo raccoglie.
var owner_id: StringName = &""
## Stato di conservazione 0..100.
var condition: float = 100.0
## Passaggi di mano: {"by": chi, "from": da chi/dove, "to": a chi, "hour": ora di gioco}.
var history: Array[Dictionary] = []


static func create(p_definition: ItemDefinition, p_uid: int, p_owner_id: StringName = &"") -> ItemInstance:
	var item := ItemInstance.new()
	item.definition = p_definition
	item.uid = p_uid
	item.owner_id = p_owner_id
	return item


var item_id: StringName:
	get:
		return definition.id if definition != null else &""

var display_name: String:
	get:
		return definition.display_name if definition != null else "?"

var weight: float:
	get:
		return definition.weight if definition != null else 0.0


## Chi ha avuto in mano l'oggetto per ultimo (&"" se non è mai stato raccolto).
func last_holder() -> StringName:
	if history.is_empty():
		return &""
	return history[-1]["to"]


## Per il salvataggio: il tipo è indicato per id (docs/ARCHITETTURA.md, R7).
func to_dict() -> Dictionary:
	return {"uid": uid, "item_id": item_id, "owner_id": owner_id, "condition": condition, "history": history.duplicate(true)}


static func from_dict(data: Dictionary) -> ItemInstance:
	var item := ItemInstance.create(ItemDefinition.find(StringName(data.get("item_id", ""))), int(data.get("uid", 0)), StringName(data.get("owner_id", "")))
	item.condition = float(data.get("condition", 100.0))
	for h: Dictionary in data.get("history", []):
		item.history.append(h)
	return item

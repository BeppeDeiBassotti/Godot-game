class_name ItemRegistry
extends RefCounted
## Dà a ogni oggetto nuovo un id unico e stabile. Il contatore fa parte dello
## stato salvabile (vive in WorldState.items), così dopo un caricamento gli id
## non ricominciano da 1 e non si scontrano con quelli già salvati.

var next_uid: int = 1


## Crea l'istanza di un oggetto di tipo `def`, di proprietà di `owner_id`.
func create(def: ItemDefinition, owner_id: StringName = &"") -> ItemInstance:
	var item := ItemInstance.create(def, next_uid, owner_id)
	next_uid += 1
	return item


func to_dict() -> Dictionary:
	return {"next_uid": next_uid}


func from_dict(data: Dictionary) -> void:
	next_uid = int(data.get("next_uid", 1))

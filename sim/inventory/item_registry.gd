class_name ItemRegistry
extends RefCounted
## Dà a ogni oggetto nuovo un id unico e stabile. Il contatore fa parte dello
## stato salvabile (vive in WorldState.items), così dopo un caricamento gli id
## non ricominciano da 1 e non si scontrano con quelli già salvati.

var next_uid: int = 1
## Tutte le chiavi create: servono a sapere dove sono le copie di una serratura.
var _keys: Array[ItemInstance] = []


## Crea l'istanza di un oggetto di tipo `def`, di proprietà di `owner_id`.
func create(def: ItemDefinition, owner_id: StringName = &"") -> ItemInstance:
	var item := ItemInstance.create(def, next_uid, owner_id)
	next_uid += 1
	if def != null and def.is_key():
		_keys.append(item)
	return item


## Le copie esistenti della chiave di `lock_id` (anche quelle rubate o perse).
func keys_for(lock_id: StringName) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for key in _keys:
		if key.definition.opens_lock == lock_id and key.last_holder() != &"consumato":
			out.append(key)
	return out


func to_dict() -> Dictionary:
	return {"next_uid": next_uid}


## Il contatore torna quello salvato: gli oggetti che la scena appena rinata aveva
## creato vengono sostituiti da quelli del salvataggio. Quelli che invece restano
## (vedi renumber()) prendono un id nuovo dopo questa chiamata.
func from_dict(data: Dictionary) -> void:
	next_uid = int(data.get("next_uid", 1))


## Dà a `item` un id nuovo. Dopo un caricamento, per gli oggetti di partenza di chi nel
## salvataggio non c'era (un abitante o un mobile arrivato con una versione nuova):
## la scena gli aveva dato un id che può essere già di un oggetto salvato.
func renumber(item: ItemInstance) -> void:
	item.uid = next_uid
	next_uid += 1

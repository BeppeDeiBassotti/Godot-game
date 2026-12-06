class_name ItemContainer
extends StaticBody3D
## Un mobile che tiene oggetti: credenza, comodino, baule, frigorifero...
## All'avvio crea gli oggetti di `content_ids` (tipi in data/items/) di proprietà di
## `owner_id`: raccontano chi abita la casa. Un id che non esiste (ancora) si salta.
## E (interact) lo apre: se chi guarda sa mostrare un contenitore (`show_container`)
## apre la sua finestra, altrimenti compare per qualche secondo l'elenco del contenuto.
## Le scene stanno in world/contenitori/, generate da tools/modelli/genera_paese.py.

## Id unico del contenitore: è anche owner_id del suo Inventory (&"comodino_ernesto").
@export var container_id: StringName
@export var display_name := "Credenza"
## Di chi è quello che c'è dentro (&"ernesto").
@export var owner_id: StringName
## Luogo in cui sta (&"casa_ernesto").
@export var place_id: StringName
## Serratura (WorldState.locks). Vuoto = si apre sempre.
@export var lock_id: StringName
## Tipi degli oggetti che contiene all'inizio, anche ripetuti.
@export var content_ids: Array[StringName] = []
@export var max_slots := 12
@export var max_weight := 40.0

var inventory: Inventory
var _label: Label3D
var _label_time := 0.0


func _ready() -> void:
	add_to_group(&"contenitori")
	inventory = Inventory.create(container_id, max_weight, max_slots)
	var hour := GameClock.time.total_hours
	for id in content_ids:
		var def := ItemDefinition.find(id)
		if def == null:
			continue
		var item := WorldState.items.create(def, owner_id)
		Inventory.transfer(item, null, inventory, owner_id, hour)
	if WorldState.has_method(&"register_container"):
		WorldState.call(&"register_container", container_id, inventory, place_id, owner_id)


func is_locked() -> bool:
	if lock_id == &"":
		return false
	var locks: Variant = WorldState.get(&"locks")
	return locks != null and locks.is_locked(lock_id)


## Suggerimento sotto il mirino (ui/interaction_prompt.gd).
func interaction_hint() -> String:
	return "E: apri %s" % display_name.to_lower()


func interact(by: Node) -> void:
	if is_locked():
		Audio.play_at(&"porta_bloccata", global_position + Vector3.UP * 0.5, -8.0, 10.0)
		_say("Chiuso a chiave.")
		return
	Audio.play_at(&"porta_apri", global_position + Vector3.UP * 0.5, -10.0, 10.0)
	if by != null and by.has_method(&"show_container"):
		ClueSpot.found_in(get_tree(), container_id)  # gli indizi chiusi qui dentro
		by.call(&"show_container", inventory, display_name)
		return
	var names: PackedStringArray = []
	for item in inventory.items:
		names.append(item.display_name)
	_say("%s: %s" % [display_name, ", ".join(names) if not names.is_empty() else "vuoto"])


func _process(delta: float) -> void:
	if _label == null or not _label.visible:
		return
	_label_time -= delta
	_label.modulate.a = clampf(_label_time, 0.0, 1.0)
	if _label_time <= 0.0:
		_label.visible = false


func _say(text: String) -> void:
	if _label == null:
		_label = Label3D.new()
		_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_label.pixel_size = 0.0022
		_label.font_size = 36
		_label.outline_size = 8
		_label.no_depth_test = true
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD
		_label.width = 700.0
		add_child(_label)
	_label.text = text
	_label.position = Vector3(0.0, 1.2, 0.0)
	_label.visible = true
	_label_time = 4.0

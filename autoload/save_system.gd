extends Node
## Autoload "SaveSystem": salva e carica la partita (docs/schede/04_salvataggio.md).
## Sottile: tiene il registro delle sezioni (SaveRegistry), scrive e legge i file e
## ricarica la scena. Le regole di cosa si salva stanno nelle sezioni: quelle della
## simulazione le registra WorldState (autoload/world_save.gd), qui solo i corpi e gli
## oggetti per terra, che vivono nella scena.
##
## Un sistema nuovo (bisogni del giocatore, soldi...) aggiunge la sua sezione con
##   SaveSystem.register(&"soldi", salva, carica, 70)
## dal _ready di un autoload che sta dopo SaveSystem in project.godot, oppure con una
## riga in _register_core(). `salva() -> Dictionary`, `carica(d: Dictionary) -> void`.
##
## Caricare = ricaricare la scena del paese come per una partita nuova (corpi, menti e
## contenitori si registrano da soli) e poi versarci sopra le sezioni, in ordine.

signal saved(slot: String)
signal loaded(slot: String)
## Qualcosa è andato storto (file rotto, versione più nuova): il messaggio è per il giocatore.
signal failed(message: String)

const GAME_VERSION := "0.7"
const SAVE_DIR := "user://salvataggi/"
## La casella del salvataggio a mano e quella del salvataggio automatico.
const SLOT_MANUAL := "partita"
const SLOT_AUTO := "automatico"
## Ogni quante ore di gioco si salva da solo (6 ore = 15 minuti reali).
const AUTO_EVERY_HOURS := 6

var registry := SaveRegistry.new()
## Passato al gioco riaperto da "Nuova partita" nel menu di pausa: niente menu iniziale.
const NEW_GAME_ARG := "--nuova-partita"

## Vero mentre si sta caricando (la scena si ricarica): niente salvataggi automatici.
var busy := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # F5/F9 funzionano anche in pausa
	_register_core()
	GameClock.hour_changed.connect(_on_hour_changed)
	# Il menu iniziale, una volta sola all'avvio del gioco vero (non in headless:
	# la CI e le prove partono direttamente nel paese).
	if DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().has(NEW_GAME_ARG):
		_show_start_menu.call_deferred()
	elif DisplayServer.get_name() != "headless":
		# nuova partita dal menu Esc: senza menu iniziale, all'ora di partenza di base
		_start_new_game.call_deferred()


func _start_new_game() -> void:
	if _in_village():
		MainMenu.start_at(TimeSkip.NEW_GAME_HOUR)


func _show_start_menu() -> void:
	if _in_village():
		get_tree().root.add_child(MainMenu.new())


func _register_core() -> void:
	WorldState.saving.register(registry)
	registry.register(&"corpi", _save_bodies, _load_bodies, 90)
	registry.register(&"oggetti_a_terra", _save_pickups, _load_pickups, 95)
	registry.register(&"fonti", _save_sources, _load_sources, 96)


## Aggiunge una sezione al salvataggio (vedi SaveRegistry.register).
func register(id: StringName, saver: Callable, loader: Callable, order: int = 100) -> void:
	registry.register(id, saver, loader, order)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_F5:
		save_game(SLOT_MANUAL)
		get_viewport().set_input_as_handled()
	elif key.physical_keycode == KEY_F9 and has_save(SLOT_MANUAL):
		load_game(SLOT_MANUAL)
		get_viewport().set_input_as_handled()


func _on_hour_changed(_day: int, hour: int) -> void:
	if hour % AUTO_EVERY_HOURS == 0 and not busy and _in_village():
		save_game(SLOT_AUTO)


# --- File ---------------------------------------------------------------------


static func path_for(slot: String) -> String:
	return SAVE_DIR + slot + ".json"


func has_save(slot: String) -> bool:
	return FileAccess.file_exists(path_for(slot))


## L'intestazione di un salvataggio (data, giorno di gioco...), {} se non c'è.
func slot_info(slot: String) -> Dictionary:
	var data := _read(slot)
	data.erase("sections")
	return data


## La casella salvata per ultima tra quella a mano e quella automatica ("" = nessuna).
func latest_slot() -> String:
	var best := ""
	var best_time := -1
	for slot: String in [SLOT_MANUAL, SLOT_AUTO]:
		if has_save(slot):
			var t := FileAccess.get_modified_time(path_for(slot))
			if t > best_time:
				best = slot
				best_time = t
	return best


## Salva la partita nella casella `slot`. Scrive prima un file .tmp e poi lo mette al
## posto di quello vecchio, che resta come .bak: se il gioco si chiude a metà, il
## salvataggio di prima è ancora intero.
func save_game(slot: String = SLOT_MANUAL) -> bool:
	if busy or not _in_village() or _player_dead():
		return false
	_name_pickups()
	var t := GameClock.time
	var data := registry.collect({"game_version": GAME_VERSION,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"day": t.day(), "hour": t.hour(), "date": t.date_string()})
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var path := path_for(slot)
	var tmp := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if tmp == null:
		failed.emit("Non riesco a scrivere il salvataggio.")
		return false
	tmp.store_string(JSON.stringify(data, "\t"))
	tmp.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	DirAccess.rename_absolute(path + ".tmp", path)
	saved.emit(slot)
	return true


## Da morti non si salva: una partita così non si potrebbe riprendere (Survival).
func _player_dead() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Character
	return player != null and player.is_dead()


## Carica la casella `slot`: ricarica la scena e ci versa sopra lo stato salvato.
func load_game(slot: String = SLOT_MANUAL) -> bool:
	if busy:
		return false
	var data := _read(slot)
	if data.is_empty():
		failed.emit("Il salvataggio non c'è o è rovinato.")
		return false
	if int(data.get("format", 0)) > SaveRegistry.FORMAT:
		failed.emit("Il salvataggio è di una versione più nuova del gioco.")
		return false
	busy = true
	get_tree().paused = false
	get_tree().reload_current_scene()
	# Due fotogrammi: la scena nuova entra nell'albero e ogni corpo si registra.
	await get_tree().process_frame
	await get_tree().process_frame
	var error := apply(data)
	busy = false
	if error != "":
		failed.emit(error)
		return false
	loaded.emit(slot)
	return true


## Versa un salvataggio già letto sul mondo di adesso (senza ricaricare la scena).
func apply(data: Dictionary) -> String:
	var error := registry.apply(data)
	if error == "":
		WorldState.loaded.emit()
	return error


func _read(slot: String) -> Dictionary:
	var path := path_for(slot)
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## Si salva solo con il paese caricato (non dal menu, non da una scena di prova).
## Solo nella scena del gioco: nelle scene di prova (anteprime, arena degli zombie) niente
## menu iniziale e niente salvataggi, che finirebbero sopra la partita vera.
func _in_village() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path == String(ProjectSettings.get_setting("application/run/main_scene")) \
		and not get_tree().get_nodes_in_group(&"character").is_empty()


# --- Sezioni della scena: corpi e oggetti per terra ----------------------------


## Dove sta ogni personaggio (giocatore e abitanti): posizione e direzione.
func _save_bodies() -> Dictionary:
	var out := {}
	for node in get_tree().get_nodes_in_group(&"character"):
		var c := node as Character
		if c != null and c.character_id != &"" and not c is Zombie:
			out[String(c.character_id)] = {"pos": c.global_position.snappedf(0.001), "yaw": SaveCodec.angle(c.rotation.y)}
	return out


func _load_bodies(d: Dictionary) -> void:
	for node in get_tree().get_nodes_in_group(&"character"):
		var c := node as Character
		if c == null or not d.has(String(c.character_id)):
			continue
		var row: Dictionary = d[String(c.character_id)]
		c.global_position = SaveCodec.vec3(row.get("pos"), c.global_position)
		c.rotation.y = float(row.get("yaw", c.rotation.y))
		c.velocity = Vector3.ZERO
		c.reset_ragdoll()  # un morto rinasce come fantoccio dove l'avevi lasciato
		if c is Npc:
			WorldState.set_npc_position(c.character_id, c.global_position)


## Prima di salvare: ogni oggetto per terra riceve il suo id dal registro (se non ce
## l'ha ancora), così il contatore salvato con il mondo lo conta già.
func _name_pickups() -> void:
	for p in _loose_pickups():
		p.preview_item()


## Gli oggetti per terra, tranne quelli delle fonti che si riformano da sole
## (item_spawner.gd: legna, funghi...), che ripartono da capo.
func _loose_pickups() -> Array[Pickup]:
	var out: Array[Pickup] = []
	for node in get_tree().get_nodes_in_group(&"pickup"):
		var p := node as Pickup
		if p != null and p.is_inside_tree() and not p.is_queued_for_deletion() \
				and p.definition != null and not p.get_parent().has_method(&"_spawn_scene"):
			out.append(p)
	return out


## Le fonti che si riformano (funghi, fiori, frutti, legna): cosa è rimasto attorno a
## ognuna e a che ora ricomparirà il resto. Chiave = percorso della fonte nella scena.
func _save_sources() -> Dictionary:
	var rows := {}
	for node in get_tree().get_nodes_in_group(&"fonti"):
		if node.has_method(&"save_state"):
			rows[node.call(&"save_key")] = node.call(&"save_state")
	return {"fonti": rows}


## Le fonti già nate si aggiornano subito; le altre (il bosco nasce dopo qualche
## fotogramma) trovano lo stato pronto quando arrivano e lo scarto sparisce dopo 10 s.
func _load_sources(d: Dictionary) -> void:
	var rows: Variant = d.get("fonti", {})
	if not rows is Dictionary:
		return
	var spawner := load("res://world/items/item_spawner.gd")
	spawner.pending.clear()
	for node in get_tree().get_nodes_in_group(&"fonti"):
		if node.has_method(&"load_state"):
			var key: String = node.call(&"save_key")
			if (rows as Dictionary).has(key):
				node.call(&"load_state", rows[key])
				(rows as Dictionary).erase(key)
	spawner.pending = rows
	get_tree().create_timer(10.0).timeout.connect(func() -> void: spawner.pending.clear())


func _save_pickups() -> Dictionary:
	var rows: Array[Dictionary] = []
	for p in _loose_pickups():
		var item := p.preview_item()
		var row := {"item": item.to_dict(), "pos": p.global_position.snappedf(0.001), "rot": SaveCodec.angles(p.global_rotation)}
		# il suo posto (Pickup.home_position): senza, dopo un caricamento una cassa
		# portata via avrebbe per posto il punto in cui è stata lasciata
		# (chi non l'ha ancora annotato, un mobile fermo, è al suo posto)
		row["home"] = (p.home_position if p.home_position != Vector3.INF else p.global_position).snappedf(0.001)
		# le cose posate in ordine su scaffali e tavoli stanno ferme finché nessuno le tocca
		row["frozen"] = p.freeze
		if p.solid:
			row["solid"] = true
		row["home_house"] = p.home_house
		row["home_house_known"] = p.home_house_known
		rows.append(row)
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["item"]["uid"]) < int(b["item"]["uid"]))
	return {"items": rows}


## Toglie gli oggetti per terra della scena e rimette quelli del salvataggio.
func _load_pickups(d: Dictionary) -> void:
	if not d.has("items"):
		return
	for p in _loose_pickups():
		p.remove_from_group(&"pickup")
		p.queue_free()
	var parent := get_tree().current_scene
	for row: Variant in d.get("items", []):
		if not row is Dictionary:
			continue
		var item := ItemInstance.from_dict(row.get("item", {}))
		if item.definition == null or item.definition.scene_path == "":
			continue
		var scene := load(item.definition.scene_path) as PackedScene
		var node := scene.instantiate() as Pickup if scene != null else null
		if node == null:
			continue
		node.instance = item
		node.owner_id = item.owner_id
		node.freeze = bool(row.get("frozen", false))
		node.solid = bool(row.get("solid", false))
		parent.add_child(node)
		node.global_position = SaveCodec.vec3(row.get("pos"), Vector3.ZERO)
		node.global_rotation = SaveCodec.vec3(row.get("rot"), Vector3.ZERO)
		# un salvataggio vecchio non ha il posto: resta dov'è adesso (lo prende da sé)
		if row.has("home"):
			node.home_position = SaveCodec.vec3(row.get("home"), node.global_position)
			node.home_house = StringName(row.get("home_house", ""))
			node.home_house_known = bool(row.get("home_house_known", false))

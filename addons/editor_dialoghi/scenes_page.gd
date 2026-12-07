@tool
extends VBoxContainer
## Pagina «Scene»: le scene in Ink dell'abitante (data/dialogue/ink/*.ink con
## "# abitante: <id>" in testa) come riquadri e frecce. Ogni riquadro è un pezzo di scena
## (un "knot" di Ink): sopra le battute, sotto una riga per ogni scelta del giocatore con il
## suo pallino a destra. Si tira una freccia dal pallino di una scelta a un altro riquadro
## per dire dove porta. Cliccando un riquadro, a destra si cambia il suo testo.
## Salva riscrive il .ink e rifà il .json che legge il gioco (il compilatore lo scarica da solo).

signal status(text: String)

const INK_DIR := "res://data/dialogue/ink"
const SETTING_INKY := "editor_dialoghi/cartella_inky"
## Il compilatore delle scene (inklecate, di inkle, gratuito): l'editor lo scarica da solo
## la prima volta, nella cartella dei dati di Godot. Stessa versione di tools/ink/compila.sh.
const TOOL_DIR := "user://inklecate_1.1.1"
const TOOL_URL := "https://github.com/inkle/ink/releases/download/v1.1.1/inklecate_%s.zip"
## L'impronta (SHA-256) di ogni ZIP ufficiale della v1.1.1, presa il 07/12/2026: se il file
## scaricato non è identico non si usa.
const TOOL_SHA256 := {
	"windows": "6f317cb4c59bf1b31c6dd61e80c6a2287a1d8c241a703f0586f736ae00871aab",
	"linux": "26f4e188e02536d6e99e73e71d9b13e2c2144187f1368a87e82fd5066176cff8",
	"mac": "c516402bca5fa249a7712e62591b048b137eba3098c53f9fb85a4253f9b9e2c0",
}
const PORT_COLOR := Color(0.95, 0.75, 0.3)
const FLOW_COLOR := Color(0.6, 0.8, 1.0)

var npc: StringName
var dirty := false
var _files: PackedStringArray = []
var _path := ""
var _map: InkMap
var _layout := {}
var _selected := ""
## Per ogni riquadro: porta a destra -> indice della scelta (-1 = il riquadro va avanti da solo).
var _ports := {}
var _scene_menu: OptionButton
var _graph: GraphEdit
var _knot_title: Label
var _body: TextEdit
var _apply: Button
var _downloading := false
var _need_frame := false


func _ready() -> void:
	visibility_changed.connect(_frame_view)
	var bar := HBoxContainer.new()
	add_child(bar)
	var l := Label.new()
	l.text = "Scena:"
	bar.add_child(l)
	_scene_menu = OptionButton.new()
	_scene_menu.custom_minimum_size.x = 180
	_scene_menu.item_selected.connect(func(i: int) -> void: _open_scene(_files[i]))
	bar.add_child(_scene_menu)
	for b: Array in [
		["+ Riquadro", _add_knot, "Un pezzo di scena nuovo, senza frecce: collegalo tirando una freccia da una scelta."],
		["Elimina riquadro", _remove_knot, "Toglie il riquadro scelto. Le scelte che ci portavano finiscono la scena."],
		["+ Riga del giocatore", _add_choice, "Aggiunge una scelta al riquadro scelto (poi tira la freccia dal suo pallino)."],
		["Riordina", _auto_layout, "Rimette i riquadri in colonne, dall'inizio della scena verso destra."],
		["Esporta per il gioco", _export, "Rifà la copia della scena che legge il gioco (lo fa già Salva)."],
	]:
		var btn := Button.new()
		btn.text = b[0]
		btn.tooltip_text = b[2]
		btn.pressed.connect(b[1])
		bar.add_child(btn)

	var split := HSplitContainer.new()
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(split)
	_graph = GraphEdit.new()
	_graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_graph.right_disconnects = true
	_graph.minimap_enabled = false
	_graph.connection_request.connect(_on_connect)
	_graph.disconnection_request.connect(_on_disconnect)
	_graph.node_selected.connect(func(n: Node) -> void: _select(String(n.name)))
	_graph.end_node_move.connect(_remember_positions)
	split.add_child(_graph)

	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 380
	split.add_child(right)
	_knot_title = Label.new()
	_knot_title.add_theme_font_size_override(&"font_size", 18)
	right.add_child(_knot_title)
	var hint := Label.new()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.modulate = Color(0.75, 0.75, 0.75)
	hint.text = "Battute: Bill: \"…\". Descrizioni: righe normali. Scelte del giocatore: * [testo] -> riquadro. Tag dopo #: #serve, #spenta, #prova convinci 45, #stima +5, #paga -1, #finale nome. Note: righe che cominciano con //. Guida: docs/EDITOR_DIALOGHI.md."
	right.add_child(hint)
	_body = TextEdit.new()
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_body.text_changed.connect(func() -> void: _apply.disabled = _selected == "")
	right.add_child(_body)
	_apply = Button.new()
	_apply.text = "Applica al riquadro"
	_apply.disabled = true
	_apply.pressed.connect(_apply_body)
	right.add_child(_apply)


func open(npc_id: StringName) -> void:
	npc = npc_id
	_files = scenes_of(npc)
	_scene_menu.clear()
	for f in _files:
		_scene_menu.add_item(f.get_file().get_basename())
	_map = null
	_path = ""
	dirty = false
	if _files.is_empty():
		_clear_graph()
		_show_knot("")
		return
	_scene_menu.select(0)
	_open_scene(_files[0])


## Apre una scena su un riquadro (dai rimandi delle etichette).
func show_scene(path: String, knot: String) -> void:
	var i := _files.find(path)
	if i < 0:
		status.emit("La scena %s non è di questo abitante." % path.get_file())
		return
	if path != _path:
		if dirty:
			status.emit("Prima salva o ricarica la scena aperta.")
			return
		_scene_menu.select(i)
		_open_scene(path)
	if knot != "" and _graph.has_node(NodePath(knot)):
		_graph.set_selected(_graph.get_node(NodePath(knot)))
		_show_knot(knot)
		var node := _graph.get_node(NodePath(knot)) as GraphNode
		_graph.scroll_offset = node.position_offset * _graph.zoom - Vector2(60, 60)
		_need_frame = false


## Le scene di un abitante: i .ink con "# abitante: <id>" nell'intestazione.
static func scenes_of(npc_id: StringName) -> PackedStringArray:
	var out := PackedStringArray()
	if not DirAccess.dir_exists_absolute(INK_DIR):
		return out
	for f in DirAccess.get_files_at(INK_DIR):
		if not f.ends_with(".ink"):
			continue
		var path := "%s/%s" % [INK_DIR, f]
		for line in FileAccess.get_file_as_string(path).split("\n"):
			var s := line.strip_edges()
			if s.begins_with("# abitante:") and s.substr(11).strip_edges() == String(npc_id):
				out.append(path)
				break
			if s.begins_with("==="):
				break
	return out


func save() -> String:
	if not dirty or _map == null:
		return ""
	var f := FileAccess.open(_path, FileAccess.WRITE)
	if f == null:
		return "Scena NON salvata: %s" % error_string(FileAccess.get_open_error())
	f.store_string(_map.to_text())
	f.close()
	_save_layout()
	dirty = false
	var exported := _compile()
	return "Scena salvata%s" % ("" if exported == "" else " · " + exported)


func _open_scene(path: String) -> void:
	_path = path
	_map = InkMap.parse(FileAccess.get_file_as_string(path))
	_layout = _load_layout()
	_selected = ""
	_rebuild()
	_show_knot("")
	_graph.zoom = 0.7
	_need_frame = true
	_frame_view.call_deferred()


## Porta la vista sull'inizio della scena (dopo che i riquadri hanno preso la loro misura).
func _frame_view() -> void:
	if not _need_frame or not is_visible_in_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	_graph.scroll_offset = Vector2(-40, -40)
	_need_frame = false


# --- disegno ------------------------------------------------------------------------

func _clear_graph() -> void:
	_graph.clear_connections()
	for c in _graph.get_children():
		if c is GraphNode:
			_graph.remove_child(c)
			c.queue_free()


func _rebuild() -> void:
	_clear_graph()
	_ports.clear()
	if _map == null:
		return
	if _layout.is_empty():
		_layout = _default_layout()
	var start := _map.start()
	for name in _map.names():
		var node := GraphNode.new()
		node.name = name
		var ending := _map.ending(name)
		node.title = name + ("  ★ inizio" if name == start else "") + ("  ■ fine: %s" % ending if ending != "" else "")
		node.position_offset = _layout.get(name, Vector2.ZERO)
		node.custom_minimum_size.x = 260
		var preview := Label.new()
		var said := _map.lines_of(name)
		var text := "\n".join(said.slice(0, 3))
		preview.text = text.left(220) + ("…" if text.length() > 220 or said.size() > 3 else "")
		preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		preview.custom_minimum_size.x = 240
		preview.modulate = Color(0.85, 0.85, 0.85)
		node.add_child(preview)
		var flows := _map.flows(name)
		node.set_slot(0, true, 0, FLOW_COLOR, not flows.is_empty(), 0, FLOW_COLOR)
		var map := {}
		var port := 0
		if not flows.is_empty():
			map[port] = -1
			port += 1
		var list := _map.choices(name)
		for i in list.size():
			var c: Dictionary = list[i]
			var row := Label.new()
			var tags: PackedStringArray = c["tags"]
			row.text = "▸ " + String(c["text"]) + ("  ⚑" if not tags.is_empty() else "")
			row.tooltip_text = "#" + "  #".join(tags) if not tags.is_empty() else "Nessun tag"
			row.mouse_filter = Control.MOUSE_FILTER_PASS
			row.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			node.add_child(row)
			node.set_slot(i + 1, false, 0, PORT_COLOR, true, 0, PORT_COLOR)
			map[port] = i
			port += 1
		_ports[name] = map
		_graph.add_child(node)
	var names := _map.names()
	for name in names:
		var map: Dictionary = _ports[name]
		for p: int in map:
			var targets: Array = []
			if map[p] == -1:
				targets = Array(_map.flows(name))
			else:
				targets = _map.choices(name)[map[p]]["targets"]
			for t: String in targets:
				if names.has(t):
					_graph.connect_node(name, p, t, 0)
	if _selected != "" and _graph.has_node(NodePath(_selected)):
		(_graph.get_node(NodePath(_selected)) as GraphNode).selected = true


## Colonne dall'inizio: ogni riquadro una colonna più a destra di chi ci porta.
func _default_layout() -> Dictionary:
	var column := {}
	var start := _map.start()
	var queue: Array[String] = []
	if start != "":
		queue.append(start)
	column[start] = 0
	while not queue.is_empty():
		var n: String = queue.pop_front()
		var next: Array[String] = []
		next.append_array(Array(_map.flows(n)))
		for c in _map.choices(n):
			next.append_array(c["targets"])
		for t in next:
			if not column.has(t) and not _map.knot(t).is_empty():
				column[t] = int(column[n]) + 1
				queue.append(t)
	var rows := {}
	var out := {}
	var last := 0
	for c: int in column.values():
		last = maxi(last, c)
	for name in _map.names():
		var col: int = column.get(name, last + 1)
		var row: int = rows.get(col, 0)
		rows[col] = row + 1
		out[name] = Vector2(col * 440, row * 400)
	return out


func _auto_layout() -> void:
	_remember_positions()
	_layout = {}
	_rebuild()
	_touch()


func _remember_positions() -> void:
	for c in _graph.get_children():
		if c is GraphNode:
			_layout[String(c.name)] = (c as GraphNode).position_offset
	if dirty == false and _map != null:
		_touch()


func _layout_path() -> String:
	return _path + ".layout"


func _load_layout() -> Dictionary:
	var cfg := ConfigFile.new()
	var out := {}
	if cfg.load(_layout_path()) == OK and cfg.has_section("riquadri"):
		for k in cfg.get_section_keys("riquadri"):
			out[k] = cfg.get_value("riquadri", k, Vector2.ZERO)
	return out


func _save_layout() -> void:
	var cfg := ConfigFile.new()
	for k: String in _layout:
		if not _map.knot(k).is_empty():
			cfg.set_value("riquadri", k, _layout[k])
	cfg.save(_layout_path())


# --- cambiare la scena -------------------------------------------------------------------

func _select(name: String) -> void:
	_show_knot(name)


func _show_knot(name: String) -> void:
	_selected = name
	if name == "" or _map == null:
		_knot_title.text = "Nessuna scena di %s" % String(npc).capitalize() if _files.is_empty() else "Clicca un riquadro"
		_body.text = ""
		_body.editable = false
		_apply.disabled = true
		return
	_knot_title.text = "Riquadro «%s»" % name
	_body.editable = true
	_body.text = "\n".join(PackedStringArray(InkMap._trimmed(_map.knot(name).get("body", []))))
	_apply.disabled = true


func _apply_body() -> void:
	if _selected == "" or _map == null:
		return
	_remember_positions()
	_map.set_body(_selected, _body.text)
	_touch()
	_rebuild()
	_apply.disabled = true
	status.emit("Riquadro «%s» cambiato: ricordati di premere Salva." % _selected)


func _on_connect(from: StringName, from_port: int, to: StringName, _to_port: int) -> void:
	var choice: int = (_ports.get(String(from), {}) as Dictionary).get(from_port, -1)
	if choice < 0:
		status.emit("Questa freccia parte dal testo del riquadro: cambiala scrivendo «-> nome» a destra.")
		return
	_remember_positions()
	_map.set_choice_target(String(from), choice, String(to))
	_touch()
	_rebuild()
	if _selected == String(from):
		_show_knot(_selected)


func _on_disconnect(from: StringName, from_port: int, _to: StringName, _to_port: int) -> void:
	var choice: int = (_ports.get(String(from), {}) as Dictionary).get(from_port, -1)
	if choice < 0:
		return
	_remember_positions()
	_map.set_choice_target(String(from), choice, "END")
	_touch()
	_rebuild()
	status.emit("La scelta ora finisce la scena (-> END).")


func _add_knot() -> void:
	if _map == null:
		return
	_remember_positions()
	var name := _map.add_knot("nuovo", String(npc).capitalize())
	var at := _graph.scroll_offset / _graph.zoom + Vector2(80, 80)
	_layout[name] = at
	_touch()
	_rebuild()
	_show_knot(name)


func _remove_knot() -> void:
	if _map == null or _selected == "":
		return
	if _selected == _map.start():
		status.emit("È il riquadro d'inizio: non si toglie.")
		return
	var gone := _selected
	for n in _map.names():
		var list := _map.choices(n)
		for i in list.size():
			if (list[i]["targets"] as Array).has(gone):
				_map.set_choice_target(n, i, "END")
	_map.remove_knot(gone)
	_layout.erase(gone)
	_touch()
	_rebuild()
	_show_knot("")
	status.emit("Tolto il riquadro «%s» (Ricarica per tornare indietro, finché non salvi)." % gone)


func _add_choice() -> void:
	if _map == null or _selected == "":
		status.emit("Scegli prima un riquadro.")
		return
	_remember_positions()
	_map.add_choice(_selected, "Nuova riga del giocatore", "END")
	_touch()
	_rebuild()
	_show_knot(_selected)


func _touch() -> void:
	if not dirty:
		dirty = true
		status.emit("Scena cambiata: ricordati di premere Salva.")


# --- esportare per il gioco ----------------------------------------------------------------

func _export() -> void:
	if dirty:
		status.emit(save())
		return
	var r := _compile()
	status.emit(r if r != "" else "Niente da esportare.")


## Rifà il .json che legge il gioco. Se il compilatore non c'è ancora lo scarica (una volta
## sola) e poi esporta da solo.
func _compile() -> String:
	if _path == "":
		return ""
	var exe := _find_inklecate()
	if exe == "":
		_download()
		return "scarico il compilatore delle scene (una volta sola, circa 20 MB): esporto appena ha finito"
	var ink := ProjectSettings.globalize_path(_path)
	var json := ink.get_basename() + ".json"
	# Prima in una copia di prova: il .json del gioco si sostituisce solo se la scena
	# si compila e passa tutti i controlli (InkSceneCheck), così una scena rotta non
	# arriva mai nel gioco.
	var trial := ProjectSettings.globalize_path(TOOL_DIR).path_join("prova_%s.json" % _path.get_file().get_basename())
	var out: Array = []
	var code := OS.execute(exe, ["-o", trial, ink], out, true)
	if code != 0:
		push_warning("Scena in Ink: " + "\n".join(PackedStringArray(out)))
		return "ERRORE nella scena, il gioco usa ancora la versione di prima: %s" % _first_error(PackedStringArray(out))
	var problems := check_scene(trial)
	if not problems.is_empty():
		return "La scena ha un problema, il gioco usa ancora la versione di prima: %s%s" % [problems[0], (" (e altri %d)" % (problems.size() - 1)) if problems.size() > 1 else ""]
	DirAccess.copy_absolute(trial, json)
	DirAccess.remove_absolute(trial)
	if Engine.is_editor_hint():
		EditorInterface.get_resource_filesystem().scan()
	return "esportata per il gioco"


## I problemi di una scena compilata: si carica e si provano tutte le strade, come in CI.
static func check_scene(json_path: String) -> Array[String]:
	var errors: Array[String] = []
	var scene := InkSceneRun.load_scene(json_path, errors)
	if scene == null:
		return errors if not errors.is_empty() else ["la scena non si carica"] as Array[String]
	errors.append_array(InkSceneCheck.problems(scene))
	return errors


## La prima riga utile dell'errore del compilatore, senza il percorso del file.
static func _first_error(lines: PackedStringArray) -> String:
	for l in "\n".join(lines).split("\n"):
		var t := l.strip_edges()
		if t.begins_with("ERROR") or t.contains("error"):
			var at := t.find("line ")
			return (t.substr(at) if at >= 0 else t).left(200)
	return "\n".join(lines).strip_edges().left(200)


func _find_inklecate() -> String:
	var own := ProjectSettings.globalize_path(TOOL_DIR).path_join(_exe_name())
	if FileAccess.file_exists(own):
		return own
	# Se c'è Inky sul PC, va bene anche il suo.
	var places := PackedStringArray()
	var settings: EditorSettings = EditorInterface.get_editor_settings() if Engine.is_editor_hint() else null
	if settings != null and settings.has_setting(SETTING_INKY):
		places.append(String(settings.get_setting(SETTING_INKY)))
	for env: String in ["LOCALAPPDATA", "PROGRAMFILES", "USERPROFILE"]:
		var base := OS.get_environment(env)
		if base != "":
			places.append(base.path_join("Programs").path_join("Inky"))
			places.append(base.path_join("Inky"))
			places.append(base.path_join("Desktop"))
			places.append(base.path_join("Downloads"))
	for p in places:
		var found := _search(p, 0)
		if found != "":
			return found
	return ""


func _exe_name() -> String:
	return "inklecate.exe" if OS.get_name() == "Windows" else "inklecate"


func _search(dir: String, depth: int) -> String:
	if depth > 6 or not DirAccess.dir_exists_absolute(dir):
		return ""
	for f in DirAccess.get_files_at(dir):
		if f.begins_with("inklecate") and (f.ends_with(".exe") or OS.get_name() != "Windows"):
			return dir.path_join(f)
	for d in DirAccess.get_directories_at(dir):
		# Le cartelle grandi che di sicuro non contengono Inky.
		if depth == 0 and not (d.to_lower().contains("inky") or dir.to_lower().contains("inky")):
			continue
		var found := _search(dir.path_join(d), depth + 1)
		if found != "":
			return found
	return ""


func _platform() -> String:
	return "windows" if OS.get_name() == "Windows" else ("mac" if OS.get_name() == "macOS" else "linux")


func _download() -> void:
	if _downloading:
		return
	_downloading = true
	var platform := _platform()
	DirAccess.make_dir_recursive_absolute(TOOL_DIR)
	var http := HTTPRequest.new()
	http.download_file = TOOL_DIR.path_join("inklecate.zip")
	add_child(http)
	http.request_completed.connect(_on_downloaded.bind(http))
	if http.request(TOOL_URL % platform) != OK:
		_downloading = false
		http.queue_free()
		status.emit("Non riesco a scaricare il compilatore delle scene: sei collegato a internet?")


func _on_downloaded(result: int, code: int, _headers: PackedStringArray, _body: PackedByteArray, http: HTTPRequest) -> void:
	_downloading = false
	http.queue_free()
	var zip_path := TOOL_DIR.path_join("inklecate.zip")
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		status.emit("Download del compilatore delle scene non riuscito (%d/%d): riprova con «Esporta per il gioco»." % [result, code])
		return
	if FileAccess.get_sha256(zip_path) != TOOL_SHA256[_platform()]:
		DirAccess.remove_absolute(zip_path)
		status.emit("Il compilatore scaricato non è quello ufficiale (impronta diversa): non lo uso.")
		return
	var zip := ZIPReader.new()
	if zip.open(zip_path) != OK:
		status.emit("Il compilatore scaricato è rovinato: riprova con «Esporta per il gioco».")
		return
	for f in zip.get_files():
		if f.ends_with("/"):
			continue
		var out := FileAccess.open(TOOL_DIR.path_join(f.get_file()), FileAccess.WRITE)
		if out != null:
			out.store_buffer(zip.read_file(f))
			out.close()
	zip.close()
	DirAccess.remove_absolute(zip_path)
	if OS.get_name() != "Windows":
		OS.execute("chmod", ["+x", ProjectSettings.globalize_path(TOOL_DIR).path_join(_exe_name())])
	var r := _compile()
	status.emit("Compilatore delle scene pronto · " + r)

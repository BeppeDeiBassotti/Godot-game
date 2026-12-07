@tool
extends HSplitContainer
## Pagina «Frasi»: a sinistra le situazioni dell'abitante (saluto, chiacchiera, …, con le
## condizioni dette a parole), a destra le sue frasi per quella situazione. Ogni frase si
## cambia scrivendoci sopra, ha la sua nota e si toglie con «Togli»; «+ Frase» ne aggiunge
## una. Il gioco ne sceglie una a caso tra quelle che vanno bene in quel momento.

signal status(text: String)

## I segnaposto che funzionano in ogni frase, qualunque sia la situazione.
const EVERYWHERE := "In ogni frase: {npc} il suo nome, {tuo_nome} come chiama il giocatore, {sto} cosa sta facendo («sto spaccando la legna»), {dopo_dove} dove sarà dopo («all'osteria», «a casa»; «dalle mie parti» se oggi non ha più impegni), {dopo_ora} a che ora («18:00»)."

var npc: StringName
var lines: Dictionary = {}
var dirty := false
var _key := ""
var _search: LineEdit
var _only_star: CheckBox
var _tree: Tree
var _title: Label
var _hint: Label
var _rows: VBoxContainer
var _add_line: Button
var _dialog: ConfirmationDialog
var _new_name: LineEdit
var _new_list: ItemList
var _new_checks: Dictionary = {}
var _new_about: LineEdit
var _new_about_how: OptionButton
var _new_preview: Label
var _known: Array[String] = []
## Cosa fa la finestrella: "new" situazione nuova, "rename" cambia le condizioni di
## quella scelta, "move" sposta una frase sola (_moving) in un'altra situazione.
var _mode := "new"
var _moving: Dictionary = {}


func _ready() -> void:
	split_offset = 360
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 300
	add_child(left)
	_search = LineEdit.new()
	_search.placeholder_text = "Cerca una situazione o una parola…"
	_search.clear_button_enabled = true
	_search.text_changed.connect(func(_t: String) -> void: _fill_tree())
	left.add_child(_search)
	_only_star = CheckBox.new()
	_only_star.text = "Solo le ⭐ (quelle che si sentono di più)"
	_only_star.tooltip_text = "⭐ = situazioni che il giocatore sente molte volte al giorno (saluto, chiacchiera, congedo…): meritano almeno %d frasi diverse, se no si sente la ripetizione." % VoiceCoverage.MIN_FREQUENT
	_only_star.toggled.connect(func(_on: bool) -> void: _fill_tree())
	left.add_child(_only_star)
	_tree = Tree.new()
	_tree.hide_root = true
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.item_selected.connect(_on_key_selected)
	left.add_child(_tree)
	var buttons := HBoxContainer.new()
	left.add_child(buttons)
	var add_key := Button.new()
	add_key.text = "+ Situazione"
	add_key.pressed.connect(_ask_new_key)
	buttons.add_child(add_key)
	var edit_key := Button.new()
	edit_key.text = "Cambia condizioni"
	edit_key.tooltip_text = "Cambia la situazione o le condizioni (di notte, se ti vuole bene…) di tutte le frasi della situazione scelta."
	edit_key.pressed.connect(_ask_rename_key)
	buttons.add_child(edit_key)
	var del_key := Button.new()
	del_key.text = "Togli situazione"
	del_key.pressed.connect(_remove_key)
	buttons.add_child(del_key)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right)
	_title = Label.new()
	_title.add_theme_font_size_override(&"font_size", 18)
	right.add_child(_title)
	_hint = Label.new()
	_hint.modulate = Color(0.75, 0.75, 0.75)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_hint)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_rows = VBoxContainer.new()
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_rows)
	_add_line = Button.new()
	_add_line.text = "+ Frase"
	_add_line.pressed.connect(_on_add_line)
	right.add_child(_add_line)
	_build_dialog()


func open(npc_id: StringName) -> void:
	npc = npc_id
	lines = DialogueSources.load_lines(npc)
	dirty = false
	_key = ""
	_fill_tree()
	_show_key("")


func save() -> String:
	if not dirty:
		return ""
	for key: String in lines:
		var problem := DialogueSources.check_key(key)
		if problem != "":
			return "Frasi NON salvate: %s (%s)" % [problem, key]
		for e: Dictionary in lines[key]:
			var bad := DialogueSources.check_line(String(e.get("testo", "")))
			if bad != "":
				_key = key
				_fill_tree()
				_show_key(key)
				return "Frasi NON salvate: in «%s» %s" % [DialogueSources.describe_key(key), bad]
	var err := DialogueSources.save_lines(npc, lines)
	if err == OK:
		err = DialogueSources.rebuild_voice(npc)
	if err != OK:
		return "Frasi NON salvate: errore %s" % error_string(err)
	dirty = false
	var n := 0
	for key: String in lines:
		n += (lines[key] as Array).size()
	return "Frasi salvate (%d)" % n


func _fill_tree() -> void:
	_tree.clear()
	var root := _tree.create_item()
	var query := _search.text.strip_edges().to_lower()
	var keys := lines.keys()
	keys.sort()
	for key: String in keys:
		var list: Array = lines[key]
		if query != "" and not key.to_lower().contains(query) and not _any_text_has(list, query):
			continue
		var star := is_star(key)
		if _only_star.button_pressed and not star:
			continue
		var item := _tree.create_item(root)
		item.set_text(0, "%s%s  (%d)" % ["⭐ " if star else "", DialogueSources.describe_key(key), list.size()])
		var tip := key
		if star:
			tip += "\n⭐ Si sente molte volte al giorno: meglio averne almeno %d diverse." % VoiceCoverage.MIN_FREQUENT
			if list.size() < VoiceCoverage.MIN_FREQUENT:
				item.set_custom_color(0, Color(1.0, 0.75, 0.3))
				tip += " Qui ne mancano %d." % (VoiceCoverage.MIN_FREQUENT - list.size())
		item.set_tooltip_text(0, tip)
		item.set_metadata(0, key)
		if key == _key:
			item.select(0)


## ⭐: una situazione che il giocatore sente molte volte al giorno (VoiceCoverage.FREQUENT).
static func is_star(key: String) -> bool:
	return VoiceCoverage.wanted(key) >= VoiceCoverage.MIN_FREQUENT


func _any_text_has(list: Array, query: String) -> bool:
	for e: Dictionary in list:
		if String(e.get("testo", "")).to_lower().contains(query) or String(e.get("nota", "")).to_lower().contains(query):
			return true
	return false


func _on_key_selected() -> void:
	var item := _tree.get_selected()
	if item != null:
		_show_key(String(item.get_metadata(0)))


func _show_key(key: String) -> void:
	_key = key
	for c in _rows.get_children():
		c.queue_free()
	_add_line.disabled = key == ""
	if key == "":
		_title.text = "Scegli una situazione a sinistra"
		_hint.text = "Le frasi di %s, raggruppate per situazione. Dopo @ ci sono le condizioni (di notte, se ti vuole bene…). Nelle frasi: {saluto}, {npc} e gli altri segnaposto tra graffe, [[una|altra]] per le varianti, <<Lei|tu>> per il registro." % String(npc).capitalize()
		return
	_title.text = DialogueSources.describe_key(key)
	_hint.text = "Chiave: %s · %d frasi. Il gioco ne sceglie una a caso tra quelle che vanno bene.\n%s" % [key, (lines[key] as Array).size(), EVERYWHERE]
	var list: Array = lines[key]
	for i in list.size():
		_rows.add_child(_row(list, i))


func _row(list: Array, i: int) -> Control:
	var e: Dictionary = list[i]
	var box := HBoxContainer.new()
	var text := TextEdit.new()
	text.text = String(e.get("testo", ""))
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.scroll_fit_content_height = true
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.custom_minimum_size.y = 36
	text.text_changed.connect(func() -> void:
		e["testo"] = text.text
		_touch())
	box.add_child(text)
	var side := VBoxContainer.new()
	side.custom_minimum_size.x = 220
	box.add_child(side)
	var note := LineEdit.new()
	note.placeholder_text = "Nota (non va nel gioco)"
	note.text = String(e.get("nota", ""))
	note.text_changed.connect(func(t: String) -> void:
		e["nota"] = t
		_touch())
	side.add_child(note)
	var actions := HBoxContainer.new()
	side.add_child(actions)
	var move := Button.new()
	move.text = "Sposta"
	move.tooltip_text = "Sposta solo questa frase in un'altra situazione o con altre condizioni."
	move.pressed.connect(func() -> void: _ask_move_line(e))
	actions.add_child(move)
	var del := Button.new()
	del.text = "Togli"
	del.pressed.connect(func() -> void:
		list.erase(e)
		_touch()
		_show_key(_key)
		_fill_tree())
	actions.add_child(del)
	return box


func _on_add_line() -> void:
	if _key == "":
		return
	(lines[_key] as Array).append({"testo": "", "nota": ""})
	_touch()
	_show_key(_key)
	_fill_tree()


func _remove_key() -> void:
	if _key == "" or not lines.has(_key):
		return
	lines.erase(_key)
	_touch()
	status.emit("Tolta la situazione %s (Ricarica per tornare indietro, finché non salvi)." % _key)
	_fill_tree()
	_show_key("")


func _touch() -> void:
	if not dirty:
		dirty = true
		status.emit("Frasi cambiate: ricordati di premere Salva.")


# --- situazione nuova ----------------------------------------------------------------

func _build_dialog() -> void:
	_dialog = ConfirmationDialog.new()
	_dialog.title = "Nuova situazione"
	_dialog.ok_button_text = "Aggiungi"
	_dialog.confirmed.connect(_on_new_key)
	add_child(_dialog)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(520, 420)
	_dialog.add_child(box)
	var l := Label.new()
	l.text = "Situazione (quando il gioco chiede una frase). Scrivi o scegli dall'elenco:"
	box.add_child(l)
	_new_name = LineEdit.new()
	_new_name.text_changed.connect(func(_t: String) -> void: _refresh_new())
	box.add_child(_new_name)
	_new_list = ItemList.new()
	_new_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_new_list.item_selected.connect(func(i: int) -> void:
		_new_name.text = _new_list.get_item_text(i)
		_refresh_new())
	box.add_child(_new_list)
	var cond := Label.new()
	cond.text = "Solo quando (facoltativo):"
	box.add_child(cond)
	var grid := GridContainer.new()
	grid.columns = 3
	box.add_child(grid)
	for tag: String in DialogueSources.CONDITIONS:
		var c := CheckBox.new()
		c.text = DialogueSources.CONDITIONS[tag]
		c.toggled.connect(func(_on: bool) -> void: _refresh_new())
		grid.add_child(c)
		_new_checks[tag] = c
	var about := HBoxContainer.new()
	box.add_child(about)
	var al := Label.new()
	al.text = "Parlando di (id):"
	about.add_child(al)
	_new_about = LineEdit.new()
	_new_about.placeholder_text = "per esempio aldo"
	_new_about.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_new_about.text_changed.connect(func(_t: String) -> void: _refresh_new())
	about.add_child(_new_about)
	_new_about_how = OptionButton.new()
	for t: String in ["comunque", "se gli piace", "se non gli piace"]:
		_new_about_how.add_item(t)
	_new_about_how.item_selected.connect(func(_i: int) -> void: _refresh_new())
	about.add_child(_new_about_how)
	_new_preview = Label.new()
	_new_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_new_preview)


func _ask_new_key() -> void:
	_open_dialog("new", "Nuova situazione", "Aggiungi", _key.get_slice("@", 0))


## Cambia situazione o condizioni a tutte le frasi della situazione scelta.
func _ask_rename_key() -> void:
	if _key == "" or not lines.has(_key):
		status.emit("Scegli prima una situazione a sinistra.")
		return
	_open_dialog("rename", "Cambia condizioni", "Cambia", _key)


## Sposta una frase sola in un'altra situazione (o la stessa con altre condizioni).
func _ask_move_line(e: Dictionary) -> void:
	_moving = e
	_open_dialog("move", "Sposta la frase", "Sposta", _key)


func _open_dialog(mode: String, title: String, ok: String, key: String) -> void:
	if _known.is_empty():
		_known = DialogueSources.known_situations()
	_mode = mode
	_dialog.title = title
	_dialog.ok_button_text = ok
	var parts := key.split("@")
	_new_name.text = parts[0] if not parts.is_empty() else ""
	for tag: String in _new_checks:
		(_new_checks[tag] as CheckBox).button_pressed = parts.has(tag)
	_new_about.text = ""
	_new_about_how.select(0)
	for tag in parts:
		if tag.begins_with("su="):
			var who := tag.trim_prefix("su=")
			var how := 0
			if who.ends_with("+"):
				how = 1
			elif who.ends_with("-"):
				how = 2
			_new_about.text = who.trim_suffix("+").trim_suffix("-")
			_new_about_how.select(how)
	_refresh_new()
	_dialog.popup_centered()
	_new_name.grab_focus()


func _new_key() -> String:
	var key := _new_name.text.strip_edges()
	for tag: String in _new_checks:
		if (_new_checks[tag] as CheckBox).button_pressed:
			key += "@" + tag
	var who := _new_about.text.strip_edges().to_lower()
	if who != "":
		key += "@su=" + who + ["", "+", "-"][_new_about_how.selected]
	return key


func _refresh_new() -> void:
	var query := _new_name.text.strip_edges().to_lower()
	_new_list.clear()
	for s in _known:
		if query == "" or s.contains(query):
			_new_list.add_item(s)
	var key := _new_key()
	var problem := DialogueSources.check_key(key)
	var same := key == _key and _mode != "new"
	if problem != "":
		_new_preview.text = problem
	elif same:
		_new_preview.text = "È la situazione di adesso: cambia qualcosa."
	elif lines.has(key) and _mode != "new":
		_new_preview.text = "C'è già «%s»: le frasi si aggiungono a quelle." % DialogueSources.describe_key(key)
	elif lines.has(key):
		_new_preview.text = "C'è già: %s" % DialogueSources.describe_key(key)
	else:
		var known := _known.has(key.get_slice("@", 0).get_slice(":", 0))
		_new_preview.text = "%s%s" % [DialogueSources.describe_key(key), "" if known else "\nAttenzione: nessun abitante ha questa situazione. Se il gioco non la chiede, la frase non uscirà mai."]
	_dialog.get_ok_button().disabled = problem != "" or same or (lines.has(key) and _mode == "new")


func _on_new_key() -> void:
	var key := _new_key()
	if DialogueSources.check_key(key) != "":
		return
	if _mode == "rename":
		_rename_key(key)
		return
	if _mode == "move":
		_move_line(key)
		return
	if lines.has(key):
		return
	lines[key] = [{"testo": "", "nota": ""}]
	_touch()
	_key = key
	_fill_tree()
	_show_key(key)


func _rename_key(key: String) -> void:
	if key == _key or not lines.has(_key):
		return
	var moved: Array = lines[_key]
	lines.erase(_key)
	if lines.has(key):
		(lines[key] as Array).append_array(moved)
	else:
		lines[key] = moved
	_touch()
	status.emit("Ora è «%s» (Ricarica per tornare indietro, finché non salvi)." % DialogueSources.describe_key(key))
	_key = key
	_fill_tree()
	_show_key(key)


func _move_line(key: String) -> void:
	if key == _key or not lines.has(_key) or _moving.is_empty():
		return
	var list: Array = lines[_key]
	list.erase(_moving)
	if not lines.has(key):
		lines[key] = []
	(lines[key] as Array).append(_moving)
	if list.is_empty():
		lines.erase(_key)
	_moving = {}
	_touch()
	status.emit("Frase spostata in «%s»." % DialogueSources.describe_key(key))
	_key = key
	_fill_tree()
	_show_key(key)

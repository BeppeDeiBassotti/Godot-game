@tool
extends HSplitContainer
## Pagina «Argomenti»: a sinistra le domande che il giocatore può fare all'abitante, ad
## albero (un «seguito» compare dopo aver fatto la domanda sopra), a destra la scheda della
## domanda scelta: le tre risposte (superficie, mezza verità, verità) con la stima che
## serve, la bugia, cosa impara il giocatore, il segreto, gli effetti e una nota.
## Un campo lasciato al valore di partenza non si scrive nel file.

signal status(text: String)

## Come si chiamano i campi a parole, e un aiuto per ognuno.
const LABELS := {
	"id": ["Id", "Nome interno, senza spazi (per esempio b_corriera)."],
	"question": ["Domanda del giocatore", "La riga che compare nel menu."],
	"parent_id": ["Segue la domanda", "Id della domanda dopo cui compare (vuoto = domanda di primo livello)."],
	"about": ["Riguarda il posto o la persona", "Id del luogo o dell'abitante di cui parla (facoltativo)."],
	"answer_surface": ["Risposta in superficie", "Quello che dice a chiunque."],
	"min_rapport_surface": ["Stima per la superficie", "Da quanta stima in su risponde così (-100 = sempre)."],
	"answer_half": ["Mezza verità", "Quello che dice a chi gli sta un po' simpatico."],
	"min_rapport_half": ["Stima per la mezza verità", "Da quanta stima in su (0–100)."],
	"answer_truth": ["Verità", "Quello che dice solo a chi si fida davvero."],
	"min_rapport_truth": ["Stima per la verità", "Da quanta stima in su (0–100)."],
	"refusal": ["Rifiuto", "Cosa dice quando non vuole rispondere."],
	"lie": ["Bugia (copertura)", "La bugia che racconta per coprire il segreto."],
	"teaches_surface": ["Cosa impara (superficie)", "Conoscenze che il giocatore guadagna, separate da virgola."],
	"teaches_half": ["Cosa impara (mezza verità)", "Conoscenze, separate da virgola."],
	"teaches_truth": ["Cosa impara (verità)", "Conoscenze, separate da virgola."],
	"lie_teaches": ["Cosa impara dalla bugia", "Conoscenze (false) che restano al giocatore."],
	"requires_knowledge": ["Compare se sai", "La domanda compare solo se il giocatore sa queste cose (virgola)."],
	"hidden_by_knowledge": ["Sparisce se sai", "La domanda sparisce se il giocatore sa queste cose (virgola)."],
	"requires_any_clue": ["Compare con uno di questi indizi", "Id degli indizi, separati da virgola."],
	"during_actions": ["Solo mentre fa", "Attività dell'abitante (per esempio mangiare), separate da virgola."],
	"seen_things": ["Solo se hai visto", "Cose viste dal giocatore, separate da virgola."],
	"secret_id": ["Segreto", "Id del segreto che questa domanda tocca (facoltativo)."],
	"sensitivity": ["Delicatezza", "Quanto è delicata (0 = per niente, 10 = moltissimo)."],
	"affection_delta": ["Affetto dopo la risposta", "Quanto cambia l'affetto (anche negativo)."],
	"trust_delta": ["Fiducia dopo la risposta", "Quanto cambia la fiducia (anche negativa)."],
}
const NOTE_FIELD := "nota"

var npc: StringName
var topics: Array[Dictionary] = []
var dirty := false
var _current: Dictionary = {}
var _tree: Tree
var _form: VBoxContainer
var _blank := DialogueTopic.new()


func _ready() -> void:
	split_offset = 360
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 300
	add_child(left)
	_tree = Tree.new()
	_tree.hide_root = true
	_tree.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_tree.item_selected.connect(_on_selected)
	left.add_child(_tree)
	var buttons := HBoxContainer.new()
	left.add_child(buttons)
	for b: Array in [["+ Argomento", _add_topic.bind(false)], ["+ Seguito", _add_topic.bind(true)], ["Elimina", _remove_topic]]:
		var btn := Button.new()
		btn.text = b[0]
		btn.pressed.connect(b[1])
		buttons.add_child(btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_form = VBoxContainer.new()
	_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_form)


func open(npc_id: StringName) -> void:
	npc = npc_id
	topics = DialogueSources.load_topic_dicts(npc)
	dirty = false
	_current = {}
	_fill_tree()
	_show({})


func save() -> String:
	if not dirty:
		return ""
	var problems := DialogueSources.check_topics(topics)
	if not problems.is_empty():
		return "Argomenti NON salvati: %s" % problems[0]
	var err := DialogueSources.save_topic_dicts(npc, topics)
	if err == OK:
		err = DialogueSources.rebuild_topics(npc)
	if err != OK:
		return "Argomenti NON salvati: errore %s" % error_string(err)
	dirty = false
	return "Argomenti salvati (%d)" % topics.size()


func _fill_tree() -> void:
	_tree.clear()
	var root := _tree.create_item()
	var items := {}
	var ids := {}
	for d in topics:
		ids[String(d.get("id", ""))] = true
	# Prima i primi livelli, poi i seguiti sotto il padre (anche a più piani).
	var pending: Array[Dictionary] = topics.duplicate()
	var guard := 0
	while not pending.is_empty() and guard < 20:
		guard += 1
		var left: Array[Dictionary] = []
		for d in pending:
			var parent := String(d.get("parent_id", ""))
			var under: TreeItem = root
			if parent != "" and ids.has(parent):
				if not items.has(parent):
					left.append(d)
					continue
				under = items[parent]
			var item := _tree.create_item(under)
			item.set_text(0, String(d.get("question", "")) if String(d.get("question", "")) != "" else "(senza domanda)")
			item.set_tooltip_text(0, String(d.get("id", "")))
			item.set_metadata(0, String(d.get("id", "")))
			items[String(d.get("id", ""))] = item
			if d == _current:
				item.select(0)
		pending = left


func _on_selected() -> void:
	var item := _tree.get_selected()
	if item == null:
		return
	var id := String(item.get_metadata(0))
	for d in topics:
		if String(d.get("id", "")) == id:
			_show(d)
			return


func _show(d: Dictionary) -> void:
	_current = d
	for c in _form.get_children():
		c.queue_free()
	if d.is_empty():
		var l := Label.new()
		l.text = "Scegli una domanda a sinistra, oppure «+ Argomento» per farne una nuova.\nUn «seguito» è una domanda che compare solo dopo aver fatto quella sopra."
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_form.add_child(l)
		return
	var fields: Array[String] = DialogueSources.TOPIC_ORDER.duplicate()
	for p in _blank.get_property_list():
		var n: String = p["name"]
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and not fields.has(n):
			fields.append(n)
	for f in fields:
		_form.add_child(_field(d, f))
	_form.add_child(_note_field(d))


func _label(field: String) -> Label:
	var l := Label.new()
	var info: Array = LABELS.get(field, [field, ""])
	l.text = info[0]
	l.tooltip_text = "%s\n(campo: %s)" % [info[1], field]
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.add_theme_color_override(&"font_color", Color(0.85, 0.85, 0.6))
	return l


func _field(d: Dictionary, field: String) -> Control:
	var box := VBoxContainer.new()
	box.add_child(_label(field))
	var base: Variant = _blank.get(field)
	if field == "id" or field == "question":
		base = ""
	var value: Variant = d.get(field, base)
	if base is float:
		var spin := SpinBox.new()
		spin.min_value = -100
		spin.max_value = 100
		spin.step = 0.5
		spin.value = float(value)
		spin.value_changed.connect(func(v: float) -> void: _put(d, field, v, base))
		box.add_child(spin)
	elif base is Array:
		var line := LineEdit.new()
		line.text = ", ".join(PackedStringArray((value as Array).map(func(x: Variant) -> String: return String(x))))
		line.placeholder_text = "separati da virgola"
		line.text_changed.connect(func(t: String) -> void:
			var list: Array = []
			for part in t.split(",", false):
				if part.strip_edges() != "":
					list.append(part.strip_edges())
			_put(d, field, list, []))
		box.add_child(line)
	elif base is StringName or field == "id":
		var line := LineEdit.new()
		line.text = String(value)
		line.text_changed.connect(func(t: String) -> void:
			_put(d, field, t.strip_edges(), "")
			if field == "id" or field == "parent_id":
				_fill_tree())
		box.add_child(line)
	else:
		var text := TextEdit.new()
		text.text = String(value)
		text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		text.scroll_fit_content_height = true
		text.custom_minimum_size.y = 36
		text.text_changed.connect(func() -> void:
			_put(d, field, text.text, "")
			if field == "question":
				_fill_tree())
		box.add_child(text)
	return box


func _note_field(d: Dictionary) -> Control:
	var box := VBoxContainer.new()
	var l := Label.new()
	l.text = "Nota per chi scrive (non va nel gioco)"
	l.add_theme_color_override(&"font_color", Color(0.6, 0.85, 0.6))
	box.add_child(l)
	var text := TextEdit.new()
	text.text = String(d.get(NOTE_FIELD, ""))
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.scroll_fit_content_height = true
	text.custom_minimum_size.y = 36
	text.text_changed.connect(func() -> void: _put(d, NOTE_FIELD, text.text.strip_edges(), ""))
	box.add_child(text)
	return box


## Scrive il campo; un valore uguale a quello di partenza si toglie (id e domanda restano).
func _put(d: Dictionary, field: String, value: Variant, base: Variant) -> void:
	var same := false
	if base is float:
		same = is_equal_approx(float(value), float(base))
	elif base is Array:
		same = (value as Array).is_empty()
	else:
		same = String(value) == String(base)
	if same and field != "id" and field != "question":
		d.erase(field)
	else:
		d[field] = value
	_touch()


func _add_topic(as_followup: bool) -> void:
	var base := "%s_nuovo" % npc
	var id := base
	var n := 1
	var ids := {}
	for d in topics:
		ids[String(d.get("id", ""))] = true
	while ids.has(id):
		n += 1
		id = "%s_%d" % [base, n]
	var d := {"id": id, "question": "Nuova domanda?", "answer_surface": "..."}
	if as_followup:
		if _current.is_empty():
			status.emit("Per un seguito scegli prima la domanda a cui segue.")
			return
		d["parent_id"] = String(_current.get("id", ""))
	topics.append(d)
	_touch()
	_current = d
	_fill_tree()
	_show(d)


func _remove_topic() -> void:
	if _current.is_empty():
		return
	var id := String(_current.get("id", ""))
	for d in topics:
		if String(d.get("parent_id", "")) == id:
			status.emit("«%s» ha dei seguiti: elimina prima quelli." % id)
			return
	topics.erase(_current)
	_touch()
	status.emit("Eliminato «%s» (Ricarica per tornare indietro, finché non salvi)." % id)
	_current = {}
	_fill_tree()
	_show({})


func _touch() -> void:
	if not dirty:
		dirty = true
		status.emit("Argomenti cambiati: ricordati di premere Salva.")

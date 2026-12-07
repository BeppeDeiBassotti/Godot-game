@tool
extends VBoxContainer
## Pagina «Parole»: le parole che il giocatore scrive e che fanno scattare una
## parolaccia, un insulto o un insulto pesante. Valgono per tutti gli abitanti (non
## dipendono dall'abitante scelto in alto). Una parola per riga; «_» all'inizio o alla
## fine = parola intera da quel lato. Salva riscrive data/dialogue/parole.tres.

signal status(text: String)

const LISTS := [
	["swears", "Parolacce",
		"Parole dette così, non contro chi ascolta («cazzo, che freddo»). Chi è di chiesa o delicato si offende e alla seconda chiude il discorso; chi è sboccato ci ride; agli altri non fa niente."],
	["insults", "Insulti",
		"Parole contro chi ascolta («sei un cretino»). Calano affetto e fiducia; se c'è anche una parola volgare diventa un insulto pesante."],
	["vulgar", "Volgari",
		"Le parole che fanno di un insulto un insulto pesante: si ricorda per giorni, cala molto la fiducia, chi è fiero ti caccia. Valgono anche per il nome: se ti presenti con un nome volgare, l'abitante non lo prende."],
]

var dirty := false
var _edits: Dictionary = {}
var _try: LineEdit
var _try_result: Label


func _ready() -> void:
	var intro := Label.new()
	intro.text = "Valgono per tutti gli abitanti. Una parola per riga, senza accenti né punteggiatura. Una parola vale anche dentro una più lunga: «stronz» prende stronzo, stronza, stronzate. Metti «_» all'inizio o alla fine per dire «parola intera da quel lato»: «porco_» non prende «porcospino»."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.add_theme_color_override(&"font_color", Color(0.7, 0.7, 0.7))
	add_child(intro)

	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(row)
	for spec: Array in LISTS:
		var col := VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(col)
		var title := Label.new()
		title.text = String(spec[1])
		title.add_theme_font_size_override(&"font_size", 18)
		col.add_child(title)
		var help := Label.new()
		help.text = String(spec[2])
		help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		help.custom_minimum_size.y = 70
		help.add_theme_color_override(&"font_color", Color(0.7, 0.7, 0.7))
		col.add_child(help)
		var edit := TextEdit.new()
		edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
		edit.custom_minimum_size.y = 200
		edit.text_changed.connect(func() -> void:
			dirty = true
			_update_try())
		col.add_child(edit)
		_edits[spec[0]] = edit

	var try_row := HBoxContainer.new()
	add_child(try_row)
	var try_label := Label.new()
	try_label.text = "Prova una frase:"
	try_row.add_child(try_label)
	_try = LineEdit.new()
	_try.placeholder_text = "scrivi quello che direbbe il giocatore, per esempio «sei proprio un cretino»"
	_try.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_try.text_changed.connect(func(_t: String) -> void: _update_try())
	try_row.add_child(_try)
	_try_result = Label.new()
	_try_result.custom_minimum_size.x = 320
	try_row.add_child(_try_result)
	load_lists()


## Le parole non dipendono dall'abitante: si rileggono e basta.
func open(_npc: StringName) -> void:
	load_lists()


func load_lists() -> void:
	if _edits.is_empty():
		return
	WordLists.use(null)
	var w := WordLists.current()
	for key: String in _edits:
		(_edits[key] as TextEdit).text = "\n".join(_shown(w.get(key)))
	dirty = false
	_update_try()


## Salva gli elenchi in data/dialogue/parole.tres. Restituisce cosa è successo, o "".
func save() -> String:
	if not dirty:
		return ""
	var w := current_lists()
	for key: String in _edits:
		if (w.get(key) as Array).is_empty():
			return "Parole NON salvate: l'elenco «%s» è vuoto (lascia almeno una parola)." % _title(key)
	var err := ResourceSaver.save(w, WordLists.PATH)
	if err != OK:
		return "Parole NON salvate (errore %d)." % err
	WordLists.use(null)
	load_lists()
	return "Parole salvate."


## Gli elenchi come sono scritti adesso nella pagina.
func current_lists() -> WordLists:
	var w := WordLists.new()
	for key: String in _edits:
		w.set(key, WordLists.clean(_stored((_edits[key] as TextEdit).text.split("\n"))))
	return w


func _update_try() -> void:
	if _try == null:
		return
	var text := _try.text
	if text.strip_edges() == "":
		_try_result.text = ""
		return
	var w := current_lists()
	var t := KeywordReader.normalise(text)
	var insult := WordLists.find_in(t, w.insults)
	var vulgar := WordLists.find_in(t, w.vulgar)
	var swear := WordLists.find_in(t, w.swears)
	if insult != "":
		_try_result.text = "→ insulto pesante (%s, %s)" % [insult, vulgar] if vulgar != "" else "→ insulto (%s)" % insult
	elif swear != "":
		_try_result.text = "→ parolaccia (%s)" % swear
	elif vulgar != "":
		_try_result.text = "→ volgare (%s), ma non è né insulto né parolaccia" % vulgar
	else:
		_try_result.text = "→ nessuna parola degli elenchi"


func _title(key: String) -> String:
	for spec: Array in LISTS:
		if spec[0] == key:
			return String(spec[1])
	return key


## Spazi ai lati → «_» per vederli.
static func _shown(words: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for raw: Variant in words:
		var w := String(raw)
		out.append(("_" if w.begins_with(" ") else "") + w.strip_edges() + ("_" if w.ends_with(" ") else ""))
	return out


## «_» ai lati → spazi, come li vuole WordLists.
static func _stored(lines: PackedStringArray) -> Array:
	var out: Array = []
	for raw in lines:
		var w := raw.strip_edges()
		var lead := w.begins_with("_")
		var trail := w.ends_with("_") and w.length() > 1
		w = w.trim_prefix("_").trim_suffix("_")
		if w.strip_edges() == "":
			continue
		out.append((" " if lead else "") + w + (" " if trail else ""))
	return out

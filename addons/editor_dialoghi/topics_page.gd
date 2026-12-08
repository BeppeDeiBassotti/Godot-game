@tool
extends HSplitContainer
## Pagina «Argomenti»: a sinistra le domande che il giocatore può fare all'abitante, ad
## albero (un «seguito» compare dopo aver fatto la domanda sopra), a destra la scheda della
## domanda scelta, divisa in riquadri: la domanda, le risposte (ognuna con la stima che serve
## e cosa scopre il giocatore), la bugia, quando compare, segreto ed effetti, la nota.
## Ogni campo ha sotto la sua spiegazione. Le etichette di quello che il giocatore sa sono
## pulsanti: cliccandoli si vede cosa vogliono dire nel taccuino e dove sono usate.
## Un campo lasciato al valore di partenza non si scrive nel file.

signal status(text: String)
## Chiede alla scheda di aprire una scena su un riquadro (lo fa editor_main.gd).
signal open_scene(path: String, knot: String)

## Nome breve del campo e spiegazione: {n} = l'abitante aperto, "il giocatore" = tu.
## Le regole sono quelle di DialogueSession.ask_topic() e DialogueTopic.level_for().
const HELP := {
	"id": ["Nome interno", "Il nome con cui il gioco riconosce questa domanda. Senza spazi; di solito non serve cambiarlo."],
	"question": ["Domanda del giocatore", "La frase che il giocatore dice a {n}: è la riga che compare nel menu del dialogo."],
	"parent_id": ["Segue la domanda", "Se ne scegli una, questa domanda compare solo dopo che il giocatore ha fatto quella (è un «seguito»). «Nessuna» = compare subito tra le domande di {n}."],
	"about": ["Parla di", "Il posto o la persona di cui parla la domanda (per esempio fermata, rosa). {n} e il paese se lo ricordano così: «il forestiero fa domande su…». Facoltativo."],
	"answer_surface": ["Risposta in superficie", "Cosa risponde {n} a chiunque, anche a uno sconosciuto."],
	"answer_half": ["Mezza verità", "Cosa risponde {n} a chi gli sta un po' simpatico: dice qualcosa in più, ma non tutto. Vuota = non c'è questo livello."],
	"answer_truth": ["Verità", "Cosa risponde {n} solo a chi si è guadagnato la sua fiducia: la verità intera. Vuota = non c'è questo livello."],
	"min_rapport_surface": ["stima minima", "Quanto {n} deve stimare il giocatore per dare questa risposta (da -100 a 100; la stima è la fiducia, più metà dell'affetto, meno metà del sospetto). -100 = sempre."],
	"min_rapport_half": ["stima minima", "Quanto {n} deve stimare il giocatore per dare la mezza verità (da -100 a 100)."],
	"min_rapport_truth": ["stima minima", "Quanto {n} deve stimare il giocatore per dire la verità, o la bugia al suo posto (da -100 a 100)."],
	"again_surface": ["Se glielo richiedi", "La versione breve che {n} dice, dopo il suo «te l'ho già detto», quando il giocatore gli richiede la risposta in superficie. Vuota = ripete la risposta intera."],
	"again_half": ["Se glielo richiedi", "La versione breve della mezza verità, quando il giocatore gliela richiede. Vuota = la ripete intera."],
	"again_truth": ["Se glielo richiedi", "La versione breve della verità, quando il giocatore gliela richiede. Vuota = la ripete intera."],
	"lie_again": ["Se glielo richiedi", "La bugia breve quando il giocatore gliela richiede. Vuota = la ripete intera."],
	"question_again": ["Come il giocatore la richiede", "Dopo che {n} ha risposto una volta, nel menu la domanda cambia: il gioco sceglie tra queste frasi (una per riga) e la domanda di sempre con davanti «Stavo pensando…», «Scusa, di nuovo…» e simili. {n} risponde con il suo «te l'ho già detto» e la versione breve; se il giocatore insiste ancora, si spazientisce secondo il suo carattere."],
	"teaches_surface": ["Il giocatore scopre", "Cosa viene a sapere il giocatore quando {n} dà la risposta in superficie."],
	"teaches_half": ["Il giocatore scopre", "Cosa viene a sapere il giocatore quando {n} dà la mezza verità."],
	"teaches_truth": ["Il giocatore scopre", "Cosa viene a sapere il giocatore quando {n} dice la verità."],
	"refusal": ["Rifiuto", "Cosa dice {n} quando la stima del giocatore è sotto anche quella della risposta in superficie, cioè non ha niente da dirgli. Vale finché non gli ha mai risposto; se il giocatore insiste, passa ad «ancora?» e poi a «basta». Vuoto = una frase di rifiuto con la sua voce di sempre."],
	"lie": ["Bugia", "Quello che {n} racconta al posto della verità per coprire un segreto. Non ha una stima sua: entra in gioco quando la stima basterebbe per la verità, e allora {n} mente a caso, più spesso quanto più sospetta del giocatore e quanto meno è onesto di carattere (da 2 volte su 10 fino a 9 su 10). Detta una volta, la ripete. Vuota = su questa domanda {n} non mente."],
	"lie_base": ["Quanto spesso mente", "Le bugie di partenza di {n} su questa domanda, in percento: 20 = normale, 0 = mente solo se sospetta del giocatore o è disonesto, 90 = quasi sempre. Al numero si aggiungono il sospetto verso il giocatore e la poca onestà di {n} (massimo 9 volte su 10)."],
	"lie_teaches": ["Il giocatore crede", "Cosa si mette in testa il giocatore se {n} gli racconta la bugia: una cosa falsa, che più avanti può smascherare."],
	"requires_knowledge": ["Compare se il giocatore sa", "La domanda compare nel menu solo se il giocatore ha già scoperto tutte queste cose (da {n} o da altri). Vuoto = sempre."],
	"hidden_by_knowledge": ["Sparisce se il giocatore sa", "La domanda non compare più se il giocatore ha già scoperto una di queste cose."],
	"requires_any_clue": ["Compare dopo l'indizio", "La domanda compare solo dopo che il giocatore ha trovato almeno uno di questi indizi (una lattina vista, una lettera letta…). Id separati da virgola; vuoto = sempre."],
	"during_actions": ["Solo mentre {n} fa", "La domanda compare, in cima, solo mentre {n} sta facendo una di queste attività (per esempio mangiare, intagliare). Separate da virgola; vuoto = sempre."],
	"seen_things": ["…o se il giocatore ha visto", "Insieme a «Solo mentre», la domanda compare anche se il giocatore ha guardato da vicino una di queste cose (per esempio intagliare@casa_ernesto)."],
	"secret_id": ["Segreto", "Il segreto a cui la domanda si avvicina. Se è suo, {n} a volte cambia discorso invece di sbottonarsi, e la mezza verità e la verità diventano indizi per il giocatore. Vuoto = nessuno."],
	"sensitivity": ["Sospetto", "Quanto sale il sospetto di {n} verso il giocatore ogni volta che fa questa domanda (0–100). Più sospetto = più bugie."],
	"affection_delta": ["Affetto", "Quanto cambia l'affetto di {n} per il giocatore quando risponde (anche negativo)."],
	"trust_delta": ["Fiducia", "Quanto cambia la fiducia di {n} nel giocatore quando risponde (anche negativa)."],
}
## Nomi e spiegazioni che cambiano col tipo di domanda (DialogueTopic.Style): 1 = normale, 2 = scomoda.
const STYLE_HELP := {
	1: {
		"answer_surface": ["Superficiale", "Cosa risponde {n} a chiunque: taglia corto, ma non mente."],
		"answer_half": ["Dettagliata", "Con un po' di stima {n} racconta di più. Vuota = non c'è questo livello."],
		"answer_truth": ["Profonda", "Con tanta stima {n} si apre del tutto. Vuota = non c'è questo livello."],
		"min_rapport_truth": ["stima minima", "Quanto {n} deve stimare il giocatore per la risposta profonda (da -100 a 100)."],
		"lie": ["Bugia per gioco", "Su una domanda normale {n} non mente mai, a meno che sia «caotico» di carattere: allora ogni tanto racconta questa per divertirsi, al posto di qualsiasi risposta. Vuota = mai."],
		"lie_base": ["Quanto spesso, se è caotico", "In percento: quante volte su cento un caotico dice la bugia per gioco (massimo 90)."],
	},
	2: {
		"answer_surface": ["Svia (se è onesto)", "Con poca stima, se {n} è onesto di carattere non mente: svia, fa il vago («Ma che ne so»). Vuota = cambia discorso con le sue parole."],
		"answer_half": ["Mezza verità", "Con un po' di stima {n} ammette a metà. Vuota = non c'è questo livello."],
		"answer_truth": ["Verità", "Con tanta stima {n} confessa. Vuota = non c'è questo livello."],
		"min_rapport_surface": ["stima minima", "Sotto questa stima {n} non risponde proprio (rifiuto). -100 = risponde sempre, almeno con la bugia o sviando."],
		"lie": ["Bugia (se non è onesto)", "Con poca stima, se {n} è disonesto di carattere dice questa per coprirsi, sempre, al posto di sviare. Detta una volta, ci resta finché la stima non sale. Vuota = svia anche lui."],
	},
}
const STYLE_NAMES := ["Vecchio stile (bugia a caso al posto della verità)", "Normale: superficiale, dettagliata, profonda", "Scomoda: bugia o svia, mezza verità, verità"]
const LEVELS := [
	["answer_surface", "min_rapport_surface", "teaches_surface"],
	["answer_half", "min_rapport_half", "teaches_half"],
	["answer_truth", "min_rapport_truth", "teaches_truth"],
]
const NOTE_FIELD := "nota"
const KNOWLEDGE_LIKE := ["teaches_surface", "teaches_half", "teaches_truth", "lie_teaches", "requires_knowledge", "hidden_by_knowledge"]
const TITLE_COLOR := Color(0.95, 0.85, 0.55)
const HELP_COLOR := Color(0.62, 0.62, 0.62)

var npc: StringName
var topics: Array[Dictionary] = []
var dirty := false
var _current: Dictionary = {}
var _tree: Tree
var _form: VBoxContainer
var _blank := DialogueTopic.new()
var _labels: Array[String] = []
var _label_popup: PopupPanel
var _picker: ConfirmationDialog
var _picker_search: LineEdit
var _picker_list: ItemList
var _picker_target: Array = []
var _picker_field := ""
## Cosa offre la finestra di scelta: [[id, descrizione], …]; e se aggiunge a un elenco o sostituisce.
var _picker_items: Array = []
var _picker_adds := true
## Campi che vogliono un nome già esistente: quale elenco proporre.
const CHOOSERS := {"secret_id": "segreto", "about": "posto", "requires_any_clue": "indizio"}


func _ready() -> void:
	split_offset = 340
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 280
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
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	scroll.add_child(margin)
	_form = VBoxContainer.new()
	_form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_form.add_theme_constant_override(&"separation", 10)
	margin.add_child(_form)
	_label_popup = PopupPanel.new()
	add_child(_label_popup)
	_build_picker()


func open(npc_id: StringName) -> void:
	npc = npc_id
	topics = DialogueSources.load_topic_dicts(npc)
	_labels = DialogueSources.knowledge_labels(topics)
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


## Sceglie la domanda con questo id (anche da un rimando).
func select_topic(id: String) -> void:
	for d in topics:
		if String(d.get("id", "")) == id:
			_current = d
			_fill_tree()
			_show(d)
			return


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
		var rest: Array[Dictionary] = []
		for d in pending:
			var parent := String(d.get("parent_id", ""))
			var under: TreeItem = root
			if parent != "" and ids.has(parent):
				if not items.has(parent):
					rest.append(d)
					continue
				under = items[parent]
			var item := _tree.create_item(under)
			if item == null:
				return  # l'albero è occupato (un clic in corso): si rifà alla prossima scelta
			var q := String(d.get("question", ""))
			item.set_text(0, q if q != "" else "(senza domanda)")
			item.set_tooltip_text(0, String(d.get("id", "")))
			item.set_metadata(0, String(d.get("id", "")))
			items[String(d.get("id", ""))] = item
			if is_same(d, _current):
				item.select(0)
		pending = rest


func _on_selected() -> void:
	var item := _tree.get_selected()
	if item != null and not is_same(_current, _find(String(item.get_metadata(0)))):
		# l'albero non si può rifare mentre il clic lo sta selezionando: dopo
		select_topic.call_deferred(String(item.get_metadata(0)))


func _find(id: String) -> Dictionary:
	for d in topics:
		if String(d.get("id", "")) == id:
			return d
	return {}


# --- la scheda ----------------------------------------------------------------------------

func _show(d: Dictionary) -> void:
	_current = d
	for c in _form.get_children():
		c.queue_free()
	if d.is_empty():
		_form.add_child(_help_label("Scegli una domanda a sinistra, oppure «+ Argomento» per farne una nuova.\nUn «seguito» è una domanda che compare solo dopo aver fatto quella sopra."))
		return
	var who := _who()
	var box := _section("La domanda")
	box.add_child(_text_field(d, "question"))
	box.add_child(_parent_field(d))
	box.add_child(_line_field(d, "about"))
	box.add_child(_lines_field(d, "question_again"))

	box = _section("Le risposte di %s" % who)
	box.add_child(_style_field(d))
	var style := int(d.get("style", 0))
	if style == DialogueTopic.Style.AWKWARD:
		box.add_child(_lie_block(d, false))
	for lvl: Array in LEVELS:
		box.add_child(_answer_block(d, lvl[0], lvl[1], lvl[2]))
	box.add_child(_text_field(d, "refusal"))

	if style != DialogueTopic.Style.AWKWARD:
		box = _section("Bugia per gioco (solo se %s è caotico)" % who if style == DialogueTopic.Style.PLAIN else "La bugia")
		box.add_child(_lie_block(d, true))

	box = _section("Quando compare la domanda")
	box.add_child(_labels_field(d, "requires_knowledge"))
	box.add_child(_labels_field(d, "hidden_by_knowledge"))
	box.add_child(_list_field(d, "requires_any_clue"))
	box.add_child(_list_field(d, "during_actions"))
	box.add_child(_list_field(d, "seen_things"))

	box = _section("Segreto ed effetti")
	box.add_child(_line_field(d, "secret_id"))
	box.add_child(_numbers_row(d, ["sensitivity", "affection_delta", "trust_delta"]))

	box = _section("Per chi scrive")
	var id_box := _line_field(d, "id")
	if not d.has("_nuovo"):
		# Le partite salvate ricordano le domande per nome: cambiarlo le confonderebbe.
		for c in id_box.find_children("*", "LineEdit", true, false):
			(c as LineEdit).editable = false
		id_box.tooltip_text = "Non si cambia: le partite salvate ricordano la domanda con questo nome."
	box.add_child(id_box)
	box.add_child(_note_field(d))

	# Un campo nuovo di DialogueTopic che l'editor non conosce ancora: in fondo, semplice.
	var extra: Array[String] = []
	for p in _blank.get_property_list():
		var n: String = p["name"]
		if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) and not HELP.has(n) and n != "style":
			extra.append(n)
	if not extra.is_empty():
		box = _section("Altro")
		for f in extra:
			box.add_child(_line_field(d, f))


func _who() -> String:
	return String(npc).capitalize()


func _help_text(field: String) -> String:
	return String((_help_row(field))[1]).replace("{n}", _who())


func _name(field: String) -> String:
	return String((_help_row(field))[0]).replace("{n}", _who())


func _help_row(field: String) -> Array:
	var style := int(_current.get("style", 0))
	var own: Dictionary = STYLE_HELP.get(style, {})
	return own.get(field, HELP.get(field, [field, ""]))


## Un riquadro con il titolo: restituisce dove mettere i campi.
func _section(title: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1, 1, 1, 0.04)
	style.border_color = Color(1, 1, 1, 0.10)
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(10)
	panel.add_theme_stylebox_override(&"panel", style)
	_form.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	panel.add_child(box)
	var l := Label.new()
	l.text = title
	l.add_theme_font_size_override(&"font_size", 17)
	box.add_child(l)
	return box


func _title_label(field: String) -> Label:
	var l := Label.new()
	l.text = _name(field)
	l.tooltip_text = "%s\n(campo: %s)" % [_help_text(field), field]
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.add_theme_color_override(&"font_color", TITLE_COLOR)
	return l


func _help_label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override(&"font_color", HELP_COLOR)
	l.add_theme_font_size_override(&"font_size", 13)
	return l


func _field_box(field: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	box.add_child(_title_label(field))
	return box


func _base(field: String) -> Variant:
	return "" if field == "id" or field == "question" else _blank.get(field)


func _text_edit(d: Dictionary, field: String) -> TextEdit:
	var text := TextEdit.new()
	text.text = String(d.get(field, _base(field)))
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.scroll_fit_content_height = true
	text.custom_minimum_size.y = 34
	text.text_changed.connect(func() -> void:
		_put(d, field, text.text, "")
		if field == "question":
			_fill_tree())
	return text


func _text_field(d: Dictionary, field: String) -> Control:
	var box := _field_box(field)
	box.add_child(_text_edit(d, field))
	return box


func _line_field(d: Dictionary, field: String) -> Control:
	var box := _field_box(field)
	var line := LineEdit.new()
	line.text = String(d.get(field, _base(field)))
	line.custom_minimum_size.x = 260
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	line.text_changed.connect(func(t: String) -> void:
		_put(d, field, t.strip_edges(), "")
		if field == "id":
			_fill_tree())
	if CHOOSERS.has(field):
		var row := HBoxContainer.new()
		row.add_child(line)
		row.add_child(_choose_button(d, field, false))
		box.add_child(row)
	else:
		box.add_child(line)
	return box


func _choose_button(d: Dictionary, field: String, adds: bool) -> Button:
	var b := Button.new()
	b.text = "Scegli…"
	b.tooltip_text = "Scegli tra quelli che esistono già"
	b.pressed.connect(func() -> void:
		var items := DialogueSources.name_choices(String(CHOOSERS[field]))
		_open_picker(d, field, items, adds, "Scegli: %s" % _name(field)))
	return b


func _list_field(d: Dictionary, field: String) -> Control:
	var box := _field_box(field)
	var line := LineEdit.new()
	line.text = ", ".join(PackedStringArray((d.get(field, []) as Array).map(func(x: Variant) -> String: return String(x))))
	line.placeholder_text = "separati da virgola"
	line.text_changed.connect(func(t: String) -> void:
		var list: Array = []
		for part in t.split(",", false):
			if part.strip_edges() != "":
				list.append(part.strip_edges())
		_put(d, field, list, []))
	if CHOOSERS.has(field):
		var row := HBoxContainer.new()
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(line)
		row.add_child(_choose_button(d, field, true))
		box.add_child(row)
	else:
		box.add_child(line)
	return box


func _spin(d: Dictionary, field: String) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = 0 if field in ["lie_base", "sensitivity"] else -100
	spin.max_value = 90 if field == "lie_base" else 100
	spin.step = 1
	spin.custom_arrow_step = 5
	spin.custom_minimum_size.x = 90
	spin.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	spin.value = float(d.get(field, _base(field)))
	spin.tooltip_text = _help_text(field)
	spin.value_changed.connect(func(v: float) -> void: _put(d, field, v, _base(field)))
	return spin


## Una riga di numeri piccoli uno accanto all'altro, ognuno con il suo nome.
func _numbers_row(d: Dictionary, fields: Array) -> Control:
	var box := VBoxContainer.new()
	var row := HFlowContainer.new()
	row.add_theme_constant_override(&"h_separation", 18)
	box.add_child(row)
	var helps := PackedStringArray()
	for f: String in fields:
		var cell := HBoxContainer.new()
		cell.add_child(_title_label(f))
		cell.add_child(_spin(d, f))
		row.add_child(cell)
		helps.append("%s: %s" % [_name(f), _help_text(f)])
	return box


## Una risposta: titolo con la stima minima accanto, il testo, cosa scopre il giocatore.
func _answer_block(d: Dictionary, text_field: String, rapport_field: String, teaches_field: String) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	var head := HBoxContainer.new()
	head.add_child(_title_label(text_field))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	var sl := _title_label(rapport_field)
	sl.add_theme_color_override(&"font_color", HELP_COLOR)
	head.add_child(sl)
	head.add_child(_spin(d, rapport_field))
	box.add_child(head)
	box.add_child(_text_edit(d, text_field))
	box.add_child(_again_row(d, text_field.replace("answer_", "again_")))
	var teach := HBoxContainer.new()
	var tl := _title_label(teaches_field)
	tl.add_theme_font_size_override(&"font_size", 13)
	teach.add_child(tl)
	teach.add_child(_chips(d, teaches_field))
	box.add_child(teach)
	return box


## «Se glielo richiedi»: una riga piccola sotto la risposta, con la spiegazione nel suggerimento.
func _again_row(d: Dictionary, field: String) -> Control:
	var row := HBoxContainer.new()
	var l := _title_label(field)
	l.add_theme_font_size_override(&"font_size", 13)
	row.add_child(l)
	var line := LineEdit.new()
	line.text = String(d.get(field, ""))
	line.placeholder_text = "vuoto = ripete tutta la risposta"
	line.tooltip_text = _help_text(field)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.text_changed.connect(func(t: String) -> void: _put(d, field, t, ""))
	row.add_child(line)
	return row


## Le frasi una per riga (per «Come il giocatore la richiede»).
func _lines_field(d: Dictionary, field: String) -> Control:
	var box := _field_box(field)
	var text := TextEdit.new()
	text.text = "\n".join(PackedStringArray((d.get(field, []) as Array).map(func(x: Variant) -> String: return String(x))))
	text.placeholder_text = "una frase per riga"
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.scroll_fit_content_height = true
	text.custom_minimum_size.y = 34
	text.text_changed.connect(func() -> void:
		var list: Array = []
		for part in text.text.split("\n", false):
			if part.strip_edges() != "":
				list.append(part.strip_edges())
		_put(d, field, list, []))
	box.add_child(text)
	return box


func _parent_field(d: Dictionary) -> Control:
	var box := _field_box("parent_id")
	var menu := OptionButton.new()
	menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	menu.custom_minimum_size.x = 260
	menu.add_item("Nessuna (domanda principale)")
	menu.set_item_metadata(0, "")
	var own := String(d.get("id", ""))
	var now := String(d.get("parent_id", ""))
	for t in topics:
		var id := String(t.get("id", ""))
		if id == own:
			continue
		menu.add_item(String(t.get("question", id)))
		menu.set_item_metadata(menu.item_count - 1, id)
		if id == now:
			menu.select(menu.item_count - 1)
	menu.item_selected.connect(func(i: int) -> void:
		_put(d, "parent_id", String(menu.get_item_metadata(i)), "")
		_fill_tree())
	box.add_child(menu)
	return box


func _labels_field(d: Dictionary, field: String) -> Control:
	var box := _field_box(field)
	box.add_child(_chips(d, field))
	return box


## Le etichette come pulsanti (clic = cosa vuol dire e dove si usa, ✕ = togli) più «+».
func _chips(d: Dictionary, field: String) -> Control:
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for x: Variant in d.get(field, []):
		var label := String(x)
		var chip := HBoxContainer.new()
		chip.add_theme_constant_override(&"separation", 0)
		var b := Button.new()
		b.text = label
		var title := DialogueSources.knowledge_title(label)
		b.tooltip_text = ("Nel taccuino: «%s»" % title if title != "" else "Questa etichetta non ha ancora un titolo nel taccuino.") + "\nClic: cosa vuol dire e dove si usa."
		if title == "":
			b.add_theme_color_override(&"font_color", Color(1.0, 0.6, 0.5))
		b.pressed.connect(_show_label.bind(label, b))
		chip.add_child(b)
		var del := Button.new()
		del.text = "✕"
		del.tooltip_text = "Togli questa etichetta"
		del.pressed.connect(func() -> void:
			var now: Array = (d.get(field, []) as Array).duplicate()
			now.erase(label)
			_put(d, field, now, [])
			_show(d))
		chip.add_child(del)
		flow.add_child(chip)
	var add := Button.new()
	add.text = "+"
	add.tooltip_text = "Aggiungi un'etichetta"
	add.pressed.connect(_pick_label.bind(d, field))
	flow.add_child(add)
	return flow


func _note_field(d: Dictionary) -> Control:
	var box := VBoxContainer.new()
	var l := Label.new()
	l.text = "Nota"
	l.add_theme_color_override(&"font_color", Color(0.6, 0.85, 0.6))
	box.add_child(l)
	box.add_child(_help_label("Per te: idee, cose da rivedere. Il gioco non la usa."))
	var text := TextEdit.new()
	text.text = String(d.get(NOTE_FIELD, ""))
	text.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	text.scroll_fit_content_height = true
	text.custom_minimum_size.y = 34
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


# --- etichette: cosa vogliono dire e dove si usano -----------------------------------------

func _show_label(label: String, from: Control) -> void:
	for c in _label_popup.get_children():
		c.queue_free()
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 460
	box.add_theme_constant_override(&"separation", 6)
	_label_popup.add_child(box)
	var head := Label.new()
	head.text = label
	head.add_theme_font_size_override(&"font_size", 16)
	box.add_child(head)
	var title := DialogueSources.knowledge_title(label)
	box.add_child(_help_label("Nel taccuino del giocatore: «%s»" % title if title != "" else "Non ha ancora un titolo nel taccuino: dimmelo e lo aggiungo (sta in sim/dialogue/notebook_titles.gd)."))
	var uses := DialogueSources.knowledge_usages(label, npc, topics)
	var l := Label.new()
	l.text = "Dove si usa (%d):" % uses.size()
	l.add_theme_color_override(&"font_color", TITLE_COLOR)
	box.add_child(l)
	for u in uses:
		var b := Button.new()
		b.text = String(u["what"])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size.x = 440
		match String(u["kind"]):
			"argomento":
				if String(u["npc"]) == String(npc):
					b.tooltip_text = "Apri questa domanda"
					b.pressed.connect(func() -> void:
						_label_popup.hide()
						select_topic(String(u["id"])))
				else:
					b.disabled = true
					b.tooltip_text = "Domanda di un altro abitante (non ancora nell'editor)"
			"scena":
				b.tooltip_text = "Apri la scena su questo riquadro"
				b.pressed.connect(func() -> void:
					_label_popup.hide()
					open_scene.emit(String(u["path"]), String(u.get("knot", ""))))
			_:
				b.disabled = true
				b.tooltip_text = String(u.get("path", ""))
		box.add_child(b)
	var at := Vector2i(from.get_screen_position() + Vector2(0, from.size.y))
	_label_popup.popup(Rect2i(at, Vector2i(480, 10)))


func _build_picker() -> void:
	_picker = ConfirmationDialog.new()
	_picker.title = "Aggiungi un'etichetta"
	_picker.ok_button_text = "Aggiungi"
	_picker.confirmed.connect(_on_pick)
	add_child(_picker)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 420)
	_picker.add_child(box)
	box.add_child(_help_label("Cerca, poi clicca un nome (doppio clic per prenderlo subito). Puoi anche scrivere un nome nuovo: minuscolo, con _ al posto degli spazi."))
	_picker_search = LineEdit.new()
	_picker_search.placeholder_text = "Cerca o scrivi un nome nuovo…"
	_picker_search.text_changed.connect(func(_t: String) -> void: _fill_picker())
	box.add_child(_picker_search)
	_picker_list = ItemList.new()
	_picker_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_picker_list.item_selected.connect(func(i: int) -> void: _picker_search.text = String(_picker_list.get_item_metadata(i)))
	_picker_list.item_activated.connect(func(_i: int) -> void:
		_on_pick()
		_picker.hide())
	box.add_child(_picker_list)


func _pick_label(d: Dictionary, field: String) -> void:
	var items: Array = []
	for label in _labels:
		items.append([label, DialogueSources.knowledge_title(label)])
	_open_picker(d, field, items, true, "Aggiungi un'etichetta")


func _open_picker(d: Dictionary, field: String, items: Array, adds: bool, title: String) -> void:
	_picker_target = [d]
	_picker_field = field
	_picker_items = items
	_picker_adds = adds
	_picker.title = title
	_picker.ok_button_text = "Aggiungi" if adds else "Scegli"
	_picker_search.text = ""
	_fill_picker()
	_picker.popup_centered()
	_picker_search.grab_focus()


func _fill_picker() -> void:
	var q := _picker_search.text.strip_edges().to_lower()
	_picker_list.clear()
	for it: Array in _picker_items:
		var id := String(it[0])
		var desc := String(it[1])
		if q != "" and not id.contains(q) and not desc.to_lower().contains(q):
			continue
		_picker_list.add_item("%s   —   %s" % [id, desc] if desc != "" else id)
		_picker_list.set_item_metadata(_picker_list.item_count - 1, id)


func _on_pick() -> void:
	var value := _picker_search.text.strip_edges().to_lower().replace(" ", "_")
	if value == "" or _picker_target.is_empty():
		return
	var d: Dictionary = _picker_target[0]
	if _picker_adds:
		var now: Array = (d.get(_picker_field, []) as Array).duplicate()
		if not now.has(value):
			now.append(value)
		_put(d, _picker_field, now, [])
		if KNOWLEDGE_LIKE.has(_picker_field) and not _labels.has(value):
			_labels.append(value)
			_labels.sort()
	else:
		_put(d, _picker_field, value, "")
	_show(d)


# --- aggiungere e togliere ------------------------------------------------------------------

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
	var d := {"id": id, "question": "Nuova domanda?", "answer_surface": "...", "_nuovo": true}
	if as_followup:
		if _current.is_empty():
			status.emit("Per un seguito scegli prima la domanda a cui segue.")
			return
		d["parent_id"] = String(_current.get("id", ""))
	topics.append(d)
	_touch()
	select_topic(id)


func _remove_topic() -> void:
	if _current.is_empty():
		return
	var id := String(_current.get("id", ""))
	for d in topics:
		if String(d.get("parent_id", "")) == id:
			status.emit("«%s» ha dei seguiti: elimina prima quelli." % id)
			return
	for i in topics.size():
		if is_same(topics[i], _current):
			topics.remove_at(i)
			break
	_touch()
	status.emit("Eliminato «%s» (Ricarica per tornare indietro, finché non salvi)." % id)
	_current = {}
	_fill_tree()
	_show({})


func _touch() -> void:
	if not dirty:
		dirty = true
		status.emit("Argomenti cambiati: ricordati di premere Salva.")


## «Tipo di domanda»: normale o scomoda (le domande vecchie restano come prima finché non le cambi).
func _style_field(d: Dictionary) -> Control:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = "Tipo di domanda"
	l.tooltip_text = "Normale: %s non mente mai, con più stima racconta di più.\nScomoda: c'è qualcosa da nascondere; con poca stima mente (se è disonesto) o svia (se è onesto), poi ammette a metà, poi confessa.\nVecchio stile: come prima, la bugia a volte al posto della verità." % _who()
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	l.add_theme_color_override(&"font_color", TITLE_COLOR)
	row.add_child(l)
	var menu := OptionButton.new()
	var now := int(d.get("style", 0))
	for i in STYLE_NAMES.size():
		if i == 0 and now != 0:
			continue  # al vecchio stile non si torna
		menu.add_item(String(STYLE_NAMES[i]), i)
	menu.select(menu.get_item_index(now))
	menu.item_selected.connect(func(index: int) -> void:
		_put(d, "style", menu.get_item_id(index), 0)
		_show.call_deferred(d))
	row.add_child(menu)
	return row


## La bugia: il testo, la versione corta, cosa crede il giocatore (e quanto spesso, se serve).
func _lie_block(d: Dictionary, with_chance: bool) -> Control:
	var box := VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 2)
	box.add_child(_text_field(d, "lie"))
	if with_chance:
		box.add_child(_numbers_row(d, ["lie_base"]))
	box.add_child(_again_row(d, "lie_again"))
	var teach := HBoxContainer.new()
	var tl := _title_label("lie_teaches")
	tl.add_theme_font_size_override(&"font_size", 13)
	teach.add_child(tl)
	teach.add_child(_chips(d, "lie_teaches"))
	box.add_child(teach)
	return box

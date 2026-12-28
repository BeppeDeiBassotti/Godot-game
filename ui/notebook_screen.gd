class_name NotebookScreen
extends CanvasLayer
## Il taccuino del giocatore (tasto J): le pagine Voci, Persone, Indizi, Segreti,
## In sospeso, Bugie, Casa e Momenti. Non decide niente: mostra le righe già pronte delle regole
## pure in sim/dialogue/notebook.gd (Notebook), con i titoli dei fatti di
## NotebookTitles. Si crea da codice come figlio del giocatore (Player._ready) e
## blocca i comandi finché è aperto. Una pagina nuova è una funzione in Notebook
## e una riga in _fill().

const LOCK_SOURCE := &"taccuino"
const PAGES := ["Voci", "Persone", "Indizi", "Segreti", "In sospeso", "Bugie", "Casa", "Momenti"]
## Quando una pagina è vuota.
const EMPTY := [
	"Nessuna voce, per ora. Parla con la gente, o tendi l'orecchio quando chiacchierano tra loro.",
	"Non sai ancora niente di nessuno.",
	"Niente da annotare. Fai domande, raccogli oggetti, mostrali a chi li riconosce.",
	"Nessun segreto, per ora. Guarda in giro, leggi quello che trovi, ascolta.",
	"Nessuna promessa, nessun invito, nessun favore in sospeso.",
	"Nessuno ti ha ancora preso in castagna. O non te ne sei accorto.",
	"Ancora nessun lavoro finito. Il cantiere è il cavalletto dentro casa: guardalo e premi E.",
	"Ancora niente da ricordare. I momenti importanti vissuti con qualcuno finiscono qui.",
]

var character: Character
var is_open := false

var _root: Control
var _tabs: TabContainer
var _date: Label
var _pages: Array[VBoxContainer] = []


func _ready() -> void:
	layer = 11
	character = get_parent() as Character
	_build()
	_root.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"notebook"):
		toggle()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed(&"ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func toggle() -> void:
	if is_open:
		close()
	else:
		open()


func open() -> void:
	# Non sopra un'altra finestra (dialogo, inventario) che ha già bloccato i comandi.
	if character != null and character.has_method("controls_locked") and character.controls_locked():
		return
	is_open = true
	Audio.play_ui(&"pagina", -6.0)
	_root.visible = true
	_refresh()
	if character != null and character.has_method("lock_controls"):
		character.lock_controls(LOCK_SOURCE, true)


func close() -> void:
	if is_open:
		Audio.play_ui(&"pagina", -9.0)
	is_open = false
	_root.visible = false
	if character != null and character.has_method("lock_controls"):
		character.lock_controls(LOCK_SOURCE, false)


# --- Le pagine --------------------------------------------------------------------

func _refresh() -> void:
	var now: float = GameClock.time.total_hours
	_date.text = GameClock.time.formatted()
	var minds := _all_minds()
	var names := {}
	var books := {}
	for mind: NpcMind in minds:
		names[mind.npc_id] = mind.first_name()
		var path := "res://data/dialogue/argomenti/%s.tres" % mind.npc_id
		if ResourceLoader.exists(path):
			books[mind.npc_id] = load(path) as TopicBook
	var knowledge: PlayerKnowledge = WorldState.player_knowledge
	var titles := NotebookTitles.TITLES
	var counts := [
		_fill_rumors(_pages[0], Notebook.rumors(knowledge, names), now),
		_fill_people(_pages[1], Notebook.people(knowledge, names, titles)),
		_fill_clues(_pages[2], Notebook.clues(knowledge, names, titles), now),
		_fill_secrets(_pages[3], Notebook.secrets(knowledge, SecretCatalog.shared(), names, SecretRules.carried_ids(WorldState.agents.get(AgentState.PLAYER_ID))), now),
		_fill_pending(_pages[4], Notebook.pending(WorldState.minds.values(), GameClock.time.day(), now, names), GameClock.time.day()),
		_fill_lies(_pages[5], Notebook.contradictions(knowledge, books, names, titles)),
		_fill_house(_pages[6]),
		_fill_moments(_pages[7], Notebook.moments(WorldState.scenes, WorldState.scene_works.library, names)),
	]
	for i in PAGES.size():
		if int(counts[i]) == 0:
			_pages[i].add_child(_dim(EMPTY[i]))
		_tabs.set_tab_title(i, PAGES[i] if int(counts[i]) == 0 else "%s (%d)" % [PAGES[i], counts[i]])


## La casa della zia (scheda 21): una voce per parte della casa, dalle righe di
## RenovationView. Il numero sulla linguetta sono i lavori finiti.
func _fill_house(page: VBoxContainer) -> int:
	_clear(page)
	var works: WorldHouse = WorldState.house_works
	page.add_child(_dim(RenovationView.summary(WorldState.house_jobs, WorldState.house)))
	page.add_child(_gap())
	var done := 0
	for r in RenovationView.notebook(WorldState.house_jobs, WorldState.house, works.item_names(), works.people_names()):
		done += int(r["done"])
		page.add_child(UiStyle.label("%s (%d di %d)" % [r["title"], r["done"], r["total"]], 16, UiStyle.HIGHLIGHT))
		for text: String in r["lines"]:
			page.add_child(_line(text))
		page.add_child(_gap())
	return done


## Le scene scritte a mano già vissute (scheda 19).
func _fill_moments(page: VBoxContainer, rows: Array[Dictionary]) -> int:
	_clear(page)
	for r in rows:
		var meta := "con %s, giorno %d" % [r["who"], r["day"]]
		if r["left"]:
			meta += ". Te ne sei andato a metà"
		_entry(page, r["title"], meta, UiStyle.TEXT)
	return rows.size()


func _fill_rumors(page: VBoxContainer, rows: Array[Dictionary], now: float) -> int:
	_clear(page)
	for r in rows:
		var meta: PackedStringArray = []
		if bool(r["yours"]):
			meta.append("l'hai messa in giro tu")
		elif String(r["from"]) != "":
			meta.append("te l'ha detta %s" % r["from"])
		meta.append(Notebook.when(float(r["hour"]), now))
		var by: Array = r["confirmed_by"]
		if not by.is_empty():
			meta.append("confermata da %s%s" % [", ".join(PackedStringArray(by)), " (l'ha vista)" if bool(r["seen"]) else ""])
		meta.append("regge: %s" % Notebook.solid_word(float(r["solid"])))
		var others: Array = r["others"]
		if not others.is_empty():
			meta.append("altri dicono che è stato %s" % " o ".join(PackedStringArray(others)))
		_entry(page, String(r["text"]), " · ".join(meta), UiStyle.HIGHLIGHT if bool(r["yours"]) else UiStyle.TEXT)
	return rows.size()


func _fill_people(page: VBoxContainer, rows: Array[Dictionary]) -> int:
	_clear(page)
	var shown := 0
	for r in rows:
		var told: Array = r["told"]
		var about: Array = r["rumors"]
		var opinions: Array = r["opinions"]
		shown += 1
		page.add_child(UiStyle.label(String(r["name"]), 16, UiStyle.HIGHLIGHT))
		if not bool(r.get("met", true)):
			page.add_child(_line("Ne hai solo sentito parlare."))
		elif String(r.get("alias", "")) != "":
			page.add_child(_line("Ti sei presentato come %s." % String(r["alias"])))
		elif told.is_empty() and about.is_empty() and opinions.is_empty():
			page.add_child(_line("Vi siete presentati."))
		for t: String in told:
			page.add_child(_line("Ti ha detto: " + LineGrammar._lower_first(t).trim_suffix(".") + "."))
		for t: String in about:
			page.add_child(_line("Si dice: " + t))
		if not opinions.is_empty():
			page.add_child(_line("Ti ha detto cosa pensa di " + ", ".join(PackedStringArray(opinions)) + "."))
		page.add_child(_gap())
	return shown


func _fill_clues(page: VBoxContainer, rows: Array[Dictionary], now: float) -> int:
	_clear(page)
	for r in rows:
		var from := String(r["from"])
		var meta := ("da %s · " % from if from != "" else "l'hai scoperto da te · ") + Notebook.when(float(r["hour"]), now)
		_entry(page, String(r["title"]), meta, UiStyle.TEXT)
	return rows.size()


## Ogni segreto con il suo grado, e sotto gli indizi che hai.
func _fill_secrets(page: VBoxContainer, rows: Array[Dictionary], now: float) -> int:
	_clear(page)
	for r in rows:
		var level: int = r["level"]
		var color := UiStyle.HIGHLIGHT if level >= SecretRules.Level.PROOF else (UiStyle.TEXT if level >= SecretRules.Level.KNOWS else UiStyle.TEXT_DIM)
		_entry(page, String(r["title"]), "%s · %s" % [String(r["level_name"]), Notebook.when(float(r["hour"]), now)], color)
		for c: Dictionary in r["clues"]:
			page.add_child(_dim("    %s%s  (%s, %s)" % ["Prova: " if bool(c["proof"]) else "", String(c["note"]), String(c["kind"]), Notebook.when(float(c["hour"]), now)]))
	return rows.size()


func _fill_pending(page: VBoxContainer, rows: Array[Dictionary], today: int) -> int:
	_clear(page)
	for r in rows:
		var late := bool(r["late"])
		_entry(page, String(r["text"]), Notebook.due_text(int(r["due_day"]), today, late), UiStyle.WARNING if late else UiStyle.TEXT)
	return rows.size()


func _fill_lies(page: VBoxContainer, rows: Array[Dictionary]) -> int:
	_clear(page)
	for r in rows:
		var with_mind: NpcMind = WorldState.minds.get(r["with_id"])
		var question := LineGrammar.player_line(String(r["question"]), with_mind)
		_entry(page, String(r["lie"]).trim_suffix(".") + ".",
			"Non è vero. Adesso puoi chiedere a %s: «%s»" % [r["with"], question], UiStyle.TEXT)
	return rows.size()


# --- Pezzi ------------------------------------------------------------------------

func _all_minds() -> Array[NpcMind]:
	var out: Array[NpcMind] = []
	for m: NpcMind in WorldState.minds.values():
		out.append(m)
	for m: NpcMind in WorldState.dead_minds.values():
		out.append(m)
	return out


func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_root.add_child(BlurBackdrop.new(0.5))
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(18.0))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(680, 0)
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var head := HBoxContainer.new()
	box.add_child(head)
	head.add_child(UiStyle.label("Taccuino", 22))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	_date = UiStyle.label("", 13, UiStyle.TEXT_DIM)
	head.add_child(_date)
	_tabs = TabContainer.new()
	box.add_child(_tabs)
	for title: String in PAGES:
		var scroll := ScrollContainer.new()
		scroll.name = title
		scroll.custom_minimum_size = Vector2(0, 400)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		var page := VBoxContainer.new()
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", 4)
		scroll.add_child(page)
		_tabs.add_child(scroll)
		_pages.append(page)
	var hint := HBoxContainer.new()
	hint.add_theme_constant_override("separation", 14)
	box.add_child(hint)
	hint.add_child(UiStyle.key_hint("J", "chiudi (anche Esc)"))


func _entry(page: VBoxContainer, text: String, meta: String, color: Color) -> void:
	var l := _line(text)
	l.add_theme_color_override("font_color", color)
	page.add_child(l)
	if meta != "":
		page.add_child(_dim(meta))
	page.add_child(_gap())


func _line(text: String) -> Label:
	var l := UiStyle.label(text, 14)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _dim(text: String) -> Label:
	var l := _line(text)
	l.add_theme_font_size_override("font_size", 12)
	l.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	return l


func _gap() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, 6)
	return c


func _clear(page: VBoxContainer) -> void:
	for child in page.get_children():
		page.remove_child(child)
		child.queue_free()
	page.add_child(_gap())  # un po' d'aria sotto le linguette

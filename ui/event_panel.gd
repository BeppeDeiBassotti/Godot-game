extends CanvasLayer
## La finestra "Cosa succede" (F4), a sinistra: le ultime righe del registro della partita
## (GameLog), colorate per tipo. F4 la fa passare da nascosta, a "eventi" (problemi e fatti
## del paese), a "tutto" (anche cosa fa ogni abitante e le ore). Maiusc+F4 sceglie un
## abitante alla volta: solo cosa vede, sente, dice e fa lui. Non prende il mouse.

enum Mode { NASCOSTA, EVENTI, TUTTO }
const LINES := 22
const COLORS := {
	EventLog.Kind.ERRORE: Color(1.0, 0.45, 0.4),
	EventLog.Kind.AVVISO: Color(0.95, 0.68, 0.4),
	EventLog.Kind.BLOCCO: Color(0.95, 0.85, 0.4),
	EventLog.Kind.IA: Color(0.8, 0.6, 1.0),
	EventLog.Kind.PRESTAZIONI: Color(0.5, 0.8, 1.0),
	EventLog.Kind.NOTA: Color(0.5, 1.0, 0.6),
	EventLog.Kind.EVENTO: UiStyle.TEXT,
	EventLog.Kind.AZIONE: UiStyle.TEXT_DIM,
	EventLog.Kind.ORA: UiStyle.TEXT_DIM,
	EventLog.Kind.VEDE: Color(0.55, 0.85, 0.95),
	EventLog.Kind.SENTE: Color(0.75, 0.9, 0.6),
	EventLog.Kind.VOCI: Color(0.95, 0.75, 0.85),
	EventLog.Kind.DIALOGO: Color(0.95, 0.9, 0.6),
	EventLog.Kind.SFERA: Color(0.55, 0.85, 1.0),
}

var mode := Mode.NASCOSTA
## L'abitante di cui mostrare le righe (&"" = tutti).
var only: StringName = &""
var _log: Node
var _text: RichTextLabel
var _title: Label
var _dirty := true


func _init(game_log: Node) -> void:
	_log = game_log
	layer = 45
	visible = false


func _ready() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiStyle.panel_box(8.0, Color(0.05, 0.06, 0.07, 0.7)))
	panel.position = Vector2(10, 150)
	panel.custom_minimum_size = Vector2(470, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	_title = UiStyle.label("", 12, UiStyle.HIGHLIGHT)
	box.add_child(_title)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(470, 0)
	_text.add_theme_font_size_override("normal_font_size", 12)
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(_text)
	_log.connect(&"entry_added", func(_e: EventLog.Entry) -> void: _dirty = true)


## F4: nascosta → eventi → tutto → nascosta.
func cycle() -> void:
	mode = ((mode + 1) % Mode.size()) as Mode
	visible = mode != Mode.NASCOSTA
	_dirty = true


## Maiusc+F4: tutti → il primo abitante → il secondo … → tutti.
func cycle_npc() -> void:
	var ids: Array = WorldState.minds.keys()
	ids.sort()
	var i := ids.find(only)
	only = StringName(ids[i + 1]) if i + 1 < ids.size() else &""
	if mode == Mode.NASCOSTA:
		mode = Mode.TUTTO
		visible = true
	_dirty = true


func _process(_delta: float) -> void:
	if not visible or not _dirty:
		return
	_dirty = false
	var ev: EventLog = _log.get(&"events")
	_title.text = "Cosa succede · %s%s · problemi %d\nF4 cambia vista · Maiusc+F4 un abitante alla volta · F8 segna un problema" % [
		"tutto" if mode == Mode.TUTTO else "eventi",
		" · solo " + GameLog.name_of(only) if only != &"" else "", ev.problem_count()]
	var rows: PackedStringArray = []
	for e: EventLog.Entry in ev.recent(LINES, mode == Mode.TUTTO, only):
		var c: Color = COLORS.get(e.kind, UiStyle.TEXT)
		rows.append("[color=#%s]%s[/color]" % [c.to_html(false), EventLog.panel_line(e).replace("[", "[lb]")])
	if rows.is_empty():
		rows.append("[color=#%s](ancora niente)[/color]" % UiStyle.TEXT_DIM.to_html(false))
	_text.text = "\n".join(rows)

class_name OrdinanceBoard
extends StaticBody3D
## La bacheca delle ordinanze davanti al municipio (scheda 17): mostra i titoli dei
## manifesti in vigore (OrdinanceBook, in WorldState.ordinances) e col tasto E il
## giocatore li legge: le ordinanze finiscono nel taccuino (`ordinanza_<id>`), come
## quando gliele spiega il sindaco o gliele fa pagare l'appuntato.
## Messa da tools/modelli/genera_paese.py (BACHECA_ORDINANZE).

const TITLE := "ORDINANZE DEL SINDACO"
## Dove sta la scritta sulla tavola (coordinate del modello della bacheca).
const TEXT_AT := Vector3(0.0, 1.42, 0.045)

var _label: Label3D
var _shown_day := -1


func _ready() -> void:
	_label = Label3D.new()
	_label.position = TEXT_AT
	_label.pixel_size = 0.0016
	_label.font_size = 40
	_label.outline_size = 0
	_label.modulate = Color(0.1, 0.1, 0.12)
	_label.double_sided = false
	_label.width = 620.0
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_label)
	WorldState.loaded.connect(_refresh)
	_refresh.call_deferred()


func _process(_delta: float) -> void:
	if GameClock.time.day() != _shown_day:
		_refresh()


func interaction_hint() -> String:
	return "E: leggere la bacheca"


func interact(by: Node) -> void:
	var agent: AgentState = by.get(&"agent") if by != null else null
	if agent == null or agent.id != AgentState.PLAYER_ID:
		return
	var posted := _in_force()
	if posted.is_empty():
		UsableFixture._toast(by, "La bacheca è vuota.")
		return
	var now: float = GameClock.time.total_hours
	var rows: PackedStringArray = []
	for def in posted:
		WorldState.player_knowledge.learn(StringName("ordinanza_%s" % def.id), &"", now)
		rows.append("%s (multa %s)" % [def.title, Money.text(def.fine)] if def.fine > 0 else def.title)
	UsableFixture._toast(by, "Alla bacheca: " + "; ".join(rows) + ".")


func _in_force() -> Array[OrdinanceDefinition]:
	var book: OrdinanceBook = WorldState.ordinances
	return book.in_force(GameClock.time.day()) if book != null else ([] as Array[OrdinanceDefinition])


func _refresh() -> void:
	_shown_day = GameClock.time.day()
	var rows: PackedStringArray = [TITLE, ""]
	for def in _in_force():
		rows.append("· " + def.title)
	_label.text = "\n".join(rows)

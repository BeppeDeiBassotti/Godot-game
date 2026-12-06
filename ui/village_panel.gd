class_name VillagePanel
extends PanelContainer
## "Il paese adesso": il riquadro che prima stava sempre in alto a sinistra (la vista
## compatta di F3), ora dentro la finestra del Tab, più largo e più chiaro. Data e ora,
## il polso del paese e una riga per abitante: cosa fa, dove, l'umore e quanto gli
## piaci, a parole e in numero. Solo lettura: riempie le etichette da WorldState.

## Ogni quanti secondi reali si aggiorna mentre la finestra è aperta.
const REFRESH_SECONDS := 1.0
## Soglie (dall'alto) per dire l'umore a parole (soddisfazione 0..100).
const MOODS := [[80.0, "contento"], [60.0, "sereno"], [40.0, "così così"], [20.0, "giù"], [-INF, "nero"]]
## Soglie (dall'alto) per dire quanto gli piaci (affetto -100..100).
const FEELINGS := [[50.0, "ti adora"], [20.0, "simpatia"], [-10.0, "neutro"], [-40.0, "antipatia"], [-INF, "ti odia"]]
const GOOD := Color(0.56, 0.69, 0.48)
const BAD := Color(0.79, 0.44, 0.38)

var _clock: Label
var _pulse: Label
var _rows: GridContainer
var _left := 0.0


func _init() -> void:
	add_theme_stylebox_override("panel", UiStyle.panel_box(14))
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	add_child(box)
	box.add_child(UiStyle.label("Il paese adesso", 16, UiStyle.TEXT))
	_clock = UiStyle.label("", 13, UiStyle.HIGHLIGHT)
	box.add_child(_clock)
	_pulse = UiStyle.label("", 11, UiStyle.TEXT_DIM)
	_pulse.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pulse.custom_minimum_size = Vector2(380, 0)
	box.add_child(_pulse)
	box.add_child(HSeparator.new())
	_rows = GridContainer.new()
	_rows.columns = 4
	_rows.add_theme_constant_override("h_separation", 14)
	_rows.add_theme_constant_override("v_separation", 3)
	box.add_child(_rows)


## Da chiamare a ogni frame mentre la finestra è aperta.
func tick(delta: float) -> void:
	_left -= delta
	if _left <= 0.0:
		refresh()


func refresh() -> void:
	_left = REFRESH_SECONDS
	_clock.text = "%s · %s · velocità x%.0f" % [GameClock.time.formatted(), GameClock.time.season(), GameClock.speed * GameClock.game_speed]
	_pulse.text = "Polso del paese: " + " ".join(Director.describe(false))
	for child in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	for head: String in ["ABITANTE", "COSA FA (E DOVE)", "UMORE", "CON TE"]:
		_rows.add_child(UiStyle.label(head, 10, UiStyle.TEXT_DIM))
	var ids: Array = WorldState.minds.keys()
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	for id: StringName in ids:
		var mind: NpcMind = WorldState.minds[id]
		_rows.add_child(UiStyle.label(mind.first_name(), 12, UiStyle.TEXT))
		var doing := UiStyle.label(_doing(mind), 12, UiStyle.TEXT)
		doing.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		doing.custom_minimum_size = Vector2(170, 0)
		_rows.add_child(doing)
		var mood := mind.satisfaction
		_rows.add_child(UiStyle.label("%s (%.0f)" % [word_for(MOODS, mood), mood], 12, _tint(mood - 50.0)))
		var fond := mind.affection_for(AgentState.PLAYER_ID)
		_rows.add_child(UiStyle.label("%s (%+.0f)" % [word_for(FEELINGS, fond), fond], 12, _tint(fond)))
	for id: StringName in WorldState.deaths.dead:
		var dead: NpcMind = WorldState.dead_minds.get(id)
		_rows.add_child(UiStyle.label(dead.first_name() if dead != null else String(id), 12, UiStyle.TEXT_DIM))
		_rows.add_child(UiStyle.label("morto (%s)" % WorldState.deaths.dead[id]["cause"], 12, UiStyle.TEXT_DIM))
		_rows.add_child(UiStyle.label("—", 12, UiStyle.TEXT_DIM))
		_rows.add_child(UiStyle.label("—", 12, UiStyle.TEXT_DIM))


## La parola della prima soglia che `value` raggiunge.
static func word_for(steps: Array, value: float) -> String:
	for step: Array in steps:
		if value >= float(step[0]):
			return String(step[1])
	return String(steps[-1][1])


static func _doing(mind: NpcMind) -> String:
	var what := mind.current.display_name if mind.current != null else "niente di preciso"
	var where: StringName = WorldState.npc_places.get(mind.npc_id, &"")
	return what if where == &"" else "%s · %s" % [what, MemoryText.pretty(where)]


static func _tint(value: float) -> Color:
	if value >= 15.0:
		return GOOD
	if value <= -15.0:
		return BAD
	return UiStyle.TEXT

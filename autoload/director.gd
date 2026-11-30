extends Node
## Autoload "Director": a ogni ora di gioco chiede a DirectorLogic se
## far scattare uno storylet. Gli storylet si aggiungono in data/storylets/.

signal storylet_fired(storylet: Storylet)

var logic := DirectorLogic.new()


func _ready() -> void:
	GameClock.hour_changed.connect(_on_hour_changed)
	# TODO(milestone 5): caricare gli storylet da data/storylets/*.tres.


func _on_hour_changed(_day: int, _hour: int) -> void:
	var fired := logic.check(WorldState.minds, WorldState.make_context())
	if fired != null:
		storylet_fired.emit(fired)


## Righe per F3. Alla prima chiamata misura il paese, senza aspettare lo scoccare dell'ora.
func describe(full: bool) -> PackedStringArray:
	if logic.pulse == null:
		logic.observe(WorldState.minds, WorldState.make_context())
	var now := GameClock.time.total_hours
	var lines: PackedStringArray = [logic.line(now)]
	var more := logic.detail(now)
	if full and more != "":
		lines.append("  " + more)
	return lines

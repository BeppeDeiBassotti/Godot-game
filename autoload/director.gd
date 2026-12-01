extends Node
## Autoload "Director": a ogni ora di gioco chiede a DirectorLogic se far scattare uno
## storylet, ed esegue nel mondo quello che l'evento chiede (suoni). Gli storylet sono
## in data/storylets/ (generati da tools/build_storylets.gd).

signal storylet_fired(storylet: Storylet)
## Un evento fa dire una battuta a un NPC (la ascolta NpcVoice): situazione di frasario
## facoltativa, battuta di ripiego, e l'altra persona dell'evento (`{chi}`).
signal line_said(npc_id: StringName, situation: StringName, fallback: String, about: StringName)
## Un evento manda uno zombie giù dal bosco fino a `place` per `hours` ore di gioco
## (lo ascolta la zona degli zombie, world/zona_zombie.gd).
signal zombie_sent(place: StringName, hours: float)

const STORYLETS_DIR := "res://data/storylets/"
## Secondi reali tra un rintocco e l'altro di una campana suonata da un evento.
const BELL_INTERVAL := 2.6

var logic := DirectorLogic.new()
var _queue: Array[Dictionary] = []
var _draining := false


func _ready() -> void:
	logic.storylets = load_storylets()
	GameClock.hour_changed.connect(_on_hour_changed)


static func load_storylets() -> Array[Storylet]:
	var out: Array[Storylet] = []
	for file in DirAccess.get_files_at(STORYLETS_DIR):
		var path := STORYLETS_DIR + file.trim_suffix(".remap")
		if path.ends_with(".tres"):
			out.append(load(path) as Storylet)
	return out


func _on_hour_changed(_day: int, _hour: int) -> void:
	var fired := logic.check(WorldState.minds, WorldState.make_context())
	_queue.append_array(logic.take_world_events())
	_drain()
	if fired != null:
		storylet_fired.emit(fired)


## Esegue una alla volta le cose che gli eventi chiedono al mondo (suoni, battute):
## una coda sola, così due eventi non si sovrappongono.
func _drain() -> void:
	if _draining:
		return
	_draining = true
	while not _queue.is_empty():
		var event: Dictionary = _queue.pop_front()
		match StringName(event.get("kind", "")):
			StoryEffect.ZOMBIE:
				zombie_sent.emit(StringName(event["place"]), float(event["hours"]))
			StoryEffect.SAY:
				line_said.emit(StringName(event["npc"]), StringName(event["situation"]), String(event["text"]), StringName(event["about"]))
			StoryEffect.SOUND:
				var pos := WorldState.place_position(StringName(event["place"]), Vector3.ZERO) + Vector3.UP * 8.0
				for i in int(event.get("times", 1)):
					Audio.play_at(StringName(event["sound"]), pos, 6.0, Audio.BELL_MAX_DISTANCE, 0.0, Audio.BUS_BELLS)
					await get_tree().create_timer(BELL_INTERVAL).timeout
					if not is_inside_tree():
						break
	_draining = false


## Righe per F3. Alla prima chiamata misura il paese, senza aspettare lo scoccare dell'ora.
func describe(full: bool) -> PackedStringArray:
	var ctx := WorldState.make_context()
	if logic.pulse == null:
		logic.observe(WorldState.minds, ctx)
	var now := GameClock.time.total_hours
	var lines: PackedStringArray = [logic.line(now)]
	if not full:
		return lines
	var more := logic.detail(now)
	if more != "":
		lines.append("  " + more)
	for c in logic.candidates(WorldState.minds, ctx):
		lines.append("  evento " + c)
	return lines

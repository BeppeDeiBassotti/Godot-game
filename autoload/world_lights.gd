class_name WorldLights
extends RefCounted
## Aiutante di WorldState per le lampade delle stanze: guarda dove stanno gli abitanti svegli
## e il giocatore e lo dice a RoomLights (sim/world/room_lights.gd), che decide.

const CHECK_SECONDS := 0.5

var _w: Node  # WorldState
var _wait := 0.0


func _init(world: Node) -> void:
	_w = world


func tick(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = CHECK_SECONDS
		update()


func update() -> void:
	var rooms: RoomMap = _w.rooms
	var residents := {}
	var player_rooms := {}
	var hour: float = GameClock.time.hour()
	if RoomLights.is_dark(hour):
		for id: StringName in _w.minds:
			var mind: NpcMind = _w.minds[id]
			if mind.is_asleep() or mind.is_knocked_out() or mind.is_dead() or not _w.npc_positions.has(id):
				continue
			var room := rooms.room_at(_w.npc_positions[id])
			if room != null and not room.outdoor:
				residents[room.id] = true
		var mine := rooms.room_at(_w.player_position)
		var sleeping: bool = _w.player_doing != null and _w.player_doing.animation == &"dormire"
		if RoomLights.lights_for_player(mine) and not mine.outdoor and not sleeping:
			player_rooms[mine.id] = true
	(_w.lights as RoomLights).update(hour, GameClock.time.total_hours, residents, player_rooms)

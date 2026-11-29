extends Node
## Autoload "GameClock": fa scorrere il tempo di gioco in tempo reale.
## La logica sta in sim/game_time.gd; qui ci sono solo il _process e i segnali.

signal hour_changed(day: int, hour: int)
signal day_changed(day: int)

var time := GameTime.starting_at(1, 7.0)
## 1.0 = velocità normale; 0 = pausa. Utile per debug (es. 10x).
var speed: float = 1.0
var paused := false


func _process(delta: float) -> void:
	if paused:
		return
	var old_hour := time.hour_int()
	var old_day := time.day()
	time.advance(delta * speed)
	if time.day() != old_day:
		day_changed.emit(time.day())
	if time.hour_int() != old_hour or time.day() != old_day:
		hour_changed.emit(time.day(), time.hour_int())

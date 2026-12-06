extends Node
## Autoload "GameClock": fa scorrere il tempo di gioco in tempo reale.
## La logica sta in sim/game_time.gd; qui ci sono solo il _process e i segnali.

signal hour_changed(day: int, hour: int)
signal day_changed(day: int)
## Il tempo è saltato avanti di `hours` ore (menu di pausa, WorldSkip): i corpi
## ricompaiono dove sono le loro menti.
signal time_skipped(hours: float)

var time := GameTime.starting_at(1, TimeSkip.CLOCK_START_HOUR)
## Quanto corre l'orologio rispetto al resto del gioco: 1.0 = normale. La alza il
## materasso mentre dormi (e poi la rimette com'era).
var speed: float = 1.0
## La velocità di tutto il gioco scelta nel menu di pausa (TimeSkip.SPEEDS): vedi set_game_speed().
var game_speed: float = 1.0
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


## Dopo un salto di tempo (WorldSkip): prima time_skipped (i corpi vanno al loro posto,
## così un salvataggio automatico all'ora nuova li trova lì), poi i segnali di un cambio
## d'ora e di giorno una volta sola (niente campane a raffica).
func after_skip(old_day: int, old_hour: int, hours: float) -> void:
	time_skipped.emit(hours)
	if time.day() != old_day:
		day_changed.emit(time.day())
	if time.hour_int() != old_hour or time.day() != old_day:
		hour_changed.emit(time.day(), time.hour_int())


## Fa correre tutto il gioco `scale` volte più in fretta (orologio, passi, animazioni),
## come la velocità della barra "Game" dell'editor: Engine.time_scale, e la fisica fa
## più passi al secondo così non diventa imprecisa. Non tocca `speed`.
func set_game_speed(scale: float) -> void:
	game_speed = maxf(scale, 0.1)
	var ticks: int = ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 60)
	var steps: int = ProjectSettings.get_setting("physics/common/max_physics_steps_per_frame", 8)
	Engine.time_scale = game_speed
	Engine.physics_ticks_per_second = roundi(ticks * maxf(game_speed, 1.0))
	Engine.max_physics_steps_per_frame = roundi(steps * maxf(game_speed, 1.0))

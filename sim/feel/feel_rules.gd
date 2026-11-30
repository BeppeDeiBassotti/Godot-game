class_name FeelRules
extends RefCounted
## Piccole regole pure del feeling (nessun nodo): oscillazione della camera,
## tolleranze del salto, abbassamento all'atterraggio. Testabili senza il gioco.


## Spostamento verticale della camera mentre si cammina. `phase` cresce con
## la distanza percorsa (vedi advance_bob), `speed_ratio` è 0 da fermi e 1 alla
## camminata normale (oltre sale piano, fino a 1,4).
static func bob_y(phase: float, speed_ratio: float, amount: float) -> float:
	return sin(phase * TAU) * amount * clampf(speed_ratio, 0.0, 1.4)


## Spostamento laterale (metà frequenza, un po' più piccolo): dondolio da un passo all'altro.
static func bob_x(phase: float, speed_ratio: float, amount: float) -> float:
	return sin(phase * TAU * 0.5) * amount * 0.6 * clampf(speed_ratio, 0.0, 1.4)


## Fa avanzare la fase dell'oscillazione: un ciclo ogni `1 / frequency` metri.
static func advance_bob(phase: float, speed: float, delta: float, frequency: float) -> float:
	return fmod(phase + speed * delta * frequency, 1.0)


## Di quanto si abbassa la visuale atterrando dopo una caduta a `fall_speed` (m/s, positiva).
static func land_dip(fall_speed: float, per_speed: float, max_dip: float) -> float:
	return clampf(maxf(fall_speed - 2.0, 0.0) * per_speed, 0.0, max_dip)


## Si può saltare? A terra, oppure da poco (coyote time) dopo aver lasciato il bordo.
static func can_jump(on_floor: bool, time_since_floor: float, coyote_time: float) -> bool:
	return on_floor or time_since_floor <= coyote_time


## Un salto premuto `time_since_pressed` secondi fa è ancora valido?
static func jump_still_buffered(time_since_pressed: float, buffer: float) -> bool:
	return time_since_pressed <= buffer

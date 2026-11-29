class_name GameTime
extends RefCounted
## Tempo di gioco come numero puro (ore totali dall'inizio). Testabile.
## Default: 1 minuto reale = 1 ora di gioco (vedi GDD, "Il ciclo, giorno per giorno").

var total_hours: float = 0.0
var game_hours_per_real_second: float = 1.0 / 60.0


static func starting_at(day: int, hour: float) -> GameTime:
	var t := GameTime.new()
	t.total_hours = (day - 1) * 24.0 + hour
	return t


## Avanza di `real_seconds`; restituisce le ore di gioco passate.
func advance(real_seconds: float) -> float:
	var d := real_seconds * game_hours_per_real_second
	total_hours += d
	return d


func day() -> int:
	return int(total_hours / 24.0) + 1


## Ora del giorno, 0..24 con frazioni.
func hour() -> float:
	return fposmod(total_hours, 24.0)


func hour_int() -> int:
	return int(hour())


func minute() -> int:
	return int((hour() - hour_int()) * 60.0)


func formatted() -> String:
	return "Giorno %d, %02d:%02d" % [day(), hour_int(), minute()]

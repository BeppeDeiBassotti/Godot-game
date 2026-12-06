class_name GameTime
extends RefCounted
## Tempo di gioco come numero puro (ore totali dall'inizio). Testabile.
## Default: 2,5 minuti reali = 1 ora di gioco (una giornata = 1 ora reale): così un
## pasto dura un paio di minuti e si fa in tempo a guardare (docs/schede/05_vita_npc.md).

var total_hours: float = 0.0
## Secondi reali per un'ora di gioco.
const REAL_SECONDS_PER_GAME_HOUR := 150.0

var game_hours_per_real_second: float = 1.0 / REAL_SECONDS_PER_GAME_HOUR


static func starting_at(p_day: int, p_hour: float) -> GameTime:
	var t := GameTime.new()
	t.total_hours = (p_day - 1) * 24.0 + p_hour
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
	return "%s, %02d:%02d" % [date_string(), hour_int(), minute()]


# --- Calendario -------------------------------------------------------------
# Il gioco comincia lunedì 1 ottobre (autunno, come il vertical slice del GDD).
# Anno di 360 giorni: 12 mesi da 30, così le stagioni restano semplici.

const WEEKDAYS: Array[String] = ["lunedì", "martedì", "mercoledì", "giovedì", "venerdì", "sabato", "domenica"]
const MONTHS: Array[String] = ["gennaio", "febbraio", "marzo", "aprile", "maggio", "giugno", "luglio", "agosto", "settembre", "ottobre", "novembre", "dicembre"]
const DAYS_PER_MONTH := 30
## Giorno dell'anno (0..359) del giorno 1 di gioco: 1 ottobre.
const START_DAY_OF_YEAR := 9 * DAYS_PER_MONTH
const SUNDAY := 6


## 0 = lunedì ... 6 = domenica.
func weekday() -> int:
	return GameTime.weekday_of(day())


static func weekday_of(game_day: int) -> int:
	return (game_day - 1) % 7


## Il giorno del mese (1..30) di un giorno di gioco (1 = il primo), senza un GameTime.
static func day_of_month_of(game_day: int) -> int:
	return (START_DAY_OF_YEAR + game_day - 1) % (12 * DAYS_PER_MONTH) % DAYS_PER_MONTH + 1


## La stagione di un giorno di gioco (1 = il primo), senza bisogno di un GameTime.
static func season_of_day(game_day: int) -> StringName:
	@warning_ignore("integer_division")
	return season_of_month(((START_DAY_OF_YEAR + game_day - 1) % (12 * DAYS_PER_MONTH)) / DAYS_PER_MONTH)


func weekday_name() -> String:
	return WEEKDAYS[weekday()]


## 0..359
func day_of_year() -> int:
	return (START_DAY_OF_YEAR + day() - 1) % (12 * DAYS_PER_MONTH)


func month() -> int:  # 0 = gennaio
	@warning_ignore("integer_division")
	return day_of_year() / DAYS_PER_MONTH


func day_of_month() -> int:  # 1..30
	return day_of_year() % DAYS_PER_MONTH + 1


## &"inverno", &"primavera", &"estate", &"autunno" (per mesi: dic-feb, mar-mag, giu-ago, set-nov).
func season() -> StringName:
	return GameTime.season_of_month(month())


static func season_of_month(m: int) -> StringName:
	match m:
		11, 0, 1: return &"inverno"
		2, 3, 4: return &"primavera"
		5, 6, 7: return &"estate"
	return &"autunno"


func date_string() -> String:
	return "%s %d %s" % [weekday_name().capitalize(), day_of_month(), MONTHS[month()]]

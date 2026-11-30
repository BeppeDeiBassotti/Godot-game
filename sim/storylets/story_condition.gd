class_name StoryCondition
extends Resource
## Una condizione di uno storylet, come dato: il tipo (`kind`) e i suoi valori. Una
## condizione nuova è un caso in holds() e una riga in label().

## Ore del giorno tra `from` e `to` (anche a cavallo della mezzanotte: 23 → 4).
const HOURS := &"hours"
## Il meteo del giorno è uno di `values` (sereno, velato, nebbioso).
const WEATHER := &"weather"
## La stagione è una di `values`.
const SEASONS := &"seasons"
## Il giorno della settimana è uno di `numbers` (0 = lunedì).
const WEEKDAYS := &"weekdays"
## Lo stato del paese per il regista è uno di `values` (piatto, vivo, teso).
const STATES := &"states"
const KINDS: Array[StringName] = [HOURS, WEATHER, SEASONS, WEEKDAYS, STATES]

const WEATHER_NAMES := {Weather.Kind.SERENO: &"sereno", Weather.Kind.VELATO: &"velato", Weather.Kind.NEBBIOSO: &"nebbioso"}
const DAY_NAMES: Array[String] = ["lun", "mar", "mer", "gio", "ven", "sab", "dom"]

@export var kind: StringName
@export var from: float = 0.0
@export var to: float = 24.0
@export var values: Array[StringName] = []
@export var numbers: Array[int] = []


func holds(_minds: Dictionary, ctx: WorldContext, state: int) -> bool:
	match kind:
		HOURS:
			return ctx.hour >= from and ctx.hour < to if from <= to else ctx.hour >= from or ctx.hour < to
		WEATHER:
			return values.has(WEATHER_NAMES[Weather.for_day(ctx.day)])
		SEASONS:
			return values.has(GameTime.season_of_day(ctx.day))
		WEEKDAYS:
			return numbers.has(ctx.weekday())
		STATES:
			return values.has(StringName(DirectorLogic.STATE_NAMES[state]))
	return false


## La condizione in parole, per F3: "tra le 23 e le 4", "nebbioso".
func label() -> String:
	match kind:
		HOURS:
			return "tra le %d e le %d" % [int(from), int(to)]
		WEEKDAYS:
			return "/".join(numbers.map(func(n: int) -> String: return DAY_NAMES[n]))
		STATES:
			return "paese " + " o ".join(values)
		WEATHER, SEASONS:
			return " o ".join(values)
	return String(kind)

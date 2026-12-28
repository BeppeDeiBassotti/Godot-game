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
## `role` stima `other` meno di `from` e non gliel'ha già detto in faccia da poco.
const RESENTS := &"resents"
## `role` stima `other` almeno `from`.
const LIKES := &"likes"
## Il tratto `values[0]` del carattere di `role` è tra `from` e `to`.
const TRAIT := &"trait"
## `role` è sveglio in un luogo pubblico (o in uno di `values`, se ci sono), con `other`
## se è indicato, e con almeno `numbers[0]` altre persone (il giocatore conta).
const PRESENT := &"present"
## `role` è il padrone dell'animale `values[0]`, che adesso non manca.
const OWNS := &"owns"
const KINDS: Array[StringName] = [HOURS, WEATHER, SEASONS, WEEKDAYS, STATES, RESENTS, LIKES, TRAIT, PRESENT, OWNS]

const WEATHER_NAMES := {Weather.Kind.SERENO: &"sereno", Weather.Kind.VELATO: &"velato", Weather.Kind.NEBBIOSO: &"nebbioso"}
const DAY_NAMES: Array[String] = ["lun", "mar", "mer", "gio", "ven", "sab", "dom"]

@export var kind: StringName
@export var from: float = 0.0
@export var to: float = 24.0
@export var values: Array[StringName] = []
@export var numbers: Array[int] = []
## Per le condizioni sulle persone: i ruoli dello storylet di cui parla.
@export var role: StringName
@export var other: StringName


func holds(minds: Dictionary, ctx: WorldContext, state: int, cast: Dictionary) -> bool:
	var who: NpcMind = minds.get(cast.get(role, &""))
	var whom: StringName = cast.get(other, &"")
	if role != &"" and (who == null or (other != &"" and whom == &"")):
		return false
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
		RESENTS:
			# chi detesta di nascosto non fa scenate in piazza
			return Loathing.shown_regard(who, whom) < from and not who.intentions.is_resting(Intention.TELL_OFF, whom, ctx.day)
		LIKES:
			return who.regard_for(whom) >= from
		TRAIT:
			var t := float(who.personality.get(values[0]))
			return t >= from and t <= to
		PRESENT:
			return _present(who, whom, ctx)
		OWNS:
			return ctx.animals != null and ctx.animals.owner_of(values[0]) == who.npc_id and not ctx.animals.is_missing(values[0], ctx.total_hours()) and not ctx.animals.is_dead(values[0])
	return false


func _present(who: NpcMind, whom: StringName, ctx: WorldContext) -> bool:
	var place := ctx.place_of(who.npc_id)
	var info: PlaceInfo = ctx.places.get(place)
	if who.is_asleep() or info == null:
		return false
	if not (values.has(place) if not values.is_empty() else info.owner_id == &""):
		return false
	var others := ctx.people_at(place, who.npc_id)
	if whom != &"":
		if not others.has(whom):
			return false
		others.erase(whom)
	return others.size() >= (numbers[0] if not numbers.is_empty() else 0)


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
		RESENTS:
			return "qualcuno che ce l'ha con qualcuno"
		LIKES:
			return "qualcuno che stima l'altro"
		TRAIT:
			return "qualcuno col carattere adatto"
		PRESENT:
			return "le persone giuste nello stesso posto, con gente"
		OWNS:
			return "l'animale a casa col suo padrone"
	return String(kind)

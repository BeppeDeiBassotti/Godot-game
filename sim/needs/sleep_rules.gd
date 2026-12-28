class_name SleepRules
extends RefCounted
## Quanto dorme un abitante: le ore dipendono dall'età, e chi ha finito le sue ore quando è
## ancora notte per lui (la fascia del sonno della sua routine) resta a letto fino all'ora
## solita, entro un tetto. Prima dormivano tutti sette ore esatte: un bambino a letto alle
## 21:20 era in piedi alle 4:20 (diario del 28/12/2026). La sveglia per un impegno resta
## quella di NpcMind (dopo MIN_SLEEP_HOURS).

## Sotto questa età è un bambino.
const CHILD_AGE := 14
## Da questa età in su è un anziano.
const ELDER_AGE := 65
const CHILD_HOURS := 9.5
const ADULT_HOURS := 7.5
const ELDER_HOURS := 7.0
## Quante ore in più può restare a letto, finite le sue, se per lui è ancora notte.
const LIE_IN_HOURS := 2.5


## Le ore di sonno che gli servono. Età 0 (non detta) = adulto.
static func need_hours(age: int) -> float:
	if age > 0 and age < CHILD_AGE:
		return CHILD_HOURS
	if age >= ELDER_AGE:
		return ELDER_HOURS
	return ADULT_HOURS


## Ha dormito abbastanza? `slept` = ore passate a letto, `still_night` = l'ora è ancora
## dentro la fascia del sonno della sua routine.
static func done(age: int, slept: float, still_night: bool) -> bool:
	var need := need_hours(age)
	if slept < need:
		return false
	return not still_night or slept >= need + LIE_IN_HOURS


## Fuori dalla sua fascia del sonno a letto ci va solo chi crolla: energia sotto questo valore.
const NAP_BELOW := 35.0


## Non è ora di dormire e non sta crollando: il letto non lo tenta. Senza questo, chi aveva
## appena fatto tutto il resto (RepeatRules) andava a letto alle 18:45 e saltava la cena.
## Non tocca la chiamata dell'agenda: chi ha "a letto alle 19:45" ci va lo stesso.
static func too_early(mind: NpcMind, action: NpcAction, hour: float) -> bool:
	if action.animation != &"dormire" or action.routine_bonus == null or action.in_routine(hour):
		return false
	var energy: Need = mind.needs.get(&"energia")
	return energy != null and energy.value >= NAP_BELOW

class_name HomeLock
extends RefCounted
## Chi è in casa ci pensa: chiudo a chiave o no? (richiesta dell'utente del 13/12/2026)
## Ogni abitante sveglio in casa sua lo valuta di continuo; chi va a dormire la chiude
## sempre. Logica pura: la chiama `WorldState._update_household` e la serratura la
## segue con `Household.update(..., wary)`.

## Sotto questo coraggio, col buio, chiude anche se non è solo.
const TIMID_COURAGE := 40.0
## Il buio: da quest'ora la sera fino al mattino.
const DARK_FROM := 18.5
const DARK_UNTIL := 7.0


## Vero se `mind`, in casa e sveglio (o diretto a letto), vuole la porta chiusa a chiave
## adesso. `alone` = nessun altro di casa è dentro.
static func wants_locked(mind: NpcMind, hour: float, now: float, alone: bool) -> bool:
	return reason(mind, hour, now, alone) != &""


## Il motivo, per F3 e per i test: &"letto", &"paura", &"buio_solo", &"buio", o &"".
static func reason(mind: NpcMind, hour: float, now: float, alone: bool) -> StringName:
	if mind == null or mind.is_dead():
		return &""
	if mind.current != null and mind.current.animation == &"dormire":
		return &"letto"  # chi va a dormire chiude sempre
	var state := MoodRules.state(mind, now)
	if state == MoodRules.TERRIFIED or state == MoodRules.SHAKEN:
		return &"paura"
	var dark := hour >= DARK_FROM or hour < DARK_UNTIL
	if dark and alone:
		return &"buio_solo"
	if dark and mind.personality != null and mind.personality.courage < TIMID_COURAGE:
		return &"buio"
	return &""

class_name RepeatRules
extends RefCounted
## Una cosa appena finita non si rifà subito: per un po' la voglia è zero, poi torna
## piano. Prima chi finiva un'azione dentro la sua fascia oraria la riprendeva da capo
## (la campana per un'ora, la febbre misurata per due, lavarsi tre volte: diario del
## 28/12/2026). Non vale per un impegno aperto dell'agenda, per un bisogno che preme,
## per i turni di lavoro (`NpcAction.shift`) e per il sonno.

## Per quante ore dopo averla finita non la rifà proprio.
const REST_HOURS := 1.0
## Dopo quante ore la voglia è tornata intera.
const FULL_AGAIN_HOURS := 4.0
## Un bisogno sotto questo valore preme: l'azione che lo risolve si rifà anche subito.
const PRESSING_NEED := 50.0


## Per quanto moltiplicare la voglia di un'azione finita `hours_since` ore fa (0..1).
static func factor(hours_since: float) -> float:
	return clampf((hours_since - REST_HOURS) / (FULL_AGAIN_HOURS - REST_HOURS), 0.0, 1.0)


## La chiave sotto cui si ricorda di averla fatta: i pasti ne hanno una sola.
static func key_of(action: NpcAction) -> StringName:
	return MealRules.MEAL_KEY if MealRules.is_meal(action) else action.id


## Si può rifare anche di fila: un turno, il sonno, o risolve un bisogno che preme.
static func is_exempt(mind: NpcMind, action: NpcAction) -> bool:
	if action.shift or action.animation == &"dormire":
		return true
	for key: Variant in action.satisfies:
		var need: Need = mind.needs.get(StringName(key))
		if need != null and need.value < PRESSING_NEED and NpcMind.really_satisfies(action, need.id):
			return true
	return false


## La voglia di `action` adesso, contando quando l'ha finita l'ultima volta.
static func willingness(mind: NpcMind, action: NpcAction, now: float) -> float:
	var key := key_of(action)
	if not mind.done_at.has(key) or is_exempt(mind, action):
		return 1.0
	return factor(now - float(mind.done_at[key]))


## Ha appena finito `action` (per davvero, non interrotta): se lo segna. Butta quelle vecchie.
static func note_done(mind: NpcMind, action: NpcAction, now: float) -> void:
	for key: Variant in mind.done_at.keys():
		if now - float(mind.done_at[key]) >= FULL_AGAIN_HOURS:
			mind.done_at.erase(key)
	mind.done_at[key_of(action)] = now

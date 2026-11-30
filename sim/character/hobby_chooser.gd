class_name HobbyChooser
extends RefCounted
## Gli hobby scelti dal carattere (logica pura, deterministica): ogni passatempo del
## catalogo prende un punteggio di affinità da assi, tratti, valori e gusti, e un
## abitante tiene i migliori (HOBBIES). Le loro attività entrano tra le sue azioni,
## valgono solo nel tempo libero (punteggio normale, mai il richiamo dell'agenda) e
## i gusti le rendono più o meno attraenti come le altre (CharacterTraits.action_factor()).

## Quanti passatempi tiene ognuno.
const HOBBIES := 2
## Sotto questa affinità un passatempo non lo attira proprio.
const MIN_AFFINITY := 0.3
const TRAIT_BONUS := 1.0
const TASTE_BONUS := 0.8


## Quanto un passatempo somiglia a questo carattere.
static func affinity(p: Personality, h: HobbyDefinition) -> float:
	if p == null or h == null:
		return 0.0
	var a := 0.0
	for axis: Variant in h.axes:
		a += float(h.axes[axis]) * (p.get_axis(StringName(axis)) - 50.0) / 50.0
	for t in h.good_traits:
		if p.has_trait(t):
			a += TRAIT_BONUS
	for t in h.bad_traits:
		if p.has_trait(t):
			a -= TRAIT_BONUS
	for v: Variant in h.values:
		a += float(h.values[v]) * (p.value_of(StringName(v)) - 50.0) / 50.0
	if h.action != null:
		var tags: Array[StringName] = [h.id, h.action.id, h.action.target_place, h.action.animation, h.action.station]
		a += TASTE_BONUS * p.taste(tags)
	return a


## I passatempi che sceglie, dal più affine (a parità, in ordine di id).
static func pick(p: Personality, catalog: HobbyCatalog, count: int = HOBBIES) -> Array[HobbyDefinition]:
	var scored: Array = []
	for h in catalog.hobbies:
		var a := affinity(p, h)
		if a >= MIN_AFFINITY:
			scored.append([a, h])
	scored.sort_custom(func(x: Array, y: Array) -> bool:
		if not is_equal_approx(x[0], y[0]):
			return x[0] > y[0]
		return String((x[1] as HobbyDefinition).id) < String((y[1] as HobbyDefinition).id))
	var out: Array[HobbyDefinition] = []
	for row: Array in scored.slice(0, count):
		out.append(row[1])
	return out


## Dà alla mente i suoi passatempi: li scrive in `mind.hobbies` e aggiunge le attività
## che non fa già (un'azione con la stessa animazione nello stesso posto vale come sua).
static func give(mind: NpcMind, catalog: HobbyCatalog) -> void:
	mind.hobbies.clear()
	for h in pick(mind.personality, catalog):
		mind.hobbies.append(h.id)
		if h.action == null or _already_does(mind, h):
			continue
		var a: NpcAction = h.action.duplicate()
		if h.at_home:
			a.target_place = mind.home_place
		mind.actions.append(a)


static func _already_does(mind: NpcMind, h: HobbyDefinition) -> bool:
	for a in mind.actions:
		if a.id == h.action.id or a.animation == h.action.animation:
			return true
	return false


## Per F3: "lettura, passeggiata nel bosco".
static func describe(mind: NpcMind, catalog: HobbyCatalog) -> String:
	var names: PackedStringArray = []
	for id in mind.hobbies:
		var h := catalog.find(id)
		names.append(h.label if h != null else String(id))
	return ", ".join(names)

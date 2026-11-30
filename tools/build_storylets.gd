extends SceneTree
## Genera gli storylet del paese in data/storylets/ (piano in docs/schede/09_regista.md).
## Uso:  godot --headless --path . --script res://tools/build_storylets.gd
## Si possono ritoccare nell'editor; rilanciare questo script li riscrive.

const C := preload("res://sim/storylets/story_condition.gd")
const E := preload("res://sim/storylets/story_effect.gd")
const K := Storylet.Kind


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/storylets")
	for s: Storylet in [campana()]:
		var err := ResourceSaver.save(s, "res://data/storylets/%s.tres" % s.id)
		print("%s: %s" % [s.id, "ok" if err == OK else "ERRORE %d" % err])
	quit()


## Una notte di nebbia, quando in paese non succede niente da giorni, la campana suona
## da sola. Ognuno la prende a modo suo: chi si fida ci vede un segno, chi non si fida
## una minaccia. Per un paio di giorni è la cosa di cui si parla.
func campana() -> Storylet:
	var s := story(&"campana_di_notte", "La campana di notte", K.STRANGE, 0.5, 10.0, 36.0)
	s.conditions = [hours(1.0, 4.0), weather([&"nebbioso", &"velato"]), states([&"piatto"])]
	s.effects = [
		sound(&"campana", &"chiesa", 3),
		remember(&"campana", &"rang_alone", &"", &"chiesa", -5.0, &"trust", 40.0),
		mood(-1.0, &"trust", 6.0),
	]
	return s


func story(id: StringName, title: String, kind: Storylet.Kind, chance: float, cooldown_days: float, rest_hours: float) -> Storylet:
	var s := Storylet.new()
	s.id = id
	s.display_name = title
	s.kind = kind
	s.chance = chance
	s.cooldown_days = cooldown_days
	s.rest_hours = rest_hours
	return s


func hours(from: float, to: float) -> StoryCondition:
	var c := C.new()
	c.kind = C.HOURS
	c.from = from
	c.to = to
	return c


func weather(kinds: Array[StringName]) -> StoryCondition:
	var c := C.new()
	c.kind = C.WEATHER
	c.values = kinds
	return c


func seasons(names: Array[StringName]) -> StoryCondition:
	var c := C.new()
	c.kind = C.SEASONS
	c.values = names
	return c


func weekdays(days: Array[int]) -> StoryCondition:
	var c := C.new()
	c.kind = C.WEEKDAYS
	c.numbers = days
	return c


func states(names: Array[StringName]) -> StoryCondition:
	var c := C.new()
	c.kind = C.STATES
	c.values = names
	return c


func sound(id: StringName, place: StringName, times: int) -> StoryEffect:
	var e := E.new()
	e.kind = E.SOUND
	e.sound = id
	e.place = place
	e.times = times
	return e


func remember(subject: StringName, verb: StringName, object: StringName, place: StringName, weight: float, trait_name: StringName = &"", trait_amount: float = 0.0) -> StoryEffect:
	var e := E.new()
	e.kind = E.REMEMBER
	e.subject = subject
	e.verb = verb
	e.object = object
	e.place = place
	e.amount = weight
	e.trait_name = trait_name
	e.trait_amount = trait_amount
	return e


func mood(points: float, trait_name: StringName = &"", trait_amount: float = 0.0) -> StoryEffect:
	var e := E.new()
	e.kind = E.MOOD
	e.amount = points
	e.trait_name = trait_name
	e.trait_amount = trait_amount
	return e

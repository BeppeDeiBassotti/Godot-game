extends SceneTree
## Genera gli storylet del paese in data/storylets/ (piano in docs/schede/09_regista.md).
## Uso:  godot --headless --path . --script res://tools/build_storylets.gd
## Si possono ritoccare nell'editor; rilanciare questo script li riscrive.

const C := preload("res://sim/storylets/story_condition.gd")
const E := preload("res://sim/storylets/story_effect.gd")
const K := Storylet.Kind


func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://data/storylets")
	for s: Storylet in [campana(), lite_in_piazza(), giro_offerto(), buona_parola(), castagnata(), ginevra_sparisce(), bianchina_sparisce(), zombie_in_paese()]:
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


## Qualche notte uno di quelli del bosco scende fino alla piazzetta e ci gira fino
## all'alba. Il regista lo manda soltanto: chi lo vede ha paura, grida, corre a casa e
## si chiude dentro (ZombieScare), e il giorno dopo non si parla d'altro.
func zombie_in_paese() -> Storylet:
	var s := story(&"zombie_in_paese", "Uno zombie in paese", K.STRANGE, 0.12, 4.0, 24.0)
	s.conditions = [hours(21.0, 2.0), states([&"piatto", &"vivo"])]
	var e := E.new()
	e.kind = E.ZOMBIE
	e.place = &"piazzetta"
	e.hours = 6.0
	s.effects = [e]
	return s


## Due che non si sopportano si trovano davanti in un posto pubblico, con gente: chi ce
## l'ha con l'altro non si tiene e gliene dice quattro davanti a tutti. Chi c'era se lo
## ricorda, e dà torto o ragione secondo chi stima.
func lite_in_piazza() -> Storylet:
	var s := story(&"lite_in_piazza", "Lite in piazza", K.DIVIDES, 0.25, 7.0, 24.0)
	s.roles = [&"chi", &"con_chi"]
	s.conditions = [hours(7.0, 22.0), resents(&"chi", &"con_chi", -20.0), present(&"chi", &"con_chi", 2)]
	s.effects = [
		say(&"chi", &"con_chi", &"evento_lite", "{chi}! Adesso basta, te lo dico davanti a tutti!"),
		tell_off(&"chi", &"con_chi"),
		witnessed(&"chi", &"made_a_scene", &"con_chi", -18.0, true),
		mood(-3.0, &"", 0.0, E.WITNESSES, &"chi"),
	]
	return s


## Paese teso, sera, osteria con gente: chi è di compagnia offre un giro a tutti. Chi
## c'è se lo ricorda volentieri e per una sera si sta meglio.
func giro_offerto() -> Storylet:
	var s := story(&"giro_offerto", "Un giro offerto", K.UNITES, 0.3, 6.0, 12.0)
	s.roles = [&"chi"]
	s.conditions = [hours(18.0, 22.0), states([&"teso", &"vivo"]), trait_between(&"chi", &"sociability", 55.0, 100.0), present(&"chi", &"", 2, [&"osteria"])]
	s.effects = [
		say(&"chi", &"", &"evento_giro", "Stasera offro io. Un giro per tutti!"),
		witnessed(&"chi", &"treated", &"", 22.0, false),
		mood(5.0, &"", 0.0, E.WITNESSES, &"chi"),
		mood(3.0, &"", 0.0, E.ROLE, &"chi"),
	]
	return s


## Paese teso: una persona retta, che stima tutti e due, trova chi ce l'ha con un altro
## e ci mette una buona parola. Il rancore non sparisce, ma si sgonfia.
func buona_parola() -> Storylet:
	var s := story(&"buona_parola", "Una buona parola", K.UNITES, 0.3, 3.0, 12.0)
	s.roles = [&"paciere", &"chi", &"con_chi"]
	s.conditions = [hours(7.0, 22.0), states([&"teso"]), trait_between(&"paciere", &"morality", 65.0, 100.0),
		resents(&"chi", &"con_chi", MindMemory.GRUDGE), likes(&"paciere", &"chi", 0.0), likes(&"paciere", &"con_chi", 0.0),
		likes(&"chi", &"paciere", 0.0), present(&"paciere", &"chi", 0)]
	s.effects = [
		say(&"paciere", &"con_chi", &"evento_pace", "Su, {chi} non è cattivo. Lasciala andare, questa."),
		forgive(&"chi", &"con_chi"),
		remember(&"paciere", &"calmed", &"con_chi", &"", 12.0, &"", 0.0, E.ROLE, &"chi"),
		mood(3.0, &"", 0.0, E.ROLE, &"chi"),
	]
	return s


## Un sabato d'autunno chi è più di compagnia (Rosa) organizza la castagnata: la sera
## tutti hanno lo stesso impegno all'osteria, tranne chi è in rotta con lei o ha già da
## fare. Chi c'è torna a casa con un bel ricordo degli altri. Più probabile se il paese
## è teso: è il modo di ricucire.
func castagnata() -> Storylet:
	var s := story(&"castagnata", "La castagnata", K.UNITES, 0.6, 13.0, 30.0)
	s.roles = [&"chi"]
	s.conditions = [seasons([&"autunno"]), weekdays([5]), hours(8.0, 12.0), trait_between(&"chi", &"sociability", 80.0, 100.0)]
	s.effects = [
		say(&"chi", &"", &"evento_castagnata", "Stasera castagne e vino nuovo all'osteria. Siete tutti invitati!"),
		gather(&"chi", &"castagnata", "Castagnata all'osteria", 19.0, 1.5),
		remember(&"chi", &"invites_all", &"castagnata", &"osteria", 8.0),
	]
	return s


## Una mattina Ginevra non è in stalla. Ottavio lascia perdere il resto e la cerca nel
## bosco, lo sa tutto il paese, e il sospetto cade su chi lui stima meno (anche su di
## te). Dopo un giorno e mezzo la capra torna da sola: il sospetto resta.
func ginevra_sparisce() -> Storylet:
	var s := story(&"ginevra_sparisce", "Ginevra sparisce", K.DIVIDES, 0.3, 20.0, 24.0)
	s.roles = [&"chi"]
	s.conditions = [hours(5.0, 8.0), states([&"piatto", &"vivo"]), owns(&"chi", &"ginevra")]
	s.duration_hours = 30.0
	var search := GoalDefinition.new()
	search.id = &"cercare_ginevra"
	search.label = "Ritrovare Ginevra"
	search.steps = [GoalStep.create("Cercare Ginevra nel bosco", &"cercare", 6.0, 7.0, 19.0, 1.5)]
	search.deadline_days = 3
	search.importance = 0.55
	search.reward_mood = 0.0
	search.fail_mood = 0.0
	s.effects = [
		vanish(&"ginevra", 30.0),
		say(&"chi", &"", &"evento_ginevra", "Ginevra? Ginevra! Non c'è più... Qualcuno l'ha vista?"),
		with_goal(E.GIVE_GOAL, &"chi", search),
		mood(-10.0, &"", 0.0, E.ROLE, &"chi"),
		remember(&"chi", &"goat_missing", &"ginevra", &"stalla", -8.0),
		suspect(&"chi", &"suspected", &"ginevra", -22.0),
	]
	s.end_effects = [
		back(&"ginevra"),
		with_goal(E.DROP_GOAL, &"chi", search),
		say(&"chi", &"", &"evento_ginevra_torna", "Ginevra! Eccoti. Dove ti eri cacciata, brutta bestia?"),
		mood(10.0, &"", 0.0, E.ROLE, &"chi"),
		remember(&"chi", &"goat_back", &"ginevra", &"stalla", 6.0),
	]
	return s


## Un pomeriggio, all'alpeggio, Bianchina non è più dietro a Tóni (di solito non lo
## molla un passo). Lui pianta lì tutto e la cerca nel bosco fino a sera, lo viene a
## sapere il paese, e il sospetto cade su chi stima meno (spesso Ottavio, il rivale di
## pascolo; anche su di te). Il mattino dopo la capra è di nuovo alla baita, con l'aria
## di chi ha mangiato quello che non doveva: il sospetto resta.
func bianchina_sparisce() -> Storylet:
	var s := story(&"bianchina_sparisce", "Bianchina sparisce", K.DIVIDES, 0.25, 25.0, 24.0)
	s.roles = [&"chi"]
	s.conditions = [hours(13.0, 16.0), states([&"piatto", &"vivo"]), owns(&"chi", &"bianchina")]
	s.duration_hours = 18.0
	var search := GoalDefinition.new()
	search.id = &"cercare_bianchina"
	search.label = "Ritrovare Bianchina"
	search.steps = [GoalStep.create("Cercare Bianchina nel bosco", &"cercare", 4.0, 7.0, 20.0, 1.5)]
	search.deadline_days = 2
	search.importance = 0.6
	search.reward_mood = 0.0
	search.fail_mood = 0.0
	s.effects = [
		vanish(&"bianchina", 18.0),
		say(&"chi", &"", &"evento_bianchina", "Bianchina? Bianchina! Era qui dietro... Chi l'ha vista, la mia capra?"),
		with_goal(E.GIVE_GOAL, &"chi", search),
		mood(-12.0, &"", 0.0, E.ROLE, &"chi"),
		remember(&"chi", &"goat_missing", &"bianchina", &"alpeggio", -8.0),
		suspect(&"chi", &"suspected", &"bianchina", -22.0),
	]
	s.end_effects = [
		back(&"bianchina"),
		with_goal(E.DROP_GOAL, &"chi", search),
		say(&"chi", &"", &"evento_bianchina_torna", "Bianchina! Eccola, la strega. E dove sei stata, eh? Hai l'aria di una che ha mangiato le piante."),
		mood(12.0, &"", 0.0, E.ROLE, &"chi"),
		remember(&"chi", &"goat_back", &"bianchina", &"baita_margaro", 6.0),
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


func resents(role: StringName, other: StringName, below: float) -> StoryCondition:
	var c := C.new()
	c.kind = C.RESENTS
	c.role = role
	c.other = other
	c.from = below
	return c


func likes(role: StringName, other: StringName, at_least: float) -> StoryCondition:
	var c := C.new()
	c.kind = C.LIKES
	c.role = role
	c.other = other
	c.from = at_least
	return c


func trait_between(role: StringName, trait_name: StringName, from: float, to: float) -> StoryCondition:
	var c := C.new()
	c.kind = C.TRAIT
	c.role = role
	c.values = [trait_name]
	c.from = from
	c.to = to
	return c


## `role` in un luogo pubblico (o in uno di `places`), con `other` e almeno `others` persone.
func present(role: StringName, other: StringName, others: int, places: Array[StringName] = []) -> StoryCondition:
	var c := C.new()
	c.kind = C.PRESENT
	c.role = role
	c.other = other
	c.numbers = [others]
	c.values = places
	return c


func say(role: StringName, other: StringName, situation: StringName, fallback: String) -> StoryEffect:
	var e := E.new()
	e.kind = E.SAY
	e.role = role
	e.other = other
	e.verb = situation
	e.text = fallback
	return e


func tell_off(role: StringName, other: StringName) -> StoryEffect:
	var e := E.new()
	e.kind = E.TELL_OFF
	e.role = role
	e.other = other
	return e


func forgive(role: StringName, other: StringName) -> StoryEffect:
	var e := E.new()
	e.kind = E.FORGIVE
	e.role = role
	e.other = other
	return e


## Chi è nel luogo di `subject` (un ruolo) ricorda quello che ha fatto.
func witnessed(subject: StringName, verb: StringName, object: StringName, weight: float, sides: bool) -> StoryEffect:
	var e := remember(subject, verb, object, &"", weight, &"", 0.0, E.WITNESSES, subject)
	e.sides = sides
	return e


func gather(role: StringName, event: StringName, label: String, hour: float, lasting: float) -> StoryEffect:
	var e := E.new()
	e.kind = E.GATHER
	e.role = role
	e.verb = event
	e.text = label
	e.hour = hour
	e.hours = lasting
	return e


func owns(role: StringName, animal: StringName) -> StoryCondition:
	var c := C.new()
	c.kind = C.OWNS
	c.role = role
	c.values = [animal]
	return c


func vanish(animal: StringName, lasting: float) -> StoryEffect:
	var e := E.new()
	e.kind = E.VANISH
	e.subject = animal
	e.hours = lasting
	return e


func back(animal: StringName) -> StoryEffect:
	var e := E.new()
	e.kind = E.RETURN
	e.subject = animal
	return e


func with_goal(kind: StringName, role: StringName, def: GoalDefinition) -> StoryEffect:
	var e := E.new()
	e.kind = kind
	e.role = role
	e.goal = def
	return e


func suspect(role: StringName, verb: StringName, object: StringName, weight: float) -> StoryEffect:
	var e := E.new()
	e.kind = E.SUSPECT
	e.role = role
	e.verb = verb
	e.object = object
	e.amount = weight
	return e


func sound(id: StringName, place: StringName, times: int) -> StoryEffect:
	var e := E.new()
	e.kind = E.SOUND
	e.sound = id
	e.place = place
	e.times = times
	return e


func remember(subject: StringName, verb: StringName, object: StringName, place: StringName, weight: float, trait_name: StringName = &"", trait_amount: float = 0.0, who: StringName = E.ALL, role: StringName = &"") -> StoryEffect:
	var e := E.new()
	e.kind = E.REMEMBER
	e.subject = subject
	e.verb = verb
	e.object = object
	e.place = place
	e.amount = weight
	e.trait_name = trait_name
	e.trait_amount = trait_amount
	e.who = who
	e.role = role
	return e


func mood(points: float, trait_name: StringName = &"", trait_amount: float = 0.0, who: StringName = E.ALL, role: StringName = &"") -> StoryEffect:
	var e := E.new()
	e.kind = E.MOOD
	e.amount = points
	e.trait_name = trait_name
	e.trait_amount = trait_amount
	e.who = who
	e.role = role
	return e

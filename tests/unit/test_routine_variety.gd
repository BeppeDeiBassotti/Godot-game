extends TestCase
## Le giornate non sono tutte uguali (DayFlavor): in una settimana di paese, ora per
## ora, un abitante non deve stare negli stessi posti del giorno prima quasi sempre.
## Gli impegni restano rispettati (lo controlla test_village_day).

const VILLAGE := preload("res://tests/unit/test_village_day.gd")
const DAYS := 8
const FROM_HOUR := 7
const TO_HOUR := 22


## Frazione delle ore (7–22) passate negli stessi posti della stessa ora del giorno prima.
static func sameness(places: Dictionary, id: StringName, days: int) -> float:
	var same := 0
	var total := 0
	for d in range(2, days + 1):
		for h in range(FROM_HOUR, TO_HOUR):
			var today: Array = places[id].get((d - 1) * 24 + h, [])
			var before: Array = places[id].get((d - 2) * 24 + h, [])
			total += 1
			if today == before:
				same += 1
	return float(same) / maxf(total, 1.0)


func test_days_are_not_all_the_same() -> void:
	var village: TestCase = VILLAGE.new()
	var r: Dictionary = village._simulate(DAYS)
	var sum := 0.0
	var parts: PackedStringArray = []
	for id: StringName in VILLAGE.IDS:
		var s := sameness(r.places, id, DAYS)
		sum += s
		parts.append("%s %d%%" % [id, roundi(s * 100.0)])
	var avg := sum / VILLAGE.IDS.size()
	print("  ore uguali al giorno prima: media %d%% (%s)" % [roundi(avg * 100.0), ", ".join(parts)])
	# prima della giornata variabile era il 53%: chi ha una bottega resta alto, ed è giusto
	assert_true(avg < 0.5, "giornate troppo uguali: %d%% delle ore come il giorno prima" % roundi(avg * 100.0))
	var kinds := {}
	for id: StringName in VILLAGE.IDS:
		kinds[(r.minds[id] as NpcMind).day_plan.get("kind", "")] = true
	assert_true(kinds.size() >= 3, "l'ultimo giorno quasi tutti hanno la stessa giornata: %s" % [kinds.keys()])


func test_flavor_is_deterministic_and_depends_on_character() -> void:
	var lazy := Personality.new()
	lazy.impulsivity = 100.0
	lazy.values = {&"lavoro": 0.0}
	var busy := Personality.new()
	busy.impulsivity = 0.0
	busy.values = {&"lavoro": 100.0}
	var a := DayFlavor.pick(&"x", 5, 7, lazy, 30.0, Weather.Kind.VELATO, 2)
	assert_eq(a, DayFlavor.pick(&"x", 5, 7, lazy, 30.0, Weather.Kind.VELATO, 2))
	var n_lazy := 0
	var n_busy := 0
	for d in range(1, 200):
		if DayFlavor.pick(&"x", d, 7, lazy, 30.0, Weather.Kind.VELATO, 2) == DayFlavor.LAZY:
			n_lazy += 1
		if DayFlavor.pick(&"x", d, 7, busy, 70.0, Weather.Kind.VELATO, 2) == DayFlavor.LAZY:
			n_busy += 1
	assert_true(n_lazy > n_busy * 2, "svogliato %d volte contro %d" % [n_lazy, n_busy])


func test_fog_keeps_people_out_of_the_woods() -> void:
	var out := 0
	var fog_out := 0
	for d in range(1, 300):
		if DayFlavor.pick(&"y", d, 1, null, 60.0, Weather.Kind.SERENO, 2) == DayFlavor.OUT:
			out += 1
		if DayFlavor.pick(&"y", d, 1, null, 60.0, Weather.Kind.NEBBIOSO, 2) == DayFlavor.OUT:
			fog_out += 1
	assert_true(out > fog_out * 2, "voglia di uscire col sole %d, con la nebbia %d" % [out, fog_out])


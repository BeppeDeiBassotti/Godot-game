extends TestCase
## Simula tutto il paese (5 NPC) per una settimana senza scena: i corpi sono
## perfetti e arrivano subito dove la mente vuole andare. Controlla che la
## giornata di ognuno sia credibile, dal mattino alla sera.

const IDS: Array[StringName] = [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio"]
const STEP := 0.05


## Ritorna { "places": {npc_id: {total_hour_int: [luoghi]}}, "minds": {...}, "talks": int }
func _simulate(days: int, rng_seed := 3) -> Dictionary:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng(rng_seed)
	ctx.places = TestPlaces.village()
	var minds := {}
	for id in IDS:
		var mind := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
		minds[id] = mind
		ctx.households[mind.household.house_id] = mind.household
	var places := {}
	var talks := [0]
	for id in IDS:
		places[id] = {}
		(minds[id] as NpcMind).talked_with.connect(func(_o: StringName) -> void: talks[0] += 1)
	var t := GameTime.starting_at(1, 6.0)
	while t.total_hours < 6.0 + days * 24.0:
		ctx.day = t.day()
		ctx.hour = t.hour()
		for id in IDS:
			var mind: NpcMind = minds[id]
			var where := mind.current_target if mind.current else &""
			ctx.npc_places[id] = where
			ctx.npc_positions[id] = TestPlaces.position_of(ctx.places, where)
		for id in IDS:
			var mind: NpcMind = minds[id]
			mind.tick(STEP, ctx)
			var where: StringName = ctx.npc_places[id]
			mind.household.update(t.hour(), where in [mind.household.house_id, StringName("letto_" + id)], mind.is_asleep())
			var key := int(t.total_hours)
			var seen: Array = places[id].get_or_add(key, [])
			var label := String(where) + (":dorme" if mind.is_asleep() else "")
			if not label in seen:
				seen.append(label)
		t.total_hours += STEP
	return {"places": places, "minds": minds, "talks": talks[0]}


## Quante volte, in quei giorni e in quell'ora del giorno, l'NPC era in `place`.
func _count(places: Dictionary, id: StringName, place: String, hour: int, day_list: Array) -> int:
	var n := 0
	for d: int in day_list:
		var seen: Array = places[id].get((d - 1) * 24 + hour, [])
		for s: String in seen:
			if s.begins_with(place):
				n += 1
				break
	return n


func test_everybody_sleeps_at_night_in_their_bed() -> void:
	var r := _simulate(7)
	for id in IDS:
		var nights := 0
		for d in range(1, 7):
			var seen: Array = r.places[id].get(d * 24 + 2, [])  # le 2 di notte
			if ("letto_%s:dorme" % id) in seen:
				nights += 1
		assert_true(nights >= 5, "%s dorme nel suo letto alle 2 almeno 5 notti su 6: %d" % [id, nights])


func test_daily_routines() -> void:
	var r := _simulate(7)
	var p: Dictionary = r.places
	var weekdays := [1, 2, 3, 4, 5]
	assert_true(_count(p, &"don_livio", "chiesa", 7, [1, 2, 3, 4, 5, 6]) >= 4, "Don Livio dice messa la mattina")
	assert_true(_count(p, &"giulia", "piazzetta", 10, weekdays) >= 3, "Giulia lavora in piazza nei giorni feriali")
	assert_true(_count(p, &"ottavio", "prato_capre", 11, [1, 2, 3, 4, 5, 6, 7]) >= 4, "Ottavio porta le bestie al pascolo")
	assert_true(_count(p, &"rosa", "osteria", 20, [1, 2, 3, 4, 5, 6, 7]) >= 5, "Rosa la sera serve all'osteria")


func test_sunday_mass_gathers_people() -> void:
	var r := _simulate(7)
	var best := 0
	for h: int in [9, 10]:
		var n := 0
		for id in IDS:
			if (r.places[id].get(6 * 24 + h, []) as Array).has("chiesa"):
				n += 1
		best = maxi(best, n)
	assert_true(best >= 3, "alla messa della domenica ci sono almeno 3 persone: %d" % best)


func test_people_meet_and_needs_hold() -> void:
	var r := _simulate(7)
	assert_true(r.talks >= 30, "in una settimana si parla parecchio: %d" % r.talks)
	for id in IDS:
		var mind: NpcMind = r.minds[id]
		assert_true(mind.satisfaction > 30.0, "%s è ragionevolmente contento: %.0f" % [id, mind.satisfaction])
		for n: Need in mind.needs.values():
			assert_true(n.value > 5.0, "%s: %s non crolla (%.0f)" % [id, n.id, n.value])

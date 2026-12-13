extends TestCase
## Casa: dispensa che si svuota e si riempie, luci, porta e abitudini con le chiavi.


func test_pantry_empties_and_refills() -> void:
	var h := Household.create(&"casa_rosa", &"rosa", Household.KeyHabit.OPEN_BY_DAY, &"cassetto", 1)
	assert_true(h.take_portion())
	assert_false(h.take_portion(), "dispensa vuota")
	assert_eq(h.pantry_need(), 1.0)
	h.restock(100)
	assert_eq(h.pantry, h.pantry_capacity, "non oltre la capienza")
	assert_eq(h.pantry_need(), 0.0)


func test_eating_needs_food_and_shopping_restocks() -> void:
	var mind := NpcMind.new()
	mind.npc_id = &"rosa"
	mind.household = Household.create(&"casa_rosa", &"rosa", Household.KeyHabit.OPEN_BY_DAY, &"cassetto", 0)
	var ctx := WorldContext.new()
	ctx.households[&"casa_rosa"] = mind.household
	var eat := NpcAction.new()
	eat.uses_pantry = true
	assert_eq(eat.score(mind, ctx), 0.0, "frigo vuoto: niente pranzo a casa")
	var shop := NpcAction.new()
	shop.restocks_pantry = 4
	shop.start(mind, ctx)
	assert_eq(mind.household.pantry, 4)
	eat.start(mind, ctx)
	assert_eq(mind.household.pantry, 3, "mangiare consuma una porzione")


func test_key_habits() -> void:
	var open := Household.create(&"a", &"a", Household.KeyHabit.OPEN_BY_DAY, &"x")
	open.update(12.0, false, false)
	assert_false(open.door_locked, "di giorno aperta anche se esce")
	open.update(23.0, true, false)
	assert_true(open.door_locked, "di notte chiude")
	var locked := Household.create(&"b", &"b", Household.KeyHabit.ALWAYS_LOCKED, &"x")
	locked.update(12.0, true, false)
	assert_true(locked.door_locked)
	var mat := Household.create(&"c", &"c", Household.KeyHabit.KEY_UNDER_MAT, &"sotto_zerbino")
	mat.update(12.0, true, false)
	assert_false(mat.door_locked, "in casa e sveglio: aperta")
	mat.update(12.0, false, false)
	assert_true(mat.door_locked, "esce: chiude e lascia la chiave sotto lo zerbino")


func test_who_can_open() -> void:
	var h := Household.create(&"casa_giulia", &"giulia", Household.KeyHabit.ALWAYS_LOCKED, &"valigia")
	h.update(12.0, false, false)
	assert_true(h.can_open(&"giulia"))
	assert_false(h.can_open(&"player"))
	assert_true(h.can_open(&"player", true), "con la chiave di scorta sì")


func test_lights_only_when_home_awake_and_dark() -> void:
	var h := Household.create(&"a", &"a", Household.KeyHabit.OPEN_BY_DAY, &"x")
	h.update(20.0, true, false)
	assert_true(h.lights_on)
	h.update(20.0, true, true)
	assert_false(h.lights_on, "dorme: luce spenta")
	h.update(20.0, false, false)
	assert_false(h.lights_on, "fuori casa: luce spenta")
	h.update(13.0, true, false)
	assert_false(h.lights_on, "di giorno non serve")


func test_owner_filter() -> void:
	var ctx := WorldContext.new()
	ctx.places = TestPlaces.village()
	var mind := NpcMind.new()
	mind.npc_id = &"rosa"
	mind.home_place = &"casa_rosa"
	ctx.npc_positions[&"rosa"] = Vector3(18.8, 0, 7.7)
	var sleep := NpcAction.new()
	sleep.target_tag = &"letto"
	sleep.owner_filter = NpcAction.OwnerFilter.OWN
	assert_eq(sleep.choose_target(mind, ctx), &"letto_rosa")
	var drink := NpcAction.new()
	drink.target_tag = &"acqua"
	ctx.npc_positions[&"rosa"] = Vector3(33, 0, 1)  # davanti a casa di Ottavio
	assert_true(drink.choose_target(mind, ctx) != &"casa_ottavio", "non beve a casa d'altri")
	var visit := NpcAction.new()
	visit.target_tag = &"casa"
	visit.owner_filter = NpcAction.OwnerFilter.OTHERS
	ctx.npc_places[&"ottavio"] = &"casa_ottavio"
	assert_eq(visit.choose_target(mind, ctx), &"casa_ottavio", "una visita va a casa d'altri, la più vicina")


func test_talk_cooldown() -> void:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.npc_places = {&"rosa": &"osteria", &"ottavio": &"osteria"}
	var mind := NpcMind.new()
	mind.npc_id = &"rosa"
	var talks := [0]
	mind.talked_with.connect(func(_o: StringName) -> void: talks[0] += 1)
	var talk := TalkAction.new()
	for i in 10:
		ctx.hour = 20.0 + i * 0.05
		talk.perform(mind, 0.05, ctx)
	assert_eq(talks[0], 1, "una sola chiacchierata in mezz'ora con la stessa persona")
	ctx.hour = 21.2
	talk.perform(mind, 0.05, ctx)
	assert_eq(talks[0], 2, "dopo un'ora si torna a parlare")


func _visitor() -> Array:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.places = TestPlaces.village()
	var mind := NpcMind.new()
	mind.npc_id = &"don_livio"
	ctx.npc_positions[&"don_livio"] = Vector3(33, 0, 1)  # davanti a casa di Ottavio
	var visit := NpcAction.new()
	visit.target_tag = &"casa"
	visit.owner_filter = NpcAction.OwnerFilter.OTHERS
	return [mind, ctx, visit]


func test_visits_only_open_doors_with_someone_home() -> void:
	var v := _visitor()
	var ctx: WorldContext = v[1]
	assert_eq(v[2].choose_target(v[0], ctx), &"", "nessuno in casa: niente visite")
	ctx.npc_places[&"ottavio"] = &"casa_ottavio"
	ctx.npc_places[&"rosa"] = &"letto_rosa"
	assert_eq(v[2].choose_target(v[0], ctx), &"casa_ottavio", "Ottavio è in casa: si bussa da lui")
	ctx.locked_places[&"casa_ottavio"] = &"ottavio"
	assert_eq(v[2].choose_target(v[0], ctx), &"casa_rosa", "porta di Ottavio chiusa a chiave: va da Rosa")


func test_owner_can_go_home_even_if_locked() -> void:
	var ctx := WorldContext.new()
	ctx.rng = seeded_rng()
	ctx.places = TestPlaces.village()
	ctx.locked_places[&"casa_giulia"] = &"giulia"
	var go_home := NpcAction.new()
	go_home.target_place = &"casa_giulia"
	var giulia := NpcMind.new()
	giulia.npc_id = &"giulia"
	assert_true(go_home.score(giulia, ctx) > 0.0, "ha la chiave")
	var other := NpcMind.new()
	other.npc_id = &"rosa"
	assert_eq(go_home.score(other, ctx), 0.0, "gli altri restano fuori")


func test_blocked_door_makes_npc_give_up_for_a_while() -> void:
	var v := _visitor()
	var mind: NpcMind = v[0]
	var ctx: WorldContext = v[1]
	ctx.npc_places[&"ottavio"] = &"casa_ottavio"
	mind.actions = [v[2]]
	mind.tick(0.05, ctx)
	assert_eq(mind.current_target, &"casa_ottavio")
	mind.door_blocked(ctx)
	assert_true(mind.current_target != &"casa_ottavio", "rinuncia e sceglie altro")
	assert_true(mind.is_shut_out_of(&"casa_ottavio", ctx.total_hours() + 1.0))
	assert_false(mind.is_shut_out_of(&"casa_ottavio", ctx.total_hours() + NpcMind.SHUT_OUT_HOURS + 0.1), "dopo un po' riprova")


func test_in_the_evening_whoever_is_home_locks_in() -> void:
	var open := Household.create(&"a", &"a", Household.KeyHabit.OPEN_BY_DAY, &"x")
	open.update(19.5, false, false)
	assert_false(open.door_locked, "la sera fuori casa: aperta come di giorno")
	open.update(19.5, true, false)
	assert_true(open.door_locked, "la sera in casa: si chiude dentro a chiave")
	var mat := Household.create(&"c", &"c", Household.KeyHabit.KEY_UNDER_MAT, &"sotto_zerbino")
	mat.update(20.0, true, false)
	assert_true(mat.door_locked, "anche chi tiene la chiave sotto lo zerbino")
	mat.update(10.0, true, false)
	assert_false(mat.door_locked, "di mattina in casa riapre")


func test_a_scare_keeps_the_door_locked_by_day() -> void:
	var open := Household.create(&"a", &"a", Household.KeyHabit.OPEN_BY_DAY, &"x")
	open.become_cautious(Terror.CAUTIOUS_HOURS)
	open.update(11.0, true, false)
	assert_true(open.door_locked, "spaventato: chiuso a chiave anche di giorno")


## Richiesta dell'utente del 13/12/2026: chi va a dormire chiude sempre a chiave.
func test_going_to_bed_always_locks() -> void:
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	assert_eq(HomeLock.reason(rosa, 12.0, 12.0, false), &"", "di giorno, in compagnia, tranquilla: porta com'è")
	var bed := NpcAction.new()
	bed.id = &"dormire"
	bed.animation = &"dormire"
	rosa.current = bed
	assert_eq(HomeLock.reason(rosa, 14.0, 14.0, false), &"letto", "anche un pisolino di giorno")
	var h := Household.create(&"casa_rosa", &"rosa", Household.KeyHabit.OPEN_BY_DAY, &"x")
	h.members.append(&"gigi")
	h.update_family(14.0, {&"rosa": true, &"gigi": true}, {&"rosa": true, &"gigi": false}, {})
	assert_true(h.door_locked, "Rosa dorme, Gigi è sveglio in casa: la porta è chiusa a chiave")


## Chi è in casa ci pensa: paura, o il buio da solo, o un carattere pauroso col buio.
func test_who_is_home_decides_to_lock() -> void:
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	rosa.personality.courage = 60.0
	assert_eq(HomeLock.reason(rosa, 18.0, 18.0, true), &"", "ancora chiaro")
	assert_eq(HomeLock.reason(rosa, 18.6, 18.6, false), &"", "buio ma non è sola e non ha paura")
	assert_eq(HomeLock.reason(rosa, 18.6, 18.6, true), &"buio_solo")
	rosa.personality.courage = 20.0
	assert_eq(HomeLock.reason(rosa, 18.6, 18.6, false), &"buio", "una paurosa chiude anche in compagnia")
	rosa.personality.courage = 60.0
	MoodRules.set_for(rosa, MoodRules.TERRIFIED, 13.0, &"spari")
	assert_eq(HomeLock.reason(rosa, 12.0, 12.0, false), &"paura", "di giorno, se ha paura")
	var h := Household.create(&"casa_rosa", &"rosa", Household.KeyHabit.OPEN_BY_DAY, &"x")
	h.update(12.0, true, false, true)
	assert_true(h.door_locked)
	h.update(12.0, true, false, false)
	assert_false(h.door_locked, "passata la paura riapre, di giorno")

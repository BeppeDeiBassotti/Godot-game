extends TestCase
## Afferrare e portare gli oggetti tenendo premuto E (sim/items/grab_rules.gd), le cose
## ingombranti che non entrano in tasca, la roba d'altri portata via e il cibo che
## ridà salute (NeedRules.eat).

const MELA: ItemDefinition = preload("res://data/items/mela.tres")
const PANE: ItemDefinition = preload("res://data/items/pane.tres")
const MINESTRA: ItemDefinition = preload("res://data/items/minestra.tres")
const SEDIA: ItemDefinition = preload("res://data/items/sedia.tres")
const SACCO: ItemDefinition = preload("res://data/items/sacco.tres")
const P := AgentState.PLAYER_ID

var registry := ItemRegistry.new()


func test_bulky_things_cannot_be_pocketed() -> void:
	assert_true(SEDIA.is_bulky(), "la sedia è ingombrante")
	assert_false(MELA.is_bulky(), "la mela no")
	assert_false(GrabRules.can_pocket(SEDIA))
	assert_true(GrabRules.can_pocket(MELA))
	var bag := Inventory.create(P, 200.0, 20)
	var chair := registry.create(SEDIA)
	assert_false(bag.can_add(chair), "una sedia non entra in tasca, nemmeno con tanto posto")
	assert_false(Inventory.transfer(chair, null, bag, P, 0.0), "e il passaggio non avviene")
	assert_true(bag.items.is_empty())
	var box := Inventory.create(&"baule_ernesto", 500.0, 30)
	assert_false(box.can_add(chair), "né in un baule")
	assert_true(bag.can_add(registry.create(MELA)), "una mela sì")


func test_every_bulky_item_has_a_scene_and_can_be_grabbed() -> void:
	var found := 0
	for def in ItemDefinition.all():
		if not def.is_bulky():
			continue
		found += 1
		assert_true(GrabRules.can_grab(def), "%s si può afferrare" % def.id)
		assert_true(ResourceLoader.exists(def.scene_path), "%s ha la sua scena" % def.id)
	assert_true(found >= 5, "sedia, sgabello, cassa, damigiana, sacco")


func test_too_heavy_cannot_be_lifted() -> void:
	var anvil := ItemDefinition.new()
	anvil.id = &"incudine"
	anvil.weight = GrabRules.MAX_WEIGHT + 10.0
	assert_false(GrabRules.can_grab(anvil))
	assert_false(GrabRules.can_grab(null))
	assert_true(GrabRules.can_grab(SACCO), "un sacco da 25 kg sì")


func test_heavy_things_slow_you_down() -> void:
	assert_almost(GrabRules.speed_factor(0.2), 1.0, 0.001, "una mela non pesa")
	assert_almost(GrabRules.speed_factor(GrabRules.LIGHT_WEIGHT), 1.0, 0.001)
	assert_true(GrabRules.speed_factor(25.0) < GrabRules.speed_factor(6.0), "più pesa, più si va piano")
	assert_almost(GrabRules.speed_factor(GrabRules.MAX_WEIGHT), GrabRules.HEAVY_SPEED_FACTOR, 0.001)
	assert_true(GrabRules.may_run(MELA), "con una mela si corre")
	assert_false(GrabRules.may_run(SEDIA), "con una sedia in braccio no")
	assert_true(GrabRules.may_run(null), "a mani vuote sì")


func test_light_things_fly_further() -> void:
	assert_true(GrabRules.throw_speed(0.2) > GrabRules.throw_speed(4.0))
	assert_true(GrabRules.throw_speed(4.0) > GrabRules.throw_speed(25.0))
	assert_true(GrabRules.throw_speed(GrabRules.MAX_WEIGHT) >= GrabRules.THROW_SPEED_MIN - 0.001)
	assert_true(GrabRules.throw_speed(0.0) <= GrabRules.THROW_SPEED_MAX + 0.001)
	assert_true(GrabRules.hold_distance(SEDIA) > GrabRules.hold_distance(MELA), "una sedia si tiene più in là")


func test_moving_someone_elses_chair_a_little_is_nothing() -> void:
	var home := Vector3(10, 0, 10)
	# una sedia dell'osteria (di Rosa, ma non in casa sua) spostata a un altro tavolo
	assert_false(GrabRules.is_taken_away(&"rosa", P, home, home + Vector3(3, 0, 2), &"", &""))
	# portata dall'altra parte della piazza: è presa
	assert_true(GrabRules.is_taken_away(&"rosa", P, home, home + Vector3(15, 0, 0), &"", &""))


func test_carrying_it_out_of_the_owners_house_is_taking_it() -> void:
	var home := Vector3(0, 0, 0)
	assert_false(GrabRules.is_taken_away(&"ernesto", P, home, Vector3(2, 0, 0), &"ernesto", &"ernesto"), "dentro casa sua")
	assert_true(GrabRules.is_taken_away(&"ernesto", P, home, Vector3(3, 0, 0), &"ernesto", &""), "appena fuori dalla porta")


func test_own_or_nobodys_things_are_never_taken() -> void:
	var far := Vector3(100, 0, 0)
	assert_false(GrabRules.is_taken_away(&"", P, Vector3.ZERO, far, &"", &""), "roba di nessuno")
	assert_false(GrabRules.is_taken_away(P, P, Vector3.ZERO, far, P, &""), "roba tua")
	assert_false(GrabRules.is_taken_away(&"ernesto", &"ernesto", Vector3.ZERO, far, &"ernesto", &""), "Ernesto con la sua sedia")


func test_put_back_in_its_place() -> void:
	var home := Vector3(5, 0, 5)
	assert_true(GrabRules.is_back_home(&"ernesto", home, home + Vector3(1, 0, 1), &"ernesto", &"ernesto"))
	assert_false(GrabRules.is_back_home(&"ernesto", home, home + Vector3(1, 0, 1), &"ernesto", &""), "vicino, ma fuori dalla casa")
	assert_false(GrabRules.is_back_home(&"rosa", home, home + Vector3(9, 0, 0), &"", &""), "lontano")


func test_carried_foreign_thing_is_spotted_only_once_taken_away() -> void:
	var agent := AgentState.create(P)
	var chair := registry.create(SEDIA, &"rosa")
	agent.carrying = chair
	assert_eq(Challenge.spotted(agent), null, "spostarla vicino al suo posto non dà nell'occhio")
	agent.carrying_away = true
	assert_eq(Challenge.spotted(agent), chair, "portata via in braccio si vede")
	agent.carrying = registry.create(SEDIA, P)
	assert_eq(Challenge.spotted(agent), null, "la tua sedia è tua")


func test_carried_away_then_picked_up_is_one_theft() -> void:
	var npcs := {&"ernesto": true}
	var item := registry.create(MELA, &"ernesto")
	# portata via afferrandola: la riga della storia che CharacterGrab aggiunge
	item.history.append({"by": P, "from": &"mondo", "to": P, "hour": 1.0, "how": &"portato"})
	assert_eq(HomeTheft.victim_of(item, P, npcs), &"ernesto", "portarla via è prenderla")
	var bag := Inventory.create(P, 20.0, 8)
	assert_true(Inventory.transfer(item, null, bag, P, 2.0))
	assert_eq(HomeTheft.victim_of(item, P, npcs), &"", "metterla poi in tasca non è un secondo furto")


func test_eating_restores_health() -> void:
	var agent := AgentState.create(P)
	agent.needs = NeedRules.player_needs()
	agent.condition.health = 50.0
	NeedRules.eat(agent, PANE)
	assert_almost(agent.condition.health, 50.0 + 30.0 * NeedRules.HEAL_PER_FOOD_POINT, 0.01, "una pagnotta rimette in sesto")
	var before := agent.condition.health
	NeedRules.eat(agent, MINESTRA)
	assert_true(agent.condition.health - before > 30.0 * NeedRules.HEAL_PER_FOOD_POINT - 0.01, "la minestra di più")
	agent.condition.health = 99.0
	NeedRules.eat(agent, PANE)
	assert_almost(agent.condition.health, 100.0, 0.001, "non oltre 100")


func test_eating_does_not_raise_the_dying() -> void:
	var agent := AgentState.create(P)
	agent.condition.health = 0.0
	agent.condition.dying_since = 1.0
	NeedRules.eat(agent, PANE)
	assert_almost(agent.condition.health, 0.0, 0.001, "chi è moribondo ha bisogno di soccorso, non di pane")
	var ko := AgentState.create(P)
	ko.condition.health = 10.0
	ko.condition.knocked_out_until = 5.0
	NeedRules.eat(ko, PANE)
	assert_almost(ko.condition.health, 10.0, 0.001, "nemmeno chi è svenuto")


func test_non_food_heals_nothing() -> void:
	assert_almost(NeedRules.health_value(NeedRules.food_value(SEDIA)), 0.0, 0.001)
	assert_true(NeedRules.health_value({&"sete": 60.0}) > 0.0, "bere un po' aiuta")

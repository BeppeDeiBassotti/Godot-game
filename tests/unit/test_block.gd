extends TestCase
## Parata e fiato (scheda 2, C2): regole pure in BlockRules, fiato in AgentCondition.


func _w(id: StringName) -> WeaponData:
	return WeaponData.for_item(id)


func test_only_melee_from_the_front_is_blocked() -> void:
	var spada := _w(&"spada")
	var r := BlockRules.result(spada, _w(&"machete"), 10.0, 1.0, 100.0, 30.0)
	assert_true(float(r["factor"]) < 0.5, "la spada para bene un fendente davanti")
	assert_almost(float(BlockRules.result(spada, _w(&"machete"), 150.0, 1.0, 100.0, 30.0)["factor"]), 1.0, 0.001, "alle spalle no")
	assert_almost(float(BlockRules.result(spada, _w(&"pistola"), 0.0, 1.0, 100.0, 30.0)["factor"]), 1.0, 0.001, "una pallottola non si para")
	assert_almost(float(BlockRules.result(spada, _w(&"granata"), 0.0, 1.0, 100.0, 30.0)["factor"]), 1.0, 0.001, "un'esplosione nemmeno")
	assert_true(float(BlockRules.result(null, null, 0.0, 1.0, 100.0, 10.0)["factor"]) < 1.0, "un pugno si para a mani nude")
	assert_true(BlockRules.blockable(_w(&"morso_zombie")), "il morso di uno zombie si para")


func test_perfect_parry_stops_everything() -> void:
	var r := BlockRules.result(_w(&"coltello"), _w(&"spada"), 0.0, BlockRules.PERFECT_WINDOW * 0.5, 100.0, 40.0)
	assert_true(r["perfect"], "guardia alzata all'ultimo")
	assert_almost(float(r["factor"]), 0.0, 0.001, "niente danno")
	var late := BlockRules.result(_w(&"coltello"), _w(&"spada"), 0.0, BlockRules.PERFECT_WINDOW + 0.5, 100.0, 40.0)
	assert_false(late["perfect"], "alzata da un pezzo è una parata normale")
	assert_true(float(late["cost"]) > float(r["cost"]), "e costa più fiato")


func test_what_you_hold_decides_how_well_you_block() -> void:
	var blade := _w(&"machete")
	var sword := 1.0 - float(BlockRules.result(_w(&"spada"), blade, 0.0, 1.0, 100.0, 30.0)["factor"])
	var knife := 1.0 - float(BlockRules.result(_w(&"coltello"), blade, 0.0, 1.0, 100.0, 30.0)["factor"])
	var bare := 1.0 - float(BlockRules.result(null, blade, 0.0, 1.0, 100.0, 30.0)["factor"])
	assert_true(sword > knife and knife > bare, "spada meglio del coltello, coltello meglio delle mani nude")
	assert_almost(BlockRules.block_of(null, blade), BlockRules.BARE_VS_BLADE, 0.001, "a mani nude contro una lama ci si taglia")
	assert_almost(BlockRules.block_of(_w(&"pistola"), null), BlockRules.FIST_BLOCK, 0.001, "con la pistola in mano si para come a mani nude")


func test_no_breath_breaks_the_guard() -> void:
	var r := BlockRules.result(_w(&"spada"), _w(&"machete"), 0.0, 1.0, 2.0, 30.0)
	assert_true(r["broken"], "senza fiato la guardia salta")
	assert_true(float(r["factor"]) > 0.5, "e passa quasi tutto")


func test_breath_is_spent_and_comes_back() -> void:
	var c := AgentCondition.new()
	assert_almost(c.stamina, BlockRules.STAMINA_MAX, 0.001)
	assert_true(c.spend_stamina(BlockRules.swing_cost(_w(&"spada"))), "c'era fiato")
	var after := c.stamina
	c.breathe(BlockRules.REGEN_DELAY * 0.5, false)
	assert_almost(c.stamina, after, 0.001, "appena dopo il colpo non riprende")
	c.breathe(BlockRules.REGEN_DELAY, false)
	c.breathe(1.0, false)
	assert_true(c.stamina > after, "poi torna")
	c.breathe(30.0, true)
	assert_almost(c.stamina, 0.0, 0.001, "correndo a lungo finisce")
	assert_false(c.spend_stamina(10.0), "e un colpo è da stanchi")
	var back := AgentCondition.from_dict(c.to_dict())
	assert_almost(back.stamina, c.stamina, 0.001, "il fiato si salva")


func test_winded_runs_again_only_after_a_while() -> void:
	assert_true(BlockRules.winded_after(0.0, false), "senza fiato: fiatone")
	assert_true(BlockRules.winded_after(BlockRules.SPRINT_FROM - 1.0, true), "ancora un po' di fiatone")
	assert_false(BlockRules.winded_after(BlockRules.SPRINT_FROM + 1.0, true), "ripreso: si corre")
	assert_false(BlockRules.winded_after(5.0, false), "con poco fiato ma senza fiatone si corre ancora")


func test_heavier_weapons_tire_more() -> void:
	assert_true(BlockRules.swing_cost(_w(&"spada")) > BlockRules.swing_cost(_w(&"coltello")), "la spada stanca più del coltello")
	assert_true(BlockRules.swing_cost(null) > 0.0, "anche un pugno costa")


func test_calm_people_block_more_than_hotheads() -> void:
	var calm := Personality.new()
	calm.impulsivity = 10.0
	var hot := Personality.new()
	hot.impulsivity = 95.0
	assert_true(BlockRules.npc_block_chance(calm, 100.0) > BlockRules.npc_block_chance(hot, 100.0), "chi è posato para di più")
	assert_true(BlockRules.npc_block_chance(calm, 1.0) < BlockRules.npc_block_chance(calm, 100.0), "senza fiato meno")


func test_quick_click_is_not_charged() -> void:
	var w := WeaponData.for_item(&"katana")
	assert_eq(BlockRules.charge_of(w, 0.1, BlockRules.STAMINA_MAX), 0.0)


func test_holding_charges_up_to_full() -> void:
	var w := WeaponData.for_item(&"katana")
	var half := BlockRules.charge_of(w, BlockRules.CHARGE_MIN + BlockRules.charge_time(w) / 2.0, BlockRules.STAMINA_MAX)
	assert_almost(half, 0.5, 0.01)
	assert_eq(BlockRules.charge_of(w, 10.0, BlockRules.STAMINA_MAX), 1.0)
	assert_almost(BlockRules.charged_damage(10.0, 1.0), 10.0 * (1.0 + BlockRules.CHARGE_DAMAGE))
	assert_true(BlockRules.charged_cost(w, 1.0) > BlockRules.swing_cost(w), "un colpo caricato costa più fiato")


func test_heavy_weapons_charge_slower() -> void:
	var light := WeaponData.for_item(&"coltello")
	var heavy := WeaponData.for_item(&"accetta")
	if light == null or heavy == null or light.windup >= heavy.windup:
		return
	assert_true(BlockRules.charge_time(heavy) > BlockRules.charge_time(light))


func test_no_breath_no_charge() -> void:
	var w := WeaponData.for_item(&"katana")
	assert_eq(BlockRules.charge_of(w, 10.0, BlockRules.swing_cost(w)), 0.0, "col fiato di un colpo solo non si carica")
	assert_true(BlockRules.charge_of(w, 10.0, BlockRules.swing_cost(w) * 1.6) < 1.0)

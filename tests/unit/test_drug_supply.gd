extends TestCase
## Da dove arriva la roba di Bill (DrugSupply): quello della corriera finché il giro della
## città va; Ernesto, la domenica, solo se il giro si rompe (Aldo morto o in cella).

var bill: NpcMind
var ctx: WorldContext


func _init() -> void:
	bill = NpcMind.from_definition(load("res://data/npcs/bill.tres"))
	ctx = WorldContext.new()
	for id: StringName in [&"bill", &"aldo", &"ernesto"]:
		ctx.minds[id] = bill if id == &"bill" else NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func _action(id: StringName) -> NpcAction:
	for a in bill.actions:
		if a.id == id:
			return a
	return null


func _supply_ok(a: NpcAction) -> bool:
	for c in a.considerations:
		if c is SupplyConsideration and c.evaluate(bill, ctx) <= 0.0:
			return false
	return true


func test_il_giro_va_e_bill_aspetta_la_corriera() -> void:
	assert_false(DrugSupply.chain_broken(ctx))
	assert_true(_supply_ok(_action(&"corriera")))
	assert_false(_supply_ok(_action(&"roba_ernesto")), "Ernesto solo se il giro è rotto")


func test_aldo_in_cella_rompe_il_giro_e_bill_va_da_ernesto() -> void:
	ctx.jailed[&"aldo"] = true
	assert_true(DrugSupply.chain_broken(ctx))
	assert_false(_supply_ok(_action(&"corriera")), "quello della corriera non viene più")
	assert_true(_supply_ok(_action(&"roba_ernesto")))
	assert_true(_action(&"roba_ernesto").gains.has(&"metanfetamina"))


func test_senza_ernesto_niente_roba() -> void:
	ctx.minds.erase(&"aldo")
	ctx.jailed[&"ernesto"] = true
	assert_false(_supply_ok(_action(&"corriera")))
	assert_false(_supply_ok(_action(&"roba_ernesto")))

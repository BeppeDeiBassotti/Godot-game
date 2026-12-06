extends TestCase
## La casa della zia a parole (scheda 21, C3): le righe della finestra del cantiere e
## della pagina "Casa" del taccuino dicono cosa manca, cosa si può fare adesso e chi ha
## dato una mano; la domanda "Mi darebbe una mano?" si propone solo quando serve.

const Build := preload("res://tools/build_renovation.gd")
const P := AgentState.PLAYER_ID

var catalog: RenovationCatalog
var state: HouseState
var items: ItemRegistry
var bag: Inventory


func _init() -> void:
	catalog = RenovationCatalog.new()
	for j in Build.jobs():
		catalog.add(j)
	state = HouseState.new()
	items = ItemRegistry.new()
	bag = Inventory.create(P, 500.0, 200)


func _def(id: StringName) -> ItemDefinition:
	var d := ItemDefinition.new()
	d.id = id
	d.display_name = String(id)
	d.weight = 0.1
	return d


func _give(id: StringName, count: int = 1) -> void:
	for i in count:
		Inventory.transfer(items.create(_def(id), P), null, bag, P, 0.0)


func _row(id: StringName) -> Dictionary:
	for r in RenovationView.rows(catalog, state, bag, {&"asse": "Asse di larice"}, {&"ernesto": "Ernesto"}):
		if r["id"] == id:
			return r
	return {}


func test_row_says_what_is_missing_and_what_you_carry() -> void:
	var r := _row(&"tetto_travi")
	assert_eq(r["status"], RenovationRules.Status.MATERIALS)
	assert_true("\n".join(r["notes"]).contains("Mancano: asse di larice × 4, chiodi × 2."), "dice i materiali che mancano, col nome vero")
	assert_true((r["deliver"] as Dictionary).is_empty(), "a tasche vuote non c'è niente da posare")
	assert_false(r["can_work"], "senza materiali non si lavora")
	_give(&"asse", 2)
	r = _row(&"tetto_travi")
	assert_eq(int(r["deliver"][&"asse"]), 2)
	assert_true("\n".join(r["notes"]).contains("Hai addosso: asse di larice × 2."), "dice cosa puoi posare")


func test_row_follows_the_work() -> void:
	var job := catalog.find(&"tetto_travi")
	_give(&"asse", 4)
	_give(&"chiodi", 2)
	RenovationRules.deliver(job, state, bag, P, 1.0)
	var r := _row(&"tetto_travi")
	assert_false(r["can_work"], "senza attrezzi non si lavora")
	assert_true("\n".join(r["notes"]).contains("martello (non ce l'hai)"), "dice l'attrezzo che manca")
	_give(&"martello")
	_give(&"sega")
	r = _row(&"tetto_travi")
	assert_true(r["can_work"], "con materiali e attrezzi si lavora")
	assert_true("\n".join(r["notes"]).contains("Ore di lavoro: 0 di 6."))
	assert_true("\n".join(r["notes"]).contains("Se ne intende: Ernesto."), "nomina solo chi il giocatore conosce")
	RenovationRules.work(job, state, bag, job.hours, 2.0)
	r = _row(&"tetto_travi")
	assert_eq(r["status"], RenovationRules.Status.NEEDS_HELP)
	assert_false(r["can_work"], "la parte del giocatore è finita")
	RenovationRules.add_help(job, state, &"ernesto", 2.0, 1.0, 3.0)
	r = _row(&"tetto_travi")
	assert_eq(r["status"], RenovationRules.Status.DONE)
	assert_eq(r["story"], job.after_text, "a lavoro fatto racconta com'è adesso")
	assert_true("\n".join(r["notes"]).contains("Ha dato una mano: Ernesto."))


func test_locked_row_names_what_comes_first() -> void:
	var r := _row(&"tetto_piode")
	assert_eq(r["status"], RenovationRules.Status.LOCKED)
	assert_true("\n".join(r["notes"]).contains("Prima: rinforzare i travetti del tetto."), "dice quale lavoro viene prima")


func test_notebook_page_has_one_entry_per_area() -> void:
	var page := RenovationView.notebook(catalog, state)
	assert_eq(page.size(), RenovationRules.AREAS.size())
	assert_eq(String(page[0]["title"]), "Il tetto")
	assert_eq(int(page[0]["done"]), 0)
	assert_eq(int(page[0]["total"]), 2)
	assert_true(String(page[0]["lines"][0]).contains("Servono ancora: asse × 4, chiodi × 2."))
	state.done_at[&"tetto_travi"] = 5.0
	page = RenovationView.notebook(catalog, state)
	assert_eq(int(page[0]["done"]), 1)
	assert_true(String(page[0]["lines"][0]).begins_with("✓"), "il lavoro fatto è spuntato")
	assert_true(RenovationView.summary(catalog, state).begins_with("1 lavori su 10"))


func test_hours_read_well() -> void:
	assert_eq(RenovationView.hours_text(2.0), "2")
	assert_eq(RenovationView.hours_text(1.5), "1,5")
	assert_eq(RenovationView.hours_long(1.0), "un'ora")
	assert_eq(RenovationView.hours_long(2.0), "2 ore")


func test_help_is_offered_only_when_useful() -> void:
	assert_true(RenovationHelp.offered(catalog, state, &"ernesto", 70).is_empty(), "senza materiali non c'è niente da chiedere")
	var job := catalog.find(&"tetto_travi")
	_give(&"asse", 4)
	_give(&"chiodi", 2)
	RenovationRules.deliver(job, state, bag, P, 1.0)
	var offered := RenovationHelp.offered(catalog, state, &"ernesto", 70)
	assert_eq(offered.size(), 1)
	assert_eq(offered[0].id, &"tetto_travi")
	assert_true(RenovationHelp.offered(catalog, state, &"michele", 11).is_empty(), "a un bambino non si chiede")
	state.done_at[&"tetto_travi"] = 5.0
	assert_true(RenovationHelp.offered(catalog, state, &"ernesto", 70).is_empty(), "a lavoro fatto la domanda sparisce")

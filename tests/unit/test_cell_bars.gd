extends TestCase
## La cella vivibile: le sbarre della finestrella si forzano (a mani nude tanti
## strattoni, con un attrezzo pochi), rotte si scavalca e chi era dentro è evaso con un
## conto in più; il muro delle tacche conta; lo stato si salva con i mobili; nel paese
## ci sono finestrella, branda e muro.

const P := AgentState.PLAYER_ID


func test_bare_hands_take_many_tugs_a_tool_few() -> void:
	assert_eq(CellBars.tugs_left(0.0, &""), 14, "a mani nude ci vuole pazienza")
	assert_eq(CellBars.tugs_left(0.0, &"piccone"), 4, "col piccone pochi colpi")
	assert_true(CellBars.tugs_left(0.0, &"mela") == CellBars.tugs_left(0.0, &""), "una mela non aiuta")
	var level := 0.0
	for i in 4:
		level = CellBars.after_tug(level, &"piccone")
	assert_true(CellBars.is_broken(level), "quattro colpi di piccone e cedono")
	assert_almost(level, 1.0, 0.0001, "mai sopra 1")


func test_the_hint_tells_how_it_is_going() -> void:
	assert_eq(CellBars.hint(0.0, ""), "E: forza le sbarre")
	assert_true(CellBars.hint(0.5, "piccone").contains("ballano"), "a metà si vede che ballano")
	assert_eq(CellBars.hint(1.0, ""), "E: scavalca la finestrella")


func test_notches_and_thoughts() -> void:
	assert_eq(CellBars.notches_text(0), "")
	assert_eq(CellBars.notches_text(1), "Sul muro c'è una tacca.")
	assert_eq(CellBars.notches_text(12), "Sul muro ci sono 12 tacche.")
	assert_true(CellBars.thought(1).contains("sbarre"), "la prima tacca fa notare le sbarre")
	for n in range(2, 20):
		assert_true(CellBars.thought(n) != "")


func test_levels_are_saved_with_the_fixtures() -> void:
	var f := FixtureStates.new()
	f.set_level(&"sbarre_cella", 0.5)
	f.set_level(&"tacche_cella", 7.0)
	var back := FixtureStates.new()
	back.load_dict(JSON.parse_string(JSON.stringify(f.to_dict())))
	assert_almost(back.level(&"sbarre_cella"), 0.5)
	assert_almost(back.level(&"tacche_cella"), 7.0)
	f.set_level(&"sbarre_cella", 0.0)
	assert_false(f.levels.has(&"sbarre_cella"), "rimesse a posto: non stanno più nell'elenco")
	var old := FixtureStates.new()
	old.load_dict({"doors": {}, "fires": {}})
	assert_almost(old.level(&"sbarre_cella"), 0.0, 0.0001, "un salvataggio di prima si carica")


func test_breaking_out_costs_more_than_the_door() -> void:
	var cop := NpcMind.from_definition(load("res://data/npcs/cuccurullo.tres"))
	cop.voice = null
	for verb: StringName in [Justice.VERB_ESCAPED, Justice.VERB_BROKE_BARS]:
		var m := Memory.new()
		m.subject = P
		m.verb = verb
		m.object = Justice.CELL_PLACE
		m.emotional_weight = -15.0
		m.game_time = 10.0
		cop.memory.add(m)
	var c := Justice.case_for(cop, P, -INF, {})
	assert_eq(c["sanction"], Justice.Sanction.ARREST, "evaso: si torna dentro")
	assert_true(float(c["hours"]) >= 4.0, "le sbarre divelte pesano")
	assert_eq(Offense.GRADES[Justice.VERB_BROKE_BARS], Offense.Grade.THEFT, "rompere le sbarre è un danno")
	assert_true(MemoryText.VERBS.has(Justice.VERB_TAMPERED), "il paese sa raccontarlo")


func test_the_cell_has_window_bed_and_wall() -> void:
	var text := FileAccess.get_file_as_string("res://world/paese.tscn")
	assert_true(text.contains("res://world/sbarre_cella.gd"), "la finestrella con le sbarre")
	assert_true(text.contains("res://world/tacche_cella.gd"), "il muro delle tacche")
	assert_true(text.contains('display_name = "Branda"'), "la branda per dormire")

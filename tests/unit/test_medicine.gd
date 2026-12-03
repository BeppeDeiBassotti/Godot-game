extends TestCase
## Il medico (scheda 14, N6): chi cura, quando visita, cosa fa la visita, chi soccorre per primo.

const P := AgentState.PLAYER_ID


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func test_the_doctor_is_written_in_the_workplaces() -> void:
	var ettore := _mind(&"ettore")
	assert_true(Medicine.is_doctor(ettore), "Ettore fa il medico")
	assert_true(Medicine.is_doctor_at(ettore, &"ambulatorio"), "all'ambulatorio")
	assert_false(Medicine.is_doctor(_mind(&"rosa")), "la Rosa no")


func test_visits_only_if_he_is_there_and_awake() -> void:
	var minds := {&"ettore": _mind(&"ettore"), &"rosa": _mind(&"rosa")}
	var places := {&"ettore": &"piazzetta", &"rosa": &"ambulatorio"}
	assert_eq(Medicine.doctor_in(minds, places, &"ambulatorio"), &"", "non c'è: nessuna visita")
	places[&"ettore"] = &"ambulatorio"
	assert_eq(Medicine.doctor_in(minds, places, &"ambulatorio"), &"ettore", "c'è: visita lui")


func test_a_visit_clears_poisons_and_saves_the_dying() -> void:
	var c := AgentCondition.new()
	c.add_effect(&"vomito", 1.0, 0.5, 4.0, 10.0, &"amanita")
	assert_eq(Medicine.treat(c, 1.0), Medicine.CURED, "avvelenato: curato")
	assert_true(c.effects.is_empty(), "niente più avvelenamento")
	var d := AgentCondition.new()
	d.take_damage(200.0, 2.0, &"ernesto", 1.0, true)
	assert_true(d.is_dying(), "moribondo")
	assert_eq(Medicine.treat(d, 2.1), Medicine.CURED)
	assert_false(d.is_dying(), "salvato")
	assert_true(d.health >= Medicine.AT_LEAST, "e rimesso in piedi")
	var e := AgentCondition.new()
	e.health = 30.0
	assert_eq(Medicine.treat(e, 1.0), Medicine.PATCHED, "solo malconcio: rimesso")
	assert_eq(Medicine.treat(AgentCondition.new(), 1.0), Medicine.HEALTHY, "sano: niente da fare")


func test_the_doctor_rescues_first_even_people_he_barely_knows() -> void:
	var ettore := _mind(&"ettore")
	var rosa := _mind(&"rosa")
	var w_doc := Mortality.will_to_rescue(ettore, P, &"", 5.0, INF)
	assert_true(w_doc > -INF, "il medico soccorre anche il forestiero")
	assert_true(w_doc > Mortality.will_to_rescue(rosa, P, &"", 5.0, INF), "e prima degli altri")

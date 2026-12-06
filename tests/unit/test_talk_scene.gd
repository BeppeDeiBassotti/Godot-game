extends TestCase
## Le scene scritte a mano (sim/dialogue/scene/, scheda 19): condizioni, svolgimento,
## controllo e registro. La scena di prova è inventata: nessun abitante vero.



## "Il conto": l'abitante A ti chiede conto di una cosa che manca. Si può ammettere,
## negare (prova), o tirare fuori quello che si sa di lui.
func _scene() -> TalkScene:
	var s := TalkScene.new()
	s.id = &"prova_conto"
	s.npc_id = &"abitante_a"
	s.title = "Il conto con A"
	s.starts = TalkScene.ON_GREETING
	s.opens = [SceneGate.make(SceneGate.REMEMBERS, &"stole_from"), SceneGate.make(SceneGate.REGARD, -60.0)] as Array[SceneGate]
	s.start = &"apre"
	var apre := SceneBeat.make(&"apre", "<<Si fermi|Fermati>>, {tuo_nome}. Dobbiamo parlare di una cosa che manca.")
	var ammetto := SceneChoice.make("Sono stato io. Mi dispiace.", &"ammesso")
	var nego := SceneChoice.make("Non so di cosa parli.", &"creduto").tested(SceneChoice.DECEIVE, 0.35, &"scoperto")
	nego.factors = [SceneGate.make(SceneGate.TRUST, 25.0).boost(0.25, "Si fida di te"), SceneGate.make(SceneGate.PRESENT, &"abitante_b").boost(-0.2, "C'è chi ha visto")] as Array[SceneGate]
	nego.effects = [SceneEffect.make(SceneEffect.SUSPICION, 5.0)] as Array[SceneEffect]
	var leva := SceneChoice.make("E di quello che fai tu di notte, ne parliamo?", &"leva")
	leva.gates = [SceneGate.make(SceneGate.SECRET, &"segreto_di_a", 2.0)] as Array[SceneGate]
	leva.locked_hint = "Ti serve sapere qualcosa di lui"
	apre.choices = [ammetto, nego, leva] as Array[SceneChoice]
	var ammesso := SceneBeat.make(&"ammesso", "Almeno hai la faccia di dirlo.")
	ammesso.next = &"ammesso_2"
	var ammesso_2 := SceneBeat.make(&"ammesso_2", "A guarda altrove, poi tende la mano aperta.", SceneBeat.NARRATOR)
	var rendo := SceneChoice.make("Ecco. È tua.", &"fine_pace")
	rendo.gates = [SceneGate.make(SceneGate.ITEM, &"cosa_di_a")] as Array[SceneGate]
	var tengo := SceneChoice.make("Non ce l'ho più.", &"fine_gelo")
	ammesso_2.choices = [rendo, tengo] as Array[SceneChoice]
	var creduto := SceneBeat.make(&"creduto", "Mh. Sarà stato il vento, allora.")
	creduto.ending = &"creduto"
	creduto.effects = [SceneEffect.make(SceneEffect.REMEMBER, &"lied_to", -4.0), SceneEffect.make(SceneEffect.FLAG, &"a_dubita")] as Array[SceneEffect]
	var scoperto := SceneBeat.make(&"scoperto", "Non mi prendere per scemo.")
	scoperto.ending = &"scoperto"
	scoperto.effects = [SceneEffect.make(SceneEffect.TRUST, -15.0), SceneEffect.make(SceneEffect.REMEMBER, &"lied_to", -18.0)] as Array[SceneEffect]
	var leva_b := SceneBeat.make(&"leva", "…Chi te l'ha detto?")
	leva_b.face = &"paura"
	leva_b.ending = &"ricatto"
	leva_b.effects = [SceneEffect.make(SceneEffect.PACT, &"segreto_di_a"), SceneEffect.make(SceneEffect.REMEMBER, &"blackmailed", -40.0)] as Array[SceneEffect]
	(leva_b.effects[0] as SceneEffect).text = "ricatto"
	var pace := SceneBeat.make(&"fine_pace", "Va bene. Pietra sopra.")
	pace.ending = &"pace"
	pace.effects = [SceneEffect.make(SceneEffect.TAKE, &"cosa_di_a"), SceneEffect.make(SceneEffect.REGARD, 12.0)] as Array[SceneEffect]
	var gelo := SceneBeat.make(&"fine_gelo", "Allora non abbiamo altro da dirci.")
	gelo.ending = &"gelo"
	gelo.effects = [SceneEffect.make(SceneEffect.REGARD, -10.0)] as Array[SceneEffect]
	s.beats = [apre, ammesso, ammesso_2, creduto, scoperto, leva_b, pace, gelo] as Array[SceneBeat]
	return s


func _values() -> Dictionary:
	return {SceneGate.REGARD: -10.0, SceneGate.TRUST: 30.0, SceneGate.REMEMBERS: [&"stole_from"], SceneGate.ITEM: [&"cosa_di_a"], SceneGate.SECRET: {&"segreto_di_a": 1}}


func test_gates_numbers_lists_tables() -> void:
	var v := _values()
	assert_true(SceneGate.make(SceneGate.REGARD, -60.0).holds(v), "stima almeno -60")
	assert_false(SceneGate.make(SceneGate.REGARD, 20.0).holds(v))
	assert_true(SceneGate.make(SceneGate.REGARD, -100.0, 0.0).holds(v), "tra -100 e 0")
	assert_true(SceneGate.make(SceneGate.ITEM, &"cosa_di_a").holds(v))
	assert_false(SceneGate.make(SceneGate.ITEM, &"altra_cosa").holds(v))
	assert_true(SceneGate.make(SceneGate.ITEM, &"altra_cosa").no().holds(v), "rovesciata")
	assert_true(SceneGate.make(SceneGate.SECRET, &"segreto_di_a").holds(v), "senza soglia basta saperne qualcosa")
	assert_false(SceneGate.make(SceneGate.SECRET, &"segreto_di_a", 2.0).holds(v), "non lo sa abbastanza")
	assert_false(SceneGate.make(SceneGate.KNOWS, &"x").holds({}), "un valore che manca è un elenco vuoto")


func test_hour_gate_wraps_midnight() -> void:
	var night := SceneGate.make(SceneGate.HOUR, 22.0, 5.0)
	assert_true(night.holds({SceneGate.HOUR: 23.5}))
	assert_true(night.holds({SceneGate.HOUR: 2.0}))
	assert_false(night.holds({SceneGate.HOUR: 12.0}))


func test_scene_passes_the_check() -> void:
	assert_eq(SceneCheck.problems(_scene()), [] as Array[String], "la scena di prova è a posto")
	var m := SceneCheck.measure(_scene())
	assert_eq(m["endings"], 5)
	assert_eq(m["checks"], 1)


func test_check_finds_what_is_wrong() -> void:
	var s := _scene()
	s.beat(&"creduto").effects.clear()
	assert_true(_has(SceneCheck.problems(s), "non lascia niente"), "un finale senza conseguenze")
	s = _scene()
	s.beat(&"ammesso").next = &"non_esiste"
	assert_true(_has(SceneCheck.problems(s), "non esiste"))
	s = _scene()
	s.beat(&"apre").choices[1].to_fail = &""
	assert_true(_has(SceneCheck.problems(s), "se fallisce"), "una prova senza strada per il fallimento")
	s = _scene()
	for c in s.beat(&"ammesso_2").choices:
		c.gates = [SceneGate.make(SceneGate.ITEM, &"cosa_di_a")] as Array[SceneGate]
	assert_true(_has(SceneCheck.problems(s), "sempre disponibile"), "il giocatore può restare senza righe")
	s = _scene()
	s.beats.append(SceneBeat.make(&"orfano", "Nessuno arriva qui."))
	var p := SceneCheck.problems(s)
	assert_true(_has(p, "non ci si arriva mai") and _has(p, "vicolo cieco"))
	s = _scene()
	s.beat(&"apre").text = "<<Si fermi|Fermati, {tuo_nome."
	assert_true(_has(SceneCheck.problems(s), "non tornano"))
	s = _scene()
	s.beat(&"fine_gelo").effects = [SceneEffect.make(&"teletrasporto", &"x")] as Array[SceneEffect]
	assert_true(_has(SceneCheck.problems(s), "sconosciuto"))
	assert_true(_has(SceneCheck.problems(_scene(), [&"rosa"] as Array[StringName]), "non esiste"), "l'abitante deve esistere")


func test_loop_without_exit_is_found() -> void:
	var s := TalkScene.new()
	s.id = &"giro"
	s.npc_id = &"abitante_a"
	s.title = "Giro"
	s.start = &"a"
	var a := SceneBeat.make(&"a", "Uno.")
	a.next = &"b"
	var b := SceneBeat.make(&"b", "Due.")
	b.next = &"a"
	s.beats = [a, b] as Array[SceneBeat]
	assert_true(_has(SceneCheck.problems(s), "nessun finale"))
	# e chi la fa girare non resta appeso
	var run := SceneRun.begin(s)
	assert_true(run.is_over(), "un giro senza scelte si ferma da solo")


func test_run_honest_path() -> void:
	var s := _scene()
	var run := SceneRun.begin(s)
	assert_eq(run.current.id, &"apre")
	assert_eq(run.spoken.size(), 1)
	assert_eq(run.spoken[0]["speaker"], &"abitante_a")
	var rows := run.options(_values())
	assert_eq(rows.size(), 3, "la riga della leva si vede spenta")
	assert_true(rows[2]["locked"])
	assert_eq(rows[2]["hint"], "Ti serve sapere qualcosa di lui")
	assert_almost(rows[1]["chance"], 0.6, 0.001, "0,35 + si fida")
	assert_eq(rows[1]["factors"], PackedStringArray(["Si fida di te"]))
	assert_almost(rows[0]["chance"], -1.0)
	run.choose(rows[0]["choice"])
	assert_eq(run.current.id, &"ammesso_2", "il momento senza righe scorre da solo")
	assert_eq(run.spoken.size(), 2)
	assert_eq(run.spoken[1]["speaker"], SceneBeat.NARRATOR)
	run.choose(run.options(_values())[0]["choice"])
	assert_true(run.is_over())
	assert_eq(run.ending, &"pace")
	assert_eq(run.requests.size(), 2)
	assert_eq(run.requests[0]["kind"], SceneEffect.TAKE)
	assert_eq(run.path, [&"apre", &"ammesso", &"ammesso_2", &"fine_pace"] as Array[StringName])


func test_run_check_fails_and_passes() -> void:
	var v := _values()
	v[SceneGate.PRESENT] = [&"abitante_b"]
	var run := SceneRun.begin(_scene())
	var lie: Dictionary = run.options(v)[1]
	assert_almost(lie["chance"], 0.4, 0.001, "0,35 + 0,25 - 0,2")
	assert_eq(lie["factors"], PackedStringArray(["Si fida di te", "C'è chi ha visto"]))
	run.choose(lie["choice"], false)
	assert_eq(run.ending, &"scoperto")
	assert_eq(run.requests[0]["kind"], SceneEffect.SUSPICION, "averci provato pesa comunque")
	var again := SceneRun.begin(_scene())
	again.choose(again.options(v)[1]["choice"], true)
	assert_eq(again.ending, &"creduto")
	assert_eq(again.flags, [&"a_dubita"] as Array[StringName])


func test_hidden_row_and_unlocked_row() -> void:
	var v := _values()
	v[SceneGate.ITEM] = []
	var run := SceneRun.begin(_scene())
	run.choose(run.options(v)[0]["choice"])
	assert_eq(run.options(v).size(), 1, "senza l'oggetto la riga per renderlo non c'è")
	v[SceneGate.SECRET] = {&"segreto_di_a": 2}
	var other := SceneRun.begin(_scene())
	var lever: Dictionary = other.options(v)[2]
	assert_false(lever["locked"])
	other.choose(lever["choice"])
	assert_eq(other.ending, &"ricatto")
	assert_eq(other.requests[0]["text"], "ricatto")


func test_book_records_picks_and_saves() -> void:
	var s := _scene()
	var book := SceneBook.new()
	var v := _values()
	book.add_to(v)
	assert_eq(book.pick([s] as Array[TalkScene], &"abitante_a", TalkScene.ON_GREETING, v), s)
	assert_eq(book.pick([s] as Array[TalkScene], &"abitante_a", TalkScene.ON_ROW, v), null, "non comincia da una riga")
	v[SceneGate.REMEMBERS] = []
	assert_eq(book.pick([s] as Array[TalkScene], &"abitante_a", TalkScene.ON_GREETING, v), null, "senza il torto non comincia")
	v = _values()
	var run := SceneRun.begin(s)
	run.choose(run.options(v)[1]["choice"], true)
	book.record(run, 3)
	assert_true(book.has_played(&"prova_conto"))
	assert_eq(book.ending_of(&"prova_conto"), &"creduto")
	assert_eq(book.pick([s] as Array[TalkScene], &"abitante_a", TalkScene.ON_GREETING, v), null, "una volta sola")
	# andata e ritorno via JSON vero
	var back := SceneBook.new()
	back.load_dict(JSON.parse_string(JSON.stringify(book.to_dict())))
	assert_eq(back.ending_of(&"prova_conto"), &"creduto")
	assert_eq(back.flags, [&"a_dubita"] as Array[StringName])
	assert_eq(int(back.played[&"prova_conto"]["day"]), 3)
	var seen := {}
	back.add_to(seen)
	assert_true(SceneGate.make(SceneGate.ENDING, &"prova_conto:creduto").holds(seen))
	assert_true(SceneGate.make(SceneGate.FLAG, &"a_dubita").holds(seen))
	back.load_dict({})
	assert_false(back.has_played(&"prova_conto"), "un salvataggio vecchio senza scene si carica vuoto")


func test_priority_picks_the_heavier_scene() -> void:
	var a := _scene()
	var b := _scene()
	b.id = &"prova_conto_grave"
	b.priority = 5
	var book := SceneBook.new()
	assert_eq(book.pick([a, b] as Array[TalkScene], &"abitante_a", TalkScene.ON_GREETING, _values()), b)


func test_scene_survives_saving_as_resource() -> void:
	var path := "user://prova_scena.tres"
	assert_eq(ResourceSaver.save(_scene(), path), OK)
	var back: TalkScene = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as TalkScene
	assert_not_null(back)
	assert_eq(SceneCheck.problems(back), [] as Array[String], "riletta dal file è ancora a posto")
	assert_eq(back.beat(&"apre").choices[1].factors.size(), 2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func _has(problems: Array[String], piece: String) -> bool:
	for p in problems:
		if p.contains(piece):
			return true
	return false

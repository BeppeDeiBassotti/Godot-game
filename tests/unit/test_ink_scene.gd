extends TestCase
## Le scene scritte in Ink (scheda 19): le parole dei tag (SceneWords), lo svolgimento con
## il motore di Ink (InkSceneRun) e il controllo di tutte le strade (InkSceneCheck), sulla
## scena vera di Bill "Sei anni" (data/dialogue/ink/sei_anni.json).

const BILL := "res://data/dialogue/ink/sei_anni.json"


func _bill() -> TalkScene:
	var errors: Array[String] = []
	var s := InkSceneRun.load_scene(BILL, errors)
	assert_eq(errors.size(), 0, "intestazione: %s" % "; ".join(errors))
	return s


func _first(run: InkSceneRun, values: Dictionary, starts_with: String) -> Dictionary:
	for o in run.options(values):
		if (o["choice"] as SceneChoice).text.begins_with(starts_with):
			return o
	return {}


# --- le parole -----------------------------------------------------------------------

func test_condizioni_a_parole() -> void:
	var g := SceneWords.gate("stima >= 30")
	assert_eq(g.kind, SceneGate.REGARD)
	assert_true(g.holds({SceneGate.REGARD: 30.0}))
	assert_false(g.holds({SceneGate.REGARD: 29.0}))
	var ora := SceneWords.gate("ora 18-22")
	assert_true(ora.holds({SceneGate.HOUR: 20.0}))
	assert_false(ora.holds({SceneGate.HOUR: 23.0}))
	var non := SceneWords.gate("non presente ines")
	assert_true(non.holds({SceneGate.PRESENT: [&"toni"]}))
	assert_false(non.holds({SceneGate.PRESENT: [&"ines"]}))
	var seg := SceneWords.gate("segreto lattina >= 2")
	assert_true(seg.holds({SceneGate.SECRET: {&"lattina": 2}}))
	assert_false(seg.holds({SceneGate.SECRET: {&"lattina": 1}}))
	var o := SceneWords.gate("indizio a o stima >= 30")
	assert_true(o.holds({SceneGate.CLUE: [&"a"]}))
	assert_true(o.holds({SceneGate.REGARD: 40.0}))
	assert_false(o.holds({SceneGate.REGARD: 10.0}))
	assert_true(SceneWords.gate("sempre").holds({}))


func test_condizioni_scritte_male_dicono_perche() -> void:
	var errors: Array[String] = []
	assert_eq(SceneWords.gate("stima tanta", errors), null)
	assert_eq(SceneWords.gate("simpatia >= 3", errors), null)
	assert_eq(errors.size(), 2)


func test_conseguenze_a_parole() -> void:
	var e := SceneWords.effect("stima +30")
	assert_eq(e.kind, SceneEffect.REGARD)
	assert_almost(e.amount, 30.0)
	assert_eq(SceneWords.effect("paga -13").amount, -13.0)
	var r := SceneWords.effect("ricorda helped 6")
	assert_eq([r.kind, r.key, r.amount], [SceneEffect.REMEMBER, &"helped", 6.0])
	var p := SceneWords.effect("patto lattina silenzio")
	assert_eq([p.kind, p.key, p.text], [SceneEffect.PACT, &"lattina", "silenzio"])
	assert_eq(SceneWords.effect("indizio confessato@lattina").key, &"confessato@lattina")
	assert_eq(SceneWords.effect("finale sofia"), null, "un finale non è una conseguenza")


func test_variabili_di_ink_dalla_simulazione() -> void:
	var v := {SceneGate.REGARD: 31.6, SceneGate.CLUE: [&"disegni_di_bill"], SceneGate.SECRET: {&"figlio_del_sindaco": 2}, SceneGate.ENDING: [&"sei_anni:sofia"]}
	assert_eq(SceneWords.ink_value("stima", v), 32)
	assert_eq(SceneWords.ink_value("indizio_disegni_di_bill", v), true)
	assert_eq(SceneWords.ink_value("indizio_lattina_alla_fermata", v), false)
	assert_eq(SceneWords.ink_value("segreto_figlio_del_sindaco", v), 2)
	assert_eq(SceneWords.ink_value("finale_sei_anni", v), "sofia")
	assert_eq(SceneWords.ink_value("qualcosa_che_non_so", v), null)


# --- la scena di Bill ------------------------------------------------------------------

func test_intestazione_della_scena_di_bill() -> void:
	var s := _bill()
	assert_eq([s.id, s.npc_id, s.title, s.starts, s.secret_id], [&"sei_anni", &"bill", "Sei anni", TalkScene.ON_GREETING, &"lattina"])
	assert_true(s.is_ink())
	var base := {SceneGate.PLACE: &"fermata", SceneGate.HOUR: 12.0}
	assert_false(s.is_open(base), "senza indizi e con poca stima non comincia")
	assert_true(s.is_open(base.merged({SceneGate.REGARD: 35.0})))
	assert_true(s.is_open(base.merged({SceneGate.CLUE: [&"disegni_di_bill"]})))
	assert_true(s.is_open({SceneGate.PLACE: &"riparo_bill", SceneGate.HOUR: 12.0, SceneGate.REGARD: 35.0}), "anche sotto la sua tettoia")
	assert_false(s.is_open({SceneGate.PLACE: &"osteria", SceneGate.HOUR: 12.0, SceneGate.REGARD: 80.0}), "solo alla fermata o al riparo")


func test_battute_narratore_e_righe_spente() -> void:
	var run := InkSceneRun.begin_ink(_bill(), {})
	assert_eq(run.problems.size(), 0, "; ".join(run.problems))
	assert_eq(run.spoken.size(), 2)
	assert_eq(run.spoken[0]["speaker"], SceneBeat.NARRATOR)
	assert_eq(run.spoken[1]["speaker"], &"bill")
	assert_true(String(run.spoken[1]["text"]).begins_with("Capo!"), "le virgolette non restano")
	var figlia := _first(run, {}, "È per tua figlia")
	assert_true(figlia["locked"], "senza disegni né lattina la riga è spenta")
	assert_eq(figlia["hint"], "Ti serve aver visto i disegni o la lattina")
	assert_false(_first(run, {SceneGate.CLUE: [&"lattina_alla_fermata"]}, "È per tua figlia")["locked"])


func test_la_bambola_che_parla() -> void:
	var values := {SceneGate.MONEY: 20}
	var run := InkSceneRun.begin_ink(_bill(), values)
	run.choose(_first(run, values, "(Dagli un euro.)")["choice"])
	assert_false(run.is_over())
	assert_true(String(run.spoken[0]["text"]).begins_with("Per una cosa"))
	var eccoli := _first(run, values, "Te ne mancano tredici")
	assert_false(eccoli["locked"])
	assert_true(_first(run, {SceneGate.MONEY: 5}, "Te ne mancano tredici")["locked"], "senza 13 euro è spenta")
	run.choose(eccoli["choice"])
	assert_true(run.is_over())
	assert_eq(run.ending, &"la_bambola_che_parla")
	assert_true(run.flags.has(&"bill_ti_chiama_per_nome"))
	var kinds: Array = run.requests.map(func(q: Dictionary) -> String: return "%s %s %s" % [q["kind"], q["key"], q["amount"]])
	assert_true(kinds.has("pay  -1.0"), "l'euro dato: %s" % str(kinds))
	assert_true(kinds.has("pay  -13.0"))
	assert_true(kinds.has("regard  30.0"))
	assert_true(kinds.has("clue confessato@lattina 0.0"))
	assert_true(kinds.has("remember helped 6.0"))


func test_sofia_e_il_nonno() -> void:
	var values := {SceneGate.CLUE: [&"disegni_di_bill"]}
	var run := InkSceneRun.begin_ink(_bill(), values)
	run.choose(_first(run, values, "È per tua figlia")["choice"])
	assert_true(_first(run, values, "E tuo padre")["locked"], "senza sapere del sindaco il nonno è spento")
	var knows := values.merged({SceneGate.SECRET: {&"figlio_del_sindaco": 2}})
	run.choose(_first(run, knows, "E tuo padre")["choice"])
	run.choose(_first(run, knows, "Glielo dico io")["choice"])
	assert_eq(run.ending, &"nonno")
	assert_true(run.flags.has(&"sai_della_nipote_di_aldo"))
	assert_true(run.path.size() >= 3, "la strada fatta resta per il registro: %s" % str(run.path))


func test_il_registro_ricorda_la_scena_di_ink() -> void:
	var run := InkSceneRun.begin_ink(_bill(), {})
	run.choose(_first(run, {}, "Per cosa, allora?")["choice"])
	run.choose(_first(run, {}, "Buona fortuna")["choice"])
	assert_eq(run.ending, &"trentotto_e_venti")
	var book := SceneBook.new()
	book.record(run, 3)
	assert_eq(book.ending_of(&"sei_anni"), &"trentotto_e_venti")
	assert_false(book.can_open(_bill(), {SceneGate.PLACE: &"fermata", SceneGate.HOUR: 12.0, SceneGate.REGARD: 90.0}), "una volta sola")


func test_tutte_le_strade_della_scena_di_bill() -> void:
	var report := InkSceneCheck.explore(_bill(), [&"bill", &"aldo", &"don_livio"] as Array[StringName])
	assert_eq(report["problems"].size(), 0, "; ".join(report["problems"]))
	assert_eq(report["endings"].size(), 4, str(report["endings"]))
	assert_true(report["choice_points"] >= 2)
	assert_eq(InkSceneCheck.problems(_bill()).size(), 0)


# --- prove, aggancio della voce libera, errori ---------------------------------------------

const PROVA := "res://tests/unit/dati/scena_prova.json"


func test_prova_fattori_e_riuscita() -> void:
	var s := InkSceneRun.load_scene(PROVA)
	var run := InkSceneRun.begin_ink(s, {})
	assert_eq(run.free_topic, &"bambola", "il tag #libero accende l'aggancio per la voce libera")
	var o := _first(run, {SceneGate.TRUST: 50.0}, "Fidati")
	var c: SceneChoice = o["choice"]
	assert_eq(c.check, SceneChoice.CONVINCE)
	assert_almost(float(o["chance"]), 0.45 + 0.2 - 0.1)
	assert_eq(Array(o["factors"]), ["Si fida di te", "È orgoglioso"])
	run.choose(c, false)
	assert_eq(run.ending, &"no", "prova fallita: la variabile «riuscita» porta all'altro ramo")
	var again := InkSceneRun.begin_ink(s, {})
	again.choose(_first(again, {}, "Fidati")["choice"], true)
	assert_eq(again.ending, &"si")
	assert_eq(again.free_topic, &"")


func test_controllo_trova_gli_errori() -> void:
	var s := InkSceneRun.load_scene("res://tests/unit/dati/scena_rotta.json")
	var problems := InkSceneCheck.problems(s)
	var all := "; ".join(problems)
	assert_true(all.contains("senza «#finale»"), all)
	assert_true(all.contains("non conosco «simpatia»"), all)
	assert_true(all.contains("non lascia niente"), all)

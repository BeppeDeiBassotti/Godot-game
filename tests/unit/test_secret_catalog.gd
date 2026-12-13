extends TestCase
## La prova del piano (scheda 18): ogni segreto del catalogo è scritto bene e si può
## scoprire. Le bozze (Secret.draft) passano solo i controlli di forma: quando il
## thread dei dati le riscrive e toglie `draft`, valgono tutti.

var cat: SecretCatalog
var npcs: Array[StringName] = []


func _init() -> void:
	cat = SecretCatalog.load_dir(SecretCatalog.DIR)
	npcs.clear()
	for f in DirAccess.get_files_at("res://data/npcs"):
		if f.ends_with(".tres"):
			npcs.append(StringName(f.trim_suffix(".tres")))


func test_catalog_is_loaded_and_minds_get_their_secrets() -> void:
	assert_true(cat.all().size() >= 15, "i segreti ci sono tutti: %d" % cat.all().size())
	var ernesto := NpcMind.from_definition(load("res://data/npcs/ernesto.tres"))
	assert_not_null(ernesto.secret(&"miniera"))
	assert_eq(SecretCatalog.shared().find(&"miniera"), ernesto.secret(&"miniera"), "modelli condivisi")


func test_every_secret_is_well_formed() -> void:
	var clue_ids := {}
	for s in cat.all():
		var who := "segreto %s" % s.id
		assert_true(npcs.has(s.owner_id), "%s: padrone sconosciuto %s" % [who, s.owner_id])
		assert_true(s.title != "" and s.vague_title != "", "%s: titolo e titolo vago" % who)
		for other: StringName in s.involved + s.known_by:
			assert_true(npcs.has(other) and other != s.owner_id, "%s: %s non è un abitante" % [who, other])
		assert_eq(SecretRules.needs_cycles(s).size(), 0, "%s: giro in needs" % who)
		for c in s.clues:
			assert_false(clue_ids.has(c.id), "%s: indizio %s doppio" % [who, c.id])
			clue_ids[c.id] = true
			assert_eq(c.secret_id, s.id, "%s: indizio %s di un altro segreto" % [who, c.id])
			assert_true(c.strength > 0.0, "%s: indizio %s senza forza" % [who, c.id])
			for n in c.needs:
				assert_not_null(s.clue(n), "%s: %s aspetta un indizio che non c'è (%s)" % [who, c.id, n])
			match c.kind:
				Clue.Kind.ITEM:
					assert_true(ResourceLoader.exists("res://data/items/%s.tres" % c.ref), "%s: l'oggetto %s non esiste" % [who, c.ref])
				Clue.Kind.TESTIMONY:
					assert_true(npcs.has(c.ref), "%s: testimone sconosciuto %s" % [who, c.ref])


func test_finished_secrets_can_be_discovered() -> void:
	for s in cat.all():
		if s.draft:
			continue
		var who := "segreto %s" % s.id
		assert_true(s.has_fact(), "%s: manca il fatto" % who)
		assert_true(Offense.GRADES.has(s.fact_verb), "%s: il verbo %s non ha un grado in Offense.GRADES" % [who, s.fact_verb])
		assert_true(MemoryText.VERBS.has(s.fact_verb), "%s: il verbo %s non ha una frase in MemoryText" % [who, s.fact_verb])
		assert_true(s.told_as != "" and not s.vague_as.is_empty(), "%s: come si racconta, e una versione annacquata" % who)
		assert_true(s.cover != "", "%s: manca la copertura" % who)
		assert_true(s.clues.size() >= 3, "%s: almeno tre indizi" % who)
		var kinds := {}
		var has_proof := false
		var without_talk := 0.0
		for c in s.clues:
			kinds[c.kind] = true
			has_proof = has_proof or c.proof
			assert_true(c.note != "", "%s: l'indizio %s non ha la riga del taccuino" % [who, c.id])
			if c.kind != Clue.Kind.TOLD:
				without_talk += c.strength
		assert_true(kinds.size() >= 2, "%s: indizi di almeno due tipi" % who)
		assert_true(has_proof, "%s: almeno una prova" % who)
		assert_true(without_talk > 0.0, "%s: almeno un indizio non a parole" % who)
		assert_true(SecretRules.max_strength(s) >= SecretRules.KNOWS_AT, "%s: nessuna strada porta a saperlo" % who)


# --- I 45 segreti approvati (docs/storia/segreti.md) --------------------------------

func test_every_villager_has_three_secrets_and_the_mine_is_shared() -> void:
	for id in npcs:
		var mind := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
		var finished := 0
		for s in mind.secrets + mind.confided:
			if not s.draft and s.holders().has(id) and (s.owner_id == id or s.involved.has(id)):
				finished += 1
		assert_true(finished >= 3, "%s ha i suoi tre segreti: %d" % [id, finished])
	var mine := cat.find(&"miniera")
	assert_eq(mine.owner_id, &"ernesto")
	assert_true(mine.involved.has(&"don_livio") and mine.involved.has(&"aldo"), "nel giro sono in tre")
	assert_eq(Offense.GRADES[mine.fact_verb], Offense.Grade.THEFT)


func test_aftermath_uses_the_closed_list() -> void:
	var allowed: Array[StringName] = [&"sollievo", &"vergogna", &"smette", &"rompe_coppia", &"gelosia", &"perde_posto",
		&"rimedia", &"nega_per_sempre", &"scena", &"giustizia"]
	for s in cat.all():
		for a in s.aftermath:
			assert_true(allowed.has(a), "segreto %s: voce di aftermath sconosciuta %s" % [s.id, a])
		if not s.draft:
			assert_true(s.told_as.contains("{s}"), "segreto %s: told_as nomina il padrone con {s}" % s.id)


func test_a_secret_is_told_with_its_own_words_and_kept_by_who_holds_it() -> void:
	var pina := NpcMind.from_definition(load("res://data/npcs/pina.tres"))
	var fact: Memory = null
	for m: Memory in pina.memory.about(&"gigi"):
		if m.verb == &"fathered":
			fact = m
	assert_not_null(fact, "la Pina sa di Gigi e Nino")
	assert_eq(MemoryText.describe(fact, {&"gigi": "Gigi"}), "Gigi è il padre di Nino")
	assert_true(SecretRules.keeps(pina, fact))
	assert_eq(Offense.spread_urge(pina, fact), 0.0, "non lo va a dire in giro")
	assert_eq(Offense.label(pina, &"gigi"), "", "e non lo giudica come una novità")
	assert_true(RumorDistortion.is_secret(fact))
	assert_false(RumorDistortion.can_move(fact), "un segreto non cambia posto")
	# chi lo viene a sapere da fuori invece lo giudica
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	var heard := fact.retold(&"pina", 0.0, seeded_rng())
	heard.reliability = 0.9
	rosa.memory.add(heard)
	assert_eq(Offense.label(rosa, &"gigi"), "uno con un figlio nascosto")


func test_the_law_follows_the_verb() -> void:
	assert_eq(Justice.fine_for(&"fathered"), 0, "non è cosa da appuntato")
	assert_eq(Justice.fine_for(&"hides_kin"), 0)
	assert_eq(Justice.fine_for(&"odd_habit"), 0)
	assert_eq(Justice.fine_for(&"served_time"), 0, "ha già pagato")
	assert_true(Justice.fine_for(&"fakes_profession") > Justice.fine_for(&"distills"), "multa grossa per il finto dottore")
	assert_eq(Justice.fine_for(&"stole_from"), Justice.FINES[Offense.Grade.THEFT], "i fatti di prima non cambiano")
	for verb: StringName in [&"cooks_drugs", &"impersonates", &"deals", &"ran_over"]:
		assert_true(Justice.ARREST_HOURS.has(verb), "%s: cella" % verb)
	var cuccurullo := NpcMind.from_definition(load("res://data/npcs/cuccurullo.tres"))
	var told := cat.find(&"viale_monza").fact_memory(10.0).retold(&"rosa", 0.0, seeded_rng())
	told.reliability = 0.9
	cuccurullo.memory.add(told)
	var open_case := Justice.case_for(cuccurullo, &"giulia", 0.0, {})
	assert_eq(open_case["sanction"], Justice.Sanction.ARREST, "se l'appuntato ci crede, arresta")
	assert_eq(int(open_case["bail"]), 0)


## Ogni indizio da guardare da vicino ha il suo posto nel paese (tools/modelli/indizi_paese.py
## → world/paese.tscn), e nel paese non ci sono posti per indizi che non esistono.
func test_every_place_clue_has_its_spot_in_the_village() -> void:
	var scene := FileAccess.get_file_as_string("res://world/paese.tscn")
	var spots: Dictionary = {}
	var rx := RegEx.create_from_string("thing = &\"([a-z_0-9]+)\"")
	for m in rx.search_all(scene):
		spots[StringName(m.get_string(1))] = true
	var wanted: Dictionary = {}
	for s in SecretCatalog.shared().all():
		for c in s.clues:
			if c.kind == Clue.Kind.PLACE:
				wanted[c.ref] = true
				assert_true(spots.has(c.ref), "l'indizio %s non ha un posto nel paese" % c.ref)
	for thing: StringName in spots:
		assert_true(wanted.has(thing), "nel paese c'è un posto per %s, che non è un indizio" % thing)
	assert_true(wanted.size() >= 70, "gli indizi da guardare: %d" % wanted.size())
	# ognuno è un oggetto vero, con una forma che ClueShapes sa fare e un nome
	var shapes := RegEx.create_from_string("shape = &\"([a-z_0-9]+)\"\ntitle = \"([^\"]+)\"")
	var found := shapes.search_all(scene)
	assert_eq(found.size(), spots.size(), "ogni indizio ha forma e nome")
	for m in found:
		assert_true(ClueShapes.SHAPES.has(StringName(m.get_string(1))), "forma sconosciuta: %s" % m.get_string(1))


## I modelli degli indizi sono fatti di pezzi chiusi (niente piani a spessore zero, regola
## dell'utente) e ognuno ha una grandezza da poterlo mirare.
func test_clue_shapes_are_closed_solids() -> void:
	for shape in ClueShapes.SHAPES:
		var model := ClueShapes.build(shape)
		assert_true(model.get_child_count() > 0, "%s: vuoto" % shape)
		for child in model.get_children():
			var mesh := (child as MeshInstance3D).mesh
			assert_true(mesh is BoxMesh or mesh is CylinderMesh or mesh is SphereMesh or mesh is TorusMesh, "%s: pezzo non chiuso" % shape)
			if mesh is BoxMesh:
				assert_true((mesh as BoxMesh).size[(mesh as BoxMesh).size.min_axis_index()] >= 0.002, "%s: scatola troppo sottile" % shape)
		var box := ClueShapes.bounds(model)
		assert_true(box.size.length() > 0.05 and box.size.length() < 3.0, "%s: grandezza %s" % [shape, box.size])
		model.free()


func test_ernesto_sells_to_bill_behind_the_mayor() -> void:
	var s := cat.find(&"roba_a_bill")
	assert_not_null(s, "il segreto di Ernesto e Bill c'è")
	assert_eq(s.owner_id, &"ernesto")
	assert_true(s.involved.has(&"bill"), "Bill compra")
	assert_false(s.involved.has(&"aldo"), "il sindaco non lo sa")
	assert_eq(s.fact_verb, &"deals")
	var mine := cat.find(&"miniera")
	assert_not_null(mine.clue(&"cuccurullo@miniera"), "l'appuntato cerca chi la fa")
	assert_not_null(mine.clue(&"ottavio@miniera"), "Ottavio porta gli scatoloni")
	assert_not_null(mine.clue(&"foto_dei_larici"), "la foto di Giulia")

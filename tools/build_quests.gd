extends SceneTree
## Genera le missioni in data/missioni/<id>.tres (QuestDefinition, docs/sistemi/missioni.md).
## Una missione nuova = una funzione qui e una riga in _init(); le battute nella voce di
## chi la dà vanno nel suo frasario (tools/voci/<abitante>.gd, situazioni
## "missione_<id>_<momento>"), qui solo quelle di ripiego.
## Uso:  godot --headless --path . --script res://tools/build_quests.gd

const DIR := "res://data/missioni/"
const K := QuestObjective.Kind


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var all: Array[QuestDefinition] = [porcini_toni()]
	var ok := true
	for d in all:
		ok = ResourceSaver.save(d, DIR + String(d.id) + ".tres") == OK and ok
	print("missioni: %s (%d)" % ["ok" if ok else "ERRORE", all.size()])
	quit()


## Tóni, il margaro: tre porcini veri (di qualunque tipo) per una toma intera. Il
## giocatore non conosce i funghi: prima la guida della biblioteca del municipio
## (MushroomLore), e il patentino dal sindaco se non vuole la multa (Ordinances).
static func porcini_toni() -> QuestDefinition:
	var d := QuestDefinition.new()
	d.id = &"porcini_toni"
	d.title = "I porcini di Tóni"
	d.giver = &"toni"
	d.summary = "Tóni vuole tre porcini, di qualunque tipo, purché porcini veri. Tu i funghi non li conosci: nella biblioteca del municipio c'è una guida. E senza patentino, se l'appuntato ti vede raccogliere, è multa."
	d.min_affection = 5.0
	d.ask_label = "Ti serve una mano?"
	d.turn_in_label = "Per i porcini…"
	d.reward_items = {&"toma_margaro": 1}
	d.reward_text = "Una toma intera del margaro"
	d.reward_affection = 8.0
	d.memory_weight = 6.0
	d.objectives = [
		objective(&"guida", K.KNOW_FACT, "Prendi la guida ai funghi nella biblioteca del municipio",
			"È sullo scaffale dei libri, al piano terra del municipio, contro il muro di destra.", {"fact_id": MushroomLore.GUIDE_FACT}),
		objective(&"patentino", K.HAVE_PERMIT, "Fai il patentino per i funghi dal sindaco (30 €)",
			"Senza, se l'appuntato ti vede raccogliere funghi, sono 40 € di multa.", {"optional": true}),
		objective(&"porcini", K.HAVE_ITEMS, "Raccogli tre porcini, di qualunque tipo",
			"Nel bosco, sotto gli alberi giusti. Attento ai falsi porcini: la guida li distingue.",
			{"item_ids": [&"porcino", &"porcino_estivo", &"porcino_nero", &"porcino_rosso"], "count": 3, "decoy_tag": &"fungo"}),
		objective(&"consegna", K.DELIVER, "Porta i porcini a Tóni", "Di giorno sta alla baita o all'alpeggio, con la capra.", {}),
	]
	d.lines = {
		"offerta": "Mh. Una mano, sì. Mi servono tre porcini. Porcini veri, di quelli buoni: che tipo non importa. Tu i funghi li conosci? No. Si vede. In municipio c'è la biblioteca, c'è un libro coi disegni: prendilo. E fai il patentino dal sindaco, che l'appuntato le multe le fa volentieri. Eh, Bianchina?",
		"accettata": "Bene. Tre porcini. Chi va per funghi senza libro torna col mal di pancia, ricordatelo. Se me li porti, c'è una toma per te. Intera.",
		"rifiutata": "Mh. Come vuoi. I porcini non scappano.",
		"promemoria": "Allora, i porcini? Me ne mancano ancora {mancano}. Prima il libro, poi il bosco, neh.",
		"sbagliati": "Questo? {oggetto}? Ma non è un porcino, è roba da buttare. Bianchina, guarda cosa mi porta. Leggilo, quel libro.",
		"finita": "Mh. Tre porcini. Belli sodi. Bianchina, hai visto? Il forestiero impara. Tieni: la toma. Quaranta giorni di cantina, non mangiarla tutta in una volta.",
		"niente_posto": "Ti darei la toma, ma sei carico come un mulo. Fai posto e torna.",
	}
	return d


static func objective(id: StringName, kind: QuestObjective.Kind, text: String, hint: String, extra: Dictionary) -> QuestObjective:
	var o := QuestObjective.new()
	o.id = id
	o.kind = kind
	o.text = text
	o.hint = hint
	o.optional = bool(extra.get("optional", false))
	o.fact_id = StringName(extra.get("fact_id", &""))
	for item_id: Variant in extra.get("item_ids", []):
		o.item_ids.append(StringName(item_id))
	o.count = int(extra.get("count", 1))
	o.decoy_tag = StringName(extra.get("decoy_tag", &""))
	return o

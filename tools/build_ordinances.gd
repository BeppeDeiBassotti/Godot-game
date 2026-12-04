extends SceneTree
## Genera le ordinanze del sindaco (scheda 17) in data/ordinanze/<id>.tres. Il testo è
## quello del manifesto alla bacheca del municipio, nel burocratese del Cav. Ferraris.
## Uso:  godot --headless --path . --script res://tools/build_ordinances.gd

const DIR := "res://data/ordinanze/"


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var all: Array[OrdinanceDefinition] = [
		ordinance(Ordinances.PERMIT, "Raccolta dei funghi epigei: obbligo di patentino comunale",
			"IL SINDACO\nvisto il regolamento comunale, considerata la tutela del sottobosco,\nORDINA\nprimo: la raccolta dei funghi epigei sul territorio comunale è consentita ai soli titolari di patentino;\nsecondo: il patentino si rilascia presso la casa comunale, previo versamento di euro 30, ed è valido un anno;\nterzo: ai trasgressori la sanzione di euro 40.\nIl Sindaco, Cav. Aldo Ferraris",
			Ordinances.VERB_FORAGED, 40, Ordinances.AREA_ANYWHERE),
		ordinance(Ordinances.NO_PEEING, "Divieto di minzione sulla pubblica via",
			"IL SINDACO\nconsiderato il decoro dell'abitato e segnalazioni pervenute,\nORDINA\nprimo: è vietato orinare sulla pubblica via, sui muri, nelle fontane e negli orti altrui;\nsecondo: i servizi igienici sono a disposizione presso l'osteria e le private abitazioni, previo permesso;\nterzo: ai trasgressori la sanzione di euro 20.\nIl Sindaco, Cav. Aldo Ferraris",
			Ordinances.VERB_PEED, 20, Ordinances.AREA_VILLAGE),
		ordinance(Ordinances.NO_ARMS, "Divieto di circolare armati nel centro abitato",
			"IL SINDACO\nper la tranquillità pubblica,\nORDINA\nprimo: è vietato circolare nel centro abitato con armi bianche in mano o con armi da fuoco in vista;\nsecondo: sono esclusi gli attrezzi da lavoro e l'Arma dei Carabinieri;\nterzo: ai trasgressori la sanzione di euro 50.\nIl Sindaco, Cav. Aldo Ferraris",
			Ordinances.VERB_ARMED, 50, Ordinances.AREA_VILLAGE),
	]
	var ok := true
	for d in all:
		var err := ResourceSaver.save(d, DIR + String(d.id) + ".tres")
		ok = ok and err == OK
	print("ordinanze: %s (%d)" % ["ok" if ok else "ERRORE", all.size()])
	quit()


static func ordinance(id: StringName, title: String, text: String, verb: StringName, fine: int, area: StringName) -> OrdinanceDefinition:
	var d := OrdinanceDefinition.new()
	d.id = id
	d.title = title
	d.text = text
	d.verb = verb
	d.fine = fine
	d.area = area
	return d

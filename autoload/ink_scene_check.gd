class_name InkSceneCheck
extends RefCounted
## Il controllo di una scena scritta in Ink (come SceneCheck per quelle scritte a mano):
## percorre TUTTE le strade della scena (ogni riga, anche quelle spente, e per le prove
## sia la riuscita sia il fallimento) e dice cosa non va: una strada che finisce senza
## "#finale", un finale che non lascia niente nel paese, un tag scritto male, chi parla
## che non esiste, battute troppo lunghe, un momento dove tutte le righe sono spente.

## Oltre queste strade si smette di contare (una scena così è comunque da spezzare).
const MAX_PATHS := 400
const MAX_DEPTH := 40


## I problemi di `scene` (vuoto = va bene). `known_npcs` = gli abitanti che possono parlare.
static func problems(scene: TalkScene, known_npcs: Array[StringName] = []) -> Array[String]:
	return problems_of(explore(scene, known_npcs))


## I problemi di una scena già percorsa con explore().
static func problems_of(report: Dictionary) -> Array[String]:
	var out: Array[String] = []
	out.append_array(report["problems"])
	if report["endings"].size() < SceneCheck.MIN_ENDINGS:
		out.append("servono almeno %d finali diversi (ce ne sono %d)" % [SceneCheck.MIN_ENDINGS, report["endings"].size()])
	if report["choice_points"] < SceneCheck.MIN_CHOICES:
		out.append("servono almeno %d momenti in cui si sceglie (ce ne sono %d)" % [SceneCheck.MIN_CHOICES, report["choice_points"]])
	return out


## Come SceneCheck.measure(): finali e prove.
static func measure(scene: TalkScene) -> Dictionary:
	var report := explore(scene)
	return {"endings": report["endings"].size(), "checks": report["checks"], "paths": report["paths"]}


## Percorre la scena. Restituisce {problems, endings, choice_points, checks, paths,
## requests: finale -> le conseguenze della prima strada che ci arriva}.
static func explore(scene: TalkScene, known_npcs: Array[StringName] = []) -> Dictionary:
	var report := {"problems": [] as Array[String], "endings": [] as Array[StringName], "choice_points": 0, "checks": 0, "paths": 0, "requests": {}}
	if scene == null or not scene.is_ink():
		report["problems"].append("non è una scena in Ink")
		return report
	var seen_points := {}
	var seen_checks := {}
	var seen_problems := {}
	var queue: Array = [[]]  # strade da provare: elenchi di [indice riga, riuscita]
	var story := InkSceneRun.make_story(InkSceneRun.read_json(scene.ink_path))
	while not queue.is_empty() and report["paths"] < MAX_PATHS:
		var steps: Array = queue.pop_back()
		var run := InkSceneRun.begin_ink(scene, {}, false, "", story)
		var where := "inizio"
		_look(run, scene, known_npcs, where, report, seen_problems)
		for step: Array in steps:
			var choice: SceneChoice = run._choices[step[0]]
			where = "dopo «%s»%s" % [choice.text, "" if not choice.is_check() else (" (riuscita)" if step[1] else " (fallita)")]
			run.choose(choice, step[1])
			_look(run, scene, known_npcs, where, report, seen_problems)
		if run.is_over():
			report["paths"] += 1
			if run.ending == &"":
				_add(report, seen_problems, "%s: la scena finisce senza «#finale»" % where)
			else:
				if not report["endings"].has(run.ending):
					report["endings"].append(run.ending)
					report["requests"][run.ending] = run.requests.duplicate()
				if not _has_lasting(run.requests):
					_add(report, seen_problems, "finale «%s»: non lascia niente nel paese (serve una conseguenza che resta, come #stima o #indizio)" % run.ending)
			continue
		if run.ending != &"":
			_add(report, seen_problems, "%s: dopo «#finale %s» ci sono ancora righe" % [where, run.ending])
		if steps.size() >= MAX_DEPTH:
			_add(report, seen_problems, "%s: troppi passi di fila (un giro senza uscita?)" % where)
			continue
		var point := String(run.path[-1]) if not run.path.is_empty() else str(steps.size())
		seen_points[point] = true
		var all_locked := true
		for i in run._choices.size():
			var c: SceneChoice = run._choices[i]
			if c.gates.is_empty():
				all_locked = false
			if c.text == "":
				_add(report, seen_problems, "%s: una riga senza testo" % where)
			if c.is_check():
				seen_checks["%s/%d" % [point, i]] = true
				queue.append(steps + [[i, false]])
			queue.append(steps + [[i, true]])
		if all_locked:
			_add(report, seen_problems, "%s: tutte le righe hanno «#serve»: il giocatore può restare senza niente da dire" % where)
	report["choice_points"] = seen_points.size()
	report["checks"] = seen_checks.size()
	if not queue.is_empty():
		_add(report, seen_problems, "più di %d strade: la scena è troppo intricata da controllare" % MAX_PATHS)
	return report


static func _look(run: InkSceneRun, scene: TalkScene, known_npcs: Array[StringName], where: String, report: Dictionary, seen: Dictionary) -> void:
	for p in run.problems:
		_add(report, seen, p)
	run.problems.clear()
	for s: Dictionary in run.spoken:
		var who := StringName(s["speaker"])
		if who != SceneBeat.NARRATOR and who != scene.npc_id and not known_npcs.is_empty() and not known_npcs.has(who):
			_add(report, seen, "%s: parla «%s», che non è un abitante" % [where, who])
		var out: Array[String] = []
		SceneCheck._check_text(String(s["text"]), "«%s…»" % String(s["text"]).left(30), out)
		for p in out:
			_add(report, seen, p)


static func _has_lasting(requests: Array[Dictionary]) -> bool:
	for q in requests:
		if SceneEffect.LASTING.has(StringName(q.get("kind", &""))):
			return true
	return false


static func _add(report: Dictionary, seen: Dictionary, problem: String) -> void:
	if not seen.has(problem):
		seen[problem] = true
		report["problems"].append(problem)

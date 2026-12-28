extends SceneTree
## Copertura delle voci (scheda 19): legge le voci vere (data/dialogue/voci/*.tres) e
## dice, abitante per abitante, dove non ha parole sue, dove ne ha una sola e la
## ripeterà, e quali frasi sono doppie. Non fa partire il paese: dura pochi secondi.
##
## Da dove viene l'elenco di quello che un abitante deve saper dire:
## - le battute di ripiego del codice: ogni costante LINES (o che finisce in _LINES e
##   ha per chiavi delle situazioni) negli script di sim/;
## - le situazioni scritte a mano nel codice: say_or(&"…"), PlayerTalk.say(books, &"…");
## - le risposte alle scelte del giocatore (data/dialogue/scelte_base.tres);
## - le lamentele, una per bisogno dell'abitante;
## - le dimensioni della scheda 19: un'opinione per ogni altro abitante, una frase per
##   ogni luogo di "Chiedi di…", un commento per ogni grado di fatto.
## Conta anche le scene scritte a mano (data/dialogue/scene/*.tres) e le controlla con
## SceneCheck: una scena con un errore fa fallire la prova.
## Chi può dire cosa (l'appuntato le battute della legge, i bambini niente corteggiamenti)
## sta in ONLY e NEVER qui sotto.
##
## Uso: godot --headless --path . --script res://tests/soak/copertura_voci.gd -- [opzioni]
##   solo=rosa        un abitante solo, con tutte le caselle una per una
##   tutto=1          tutte le caselle di tutti (senza, le prime PER_LIST per elenco)
##   json=percorso    scrive il rapporto intero in un file JSON
##   md=percorso      scrive la tabella di copertura in Markdown
##   minimo=N         esce con 1 se la copertura totale è sotto N per cento
## Esce con 1 per gli ERRORI: una situazione che nessun codice chiede (refuso: quella
## frase non verrà mai detta), un segnaposto che resterebbe scritto a schermo, una voce
## che non si carica, un abitante senza voce. I buchi di copertura sono una misura.

const VOICES_DIR := "res://data/dialogue/voci"
const NPCS_DIR := "res://data/npcs"
const CHOICES := "res://data/dialogue/scelte_base.tres"
const SOURCE_DIRS: Array[String] = ["res://sim", "res://autoload", "res://actors", "res://ui", "res://world"]
## Quante righe stampa per elenco quando non si chiede `tutto=1` o `solo=`.
const PER_LIST := 12
## Sotto questa età un abitante è un bambino (niente corteggiamenti, niente offerte).
const CHILD_AGE := 14

## Tutti tranne chi fa rispettare la legge.
const ALL_BUT_OFFICER: Array[StringName] = [&"ernesto", &"ines", &"michele", &"rosa", &"gigi", &"pina", &"nino", &"don_livio", &"giulia", &"ottavio", &"aldo", &"chiara", &"ettore", &"toni", &"bill"]

## Situazioni che dice solo qualcuno: inizio dell'id -> chi.
const ONLY := {
	# le armi tenute in casa (HomeGuns); Don Livio non la prende per gli zombie
	"arma_zombie": [&"ernesto", &"toni"], "arma_": [&"ernesto", &"toni", &"don_livio"],
	"legge_": [&"cuccurullo"], "denuncia_parole": [&"cuccurullo"], "denuncia_presa": [&"cuccurullo"], "giustizia_": [&"cuccurullo"], "cella_": [&"cuccurullo"],
	"patentino_": [&"aldo"],
	"evento_ginevra": [&"ottavio"], "evento_bianchina": [&"toni"],
	# la risposta di chi fa da autorità a chi viene ad avvertirlo (LawRules.authority)
	"allarme_saputo": [&"cuccurullo", &"aldo"],
	# chi apre la porta di casa al posto del padrone (DoorTalk): solo chi abita in casa d'altri
	"porta_altro_": [&"ines", &"michele", &"gigi", &"nino"],
	# la ricaduta (Relapse): chi aveva smesso di bere, e sua moglie
	"offerta_ex_": [&"gigi"], "ricaduta_battuta": [&"gigi"], "ricaduta_scappa": [&"gigi"], "ricaduta_bambino_": [&"gigi"], "ricaduta_basta_": [&"gigi"],
	"ricaduta_moglie_": [&"rosa"], "ricaduta_cacciato": [&"rosa"], "ricaduta_ripreso": [&"rosa"], "ricaduta_detto_moglie": [&"rosa"],
	# le paure che qualcosa può toccare sul momento (Fears): solo chi le ha
	"paura_fuoco": [&"ernesto", &"don_livio", &"ottavio"], "paura_campana": [&"ernesto", &"michele", &"don_livio"],
	"paura_sangue": [&"ettore"], "paura_biciclette": [&"giulia"],
	# l'appuntato è in servizio: nel terrore non ci va mai, e nessun regalo lo offende
	"panico_inizio": ALL_BUT_OFFICER, "regalo_odia": ALL_BUT_OFFICER,
}
## Situazioni che un bambino non dice mai (inizio dell'id).
const NOT_FOR_CHILDREN: Array[String] = ["flirt_", "tra_corte", "tra_saluto_coppia", "tra_saluto_cotta", "chiedi_legame_coppia", "chiedi_legame_cotta", "chiedi_legame_ex", "intento_corte", "offerta_si", "offerta_indignato", "offerta_no", "commercio_",
	# nell'allarme di paese un bambino scappa e basta (AlarmRules.scores)
	"allarme_a", "allarme_c", "allarme_d", "allarme_g", "allarme_m", "allarme_n", "allarme_p", "allarme_s", "allarme_v", "allarme_z",
	# un bambino non risponde a un insulto con le mani (CrudeTalk.swings)
	"insulto_pesante_mena"]
## Situazioni che dice solo un bambino.
const ONLY_CHILDREN: Array[String] = ["offerta_bambino", "flirt_bambino"]
## Segnaposto che ogni battuta può usare, qualunque situazione sia.
const COMMON_SLOTS: Array[String] = ["saluto", "npc", "azione", "sto", "tuo_nome", "dopo_dove", "dopo_ora"]
## Segnaposto che vale per tutte le situazioni di una famiglia (inizio dell'id): tra
## abitanti {chi} è sempre chi ascolta (Chatter).
const FAMILY_SLOTS := {"tra_": ["chi"]}
const STORYLETS_DIR := "res://data/storylets"
const SCENES_DIR := "res://data/dialogue/scene"
## Quante scene scritte a mano deve avere ognuno alla fine della 0.9 (docs/PIANO_1_0.md):
## una per abitante, di più per i tre della miniera.
const SCENES_EACH := 1
const SCENES_MINE := 3
const MINE_TRIO: Array[StringName] = [&"don_livio", &"aldo", &"ernesto"]
## Le dimensioni della scheda 19 che il codice non chiede ancora (passo P3): si misurano
## già, così la tabella dice da dove si parte. Chiave -> a cosa serve.
const PLANNED_FACT_GRADES: Array[String] = ["stramberia", "bravata", "furto", "violenza", "grave", "buona_azione"]

var _only := ""
var _all := false
var _json := ""
var _md := ""
var _minimum := -1.0
var _errors: Array[String] = []
var _warnings: Array[String] = []
## situazione -> {source, fallback}
var _catalog: Dictionary = {}
## ogni parola tra virgolette nel codice che sembra un id (per riconoscere i refusi)
var _mentioned: Dictionary = {}
## inizi di situazioni costruite a pezzi ("attivita_%s")
var _prefixes: Array[String] = []


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("solo="):
			_only = arg.substr(5)
		elif arg == "tutto=1":
			_all = true
		elif arg.begins_with("json="):
			_json = arg.substr(5)
		elif arg.begins_with("md="):
			_md = arg.substr(3)
		elif arg.begins_with("minimo="):
			_minimum = float(arg.substr(7))
	_run()
	quit(0 if _errors.is_empty() else 1)


func _run() -> void:
	_read_sources()
	_read_choices()
	_read_storylets()
	var defs: Array[NpcDefinition] = []
	for file in DirAccess.get_files_at(NPCS_DIR):
		if file.ends_with(".tres"):
			defs.append(load("%s/%s" % [NPCS_DIR, file]) as NpcDefinition)
	var ids: Array[StringName] = []
	for d in defs:
		ids.append(d.id)
	var voices := {}  # id -> caselle
	var reports := {}  # id -> rapporto
	print("=== Copertura delle voci: %d abitanti, %d situazioni nel codice ===" % [defs.size(), _catalog.size()])
	for d in defs:
		var path := "%s/%s.tres" % [VOICES_DIR, d.id]
		var voice: VoiceProfile = load(path) as VoiceProfile if ResourceLoader.exists(path) else null
		if voice == null or voice.book == null:
			_errors.append("%s: non ha una voce in %s" % [d.id, path])
			continue
		var lines: Array[DialogueLine] = voice.book.lines
		var r := VoiceCoverage.report(d.id, lines, _required_for(d), _roles_of(d))
		r["people"] = _dimension(d, lines, "opinione", ids.filter(func(x: StringName) -> bool: return x != d.id))
		r["places"] = _dimension(d, lines, "chiedi_posto_cosa", AskAbout.PLACES.keys())
		r["facts"] = _facts(d, lines)
		reports[d.id] = r
		voices[d.id] = VoiceCoverage.boxes(d.id, lines)
		_check_lines(d, lines)
	var scenes := _read_scenes(ids)
	for d in defs:
		if reports.has(d.id):
			reports[d.id]["scenes"] = scenes.get(d.id, [])
			reports[d.id]["scenes_wanted"] = SCENES_MINE if MINE_TRIO.has(d.id) else SCENES_EACH
	var shared := VoiceCoverage.shared(voices)
	_print_table(defs, reports)
	for d in defs:
		if reports.has(d.id) and (_only == "" or _only == String(d.id)):
			_print_npc(d, reports[d.id])
	_print_shared(shared)
	var total := _total(reports)
	print("")
	print("=== Copertura totale: %.1f%% delle caselle piene (%d su %d); %d frasi ===" % [total["percent"], total["full"], total["required"], total["lines"]])
	if _minimum >= 0.0 and total["percent"] < _minimum:
		_errors.append("la copertura totale è %.1f%%, sotto il minimo %.1f%%: una voce ha perso frasi?" % [total["percent"], _minimum])
	for w in _warnings:
		print("AVVISO: %s" % w)
	for e in _errors:
		print("ERRORE: %s" % e)
	print("%d errori, %d avvisi." % [_errors.size(), _warnings.size()])
	if _json != "":
		_write(_json, JSON.stringify({"totale": total, "abitanti": _plain(reports), "doppioni_tra_abitanti": _plain(shared), "errori": _errors, "avvisi": _warnings}, "\t"))
	if _md != "":
		_write(_md, _markdown(defs, reports, total, shared))


# --- il catalogo ---------------------------------------------------------------------

## Legge gli script: le costanti LINES e le situazioni scritte a mano nelle chiamate.
func _read_sources() -> void:
	var literal := RegEx.create_from_string("(?:say_or|_say)\\(\\s*(?:s,\\s*)?&\"([a-z0-9_]+)\"|\\.say\\(\\s*books,\\s*&\"([a-z0-9_]+)\"")
	## anche "risposta_%s_%s": conta l'inizio fino al primo %s
	var quoted := RegEx.create_from_string("\"([a-z0-9_]+?)(%s[a-z0-9_%]*)?\"")
	for dir in SOURCE_DIRS:
		for path in _scripts_in(dir):
			var text := FileAccess.get_file_as_string(path)
			for m in quoted.search_all(text):
				if m.get_string(2) != "":
					if not _prefixes.has(m.get_string(1)):
						_prefixes.append(m.get_string(1))
				else:
					_mentioned[m.get_string(1)] = true
			for m in literal.search_all(text):
				var id := m.get_string(1) if m.get_string(1) != "" else m.get_string(2)
				_add(id, path, "")
			if not text.contains("LINES"):
				continue
			var script: GDScript = load(path) as GDScript
			if script == null:
				continue
			var consts := script.get_script_constant_map()
			for name: String in consts:
				if name != "LINES" or not consts[name] is Dictionary:
					continue
				var table: Dictionary = consts[name]
				for key: Variant in table:
					if table[key] is String:
						_add(String(key), path, table[key])
					elif table[key] is Array and not (table[key] as Array).is_empty() and (table[key] as Array)[0] is String:
						# le tabelle con più ripieghi (riflessi, controlli, modi): conta il primo
						_add(String(key), path, (table[key] as Array)[0])


func _add(id: String, path: String, fallback: String) -> void:
	if not _catalog.has(id):
		_catalog[id] = {"source": path.trim_prefix("res://"), "fallback": fallback}
	elif fallback != "" and _catalog[id]["fallback"] == "":
		_catalog[id]["fallback"] = fallback


func _read_choices() -> void:
	var text := FileAccess.get_file_as_string(CHOICES)
	var re := RegEx.create_from_string("reply_situation = &\"([a-z0-9_]+)\"")
	for m in re.search_all(text):
		_add(m.get_string(1), CHOICES, "")
	# le situazioni del frasario di sempre, che il corpo chiede senza una costante
	for id: String in ["saluto", "chiacchiera", "voce", "opinione"]:
		_add(id, "res://sim/dialogue/phrase_book.gd", "")


## Le battute degli eventi del regista: l'effetto "say" di uno storylet porta la
## situazione (verb) e la battuta di ripiego (text).
func _read_storylets() -> void:
	var re := RegEx.create_from_string("kind = &\"say\"\\s+verb = &\"([a-z0-9_]+)\"[^\\[]*?text = \"([^\"]*)\"")
	for file in DirAccess.get_files_at(STORYLETS_DIR):
		if not file.ends_with(".tres"):
			continue
		var path := "%s/%s" % [STORYLETS_DIR, file]
		for m in re.search_all(FileAccess.get_file_as_string(path)):
			_add(m.get_string(1), path, m.get_string(2))


func _scripts_in(dir: String) -> Array[String]:
	var out: Array[String] = []
	for file in DirAccess.get_files_at(dir):
		if file.ends_with(".gd"):
			out.append("%s/%s" % [dir, file])
	for sub in DirAccess.get_directories_at(dir):
		out.append_array(_scripts_in("%s/%s" % [dir, sub]))
	return out


## Le caselle che il gioco può chiedere a questo abitante.
func _required_for(d: NpcDefinition) -> Array[String]:
	var out: Array[String] = []
	for id: String in _catalog:
		if id == "lamentela" or id == "opinione" or not _says(d, id):
			continue
		out.append(id)
	for need in d.needs:
		out.append("lamentela:%s" % need.id)
	out.sort()
	return out


## Vero se `d` può trovarsi a dire la situazione `id`.
func _says(d: NpcDefinition, id: String) -> bool:
	for prefix: String in ONLY:
		if id.begins_with(prefix):
			return (ONLY[prefix] as Array).has(d.id)
	if ONLY_CHILDREN.has(id):
		return d.age < CHILD_AGE
	if d.age < CHILD_AGE:
		for prefix in NOT_FOR_CHILDREN:
			if id.begins_with(prefix):
				return false
	return true


func _roles_of(d: NpcDefinition) -> Array[StringName]:
	var roles: Array[StringName] = [RoleRules.HOME, RoleRules.OUT, RoleRules.GUEST]
	if not d.workplaces.is_empty():
		roles.append(RoleRules.WORK)
	return roles


## Una dimensione: per ogni voce di `about` c'è almeno una frase sua, nella situazione
## `situation`, che parla proprio di lei? Torna {have: [id], missing: [id]}.
func _dimension(d: NpcDefinition, lines: Array[DialogueLine], situation: String, about: Array) -> Dictionary:
	var have: Array[String] = []
	var missing: Array[String] = []
	for id: Variant in about:
		var found := false
		for l in lines:
			if l.npc_id == d.id and String(l.situation) == situation and l.about_id == StringName(id):
				found = true
				break
		if found:
			have.append(String(id))
		else:
			missing.append(String(id))
	return {"have": have, "missing": missing}


## Un commento suo per ogni grado di fatto (situazioni `commento_<grado>`, passo P3).
func _facts(d: NpcDefinition, lines: Array[DialogueLine]) -> Dictionary:
	var have: Array[String] = []
	var missing: Array[String] = []
	for grade in PLANNED_FACT_GRADES:
		var id := "commento_%s" % grade
		var found := false
		for l in lines:
			if l.npc_id == d.id and String(l.situation) == id:
				found = true
				break
		if found:
			have.append(grade)
		else:
			missing.append(grade)
	return {"have": have, "missing": missing}


## Le scene scritte a mano per abitante: id -> ["id_scena (5 finali, 2 prove)", ...].
func _read_scenes(npcs: Array[StringName]) -> Dictionary:
	var out := {}
	for file in (DirAccess.get_files_at(SCENES_DIR) if DirAccess.dir_exists_absolute(SCENES_DIR) else PackedStringArray()):
		if not file.ends_with(".tres"):
			continue
		var scene: TalkScene = load("%s/%s" % [SCENES_DIR, file]) as TalkScene
		for p in SceneCheck.problems(scene, npcs):
			_errors.append("scena %s: %s" % [file.get_basename(), p])
		if scene == null:
			continue
		var m := SceneCheck.measure(scene)
		if not out.has(scene.npc_id):
			out[scene.npc_id] = [] as Array[String]
		out[scene.npc_id].append("%s (%d finali, %d prove)" % [scene.id, m["endings"], m["checks"]])
	# le scene scritte in Ink (data/dialogue/ink/*.json, esportate da Inky)
	for scene in InkSceneRun.load_dir(InkSceneRun.DIR):
		var mi := InkSceneCheck.explore(scene, npcs)
		for p in InkSceneCheck.problems_of(mi):
			_errors.append("scena %s (Ink): %s" % [scene.id, p])
		if not out.has(scene.npc_id):
			out[scene.npc_id] = [] as Array[String]
		out[scene.npc_id].append("%s (Ink, %d finali, %d prove)" % [scene.id, mi["endings"].size(), mi["checks"]])
	return out


# --- i controlli sulle frasi --------------------------------------------------------

## Refusi e segnaposto: una frase che nessuno chiederà mai, o che lascerebbe {…} a schermo.
func _check_lines(d: NpcDefinition, lines: Array[DialogueLine]) -> void:
	var slot := RegEx.create_from_string("\\{([a-z_0-9]+)\\}")
	var unknown := {}
	for l in lines:
		var id := String(l.situation)
		if l.npc_id != d.id:
			_errors.append("%s: una frase di '%s' porta l'id di '%s': \"%s\"" % [d.id, id, l.npc_id, l.text.left(60)])
		if not _known(id):
			unknown[id] = int(unknown.get(id, 0)) + 1
			continue
		if l.text.strip_edges() == "":
			_errors.append("%s: frase vuota in '%s'" % [d.id, id])
		if not _catalog.has(id) or _catalog[id]["fallback"] == "":
			continue
		var allowed: Array[String] = COMMON_SLOTS.duplicate()
		for m in slot.search_all(_catalog[id]["fallback"]):
			allowed.append(m.get_string(1))
		for family: String in FAMILY_SLOTS:
			if id.begins_with(family):
				allowed.append_array(FAMILY_SLOTS[family])
		for m in slot.search_all(l.text):
			if not allowed.has(m.get_string(1)):
				_warnings.append("%s: in '%s' il segnaposto {%s} non c'è nella battuta di ripiego (%s): \"%s\"" % [d.id, id, m.get_string(1), _catalog[id]["source"], l.text.left(70)])
	for id: String in unknown:
		_errors.append("%s: %d frasi per la situazione '%s', che nessun codice chiede: non verranno mai dette (refuso?)" % [d.id, unknown[id], id])


## La situazione `id` esiste: è nel catalogo, o il codice la costruisce a pezzi
## ("attivita_%s"), o almeno la nomina tra virgolette, o è una dimensione in arrivo.
func _known(id: String) -> bool:
	if _catalog.has(id) or _mentioned.has(id) or id.begins_with("commento_"):
		return true
	for p in _prefixes:
		if p != "" and id.begins_with(p):
			return true
	return false


# --- la stampa ------------------------------------------------------------------------

func _print_table(defs: Array[NpcDefinition], reports: Dictionary) -> void:
	print("")
	print("%-12s %6s %8s %8s %6s %8s %7s %9s %7s %6s %8s %6s" % ["abitante", "frasi", "caselle", "piene", "%", "mancano", "buchi", "sottili", "doppie", "gente", "luoghi", "scene"])
	for d in defs:
		if not reports.has(d.id):
			continue
		var r: Dictionary = reports[d.id]
		print("%-12s %6d %8d %8d %5.0f%% %8d %7d %9d %7d %6s %8s %6s" % [
			d.id, r["lines"], r["required"], r["full"], VoiceCoverage.percent(r), r["missing"].size(),
			r["holes"].size(), r["thin"].size(), r["repeats"].size(),
			"%d/%d" % [r["people"]["have"].size(), r["people"]["have"].size() + r["people"]["missing"].size()],
			"%d/%d" % [r["places"]["have"].size(), r["places"]["have"].size() + r["places"]["missing"].size()],
			"%d/%d" % [r["scenes"].size(), r["scenes_wanted"]],
		])
	print("")
	print("piene = caselle con abbastanza frasi sue anche nello stato peggiore (%d, o %d per quelle che si sentono spesso)" % [VoiceCoverage.MIN_LINES, VoiceCoverage.MIN_FREQUENT])
	print("mancano = nessuna frase sua; buchi = ne ha, ma in certi stati nessuna; sottili = poche; doppie = frasi uguali o quasi")
	print("gente = altri abitanti di cui ha un'opinione sua; luoghi = posti di \"Chiedi di…\" di cui ha una frase sua")
	print("scene = scene scritte a mano che ha, su quante ne deve avere alla fine della 0.9")


func _print_npc(d: NpcDefinition, r: Dictionary) -> void:
	var cap := 100000 if (_all or _only != "") else PER_LIST
	print("")
	print("--- %s (%s): %.0f%% ---" % [d.display_name, d.id, VoiceCoverage.percent(r)])
	_print_list("Mancano (%d)" % r["missing"].size(), r["missing"], cap)
	var holes: Array[String] = []
	for h: Dictionary in r["holes"]:
		holes.append("%s [%s]" % [h["key"], h["state"]])
	_print_list("Buchi: ha frasi, ma non %s (%d)" % ["in questi stati", holes.size()], holes, cap)
	var one: Array[String] = []
	var few: Array[String] = []
	for t: Dictionary in r["thin"]:
		var where: String = " [%s]" % t["state"] if t["state"] != "" else ""
		if t["count"] == 1:
			one.append("%s%s" % [t["key"], where])
		else:
			few.append("%s %d/%d%s" % [t["key"], t["count"], t["wanted"], where])
	_print_list("Una sola frase: la ripete (%d)" % one.size(), one, cap)
	_print_list("Poche per quanto si sentono (%d)" % few.size(), few, cap)
	var same: Array[String] = []
	for x: Dictionary in r["repeats"]:
		if x["same"]:
			same.append("\"%s\" in %s%s" % [x["text"].left(70), x["a"], "" if x["a"] == x["b"] else " e in %s" % x["b"]])
		else:
			same.append("quasi uguali in %s: \"%s\" / \"%s\"" % [x["a"], x["text"].left(60), x["other"].left(60)])
	_print_list("Frasi doppie (%d)" % same.size(), same, cap)
	_print_list("Nessuna opinione sua su (%d)" % r["people"]["missing"].size(), r["people"]["missing"], cap)
	_print_list("Nessuna frase sua sui luoghi (%d)" % r["places"]["missing"].size(), r["places"]["missing"], cap)
	_print_list("Nessun commento suo sui fatti (%d)" % r["facts"]["missing"].size(), r["facts"]["missing"], cap)
	_print_list("Scene scritte a mano (%d su %d)" % [r["scenes"].size(), r["scenes_wanted"]], r["scenes"], cap)


func _print_list(title: String, items: Array, cap: int) -> void:
	if items.is_empty():
		return
	var shown: Array[String] = []
	for i in mini(items.size(), cap):
		shown.append(String(items[i]))
	var more := "" if items.size() <= cap else " … e altre %d (tutto=1 per vederle)" % (items.size() - cap)
	if shown.size() > 0 and shown[0].length() > 40:
		print("  %s:" % title)
		for s in shown:
			print("    - %s" % s)
		if more != "":
			print("    %s" % more.strip_edges())
	else:
		print("  %s: %s%s" % [title, ", ".join(shown), more])


func _print_shared(shared: Array[Dictionary]) -> void:
	if shared.is_empty() or _only != "":
		return
	print("")
	print("--- La stessa frase in bocca a più abitanti (%d) ---" % shared.size())
	var cap := 100000 if _all else PER_LIST
	for i in mini(shared.size(), cap):
		var s: Dictionary = shared[i]
		print("  %s [%s]: \"%s\"" % [", ".join(s["who"]), s["key"], String(s["text"]).left(80)])
	if shared.size() > cap:
		print("  … e altre %d" % (shared.size() - cap))


func _total(reports: Dictionary) -> Dictionary:
	var full := 0
	var required := 0
	var lines := 0
	for id: StringName in reports:
		full += int(reports[id]["full"])
		required += int(reports[id]["required"])
		lines += int(reports[id]["lines"])
	return {"full": full, "required": required, "lines": lines, "percent": 100.0 * float(full) / maxf(float(required), 1.0)}


func _markdown(defs: Array[NpcDefinition], reports: Dictionary, total: Dictionary, shared: Array[Dictionary]) -> String:
	var out := "# Tabella di copertura delle voci\n\n"
	out += "Scritta da `tests/soak/copertura_voci.gd` (scheda 19). Non modificarla a mano: rilancia la prova con `md=`.\n\n"
	out += "**Totale: %.1f%%** delle caselle piene (%d su %d), %d frasi, %d frasi in bocca a più abitanti.\n\n" % [total["percent"], total["full"], total["required"], total["lines"], shared.size()]
	out += "| Abitante | Frasi | Caselle | Piene | % | Mancano | Buchi | Sottili | Doppie | Gente | Luoghi | Fatti | Scene |\n"
	out += "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |\n"
	for d in defs:
		if not reports.has(d.id):
			continue
		var r: Dictionary = reports[d.id]
		out += "| %s | %d | %d | %d | %.0f%% | %d | %d | %d | %d | %s | %s | %s | %s |\n" % [
			d.display_name, r["lines"], r["required"], r["full"], VoiceCoverage.percent(r), r["missing"].size(),
			r["holes"].size(), r["thin"].size(), r["repeats"].size(),
			"%d/%d" % [r["people"]["have"].size(), r["people"]["have"].size() + r["people"]["missing"].size()],
			"%d/%d" % [r["places"]["have"].size(), r["places"]["have"].size() + r["places"]["missing"].size()],
			"%d/%d" % [r["facts"]["have"].size(), r["facts"]["have"].size() + r["facts"]["missing"].size()],
			"%d/%d" % [r["scenes"].size(), r["scenes_wanted"]],
		]
	for d in defs:
		if not reports.has(d.id):
			continue
		var r: Dictionary = reports[d.id]
		out += "\n## %s\n\n" % d.display_name
		out += "- **Mancano** (%d): %s\n" % [r["missing"].size(), _code_list(r["missing"])]
		var holes: Array[String] = []
		for h: Dictionary in r["holes"]:
			holes.append("%s (%s)" % [h["key"], h["state"]])
		out += "- **Buchi** (%d): %s\n" % [holes.size(), _code_list(holes)]
		var thin: Array[String] = []
		for t: Dictionary in r["thin"]:
			thin.append("%s %d/%d" % [t["key"], t["count"], t["wanted"]])
		out += "- **Sottili** (%d): %s\n" % [thin.size(), _code_list(thin)]
		out += "- **Senza opinione su**: %s\n" % _code_list(r["people"]["missing"])
		out += "- **Senza frase sui luoghi**: %s\n" % _code_list(r["places"]["missing"])
	return out


func _code_list(items: Array) -> String:
	if items.is_empty():
		return "nessuna"
	var parts: Array[String] = []
	for i: Variant in items:
		parts.append("`%s`" % i)
	return ", ".join(parts)


func _plain(v: Variant) -> Variant:
	if v is Dictionary:
		var d := {}
		for k: Variant in v:
			d[String(k)] = _plain(v[k])
		return d
	if v is Array:
		var a: Array = []
		for x: Variant in v:
			a.append(_plain(x))
		return a
	if v is StringName:
		return String(v)
	return v


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		_errors.append("non riesco a scrivere %s" % path)
		return
	f.store_string(text)
	f.close()
	print("Scritto %s" % path)

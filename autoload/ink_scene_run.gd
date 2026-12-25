class_name InkSceneRun
extends SceneRun
## Una scena scritta in Ink (inkle, https://www.inklestudios.com/ink/) mentre si svolge.
## È una SceneRun come le altre: chi la fa girare (WorldScenes, la finestra di dialogo)
## non sa se la scena viene da un .tres o da un .ink. Cambia solo da dove arrivano
## battute e righe: le dà il motore di Ink (addons/inkgd, in GDScript puro), e i tag in
## italiano scritti accanto (SceneWords) diventano condizioni, prove e conseguenze.
##
## Il file si scrive in Inky (data/dialogue/ink/<id>.ink) e si esporta in JSON accanto
## (<id>.json): il gioco legge il JSON. Come si scrive: docs/sistemi/dialoghi.md, "Scene in Ink".
##
## Sta in autoload/ e non in sim/ perché il motore di Ink vuole il nodo __InkRuntime
## (autoload del progetto). Le regole (SceneWords, SceneGate, SceneEffect) restano pure.

## Le scene scritte in Ink: <id>.ink (si apre con Inky) e <id>.json (esportato, lo legge il gioco).
const DIR := "res://data/dialogue/ink"
## Variabili che la scena può dichiarare e che riempie il gioco, oltre a quelle di SceneWords.
const VAR_PASSED := "riuscita"  ## la prova appena tentata è riuscita (vero/falso)
const VAR_FORMAL := "lei"       ## l'abitante ti dà del Lei: {lei:Venga|Vieni}
const VAR_NAME := "tuo_nome"    ## il nome con cui ti conosce
## "Ernesto: battuta" -> chi parla e cosa dice. Senza nome davanti è il narratore.
const SPEAKER_RE := "^([A-Za-zÀ-ÿ' ]{2,24}):\\s*(.+)$"

var story: InkStory
## Il nome da Ink al numero della riga: le righe del giocatore come SceneChoice.
var _choices: Array[SceneChoice] = []
## Aggancio per la voce libera (LLM locale, più avanti): il tag "#libero argomento" su
## una battuta lo accende. Chi fa girare la scena può far parlare liberamente l'abitante
## di quell'argomento (WorldScenes.free_voice) prima di andare avanti; se nessuno lo fa,
## si va avanti con le battute scritte, che fanno da ripiego.
var free_topic: StringName = &""
## Tag che non si capiscono (si vedono nei test e in InkSceneCheck).
var problems: Array[String] = []
var _speaker_re := RegEx.create_from_string(SPEAKER_RE)


## Il JSON esportato da Inky, letto da disco ("" se non c'è).
static func read_json(file_path: String) -> String:
	return FileAccess.get_file_as_string(file_path) if FileAccess.file_exists(file_path) else ""


## Il nodo del motore di Ink quando l'autoload __InkRuntime non c'è ancora (i test girano
## prima che l'albero delle scene esista): uno solo, fuori dall'albero.
static var _spare_runtime: Node = null


## La storia di Ink da un JSON (null se non si legge).
static func make_story(json: String) -> InkStory:
	if json == "":
		return null
	var runtime: Node = InkUtils.InkRuntime
	if runtime == null:
		if _spare_runtime == null:
			_spare_runtime = load("res://addons/inkgd/ink_runtime.gd").new()
		runtime = _spare_runtime
	return InkStory.new(json, runtime)


## La scena (id, abitante, quando comincia…) dai tag in cima al file, con `ink_path`.
static func load_scene(json_path: String, errors: Array[String] = []) -> TalkScene:
	var data: Variant = JSON.parse_string(read_json(json_path))
	if not data is Dictionary or not (data as Dictionary).get("root") is Array:
		errors.append("%s: non si legge" % json_path)
		return null
	var talk_scene := SceneWords.header(top_tags(data), errors)
	talk_scene.ink_path = json_path
	return talk_scene


## I tag in cima al file, letti dal JSON senza far partire il motore di Ink: con venti
## scene la prima chiacchierata si pianterebbe. Un tag è "#", "^testo", "/#".
static func top_tags(data: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var first: Variant = (data["root"] as Array)[0]
	if not first is Array:
		return out
	var text := ""
	var inside := false
	for token: Variant in first:
		if token is String and token == "#":
			inside = true
			text = ""
		elif token is String and token == "/#":
			inside = false
			out.append(text.strip_edges())
		elif token is String and (token as String).begins_with("^"):
			if inside:
				text += (token as String).substr(1)
			elif (token as String).strip_edges() != "^":
				break
		elif not (token is String and token == "\n"):
			break
	return out


## Le scene in Ink di una cartella (i .json esportati da Inky), in ordine di nome.
static func load_dir(dir: String) -> Array[TalkScene]:
	var out: Array[TalkScene] = []
	if not DirAccess.dir_exists_absolute(dir):
		return out
	var files := Array(DirAccess.get_files_at(dir))
	files.sort()
	for file: String in files:
		if not file.ends_with(".json"):
			continue
		var errors: Array[String] = []
		var one := load_scene("%s/%s" % [dir, file], errors)
		if one != null and errors.is_empty():
			out.append(one)
		else:
			push_warning("Scena in Ink %s non caricata: %s" % [file, "; ".join(errors)])
	return out


## `ready_story`: una storia già letta da far ripartire (InkSceneCheck prova cento strade
## senza rileggere cento volte il file).
## Comincia la scena: `values` = SceneFacts.collect(), `formal` = ti dà del Lei.
static func begin_ink(talk_scene: TalkScene, values: Dictionary, formal: bool = false, player_name: String = "", ready_story: InkStory = null) -> InkSceneRun:
	var r := InkSceneRun.new()
	r.scene = talk_scene
	if ready_story != null:
		ready_story.reset_state()
		r.story = ready_story
	else:
		r.story = make_story(read_json(talk_scene.ink_path))
	if r.story == null:
		r.problems.append("%s: non si legge" % talk_scene.ink_path)
		return r
	r._fill_variables(values, formal, player_name)
	r._continue()
	return r


## Le variabili dichiarate nel file che il gioco sa riempire.
func _fill_variables(values: Dictionary, formal: bool, player_name: String) -> void:
	for name: Variant in story.variables_state.enumerate():
		var n := String(name)
		var v: Variant = SceneWords.ink_value(n, values)
		if n == VAR_FORMAL:
			v = formal
		elif n == VAR_NAME:
			v = player_name
		if v != null:
			story.variables_state.set_variable(n, v)


func is_over() -> bool:
	return story == null or ending != &"" or (not story.can_continue and story.current_choices.is_empty())


func options(values: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if is_over():
		return out
	var now := values_now(values)
	for c in _choices:
		var open := SceneGate.all_hold(c.gates, now)
		out.append({
			"choice": c, "locked": not open, "hint": "" if open else c.locked_hint,
			"chance": c.chance_with(now) if c.is_check() else -1.0,
			"factors": c.factors_with(now) if c.is_check() else PackedStringArray(),
		})
	return out


func choose(choice: SceneChoice, passed: bool = true) -> void:
	var index := _choices.find(choice)
	if is_over() or index < 0:
		return
	answered = true
	spoken.clear()
	_apply(choice.effects)
	if story.variables_state.global_variable_exists_with_name(VAR_PASSED):
		story.variables_state.set_variable(VAR_PASSED, passed or not choice.is_check())
	story.choose_choice_index(index)
	_continue()


## Va avanti fino alle prossime righe del giocatore o alla fine.
func _continue() -> void:
	free_topic = &""
	var steps := 0
	while story.can_continue and steps < 200:
		steps += 1
		var line := String(story.continue_story()).strip_edges()
		var tags: Variant = story.current_tags
		var face := &""
		for tag: Variant in (tags if tags is Array else []):
			face = _line_tag(String(tag), face)
		if line != "":
			spoken.append(_spoken(line, face))
		var where: Variant = story.state.current_path_string
		if where != null and (path.is_empty() or path[-1] != StringName(where)):
			path.append(StringName(where))
	_choices.clear()
	for ink_choice: Variant in story.current_choices:
		_choices.append(_choice(ink_choice))


## Un tag su una battuta: finale, faccia, libero, o una conseguenza.
func _line_tag(tag: String, face: StringName) -> StringName:
	var parts := SceneWords.split(tag)
	if SceneWords.HEADER_TAGS.has(parts[0]) and path.is_empty():
		return face  # i tag in cima al file: li ha già letti load_scene()
	match parts[0]:
		"finale":
			ending = StringName(parts[1])
		"faccia":
			return StringName(parts[1])
		"libero":
			free_topic = StringName(parts[1])
		_:
			var errors: Array[String] = []
			var e := SceneWords.effect(tag, errors)
			if e != null:
				_apply([e] as Array[SceneEffect])
			else:
				problems.append(errors[0] if not errors.is_empty() else "tag non capito: «%s»" % tag)
	return face


func _spoken(line: String, face: StringName) -> Dictionary:
	var who := SceneBeat.NARRATOR
	var text := line
	var m := _speaker_re.search(line)
	if m != null:
		who = speaker_id(m.get_string(1))
		text = m.get_string(2).strip_edges()
		if text.length() >= 2 and text.begins_with("\"") and text.ends_with("\""):
			text = text.substr(1, text.length() - 2)
	return {"speaker": who, "text": text, "face": face}


## "Don Livio" -> &"don_livio", "Tóni" -> &"toni".
static func speaker_id(name: String) -> StringName:
	var n := name.strip_edges().to_lower().replace(" ", "_")
	for pair: Array in [["à", "a"], ["á", "a"], ["è", "e"], ["é", "e"], ["ì", "i"], ["ò", "o"], ["ó", "o"], ["ù", "u"]]:
		n = n.replace(pair[0], pair[1])
	return StringName(n)


## Una riga di Ink come SceneChoice, con prova, fattori, condizione e conseguenze dai tag.
func _choice(ink_choice: Variant) -> SceneChoice:
	var c := SceneChoice.make(String(ink_choice.text).strip_edges(), &"")
	var tags: Variant = ink_choice.tags
	for tag: Variant in (tags if tags is Array else []):
		var t := String(tag)
		var parts := SceneWords.split(t)
		var errors: Array[String] = []
		match parts[0]:
			"prova":
				var words := parts[1].split(" ", false)
				if words.size() == 2 and SceneWords.CHECKS.has(words[0]) and words[1].is_valid_float():
					c.check = SceneWords.CHECKS[words[0]]
					c.chance = words[1].to_float() / 100.0
				else:
					problems.append("«%s»: si scrive «prova convinci 45» (o inganna, intimidisci)" % t)
			"fattore":
				var f := fattore(parts[1], errors)
				if f != null:
					c.factors.append(f)
			"serve":
				var g := SceneWords.gate(parts[1], errors)
				if g != null:
					c.gates.append(g)
			"spenta":
				c.locked_hint = parts[1]
			_:
				var e := SceneWords.effect(t, errors)
				if e != null:
					c.effects.append(e)
				elif errors.is_empty():
					errors.append("tag non capito su una riga: «%s»" % t)
		problems.append_array(errors)
	if not c.gates.is_empty() and c.locked_hint == "":
		c.locked_hint = "Non puoi ancora dirlo"
	return c


## "+20 fiducia >= 40: Si fida di te" -> un fattore della prova (SceneGate con bonus e nome).
static func fattore(text: String, errors: Array[String] = []) -> SceneGate:
	var colon := text.find(":")
	var head := (text if colon < 0 else text.substr(0, colon)).strip_edges()
	var label := "" if colon < 0 else text.substr(colon + 1).strip_edges()
	var cut := head.find(" ")
	var amount := head if cut < 0 else head.substr(0, cut)
	if not amount.is_valid_float():
		errors.append("«%s»: si scrive «fattore +20 condizione: come si chiama»" % text)
		return null
	var cond := "sempre" if cut < 0 else head.substr(cut + 1)
	var g := SceneWords.gate(cond, errors)
	if g == null:
		return null
	return g.boost(amount.to_float() / 100.0, label)

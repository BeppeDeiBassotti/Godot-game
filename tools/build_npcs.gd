extends SceneTree
## Genera le schede dei quattro abitanti nuovi (Rosa, Don Livio, Giulia, Ottavio) e
## aggiorna quella di Ernesto con le cose comuni (letto, dispensa, spesa, messa, chiavi).
## Uso:  godot --headless --path . --script res://tools/build_npcs.gd
## Le schede si possono poi ritoccare nell'editor; rilanciare questo script le riscrive.

const A := preload("res://sim/actions/npc_action.gd")
const T := preload("res://sim/actions/talk_action.gd")
const H := Household.KeyHabit
const FERIALI: Array[int] = [0, 1, 2, 3, 4]
const LUN_SAB: Array[int] = [0, 1, 2, 3, 4, 5]
const DOMENICA: Array[int] = [6]


func _init() -> void:
	for def: NpcDefinition in [rosa(), don_livio(), giulia(), ottavio()]:
		_check(ResourceSaver.save(def, "res://data/npcs/%s.tres" % def.id), def.id)
	_check(ResourceSaver.save(patch_ernesto(load("res://data/npcs/ernesto.tres")), "res://data/npcs/ernesto.tres"), &"ernesto")
	quit()


func _check(err: int, id: StringName) -> void:
	print("%s: %s" % [id, "ok" if err == OK else "ERRORE %d" % err])


# --- mattoncini ---------------------------------------------------------------

## Curva oraria: bonus 1 dentro le fasce [[da, a], ...], 0 fuori, rampa di un'ora.
static func hours(spans: Array) -> Curve:
	var pts := {}
	for s: Array in spans:
		if s[0] > 0.0: pts[maxf(s[0] - 1.0, 0.0)] = pts.get(maxf(s[0] - 1.0, 0.0), 0.0)
		pts[float(s[0])] = 1.0
		pts[float(s[1])] = 1.0
		if s[1] < 24.0: pts[minf(s[1] + 1.0, 24.0)] = pts.get(minf(s[1] + 1.0, 24.0), 0.0)
	if not pts.has(0.0): pts[0.0] = 0.0
	if not pts.has(24.0): pts[24.0] = 0.0
	var keys := pts.keys()
	keys.sort()
	var c := Curve.new()
	for k: float in keys:
		c.add_point(Vector2(k / 24.0, pts[k]), 0, 0, Curve.TANGENT_LINEAR, Curve.TANGENT_LINEAR)
	return c


static func steep() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 0))  # bisogno pieno: non serve (niente sonnellini a 100 di energia)
	c.add_point(Vector2(0.15, 0.0))
	c.add_point(Vector2(0.6, 0.1))  # stanco ma non sfinito: aspetta la sera
	c.add_point(Vector2(0.8, 0.5))
	c.add_point(Vector2(1, 1))
	return c


static func need_c(id: StringName, is_steep := false) -> NeedConsideration:
	var c := NeedConsideration.new()
	c.need_id = id
	if is_steep:
		c.curve = steep()
	return c


static func window(o: float, c: float) -> TimeWindowConsideration:
	var w := TimeWindowConsideration.new()
	w.open_hour = o
	w.close_hour = c
	return w


static func days(d: Array[int]) -> WeekdayConsideration:
	var w := WeekdayConsideration.new()
	w.days = d
	return w


static func pantry_c() -> PantryConsideration:
	var p := PantryConsideration.new()
	var c := Curve.new()
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.5, 0.1))
	c.add_point(Vector2(1, 1))
	p.curve = c
	return p


static func act(script: Script, id: StringName, name: String, anim: StringName, place: StringName, dur: float, base: float, sat: Dictionary, cons: Array, spans: Array) -> NpcAction:
	var a: NpcAction = script.new()
	a.id = id
	a.display_name = name
	a.animation = anim
	a.target_place = place
	a.duration_hours = dur
	a.base_weight = base
	a.satisfies = sat
	for c: Consideration in cons:
		a.considerations.append(c)
	if not spans.is_empty():
		a.routine_bonus = hours(spans)
	return a


static func needs(personality_axes := {}) -> Array[Need]:
	var list: Array[Need] = []
	for row: Array in [[&"fame", 70, 4.0, 1.2], [&"sete", 75, 6.0, 1.2], [&"energia", 80, 3.0, 1.0], [&"igiene", 60, 2.5, 0.8],
			[&"socialita", 60, 3.0, 0.8], [&"divertimento", 60, 3.0, 0.8], [&"scopo", 50, 5.0, 1.0]]:
		var n := Need.new()
		n.id = row[0]
		n.value = row[1]
		n.decay_per_hour = row[2]
		n.weight = row[3]
		n.personality_axis = personality_axes.get(row[0], &"")
		list.append(n)
	return list


static func personality(soc: float, tru: float, cur: float, imp: float, mor: float) -> Personality:
	var p := Personality.new()
	p.sociability = soc
	p.trust = tru
	p.curiosity = cur
	p.impulsivity = imp
	p.morality = mor
	return p


static func secret(id: StringName, owner: StringName, text: String) -> Secret:
	var s := Secret.new()
	s.id = id
	s.owner_id = owner
	s.description = text
	s.exposure = 5.0
	return s


static func phrases(npc: StringName, rows: Array) -> PhraseBook:
	var book := PhraseBook.new()
	for r: Array in rows:
		var l := DialogueLine.new()
		l.situation = StringName(r[0])
		l.text = r[1]
		l.npc_id = npc
		var c: Dictionary = r[2] if r.size() > 2 else {}
		l.min_affection = c.get("min_aff", -100.0)
		l.max_affection = c.get("max_aff", 100.0)
		l.from_hour = c.get("from", 0.0)
		l.to_hour = c.get("to", 24.0)
		l.action_id = StringName(c.get("action", ""))
		book.lines.append(l)
	return book


## Le azioni che fanno tutti: dormire nel proprio letto, bere, lavarsi, mangiare dalla
## dispensa di casa, fare la spesa, stare seduti. sleep/wash/meals = fasce orarie.
static func common(home: StringName, sleep: Array, wash: Array, meals: Array) -> Array[NpcAction]:
	var dormire := act(A, &"dormire", "Dormire", &"dormire", &"", 7.0, 1.0, {&"energia": 14.0}, [need_c(&"energia", true)], sleep)
	dormire.target_tag = &"letto"
	dormire.owner_filter = NpcAction.OwnerFilter.OWN
	dormire.interruptible = false
	dormire.considerations.append(window(19.0, 10.0))  # di giorno niente letto: al massimo una sedia
	var bere := act(A, &"bere", "Bere", &"bere", &"", 0.25, 1.5, {&"sete": 300.0}, [need_c(&"sete")], [])
	bere.target_tag = &"acqua"
	var mangiare := act(A, &"mangiare", "Mangiare a casa", &"mangiare", home, 0.75, 1.0, {&"fame": 60.0}, [need_c(&"fame")], meals)
	mangiare.uses_pantry = true
	var spesa := act(T, &"spesa", "Fare la spesa", &"parlare", &"", 0.5, 1.2, {&"socialita": 10.0}, [pantry_c(), window(8.0, 19.0)], [])
	spesa.target_tag = &"spesa"
	spesa.restocks_pantry = 4
	return [
		dormire, bere, mangiare, spesa,
		act(A, &"lavarsi", "Lavarsi", &"lavarsi", home, 0.5, 1.0, {&"igiene": 100.0}, [need_c(&"igiene")], wash),
		act(A, &"riposare", "Stare seduto", &"seduto", &"", 0.5, 0.1, {&"energia": 2.0}, [], []),
		osteria_meal(0.6),
	]


## Se la dispensa è vuota (o è lontano da casa) si mangia un piatto all'osteria.
static func osteria_meal(base: float) -> NpcAction:
	return act(T, &"pranzo_osteria", "Mangiare all'osteria", &"mangiare", &"osteria", 0.75, base, {&"fame": 60.0}, [need_c(&"fame"), window(11.0, 23.0)], [[12.5, 14.5], [19.5, 21.0]])


static func sunday_mass(base: float) -> NpcAction:
	return act(T, &"messa", "Messa della domenica", &"seduto", &"chiesa", 1.0, base, {&"socialita": 12.0, &"scopo": 8.0}, [days(DOMENICA), window(9.5, 11.0)], [[9.5, 11.0]])


static func definition(id: StringName, name: String, age: int, desc: String, p: Personality, home: StringName, habit: H, spare: StringName, rel: Dictionary) -> NpcDefinition:
	var d := NpcDefinition.new()
	d.id = id
	d.display_name = name
	d.age = age
	d.description = desc
	d.personality = p
	d.home_place = home
	d.key_habit = habit
	d.spare_key_spot = spare
	d.initial_relationships = rel
	var key_path := "res://data/items/chiave_%s.tres" % home
	if ResourceLoader.exists(key_path):
		d.starting_items = [load(key_path)]  # la chiave di casa, sempre addosso
	return d


# --- gli abitanti ---------------------------------------------------------------

func rosa() -> NpcDefinition:
	var d := definition(&"rosa", "Rosa Pedrazzini", 58, "Ostessa. Calorosa, pettegola, calcolatrice. È l'hub delle voci.",
		personality(90, 55, 85, 50, 45), &"casa_rosa", H.OPEN_BY_DAY, &"cassetto_credenza",
		{&"ernesto": Vector2(30, 20), &"don_livio": Vector2(10, 30), &"giulia": Vector2(40, 10), &"ottavio": Vector2(-10, 20)})
	d.needs = needs({&"socialita": &"sociability"})
	d.actions = common(&"casa_rosa", [[23.5, 24.0], [0.0, 7.0]], [[7.0, 8.0]], [[7.5, 8.5]])
	d.actions[-1].base_weight = 1.0  # l'ostessa mangia al bancone
	d.actions.append_array([
		act(T, &"posta", "Ritirare la posta alla corriera", &"guardarsi_intorno", &"fermata", 0.75, 1.0, {&"scopo": 15.0, &"socialita": 5.0}, [days(LUN_SAB), window(8.5, 10.5)], [[9.0, 10.0]]),
		act(T, &"servire", "Servire all'osteria", &"parlare", &"osteria", 1.0, 1.2, {&"scopo": 15.0, &"socialita": 15.0, &"divertimento": 10.0, &"sete": 6.0}, [window(10.0, 24.0)], [[10.5, 14.0], [17.0, 23.5]]),
		sunday_mass(1.0),
	])
	d.secrets = [secret(&"posta_aperta", &"rosa", "Apre la posta degli altri prima di consegnarla. Tratta di nascosto la vendita dell'osteria a una società che vuole riaprire la miniera.")]
	d.phrase_book = phrases(&"rosa", [
		["saluto", "{saluto}, tesoro! Un bicchiere? L'acqua è gratis, il resto no."],
		["chiacchiera", "Qui all'osteria passa tutto il paese. Tutto, eh."],
		["chiacchiera", "La posta è arrivata. Niente per lei, mi pare. Mi pare."],
		["occupato", "Un attimo che servo, poi sono tutta sua."],
	])
	_look(d, Color(0.92, 0.74, 0.62), Color(0.62, 0.2, 0.22), Color(0.25, 0.22, 0.28), Color(0.55, 0.52, 0.5), 0.95)
	return d


func don_livio() -> NpcDefinition:
	var d := definition(&"don_livio", "Don Livio Ferrari", 66, "Parroco. Gentile, ansioso, ambiguo. Custode delle confessioni.",
		personality(60, 65, 50, 20, 60), &"casa_don_livio", H.OPEN_BY_DAY, &"cassetto",
		{&"ernesto": Vector2(50, 40), &"rosa": Vector2(20, -20), &"giulia": Vector2(30, 30), &"ottavio": Vector2(40, 50)})
	d.needs = needs({&"socialita": &"sociability"})
	d.actions = common(&"casa_don_livio", [[22.0, 24.0], [0.0, 5.5]], [[6.0, 6.5]], [[12.0, 13.0], [19.5, 20.5]])
	var visite := act(T, &"visite", "Visita alle case", &"parlare", &"", 1.0, 1.0, {&"scopo": 15.0, &"socialita": 15.0}, [days(LUN_SAB), window(9.5, 12.5)], [[10.0, 12.0]])
	visite.target_tag = &"casa"
	visite.owner_filter = NpcAction.OwnerFilter.OTHERS
	d.actions.append_array([
		act(A, &"messa_mattina", "Messa del mattino", &"seduto", &"chiesa", 1.0, 1.2, {&"scopo": 25.0}, [days(LUN_SAB), window(6.5, 9.0)], [[7.0, 8.0]]),
		visite,
		act(A, &"canonica", "Leggere in canonica", &"seduto", &"casa_don_livio", 2.0, 1.0, {&"scopo": 10.0, &"divertimento": 12.0}, [need_c(&"scopo")], [[14.0, 17.0]]),
		act(A, &"campana", "Suonare la campana", &"guardarsi_intorno", &"chiesa", 0.5, 1.0, {&"scopo": 10.0}, [window(18.0, 20.0)], [[18.5, 19.5]]),
		act(T, &"messa", "Celebrare la messa", &"parlare", &"chiesa", 1.5, 3.0, {&"scopo": 30.0, &"socialita": 10.0}, [days(DOMENICA), window(9.0, 11.0)], [[9.0, 11.0]]),
		act(T, &"osteria", "Briscola all'osteria", &"parlare", &"osteria", 1.0, 0.6, {&"socialita": 15.0, &"divertimento": 25.0}, [need_c(&"socialita"), window(11.0, 24.0)], [[20.5, 22.0]]),
	])
	d.secrets = [secret(&"senza_fede", &"don_livio", "Non crede più in Dio da anni. Sa che la campana che suona da sola non è opera sua, ma lascia credere al miracolo.")]
	d.phrase_book = phrases(&"don_livio", [
		["saluto", "Pace a lei, figliolo. {saluto}."],
		["chiacchiera", "La messa del mattino? Vengono in pochi. A volte nessuno. Il Signore ascolta lo stesso, dicono."],
		["chiacchiera", "La campana stanotte... no, non ero io. Cioè, sì. Lasci stare."],
		["occupato", "Mi scusi, ho la messa. Venga anche lei, se vuole."],
	])
	_look(d, Color(0.86, 0.7, 0.6), Color(0.1, 0.1, 0.12), Color(0.1, 0.1, 0.12), Color(0.85, 0.85, 0.85), 1.02)
	return d


func giulia() -> NpcDefinition:
	var d := definition(&"giulia", "Giulia Moretti", 31, "Tornata da Milano. Brillante, inquieta, idealista. Indaga sulla miniera.",
		personality(55, 40, 90, 70, 75), &"casa_giulia", H.ALWAYS_LOCKED, &"valigia",
		{&"ernesto": Vector2(-10, -40), &"rosa": Vector2(30, -10), &"don_livio": Vector2(20, 10), &"ottavio": Vector2(50, 40)})
	d.needs = needs({&"socialita": &"sociability", &"divertimento": &"impulsivity"})
	d.actions = common(&"casa_giulia", [[0.5, 8.0]], [[8.0, 9.0]], [[8.5, 9.5], [13.0, 14.0], [20.0, 21.0]])
	d.actions.append_array([
		act(A, &"lavoro_remoto", "Lavorare col portatile (c'è segnale)", &"seduto", &"piazzetta", 2.0, 1.4, {&"scopo": 18.0}, [days(FERIALI), window(8.5, 18.5)], [[9.0, 12.5], [14.5, 17.5]]),
		act(A, &"foto_bosco", "Fotografare il bosco", &"guardarsi_intorno", &"bosco", 1.0, 0.8, {&"divertimento": 25.0, &"scopo": 5.0}, [need_c(&"divertimento"), window(9.0, 18.0)], [[16.0, 18.0]]),
		act(A, &"foto_miniera", "Fotografare la miniera", &"guardarsi_intorno", &"miniera", 1.0, 0.8, {&"scopo": 15.0, &"divertimento": 10.0}, [need_c(&"scopo"), window(9.0, 18.0)], [[10.0, 12.0]]),
		act(T, &"osteria", "Domande all'osteria", &"parlare", &"osteria", 2.0, 1.0, {&"socialita": 20.0, &"divertimento": 10.0, &"scopo": 8.0}, [need_c(&"socialita"), window(11.0, 24.0)], [[19.5, 23.0]]),
		act(A, &"ricerche", "Riordinare le ricerche sulla miniera", &"seduto", &"casa_giulia", 1.5, 0.8, {&"scopo": 15.0}, [need_c(&"scopo"), window(8.0, 23.0)], [[21.0, 23.0]]),
		sunday_mass(0.5),
		act(T, &"giro_piazza", "Due passi in piazza", &"guardarsi_intorno", &"piazzetta", 0.75, 0.4, {&"socialita": 8.0}, [], [[18.0, 19.5]]),
	])
	d.secrets = [secret(&"nonno_miniera", &"giulia", "Suo nonno morì nell'incidente in miniera e lei sta indagando. Ha perso il lavoro a Milano e non lo dice.")]
	d.phrase_book = phrases(&"giulia", [
		["saluto", "Ehi! {saluto}. Anche lei qui per l'aria buona? Sì, certo."],
		["chiacchiera", "In piazza c'è l'unica tacca di segnale del paese. Ci lavoro, se così si può dire."],
		["chiacchiera", "Lei sa qualcosa della miniera? No? Peccato. Nessuno sa mai niente, qui."],
		["occupato", "Scusi, sono in riunione. Cioè, sto mandando una mail."],
	])
	_look(d, Color(0.9, 0.75, 0.64), Color(0.24, 0.42, 0.6), Color(0.2, 0.22, 0.3), Color(0.32, 0.2, 0.12), 0.97)
	return d


func ottavio() -> NpcDefinition:
	var d := definition(&"ottavio", "Ottavio Zanetti", 45, "Pastore. Taciturno, stralunato, imprevedibile. Parla con la capra Ginevra.",
		personality(20, 70, 30, 60, 55), &"casa_ottavio", H.KEY_UNDER_MAT, &"sotto_zerbino",
		{&"ernesto": Vector2(60, 70), &"rosa": Vector2(0, -30), &"don_livio": Vector2(20, 20), &"giulia": Vector2(40, 30)})
	d.needs = needs({&"socialita": &"sociability"})
	d.actions = common(&"casa_ottavio", [[21.0, 24.0], [0.0, 4.5]], [[4.5, 5.0], [18.0, 19.0]], [[7.0, 8.0], [12.5, 13.5], [19.0, 20.0]])
	d.actions.append_array([
		act(A, &"stalla", "Mungere e governare le bestie", &"estirpare", &"stalla", 1.5, 1.3, {&"scopo": 25.0}, [window(4.5, 9.0)], [[5.0, 7.0]]),
		act(A, &"pascolo", "Al pascolo con le capre", &"guardarsi_intorno", &"prato_capre", 3.0, 1.3, {&"scopo": 10.0, &"divertimento": 6.0}, [days(LUN_SAB), window(7.5, 18.0)], [[8.0, 17.0]]),
		act(A, &"ginevra", "Parlare con Ginevra", &"parlare", &"stalla", 1.0, 1.0, {&"socialita": 25.0, &"divertimento": 10.0}, [need_c(&"socialita")], [[19.5, 20.5]]),
		act(T, &"osteria", "Un bicchiere all'osteria", &"parlare", &"osteria", 1.0, 0.3, {&"socialita": 15.0, &"divertimento": 10.0}, [days([5]), window(18.0, 23.0)], [[19.0, 21.0]]),
		sunday_mass(1.0),
	])
	d.secrets = [secret(&"lampada", &"ottavio", "Sostiene che Ginevra gli dice delle cose, spesso vere. Ha trovato in miniera una lampada con un nome inciso e la tiene nascosta in stalla.")]
	d.phrase_book = phrases(&"ottavio", [
		["saluto", "Mh. Ginevra dice che lei è a posto. {saluto}."],
		["chiacchiera", "Le capre sanno quando cambia il tempo. E anche altre cose."],
		["chiacchiera", "..."],
		["occupato", "Shh. Le bestie."],
	])
	_look(d, Color(0.8, 0.62, 0.5), Color(0.45, 0.36, 0.22), Color(0.3, 0.3, 0.26), Color(0.15, 0.12, 0.1), 1.08)
	return d


func patch_ernesto(d: NpcDefinition) -> NpcDefinition:
	d.key_habit = H.ALWAYS_LOCKED
	d.spare_key_spot = &"cassapanca"
	d.pantry_start = 3
	var keep: Array[NpcAction] = []
	for a in d.actions:
		if a.id in [&"spesa", &"messa", &"pranzo_osteria"]:
			continue
		if a.id == &"dormire":
			a.target_place = &""
			a.target_tag = &"letto"
			a.owner_filter = NpcAction.OwnerFilter.OWN
		if a.id == &"mangiare":
			a.uses_pantry = true
			a.satisfies = {&"fame": 60.0}
			a.duration_hours = 0.75
		keep.append(a)
	var spesa := act(T, &"spesa", "Fare la spesa", &"parlare", &"", 0.5, 1.2, {&"socialita": 5.0}, [pantry_c(), window(8.0, 19.0)], [])
	spesa.target_tag = &"spesa"
	spesa.restocks_pantry = 4
	keep.append(spesa)
	keep.append(sunday_mass(1.0))
	keep.append(osteria_meal(0.6))
	d.actions = keep
	return d


static func _look(d: NpcDefinition, skin: Color, shirt: Color, pants: Color, hair: Color, h: float) -> void:
	d.skin_color = skin
	d.shirt_color = shirt
	d.pants_color = pants
	d.hair_color = hair
	d.height_scale = h

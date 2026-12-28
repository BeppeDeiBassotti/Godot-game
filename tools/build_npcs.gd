extends SceneTree
## Genera le schede degli abitanti (Rosa, Don Livio, Giulia, Ottavio e quelli della 0.7:
## Ines, Michele, Gigi, la Pina, Nino, il sindaco Aldo e la maestra Chiara) e aggiorna quella di Ernesto con le cose comuni (letto, dispensa,
## spesa, messa, chiavi, famiglia).
## Uso:  godot --headless --path . --script res://tools/build_npcs.gd
## Le schede si possono poi ritoccare nell'editor; rilanciare questo script le riscrive.

const A := preload("res://sim/actions/npc_action.gd")
const T := preload("res://sim/actions/talk_action.gd")
const H := Household.KeyHabit
const FERIALI: Array[int] = [0, 1, 2, 3, 4]
const LUN_SAB: Array[int] = [0, 1, 2, 3, 4, 5]
const DOMENICA: Array[int] = [6]
const GIOVEDI: Array[int] = [3]
## Le notti della miniera: tra martedì e mercoledì, tra sabato e domenica (dopo mezzanotte).
const NOTTI_MINIERA: Array[int] = [2, 6]
## Il lunedì: Don Livio pesa il pacco di Ernesto, Aldo (il primo del mese) lo porta via.
const LUNEDI: Array[int] = [0]
const MAR_DOM: Array[int] = [1, 2, 3, 4, 5, 6]
## I giorni in cui Ernesto si alza all'ora solita (gli altri ha fatto la notte in miniera).
const GIORNI_RIPOSATI: Array[int] = [0, 1, 3, 4, 5]
const TUTTI: Array[int] = []
const AUTUNNO: Array[StringName] = [&"autunno"]
## Il bisogno del bagno: [id, valore iniziale, punti persi per ora, peso nell'umore].
const BLADDER_NEED := [&"bagno", 80, 5.0, 0.6]
## Quanto riempiono la vescica bere e mangiare, in punti di "bagno" per ora d'azione.
const DRINK_FILLS := -60.0
const MEAL_FILLS := -12.0
## Come Ernesto vede i nuovi (la sua scheda è scritta a mano: qui si aggiunge solo questo).
const NEW_RELATIONS_ERNESTO := {&"ines": Vector2(60, 55), &"michele": Vector2(35, 20), &"gigi": Vector2(25, 30),
	&"pina": Vector2(20, 25), &"nino": Vector2(20, 15), &"aldo": Vector2(0, 10), &"chiara": Vector2(25, 25), &"ettore": Vector2(5, 15),
	&"toni": Vector2(40, 45), &"cuccurullo": Vector2(-5, 5), &"bill": Vector2(-5, -15)}
## Come gli altri vedono il sindaco e la maestra (N5). Il sindaco lo sopportano; la maestra
## piace a tutti, ai bambini di più.
const RELATIONS_N5 := {
	&"rosa": {&"aldo": Vector2(15, 10), &"chiara": Vector2(20, 15)},
	&"don_livio": {&"aldo": Vector2(15, 25), &"chiara": Vector2(35, 35)},
	&"giulia": {&"aldo": Vector2(-5, 5), &"chiara": Vector2(40, 30)},
	&"ottavio": {&"aldo": Vector2(-10, 5), &"chiara": Vector2(20, 20)},
	&"ines": {&"aldo": Vector2(10, 15), &"chiara": Vector2(35, 30)},
	&"michele": {&"aldo": Vector2(0, 0), &"chiara": Vector2(35, 30)},
	&"gigi": {&"aldo": Vector2(20, 15), &"chiara": Vector2(30, 20)},
	&"pina": {&"aldo": Vector2(15, 20), &"chiara": Vector2(30, 25)},
	&"nino": {&"aldo": Vector2(20, 20), &"chiara": Vector2(55, 50)},
}
## Come gli altri vedono il medico (N6): lo rispettano, un po' lo temono (le prognosi
## sono sempre nere); Don Livio ci litiga volentieri alle carte, i bambini hanno paura
## delle punture.
const RELATIONS_N6 := {
	&"rosa": {&"ettore": Vector2(20, 25)},
	&"don_livio": {&"ettore": Vector2(25, 30)},
	&"giulia": {&"ettore": Vector2(15, 20)},
	&"ottavio": {&"ettore": Vector2(10, 15)},
	&"ines": {&"ettore": Vector2(20, 30)},
	&"michele": {&"ettore": Vector2(0, 5)},
	&"gigi": {&"ettore": Vector2(20, 20)},
	&"pina": {&"ettore": Vector2(25, 25)},
	&"nino": {&"ettore": Vector2(-5, 10)},
	&"aldo": {&"ettore": Vector2(25, 30)},
	&"chiara": {&"ettore": Vector2(25, 25)},
}
## Come gli altri vedono il margaro (N7): uno che scende poco e parla meno. Ottavio fa lo
## stesso mestiere e se lo contendono, i pascoli: poca stima, ma rispetto. Michele lo
## incontra di notte nel bosco, e Tóni non lo dice a nessuno.
const RELATIONS_N7 := {
	&"rosa": {&"toni": Vector2(10, 15)},
	&"don_livio": {&"toni": Vector2(10, 15)},
	&"giulia": {&"toni": Vector2(20, 15)},
	&"ottavio": {&"toni": Vector2(-10, 25)},
	&"ines": {&"toni": Vector2(15, 20)},
	&"michele": {&"toni": Vector2(30, 35)},
	&"gigi": {&"toni": Vector2(10, 10)},
	&"pina": {&"toni": Vector2(20, 25)},
	&"nino": {&"toni": Vector2(25, 10)},
	&"aldo": {&"toni": Vector2(-5, 5)},
	&"chiara": {&"toni": Vector2(15, 10)},
	&"ettore": {&"toni": Vector2(0, 10)},
}
## Come gli altri vedono l'appuntato (N8): un forestiero in divisa, mandato quassù. Lo
## salutano con rispetto e gli dicono poco; Nino è affascinato dalla divisa, Michele lo
## scansa, Tóni (con le piante dietro il recinto) lo tiene alla larga, il sindaco lo sopporta.
const RELATIONS_N8 := {
	&"rosa": {&"cuccurullo": Vector2(15, 15)},
	&"don_livio": {&"cuccurullo": Vector2(15, 25)},
	&"giulia": {&"cuccurullo": Vector2(5, 5)},
	&"ottavio": {&"cuccurullo": Vector2(-5, 10)},
	&"ines": {&"cuccurullo": Vector2(15, 20)},
	&"michele": {&"cuccurullo": Vector2(-5, 0)},
	&"gigi": {&"cuccurullo": Vector2(10, 15)},
	&"pina": {&"cuccurullo": Vector2(20, 20)},
	&"nino": {&"cuccurullo": Vector2(35, 25)},
	&"aldo": {&"cuccurullo": Vector2(0, 10)},
	&"chiara": {&"cuccurullo": Vector2(15, 15)},
	&"ettore": {&"cuccurullo": Vector2(15, 20)},
	&"toni": {&"cuccurullo": Vector2(-10, 0)},
}
## Come gli altri vedono Bill (N9): uno che dorme alla fermata e chiede spiccioli. Poca
## stima e ancora meno fiducia, ma non rancore (sopra MindMemory.GRUDGE: i rancori se li
## guadagna da solo). Don Livio ci tiene, Tóni lo lascia stare, i bambini lo trovano
## buffo; la Pina e l'appuntato lo tengono d'occhio. Il sindaco non lo guarda nemmeno.
const RELATIONS_N9 := {
	&"rosa": {&"bill": Vector2(0, -15)},
	&"don_livio": {&"bill": Vector2(30, 5)},
	&"giulia": {&"bill": Vector2(5, -10)},
	&"ottavio": {&"bill": Vector2(10, 0)},
	&"ines": {&"bill": Vector2(-8, -20)},
	&"michele": {&"bill": Vector2(5, 0)},
	&"gigi": {&"bill": Vector2(10, -10)},
	&"pina": {&"bill": Vector2(-10, -30)},
	&"nino": {&"bill": Vector2(15, -5)},
	&"aldo": {&"bill": Vector2(-12, -25)},
	&"chiara": {&"bill": Vector2(5, -10)},
	&"ettore": {&"bill": Vector2(0, -15)},
	&"toni": {&"bill": Vector2(15, 5)},
	&"cuccurullo": {&"bill": Vector2(-10, -30)},
}
## Chi detesta chi dall'inizio (richiesta dell'utente del 22/12/2026): [affetto e fiducia,
## come lo porta]. Sotto Loathing.DETESTS; "palese" = lo sa tutto il paese, "nascosto" =
## in faccia è cortese e ne parla male alle spalle (sim/social/loathing.gd). I motivi
## vengono dalla bibbia dei personaggi: i due pastori che si contendono i pascoli; Bill
## cacciato di casa dal sindaco; Ernesto che non sopporta "uno che non ha mai sudato";
## il prete e il sindaco, soci che si disprezzano; Rosa e la maestra "troppo brava";
## la Pina che a Gigi non perdona Bruno. Vale più delle tabelle sopra.
const DETESTA := {
	&"ottavio": {&"toni": [Vector2(-55, 10), Loathing.MODE_OPEN]},
	&"toni": {&"ottavio": [Vector2(-50, 5), Loathing.MODE_OPEN]},
	&"ernesto": {&"aldo": [Vector2(-50, 10), Loathing.MODE_OPEN]},
	&"bill": {&"aldo": [Vector2(-60, -30), Loathing.MODE_OPEN]},
	&"aldo": {&"bill": [Vector2(-55, -40), Loathing.MODE_OPEN], &"don_livio": [Vector2(-50, 15), Loathing.MODE_HIDDEN]},
	&"don_livio": {&"aldo": [Vector2(-50, 20), Loathing.MODE_HIDDEN]},
	&"rosa": {&"chiara": [Vector2(-50, 5), Loathing.MODE_HIDDEN]},
	&"pina": {&"gigi": [Vector2(-55, 10), Loathing.MODE_HIDDEN]},
}
## Quello che Bill ha addosso all'inizio, e quanta roba gli porta quello della corriera
## (ogni giorno tranne la domenica) finché non ne ha BILL_STASH. Le tasche tengono 12 cose.
const BILL_METH := 5
const BILL_COCA := 1
const BILL_CANNE := 2
const BILL_DELIVERY := 5
const BILL_STASH := 7
## Quello che l'appuntato ha addosso all'inizio: sigarette e due dosi dall'armadio dei reperti.
const SIGARETTE_ON_HIM := 6
const COCA_ON_HIM := 2
## Le canne che Tóni ha addosso all'inizio (le altre nella credenza della baita).
const CANNE_ON_HIM := 3
## Come gli altri vedono la Pina e Nino (N4): affetto, fiducia. Gigi a Nino vuole un bene
## che non si spiega (è suo figlio, e non lo sa nessuno tranne la Pina); Michele lo scansa.
const RELATIONS_N4 := {
	&"rosa": {&"pina": Vector2(30, 15), &"nino": Vector2(25, 20)},
	&"don_livio": {&"pina": Vector2(25, 30), &"nino": Vector2(30, 30)},
	&"giulia": {&"pina": Vector2(25, 15), &"nino": Vector2(30, 20)},
	&"ottavio": {&"pina": Vector2(15, 20), &"nino": Vector2(35, 30)},
	&"ines": {&"pina": Vector2(30, 25), &"nino": Vector2(35, 30)},
	&"michele": {&"pina": Vector2(10, 5), &"nino": Vector2(5, 10)},
	&"gigi": {&"pina": Vector2(30, 40), &"nino": Vector2(60, 45)},
}
## Le sere del grappino di Ernesto (martedì e sabato) e le bottiglie che ha addosso.
const MARTEDI: Array[int] = [1]
## Le notti in cui Giulia non dorme e sta in piazza (scena "La bicicletta").
const NOTTI_GIULIA: Array[int] = [1, 4]
const GRAPPA_DAYS: Array[int] = [1, 5]
const GRAPPA_ON_HIM := 4
## Pranzo e cena valgono a casa o all'osteria (e al sacco, per chi ce l'ha).
const PASTO: Array[StringName] = [&"pranzo_osteria", &"pranzo_sacco"]

## Argomenti e giochi preferiti (Interests, sim/character/interests.gd): [gli piacciono,
## non li sopporta]. Si aggiungono ai gusti scritti nelle schede. Chi gioca a carte il
## giovedì non detesta le carte, chi cucina non detesta la cucina (i gusti pesano anche
## sulle attività).
const INTERESTS := {
	&"ernesto": [[&"carte", &"funghi", &"vecchi_tempi"], [&"libri"]],
	&"rosa": [[&"tombola", &"cucina"], [&"scacchi"]],
	&"don_livio": [[&"scacchi", &"libri"], []],  # le carte le detesta già
	&"giulia": [[&"fotografia", &"montagna", &"carte"], [&"tombola"]],
	&"ottavio": [[&"bestie", &"bocce"], [&"libri"]],
	&"ines": [[&"cucina", &"dama"], [&"bocce"]],
	&"michele": [[&"scacchi", &"libri"], [&"tombola"]],
	&"gigi": [[&"carte", &"vecchi_tempi"], [&"libri"]],
	&"pina": [[&"tombola", &"cucina"], [&"montagna"]],
	&"nino": [[&"bocce", &"bestie"], [&"libri"]],
	&"aldo": [[&"scacchi", &"vino"], [&"bestie"]],
	&"chiara": [[&"libri", &"dama", &"funghi"], [&"vino"]],
	&"ettore": [[&"dama", &"funghi"], [&"bocce"]],
	&"toni": [[&"bestie", &"montagna", &"carte"], [&"fotografia"]],
	&"cuccurullo": [[&"cucina", &"bocce"], [&"montagna"]],
	&"bill": [[&"carte", &"vecchi_tempi"], [&"bestie"]],
}
## Il gioco che qualcuno ha in casa (in tasca, per ora: lo può regalare o vendere).
const GAME_ITEMS := {&"gigi": &"mazzo_carte", &"don_livio": &"scacchiera", &"chiara": &"dama", &"ottavio": &"bocce"}


func _init() -> void:
	for def: NpcDefinition in [rosa(), don_livio(), giulia(), ottavio(), ines(), michele(), gigi(), pina(), nino(), aldo(), chiara(), ettore(), toni(), cuccurullo(), bill()]:
		for table: Dictionary in [RELATIONS_N4, RELATIONS_N5, RELATIONS_N6, RELATIONS_N7, RELATIONS_N8, RELATIONS_N9]:
			for other: StringName in table.get(def.id, {}):
				def.initial_relationships[other] = table[def.id][other]
		add_loathing(def)
		add_interests(def)
		add_leisure(def)
		add_scene_life(def)
		add_daily_sense(def)
		_check(ResourceSaver.save(def, "res://data/npcs/%s.tres" % def.id), def.id)
	_check(ResourceSaver.save(add_daily_sense(add_scene_life(add_leisure(add_interests(patch_ernesto(load("res://data/npcs/ernesto.tres")))))), "res://data/npcs/ernesto.tres"), &"ernesto")
	for id: StringName in ASPETTI:
		var path := "res://data/npcs/%s.tres" % id
		_check(ResourceSaver.save(patch_aspetto(load(path)), path), id)
	for id: StringName in TEMPRA:
		var path := "res://data/npcs/%s.tres" % id
		_check(ResourceSaver.save(patch_tempra(load(path)), path), id)
	# paure, panico, regali e desideri (dalla bibbia dei personaggi)
	var indole: GDScript = load("res://tools/caratteri/indole.gd")
	for id: StringName in indole.get_script_constant_map()["INDOLE"]:
		var path := "res://data/npcs/%s.tres" % id
		var def: NpcDefinition = load(path)
		indole.call(&"apply", def.personality, id)
		_check(ResourceSaver.save(def, path), id)
	# il guardaroba: i capi veri di ognuno (tools/abiti/guardaroba.gd, ClothingRules)
	var wardrobe: RefCounted = load("res://tools/abiti/guardaroba.gd").new()
	var index := 0
	for id: StringName in ASPETTI:
		var path := "res://data/npcs/%s.tres" % id
		var def: NpcDefinition = load(path)
		wardrobe.call(&"build", def, index)
		index += 1
		_check(ResourceSaver.save(def, path), id)
	wardrobe.call(&"save_all")
	# le stesse attività, per i mobili di casa del giocatore (docs/ARCHITETTURA.md, R3)
	DirAccess.make_dir_recursive_absolute("res://data/attivita")
	for a: NpcAction in player_activities():
		_check(ResourceSaver.save(a, "res://data/attivita/%s.tres" % a.id), a.id)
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


## Vale solo se il giro della roba è (true) o non è (false) rotto: vedi DrugSupply.
static func supply(broken: bool) -> SupplyConsideration:
	var c := SupplyConsideration.new()
	c.broken = broken
	return c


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


## Come act(), ma l'azione si fa a una postazione (world/postazione.gd) di quel tipo.
## Come act(), ma l'azione si fa con una bestia con un nome: morta lei, non si fa più.
static func with_animal(a: NpcAction, animal: StringName) -> NpcAction:
	a.needs_animal = animal
	return a


static func at_station(a: NpcAction, station: StringName) -> NpcAction:
	a.station = station
	return a


## Un impegno dell'agenda: commit(&"messa", "Messa", &"messa", 10.0, 1.0, 0.8, DOMENICA).
static func commit(id: StringName, label: String, action: StringName, start: float, dur: float, importance: float, on_days: Array[int] = TUTTI, tolerance: float = 0.5, alternatives: Array[StringName] = []) -> Commitment:
	return Commitment.create(id, label, action, start, dur, importance, on_days, tolerance, alternatives)


## Rende nascosto un impegno (scheda 18): appartiene al segreto `secret` e, a chi chiede,
## l'abitante dice di fare `cover` (un'altra sua azione). Regole in CovertRules.
static func covert(c: Commitment, secret: StringName, cover: StringName) -> Commitment:
	c.covert_secret = secret
	c.cover_action = cover
	return c


## "A letto alle 22": chiama verso il letto, e far tardi pesa un po' sull'umore.
static func bedtime(hour: float, on_days: Array[int] = TUTTI) -> Commitment:
	return commit(&"letto", "A letto", &"dormire", hour, 6.0, 0.4, on_days, 1.5)


## Un passo di un obiettivo: step("Far legna nel bosco", &"bosco", 2.0, 10.5, 19.0).
static func step(label: String, action: StringName, total_hours: float, from_hour: float = 8.0, to_hour: float = 19.0, session: float = 1.5) -> GoalStep:
	return GoalStep.create(label, action, total_hours, from_hour, to_hour, session)


## Il passo ha bisogno di `count` oggetti `item` addosso; finito il passo li consuma.
## Se mancano fa `fallback` (di solito: andarseli a procurare).
static func needing(s: GoalStep, item: StringName, count: int, fallback: GoalStep = null) -> GoalStep:
	s.needs_item = item
	s.needs_count = count
	s.uses_up = true
	s.fallback = fallback
	return s


## Finito il passo, l'NPC si ritrova in tasca `count` oggetti di tipo `item`.
static func giving(s: GoalStep, item: StringName, count: int = 1) -> GoalStep:
	s.gives_item = load("res://data/items/%s.tres" % item)
	s.gives_count = count
	return s


## Il passo si fa solo in questi giorni (0 = lunedì).
static func only_on(s: GoalStep, d: Array[int]) -> GoalStep:
	s.days = d
	return s


## Il passo si fa al massimo una volta al giorno (tre ore = tre giorni di fila).
static func _daily(s: GoalStep) -> GoalStep:
	s.once_a_day = true
	return s


## Un obiettivo che nasce da solo quando valgono le condizioni scritte in `when`
## (campi di GoalDefinition: seasons, min_trait, remembers_verb, sees_sad_below,
## daily_chance, cooldown_days, once, about_mood...). Vedi GoalTriggers.
static func auto_goal(id: StringName, label: String, steps: Array[GoalStep], deadline_days: int, importance: float, when: Dictionary) -> GoalDefinition:
	var g := GoalDefinition.create(id, label, steps, deadline_days, importance)
	g.auto = true
	for key: String in when:
		g.set(key, when[key])
	return g


## Quello che ogni abitante fa per via dei rapporti: le visite che nascono dalle sue
## intenzioni sociali (docs/schede/08_intenzioni_sociali.md). Ricambia chi gli è stato
## vicino (Intention.THANK) e, se è impulsivo, va a dirne quattro a chi non sopporta
## (Intention.TELL_OFF). Il luogo della visita lo dice la voce d'agenda (casa dell'altro).
static func social(d: NpcDefinition) -> void:
	d.actions.append(act(T, &"visita", "Passare a trovare qualcuno", &"parlare", &"", 0.75, 0.0, {&"socialita": 15.0, &"scopo": 8.0}, [], []))
	# Solo su invito (SocialIntentions.invite mette l'impegno in agenda): da sola vale zero.
	d.actions.append(act(T, SocialIntentions.DATE_ACTION, "Un bicchiere in compagnia", &"bere_seduto", &"osteria", 1.0, 0.0, {&"socialita": 25.0, &"divertimento": 15.0, &"sete": 10.0, &"bagno": -15.0}, [], []))
	var thanks := _daily(step("Passare da {chi}", &"visita", 0.75, 15.0, 19.0, 0.75))
	thanks.at_about_home = true
	d.goals.append(auto_goal(&"ricambiare", "Ricambiare {chi}", [thanks], 4, 0.5,
		{"intention": Intention.THANK, "cooldown_days": 7, "reward_mood": 8.0, "fail_mood": -4.0}))
	var row := _daily(step("Dirne quattro a {chi}", &"visita", 0.5, 10.0, 19.0, 0.5))
	row.at_about_home = true
	d.goals.append(auto_goal(&"dirlo_in_faccia", "Dirlo in faccia a {chi}", [row], 3, 0.6,
		{"intention": Intention.TELL_OFF, "cooldown_days": 5, "reward_mood": 6.0, "fail_mood": -4.0}))
	var hand := _daily(step("Portare a {chi} quello che gli manca", &"visita", 0.5, 9.0, 19.0, 0.5))
	hand.at_about_home = true
	d.goals.append(auto_goal(&"dare_una_mano", "Dare una mano a {chi}", [hand], 3, 0.5,
		{"intention": Intention.HELP, "cooldown_days": 5, "reward_mood": 10.0, "fail_mood": -3.0}))
	var peace := _daily(step("Chiarirsi con {chi}", &"visita", 0.5, 10.0, 19.0, 0.5))
	peace.at_about_home = true
	d.goals.append(auto_goal(&"fare_pace", "Fare pace con {chi}", [peace], 4, 0.55,
		{"intention": Intention.MAKE_PEACE, "cooldown_days": 5, "reward_mood": 10.0, "fail_mood": -5.0}))
	# Il dispetto: passa da casa dell'altro e, se non c'è, gli porta via qualcosa (NpcTheft).
	var grab := _daily(step("Passare da {chi} di nascosto", &"visita", 0.5, 9.0, 18.0, 0.5))
	grab.at_about_home = true
	d.goals.append(auto_goal(&"dispetto", "Fare un dispetto a {chi}", [grab], 3, 0.45,
		{"intention": Intention.SPITE, "cooldown_days": 7, "reward_mood": 4.0, "fail_mood": -2.0}))


## Un favore che il giocatore può chiedere: se l'NPC dice di sì diventa un suo
## obiettivo, e quello che dà l'ultimo passo lo tiene da parte per il giocatore.
static func favour(id: StringName, label: String, ask: String, steps: Array[GoalStep], deadline_days: int, min_rapport: float = 8.0) -> GoalDefinition:
	var g := GoalDefinition.create(id, label, steps, deadline_days, 0.4)
	g.ask_text = ask
	g.min_rapport = min_rapport
	g.reward_mood = 6.0
	g.fail_mood = -8.0
	return g


## Come goal(), ma rinasce da solo ogni settimana in quel giorno (0 = lunedì).
static func weekly_goal(id: StringName, label: String, steps: Array[GoalStep], weekday: int, deadline_days: int, importance: float) -> GoalDefinition:
	var g := GoalDefinition.create(id, label, steps, deadline_days, importance)
	g.repeat_weekday = weekday
	return g


## Un obiettivo a medio termine che l'NPC si dà da solo all'inizio (inneschi veri: PR O3).
static func goal(id: StringName, label: String, steps: Array[GoalStep], deadline_days: int, importance: float) -> GoalDefinition:
	var g := GoalDefinition.create(id, label, steps, deadline_days, importance)
	g.starts_active = true
	return g


## La partita a carte del giovedì sera all'osteria.
static func cards() -> NpcAction:
	return at_station(act(T, &"carte", "Partita a carte all'osteria", &"giocare_carte", &"osteria", 1.5, 0.4, {&"socialita": 20.0, &"divertimento": 30.0}, [days(GIOVEDI), window(20.5, 23.5)], [[21.0, 22.5]]), &"carte")


static func needs(personality_axes := {}) -> Array[Need]:
	var list: Array[Need] = []
	for row: Array in [[&"fame", 70, 4.0, 1.2], [&"sete", 75, 6.0, 1.2], [&"energia", 95, 3.0, 1.0], [&"igiene", 60, 2.5, 0.8],
			[&"socialita", 60, 3.0, 0.8], [&"divertimento", 60, 3.0, 0.8], [&"scopo", 50, 5.0, 1.0], BLADDER_NEED]:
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


## Tratti, valori e gusti (vedi CharacterTraits e docs/schede/10_facce_e_carattere.md).
static func character(p: Personality, traits: Array[StringName], values: Dictionary, likes: Array[StringName], dislikes: Array[StringName] = []) -> Personality:
	p.traits = traits
	p.values = values
	p.likes = likes
	p.dislikes = dislikes
	return p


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
	var mangiare := act(A, &"mangiare", "Mangiare a casa", &"mangiare_seduto", home, 0.75, 1.0, {&"fame": 60.0, &"bagno": MEAL_FILLS}, [need_c(&"fame")], meals)
	mangiare.uses_pantry = true
	var spesa := act(T, &"spesa", "Fare la spesa", &"parlare", &"", 0.5, 1.2, {&"socialita": 10.0}, [pantry_c(), window(8.0, 19.0)], [])
	spesa.target_tag = &"spesa"
	spesa.restocks_pantry = 4
	return [
		sleep_action(sleep), drink_action(), mangiare, spesa,
		wash_action(home, wash),
		act(A, &"riposare", "Stare seduto", &"seduto", &"", 0.5, 0.1, {&"energia": 2.0}, [], []),
		osteria_meal(0.6),
		toilet_action(),
	]


## Dormire nel proprio letto (sleep = fasce orarie).
static func sleep_action(sleep: Array) -> NpcAction:
	var dormire := act(A, &"dormire", "Dormire", &"dormire", &"", 7.0, 1.0, {&"energia": 14.0}, [need_c(&"energia", true)], sleep)
	dormire.target_tag = &"letto"
	dormire.owner_filter = NpcAction.OwnerFilter.OWN
	dormire.interruptible = false
	dormire.considerations.append(window(19.0, 10.0))  # di giorno niente letto: al massimo una sedia
	return dormire


## Bere alla fonte aperta più vicina (meglio quella di casa): riempie anche la vescica.
static func drink_action() -> NpcAction:
	var bere := act(A, &"bere", "Bere", &"bere", &"", 0.25, 1.5, {&"sete": 300.0, &"bagno": DRINK_FILLS}, [need_c(&"sete")], [])
	bere.target_tag = &"acqua"
	return bere


## Bere per chi crolla a letto a ora fissa e non quando è stanco (Bill): la sete deve
## vincere sul sacco a pelo, altrimenti si addormenta con la gola secca.
static func thirsty_drink() -> NpcAction:
	var bere := drink_action()
	bere.base_weight = 3.0
	return bere


static func wash_action(home: StringName, wash: Array) -> NpcAction:
	return at_station(act(A, &"lavarsi", "Lavarsi", &"lavarsi", home, 0.5, 1.0, {&"igiene": 100.0}, [need_c(&"igiene")], wash), &"lavarsi")


## Andare in bagno: il gabinetto di casa, oppure quello dell'osteria se è aperta e più
## vicina (luoghi col tag "bagno", postazione "gabinetto"). Ci si va solo quando scappa.
static func toilet_action() -> NpcAction:
	var c := need_c(&"bagno")
	c.curve = Curve.new()
	c.curve.add_point(Vector2(0.0, 0.0))
	c.curve.add_point(Vector2(0.45, 0.0))  # finché si tiene, non ci pensa
	c.curve.add_point(Vector2(0.7, 0.4))
	c.curve.add_point(Vector2(0.85, 0.9))
	c.curve.add_point(Vector2(1.0, 1.0))
	var a := at_station(act(A, &"gabinetto", "Andare in bagno", &"seduto", &"", 0.15, 1.4, {&"bagno": 700.0}, [c], []), &"gabinetto")
	a.target_tag = &"bagno"
	a.home_preference = 0.3  # il gabinetto di casa, se appena si può (non la latrina d'altri a mezzanotte)
	return a


## Le attività dei mobili di casa del giocatore: le stesse degli abitanti.
## Il rubinetto arrugginito fa bere e sciacquarsi, il secchio fa da gabinetto.
static func player_activities() -> Array[NpcAction]:
	var sciacquarsi := act(A, &"sciacquarsi", "Sciacquarsi", &"lavarsi", &"", 0.25, 1.0, {&"igiene": 160.0}, [], [])
	return [sleep_action([]), drink_action(), sciacquarsi, toilet_action()]


## Se la dispensa è vuota (o è lontano da casa) si mangia un piatto all'osteria.
static func osteria_meal(base: float) -> NpcAction:
	return act(T, &"pranzo_osteria", "Mangiare all'osteria", &"mangiare_seduto", &"osteria", 0.75, base, {&"fame": 60.0, &"bagno": MEAL_FILLS}, [need_c(&"fame"), window(11.0, 23.0)], [[12.5, 14.5], [19.5, 21.0]])


static func sunday_mass(base: float) -> NpcAction:
	return act(T, &"messa", "Messa della domenica", &"seduto", &"chiesa", 1.0, base, {&"socialita": 12.0, &"scopo": 8.0}, [days(DOMENICA), window(9.75, 11.25)], [[10.0, 11.0]])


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
		character(personality(90, 55, 85, 50, 45), [&"caloroso", &"pettegolo", &"calcolatore", &"orgoglioso", &"vanitoso"],
			{&"soldi": 80.0, &"comunita": 65.0, &"lavoro": 65.0, &"verita": 25.0}, [&"osteria", &"cucinare", &"servire"], [&"bosco"]), &"casa_rosa", H.OPEN_BY_DAY, &"cassetto_credenza",
		{&"ernesto": Vector2(30, 20), &"don_livio": Vector2(10, 30), &"giulia": Vector2(40, 10), &"ottavio": Vector2(-10, 20),
			&"gigi": Vector2(45, 35), &"ines": Vector2(35, 25), &"michele": Vector2(15, 10)})
	d.family = {&"gigi": &"marito"}
	d.needs = needs({&"socialita": &"sociability"})
	d.actions = common(&"casa_rosa", [[23.5, 24.0], [0.0, 7.0]], [[7.0, 8.0]], [[7.5, 8.5]])
	d.actions[-1].base_weight = 1.0  # l'ostessa mangia al bancone
	d.actions.append_array([
		at_station(act(T, &"posta", "Ritirare i pacchi dell'osteria alla corriera", &"guardarsi_intorno", &"fermata", 0.75, 1.0, {&"scopo": 15.0, &"socialita": 5.0}, [days(LUN_SAB), window(8.75, 10.5)], [[9.0, 10.0]]), &"posta"),
		at_station(act(A, &"cucinare", "Cucinare per l'osteria", &"cucinare", &"osteria", 1.0, 0.8, {&"scopo": 20.0}, [window(9.5, 12.0)], [[10.0, 11.0]]), &"cucina"),
		at_station(act(T, &"servire", "Servire all'osteria", &"servire", &"osteria", 1.0, 1.2, {&"scopo": 15.0, &"socialita": 15.0, &"divertimento": 10.0, &"sete": 6.0}, [window(10.0, 24.0)], [[11.0, 14.5], [17.5, 23.5]]), &"dietro_banco"),
		sunday_mass(1.0),
		# solo per l'obiettivo della cena del sabato: da sola non le viene voglia (peso 0)
		at_station(act(A, &"provviste", "Ritirare le provviste alla corriera", &"guardarsi_intorno", &"fermata", 0.75, 0.0, {&"scopo": 10.0}, [], []), &"posta"),
	])
	var spesa_cena := giving(step("Provviste per la cena", &"provviste", 0.75, 14.75, 17.5, 0.75), &"carne_cruda", 1)
	d.goals = [weekly_goal(&"cena_sabato", "Cena speciale del sabato", [
		only_on(giving(step("Provviste per la cena", &"provviste", 0.75, 14.75, 17.5, 0.75), &"carne_cruda", 1), [4]),
		only_on(needing(step("Cucinare lo spezzatino", &"cucinare", 1.0, 14.75, 17.5, 1.0), &"carne_cruda", 1, spesa_cena), [5]),
	], 4, 1, 0.5)]
	d.favours = [favour(&"favore_provviste", "Provviste per il forestiero", "Mi farebbe arrivare due patate con la corriera?", [
		giving(step("Ritirare le patate per il forestiero", &"provviste", 0.75, 14.75, 17.5, 0.75), &"patata", 2),
	], 4)]
	d.schedule = [
		commit(&"posta", "Pacchi alla corriera", &"posta", 9.0, 0.6, 0.5, LUN_SAB),
		commit(&"cucina", "Cucinare per l'osteria", &"cucinare", 10.0, 0.9, 0.5, LUN_SAB),
		commit(&"messa", "Messa", &"messa", 10.0, 1.0, 0.5, DOMENICA),
		commit(&"servizio_pranzo", "Servire il pranzo", &"servire", 11.25, 3.0, 0.8, TUTTI, 0.75),
		commit(&"servizio_sera", "Servire la sera", &"servire", 18.0, 4.0, 0.8, TUTTI, 0.75),
		bedtime(23.25),
	]
	d.workplaces = {&"osteria": "ostessa"}  # lì è l'ostessa; fuori è una vicina (RoleRules)
	d.starting_items.append(load("res://data/items/chiave_osteria.tres"))  # apre e chiude la bottega (ShopRules)
	d.life_goal = "Vendere l'osteria e andarsene al mare prima di diventare vecchia"
	d.phrase_book = phrases(&"rosa", [
		["chiacchiera", "Qui all'osteria passa tutto il paese. Tutto, eh."],
		["chiacchiera", "La posta è arrivata. Niente per <<lei|te>>, mi pare. Mi pare."],
	])
	_look(d, Color(0.92, 0.74, 0.62), Color(0.62, 0.2, 0.22), Color(0.25, 0.22, 0.28), Color(0.55, 0.52, 0.5), 0.95)
	social(d)
	return d


func don_livio() -> NpcDefinition:
	var d := definition(&"don_livio", "Don Livio Ferrari", 66, "Parroco. Gentile, ansioso, ambiguo. Custode delle confessioni.",
		character(personality(60, 65, 50, 20, 60), [&"gentile", &"ansioso", &"ambiguo", &"brillante"],
			{&"comunita": 85.0, &"fede": 35.0, &"soldi": 25.0, &"verita": 45.0}, [&"breviario", &"orto_canonica"], [&"carte"]), &"casa_don_livio", H.OPEN_BY_DAY, &"cassetto",
		{&"ernesto": Vector2(50, 40), &"rosa": Vector2(20, -20), &"giulia": Vector2(30, 30), &"ottavio": Vector2(40, 50),
			&"ines": Vector2(35, 40), &"michele": Vector2(25, 20), &"gigi": Vector2(20, 10)})
	d.needs = needs({&"socialita": &"sociability"})
	d.actions = common(&"casa_don_livio", [[22.0, 24.0], [0.0, 5.5]], [[6.0, 6.5]], [[6.25, 6.9], [12.0, 13.0], [19.5, 20.5]])
	var visite := act(T, &"visite", "Visita alle case", &"parlare", &"", 1.0, 1.0, {&"scopo": 15.0, &"socialita": 15.0}, [days(LUN_SAB), window(15.0, 18.5)], [[16.0, 17.5]])
	visite.target_tag = &"casa"
	visite.owner_filter = NpcAction.OwnerFilter.OTHERS
	d.actions.append_array([
		at_station(act(A, &"messa_mattina", "Messa del mattino", &"celebrare", &"chiesa", 1.0, 1.2, {&"scopo": 25.0}, [days(LUN_SAB), window(6.5, 9.0)], [[7.0, 8.0]]), &"altare"),
		visite,
		# se in casa non c'è nessuno, la gente la va a cercare dov'è: in piazza
		act(T, &"visite_piazza", "Due parole con chi passa in piazza", &"parlare", &"piazzetta", 1.0, 0.0, {&"scopo": 12.0, &"socialita": 12.0}, [], []),
		at_station(act(A, &"canonica", "Leggere il breviario", &"leggere", &"casa_don_livio", 2.0, 1.0, {&"scopo": 10.0, &"divertimento": 12.0}, [need_c(&"scopo")], [[14.0, 16.5]]), &"leggere"),
		at_station(act(A, &"orto_canonica", "Curare l'orto della canonica", &"zappare", &"casa_don_livio", 1.0, 0.5, {&"scopo": 12.0, &"divertimento": 8.0}, [need_c(&"scopo"), window(8.0, 18.5)], [[10.0, 11.5]]), &"zappare"),
		at_station(act(A, &"campana", "Suonare la campana", &"suonare_campana", &"chiesa", 0.4, 1.0, {&"scopo": 10.0}, [window(18.0, 20.0)], [[18.5, 19.5]]), &"campana"),
		weigh_packets(),
		at_station(act(T, &"messa", "Celebrare la messa", &"celebrare", &"chiesa", 1.5, 3.0, {&"scopo": 30.0, &"socialita": 10.0}, [days(DOMENICA), window(9.75, 11.75)], [[10.0, 11.5]]), &"altare"),
		cards(),
		act(T, &"osteria", "Briscola all'osteria", &"parlare", &"osteria", 1.0, 0.6, {&"socialita": 15.0, &"divertimento": 25.0}, [need_c(&"socialita"), window(11.0, 24.0)], [[20.5, 22.0]]),
	])
	# per l'obiettivo "stare vicino a chi sta male": il luogo lo dice la voce d'agenda
	d.actions.append(act(T, &"visita_conforto", "Far visita a chi sta male", &"parlare", &"", 0.75, 0.0, {&"scopo": 20.0, &"socialita": 10.0}, [], []))
	var conforto := _daily(step("Passare da {chi}", &"visita_conforto", 1.5, 15.0, 18.75, 0.75))
	conforto.at_about_home = true
	d.goals = [auto_goal(&"stare_vicino", "Stare vicino a {chi}", [conforto], 4, 0.6,
		{"sees_sad_below": 45.0, "cooldown_days": 4, "about_mood": 10.0, "reward_mood": 10.0})]
	# Bill (N9): ogni mercoledì, quando Bill si alza (tardi), va a parlargli sotto la tettoia
	d.actions.append(act(T, &"visita_bill", "Parlare a Bill, sotto la sua tettoia", &"parlare", &"riparo_bill", 0.75, 0.0, {&"scopo": 20.0, &"socialita": 8.0}, [], []))
	var salvare := weekly_goal(&"salvare_bill", "Rimettere Bill sulla buona strada", [step("Parlare a Bill sotto la sua tettoia", &"visita_bill", 0.75, 11.0, 12.5, 0.75)], 2, 2, 0.5)
	salvare.reward_mood = 6.0
	salvare.fail_mood = -3.0
	d.goals.append(salvare)
	d.favours = [favour(&"favore_cipolle", "Cipolle per il forestiero", "Avrebbe due cipolle dell'orto della canonica?", [
		giving(step("Cavare due cipolle per il forestiero", &"orto_canonica", 1.0, 8.5, 18.0, 1.0), &"cipolla", 2),
	], 4)]
	d.schedule = [
		commit(&"colazione", "Colazione", &"mangiare", 6.4, 0.4, 0.3, TUTTI, 0.4),
		commit(&"messa_mattina", "Messa del mattino", &"messa_mattina", 7.0, 1.0, 0.9, LUN_SAB),
		commit(&"orto", "Orto della canonica", &"orto_canonica", 10.0, 1.5, 0.4, LUN_SAB, 0.75),
		commit(&"messa", "Messa della domenica", &"messa", 10.0, 1.5, 1.0, DOMENICA, 0.25),
		commit(&"pranzo", "Pranzo", &"mangiare", 12.5, 0.6, 0.4, TUTTI, 1.0, PASTO),
		commit(&"breviario", "Breviario", &"canonica", 14.25, 1.5, 0.4, TUTTI, 1.0),
		# di pomeriggio qualcuno in casa si trova: Ernesto al banco da intaglio, Rosa in pausa
		commit(&"visite", "Visite alle case", &"visite", 16.25, 0.9, 0.5, LUN_SAB, 1.25, [&"visite_piazza"]),
		commit(&"campana", "Campana della sera", &"campana", 19.0, 0.3, 0.8),
		commit(&"carte", "Carte all'osteria", &"carte", 21.0, 1.25, 0.7, GIOVEDI),
		# il lunedì notte, in sacrestia, pesa e insacchetta il pacco che Ernesto gli ha
		# portato all'alba "con le uova" (docs/storia/segreti.md, sez. 1); a chi chiede
		# stava leggendo il breviario. Poi a letto più tardi del solito.
		covert(commit(&"sacrestia", "Il breviario in chiesa", &"pesare_bustine", 22.5, 1.0, 0.9, LUNEDI, 1.0), &"miniera", &"canonica"),
		bedtime(22.25, MAR_DOM),
		bedtime(23.5, LUNEDI),
	]
	d.short_name = "Don Livio"  # non "Don" e basta (NpcMind.first_name())
	d.workplaces = {&"chiesa": "parroco"}
	d.life_goal = "Salvare un ragazzo che si sta perdendo, e che la mamma sia fiera di lui fino all'ultimo"
	d.phrase_book = phrases(&"don_livio", [
		["chiacchiera", "La messa del mattino? Vengono in pochi. A volte nessuno. Il Signore ascolta lo stesso, dicono."],
		["chiacchiera", "La campana stanotte... no, non ero io. Cioè, sì. Lasci stare."],
	])
	_look(d, Color(0.86, 0.7, 0.6), Color(0.1, 0.1, 0.12), Color(0.1, 0.1, 0.12), Color(0.85, 0.85, 0.85), 1.02)
	social(d)
	return d


func giulia() -> NpcDefinition:
	var d := definition(&"giulia", "Giulia Moretti", 31, "Tornata da Milano. Brillante, inquieta, idealista. Indaga sulla miniera.",
		character(personality(55, 40, 90, 70, 75), [&"brillante", &"inquieto", &"idealista"],
			{&"verita": 90.0, &"famiglia": 70.0, &"lavoro": 70.0, &"fede": 20.0, &"soldi": 35.0}, [&"fotografare", &"bosco", &"miniera"], [&"messa"]), &"casa_giulia", H.ALWAYS_LOCKED, &"valigia",
		{&"ernesto": Vector2(-10, -40), &"rosa": Vector2(30, -10), &"don_livio": Vector2(20, 10), &"ottavio": Vector2(50, 40),
			&"ines": Vector2(20, 15), &"michele": Vector2(25, 15), &"gigi": Vector2(15, 5)})
	d.needs = needs({&"socialita": &"sociability", &"divertimento": &"impulsivity"})
	d.actions = common(&"casa_giulia", [[0.5, 8.0]], [[8.0, 9.0]], [[8.5, 9.5], [13.0, 14.0], [20.0, 21.0]])
	d.actions.append_array([
		act(A, &"lavoro_remoto", "Lavorare col portatile (c'è segnale)", &"portatile", &"piazzetta", 2.0, 1.4, {&"scopo": 18.0}, [days(FERIALI), window(8.5, 18.5)], [[9.0, 12.5], [14.5, 17.5]]),
		act(A, &"foto_bosco", "Fotografare il bosco", &"fotografare", &"bosco", 1.0, 0.8, {&"divertimento": 25.0, &"scopo": 5.0}, [need_c(&"divertimento"), window(9.0, 18.0)], [[16.0, 18.0]]),
		act(A, &"foto_miniera", "Fotografare la miniera", &"fotografare", &"miniera", 1.0, 0.8, {&"scopo": 15.0, &"divertimento": 10.0}, [need_c(&"scopo"), window(9.0, 18.0)], [[10.0, 12.0]]),
		act(T, &"osteria", "Domande all'osteria", &"parlare", &"osteria", 2.0, 1.0, {&"socialita": 20.0, &"divertimento": 10.0, &"scopo": 8.0}, [need_c(&"socialita"), window(11.0, 24.0)], [[19.5, 23.0]]),
		at_station(act(A, &"ricerche", "Riordinare le ricerche sulla miniera", &"scrivere", &"casa_giulia", 1.5, 0.8, {&"scopo": 15.0}, [need_c(&"scopo"), window(8.0, 24.0)], [[21.5, 23.5]]), &"scrivere"),
		sunday_mass(0.5),
		act(T, &"giro_piazza", "Due passi in piazza", &"guardarsi_intorno", &"piazzetta", 0.75, 0.4, {&"socialita": 8.0}, [], [[18.0, 19.5]]),
	])
	d.goals = [auto_goal(&"foto_larici", "Fotografare i larici d'autunno", [
		_daily(step("Fotografare i larici nel bosco", &"foto_bosco", 2.0, 9.0, 18.0, 1.0)),
		step("Scegliere le foto migliori", &"ricerche", 1.0, 16.5, 23.0, 1.0),
	], 6, 0.4, {"seasons": AUTUNNO, "min_trait": &"curiosity", "min_trait_value": 70.0, "daily_chance": 0.35, "cooldown_days": 10})]
	d.favours = [favour(&"favore_castagne", "Castagne per il forestiero", "Quando va nel bosco mi prenderebbe qualche castagna?", [
		giving(step("Raccogliere castagne per il forestiero", &"foto_bosco", 1.0, 9.5, 17.5, 1.0), &"castagna", 3),
	], 4, 10.0)]
	d.schedule = [
		commit(&"lavoro", "Lavoro in piazza", &"lavoro_remoto", 9.5, 3.0, 0.7, FERIALI, 0.75),
		commit(&"messa", "Messa", &"messa", 10.0, 1.0, 0.3, DOMENICA),
		commit(&"pranzo", "Pranzo all'osteria", &"pranzo_osteria", 13.0, 0.6, 0.4, TUTTI, 1.0, [&"mangiare"]),
		commit(&"foto", "Foto alla miniera", &"foto_miniera", 15.0, 0.9, 0.4, FERIALI, 1.0, [&"foto_bosco"]),
		commit(&"osteria", "Domande all'osteria", &"osteria", 20.0, 1.5, 0.5, TUTTI, 1.0),
		bedtime(0.5),
	]
	d.life_goal = "Finire il libro che sta scrivendo, e ricominciare da qui"
	d.phrase_book = phrases(&"giulia", [
		["chiacchiera", "In piazza c'è l'unica tacca di segnale del paese. Ci lavoro, se così si può dire."],
		["chiacchiera", "<<Lei sa|Tu sai>> qualcosa della miniera? No? Peccato. Nessuno sa mai niente, qui."],
	])
	_look(d, Color(0.9, 0.75, 0.64), Color(0.24, 0.42, 0.6), Color(0.2, 0.22, 0.3), Color(0.32, 0.2, 0.12), 0.97)
	social(d)
	return d


func ottavio() -> NpcDefinition:
	var d := definition(&"ottavio", "Ottavio Zanetti", 45, "Portalettere. Taciturno, stralunato, imprevedibile. Parla con la capra Ginevra.",
		character(personality(20, 70, 30, 60, 55), [&"taciturno", &"stralunato", &"generoso", &"leale"],
			{&"lavoro": 70.0, &"comunita": 30.0, &"soldi": 30.0, &"verita": 60.0}, [&"prato_capre", &"stalla", &"mungere"], [&"piazzetta"]), &"casa_ottavio", H.KEY_UNDER_MAT, &"sotto_zerbino",
		{&"ernesto": Vector2(60, 70), &"rosa": Vector2(0, -30), &"don_livio": Vector2(20, 20), &"giulia": Vector2(40, 30),
			&"ines": Vector2(20, 25), &"michele": Vector2(40, 45), &"gigi": Vector2(5, 0)})
	d.needs = needs({&"socialita": &"sociability"})
	d.starting_items.append(load("res://data/items/coltello.tres"))  # il coltello di quando teneva le capre, sempre in tasca
	d.actions = common(&"casa_ottavio", [[21.0, 24.0], [0.0, 4.5]], [[4.5, 5.0], [18.0, 19.0]], [[7.0, 8.0], [12.5, 13.5], [19.0, 20.0]])
	d.actions.append_array([
		at_station(act(A, &"stalla", "Mungere e governare le bestie", &"mungere", &"stalla", 1.5, 1.3, {&"scopo": 25.0}, [window(4.5, 9.0)], [[5.0, 7.0]]), &"mungere"),
		at_station(act(A, &"stalla_sera", "Mungitura della sera", &"mungere", &"stalla", 1.0, 0.8, {&"scopo": 20.0}, [need_c(&"scopo"), window(16.5, 19.5)], [[17.5, 18.5]]), &"mungere"),
		# il portalettere (storia approvata il 05/12, O2): ritira il sacco alla corriera prima
		# di Rosa, poi fa il giro: osteria, municipio, negozio. Su alla baita di Tóni non sale.
		at_station(act(T, &"ritiro_posta", "Ritirare il sacco della posta alla corriera", &"guardarsi_intorno", &"fermata", 0.6, 1.3, {&"scopo": 20.0}, [days(LUN_SAB), window(7.75, 9.25)], [[8.0, 9.0]]), &"posta"),
		act(T, &"consegna_osteria", "Portare la posta all'osteria", &"parlare", &"osteria", 0.6, 1.3, {&"scopo": 15.0, &"socialita": 10.0}, [days(LUN_SAB), window(9.0, 10.5)], [[9.25, 10.25]]),
		act(T, &"consegna_municipio", "Portare la posta in municipio", &"parlare", &"municipio", 0.5, 1.2, {&"scopo": 15.0, &"socialita": 5.0}, [days(LUN_SAB), window(10.0, 11.5)], [[10.25, 11.0]]),
		act(T, &"consegna_negozio", "Portare la posta al negozio", &"parlare", &"negozio", 0.5, 1.2, {&"scopo": 15.0, &"socialita": 5.0}, [days(LUN_SAB), window(10.75, 12.25)], [[11.0, 11.75]]),
		cards(),
		# il gregge adesso è di Tóni: a lui restano Ginevra e il cane, e il pomeriggio la porta al prato
		with_animal(act(A, &"pascolo", "Al prato con Ginevra", &"guardarsi_intorno", &"prato_capre", 2.0, 1.1, {&"scopo": 10.0, &"divertimento": 15.0}, [days(LUN_SAB), window(8.5, 17.25)], [[14.5, 17.0]]), &"ginevra"),
		act(A, &"ginevra", "Parlare con Ginevra", &"parlare", &"stalla", 1.0, 1.0, {&"socialita": 25.0, &"divertimento": 20.0}, [need_c(&"socialita")], [[19.5, 20.5]]),
		# vale zero da sola: ci va solo quando un evento gli dà l'obiettivo di cercarla
		act(A, &"cercare", "Cercare Ginevra", &"chiamare_aiuto", &"bosco", 1.5, 0.0, {&"scopo": 10.0}, [], []),
		act(T, &"osteria", "Un bicchiere all'osteria", &"parlare", &"osteria", 1.0, 0.3, {&"socialita": 15.0, &"divertimento": 10.0}, [days([5]), window(18.0, 23.0)], [[19.0, 21.0]]),
		sunday_mass(1.0),
	])
	d.goals = [auto_goal(&"bestie_in_pari", "Rimettersi in pari con le bestie", [
		step("Governare la stalla come si deve", &"stalla_sera", 1.5, 13.5, 17.0, 1.5),
	], 3, 0.6, {"remembers_verb": &"missed", "remembers_object": &"mungitura_sera", "cooldown_days": 3, "reward_mood": 8.0})]
	d.favours = [favour(&"favore_genziana", "Una genziana per il forestiero", "Mi porterebbe una genziana dal pascolo?", [
		giving(step("Cogliere una genziana per il forestiero", &"pascolo", 1.0, 8.5, 17.0, 1.0), &"genziana", 1),
	], 4, 12.0)]
	d.schedule = [
		commit(&"mungitura", "Mungitura", &"stalla", 5.0, 1.5, 0.9, TUTTI),
		commit(&"ritiro_posta", "Posta alla corriera", &"ritiro_posta", 8.0, 0.6, 0.8, LUN_SAB, 1.0),
		commit(&"giro_posta", "Giro della posta", &"consegna_osteria", 9.25, 0.6, 0.7, LUN_SAB, 1.0),
		commit(&"messa", "Messa", &"messa", 10.0, 1.0, 0.6, DOMENICA),
		commit(&"pranzo", "Pranzo", &"mangiare", 12.5, 0.45, 0.3, TUTTI, 1.0, [&"pranzo_osteria"]),
		commit(&"mungitura_sera", "Mungitura della sera", &"stalla_sera", 17.5, 0.9, 0.7, TUTTI, 1.0),
		commit(&"carte", "Carte all'osteria", &"carte", 21.0, 1.25, 0.6, GIOVEDI),
		bedtime(21.0, [0, 1, 2, 4, 5, 6]),
		bedtime(22.5, GIOVEDI),
	]
	d.workplaces = {&"fermata": "portalettere"}
	d.life_goal = "Portare la posta finché le gambe reggono, e non restare mai senza la voce di Ginevra"
	d.phrase_book = phrases(&"ottavio", [
		["chiacchiera", "Ginevra sa quando cambia il tempo. E anche altre cose."],
		["chiacchiera", "..."],
	])
	_look(d, Color(0.8, 0.62, 0.5), Color(0.45, 0.36, 0.22), Color(0.3, 0.3, 0.26), Color(0.15, 0.12, 0.1), 1.08)
	social(d)
	return d


## L'abitudine di Ernesto (scheda 16, S2): il martedì e il sabato, tornato dall'osteria,
## un grappino della sua seduto in casa prima di andare a letto. `consumes_item` fa il
## resto (NpcAction.start → SubstanceHabits.consume: l'effetto, e a volte una dose in
## più). Due sere la settimana: abbastanza per vederlo brillo, troppo poco per la
## dipendenza (Dependence: 12 punti a grappa, ne scendono 6 al giorno). Finita la
## fiaschetta si siede lo stesso con il bicchiere, ma è vuoto.
## Scavare nel cunicolo del vento: si fa solo come impegno nascosto (utilità di base
## zero: da sola non la sceglie mai).
static func night_dig() -> NpcAction:
	var a := act(A, &"cuocere_miniera", "Lavorare nel laboratorio", &"cucinare", &"miniera", 1.5, 0.0,
		{&"scopo": 10.0}, [days(NOTTI_MINIERA), window(0.5, 4.5)], [])
	a.interruptible = false  # è salito apposta: la sete aspetta (rinuncia solo se lo vedono, CovertRules)
	return a


## Don Livio in sacrestia, di notte: bilancina e bustine. Solo come impegno nascosto.
static func weigh_packets() -> NpcAction:
	var a := act(A, &"pesare_bustine", "Pesare le bustine in sacrestia", &"armeggiare", &"chiesa", 1.0, 0.0,
		{&"scopo": 10.0}, [days(LUNEDI), window(22.0, 24.0)], [])
	a.interruptible = false
	a.station = &"bustine"  # al banco della sacrestia, dietro l'altare
	return a


## Aldo in municipio: le bustine nelle scatole dell'archivio. Solo come impegno nascosto.
static func load_boxes() -> NpcAction:
	var a := act(A, &"caricare_scatole", "Caricare le scatole dell'archivio", &"armeggiare", &"municipio", 0.75, 0.0,
		{&"scopo": 10.0}, [days(LUNEDI), window(7.5, 9.5)], [])
	a.interruptible = false
	return a


## Un impegno che vale solo la prima settimana del mese ("il primo lunedì").
static func monthly(c: Commitment) -> Commitment:
	c.first_week_only = true
	return c


static func evening_grappa() -> NpcAction:
	var a := act(A, &"grappa", "Un grappino dopo cena", &"bere_seduto", &"casa_ernesto", 0.5, 0.5,
		{&"divertimento": 12.0, &"sete": 4.0}, [days(GRAPPA_DAYS), window(20.75, 22.25)], [[20.75, 22.0]])
	a.consumes_item = &"grappa"
	return a


## Aggiunge ai gusti gli argomenti preferiti e detestati, e il gioco che ha (INTERESTS).
## Il tempo libero di tutti (DayFlavor li pesa a seconda della giornata): due passi in
## piazza, dove si incontra gente, e una passeggiata nel bosco (solo i grandi). Peso
## basso: vincono solo quando non c'è altro da fare, e non tutti i giorni.
func add_leisure(d: NpcDefinition) -> NpcDefinition:
	var ids: Array[StringName] = []
	for a: NpcAction in d.actions:
		ids.append(a.id)
	if not ids.has(&"due_passi"):
		d.actions.append(act(T, &"due_passi", "Due passi in paese", &"guardarsi_intorno", &"piazzetta", 0.75, 0.3, {&"divertimento": 8.0, &"socialita": 5.0}, [need_c(&"divertimento"), window(9.0, 19.5)], []))
	if d.age >= 16 and not ids.has(&"passeggiata_bosco"):
		d.actions.append(act(A, &"passeggiata_bosco", "Passeggiata nel bosco", &"guardarsi_intorno", &"bosco", 1.0, 0.22, {&"divertimento": 14.0}, [need_c(&"divertimento"), window(9.5, 17.5)], []))
	return d


## Le azioni che sono turni di lavoro o il modo di stare di qualcuno: si rifanno di fila
## (NpcAction.shift). Tutto il resto, appena finito, per un po' non si rifà (RepeatRules).
const SHIFTS: Array[StringName] = [&"servire", &"banco", &"bottega", &"scuola", &"insegnare", &"ambulatorio", &"timbrare",
	&"verbali", &"lavoro_remoto", &"pascolo", &"riposare", &"elemosina", &"bighellonare", &"giro_notte", &"bosco", &"bosco_notte"]
## All'osteria si beve: queste azioni tolgono anche un po' di sete.
const DRINKS_AT_OSTERIA := 40.0
## A tavola si beve: un pasto toglie anche un po' di sete (venerdì del diario: Ottavio
## pranzava a casa con la sete a 30 e ripartiva per il pascolo senza bere).
const DRINKS_AT_TABLE := 30.0


## Il buon senso di tutti i giorni (controllo del 28/12/2026): i turni, la messa e le carte
## che si fanno insieme, il bicchiere che toglie la sete, i bambini che all'osteria da soli
## ci mangiano solo se non c'è altro, si cucina solo con la dispensa, la ricreazione a
## scuola, e qualcosa da fare per chi è solo o non sa che fare di sé.
func add_daily_sense(d: NpcDefinition) -> NpcDefinition:
	var ids: Array[StringName] = []
	var child := d.age > 0 and d.age < SleepRules.CHILD_AGE
	for a: NpcAction in d.actions:
		ids.append(a.id)
		a.shift = SHIFTS.has(a.id)
		if (a.target_place == &"osteria" and (a.id == &"osteria" or a.id == &"carte")) or a.id == &"grappa":
			a.quenches = DRINKS_AT_OSTERIA
		elif a.satisfies.has(&"fame") and not a.satisfies.has(&"sete") and a.id != &"cucinare":
			a.quenches = DRINKS_AT_TABLE
		if a.id == &"cucinare" and a.target_place == d.home_place:
			a.needs_pantry = true
		if child and a.id == &"pranzo_osteria":
			a.base_weight = 0.15  # un bambino da solo all'osteria: solo se a casa non c'è niente
	for c: Commitment in d.schedule:
		if c.action_id == &"messa" or c.action_id == &"carte":
			c.together = true
		if child and c.alternatives.has(&"pranzo_osteria"):
			c.alternatives = c.alternatives.filter(func(x: StringName) -> bool: return x != &"pranzo_osteria")
	if ids.has(&"scuola") or ids.has(&"insegnare"):
		if not ids.has(&"ricreazione"):
			d.actions.append(act(T, &"ricreazione", "La ricreazione in piazza", &"guardarsi_intorno", &"piazzetta", 0.25, 0.0, {&"divertimento": 15.0, &"socialita": 8.0}, [days(LUN_SAB), window(10.25, 11.4)], []))
			var pausa := commit(&"ricreazione", "Ricreazione", &"ricreazione", 10.5, 0.25, 0.4, LUN_SAB, 0.6)
			pausa.together = true  # escono tutti alle dieci e mezza
			d.schedule.append(pausa)
	# chi resta solo cerca qualcuno; chi non ha concluso niente si mette a sistemare casa
	if not ids.has(&"compagnia") and d.home_place != &"" and d.id != &"bill":
		d.actions.append(act(T, &"compagnia", "Cercare due chiacchiere in piazza", &"parlare", &"piazzetta", 0.75, 0.45, {&"socialita": 22.0, &"divertimento": 6.0}, [need_c(&"socialita"), window(9.0, 20.5)], []))
	if not ids.has(&"lavoretti") and not child and d.home_place != &"" and d.id != &"bill":
		d.actions.append(act(A, &"lavoretti", "Sistemare le cose di casa", &"armeggiare", d.home_place, 0.75, 0.4, {&"scopo": 18.0}, [need_c(&"scopo"), window(8.0, 20.5)], []))
	return d


## Quello che serve alle scene scritte a mano (scheda 19, docs/storia/scene.md): i momenti
## in cui possono succedere (il primo martedì del mese Gigi e Rosa al negozio, Rosa che
## resta a chiudere l'osteria, Giulia che non dorme) e gli obiettivi che una scena può far
## nascere ("obiettivo id"): da soli non partono mai.
func add_scene_life(d: NpcDefinition) -> NpcDefinition:
	match d.id:
		&"gigi", &"rosa":
			_once(d, act(T, &"giro_negozio", "Fare la spesa al negozio", &"guardarsi_intorno", &"negozio", 0.75, 0.0, {&"socialita": 8.0}, [days(MARTEDI), window(16.0, 18.0)], []),
				monthly(commit(&"spesa_del_mese", "La spesa del mese", &"giro_negozio", 16.5, 0.75, 0.6, MARTEDI, 1.0)))
			if d.id == &"rosa":
				_once(d, null, commit(&"chiusura", "Chiudere l'osteria", &"servire", 22.1, 0.9, 0.5, TUTTI, 0.75))
		&"giulia":
			_once(d, act(A, &"notte_in_piazza", "Prendere aria quando non dorme", &"guardarsi_intorno", &"piazzetta", 0.75, 0.0, {&"divertimento": 6.0}, [days(NOTTI_GIULIA), window(22.0, 24.0)], []),
				commit(&"notte_in_piazza", "Prendere aria", &"notte_in_piazza", 22.5, 0.75, 0.45, NOTTI_GIULIA, 1.0))
		&"ernesto":
			_once(d, act(A, &"studiare", "Copiare le lettere dell'alfabeto", &"scrivere", &"casa_ernesto", 0.75, 0.0, {&"scopo": 12.0}, [window(17.0, 20.0)], []))
			_goal_once(d, GoalDefinition.create(&"imparare_a_leggere", "Imparare a leggere", [step("Una lettera al giorno", &"studiare", 6.0, 17.5, 19.5, 0.75)], 21, 0.5))
		&"ettore":
			_once(d, act(A, &"studiare", "Studiare anatomia patologica", &"scrivere", &"ambulatorio", 1.0, 0.0, {&"scopo": 12.0}, [window(16.0, 20.0)], []))
			_goal_once(d, GoalDefinition.create(&"studiare_esame", "Studiare per l'ultimo esame", [step("Sul libro, con lo scheletro", &"studiare", 10.0, 17.0, 19.5, 1.0)], 30, 0.5))
		&"ottavio":
			_once(d, act(A, &"sacco_a_toni", "Portare il sacco delle lettere a Tóni", &"guardarsi_intorno", &"baita_margaro", 1.0, 0.0, {&"scopo": 15.0}, [window(13.0, 17.0)], []))
			_goal_once(d, GoalDefinition.create(&"portare_sacco", "Portare le lettere a Tóni", [step("Su alla baita col sacco", &"sacco_a_toni", 1.0, 13.5, 16.5, 1.0)], 4, 0.8))
	return d


## Aggiunge un'azione e il suo impegno, se non ci sono già (le schede si rigenerano sopra sé stesse).
static func _once(d: NpcDefinition, action: NpcAction, commitment: Commitment = null) -> void:
	if action != null and not d.actions.any(func(a: NpcAction) -> bool: return a.id == action.id):
		d.actions.append(action)
	if commitment != null and not d.schedule.any(func(c: Commitment) -> bool: return c.id == commitment.id):
		d.schedule.append(commitment)


static func _goal_once(d: NpcDefinition, goal_def: GoalDefinition) -> void:
	if not d.goals.any(func(g: GoalDefinition) -> bool: return g.id == goal_def.id):
		d.goals.append(goal_def)


func add_interests(d: NpcDefinition) -> NpcDefinition:
	var pair: Array = INTERESTS.get(d.id, [[], []])
	for id: StringName in pair[0]:
		if not d.personality.likes.has(id):
			d.personality.likes.append(id)
	for id: StringName in pair[1]:
		if not d.personality.dislikes.has(id):
			d.personality.dislikes.append(id)
	if GAME_ITEMS.has(d.id):
		var game: ItemDefinition = load("res://data/items/%s.tres" % GAME_ITEMS[d.id])
		if not d.starting_items.has(game):
			d.starting_items.append(game)
	return d


## Chi detesta dall'inizio (DETESTA): l'affetto basso e come lo porta.
func add_loathing(d: NpcDefinition) -> void:
	d.loathing = {}
	for other: StringName in DETESTA.get(d.id, {}):
		d.initial_relationships[other] = DETESTA[d.id][other][0]
		d.loathing[other] = DETESTA[d.id][other][1]


func patch_ernesto(d: NpcDefinition) -> NpcDefinition:
	character(d.personality, [&"burbero", &"leale", &"orgoglioso", &"riservato", &"geloso", &"superstizioso", &"testardo"],
		{&"lavoro": 75.0, &"famiglia": 60.0, &"verita": 35.0, &"comunita": 35.0}, [&"intagliare", &"bosco", &"zappare"], [&"miniera", &"fotografare"])
	d.key_habit = H.ALWAYS_LOCKED
	d.spare_key_spot = &"cassapanca"
	d.pantry_start = 3
	d.family = {&"ines": &"moglie", &"michele": &"figlio"}
	for other: StringName in NEW_RELATIONS_ERNESTO:
		d.initial_relationships[other] = NEW_RELATIONS_ERNESTO[other]
	add_loathing(d)
	var has_bladder := false
	for n in d.needs:
		if n.id == &"energia":
			n.value = 95.0  # la partita comincia al mattino: si è appena alzato
		has_bladder = has_bladder or n.id == &"bagno"
	if not has_bladder:
		var b := Need.new()
		b.id = BLADDER_NEED[0]
		b.value = BLADDER_NEED[1]
		b.decay_per_hour = BLADDER_NEED[2]
		b.weight = BLADDER_NEED[3]
		d.needs.append(b)
	var keep: Array[NpcAction] = []
	for a in d.actions:
		if a.id in [&"spesa", &"messa", &"pranzo_osteria", &"carte", &"legna", &"visita", &"gabinetto", &"grappa", &"cuocere_miniera", SocialIntentions.DATE_ACTION]:
			continue
		if a.id == &"bere":
			a.satisfies = {&"sete": 300.0, &"bagno": DRINK_FILLS}
		if a.id == &"dormire":
			a.target_place = &""
			a.target_tag = &"letto"
			a.owner_filter = NpcAction.OwnerFilter.OWN
		if a.id == &"mangiare":
			a.uses_pantry = true
			a.satisfies = {&"fame": 60.0, &"bagno": MEAL_FILLS}
			a.duration_hours = 0.75
			a.animation = &"mangiare_seduto"
		if a.id == &"orto":
			a.animation = &"zappare"
			a.station = &"zappare"
		if a.id in [&"intagliare", &"lavarsi"]:
			a.station = a.id
		if a.id == &"osteria":
			a.display_name = "Un bicchiere all'osteria"
			a.animation = &"bere_seduto"
		keep.append(a)
	var spesa := act(T, &"spesa", "Fare la spesa", &"parlare", &"", 0.5, 1.2, {&"socialita": 5.0}, [pantry_c(), window(8.0, 19.0)], [])
	spesa.target_tag = &"spesa"
	spesa.restocks_pantry = 4
	keep.append(spesa)
	keep.append(sunday_mass(1.0))
	keep.append(osteria_meal(0.6))
	keep.append(toilet_action())
	keep.append(at_station(act(A, &"legna", "Spaccare la legna", &"spaccare_legna", &"casa_ernesto", 1.0, 0.6, {&"scopo": 18.0, &"divertimento": 4.0}, [days(LUN_SAB), window(13.0, 18.0)], [[14.0, 15.0]]), &"spaccare_legna"))
	keep.append(cards())
	keep.append(evening_grappa())
	keep.append(night_dig())
	d.actions = keep
	# la fiaschetta che ha addosso (le altre bottiglie restano nel baule): rilanciando non si sommano
	var grappa: ItemDefinition = load("res://data/items/grappa.tres")
	d.starting_items = d.starting_items.filter(func(i: ItemDefinition) -> bool: return i != grappa)
	for i in GRAPPA_ON_HIM:
		d.starting_items.append(grappa)
	d.life_goal = "Arrivare in fondo lasciando qualcosa all'Ines e al bambino"
	d.goals = [auto_goal(&"legna_inverno", "Legna per l'inverno", [
		_daily(giving(step("Far legna nel bosco", &"bosco", 3.0, 10.5, 19.5, 1.0), &"legna", 2)),
		needing(step("Spaccarla e accatastarla", &"legna", 2.0, 10.5, 19.5, 1.0), &"legna", 2,
			giving(step("Tornare nel bosco per altra legna", &"bosco", 1.0, 10.5, 19.5, 1.0), &"legna", 1)),
	], 7, 0.5, {"seasons": AUTUNNO, "once": true})]
	d.favours = [favour(&"favore_verdura", "Verdura per il forestiero", "Mi terrebbe da parte un po' di verdura dell'orto?", [
		giving(step("Cogliere due cavoli per il forestiero", &"orto", 1.0, 10.5, 19.0, 1.0), &"cavolo", 2),
	], 4, 12.0)]
	d.schedule = [
		# dopo una notte alla miniera dorme di più: niente giro in piazza, e nell'orto più tardi
		commit(&"piazza", "Giro in piazza", &"giro_piazza", 7.0, 0.5, 0.3, GIORNI_RIPOSATI, 0.75),
		commit(&"orto", "Orto", &"orto", 8.0, 3.0, 0.7, [0, 1, 3, 4, 5], 0.75),
		commit(&"orto", "Orto", &"orto", 9.75, 1.75, 0.6, [2], 1.0),
		commit(&"messa", "Messa", &"messa", 10.0, 1.0, 0.8, DOMENICA),
		commit(&"pranzo", "Pranzo", &"mangiare", 12.75, 0.6, 0.5, TUTTI, 1.0, PASTO),  # con l'Ines e Michele
		commit(&"legna", "Legna", &"legna", 14.0, 0.9, 0.4, LUN_SAB, 1.0),
		commit(&"intaglio", "Intaglio", &"intagliare", 15.5, 2.0, 0.5, TUTTI, 1.0),
		commit(&"cena", "Cena", &"mangiare", 19.0, 0.5, 0.4, TUTTI, 0.5, PASTO),  # tutti e tre, anche prima della miniera; alle 19 per lasciare libero il tardo pomeriggio
		# le sere di martedì e sabato niente osteria: a letto con le galline (vedi sotto)
		commit(&"osteria", "Osteria", &"osteria", 19.5, 1.25, 0.4, [0, 2, 3, 4, 6], 1.0),
		commit(&"carte", "Carte all'osteria", &"carte", 21.0, 1.25, 0.8, GIOVEDI),
		bedtime(22.25, [0, 2, 3, 4, 6]),
		# le sere prima della miniera (martedì e sabato) va a letto prestissimo, per alzarsi
		# all'una: la sveglia suona solo dopo NpcMind.MIN_SLEEP_HOURS di sonno
		commit(&"letto", "A letto", &"dormire", 19.75, 5.0, 0.6, [1, 5], 0.75),
		# il laboratorio (docs/storia/segreti.md): il martedì e il sabato notte esce all'una e
		# torna verso le quattro (la salita è lunga: un'ora e mezza di lavoro vero).
		# A chi chiede: "un grappino". Regole in CovertRules.
		covert(commit(&"miniera_notte", "Alla miniera", &"cuocere_miniera", 1.0, 1.5, 0.9, NOTTI_MINIERA, 2.0), &"miniera", &"grappa"),
	]
	social(d)
	return d


# --- 0.7: la famiglia di Ernesto e Gigi (scheda 14, N3) ------------------------------

func ines() -> NpcDefinition:
	var d := definition(&"ines", "Ines Bertola", 33, "Moglie di Ernesto. Svelta, affettuosa, comanda in casa. Finisce le frasi del marito.",
		character(personality(75, 60, 55, 55, 65), [&"caloroso", &"leale", &"ansioso", &"geloso"],
			{&"famiglia": 90.0, &"comunita": 60.0, &"lavoro": 60.0, &"verita": 40.0}, [&"cucinare", &"piazzetta", &"messa"], [&"miniera"]), &"casa_ernesto", H.ALWAYS_LOCKED, &"cassapanca",
		{&"ernesto": Vector2(55, 50), &"michele": Vector2(80, 60), &"rosa": Vector2(30, 20), &"don_livio": Vector2(30, 35), &"giulia": Vector2(20, 15), &"ottavio": Vector2(20, 25), &"gigi": Vector2(20, 15)})
	d.family = {&"ernesto": &"marito", &"michele": &"figlio"}
	d.pantry_start = 3
	d.needs = needs({&"socialita": &"sociability"})
	d.actions = common(&"casa_ernesto", [[22.5, 24.0], [0.0, 6.5]], [[6.5, 7.0]], [[7.0, 7.5], [12.5, 13.5], [19.5, 20.5]])
	# cucinare e rammendare in compagnia le piacciono (e la svagano): senza, lo svago le finiva
	# a zero e mollava pentole e pranzo per andare a passeggio nel bosco
	d.actions.append_array([
		at_station(act(A, &"cucinare", "Cucinare per casa", &"cucinare", &"casa_ernesto", 1.0, 1.0, {&"scopo": 18.0, &"divertimento": 12.0}, [window(10.0, 12.5)], [[11.0, 12.0]]), &"cucina"),
		act(T, &"rammendare", "Rammendare in piazza con chi passa", &"seduto_panca", &"piazzetta", 1.5, 0.9, {&"scopo": 10.0, &"socialita": 18.0, &"divertimento": 10.0}, [window(14.5, 18.0)], [[15.0, 17.0]]),
		act(A, &"faccende", "Le faccende di casa", &"armeggiare", &"casa_ernesto", 1.0, 0.6, {&"scopo": 14.0}, [window(8.0, 11.0)], [[8.0, 10.0]]),
		act(T, &"osteria", "Un bicchiere all'osteria", &"bere_seduto", &"osteria", 1.0, 0.3, {&"socialita": 15.0, &"divertimento": 10.0}, [need_c(&"socialita"), window(18.0, 22.0)], [[19.0, 21.0]]),
		sunday_mass(1.2),
	])
	d.schedule = [
		commit(&"faccende", "Faccende", &"faccende", 8.0, 1.5, 0.4, LUN_SAB, 1.0),
		commit(&"messa", "Messa", &"messa", 10.0, 1.0, 0.8, DOMENICA),
		commit(&"cucina", "Cucinare il pranzo", &"cucinare", 11.0, 0.9, 0.6, TUTTI, 0.75),
		commit(&"pranzo", "Pranzo", &"mangiare", 12.75, 0.6, 0.5, TUTTI, 1.0, PASTO),
		commit(&"piazza", "Rammendo in piazza", &"rammendare", 15.0, 1.5, 0.5, LUN_SAB, 1.0),
		commit(&"cena", "Cena", &"mangiare", 19.0, 0.5, 0.4, TUTTI, 0.75, PASTO),
		bedtime(22.5),
	]
	d.life_goal = "Tenere insieme la famiglia, e che Michele un giorno parli"
	d.phrase_book = phrases(&"ines", [
		["chiacchiera", "Ernesto brontola, ma è buono come il pane. Il pane di ieri, però."],
	])
	_look(d, Color(0.93, 0.78, 0.66), Color(0.82, 0.55, 0.15), Color(0.28, 0.24, 0.3), Color(0.12, 0.08, 0.06), 0.94)
	social(d)
	return d


func michele() -> NpcDefinition:
	var d := definition(&"michele", "Michele", 11, "Figlio di Ernesto e Ines. Silenzioso, schivo. Di notte gira per il bosco, e nessuno sa perché.",
		character(personality(10, 25, 90, 40, 60), [&"taciturno", &"riservato", &"stralunato", &"leale", &"brillante"],
			{&"famiglia": 55.0, &"comunita": 15.0, &"verita": 70.0}, [&"bosco", &"leggere"], [&"piazzetta", &"messa"]), &"casa_ernesto", H.ALWAYS_LOCKED, &"cassapanca",
		{&"ernesto": Vector2(30, 25), &"ines": Vector2(70, 65), &"ottavio": Vector2(30, 30), &"don_livio": Vector2(5, 10), &"rosa": Vector2(5, 0), &"giulia": Vector2(20, 15), &"gigi": Vector2(0, 0)})
	d.family = {&"ernesto": &"padre", &"ines": &"madre"}
	d.pantry_start = 3
	d.needs = needs({&"socialita": &"sociability"})
	# dorme tardi: prima di andare a letto, di nascosto, il bosco
	d.actions = common(&"casa_ernesto", [[0.5, 8.0]], [[8.0, 8.5]], [[8.0, 8.5], [12.5, 13.5], [19.5, 20.5]])
	d.actions = d.actions.filter(func(a: NpcAction) -> bool: return a.id != &"spesa")  # la spesa la fanno i grandi
	d.actions.append_array([
		# a scuola dalla maestra, al banco davanti a lei (postazione banco_scuola); a casa i compiti, prima del bosco
		at_station(act(A, &"scuola", "Andare a scuola", &"scrivere", &"municipio", 1.5, 1.0, {&"scopo": 18.0, &"socialita": 8.0}, [days(LUN_SAB), window(8.25, 12.75)], [[8.5, 12.5]]), &"banco_scuola"),
		act(A, &"compiti", "Fare i compiti", &"leggere", &"casa_ernesto", 0.75, 0.6, {&"scopo": 10.0}, [days(LUN_SAB), window(13.75, 15.25)], [[14.0, 15.0]]),
		act(A, &"bosco", "Sparire nel bosco", &"guardarsi_intorno", &"bosco", 1.5, 1.0, {&"divertimento": 25.0, &"scopo": 8.0}, [window(14.0, 18.5)], [[15.0, 18.0]]),
		act(A, &"bosco_notte", "Girare per il bosco di notte", &"guardarsi_intorno", &"bosco", 1.0, 0.8, {&"divertimento": 30.0, &"scopo": 10.0}, [window(22.5, 1.0)], [[23.0, 24.0], [0.0, 0.5]]),
		# un bambino che non parla con nessuno, con la mamma sì: la sera, a casa
		act(T, &"con_la_mamma", "Stare vicino alla mamma", &"seduto", &"casa_ernesto", 0.75, 0.7, {&"socialita": 30.0}, [need_c(&"socialita"), window(19.0, 22.5)], [[20.5, 21.5]]),
		act(A, &"giocare", "Starsene per conto suo in piazza", &"seduto_panca", &"piazzetta", 0.75, 0.3, {&"divertimento": 12.0}, [window(17.0, 19.5)], [[17.5, 19.0]]),
		sunday_mass(0.6),
	])
	d.schedule = [
		commit(&"scuola", "Scuola", &"scuola", 8.5, 3.75, 0.9, LUN_SAB, 0.5),
		commit(&"messa", "Messa", &"messa", 10.0, 1.0, 0.7, DOMENICA),
		commit(&"pranzo", "Pranzo", &"mangiare", 12.75, 0.6, 0.6, TUTTI, 1.0, PASTO),
		commit(&"compiti", "I compiti", &"compiti", 14.0, 0.6, 0.5, LUN_SAB, 0.75),
		commit(&"bosco", "Il bosco", &"bosco", 15.5, 2.0, 0.5, TUTTI, 1.0),
		commit(&"cena", "Cena", &"mangiare", 19.0, 0.5, 0.5, TUTTI, 0.75),
		commit(&"bosco_notte", "Il bosco di notte", &"bosco_notte", 23.0, 0.9, 0.8, TUTTI, 0.75),
		bedtime(0.5),
	]
	d.life_goal = "Nessuno lo sa"
	d.phrase_book = phrases(&"michele", [
		["chiacchiera", "..."],
	])
	_look(d, Color(0.9, 0.76, 0.64), Color(0.22, 0.32, 0.24), Color(0.24, 0.22, 0.2), Color(0.12, 0.08, 0.06), 1.0)
	return d


func gigi() -> NpcDefinition:
	var d := definition(&"gigi", "Gigi Pedrazzini", 63, "Marito di Rosa, dietro il banco dell'osteria. Barzellette che non fanno ridere, la storia della trota.",
		character(personality(80, 60, 35, 55, 40), [&"caloroso", &"calcolatore", &"codardo"],
			{&"famiglia": 80.0, &"comunita": 60.0, &"soldi": 55.0, &"verita": 30.0}, [&"osteria", &"carte"], [&"bosco"]), &"casa_rosa", H.OPEN_BY_DAY, &"cassetto_credenza",
		{&"rosa": Vector2(40, 30), &"ernesto": Vector2(30, 30), &"don_livio": Vector2(15, 20), &"giulia": Vector2(25, 10), &"ottavio": Vector2(10, 15), &"ines": Vector2(25, 20), &"michele": Vector2(5, 5)})
	d.family = {&"rosa": &"moglie"}
	d.workplaces = {&"osteria": "oste"}  # al banco è l'oste, fuori un paesano (RoleRules)
	d.starting_items.append(load("res://data/items/chiave_osteria.tres"))  # la sua copia: apre anche quando Rosa non c'è
	d.needs = needs({&"socialita": &"sociability"})
	d.actions = common(&"casa_rosa", [[0.0, 8.0]], [[8.0, 8.5]], [[8.5, 9.0]])
	d.actions[-2].base_weight = 1.0  # mangia all'osteria, come Rosa
	d.actions.append_array([
		act(A, &"cantina", "Tirare su il vino dalla cantina", &"armeggiare", &"osteria", 0.75, 0.9, {&"scopo": 15.0}, [days(LUN_SAB), window(9.0, 11.0)], [[9.5, 10.5]]),
		act(T, &"banco", "Asciugare bicchieri al banco", &"servire", &"osteria", 1.5, 1.2, {&"scopo": 12.0, &"socialita": 18.0, &"divertimento": 8.0}, [window(11.0, 24.0)], [[11.5, 14.0], [18.0, 23.5]]),
		act(T, &"giro_piazza", "Due chiacchiere in piazza", &"parlare", &"piazzetta", 0.75, 0.6, {&"socialita": 15.0}, [window(15.0, 17.5)], [[15.5, 17.0]]),
		cards(),
		sunday_mass(0.5),
	])
	d.schedule = [
		commit(&"cantina", "Il vino dalla cantina", &"cantina", 9.75, 0.6, 0.5, LUN_SAB, 1.0),
		commit(&"banco_pranzo", "Al banco a pranzo", &"banco", 11.75, 2.0, 0.7, TUTTI, 0.75),
		commit(&"piazza", "Chiacchiere in piazza", &"giro_piazza", 15.5, 0.75, 0.3, TUTTI, 1.0),
		commit(&"banco_sera", "Al banco la sera", &"banco", 18.25, 3.0, 0.7, TUTTI, 0.75),
		commit(&"carte", "Carte all'osteria", &"carte", 21.0, 1.25, 0.8, GIOVEDI),
		bedtime(23.75),
	]
	d.life_goal = "Arrivare alla pensione senza che Rosa scopra niente"
	d.phrase_book = phrases(&"gigi", [
		["chiacchiera", "Ai miei tempi le trote erano lunghe così. Adesso sono lunghe così. Colpa del governo."],
	])
	_look(d, Color(0.86, 0.66, 0.56), Color(0.85, 0.85, 0.8), Color(0.22, 0.2, 0.18), Color(0.7, 0.7, 0.7), 1.04)
	social(d)
	return d


func pina() -> NpcDefinition:
	var d := definition(&"pina", "Giuseppina Rinaldi", 44, "La Pina del negozio. Conta a voce alta, parla a diminutivi, sa cosa ha comprato ognuno e lo dice.",
		character(personality(85, 45, 80, 30, 50), [&"riservato", &"calcolatore", &"caloroso"],
			{&"soldi": 75.0, &"famiglia": 85.0, &"comunita": 55.0, &"lavoro": 70.0, &"verita": 35.0}, [&"negozio", &"messa"], [&"osteria"]), &"casa_pina", H.OPEN_BY_DAY, &"comodino",
		{&"nino": Vector2(85, 70), &"rosa": Vector2(20, 10), &"gigi": Vector2(15, 30), &"ernesto": Vector2(20, 30), &"ines": Vector2(30, 25),
			&"michele": Vector2(10, 5), &"don_livio": Vector2(25, 35), &"giulia": Vector2(30, 20), &"ottavio": Vector2(15, 25)})
	d.family = {&"nino": &"figlio"}
	d.pantry_start = 4
	d.needs = needs({&"socialita": &"sociability"})
	d.actions = common(&"casa_pina", [[22.5, 24.0], [0.0, 6.5]], [[6.5, 7.0]], [[7.0, 7.5], [12.75, 13.75], [19.5, 20.5]])
	d.actions.append_array([
		at_station(act(T, &"bottega", "Stare al banco del negozio", &"servire", &"negozio", 1.5, 1.2, {&"scopo": 18.0, &"socialita": 18.0, &"divertimento": 6.0}, [days(LUN_SAB), window(7.75, 19.25)], [[8.0, 12.5], [15.5, 19.0]]), &"dietro_banco"),
		at_station(act(A, &"cucinare", "Cucinare per lei e Nino", &"cucinare", &"casa_pina", 0.75, 0.8, {&"scopo": 10.0}, [window(12.25, 13.0)], [[12.25, 13.0]]), &"cucina"),
		# a negozio chiuso, prima di riaprire: due chiacchiere in piazza (a lei piace sapere)
		act(T, &"piazza", "Due chiacchiere in piazza", &"parlare", &"piazzetta", 0.75, 0.8, {&"divertimento": 22.0, &"socialita": 15.0}, [window(13.75, 15.5)], [[14.0, 15.25]]),
		act(A, &"conti", "Fare i conti del negozio", &"scrivere", &"casa_pina", 0.75, 0.6, {&"scopo": 12.0}, [window(20.5, 22.0)], [[20.75, 21.5]]),
		act(T, &"osteria", "Un bicchiere all'osteria, a sentire cosa si dice", &"bere_seduto", &"osteria", 0.75, 0.25, {&"socialita": 18.0, &"divertimento": 8.0}, [need_c(&"socialita"), days([6]), window(16.0, 19.0)], [[16.5, 18.0]]),
		sunday_mass(1.2),
	])
	d.schedule = [
		commit(&"negozio_mattina", "Il negozio, la mattina", &"bottega", 8.0, 4.25, 0.9, LUN_SAB, 0.5),
		commit(&"messa", "Messa", &"messa", 10.0, 1.0, 0.8, DOMENICA),
		commit(&"pranzo", "Pranzo con Nino", &"mangiare", 13.0, 0.6, 0.5, TUTTI, 1.0, PASTO),
		commit(&"negozio_pomeriggio", "Il negozio, il pomeriggio", &"bottega", 15.5, 3.5, 0.9, LUN_SAB, 0.5),
		commit(&"conti", "I conti", &"conti", 20.75, 0.6, 0.4, LUN_SAB, 1.0),
		bedtime(22.5),
	]
	d.short_name = "Pina"  # nessuno la chiama Giuseppina (NpcMind.first_name())
	d.workplaces = {&"negozio": "bottegaia"}  # al banco è la bottegaia; fuori una paesana (RoleRules)
	d.starting_items.append(load("res://data/items/chiave_negozio.tres"))  # apre e chiude il negozio (ShopRules)
	d.life_goal = "Far studiare Nino in città, e che nessuno gli dica niente prima di lei"
	d.phrase_book = phrases(&"pina", [
		["chiacchiera", "La Rosa ieri ha preso tre etti di burro. Tre! Chissà cosa cucina."],
	])
	_look(d, Color(0.93, 0.76, 0.64), Color(0.35, 0.5, 0.72), Color(0.3, 0.26, 0.3), Color(0.42, 0.24, 0.12), 0.93)
	social(d)
	return d


func nino() -> NpcDefinition:
	var d := definition(&"nino", "Nino Rinaldi", 9, "Figlio della Pina. Allegro, chiede sempre \"perché?\" e ripete le cose dei grandi parola per parola, senza capirle.",
		character(personality(95, 85, 95, 80, 60), [&"pettegolo", &"caloroso", &"ingenuo"],
			{&"famiglia": 80.0, &"comunita": 50.0, &"verita": 60.0}, [&"piazzetta", &"bestie"], [&"messa"]), &"casa_pina", H.OPEN_BY_DAY, &"comodino",
		{&"pina": Vector2(80, 70), &"gigi": Vector2(50, 40), &"ottavio": Vector2(45, 40), &"michele": Vector2(40, 20), &"rosa": Vector2(20, 15),
			&"ernesto": Vector2(20, 15), &"ines": Vector2(30, 25), &"don_livio": Vector2(20, 25), &"giulia": Vector2(35, 20)})
	d.family = {&"pina": &"madre"}
	d.pantry_start = 4
	d.needs = needs({&"socialita": &"sociability"})
	d.actions = common(&"casa_pina", [[21.25, 24.0], [0.0, 7.5]], [[7.5, 8.0]], [[7.5, 8.0], [12.75, 13.75], [19.5, 20.5]])
	d.actions = d.actions.filter(func(a: NpcAction) -> bool: return a.id != &"spesa")  # la spesa la fa la mamma
	d.actions.append_array([
		# a scuola dalla maestra, al municipio (scheda 14, N5): chiacchiera anche lì
		at_station(act(T, &"scuola", "Andare a scuola", &"scrivere", &"municipio", 1.5, 1.0, {&"scopo": 25.0, &"socialita": 10.0}, [days(LUN_SAB), window(8.25, 12.75)], [[8.5, 12.5]]), &"banco_scuola"),
		act(A, &"compiti", "Fare i compiti", &"scrivere", &"casa_pina", 0.5, 0.5, {&"scopo": 10.0}, [days(LUN_SAB), window(13.75, 14.5)], [[13.75, 14.25]]),
		# in piazza parla con chi c'è: è così che le voci dei grandi girano, ripetute tali e quali
		act(T, &"giocare", "Giocare in piazza", &"guardarsi_intorno", &"piazzetta", 1.0, 1.0, {&"divertimento": 25.0, &"socialita": 20.0}, [window(14.0, 18.5)], [[14.5, 17.0]]),
		with_animal(act(A, &"cane", "Correre dietro al cane di Ottavio", &"guardarsi_intorno", &"prato_capre", 0.75, 0.6, {&"divertimento": 30.0, &"scopo": 6.0}, [window(15.0, 18.0)], [[15.5, 17.0]]), &"cane_ottavio"),
		act(T, &"aiutare", "Dare una mano al negozio", &"armeggiare", &"negozio", 0.75, 0.7, {&"scopo": 20.0, &"socialita": 10.0}, [window(17.0, 19.0)], [[17.25, 18.5]]),
		act(T, &"con_la_mamma", "Stare con la mamma", &"seduto", &"casa_pina", 0.75, 0.6, {&"socialita": 25.0}, [need_c(&"socialita"), window(19.0, 21.25)], [[20.0, 21.0]]),
		sunday_mass(0.8),
	])
	d.schedule = [
		commit(&"scuola", "Scuola", &"scuola", 8.5, 3.75, 0.9, LUN_SAB, 0.5),
		commit(&"messa", "Messa con la mamma", &"messa", 10.0, 1.0, 0.8, DOMENICA),
		commit(&"pranzo", "Pranzo", &"mangiare", 13.0, 0.6, 0.6, TUTTI, 1.0, PASTO),
		commit(&"piazza", "In piazza", &"giocare", 14.5, 1.5, 0.5, TUTTI, 1.0),
		commit(&"negozio", "Aiutare la mamma", &"aiutare", 17.5, 0.75, 0.4, LUN_SAB, 1.0),
		bedtime(21.25),
	]
	d.starting_items.append(load("res://data/items/chiave_negozio.tres"))  # la seconda chiave: torna a casa da solo
	d.life_goal = "Sapere chi è il suo papà"
	d.phrase_book = phrases(&"nino", [
		["chiacchiera", "La mamma dice che la Rosa ha la lingua lunga. Quanto lunga?"],
	])
	_look(d, Color(0.94, 0.78, 0.66), Color(0.85, 0.3, 0.25), Color(0.2, 0.25, 0.4), Color(0.45, 0.28, 0.12), 1.0)
	return d


func aldo() -> NpcDefinition:
	var d := definition(&"aldo", "Cav. Aldo Ferraris", 64, "Il sindaco. Parla in burocratese, numera le cose, tira fuori la fascia tricolore per niente.",
		character(personality(70, 40, 40, 35, 45), [&"orgoglioso", &"calcolatore", &"vanitoso", &"testardo"],
			{&"comunita": 80.0, &"lavoro": 70.0, &"verita": 20.0, &"soldi": 50.0}, [&"municipio", &"osteria"], [&"bosco"]), &"casa_aldo", H.OPEN_BY_DAY, &"comodino",
		{&"rosa": Vector2(20, 15), &"gigi": Vector2(20, 20), &"don_livio": Vector2(25, 30), &"ernesto": Vector2(10, 25), &"ines": Vector2(15, 15),
			&"giulia": Vector2(5, 0), &"ottavio": Vector2(0, 10), &"pina": Vector2(20, 25), &"nino": Vector2(15, 15), &"michele": Vector2(0, 5), &"chiara": Vector2(30, 30)})
	d.pantry_start = 3
	d.needs = needs({&"socialita": &"sociability"})
	d.actions = common(&"casa_aldo", [[23.0, 24.0], [0.0, 7.0]], [[7.0, 7.5]], [[7.5, 8.0], [12.75, 13.75], [19.5, 20.5]])
	d.actions.append_array([
		at_station(act(A, &"timbrare", "Timbrare le carte in municipio", &"scrivere", &"municipio", 1.5, 1.2, {&"scopo": 22.0}, [days(LUN_SAB), window(8.5, 12.25)], [[9.0, 12.0]]), &"timbrare"),
		act(T, &"giro_piazza", "Il giro della piazza, a farsi vedere", &"salutare", &"piazzetta", 0.75, 0.9, {&"socialita": 18.0, &"scopo": 6.0}, [window(12.0, 13.0)], [[12.25, 12.75]]),
		at_station(act(A, &"pratiche", "Le pratiche del pomeriggio", &"scrivere", &"municipio", 1.0, 0.6, {&"scopo": 12.0}, [days(FERIALI), window(15.0, 17.0)], [[15.0, 16.5]]), &"timbrare"),
		act(T, &"osteria", "Un bicchiere all'osteria, in qualità di sindaco", &"bere_seduto", &"osteria", 1.0, 0.8, {&"socialita": 20.0, &"divertimento": 15.0, &"sete": 6.0}, [window(18.0, 22.0)], [[18.5, 20.0]]),
		at_station(act(A, &"ordinanze", "Scrivere un'ordinanza", &"scrivere", &"municipio", 1.0, 1.2, {&"scopo": 20.0}, [need_c(&"scopo"), window(8.0, 19.0)], [[15.0, 17.0]]), &"timbrare"),
		load_boxes(),
		cards(),
		sunday_mass(1.0),
	])
	d.schedule = [
		# il primo lunedì del mese carica le bustine nelle scatole dell'archivio per la
		# "trasferta in Provincia" (docs/storia/segreti.md, sez. 1); a chi chiede, timbra.
		monthly(covert(commit(&"scatole", "Le carte per la Provincia", &"caricare_scatole", 8.0, 0.75, 0.9, LUNEDI, 0.75), &"miniera", &"timbrare")),
		commit(&"ufficio", "L'ufficio in municipio", &"timbrare", 9.0, 3.0, 0.8, LUN_SAB, 0.5),
		commit(&"messa", "Messa in prima fila", &"messa", 10.0, 1.0, 0.9, DOMENICA),
		commit(&"giro", "Il giro della piazza", &"giro_piazza", 12.25, 0.5, 0.5, TUTTI, 1.0),
		commit(&"osteria", "Il bicchiere della sera", &"osteria", 18.5, 1.0, 0.5, TUTTI, 1.0),
		commit(&"carte", "Carte all'osteria", &"carte", 21.0, 1.25, 0.7, GIOVEDI),
		bedtime(23.0),
	]
	d.short_name = "Aldo"  # non "Cav.": il titolo è nel nome intero (NpcMind.first_name())
	d.workplaces = {&"municipio": "sindaco"}
	d.life_goal = "Che nessuno scopra mai che Pianvecchio non esiste più sulle carte"
	d.phrase_book = phrases(&"aldo", [
		["chiacchiera", "Si procederà, a tempo debito, alla sistemazione della fontana. Il tempo debito è da stabilire."],
	])
	_look(d, Color(0.88, 0.7, 0.6), Color(0.2, 0.22, 0.3), Color(0.18, 0.18, 0.2), Color(0.85, 0.85, 0.85), 0.98)
	social(d)
	return d


func chiara() -> NpcDefinition:
	var d := definition(&"chiara", "Chiara Rovere", 33, "La maestra. Entusiasta, corregge l'italiano di tutti, cita i poeti. Aspetta il trasferimento in città.",
		character(personality(70, 65, 90, 65, 55), [&"caloroso", &"ambiguo", &"idealista"],
			{&"verita": 70.0, &"comunita": 55.0, &"lavoro": 65.0, &"famiglia": 40.0}, [&"leggere", &"scrivere", &"bosco"], [&"osteria"]), &"casa_maestra", H.OPEN_BY_DAY, &"credenza",
		{&"nino": Vector2(50, 45), &"michele": Vector2(45, 30), &"pina": Vector2(25, 25), &"ines": Vector2(30, 30), &"ernesto": Vector2(15, 20), &"rosa": Vector2(15, 5),
			&"gigi": Vector2(15, 15), &"don_livio": Vector2(30, 35), &"giulia": Vector2(40, 30), &"ottavio": Vector2(20, 20), &"aldo": Vector2(10, 15)})
	d.pantry_start = 3
	d.needs = needs({&"socialita": &"sociability"})
	d.actions = common(&"casa_maestra", [[22.75, 24.0], [0.0, 6.75]], [[6.75, 7.25]], [[7.25, 7.75], [12.75, 13.75], [19.25, 20.25]])
	d.actions.append_array([
		at_station(act(T, &"insegnare", "Fare lezione", &"parlare", &"municipio", 1.5, 1.3, {&"scopo": 25.0, &"socialita": 12.0}, [days(LUN_SAB), window(8.25, 12.75)], [[8.5, 12.5]]), &"insegnare"),
		at_station(act(A, &"correggere", "Correggere i quaderni", &"scrivere", &"casa_maestra", 1.0, 0.9, {&"scopo": 15.0}, [days(LUN_SAB), window(14.0, 17.0)], [[14.5, 16.0]]), &"scrivere"),
		act(A, &"passeggiata", "Passeggiare col libro", &"leggere", &"piazzetta", 1.0, 0.8, {&"divertimento": 22.0, &"socialita": 6.0}, [window(16.0, 19.0)], [[17.0, 18.5]]),
		at_station(act(A, &"leggere", "Leggere a casa", &"leggere", &"casa_maestra", 1.0, 0.5, {&"divertimento": 18.0}, [window(20.0, 22.5)], [[20.5, 22.0]]), &"leggere"),
		at_station(act(A, &"poesie", "Scrivere poesie sul paese", &"scrivere", &"casa_maestra", 1.0, 1.2, {&"scopo": 18.0, &"divertimento": 6.0}, [need_c(&"scopo"), window(9.0, 21.0)], [[15.0, 17.0]]), &"scrivere"),
		sunday_mass(0.7),
	])
	d.schedule = [
		commit(&"scuola", "La scuola", &"insegnare", 8.5, 3.75, 0.95, LUN_SAB, 0.5),
		commit(&"messa", "Messa", &"messa", 10.0, 1.0, 0.5, DOMENICA),
		commit(&"quaderni", "I quaderni da correggere", &"correggere", 14.5, 1.0, 0.5, LUN_SAB, 1.0),
		bedtime(22.75),
	]
	d.workplaces = {&"municipio": "maestra"}
	d.life_goal = "Andarsene in città, a insegnare in una scuola vera. O forse no"
	d.phrase_book = phrases(&"chiara", [
		["chiacchiera", "Si dice 'a me piace', non 'a me mi piace'. Scusi, è più forte di me."],
	])
	_look(d, Color(0.95, 0.8, 0.7), Color(0.75, 0.45, 0.6), Color(0.3, 0.32, 0.45), Color(0.35, 0.2, 0.1), 0.95)
	social(d)
	return d


## Il medico (N6): il dottor Ettore Benvenuti, sopra l'ambulatorio. Riceve il martedì e il
## venerdì mattina, gli altri pomeriggi fa le visite a casa, la sera passeggia col
## bastone; ipocondriaco, si misura la febbre due volte al giorno. Al lettino
## dell'ambulatorio, quando c'è lui, il giocatore si fa curare (world/lettino.gd).
func ettore() -> NpcDefinition:
	var d := definition(&"ettore", "Dott. Ettore Benvenuti", 56, "Il medico. Parla in latinorum, fa prognosi cupe (\"vedremo, vedremo\") ed è ipocondriaco: si misura la febbre da solo.",
		character(personality(45, 40, 70, 30, 50), [&"ansioso", &"orgoglioso", &"ipocondriaco", &"vanitoso"],
			{&"lavoro": 75.0, &"verita": 45.0, &"comunita": 50.0, &"fede": 20.0}, [&"leggere", &"osteria"], [&"bosco", &"miniera"]), &"casa_ettore", H.OPEN_BY_DAY, &"comodino",
		{&"ernesto": Vector2(10, 20), &"rosa": Vector2(20, 20), &"don_livio": Vector2(25, 25), &"giulia": Vector2(20, 20), &"ottavio": Vector2(5, 10),
			&"ines": Vector2(25, 30), &"michele": Vector2(20, 15), &"gigi": Vector2(15, 15), &"pina": Vector2(20, 20), &"nino": Vector2(20, 15),
			&"aldo": Vector2(20, 25), &"chiara": Vector2(45, 30)})
	d.short_name = "Ettore"  # non "Dott.": il titolo è nel nome intero (NpcMind.first_name())
	d.pantry_start = 3
	d.needs = needs({&"socialita": &"sociability"})
	d.actions = common(&"casa_ettore", [[23.0, 24.0], [0.0, 6.75]], [[6.75, 7.25]], [[7.25, 7.75], [12.75, 13.75], [19.5, 20.5]])
	var visite := act(T, &"visite_mediche", "Visite a domicilio", &"parlare", &"", 1.0, 1.0, {&"scopo": 18.0, &"socialita": 10.0}, [days([0, 2, 3]), window(15.0, 18.0)], [[15.5, 17.0]])
	visite.target_tag = &"casa"
	visite.owner_filter = NpcAction.OwnerFilter.OTHERS
	d.actions.append_array([
		at_station(act(T, &"ambulatorio", "Ricevere in ambulatorio", &"parlare", &"ambulatorio", 1.5, 1.3, {&"scopo": 25.0, &"socialita": 10.0}, [days([1, 4]), window(8.5, 12.5)], [[9.0, 12.0]]), &"visitare"),
		visite,
		at_station(act(A, &"ricette", "Scrivere ricette e referti", &"scrivere", &"ambulatorio", 1.0, 1.2, {&"scopo": 18.0}, [need_c(&"scopo"), window(8.0, 19.0)], [[10.0, 11.5], [14.5, 15.5]]), &"scrivere"),
		act(A, &"febbre", "Misurarsi la febbre", &"seduto", &"casa_ettore", 0.25, 0.9, {&"scopo": 4.0, &"divertimento": 2.0}, [window(7.0, 22.5)], [[7.75, 8.25], [21.5, 22.0]]),
		act(A, &"passeggiata", "Passeggiata col bastone", &"guardarsi_intorno", &"piazzetta", 1.0, 0.8, {&"divertimento": 18.0, &"socialita": 14.0}, [window(17.0, 19.5)], [[17.5, 18.5]]),
		act(A, &"riviste", "Leggere le riviste mediche", &"leggere", &"casa_ettore", 1.0, 0.6, {&"divertimento": 15.0, &"scopo": 6.0}, [window(20.0, 22.75)], [[20.5, 22.0]]),
		cards(),
	])
	d.schedule = [
		commit(&"ambulatorio", "L'ambulatorio", &"ambulatorio", 9.0, 3.0, 0.9, [1, 4] as Array[int], 0.5),
		commit(&"visite", "Le visite a domicilio", &"visite_mediche", 15.5, 1.5, 0.6, [0, 2, 3] as Array[int], 1.0),
		commit(&"passeggiata", "La passeggiata", &"passeggiata", 17.5, 0.75, 0.4, TUTTI, 1.0),
		commit(&"carte", "Carte all'osteria", &"carte", 21.0, 1.25, 0.6, GIOVEDI),
		bedtime(23.0),
	]
	d.workplaces = {&"ambulatorio": "medico"}
	d.life_goal = "Che almeno una volta, prima di andare in pensione, qualcuno lo chiami \"professore\""
	d.phrase_book = phrases(&"ettore", [
		["chiacchiera", "Vedremo, vedremo. In medicina tutto si vede, prima o poi. Di solito poi."],
	])
	_look(d, Color(0.9, 0.75, 0.65), Color(0.85, 0.85, 0.82), Color(0.25, 0.25, 0.28), Color(0.55, 0.55, 0.55), 0.97)
	social(d)
	return d


## Il margaro (N7): Tóni Gallo, 70 anni, nella baita fuori paese con la capra Bianchina che
## lo segue dappertutto (data/animali/bianchina.tres, follows_owner). All'alba munge e fa la
## toma alla caldaia, poi porta Bianchina all'alpeggio; il martedì e il sabato scende in
## paese a portare la toma alla Pina e a bere un bicchiere. Fuma tanto: una canna al
## pascolo, la pipa con le cime la sera; le cime le raccoglie dalle sue piante dietro il
## recinto (pianta_canapa, scheda 16). Di notte vede chi gira nel bosco e non lo dice.
func toni() -> NpcDefinition:
	var d := definition(&"toni", "Tóni Gallo", 70, "Il margaro. Vive in baita con la capra Bianchina, parla per proverbi e grugniti, più alla capra che alle persone. Fuma parecchio, e non solo tabacco.",
		character(personality(20, 35, 30, 35, 60), [&"taciturno", &"burbero", &"leale", &"superstizioso", &"testardo"],
			{&"lavoro": 80.0, &"verita": 55.0, &"comunita": 15.0, &"soldi": 30.0}, [&"bestie", &"alpeggio", &"canapa", &"bosco"], [&"municipio", &"piazzetta"]), &"baita_margaro", H.KEY_UNDER_MAT, &"sotto_zerbino",
		{&"ernesto": Vector2(40, 45), &"rosa": Vector2(10, 10), &"don_livio": Vector2(5, 10), &"giulia": Vector2(10, 5), &"ottavio": Vector2(-10, 25),
			&"ines": Vector2(20, 20), &"michele": Vector2(30, 25), &"gigi": Vector2(15, 10), &"pina": Vector2(25, 30), &"nino": Vector2(15, 10),
			&"aldo": Vector2(-10, 0), &"chiara": Vector2(10, 10), &"ettore": Vector2(0, 5)})
	d.short_name = "Tóni"
	d.pantry_start = 4
	d.needs = needs({&"socialita": &"sociability"})
	for i in CANNE_ON_HIM:
		d.starting_items.append(load("res://data/items/canna.tres"))
	d.starting_items.append(load("res://data/items/pipa.tres"))
	d.starting_items.append(load("res://data/items/coltello.tres"))  # il coltello da margaro
	d.actions = common(&"baita_margaro", [[21.25, 24.0], [0.0, 4.75]], [[4.75, 5.25]], [[5.25, 5.75], [19.0, 19.75]])
	var canna := act(A, &"canna", "Una canna al pascolo", &"fumare", &"alpeggio", 0.5, 1.0, {&"divertimento": 20.0}, [window(13.0, 15.5)], [[13.25, 14.0]])
	canna.prop = &"canna"
	canna.consumes_item = &"canna"
	var pipa := act(A, &"pipa", "La pipa della sera", &"fumare", &"baita_margaro", 0.5, 1.0, {&"divertimento": 20.0}, [window(19.0, 20.75)], [[19.5, 20.25]])
	pipa.prop = &"pipa"
	pipa.consumes_item = &"cime_canapa"
	var piante := act(A, &"piante", "Curare le piante dietro il recinto", &"accovacciato", &"canapaia", 0.5, 1.0, {&"scopo": 8.0, &"divertimento": 4.0}, [window(16.5, 19.0)], [[17.0, 18.0]])
	piante.pick_up_item = &"cime_canapa"
	piante.pick_up_limit = 3
	d.actions.append_array([
		at_station(act(A, &"mungere", "Mungere Bianchina", &"mungere", &"alpeggio", 0.5, 1.2, {&"scopo": 15.0}, [window(5.5, 7.5)], [[6.0, 6.6]]), &"mungere"),
		at_station(act(A, &"toma", "Fare la toma alla caldaia", &"cucinare", &"baita_margaro", 1.5, 1.3, {&"scopo": 25.0}, [window(6.5, 10.0)], [[7.25, 8.75]]), &"caseificare"),
		act(A, &"pascolo", "All'alpeggio con Bianchina", &"guardarsi_intorno", &"alpeggio", 3.0, 1.3, {&"scopo": 10.0, &"divertimento": 10.0, &"socialita": 6.0}, [window(9.0, 17.0)], [[10.0, 14.5]]),
		act(A, &"pranzo_sacco", "Pane e toma al pascolo", &"mangiare", &"alpeggio", 0.5, 1.2, {&"fame": 90.0}, [need_c(&"fame"), window(11.5, 14.5)], [[12.0, 13.0]]),
		with_animal(act(A, &"bianchina", "Parlare con Bianchina", &"parlare", &"baita_margaro", 0.75, 0.7, {&"socialita": 25.0, &"divertimento": 15.0}, [need_c(&"socialita"), window(18.5, 20.75)], [[20.25, 20.75]]), &"bianchina"),
		act(T, &"toma_pina", "Portare la toma alla Pina", &"parlare", &"negozio", 0.5, 1.2, {&"scopo": 15.0, &"socialita": 8.0}, [days([1, 5]), window(15.5, 17.5)], [[15.75, 16.5]]),
		act(T, &"osteria", "Un bicchiere all'osteria", &"parlare", &"osteria", 1.0, 0.3, {&"socialita": 15.0, &"divertimento": 10.0}, [days([1, 5]), window(16.0, 19.5)], [[16.5, 18.5]]),
		canna, pipa, piante,
		# solo quando Bianchina sparisce (storylet bianchina_sparisce): la voce d'agenda la chiama
		act(A, &"cercare", "Cercare Bianchina", &"chiamare_aiuto", &"bosco", 1.5, 0.0, {&"scopo": 10.0}, [], []),
	])
	d.schedule = [
		commit(&"mungitura", "Mungere Bianchina", &"mungere", 6.0, 0.6, 0.8, TUTTI, 0.75),
		commit(&"toma", "La toma", &"toma", 7.25, 1.5, 0.9, TUTTI, 0.75),
		commit(&"alpeggio", "All'alpeggio", &"pascolo", 10.0, 4.0, 0.7, TUTTI, 1.25),
		commit(&"paese", "La toma alla Pina", &"toma_pina", 15.75, 0.5, 0.7, [1, 5] as Array[int], 1.0),
		commit(&"osteria", "Il bicchiere in paese", &"osteria", 16.5, 1.25, 0.5, [1, 5] as Array[int], 1.0),
		bedtime(21.25),
	]
	d.workplaces = {&"baita_margaro": "casaro", &"alpeggio": "pastore"}
	d.life_goal = "Finire i suoi giorni lassù con Bianchina, senza che il comune mandi mai nessuno a contargli le capre"
	d.phrase_book = phrases(&"toni", [
		["chiacchiera", "Chi va piano va sano e va lontano. E chi va in paese torna stanco."],
	])
	_look(d, Color(0.78, 0.58, 0.45), Color(0.38, 0.3, 0.22), Color(0.26, 0.23, 0.19), Color(0.88, 0.88, 0.85), 0.93)
	social(d)
	return d


## L'appuntato (N8, scheda 15): Salvatore Cuccurullo, 31 anni, napoletano, sopra la caserma.
## La mattina i verbali in ufficio, il pomeriggio il giro di pattuglia, la sera telefona a
## casa. Ha sempre freddo e nostalgia del mare. Fuma sigarette in pubblico; la cocaina la
## prende di nascosto, di sopra, dall'armadio dei reperti (scheda 16). È lui che fa
## rispettare la legge (Justice: workplaces caserma): multe e cella.
func cuccurullo() -> NpcDefinition:
	var d := definition(&"cuccurullo", "App. Salvatore Cuccurullo", 31, "L'appuntato. Formale e verbalizzante (\"si dà atto che\", \"favorisca i documenti\"), napoletano, ha sempre freddo e nostalgia del mare. Arresta chi fa del male alla gente.",
		character(personality(50, 30, 80, 40, 60), [&"orgoglioso", &"ansioso", &"idealista", &"vanitoso"],
			{&"lavoro": 80.0, &"verita": 60.0, &"famiglia": 70.0, &"comunita": 40.0}, [&"mare", &"osteria", &"cocaina"], [&"bosco", &"freddo"]), &"casa_cuccurullo", H.OPEN_BY_DAY, &"comodino",
		{&"aldo": Vector2(0, 5), &"chiara": Vector2(50, 40), &"ettore": Vector2(20, 25), &"rosa": Vector2(20, 20), &"don_livio": Vector2(15, 20),
			&"ernesto": Vector2(5, 10), &"ines": Vector2(15, 15), &"michele": Vector2(5, 5), &"gigi": Vector2(15, 15), &"pina": Vector2(20, 20),
			&"nino": Vector2(25, 20), &"giulia": Vector2(10, 10), &"ottavio": Vector2(5, 10), &"toni": Vector2(0, 5)})
	d.short_name = "Cuccurullo"  # non "App.": il titolo è nel nome intero (NpcMind.first_name())
	d.pantry_start = 3
	d.needs = needs({&"socialita": &"sociability"})
	d.starting_items.append(load("res://data/items/chiave_cella.tres"))
	# l'arma di servizio (scheda 17, LawForce): in tasca, la tira fuori solo se serve
	d.starting_items.append(load("res://data/items/pistola.tres"))
	for i in SIGARETTE_ON_HIM:
		d.starting_items.append(load("res://data/items/sigaretta.tres"))
	for i in COCA_ON_HIM:
		d.starting_items.append(load("res://data/items/cocaina.tres"))
	d.actions = common(&"casa_cuccurullo", [[23.0, 24.0], [0.0, 6.5]], [[6.5, 7.0]], [[7.0, 7.5], [12.75, 13.75], [19.25, 20.25]])
	var sigaretta := act(A, &"sigaretta", "Una sigaretta in ufficio", &"fumare", &"caserma", 0.25, 0.9, {&"divertimento": 10.0}, [window(10.5, 18.5)], [[11.0, 11.5], [17.75, 18.25]])
	sigaretta.prop = &"sigaretta"
	sigaretta.consumes_item = &"sigaretta"
	var coca := act(A, &"reperti", "Di sopra, a controllare i reperti", &"armeggiare", &"casa_cuccurullo", 0.25, 0.8, {&"divertimento": 15.0, &"energia": 10.0}, [window(13.75, 15.0)], [[14.0, 14.5]])
	coca.consumes_item = &"cocaina"
	d.actions.append_array([
		at_station(act(A, &"verbali", "Scrivere i verbali", &"scrivere", &"caserma", 1.5, 1.3, {&"scopo": 25.0}, [days(LUN_SAB), window(8.0, 12.5)], [[8.5, 12.0]]), &"scrivere"),
		act(T, &"pattuglia", "Il giro di pattuglia", &"guardarsi_intorno", &"piazzetta", 1.0, 1.1, {&"scopo": 15.0, &"socialita": 10.0}, [window(15.0, 18.0)], [[15.5, 17.0]]),
		act(A, &"telefonata", "Telefonare a casa, a Napoli", &"parlare", &"casa_cuccurullo", 0.5, 0.9, {&"socialita": 25.0, &"divertimento": 8.0}, [window(20.25, 22.5)], [[20.5, 21.25]]),
		act(T, &"osteria", "Un caffè corretto all'osteria", &"bere_seduto", &"osteria", 0.75, 0.5, {&"socialita": 15.0, &"sete": 6.0}, [days([2, 5] as Array[int]), window(18.25, 20.0)], [[18.5, 19.25]]),
		at_station(act(A, &"rapporti", "Scrivere rapporti che nessuno leggerà", &"scrivere", &"caserma", 1.0, 1.1, {&"scopo": 18.0}, [need_c(&"scopo"), window(8.0, 19.0)], [[13.75, 15.0]]), &"scrivere"),
		sigaretta, coca,
		sunday_mass(0.8),
	])
	d.schedule = [
		commit(&"ufficio", "L'ufficio in caserma", &"verbali", 8.5, 3.5, 0.9, LUN_SAB, 0.5),
		commit(&"pattuglia", "Il giro di pattuglia", &"pattuglia", 15.5, 1.0, 0.7, TUTTI, 1.0),
		commit(&"messa", "Messa", &"messa", 10.0, 1.0, 0.5, DOMENICA),
		commit(&"telefonata", "La telefonata a casa", &"telefonata", 20.5, 0.5, 0.6, TUTTI, 1.0),
		bedtime(23.0),
	]
	d.workplaces = {&"caserma": "appuntato"}
	d.life_goal = "Farsi trasferire al mare, e diventare maresciallo davvero prima che sua madre venga a trovarlo"
	d.phrase_book = phrases(&"cuccurullo", [
		["chiacchiera", "Si dà atto che oggi fa freddo. Pure oggi. Al paese mio a quest'ora si fa il bagno."],
	])
	_look(d, Color(0.85, 0.68, 0.55), Color(0.12, 0.14, 0.22), Color(0.12, 0.14, 0.22), Color(0.1, 0.08, 0.07), 0.96)
	social(d)
	return d


## Bill (N9, scheda 16 sezione 3 e scheda 17 sezione 6): il tossico, sui trent'anni. Non ha
## casa: dorme nel sacco a pelo sotto una tettoia di lamiera vicino alla fermata (il luogo
## `riparo_bill`, che per la simulazione è casa sua: lì lo vanno a trovare). Vive di notte:
## la metanfetamina lo tiene sveglio (energia), va a dormire verso le tre e si alza alle
## undici. Chiede spiccioli in piazza, alle due e mezza aspetta "quello della corriera"
## che gli porta la roba (NpcAction.gains), si fa tre volte al giorno, la sera scrocca
## all'osteria e poi gira per il paese vuoto. Vende quello che ha in tasca (Appraisal: è
## `lunatico`, il prezzo cambia con l'umore). Non ha un gabinetto: la fa per strada
## (`pipi_fuori`, animazione `orinare`), si prende le multe dell'ordinanza e, non avendo
## i soldi, le sconta in cella. Impulsività appena sotto la soglia delle sfuriate: i
## rancori li sfoga rubando (NpcTheft). Se resta senza roba va in astinenza (Dependence).
func bill() -> NpcDefinition:
	var d := definition(&"bill", "Bill", 29, "Vive per strada, sotto una tettoia vicino alla fermata. Magro, sempre in movimento, parla a scatti e chiama tutti \"capo\". Chiede spiccioli, e vende certa roba.",
		character(personality(60, 20, 55, 50, 15), [&"lunatico", &"inquieto", &"stralunato"],
			{&"soldi": 70.0, &"comunita": 10.0, &"verita": 15.0}, [&"metanfetamina", &"cocaina", &"canapa", &"alcol", &"nicotina", &"fermata"], [&"caserma", &"municipio"]), &"riparo_bill", H.OPEN_BY_DAY, &"",
		{&"don_livio": Vector2(20, 25), &"toni": Vector2(20, 15), &"rosa": Vector2(10, 5), &"gigi": Vector2(15, 10), &"nino": Vector2(15, 10),
			&"michele": Vector2(5, 5), &"ottavio": Vector2(5, 5), &"giulia": Vector2(10, 0), &"chiara": Vector2(10, 5), &"ettore": Vector2(0, 0),
			&"ernesto": Vector2(-5, 0), &"ines": Vector2(0, 0), &"pina": Vector2(-5, -5), &"aldo": Vector2(-10, -20), &"cuccurullo": Vector2(-10, -25)})
	d.pantry_start = 0
	d.needs = needs({&"socialita": &"sociability"})
	for row: Array in [[&"metanfetamina", BILL_METH], [&"cocaina", BILL_COCA], [&"canna", BILL_CANNE]]:
		for i in int(row[1]):
			d.starting_items.append(load("res://data/items/%s.tres" % row[0]))
	# niente casa: il sacco a pelo, la fontana, quello che c'è nel sacchetto, e per strada il resto
	var dormire := sleep_action([[3.0, 9.0]])
	(dormire.considerations.back() as TimeWindowConsideration).open_hour = 2.5  # lui a letto ci va all'alba
	(dormire.considerations.back() as TimeWindowConsideration).close_hour = 9.0
	dormire.considerations.remove_at(0)  # crolla quando è ora, non quando è stanco: la roba lo tiene su
	var pipi := toilet_action()
	pipi.id = &"pipi_fuori"
	pipi.display_name = "Farla per strada"
	pipi.animation = &"orinare"
	pipi.station = &""
	pipi.target_tag = &"strada"
	pipi.home_preference = 1.0
	var roba := act(A, &"roba", "Farsi, dietro la tettoia", &"armeggiare", &"riparo_bill", 0.25, 0.3, {&"divertimento": 30.0}, [], [[11.25, 12.0], [16.75, 17.5], [20.0, 20.75]])
	roba.consumes_item = &"metanfetamina"
	var corriera := act(A, &"corriera", "Aspettare quello della corriera", &"guardarsi_intorno", &"fermata", 0.75, 1.3, {&"scopo": 25.0}, [days(LUN_SAB), window(14.0, 16.5)], [[14.5, 15.5]])
	corriera.gains = {&"metanfetamina": BILL_DELIVERY}
	corriera.gains_limit = BILL_STASH
	corriera.considerations.append(supply(false))  # finché il giro della città va (DrugSupply)
	# se il giro si rompe (Aldo morto o in cella): la domenica mattina da Ernesto, di nascosto
	var da_ernesto := act(A, &"roba_ernesto", "Prendere la roba dal vecchio con la barba", &"guardarsi_intorno", &"fermata", 0.5, 1.5, {&"scopo": 25.0}, [days(DOMENICA), window(10.5, 12.0), supply(true)], [[11.0, 11.5]])
	da_ernesto.gains = {&"metanfetamina": BILL_DELIVERY}
	da_ernesto.gains_limit = BILL_STASH
	d.actions = [
		dormire, thirsty_drink(), pipi,
		act(A, &"avanzi", "Mangiare quello che c'è nel sacchetto", &"mangiare", &"riparo_bill", 0.5, 1.0, {&"fame": 80.0, &"bagno": MEAL_FILLS}, [need_c(&"fame")], [[11.0, 11.5], [20.0, 20.75]]),
		osteria_meal(0.4),
		act(A, &"sciacquarsi", "Sciacquarsi alla fontana", &"lavarsi", &"piazzetta", 0.25, 0.5, {&"igiene": 160.0}, [need_c(&"igiene")], []),
		act(A, &"riposare", "Stare seduto", &"seduto", &"", 0.5, 0.1, {&"energia": 2.0}, [], []),
		act(T, &"elemosina", "Chiedere spiccioli in piazza", &"parlare", &"piazzetta", 1.5, 1.2, {&"scopo": 20.0, &"socialita": 12.0}, [window(11.5, 14.5)], [[12.0, 14.0]]),
		act(A, &"panchina", "Stare sulla panchina della fermata", &"seduto", &"fermata", 1.0, 0.6, {&"energia": 3.0, &"divertimento": 10.0, &"scopo": 5.0}, [], [[15.5, 16.5], [2.0, 3.0]]),
		act(A, &"bighellonare", "Bighellonare in piazza", &"guardarsi_intorno", &"piazzetta", 1.0, 0.8, {&"divertimento": 15.0, &"socialita": 12.0, &"scopo": 6.0}, [window(16.0, 21.0)], [[17.5, 20.0]]),
		act(A, &"osteria", "Scroccare un bicchiere all'osteria", &"parlare", &"osteria", 1.0, 0.6, {&"socialita": 18.0, &"divertimento": 18.0}, [need_c(&"socialita"), window(20.5, 23.5)], [[21.0, 22.75]]),
		act(A, &"giro_notte", "Girare per il paese di notte", &"guardarsi_intorno", &"piazzetta", 1.0, 0.7, {&"divertimento": 14.0, &"scopo": 10.0}, [window(23.5, 3.0)], [[0.0, 2.0]]),
		roba, corriera, da_ernesto,
	]
	d.schedule = [
		commit(&"elemosina", "Gli spiccioli in piazza", &"elemosina", 12.0, 1.5, 0.5, TUTTI, 1.5),
		commit(&"corriera", "Quello della corriera", &"corriera", 14.5, 0.75, 0.8, LUN_SAB, 1.5),
		commit(&"giro", "Il giro in piazza", &"bighellonare", 18.0, 1.0, 0.3, TUTTI, 1.5),
		commit(&"letto", "Nel sacco a pelo", &"dormire", 3.0, 6.0, 0.4, TUTTI, 1.5),
	]
	d.workplaces = {}
	d.life_goal = "Arrivare a domani. E dopodomani, se avanza qualcosa"
	d.phrase_book = phrases(&"bill", [
		["chiacchiera", "Capo, capo. Ce l'hai un euro? Due? Facciamo due, capo."],
	])
	_look(d, Color(0.8, 0.66, 0.56), Color(0.42, 0.4, 0.3), Color(0.22, 0.24, 0.3), Color(0.5, 0.42, 0.25), 0.99)
	social(d)
	return d


static func _look(d: NpcDefinition, skin: Color, shirt: Color, pants: Color, hair: Color, h: float) -> void:
	d.skin_color = skin
	d.shirt_color = shirt
	d.pants_color = pants
	d.hair_color = hair
	d.height_scale = h


## Pettinatura, copricapo e capi in più di ognuno (vedi CharacterOutfit): [pettinatura, copricapo,
## capi, colore dei capi]. I colori sono smorzati: i caldi vivi stanno solo su superfici piccole.
## Tempra di ognuno (richiesta dell'utente del 12/12/2026): [coraggio, rancore,
## gratitudine] 0..100, 50 = come tutti. Coraggio: Ernesto, Ottavio e Tóni affrontano,
## Gigi, Ettore, Aldo e Don Livio (ansioso) cedono; Michele gira da solo nel bosco di notte. Rancore: Ernesto
## e Pina se la legano al dito per mesi, Nino dimentica in un giorno, Don Livio perdona.
const TEMPRA := {
	&"ernesto": [85, 90, 40], &"ottavio": [80, 50, 60], &"toni": [70, 60, 50],
	&"cuccurullo": [65, 45, 55], &"michele": [60, 30, 40], &"don_livio": [30, 15, 80],
	&"giulia": [50, 40, 55], &"pina": [50, 90, 50], &"rosa": [45, 45, 75],
	&"chiara": [45, 40, 65], &"ines": [40, 55, 60], &"nino": [40, 5, 45],
	&"bill": [35, 35, 70], &"aldo": [30, 65, 35], &"gigi": [25, 50, 55],
	&"ettore": [25, 40, 60],
}


static func patch_tempra(d: NpcDefinition) -> NpcDefinition:
	var row: Array = TEMPRA[d.id]
	d.personality.courage = float(row[0])
	d.personality.grudge = float(row[1])
	d.personality.gratitude = float(row[2])
	return d


const ASPETTI := {
	&"rosa": [&"crocchia", &"", [&"gonna", &"grembiule"], Color(0.82, 0.8, 0.74)],
	&"don_livio": [&"calvo", &"", [&"tonaca"], Color(0.1, 0.1, 0.12)],
	&"giulia": [&"codino", &"", [&"sciarpa"], Color(0.78, 0.45, 0.25)],
	&"ottavio": [&"", &"coppola", [&"gilet", &"orecchie"], Color(0.3, 0.33, 0.24)],
	&"ernesto": [&"", &"coppola", [&"gilet_v", &"contadino", &"nasone"], Color(0.5, 0.4, 0.28)],
	&"ines": [&"crocchia", &"", [&"gonna", &"grembiule"], Color(0.3, 0.4, 0.5)],
	&"michele": [&"lunghi", &"", [], Color(0.3, 0.3, 0.3)],
	&"gigi": [&"calvo", &"", [&"pancia", &"grembiule", &"nasone"], Color(0.85, 0.84, 0.78)],
	&"pina": [&"lunghi", &"", [&"grembiule"], Color(0.84, 0.82, 0.74)],
	&"nino": [&"", &"lana", [&"orecchie"], Color(0.28, 0.4, 0.62)],
	&"aldo": [&"calvo", &"", [&"pancia", &"fascia", &"nasone"], Color(0.3, 0.3, 0.3)],
	&"chiara": [&"lunghi", &"", [&"gonna", &"occhiali"], Color(0.36, 0.3, 0.45)],
	&"ettore": [&"calvo", &"", [&"camice", &"occhiali"], Color(0.3, 0.3, 0.3)],
	&"toni": [&"", &"cappello", [&"gilet", &"sciarpa", &"nasone"], Color(0.34, 0.38, 0.26)],
	&"cuccurullo": [&"", &"kepi", [&"pancia", &"orecchie"], Color(0.14, 0.16, 0.26)],
	&"bill": [&"", &"lana", [&"sciarpa", &"orecchie"], Color(0.4, 0.36, 0.24)],
}


## Abiti alternativi (NpcDefinition.looks, scelti da OutfitRules): per ora solo Ernesto.
const ABITI := {
	&"ernesto": {
	"lavoro": {"shirt": Color(0.46, 0.5, 0.4, 1), "pants": Color(0.4, 0.32, 0.24, 1), "shoes": Color(0.25, 0.18, 0.12, 1), "accent": Color(0.36, 0.25, 0.17, 1), "outfit": [&"bretelle", &"maniche_su", &"stivali", &"nasone"]},
	"lavoro_grembiule": {"shirt": Color(0.46, 0.5, 0.4, 1), "pants": Color(0.4, 0.32, 0.24, 1), "shoes": Color(0.25, 0.18, 0.12, 1), "accent": Color(0.36, 0.25, 0.17, 1), "outfit": [&"bretelle", &"maniche_su", &"grembiule", &"stivali", &"nasone"]},
	"pigiama": {"shirt": Color(0.7, 0.74, 0.84, 1), "pants": Color(0.64, 0.68, 0.8, 1), "shoes": Color(0.55, 0.22, 0.2, 1), "accent": Color(0.92, 0.92, 0.9, 1), "headwear": &"lana", "outfit": [&"pigiama", &"nasone"]}
},
}


static func patch_aspetto(d: NpcDefinition) -> NpcDefinition:
	var row: Array = ASPETTI[d.id]
	d.hair_style = row[0]
	d.headwear = row[1]
	var garments: Array[StringName] = []
	for g: StringName in row[2]:
		garments.append(g)
	d.outfit = garments
	d.accent_color = row[3]
	if ABITI.has(d.id):
		d.looks = ABITI[d.id].duplicate(true)
	return d

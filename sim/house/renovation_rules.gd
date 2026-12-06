class_name RenovationRules
extends RefCounted
## Le regole dei lavori sulla casa della zia (scheda 21). Logica pura: è l'unica porta
## da cui cambia HouseState (docs/ARCHITETTURA.md, R6).
##
## Un lavoro si fa in tre tempi, tutti a pezzi:
## 1. portare i materiali al cantiere (deliver(): escono dalle tasche con
##    Inventory.consume() e restano contati nel lavoro, anche un pezzo alla volta);
## 2. lavorarci con gli attrezzi addosso (work(): le ore del giocatore);
## 3. dove serve, farsi dare una mano da un abitante (add_help(): le ore che il suo
##    aiuto è valso; chi viene e quanto rende lo dice RenovationHelp).
## Finito l'ultimo pezzo il lavoro è fatto per sempre e dà alla casa i suoi effetti.

## Le parti della casa, nell'ordine in cui si leggono.
const AREAS: Array[StringName] = [&"tetto", &"finestre", &"stufa", &"letto", &"acqua"]
const AREA_NAMES := {&"tetto": "Il tetto", &"finestre": "Le finestre", &"stufa": "La stufa", &"letto": "Il letto", &"acqua": "L'acqua"}
## Cosa dà una casa sistemata, da 0 a 1 ciascuno.
const SHELTER := &"riparo"  # non ci piove dentro
const WARMTH := &"tepore"  # tiene il caldo
const REST := &"riposo"  # ci si dorme bene
const WATER := &"acqua"  # acqua pulita in casa
const EFFECTS: Array[StringName] = [SHELTER, WARMTH, REST, WATER]

enum Status {
	LOCKED,  ## aspetta un altro lavoro
	MATERIALS,  ## mancano materiali al cantiere
	READY,  ## c'è tutto: si può cominciare
	UNDERWAY,  ## cominciato
	NEEDS_HELP,  ## la parte del giocatore è fatta: il resto chiede due mani in più
	DONE,
}

const STATUS_TEXT := {
	Status.LOCKED: "prima c'è altro da fare", Status.MATERIALS: "mancano i materiali",
	Status.READY: "si può cominciare", Status.UNDERWAY: "a metà",
	Status.NEEDS_HELP: "serve una mano", Status.DONE: "fatto",
}
## Sotto questo scarto un lavoro è finito (le ore sono decimali).
const EPS := 0.001


## A che punto è un lavoro.
static func status(job: RenovationJob, state: HouseState) -> Status:
	if state.is_done(job.id):
		return Status.DONE
	for id in job.requires:
		if not state.is_done(id):
			return Status.LOCKED
	if not missing(job, state).is_empty():
		return Status.MATERIALS
	if player_room(job, state) <= EPS:
		return Status.NEEDS_HELP
	return Status.UNDERWAY if hours_done(job, state) > EPS else Status.READY


## I lavori che mancano prima di poter cominciare questo.
static func blockers(job: RenovationJob, state: HouseState) -> Array[StringName]:
	return job.requires.filter(func(id: StringName) -> bool: return not state.is_done(id))


## I materiali che mancano ancora al cantiere: item_id -> pezzi.
static func missing(job: RenovationJob, state: HouseState) -> Dictionary:
	var out := {}
	for item_id in job.material_ids():
		var lack := job.needs(item_id) - state.delivered_of(job.id, item_id)
		if lack > 0:
			out[item_id] = lack
	return out


## Cosa di utile per il lavoro c'è in `inventory`: item_id -> pezzi che si possono
## portare adesso (mai più di quelli che mancano).
static func deliverable(job: RenovationJob, state: HouseState, inventory: Inventory) -> Dictionary:
	var out := {}
	if inventory == null or state.is_done(job.id):
		return out
	var lack := missing(job, state)
	for item_id: StringName in lack:
		var n := mini(inventory.count(item_id), int(lack[item_id]))
		if n > 0:
			out[item_id] = n
	return out


## Porta al cantiere quello che `inventory` ha di utile per il lavoro: i pezzi escono
## dalle tasche (Inventory.consume) e restano contati nel lavoro. Si può fare anche
## prima che il lavoro sia sbloccato: i materiali aspettano lì. Restituisce cosa è
## stato portato (item_id -> pezzi).
static func deliver(job: RenovationJob, state: HouseState, inventory: Inventory, by: StringName, now: float) -> Dictionary:
	var moved := {}
	var todo := deliverable(job, state, inventory)
	for item_id: StringName in todo:
		var n := 0
		for i in int(todo[item_id]):
			if not Inventory.consume(inventory.find(item_id), inventory, by, now):
				break
			n += 1
		if n > 0:
			moved[item_id] = n
			var pile: Dictionary = state.delivered.get(job.id, {})
			pile[item_id] = int(pile.get(item_id, 0)) + n
			state.delivered[job.id] = pile
	return moved


## Gli attrezzi del lavoro che `inventory` non ha.
static func missing_tools(job: RenovationJob, inventory: Inventory) -> Array[StringName]:
	return job.tools.filter(func(id: StringName) -> bool: return inventory == null or inventory.count(id) <= 0)


## Le ore fatte in tutto (giocatore e aiuti), mai più di quelle del lavoro.
static func hours_done(job: RenovationJob, state: HouseState) -> float:
	return minf(state.player_hours_on(job.id) + state.help_hours_on(job.id), job.hours)


static func hours_left(job: RenovationJob, state: HouseState) -> float:
	return 0.0 if state.is_done(job.id) else maxf(job.hours - hours_done(job, state), 0.0)


## Quanto del lavoro è fatto, da 0 a 1.
static func progress(job: RenovationJob, state: HouseState) -> float:
	if state.is_done(job.id):
		return 1.0
	return clampf(hours_done(job, state) / job.hours, 0.0, 1.0) if job.hours > 0.0 else 0.0


## Le ore d'aiuto che mancano ancora per forza (quelle che il giocatore non può fare da solo).
static func help_owed(job: RenovationJob, state: HouseState) -> float:
	return maxf(job.min_help_hours - state.help_hours_on(job.id), 0.0)


## Quante ore può ancora metterci il giocatore: quello che resta, meno la parte che
## deve venire da un aiuto.
static func player_room(job: RenovationJob, state: HouseState) -> float:
	return maxf(hours_left(job, state) - help_owed(job, state), 0.0)


## Perché il giocatore non può lavorarci adesso ("" se può). Per avvisi e suggerimenti.
static func why_not(job: RenovationJob, state: HouseState, inventory: Inventory) -> String:
	match status(job, state):
		Status.DONE:
			return "È già fatto."
		Status.LOCKED:
			return "Prima c'è altro da fare."
		Status.MATERIALS:
			return "Mancano i materiali."
		Status.NEEDS_HELP:
			return "Da solo più di così non si fa: serve una mano."
	if not missing_tools(job, inventory).is_empty():
		return "Mancano gli attrezzi."
	return ""


## Il giocatore (o chi per lui: `inventory` è di chi lavora) ci mette `hours` ore.
## Restituisce le ore andate davvero nel lavoro (0 se non si può: vedi why_not()).
static func work(job: RenovationJob, state: HouseState, inventory: Inventory, hours: float, now: float) -> float:
	if hours <= 0.0 or why_not(job, state, inventory) != "":
		return 0.0
	var used := minf(hours, player_room(job, state))
	state.player_hours[job.id] = state.player_hours_on(job.id) + used
	_close_if_done(job, state, now)
	return used


## Un aiuto può servire: i materiali ci sono tutti e resta da fare.
static func can_use_help(job: RenovationJob, state: HouseState) -> bool:
	return status(job, state) in [Status.READY, Status.UNDERWAY, Status.NEEDS_HELP]


## `npc_id` ha dato una mano per `hours` ore, e un'ora sua ne vale `factor`
## (RenovationHelp.factor()). Restituisce le ore che il suo aiuto è valso.
static func add_help(job: RenovationJob, state: HouseState, npc_id: StringName, hours: float, factor: float, now: float) -> float:
	if hours <= 0.0 or factor <= 0.0 or npc_id == &"" or not can_use_help(job, state):
		return 0.0
	var worth := minf(hours * factor, hours_left(job, state))
	var by: Dictionary = state.help_hours.get(job.id, {})
	by[npc_id] = float(by.get(npc_id, 0.0)) + worth
	state.help_hours[job.id] = by
	_close_if_done(job, state, now)
	return worth


static func _close_if_done(job: RenovationJob, state: HouseState, now: float) -> void:
	if not state.is_done(job.id) and job.hours - hours_done(job, state) <= EPS and help_owed(job, state) <= EPS:
		state.done_at[job.id] = now


## Quanto la casa ha di un effetto (SHELTER, WARMTH, REST, WATER), da 0 a 1: la somma
## di quello che danno i lavori finiti.
static func level(catalog: RenovationCatalog, state: HouseState, effect: StringName) -> float:
	var total := 0.0
	for job: RenovationJob in catalog.jobs.values():
		if state.is_done(job.id):
			for key: Variant in job.effects:
				if StringName(key) == effect:
					total += float(job.effects[key])
	return clampf(total, 0.0, 1.0)


## Quanto è sistemata la casa in tutto, da 0 a 1 (la media dei quattro effetti).
static func comfort(catalog: RenovationCatalog, state: HouseState) -> float:
	var total := 0.0
	for effect in EFFECTS:
		total += level(catalog, state, effect)
	return total / EFFECTS.size()


static func done_count(catalog: RenovationCatalog, state: HouseState) -> int:
	var n := 0
	for id: StringName in catalog.jobs:
		if state.is_done(id):
			n += 1
	return n


## Tutta la casa è sistemata.
static func is_finished(catalog: RenovationCatalog, state: HouseState) -> bool:
	return not catalog.jobs.is_empty() and done_count(catalog, state) == catalog.jobs.size()


## Il prossimo lavoro a cui mettere mano: il primo, nell'ordine del catalogo, che non è
## fatto e non aspetta altri lavori (null a casa finita).
static func next_job(catalog: RenovationCatalog, state: HouseState) -> RenovationJob:
	for job in catalog.ordered():
		if status(job, state) not in [Status.DONE, Status.LOCKED]:
			return job
	return null


## Una riga per lavoro, per il taccuino e per F3:
## "Rimettere le piode: mancano i materiali (pioda 5, calce 1)".
static func line(job: RenovationJob, state: HouseState) -> String:
	var st := status(job, state)
	var text := "%s: %s" % [job.label, STATUS_TEXT[st]]
	match st:
		Status.MATERIALS:
			var parts: Array[String] = []
			var lack := missing(job, state)
			for item_id in job.material_ids():
				if lack.has(item_id):
					parts.append("%s %d" % [item_id, lack[item_id]])
			text += " (%s)" % ", ".join(parts)
		Status.UNDERWAY, Status.NEEDS_HELP:
			text += " (%d%%)" % int(round(progress(job, state) * 100.0))
		Status.LOCKED:
			text += " (%s)" % ", ".join(blockers(job, state).map(func(id: StringName) -> String: return String(id)))
	return text


## Per F3: "3/10 lavori · riparo 30% · tepore 10% · riposo 100% · acqua 0% · prossimo: ...".
static func describe(catalog: RenovationCatalog, state: HouseState) -> String:
	var parts: Array[String] = ["%d/%d lavori" % [done_count(catalog, state), catalog.jobs.size()]]
	for effect in EFFECTS:
		parts.append("%s %d%%" % [effect, int(round(level(catalog, state, effect) * 100.0))])
	var next := next_job(catalog, state)
	if next != null:
		parts.append("prossimo: %s" % line(next, state))
	var helpers := state.all_helpers()
	if not helpers.is_empty():
		parts.append("hanno dato una mano: %s" % ", ".join(helpers.map(func(id: StringName) -> String: return String(id))))
	return " · ".join(parts)

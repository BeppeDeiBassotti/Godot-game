class_name RenovationView
extends RefCounted
## I lavori della casa della zia a parole (scheda 21, passo C3): le righe già pronte
## per la finestra del cantiere (ui/house_works_screen.gd) e per la pagina "Casa" del
## taccuino. Non decide niente: legge RenovationRules e scrive frasi. Logica pura.
##
## `items` è item_id -> nome da mostrare ("asse" -> "Asse di larice"), `people` è
## npc_id -> nome; quello che manca nei dizionari si scrive con l'id.

## Quante ore lavora il giocatore con un clic al cantiere.
const WORK_SLICE := 1.0


## Una riga per lavoro, nell'ordine del catalogo. Ogni riga:
## {id, area, label, status (RenovationRules.Status), state (a parole), story (com'è
## adesso quel pezzo di casa), notes (righe di dettaglio), deliver (item_id -> pezzi
## che `inventory` può posare adesso), can_work (si può lavorare adesso), why (perché no)}.
static func rows(catalog: RenovationCatalog, state: HouseState, inventory: Inventory, items: Dictionary = {}, people: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for job in catalog.ordered():
		var st := RenovationRules.status(job, state)
		var why := RenovationRules.why_not(job, state, inventory)
		out.append({
			"id": job.id, "area": job.area, "label": job.label, "status": st,
			"state": _capital(String(RenovationRules.STATUS_TEXT[st])),
			"story": job.after_text if st == RenovationRules.Status.DONE else job.before_text,
			"notes": notes(job, catalog, state, inventory, items, people),
			"deliver": RenovationRules.deliverable(job, state, inventory),
			"can_work": why == "",
			"why": why,
		})
	return out


## Le righe di dettaglio di un lavoro: cosa manca, cosa c'è già, chi ha dato una mano.
static func notes(job: RenovationJob, catalog: RenovationCatalog, state: HouseState, inventory: Inventory, items: Dictionary = {}, people: Dictionary = {}) -> PackedStringArray:
	var out: PackedStringArray = []
	var st := RenovationRules.status(job, state)
	if st == RenovationRules.Status.DONE:
		out.append("Adesso: %s." % HouseComfort.benefit_text(job))
		_add_helpers(out, job, state, people)
		return out
	out.append("A cosa serve: %s." % HouseComfort.benefit_text(job))
	if st == RenovationRules.Status.LOCKED:
		var first: Array[String] = []
		for id in RenovationRules.blockers(job, state):
			var other := catalog.find(id)
			first.append(_lower_first(other.label) if other != null else String(id))
		out.append("Prima: %s." % ", ".join(first))
	var lack := RenovationRules.missing(job, state)
	if not lack.is_empty():
		out.append("Mancano: %s." % counts(lack, job.material_ids(), items))
		var have := RenovationRules.deliverable(job, state, inventory)
		if not have.is_empty():
			out.append("Hai addosso: %s." % counts(have, job.material_ids(), items))
	elif not job.materials.is_empty():
		out.append("I materiali ci sono tutti.")
	if st in [RenovationRules.Status.READY, RenovationRules.Status.UNDERWAY, RenovationRules.Status.NEEDS_HELP]:
		out.append("Ore di lavoro: %s di %s." % [hours_text(RenovationRules.hours_done(job, state)), hours_text(job.hours)])
		var owed := RenovationRules.help_owed(job, state)
		if owed > RenovationRules.EPS:
			out.append("Da solo non si finisce: serve una mano per almeno %s. Chiedila in paese.%s" % [hours_long(owed), _skilled(job, people)])
	if st != RenovationRules.Status.NEEDS_HELP and not job.tools.is_empty():
		var no_tools := RenovationRules.missing_tools(job, inventory)
		var tools: Array[String] = []
		for id in job.tools:
			tools.append(_lower_first(item_name(id, items)) + (" (non ce l'hai)" if no_tools.has(id) else ""))
		out.append("Attrezzi: %s." % ", ".join(tools))
	_add_helpers(out, job, state, people)
	return out


## La pagina "Casa" del taccuino: una voce per parte della casa, con i suoi lavori.
## Ogni voce: {title, done (lavori fatti), total, lines}.
static func notebook(catalog: RenovationCatalog, state: HouseState, items: Dictionary = {}, people: Dictionary = {}) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for area in RenovationRules.AREAS:
		var jobs := catalog.in_area(area)
		if jobs.is_empty():
			continue
		var lines: PackedStringArray = []
		var done := 0
		for job in jobs:
			var st := RenovationRules.status(job, state)
			if st == RenovationRules.Status.DONE:
				done += 1
				lines.append("✓ %s. %s" % [job.label, job.after_text])
				continue
			var text := "· %s: %s." % [job.label, String(RenovationRules.STATUS_TEXT[st])]
			var lack := RenovationRules.missing(job, state)
			if not lack.is_empty():
				text += " Servono ancora: %s." % counts(lack, job.material_ids(), items)
			elif RenovationRules.hours_done(job, state) > RenovationRules.EPS:
				text += " Fatte %s di %s." % [hours_text(RenovationRules.hours_done(job, state)), hours_long(job.hours)]
			lines.append(text)
		var helpers: Array[String] = []
		for job in jobs:
			for id in state.helpers_of(job.id):
				var who := person_name(id, people)
				if not helpers.has(who):
					helpers.append(who)
		if not helpers.is_empty():
			lines.append("Ha dato una mano: %s." % ", ".join(helpers))
		out.append({"title": String(RenovationRules.AREA_NAMES.get(area, String(area))), "done": done, "total": jobs.size(), "lines": lines})
	return out


## In testa alla finestra e alla pagina: "3 lavori su 10 · riparo 30% · tepore 10% …".
static func summary(catalog: RenovationCatalog, state: HouseState) -> String:
	var parts: Array[String] = ["%d lavori su %d" % [RenovationRules.done_count(catalog, state), catalog.jobs.size()]]
	for effect in RenovationRules.EFFECTS:
		parts.append("%s %d%%" % [effect, int(round(RenovationRules.level(catalog, state, effect) * 100.0))])
	return " · ".join(parts)


## "Asse di larice × 4, chiodi × 2", nell'ordine di `order`.
static func counts(amounts: Dictionary, order: Array[StringName], items: Dictionary = {}) -> String:
	var parts: Array[String] = []
	for id in order:
		if amounts.has(id):
			parts.append("%s × %d" % [_lower_first(item_name(id, items)), int(amounts[id])])
	return ", ".join(parts)


## Cosa è stato appena posato, per l'avviso: "Posato: asse × 2".
static func delivered_text(moved: Dictionary, job: RenovationJob, items: Dictionary = {}) -> String:
	return "Posato: %s." % counts(moved, job.material_ids(), items) if not moved.is_empty() else "Non hai addosso niente che serva qui."


static func item_name(id: StringName, items: Dictionary) -> String:
	return String(items.get(id, String(id).replace("_", " ")))


static func person_name(id: StringName, people: Dictionary) -> String:
	return String(people.get(id, String(id).capitalize()))


## "2", "1,5": le ore senza zeri inutili.
static func hours_text(hours: float) -> String:
	var rounded := snappedf(hours, 0.1)
	return String.num(rounded, 0) if is_equal_approx(rounded, roundf(rounded)) else String.num(rounded, 1).replace(".", ",")


## "un'ora", "2 ore", "1,5 ore".
static func hours_long(hours: float) -> String:
	return "un'ora" if is_equal_approx(snappedf(hours, 0.1), 1.0) else "%s ore" % hours_text(hours)


static func _skilled(job: RenovationJob, people: Dictionary) -> String:
	var who: Array[String] = []
	for key: Variant in job.skilled:
		if people.has(StringName(key)):  # chi il giocatore non conosce non si nomina
			who.append(person_name(StringName(key), people))
	return " Se ne intende: %s." % ", ".join(who) if not who.is_empty() else ""


static func _add_helpers(out: PackedStringArray, job: RenovationJob, state: HouseState, people: Dictionary) -> void:
	var who: Array[String] = []
	for id in state.helpers_of(job.id):
		who.append(person_name(id, people))
	if not who.is_empty():
		out.append("Ha dato una mano: %s." % ", ".join(who))


static func _capital(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


static func _lower_first(text: String) -> String:
	return text.left(1).to_lower() + text.substr(1)

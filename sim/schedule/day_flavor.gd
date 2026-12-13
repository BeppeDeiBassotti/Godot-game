class_name DayFlavor
extends RefCounted
## Il "tipo di giornata" di un abitante: ogni mattina, dal carattere, dall'umore, dal
## meteo e dal giorno della settimana, sceglie come gli gira oggi (voglia di uscire,
## giornata in casa, voglia di compagnia, svogliato, di buona lena, o la solita). La
## giornata pesa solo il tempo libero: gli impegni restano, ma quelli da poco si spostano
## un po' e, nelle giornate storte, qualcuno salta senza rimorsi. In più ogni giorno ha
## le sue voglie: un passatempo che ieri tirava oggi tira meno.
## Regola pura: lo stato (tipo, giorno, cosa salta) sta in `NpcMind.day_plan` e si salva.
## La scelta è deterministica per abitante, giorno e seme della partita.

const USUAL := &"solita"
const OUT := &"fuori"
const HOME := &"casa"
const COMPANY := &"compagnia"
const LAZY := &"svogliata"
const BUSY := &"operosa"

## Come si legge in F3 e nel registro.
const NAMES := {
	USUAL: "giornata come le altre", OUT: "voglia di uscire", HOME: "giornata in casa",
	COMPANY: "voglia di compagnia", LAZY: "giornata svogliata", BUSY: "di buona lena",
}

## I luoghi all'aperto (il meteo li pesa). TODO(dopo la 1.0): un tag sul luogo, con la mappa nuova.
const OUTDOOR: Array[StringName] = [&"bosco", &"miniera", &"imbocco_miniera", &"piazzetta", &"pascolo", &"alpeggio", &"prato_capre", &"canapaia", &"fermata"]
## Bisogni del corpo: le azioni che li soddisfano non cambiano col tipo di giornata.
const BODY_NEEDS: Array[StringName] = [&"fame", &"sete", &"energia", &"igiene", &"bagno"]

## Quanto le voglie del giorno spostano un passatempo (± questa frazione).
const DESIRE_SPREAD := 0.4
## Moltiplicatori del tipo di giornata.
const FAVOURED := 1.45
const DISFAVOURED := 0.7
## Meteo: col sole fuori si sta volentieri, con la nebbia meno.
const SUNNY_OUT := 1.15
const FOG_OUT := 0.65
## La domenica: si lavora meno e ci si diverte di più (fuori dagli impegni).
const SUNDAY_WORK := 0.7
const SUNDAY_FUN := 1.2

## Impegni sotto questa importanza si spostano ogni giorno di qualche minuto (fino a
## SHIFT_HOURS a importanza 0), il letto compreso.
const SHIFT_BELOW := 0.6
const SHIFT_HOURS := 0.6
## Nelle giornate svogliate o "fuori", un impegno fino a questa importanza può saltare
## (con questa probabilità): non pesa sull'umore, oggi semplicemente non lo fa.
const SKIP_UP_TO := 0.4
const SKIP_CHANCE := 0.45
## Impegni che non saltano mai (il letto, i pasti si spostano soltanto).
const NEVER_SKIP: Array[StringName] = [&"letto", &"pranzo", &"cena", &"colazione"]
## Nelle giornate "fuori", "compagnia" e "buona lena" mette in agenda un'uscita in più,
## da poco: un passatempo all'aperto, un posto con gente, un lavoro in più.
const OUTING_KINDS: Array[StringName] = [OUT, COMPANY, BUSY]
const OUTING_IMPORTANCE := 0.25
const OUTING_HOURS := 1.0
const OUTING_FROM := 9.0
const OUTING_TO := 19.5
## Prima di una cosa nascosta (scheda 18: la miniera di notte) per queste ore non si fa
## tentare dalla giornata: fa quello che fa sempre, così non dà nell'occhio e non arriva tardi.
const COVERT_CALM_HOURS := 8.0


## Il seme di un abitante in un giorno (per la partita con seme `world_seed`).
static func _seed(npc_id: StringName, day: int, world_seed: int, extra: String = "") -> int:
	return hash("%s|%d|%d|%s" % [npc_id, day, world_seed, extra])


## Tipo di giornata dal carattere, dall'umore (`satisfaction` 0..100), dal meteo e dal
## giorno della settimana (6 = domenica).
static func pick(npc_id: StringName, day: int, world_seed: int, p: Personality, satisfaction: float, weather: Weather.Kind, weekday: int) -> StringName:
	var soc := p.sociability if p != null else 50.0
	var cur := p.curiosity if p != null else 50.0
	var imp := p.impulsivity if p != null else 50.0
	var work := p.value_of(&"lavoro") if p != null else 50.0
	var sunday := weekday == 6
	var sad := satisfaction < 40.0
	var weights := {
		USUAL: 3.0,
		OUT: (0.6 + cur / 60.0) * (1.8 if weather == Weather.Kind.SERENO else 0.3 if weather == Weather.Kind.NEBBIOSO else 1.0),
		HOME: (0.5 + (100.0 - soc) / 60.0) * (1.8 if weather == Weather.Kind.NEBBIOSO else 1.0) * (1.5 if sad else 1.0),
		COMPANY: (0.3 + soc / 45.0) * (1.5 if sunday else 1.0) * (0.6 if sad and soc < 50.0 else 1.0),
		LAZY: (0.3 + imp / 60.0 + (1.2 if sad else 0.0)) * (1.5 if sunday else 1.0),
		BUSY: (0.3 + work / 50.0) * (0.3 if sunday else 1.0) * (0.6 if sad else 1.0),
	}
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed(npc_id, day, world_seed, "tipo")
	var total := 0.0
	for k: StringName in weights:
		total += weights[k]
	var roll := rng.randf() * total
	for k: StringName in weights:
		roll -= weights[k]
		if roll <= 0.0:
			return k
	return USUAL


## Le voglie del giorno: un fattore tra 1 ± DESIRE_SPREAD per ogni azione, fisso per
## abitante e giorno.
static func desire(npc_id: StringName, action_id: StringName, day: int, world_seed: int) -> float:
	var h := _seed(npc_id, day, world_seed, String(action_id))
	var u := float(absi(h) % 10007) / 10006.0
	return 1.0 + DESIRE_SPREAD * (u * 2.0 - 1.0)


## Vale solo per il tempo libero: un'azione che serve al corpo (mangiare, dormire, il
## bagno) non cambia col tipo di giornata.
static func is_leisure(a: NpcAction) -> bool:
	if a == null or a.animation == &"dormire":
		return false
	for n: StringName in BODY_NEEDS:
		if a.satisfies.has(n) and float(a.satisfies[n]) > 0.0:
			return false
	return not a.satisfies.is_empty()


## Moltiplicatore del punteggio libero (non degli impegni) di `a` per questa mente oggi.
static func action_factor(mind: NpcMind, a: NpcAction, ctx: WorldContext) -> float:
	if not is_leisure(a) or _covert_ahead(mind, ctx):
		return 1.0
	var kind: StringName = mind.day_plan.get("kind", USUAL)
	var f := desire(mind.npc_id, a.id, ctx.day, ctx.rng.seed)
	var outdoor := OUTDOOR.has(a.target_place)
	var place: PlaceInfo = ctx.places.get(a.target_place) if a.target_place != &"" else null
	var at_home := place != null and Household.same_home(place.owner_id, mind.npc_id, ctx.households)
	var work := a.satisfies.has(&"scopo") and not a.satisfies.has(&"divertimento") and not a.satisfies.has(&"socialita")
	var social := a.satisfies.has(&"socialita")
	var fun := a.satisfies.has(&"divertimento")
	match kind:
		OUT:
			f *= FAVOURED if outdoor else DISFAVOURED if at_home else 1.0
		HOME:
			f *= FAVOURED if at_home else DISFAVOURED if outdoor or social else 1.0
		COMPANY:
			f *= FAVOURED if social else 0.85
		LAZY:
			f *= DISFAVOURED if work else 1.25 if fun else 1.0
		BUSY:
			f *= FAVOURED if work else 0.85 if fun else 1.0
	if outdoor:
		match Weather.for_day(ctx.day):
			Weather.Kind.SERENO:
				f *= SUNNY_OUT
			Weather.Kind.NEBBIOSO:
				f *= FOG_OUT
	if GameTime.weekday_of(ctx.day) == 6:
		f *= SUNDAY_WORK if work else SUNDAY_FUN if fun or social else 1.0
	return f


## Una cosa nascosta comincia entro COVERT_CALM_HOURS (oggi o stanotte, dopo mezzanotte:
## l'agenda di domani non c'è ancora, si guardano gli impegni fissi).
static func _covert_ahead(mind: NpcMind, ctx: WorldContext) -> bool:
	var now := ctx.total_hours()
	for c: Commitment in mind.schedule:
		if c == null or c.covert_secret == &"":
			continue
		for d: int in [ctx.day, ctx.day + 1]:
			var start := (d - 1) * 24.0 + c.start_hour
			if c.applies_on_day(d) and start > now and start - now < COVERT_CALM_HOURS:
				return true
	return false


## Ogni mattina (dopo Agenda.plan_day): sceglie il tipo di giornata, sposta di qualche
## minuto gli impegni da poco e, nelle giornate storte, ne toglie qualcuno. Gli impegni
## nascosti (scheda 18) e quelli importanti non si toccano.
static func plan_day(mind: NpcMind, ctx: WorldContext) -> void:
	var day := ctx.day
	var kind := pick(mind.npc_id, day, ctx.rng.seed, mind.personality, mind.satisfaction, Weather.for_day(day), GameTime.weekday_of(day))
	var skipped: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed(mind.npc_id, day, ctx.rng.seed, "agenda")
	var keep: Array[Dictionary] = []
	for e: Dictionary in mind.agenda.entries:
		if int(e.get("day", 0)) != day or e["outcome"] != "PENDING" or e.has("covert") or e.has("goal") or float(e["started_at"]) >= 0.0:
			keep.append(e)
			continue
		var importance := float(e["importance"])
		var shift_roll := rng.randf()
		var skip_roll := rng.randf()
		if kind in [LAZY, OUT] and importance <= SKIP_UP_TO and not NEVER_SKIP.has(StringName(e["id"])) and skip_roll < SKIP_CHANCE:
			skipped.append(e["label"])
			continue
		if importance < SHIFT_BELOW:
			var span := SHIFT_HOURS * (1.0 - importance / SHIFT_BELOW)
			var late := 0.25 if kind == LAZY or (kind == COMPANY and StringName(e["id"]) == &"letto") else 0.0
			var start := float(e["start"]) + (shift_roll * 2.0 - 1.0) * span + late
			e["start"] = maxf(start, ctx.total_hours())
		keep.append(e)
	keep.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["start"] < b["start"])
	mind.agenda.entries = keep
	var outing := ""
	if OUTING_KINDS.has(kind) and mind.goals.open_goals().is_empty():
		outing = _add_outing(mind, ctx, kind, rng)
	mind.day_plan = {"day": day, "kind": String(kind), "skipped": skipped, "outing": outing}


## Il passatempo che oggi gli tira di più tra quelli che vanno col tipo di giornata, in un
## buco libero dell'agenda tra le 9 e le 19:30. Torna l'etichetta, o "" se non c'è posto.
static func _add_outing(mind: NpcMind, ctx: WorldContext, kind: StringName, rng: RandomNumberGenerator) -> String:
	var day_start := (ctx.day - 1) * 24.0
	var from := maxf(day_start + rng.randf_range(OUTING_FROM, OUTING_TO - 3.0), ctx.total_hours() + 0.5)
	var start := mind.agenda.free_slot(from, day_start + OUTING_TO, OUTING_HOURS)
	if start < 0.0:
		start = mind.agenda.free_slot(maxf(day_start + OUTING_FROM, ctx.total_hours() + 0.5), day_start + OUTING_TO, OUTING_HOURS)
	if start < 0.0:
		return ""
	# le finestre orarie e i giorni delle azioni si guardano all'ora dell'uscita
	var hour := ctx.hour
	ctx.hour = fposmod(start, 24.0)
	var best: NpcAction = null
	var best_score := 0.0
	for a: NpcAction in mind.actions:
		if not is_leisure(a) or a.base_weight <= 0.0 or CovertRules.is_covert_action(mind, a.id):
			continue
		if not _suits(a, kind, mind, ctx) or not a.is_available(mind, ctx):
			continue
		var s := a.base_weight * desire(mind.npc_id, a.id, ctx.day, ctx.rng.seed)
		for c: Consideration in a.considerations:
			if not c is NeedConsideration:
				s *= c.evaluate(mind, ctx)
		if s > best_score:
			best_score = s
			best = a
	ctx.hour = hour
	if best == null:
		return ""
	var label := best.display_name
	var entry := mind.agenda.add(StringName("uscita_%s" % best.id), label, [best.id], start, OUTING_HOURS, OUTING_IMPORTANCE, 0.75, ctx.day)
	entry["flavor"] = true
	return label


static func _suits(a: NpcAction, kind: StringName, mind: NpcMind, ctx: WorldContext) -> bool:
	if a.target_place == &"":
		return kind == COMPANY and a.satisfies.has(&"socialita")
	var place: PlaceInfo = ctx.places.get(a.target_place)
	var at_home := place != null and Household.same_home(place.owner_id, mind.npc_id, ctx.households)
	match kind:
		OUT:
			return OUTDOOR.has(a.target_place)
		COMPANY:
			return a.satisfies.has(&"socialita") and not at_home
		BUSY:
			return a.satisfies.has(&"scopo")
	return false


## Un obiettivo vale più di un'uscita per voglia: quando ne nasce uno, l'uscita in agenda
## lascia il posto ai suoi passi.
static func make_room(mind: NpcMind) -> void:
	var before := mind.agenda.entries.size()
	mind.agenda.entries.assign(mind.agenda.entries.filter(func(e: Dictionary) -> bool: return not (e.has("flavor") and e["outcome"] == "PENDING" and float(e["started_at"]) < 0.0)))
	if mind.agenda.entries.size() != before:
		mind.day_plan["outing"] = ""


## "voglia di uscire (salta: Orto)", per F3.
static func describe(mind: NpcMind) -> String:
	if mind.day_plan.is_empty():
		return ""
	var text: String = NAMES.get(StringName(mind.day_plan.get("kind", USUAL)), "")
	var skipped: Array = mind.day_plan.get("skipped", [])
	if String(mind.day_plan.get("outing", "")) != "":
		text += " · in più: %s" % mind.day_plan["outing"]
	if not skipped.is_empty():
		text += " · oggi salta: %s" % ", ".join(PackedStringArray(skipped))
	return text

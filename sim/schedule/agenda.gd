class_name Agenda
extends RefCounted
## L'agenda viva di un NPC: gli impegni di oggi (e quelli di ieri ancora aperti,
## come la notte di sonno), a che punto sono e com'è andata.
##
## Ogni voce è un Dictionary di valori semplici (si salva così com'è):
##   id, label, actions (id delle azioni che valgono, la principale per prima),
##   start (ore di gioco totali), duration, tolerance, importance, done (ore già
##   dedicate), started_at (-1 = mai), outcome (nome di Outcome), day; per i passi
##   di un obiettivo anche goal (id dell'obiettivo), goal_main (falso = ripiego) e,
##   se il passo si fa in un luogo preciso, place.
## Le voci si possono anche aggiungere a mano con add(): un appuntamento preso
## parlando, un favore promesso (gradini futuri: obiettivi e intenzioni sociali).

enum Outcome { PENDING, RESPECTED, LATE, MISSED }

## Quanto prima dell'ora comincia a sentire l'impegno (deve fare la strada).
const LEAD_HOURS := 0.75
## Punteggio minimo dell'azione di un impegno aperto, e quanto in più a importanza 1.
const PULL_BASE := 4.0
const PULL := 16.0
## Un impegno messo in ombra da uno cominciato dopo chiama solo per questa frazione.
const OVERSHADOWED := 0.25
## Le azioni alternative di un impegno (dopo la principale) chiamano per questa frazione.
const ALTERNATIVE := 0.9
## Respiro lasciato prima e dopo un impegno quando si cerca un buco libero (la strada).
const SLOT_MARGIN := 0.25
## Frazione della durata che basta per dire "fatto".
const DONE_RATIO := 0.9
## Sotto questa frazione, a finestra chiusa, l'impegno è saltato.
const MISSED_RATIO := 0.4
const RESPECTED_RATIO := 0.6
## Effetto sull'umore (punti di soddisfazione) per un impegno di importanza 1.
const MOOD_RESPECTED := 3.0
const MOOD_LATE := -4.0
const MOOD_MISSED := -12.0
## Un carattere impulsivo arriva in ritardo: ore di ritardo massimo a impulsività 100.
const MAX_LATENESS := 0.4

var entries: Array[Dictionary] = []
## Ultimo giorno per cui sono state create le voci.
var planned_day := 0


## Crea le voci del giorno `day` dagli impegni dell'NPC (una volta al giorno) e
## butta quelle chiuse dei giorni prima. `impulsivity` (0..100) e `rng` danno a
## ogni voce un piccolo ritardo personale. Con `now`, gli impegni di oggi già scaduti
## a quell'ora non entrano (il gioco che comincia alle 7 non ha "saltato" la notte).
func plan_day(day: int, commitments: Array[Commitment], impulsivity: float = 0.0, rng: RandomNumberGenerator = null, now: float = -INF) -> void:
	if day <= planned_day:
		return
	planned_day = day
	entries = entries.filter(func(e: Dictionary) -> bool: return e["outcome"] == "PENDING")
	var day_start := (day - 1) * 24.0
	for c in commitments:
		if c == null or not c.applies_on_day(day):
			continue
		if day_start + c.start_hour + c.tolerance_hours < now:
			continue  # la partita comincia a giornata avviata: quello che è già passato non conta
		var late := 0.0
		if rng != null:
			late = rng.randf_range(-0.1, MAX_LATENESS) * impulsivity / 100.0
		var entry := add(c.id, c.label, c.action_ids(), day_start + c.start_hour + late, c.duration_hours, c.importance, c.tolerance_hours, day)
		if c.together:
			entry["together"] = true
		if c.covert_secret != &"":
			entry["covert"] = String(c.covert_secret)
			entry["cover"] = String(c.cover_action)
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["start"] < b["start"])


## Aggiunge un impegno (anche preso al volo). `start` è in ore di gioco totali.
func add(id: StringName, label: String, action_ids: Array[StringName], start: float, duration: float, importance: float = 0.5, tolerance: float = 0.5, day: int = 0) -> Dictionary:
	var entry := {
		"id": String(id), "label": label, "actions": Array(action_ids).map(func(a: StringName) -> String: return String(a)),
		"start": start, "duration": duration, "tolerance": tolerance, "importance": importance,
		"done": 0.0, "started_at": -1.0, "outcome": "PENDING",
		"day": day if day > 0 else int(start / 24.0) + 1,
	}
	entries.append(entry)
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["start"] < b["start"])
	return entry


## Il primo momento tra `from` e `to` (ore di gioco totali) in cui stanno `duration`
## ore senza toccare nessun impegno aperto, a passi di un quarto d'ora. -1 se non c'è.
func free_slot(from: float, to: float, duration: float) -> float:
	var start := from
	while start + duration <= to:
		var clash := false
		for e in entries:
			if e["outcome"] != "PENDING":
				continue
			var e_start := float(e["start"]) - SLOT_MARGIN
			var e_end := float(e["start"]) + float(e["duration"]) + SLOT_MARGIN
			if start < e_end and start + duration > e_start:
				clash = true
				start = maxf(start + 0.25, e_end)
				break
		if not clash:
			return start
	return -1.0


## Fine della finestra: oltre, l'impegno si chiude con l'esito che ha.
static func deadline(entry: Dictionary) -> float:
	return float(entry["start"]) + float(entry["duration"]) + float(entry["tolerance"])


static func is_open(entry: Dictionary) -> bool:
	return entry["outcome"] == "PENDING" and float(entry["done"]) < float(entry["duration"]) * DONE_RATIO


## L'impegno che dovrebbe essere in corso adesso (cominciato e non finito); vuoto se nessuno.
## Se ce n'è più d'uno vince quello cominciato per ultimo.
func due(now: float) -> Dictionary:
	var best := {}
	for e in entries:
		if is_open(e) and now >= float(e["start"]) and now < deadline(e):
			if best.is_empty() or float(e["start"]) > float(best["start"]):
				best = e
	return best


## Quanto l'agenda chiama verso `action_id` adesso: 0 = per niente, altrimenti un
## punteggio da confrontare con quelli delle azioni (che di solito stanno sotto 6):
## da PULL_BASE a PULL_BASE + PULL secondo l'importanza. La chiamata nasce un po'
## prima dell'ora (c'è la strada da fare) e cresce fino all'inizio. Se nel frattempo
## è cominciato un impegno più recente (il pranzo durante il pascolo), quello più
## vecchio aspetta: chiama piano finché l'altro non è fatto.
func pull(action_id: StringName, now: float) -> float:
	var latest := _latest_due_start(now)
	var best := 0.0
	for e in entries:
		if not (e["actions"] as Array).has(String(action_id)) or not is_open(e):
			continue
		var start: float = e["start"]
		if now < start - LEAD_HOURS or now >= deadline(e):
			continue
		var ramp := clampf((now - (start - LEAD_HOURS)) / LEAD_HOURS, 0.2, 1.0)
		var strength := PULL_BASE + PULL * float(e["importance"]) * ramp
		if start < latest:
			strength *= OVERSHADOWED
		if e["actions"][0] != String(action_id):
			strength *= ALTERNATIVE  # il ripiego chiama un po' meno: prima si prova la via solita
		best = maxf(best, strength)
	return best


## L'inizio più recente tra gli impegni aperti già cominciati (-INF se nessuno).
func _latest_due_start(now: float) -> float:
	var latest := -INF
	for e in entries:
		if is_open(e) and now >= float(e["start"]) and now < deadline(e):
			latest = maxf(latest, float(e["start"]))
	return latest


## Il luogo imposto dalla voce aperta che chiama `action_id` adesso (&"" se nessuno):
## "la visita di oggi è a casa di Ottavio", qualunque luogo l'azione sceglierebbe da sé.
func place_for(action_id: StringName, now: float) -> StringName:
	for e in entries:
		if e.has("place") and (e["actions"] as Array).has(String(action_id)) and is_open(e) \
				and now >= float(e["start"]) - LEAD_HOURS and now < deadline(e):
			return StringName(e["place"])
	return &""


## Vero se `action_id` è l'azione di un impegno aperto in questa finestra.
func is_committed(action_id: StringName, now: float) -> bool:
	return pull(action_id, now) > 0.0


## L'NPC ha passato `delta_hours` sul posto a fare `action_id`: va in conto
## all'impegno aperto di quell'azione (il più vicino nel tempo).
func note_progress(action_id: StringName, now: float, delta_hours: float) -> void:
	for e in entries:
		if not (e["actions"] as Array).has(String(action_id)) or not is_open(e):
			continue
		if now < float(e["start"]) - LEAD_HOURS or now >= deadline(e):
			continue
		if e.has("together") and now < float(e["start"]):
			return  # una cosa che si fa insieme (la messa): chi arriva prima aspetta l'ora
		if float(e["started_at"]) < 0.0:
			e["started_at"] = now
		e["done"] = float(e["done"]) + delta_hours
		return


## Chiude gli impegni la cui finestra è finita (o che sono stati fatti del tutto) e
## li restituisce, ognuno col suo esito: servono per l'umore e i ricordi.
func resolve(now: float) -> Array[Dictionary]:
	var closed: Array[Dictionary] = []
	for e in entries:
		if e["outcome"] != "PENDING":
			continue
		var finished := float(e["done"]) >= float(e["duration"]) * DONE_RATIO
		if not finished and now < deadline(e):
			continue
		var ratio := float(e["done"]) / maxf(float(e["duration"]), 0.01)
		var on_time := float(e["started_at"]) >= 0.0 and float(e["started_at"]) <= float(e["start"]) + float(e["tolerance"])
		var outcome := Outcome.MISSED
		if ratio >= RESPECTED_RATIO and on_time:
			outcome = Outcome.RESPECTED
		elif ratio >= MISSED_RATIO:
			outcome = Outcome.LATE
		e["outcome"] = Outcome.keys()[outcome]
		closed.append(e)
	return closed


## Ci rinuncia: la finestra dell'impegno si chiude adesso, e al prossimo resolve()
## esce con l'esito che ha (di solito saltato), come se il tempo fosse finito.
static func give_up(entry: Dictionary, now: float) -> void:
	entry["tolerance"] = now - float(entry["start"]) - float(entry["duration"])


## Punti di umore per un impegno chiuso (negativi se saltato o in ritardo).
static func mood_effect(entry: Dictionary) -> float:
	var per_outcome := {"RESPECTED": MOOD_RESPECTED, "LATE": MOOD_LATE, "MISSED": MOOD_MISSED}
	return float(per_outcome.get(entry["outcome"], 0.0)) * float(entry["importance"])


## Il prossimo impegno aperto, per il pannello di debug: "12:30 Pranzo" (vuoto se non ce ne sono).
func next_text(now: float) -> String:
	for e in entries:
		if is_open(e) and now < deadline(e):
			var late := now > float(e["start"]) + float(e["tolerance"]) and float(e["started_at"]) < 0.0
			return "%s %s%s" % [clock(float(e["start"])), e["label"], " (IN RITARDO)" if late else ""]
	return ""


## L'agenda di oggi riga per riga: "✓ 07:00 Messa", "… 10:00 Visite (in corso)", "○ 12:30 Pranzo".
func lines(now: float) -> PackedStringArray:
	const MARKS := {"RESPECTED": "✓", "LATE": "✓ in ritardo", "MISSED": "✗ saltato", "GIVEN_UP": "✗ rinunciato"}
	var out: PackedStringArray = []
	for e in entries:
		var mark := "○"
		if e["outcome"] != "PENDING":
			mark = MARKS[e["outcome"]]
		elif float(e["started_at"]) >= 0.0:
			mark = "… %d%%" % int(100.0 * float(e["done"]) / maxf(float(e["duration"]), 0.01))
		elif now > float(e["start"]) + float(e["tolerance"]):
			mark = "! in ritardo"
		out.append("%s %s %s%s" % [mark, clock(float(e["start"])), e["label"], " (di nascosto: %s)" % e["covert"] if e.has("covert") else ""])
	return out


## "07:30" da ore di gioco totali, ai cinque minuti (nessuno dice "alle 19:01").
static func clock(total_hours: float) -> String:
	var minutes := int(round(fposmod(total_hours, 24.0) * 12.0)) * 5 % 1440
	@warning_ignore("integer_division")
	return "%02d:%02d" % [minutes / 60, minutes % 60]


func to_dict() -> Dictionary:
	return {"planned_day": planned_day, "entries": entries.duplicate(true)}


static func from_dict(d: Dictionary) -> Agenda:
	var a := Agenda.new()
	a.planned_day = int(d.get("planned_day", 0))
	for e: Dictionary in d.get("entries", []):
		a.entries.append(e.duplicate(true))
	return a

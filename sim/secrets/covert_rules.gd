class_name CovertRules
extends RefCounted
## Le attività nascoste (scheda 18, S4). Un segreto che si FA è un impegno normale
## dell'agenda con due campi in più (Commitment.covert_secret, cover_action): l'impegno
## pesa le azioni, il corpo segue solo mind.current. Qui stanno le regole in più:
## - PRUDENZA: chi si accorge di qualcuno che non c'entra lascia perdere per stanotte
##   (esito GIVEN_UP in agenda), e dopo più spaventi salta le notti seguenti;
## - COPERTURA: a "cosa stai facendo?" risponde con l'azione di copertura (una bugia);
## - CHI VEDE: il giocatore che lo vede fare ha un indizio WITNESSED; un abitante che
##   non c'entra e se lo trova davanti lo racconta come ogni altro fatto.
## Logica pura.

## Esito in agenda di un impegno nascosto lasciato perdere.
const GIVEN_UP := "GIVEN_UP"
## Umore perso per una notte andata a vuoto (per l'importanza dell'impegno).
const MOOD_GIVEN_UP := -6.0
## Sospetto verso chi l'ha fatto rinunciare.
const SCARE_SUSPICION := 12.0
## Dopo quanti spaventi diventa guardingo, e per quante notti salta.
const WARY_AFTER := 2
const WARY_DAYS := 2
## Da quante ore non deve aver visto qualcuno per non considerarlo più lì.
const SEEN_RECENTLY := 0.25
## Quanto pesa averlo visto fare, se il segreto non ha un indizio scritto per quell'azione.
const WITNESSED_STRENGTH := 50.0
## Da quanti metri il giocatore riconosce quello che uno sta facendo, in piena luce, e
## quanto ne resta al buio (chi guarda sa cosa cercare: vede più lontano di chi passa).
const WITNESS_REACH := 40.0
const DARK_SHARE := 0.3
## Quanto è credibile e quanto pesa il fatto per un abitante che se lo trova davanti.
const WITNESS_WEIGHT := -15.0


## La voce aperta dell'agenda, nascosta, che chiama `action_id` adesso (vuota se nessuna).
static func entry_for(mind: NpcMind, action_id: StringName, now: float) -> Dictionary:
	for e in mind.agenda.entries:
		if String(e.get("covert", "")) == "" or not (e["actions"] as Array).has(String(action_id)):
			continue
		if Agenda.is_open(e) and now >= float(e["start"]) - Agenda.LEAD_HOURS and now < Agenda.deadline(e):
			return e
	return {}


## Il segreto dell'attività nascosta che sta andando a fare o sta facendo (&"" se nessuna).
static func current_secret(mind: NpcMind, now: float) -> StringName:
	if mind == null or mind.current == null:
		return &""
	return StringName(entry_for(mind, mind.current.id, now).get("covert", ""))


## La sta facendo davvero: è arrivato e ha cominciato.
static func is_doing(mind: NpcMind, now: float) -> bool:
	return current_secret(mind, now) != &"" and mind.current_elapsed > 0.0 and mind.current_target != &""


## L'azione che dice di fare al posto di quella vera (&"" se non sta nascondendo niente).
static func cover_of(mind: NpcMind, now: float) -> StringName:
	if mind == null or mind.current == null:
		return &""
	var e := entry_for(mind, mind.current.id, now)
	return StringName(e.get("cover", "")) if not e.is_empty() else &""


## Vero se `action_id` è un'azione che `mind` fa solo di nascosto (ha un impegno
## nascosto che la chiama): fuori da quell'impegno non la sceglie mai.
static func is_covert_action(mind: NpcMind, action_id: StringName) -> bool:
	for c in mind.schedule:
		if c != null and c.covert_secret != &"" and c.action_ids().has(action_id):
			return true
	return false


## Chi è dentro al segreto `secret_id` (padrone e complici), per quello che `mind` ne sa.
static func insiders(mind: NpcMind, secret_id: StringName) -> Array[StringName]:
	var s := mind.secret(secret_id)
	if s != null:
		return s.holders()
	return [mind.npc_id] as Array[StringName]


## Qualcuno che non c'entra e di cui `mind` si è accorto: il giocatore visto da poco
## (Awareness), o un abitante sveglio nello stesso posto (non in casa sua). &"" se si
## crede solo.
static func watcher(mind: NpcMind, secret_id: StringName, ctx: WorldContext) -> StringName:
	var now := ctx.total_hours()
	var inside := insiders(mind, secret_id)
	for id: StringName in mind.awareness:
		var aw: Awareness = mind.awareness[id]
		if inside.has(id):
			continue
		if aw.detected or (aw.last_seen_hour >= 0.0 and now - aw.last_seen_hour <= SEEN_RECENTLY):
			return id
	# in casa sua chi è sveglio non lo ferma: per quelli di casa ha la sua scusa
	# ("vado in cantina"). Conta chi trova fuori, per strada o sul posto.
	var here := ctx.place_of(mind.npc_id)
	if here == mind.home_place or String(here).begins_with("letto_"):
		return &""
	for other in ctx.others_at_same_place(mind.npc_id):
		if not inside.has(other) and not bool(ctx.asleep.get(other, false)):
			return other
	return &""


## Da chiamare a ogni tick: se sta andando a fare (o facendo) una cosa nascosta e si
## accorge di qualcuno, lascia perdere per stanotte. Restituisce chi l'ha fatto
## rinunciare (&"" se niente): la mente allora sceglie un'altra azione.
static func check(mind: NpcMind, ctx: WorldContext) -> StringName:
	var now := ctx.total_hours()
	if mind.current == null:
		return &""
	var e := entry_for(mind, mind.current.id, now)
	if e.is_empty():
		return &""
	var secret_id := StringName(e["covert"])
	var who := watcher(mind, secret_id, ctx)
	if who == &"":
		return &""
	give_up(mind, e, who, ctx.day)
	return who


## Lascia perdere: la voce si chiude con GIVEN_UP, l'umore ne risente, sospetta di chi
## l'ha visto, e dopo WARY_AFTER spaventi salta le notti per WARY_DAYS giorni.
static func give_up(mind: NpcMind, entry: Dictionary, who: StringName, day: int) -> void:
	entry["outcome"] = GIVEN_UP
	entry["scared_by"] = String(who)
	mind.agent.add_mood(MOOD_GIVEN_UP * float(entry["importance"]))
	if who != &"":
		mind.relationship_with(who).add_suspicion(SCARE_SUSPICION)
	var secret_id := String(entry["covert"])
	var row: Dictionary = mind.covert.get(secret_id, {"scares": 0, "wary_until": 0})
	row["scares"] = int(row["scares"]) + 1
	if int(row["scares"]) >= WARY_AFTER:
		row["wary_until"] = day + WARY_DAYS
		row["scares"] = 0
	mind.covert[secret_id] = row


## È guardingo: oggi quell'attività non la fa.
static func is_wary(mind: NpcMind, secret_id: StringName, day: int) -> bool:
	return day <= int((mind.covert.get(String(secret_id), {}) as Dictionary).get("wary_until", 0))


## Dopo aver fatto l'agenda del giorno: chi è guardingo chiude subito le voci nascoste.
static func after_plan(mind: NpcMind, day: int) -> void:
	for e in mind.agenda.entries:
		if e["outcome"] == "PENDING" and String(e.get("covert", "")) != "" and int(e["day"]) == day \
				and is_wary(mind, StringName(e["covert"]), day):
			e["outcome"] = GIVEN_UP


## Fin dove il giocatore vede cosa sta facendo uno, con questa luce (0..1).
static func witness_reach(light: float) -> float:
	return WITNESS_REACH * clampf(light, DARK_SHARE, 1.0)


## Il giocatore l'ha visto fare: l'indizio WITNESSED scritto per quell'azione, o quello
## generico "l'ho visto io". Restituisce true se è un indizio nuovo.
static func witnessed(knowledge: PlayerKnowledge, secret: Secret, action_id: StringName, hour: float) -> bool:
	var written := secret.clue_for(Clue.Kind.WITNESSED, action_id)
	if written != null:
		return knowledge.find_clue(written.id, hour, SecretRules.HOW_SEEN)
	return knowledge.find_clue(Clue.seen_id(secret.id), hour, SecretRules.HOW_SEEN)


## Il fatto come lo racconterà un abitante che se l'è trovato davanti (null se il
## segreto non ha un fatto, o se lo sa già).
static func fact_for_witness(witness: NpcMind, secret: Secret, now: float) -> Memory:
	if secret == null or not secret.has_fact() or secret.holders().has(witness.npc_id) or witness.memory.knows(secret.fact_key()):
		return null
	var m := secret.fact_memory(now)
	m.source = Memory.Source.SEEN
	m.origin = witness.npc_id
	m.emotional_weight = WITNESS_WEIGHT
	return m


## Una riga per F3.
static func describe(mind: NpcMind, now: float, day: int) -> String:
	var parts: PackedStringArray = []
	var doing := current_secret(mind, now)
	if doing != &"":
		parts.append("di nascosto: %s (dice: %s)" % [doing, cover_of(mind, now)])
	for id: String in mind.covert:
		if is_wary(mind, StringName(id), day):
			parts.append("guardingo su %s fino al giorno %d" % [id, int(mind.covert[id]["wary_until"])])
	return " · ".join(parts)

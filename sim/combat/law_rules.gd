class_name LawRules
extends RefCounted
## Un morto in paese (regole pure): chi trova un cadavere, o ha visto ammazzare
## qualcuno, si scandalizza e corre a dirlo a chi di dovere: l'appuntato, quando in
## paese ce n'è uno (chi lavora in caserma), altrimenti il sindaco, altrimenti la prima
## persona che trova. Non ci va chi sa che l'autorità è già stata avvertita: il fatto
## "l'hanno già detto" (VERB_REPORTED) passa di bocca in bocca insieme alla notizia.
## Lo stato vive nella mente: `NpcMind.reporting` (di quale morto sta portando la
## notizia). Il corpo (actors/npc/npc_report.gd) corre; WorldState.report_death_to()
## chiude il giro. Vedi docs/sistemi/combattimento.md, "Un morto in paese".

## "Di questo morto l'autorità sa già": soggetto = il morto.
const VERB_REPORTED := &"death_reported"
## Posti di lavoro che fanno di uno l'autorità, in ordine: prima la caserma.
const AUTHORITY_PLACES: Array[StringName] = [&"caserma", &"municipio"]
## Metri entro cui un abitante sveglio si accorge di un corpo a terra, se è nello
## stesso edificio (o tutti e due all'aperto).
const FIND_DISTANCE := 11.0
## A questa distanza da chi deve avvertire glielo dice.
const TELL_DISTANCE := 2.6
## Dopo queste ore di gioco senza riuscirci lascia perdere (ci riproverà se lo rivede).
const GIVE_UP_HOURS := 1.5
## Dopo aver rinunciato, tra quante ore ci riprova.
const RETRY_HOURS := 2.0
## Quanto pesa per l'autorità la notizia di chi è stato.
const KILLER_AFFECTION := -30.0
const KILLER_TRUST := -40.0

## Battute di ripiego (situazioni di frasario facoltative, stesso id). {morto}, {chi} =
## a chi lo dice, {colpevole}.
const LINES := {
	&"morto_corre": "[[Aiuto! C'è un morto! Chiamate qualcuno!|Oddio, oddio... {morto}! Vado a chiamare aiuto!|Un morto! C'è un morto!]]",
	&"morto_denuncia": "{chi}! [[Venga, presto|Corra|Bisogna fare qualcosa]]: {morto} è a terra, non respira più!",
	&"morto_denuncia_colpevole": "{chi}! [[Venga, presto|Corra]]: hanno ammazzato {morto}! È stato {colpevole}, l'ho visto io!",
	&"morto_saputo": "[[Madonna santa. Vengo subito. Voi non toccate niente.|Cosa? {morto}? Fatemi vedere. E che nessuno si allontani.]]",
}


## Chi è l'autorità in paese adesso: il primo vivo che lavora in caserma, poi in
## municipio. &"" se non c'è nessuno.
static func authority(minds: Dictionary) -> StringName:
	for place: StringName in AUTHORITY_PLACES:
		for id: StringName in minds:
			var m: NpcMind = minds[id]
			if not m.is_dead() and (m.workplaces.has(place) or m.workplaces.has(String(place))):
				return id
	return &""


## `mind` sa di prima mano che `dead_id` è morto (ha visto il corpo, o l'ammazzamento).
static func saw_death(mind: NpcMind, dead_id: StringName) -> bool:
	for m: Memory in mind.memory.memories:
		if m.source == Memory.Source.HEARD:
			continue
		if (m.verb == Mortality.VERB_DIED and m.subject == dead_id) or (m.verb == Mortality.VERB_KILLED and m.object == dead_id):
			return true
	return false


## `mind` sa che di `dead_id` l'autorità è già stata avvertita.
static func knows_reported(mind: NpcMind, dead_id: StringName) -> bool:
	return mind.memory.knows(_reported_key(dead_id))


## `mind` andrebbe a dare la notizia di `dead_id`? Chi l'ha visto con i suoi occhi e
## non sa che è già stato detto. Non i bambini (corrono dai genitori), non chi l'ha
## ammazzato, non l'autorità stessa (lei lo sa: basta che lo veda).
static func wants_to_report(mind: NpcMind, dead_id: StringName, killer_id: StringName, authority_id: StringName) -> bool:
	if mind.is_asleep() or mind.is_knocked_out() or Childhood.is_child(mind) or mind.npc_id == killer_id:
		return false
	if not saw_death(mind, dead_id) or knows_reported(mind, dead_id):
		return false
	if mind.npc_id == authority_id:
		learn_reported(mind, dead_id)  # l'ha visto lui: è come se gliel'avessero detto
		return false
	return true


## Il morto di cui `mind` deve portare la notizia, tra `dead` (id -> chi l'ha ammazzato), o &"".
static func next_report(mind: NpcMind, dead: Dictionary, authority_id: StringName) -> StringName:
	for id: StringName in dead:
		if wants_to_report(mind, id, dead[id], authority_id):
			return id
	return &""


## Chi `mind` accuserebbe della morte di `dead_id`: solo chi ha visto ammazzarlo.
static func culprit_seen(mind: NpcMind, dead_id: StringName) -> StringName:
	for m: Memory in mind.memory.memories:
		if m.verb == Mortality.VERB_KILLED and m.object == dead_id and m.source != Memory.Source.HEARD:
			return m.subject
	return &""


static func learn_reported(mind: NpcMind, dead_id: StringName) -> void:
	if knows_reported(mind, dead_id):
		return
	var m := Memory.new()
	m.subject = dead_id
	m.verb = VERB_REPORTED
	m.emotional_weight = -30.0  # sbiadisce piano: per settimane nessuno ricorre in caserma
	mind.memory.add(m)


## `informer` l'ha detto a `listener` (l'autorità, o chi ha trovato). Tutti e due sanno
## che è stato detto; chi ascolta viene a sapere del morto e, se chi parla l'ha visto,
## di chi è stato: verso di lui perde ogni fiducia. Restituisce {"culprit", "facts":
## [Memory] nati in chi ascolta} (da far girare con RumorBus se serve).
static func on_reported(informer: NpcMind, listener: NpcMind, dead_id: StringName, rng: RandomNumberGenerator) -> Dictionary:
	learn_reported(informer, dead_id)
	learn_reported(listener, dead_id)
	var facts: Array[Memory] = []
	var culprit := culprit_seen(informer, dead_id)
	for m: Memory in informer.memory.memories:
		var about_death := (m.verb == Mortality.VERB_DIED and m.subject == dead_id) or (m.verb == Mortality.VERB_KILLED and m.object == dead_id)
		if not about_death or listener.memory.knows(m.key()):
			continue
		var heard := m.retold(informer.npc_id, 0.0, rng, listener._now)
		heard.reliability = maxf(heard.reliability, 0.8)  # una denuncia fatta di corsa, col fiato corto: ci si crede
		listener.memory.add(heard)
		facts.append(heard)
	if culprit != &"" and culprit != listener.npc_id:
		var rel := listener.relationship_with(culprit)
		rel.adjust_lasting(KILLER_AFFECTION, KILLER_TRUST)
		rel.add_tag(Assault.TAG)
		Hostility.raise(rel, Hostility.Level.WARNING)
	return {"culprit": culprit, "facts": facts}


## Raccontando la notizia di un morto si dice anche se è già stato avvertito chi di
## dovere (RumorExchange): così chi la sente non ricorre in caserma.
static func share_report(speaker: NpcMind, listener: NpcMind, told: Memory) -> void:
	var dead_id := &""
	if told.verb == Mortality.VERB_DIED:
		dead_id = told.subject
	elif told.verb == Mortality.VERB_KILLED:
		dead_id = told.object
	if dead_id != &"" and knows_reported(speaker, dead_id):
		learn_reported(listener, dead_id)


static func _reported_key(dead_id: StringName) -> String:
	return "%s|%s|" % [dead_id, VERB_REPORTED]

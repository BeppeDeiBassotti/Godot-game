class_name MindMemory
extends RefCounted
## Il collegamento tra i ricordi e quello che un NPC pensa degli altri (logica pura,
## aiutante di NpcMind come MindPlanning). Vedi docs/schede/07_ricordi_e_scelte.md.
##
## Tre strati: la rabbia o la gioia del momento è già in Relationship.affection (torna
## verso la base in poche ore); il GIUDIZIO FRESCO viene dai ricordi vivi e dura giorni;
## il RESIDUO è quello che un ricordo forte lascia nell'affetto di base quando viene
## dimenticato. Le scelte leggono la STIMA = affetto + giudizio fresco (regard_for).

## Quanto un verbo dice di chi l'ha fatto (0..1). Un verbo che non è qui non giudica
## nessuno: "ha lasciato perdere la legna" fa pena, non antipatia. Un verbo nuovo che
## deve pesare sulla stima va aggiunto qui (e in MemoryText.VERBS per raccontarlo).
const JUDGED := {
	&"insulted": 1.0, &"stole": 1.0, &"stole_from": 1.0, &"lied_about": 1.0,
	&"gave": 1.0, &"comforted": 1.0, &"visited": 1.0, &"thanked": 1.0, &"made_peace": 1.0, &"kept_company": 1.0, &"stood_up": 1.0, &"turned_down": 0.5, &"badmouthed": 1.0, &"broke_promise": 1.0, &"helped": 1.0, &"made_a_scene": 0.6, &"treated": 1.0, &"suspected": 1.0, &"invites_all": 0.5, &"calmed": 1.0, &"told_off": 0.8, &"entered_home": 1.0, &"snooped_room": 0.6, &"entered_forbidden": 1.0, &"forced_lock": 1.0,
	&"picked_lock": 0.7, &"climbed_window": 0.7, &"opened_window": 0.5, &"hit": 1.0, &"knocked_out": 1.0, &"came_armed": 0.6, &"carries_item_of": 0.8, &"passed_on": 0.6, &"threatened": 1.0, &"intimidated": 0.8, &"accused": 0.8, &"flirted_with": 0.5, &"made_jealous": 0.8, &"cured": 1.0, &"cursed_at": 1.0, &"gave_back": 0.6, &"broke_up_with": 1.0, &"let_down": 0.6,
	&"shots_fired": 0.8, &"shot_in_village": 1.0, &"blew_up": 1.0, &"hurt_animal": 1.0, &"killed_animal": 1.0,
	&"nearly_killed": 1.0, &"killed": 1.0, &"saved": 1.0,
	&"missing_item": 0.6, &"took": 0.3, &"asked_about": 1.0,
	&"reads_mail": 0.8, &"sells": 0.6, &"night_at_mine": 0.5, &"hides": 0.4,
	&"debts": 0.3, &"talks_to_goat": 0.2,
	&"traded_with": 0.5, &"lowballed": 0.6,
	&"two_names": 0.6, &"gave_false_name": 0.8,
	&"seen_high": 0.6, &"shared_substance": 0.6, &"offered_drugs": 1.0,
	&"moved_thing": 0.5, &"took_away": 0.8, &"loitered": 0.5,
	&"complimented": 1.0, &"amused": 1.0, &"shared_interest": 1.0, &"chatted_nicely": 1.0, &"pestered": 1.0,
	&"left_unpaid": 0.8, &"paid_back": 0.6, &"lent_money": 1.0, &"forgave_debt": 1.0,
	&"mocked": 1.0, &"told_child": 1.0, &"preyed_on_sick": 1.0, &"in_the_way": 0.8, &"padded_bills": 0.6,
	&"peed_in_public": 0.6, &"foraged_unlicensed": 0.2, &"armed_in_village": 0.3,
}
## Punti di stima per punto di peso emotivo di un ricordo ancora vivissimo.
const REGARD_PER_WEIGHT := 0.4
## Una cosa sentita dire pesa la metà di una vista (e meno se chi la racconta non è creduto).
const HEARD := 0.5
## Se l'ha fatta a me pesa di più che se l'ha fatta a un altro.
const VICTIM := 1.5
## Il giudizio fresco non va oltre questo, in più o in meno.
const MAX_FRESH := 60.0
## Solo i ricordi almeno così forti lasciano il segno quando vengono dimenticati...
const RESIDUE_MIN_WEIGHT := 45.0
## ...e lasciano nell'affetto di base questa frazione di quello che pesavano da vivi.
const RESIDUE := 0.35
## Sotto questo giudizio fresco non vale la pena dirlo (F3, frasi).
const NOTICEABLE := 1.0
## Sotto questa stima ce l'ha con qualcuno: non gli attacca discorso, lo evita se può.
const GRUDGE := -15.0
## A questa stima (in negativo) la presenza di qualcuno gli rovina del tutto la compagnia.
const CANT_STAND := -50.0
## La compagnia peggiore possibile vale comunque questo (non azzera l'azione).
const WORST_COMPANY := 0.15
## Metri aggiunti alla distanza di ogni luogo non suo quando sceglie dove andare, così
## chi c'è conta anche tra due posti vicini.
const DETOUR_BASE := 5.0
## Di quanto gli sembra più lontano un posto dove c'è qualcuno che non sopporta (a CANT_STAND).
const DETOUR := 3.0
## Quanto pesa, al massimo, un brutto ricordo legato a un posto sulla distanza di quel posto.
const DREAD := 1.5
## Peso (somma dei ricordi brutti vivi in un posto) a cui il posto fa paura del tutto.
const DREAD_FULL := 40.0
## Fatti che, successi a casa sua o a lui, lo tengono in guardia finché il ricordo è vivo...
const WARY_VERBS: Array[StringName] = [&"stole_from", &"entered_home", &"entered_forbidden", &"forced_lock", &"picked_lock", &"climbed_window", &"missing_item", &"missing_key"]
## ...cioè sopra questa salienza: tiene la porta chiusa a chiave per giorni, non per ore.
const WARY_SALIENCE := 0.4
const WARY_HOURS := 3.0
## Dopo le scuse resta questa parte di un torto leggero, e questa di uno grave
## (peso oltre GRAVE): le scuse valgono poco per i torti gravi.
const APOLOGY_LIGHT := 0.4
const APOLOGY_GRAVE := 0.8
const GRAVE := 50.0
## Dopo averglielo detto in faccia gli resta questa parte del rancore.
const VENT := 0.5
## I torti per cui si chiedono scuse (owed_apology): cose fatte, non sospetti
## ("missing_item", "suspected"), curiosità ("asked_about") o impressioni ("came_armed").
const APOLOGY_VERBS: Array[StringName] = [
	&"insulted", &"stole", &"stole_from", &"lied_about", &"entered_home", &"snooped_room", &"entered_forbidden", &"forced_lock",
	&"picked_lock", &"climbed_window", &"hit", &"knocked_out", &"threatened", &"intimidated", &"accused",
	&"cursed_at", &"broke_promise", &"stood_up", &"lowballed", &"gave_false_name",
	&"hurt_animal", &"killed_animal", &"blew_up", &"nearly_killed", &"badmouthed", &"made_a_scene",
	&"moved_thing", &"took_away", &"loitered", &"mocked", &"in_the_way",
]
## Sopra questa impulsività salta un impegno pur di non incontrare chi non sopporta.
const SKIPS_IMPULSIVITY := 60.0


## La stima: cosa pensa adesso di `other`. È quello che le scelte devono leggere.
static func regard_for(mind: NpcMind, other: StringName) -> float:
	return clampf(mind.affection_for(other) + fresh(mind, other), -100.0, 100.0)


## Il giudizio fresco: la somma dei ricordi vivi su `other`. Il conto si rifà solo
## quando i ricordi cambiano (lo leggono i punteggi di molte azioni a ogni scelta).
static func fresh(mind: NpcMind, other: StringName) -> float:
	if mind.fresh_cache_version != mind.memory.version:
		mind.fresh_cache.clear()
		mind.fresh_cache_version = mind.memory.version
	if not mind.fresh_cache.has(other):
		var total := 0.0
		for m in mind.memory.about(other):
			total += contribution(mind, m)
		mind.fresh_cache[other] = clampf(total, -MAX_FRESH, MAX_FRESH)
	return mind.fresh_cache[other]


## Quanto sposta la stima un singolo ricordo, adesso.
## Un ricordo sbiadito (salienza al minimo, tenuto solo dalla memoria lunga) si sa ma
## non brucia più: non sposta la stima. Un segno sì, poco, per sempre.
static func contribution(mind: NpcMind, m: Memory) -> float:
	if m.salience <= MemoryStore.FORGET_THRESHOLD:
		return 0.0
	return _worth(mind, m) * m.salience


## I ricordi che pesano di più sulla stima di `other`, dal più forte (per F3 e frasi).
static func reasons(mind: NpcMind, other: StringName, count: int = 1) -> Array[Memory]:
	var found: Array[Memory] = mind.memory.about(other).filter(func(m: Memory) -> bool: return absf(contribution(mind, m)) >= NOTICEABLE)
	found.sort_custom(func(a: Memory, b: Memory) -> bool: return absf(contribution(mind, a)) > absf(contribution(mind, b)))
	return found.slice(0, count)


## Di chi ha un'opinione fresca (per F3).
static func judged_people(mind: NpcMind) -> Array[StringName]:
	var people: Array[StringName] = []
	for m in mind.memory.memories:
		if not people.has(m.subject) and absf(fresh(mind, m.subject)) >= NOTICEABLE:
			people.append(m.subject)
	return people


## Luoghi segnati (scheda 24, A6): dove ha visto (o sentito di) un morto, uno sparo, un
## pestaggio, uno zombie, ci torna malvolentieri. Il peso cala con il ricordo; un segno
## (MemoryStore.is_mark) lascia per sempre un po' di disagio. Il luogo del fatto è m.place.
## Diverso da dread() (M3): quello sono i torti giudicati e allunga la strada tra posti
## simili; questo è la paura e abbassa la voglia di qualunque azione lì, anche a casa.
const PLACE_FEAR_VERBS: Array[StringName] = [&"killed", &"nearly_killed", &"shot_in_village", &"shots_fired", &"blew_up", &"died", &"saw_zombie", &"knocked_out", &"hit"]
## Quanto pesa la paura di un posto sulle azioni lì, e fin dove al massimo le abbassa.
const PLACE_FEAR := 1.5
const PLACE_FEAR_MIN := 0.15
## Casa sua la evita meno: da qualche parte deve pur dormire.
const PLACE_FEAR_MIN_HOME := 0.5
## Un fatto sentito dire spaventa la metà.
const PLACE_FEAR_HEARD := 0.5


## La paura del posto `place` (0 = nessuna, ~1 = un morto appena visto lì).
static func place_fear(mind: NpcMind, place: StringName) -> float:
	if place == &"":
		return 0.0
	# Un giro solo su tutti i ricordi quando cambiano, poi si legge per luogo: la scelta
	# chiede la paura di ogni azione e i ricordi possono essere centinaia.
	if mind.place_fear_cache_version != mind.memory.version:
		mind.place_fear_cache.clear()
		mind.place_fear_cache_version = mind.memory.version
		for m: Memory in mind.memory.memories:
			if m.place == &"" or m.emotional_weight >= 0.0 or not PLACE_FEAR_VERBS.has(m.verb):
				continue
			var heard := PLACE_FEAR_HEARD if m.source == Memory.Source.HEARD else 1.0
			mind.place_fear_cache[m.place] = float(mind.place_fear_cache.get(m.place, 0.0)) \
					+ absf(m.emotional_weight) / 100.0 * m.salience * heard
	return float(mind.place_fear_cache.get(place, 0.0))


## Quanto voglia ha di fare una cosa nel posto `place` (1 = come sempre).
static func place_factor(mind: NpcMind, place: StringName, is_home: bool) -> float:
	var fear := place_fear(mind, place)
	if fear <= 0.0:
		return 1.0
	return clampf(1.0 - fear * PLACE_FEAR, PLACE_FEAR_MIN_HOME if is_home else PLACE_FEAR_MIN, 1.0)


## Quanto in fretta gli passano i torti: moltiplica lo sbiadire dei ricordi brutti.
## Perdona prima chi è retto, fiducioso e socievole (0.7..1.4), e soprattutto chi ha
## poco rancore (Personality.grudge: diviso per la radice di grudge_factor, da 0,5 a 2;
## il fattore intero allunga invece quanto il torto resta saputo, MemoryStore.decay).
static func forgiveness(p: Personality) -> float:
	if p == null:
		return 1.0
	return lerpf(0.7, 1.4, (p.morality + p.trust + p.sociability) / 300.0) * CharacterTraits.forgiveness_factor(p) / sqrt(grudge_factor(p))


## Il profilo della memoria (richiesta dell'utente del 12/12/2026): quanto più a lungo
## del solito tiene un torto (rancore) o un favore (gratitudine). 50 = 1; 0 = un quarto
## (Nino dimentica in un giorno), 100 = quattro volte (Ernesto per mesi).
static func grudge_factor(p: Personality) -> float:
	return pow(4.0, (p.grudge - 50.0) / 50.0) if p != null else 1.0


static func gratitude_factor(p: Personality) -> float:
	return pow(4.0, (p.gratitude - 50.0) / 50.0) if p != null else 1.0


## Da chiamare a ogni tick al posto di memory.decay(): i ricordi sbiadiscono secondo il
## carattere, e quelli forti che se ne vanno lasciano il residuo nel rapporto di fondo.
## `now` = ore di gioco adesso, per la memoria lunga (MemoryStore.retain_hours); negativo
## = senza memoria lunga (i test vecchi che fanno passare le ore senza orologio).
static func fade(mind: NpcMind, delta_hours: float, now: float = -1.0) -> void:
	var p := mind.personality
	for m in mind.memory.decay(delta_hours, forgiveness(p), now, grudge_factor(p), gratitude_factor(p)):
		var worth := _worth(mind, m)
		if worth == 0.0 or absf(m.emotional_weight) < RESIDUE_MIN_WEIGHT or m.subject == LockRules.SOMEONE:
			continue
		var rel := mind.relationship_with(m.subject)
		rel.baseline_affection = clampf(rel.baseline_affection + worth * RESIDUE, -100.0, 100.0)
	if mind.household != null and is_wary(mind):
		mind.household.become_cautious(WARY_HOURS)


## Quanto vale un ricordo per la stima di chi l'ha fatto, a ricordo vivissimo.
static func _worth(mind: NpcMind, m: Memory) -> float:
	if m.subject == mind.npc_id or not JUDGED.has(m.verb):
		return 0.0
	var w := m.emotional_weight * float(JUDGED[m.verb]) * REGARD_PER_WEIGHT
	if m.object == mind.npc_id:
		w *= VICTIM
	# Valori, idealismo e lealtà (CharacterTraits): neutri per chi non li ha.
	var on_friend := m.object != mind.npc_id and m.object != &"" and mind.affection_for(m.object) >= CharacterTraits.LOYAL_FRIEND
	w *= CharacterTraits.weight_factor(mind.personality, m.verb, on_friend)
	if m.source == Memory.Source.HEARD:
		w *= HEARD * m.reliability * remap(mind.trust_for(m.heard_from), -100.0, 100.0, 0.4, 1.0)
	return w


## --- La stima nelle scelte (M2) ---------------------------------------------

## Quanto gli va la compagnia di `people` (0..1): 0 se non c'è nessuno, 1 se non ce
## l'ha con nessuno, meno quanto peggio pensa di chi c'è (conta il peggiore, a metà
## con la media: una sola persona sgradita basta a guastare la tavolata).
static func company(mind: NpcMind, people: Array[StringName]) -> float:
	if people.is_empty():
		return 0.0
	var worst := 1.0
	var sum := 0.0
	for other in people:
		var liking := _liking(mind, other)
		worst = minf(worst, liking)
		sum += liking
	return (worst + sum / people.size()) * 0.5


## Con chi attacca discorso tra `candidates`: più volentieri con chi stima di più,
## mai con chi ha sotto GRUDGE. &"" se non c'è nessuno con cui abbia voglia.
static func pick_partner(mind: NpcMind, candidates: Array[StringName], rng: RandomNumberGenerator) -> StringName:
	var weights: Array[float] = []
	var total := 0.0
	for other in candidates:
		# chi detesta di nascosto in faccia è cortese: ci parla come con uno qualunque
		var regard := Loathing.shown_regard(mind, other)
		var w := 0.0 if regard < GRUDGE else 1.0 + maxf(regard, 0.0) / 25.0
		weights.append(w)
		total += w
	if total <= 0.0:
		return &""
	var roll := rng.randf() * total
	for i in candidates.size():
		roll -= weights[i]
		if roll <= 0.0 and weights[i] > 0.0:
			return candidates[i]
	return candidates[weights.find(weights.max())]


## Moltiplicatore della distanza di un luogo quando sceglie dove andare (bere, sedersi):
## 1 se chi c'è gli è indifferente, più di 1 se c'è qualcuno con cui ce l'ha.
## Anche un posto dove gli è successo qualcosa di brutto, finché se lo ricorda.
static func place_cost(mind: NpcMind, people: Array[StringName], place: StringName = &"") -> float:
	var cost := 1.0 + DREAD * dread(mind, place)
	for other in people:
		# chi nasconde non cambia strada: si vedrebbe
		var regard := Loathing.shown_regard(mind, other)
		if regard < GRUDGE:
			cost += DETOUR * clampf(regard / CANT_STAND, 0.0, 1.0)
	return cost


## Quanta voglia ha di andare a un impegno in `place` (moltiplica Agenda.pull): 1 di
## solito; 0 se lì c'è già qualcuno con cui ce l'ha e lui è impulsivo. Gli altri ci
## vanno lo stesso e tengono il muso (non gli parlano, la compagnia vale meno).
static func will_to_attend(mind: NpcMind, ctx: WorldContext, place: StringName) -> float:
	if place == &"" or place == mind.home_place or ctx.is_at(mind.npc_id, place):
		return 1.0
	if mind.personality == null or mind.personality.impulsivity < SKIPS_IMPULSIVITY:
		return 1.0
	for other in ctx.people_at(place, mind.npc_id):
		if Loathing.shown_regard(mind, other) < GRUDGE:
			return 0.0
	return 1.0


## 1 = mi va bene che ci sia, WORST_COMPANY = non lo sopporto.
static func _liking(mind: NpcMind, other: StringName) -> float:
	var regard := regard_for(mind, other)
	if regard >= GRUDGE:
		return 1.0
	return remap(clampf(regard, CANT_STAND, GRUDGE), CANT_STAND, GRUDGE, WORST_COMPANY, 1.0)


## --- Ricordi che diventano abitudini e obiettivi (M3) -------------------------

## Quanto gli pesa tornare in `place` (0..1): i fatti brutti che ricorda di lì.
## Casa sua e i posti dove lavora non li teme (l'ostessa all'osteria ci va comunque), e
## le voci sentite dire non bastano: conta quello che ha visto o subito lì.
static func dread(mind: NpcMind, place: StringName) -> float:
	if place == &"" or place == mind.home_place or mind.workplaces.has(place):
		return 0.0
	var total := 0.0
	for m in mind.memory.memories:
		if m.place == place and m.emotional_weight < 0.0 and JUDGED.has(m.verb) and m.subject != mind.npc_id \
				and m.source != Memory.Source.HEARD:
			total -= m.emotional_weight * m.salience
	return clampf(total / DREAD_FULL, 0.0, 1.0)


## Sta in guardia: ricorda ancora bene un furto, uno scasso o un intruso a casa sua o
## ai suoi danni. Finché dura, la casa resta chiusa a chiave (Household.become_cautious).
static func is_wary(mind: NpcMind) -> bool:
	for m in mind.memory.memories:
		if m.salience >= WARY_SALIENCE and WARY_VERBS.has(m.verb) \
				and (m.place == mind.home_place or m.object == mind.npc_id or m.subject == mind.npc_id):
			return true
	return false


## Con chi ce l'ha di più tra `people`, se la stima è sotto `below`. &"" = con nessuno.
## Chi la chiama per le sfuriate (GoalTriggers) passa solo gli abitanti (ctx.npc_places):
## nessuno va a dirne quattro al giocatore, che non ha una casa.
static func most_resented(mind: NpcMind, people: Array[StringName], below: float) -> StringName:
	var worst := &""
	var lowest := below
	for other in people:
		if other == mind.npc_id:
			continue
		var regard := regard_for(mind, other)
		if regard < lowest:
			lowest = regard
			worst = other
	return worst


## Gliel'ha detto in faccia: i ricordi brutti su `other` perdono forza (non spariscono).
static func vent(mind: NpcMind, other: StringName) -> void:
	for m in mind.memory.about(other):
		if m.emotional_weight < 0.0:
			m.salience *= VENT
	mind.memory.version += 1


## --- Rimediare (M4) ------------------------------------------------------------

## Il torto più pesante di `from` per cui non ha ancora chiesto scusa, o null.
static func wrong_to_apologize_for(mind: NpcMind, from: StringName) -> Memory:
	var worst: Memory = null
	var heaviest := -NOTICEABLE
	for m in mind.memory.about(from):
		var c := contribution(mind, m)
		if not m.apologized and c < heaviest:
			heaviest = c
			worst = m
	return worst


## Il torto più pesante che `from` ha fatto DAVVERO a lui e per cui gli deve delle
## scuse, o null. Più stretto di wrong_to_apologize_for(): conta solo un torto vero
## (non un sospetto, una cosa che "si dice" e non è successa, un'arma vista addosso),
## fatto a lui, in casa sua o alle sue bestie, che gli pesa ancora. È la regola della
## riga "Ti devo delle scuse" del giocatore (GrudgeTalk).
static func owed_apology(mind: NpcMind, from: StringName) -> Memory:
	var worst: Memory = null
	var heaviest := -NOTICEABLE
	for m in mind.memory.about(from):
		if m.apologized or not m.is_true or not APOLOGY_VERBS.has(m.verb) or not _done_to(mind, m):
			continue
		var c := contribution(mind, m)
		if c < heaviest:
			heaviest = c
			worst = m
	return worst


## Vero se il fatto `m` l'ha subito lui: a lui, in casa sua, alle sue cose o bestie
## (l'oggetto del ricordo è lui), o una promessa fatta a lui (la ricorda di prima mano).
static func _done_to(mind: NpcMind, m: Memory) -> bool:
	if m.object == mind.npc_id:
		return true
	if m.place != &"" and m.place == mind.home_place:
		return true
	return m.verb == &"broke_promise" and m.source != Memory.Source.HEARD


## `from` chiede scusa del suo torto più pesante: il ricordo perde forza, molto se era
## una cosa leggera e lui perdona facilmente, poco se era grave. Vale una volta per
## torto. Restituisce true se le scuse sono state prese bene (torto leggero).
static func apologize(mind: NpcMind, from: StringName) -> bool:
	return accept_apology(mind, wrong_to_apologize_for(mind, from))


## Le scuse per il torto `m` (vedi apologize()). False anche se `m` è null.
static func accept_apology(mind: NpcMind, m: Memory, cold := false) -> bool:
	if m == null:
		return false
	var grave := cold or absf(m.emotional_weight) >= GRAVE
	var left := APOLOGY_GRAVE if grave else APOLOGY_LIGHT
	m.salience *= clampf(left / forgiveness(mind.personality), 0.1, 0.95)
	m.apologized = true
	mind.memory.version += 1
	return not grave

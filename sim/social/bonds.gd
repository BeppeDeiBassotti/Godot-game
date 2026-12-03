class_name Bonds
extends RefCounted
## I legami tra abitanti: amicizie, cotte, coppie, storie finite (logica pura).
## Niente è scritto in anticipo: un legame nasce da quello che si fanno e si dicono, con
## dentro il caso. L'amicizia è la stima e la fiducia che durano. L'amore è
## un'**attrazione** (`Relationship.attraction`, 0..100) che cresce quando due si
## trovano bene (chiacchiere, serate insieme), quanto in fretta lo decide l'**intesa**
## tra i due (`Relationship.chemistry`), tirata a sorte la prima volta che si parlano:
## in ogni partita si piacciono persone diverse. Anche una voce ("ha un debole per
## te"), vera o inventata dal giocatore, può accendere qualcosa.
## Un legame non comanda il corpo: fa nascere un'intenzione (Intention.COURT, BE_WITH),
## un ricordo, una voce. Vedi docs/schede/12_legami.md.

enum Kind { NONE, FRIEND, CRUSH, COUPLE, EX, FAMILY }

## Amico: stima e fiducia almeno così.
const FRIEND_REGARD := 40.0
const FRIEND_TRUST := 20.0
## Attrazione da cui è una cotta (e comincia a cercarlo), e da cui è amore.
const CRUSH := 45.0
const LOVE := 70.0
## Etichette nella Relationship.
const TAG_COUPLE := &"coppia"
const TAG_EX := &"ex"
const TAG_RIVAL := &"rivale"
## Quanto cresce l'attrazione per una chiacchierata e per una serata, con intesa piena.
const CHAT_GAIN := 5.0
const EVENING_GAIN := 14.0
## Sotto questa intesa non scatta niente: la maggior parte delle persone resta solo simpatica.
const SPARK := 0.3
## Una buca, un no, e quanto cala ogni giorno senza vedersi (le coppie no).
const STOOD_UP := -15.0
const TURNED_DOWN := -12.0
const FADE_PER_DAY := 0.5
## Sentirsi dire che piaci a qualcuno: quanto accende, con intesa piena e voce creduta.
const FLATTERED := 18.0
## Sentirselo dire in faccia, con intesa piena (FlirtTalk: conta una volta al giorno).
const FLIRT_GAIN := 9.0
## Ogni quanti anni di differenza l'intesa si dimezza, e il minimo che resta.
const AGE_GAP := 25.0
const MIN_AGE_FACTOR := 0.12
## Sotto questa stima per il compagno la storia finisce.
const BREAK_BELOW := -5.0
## Serate insieme prima di dichiararsi a chi non ricambia.
const EVENINGS_TO_CONFESS := 3
## Cosa lascia: mettersi insieme, un no a chi si dichiara, essere lasciati, la gelosia.
const TOGETHER_AFFECTION := 15.0
const TOGETHER_MOOD := 14.0
const LET_DOWN_WEIGHT := -30.0
const LET_DOWN_MOOD := -10.0
const LEFT_WEIGHT := -50.0
const LEFT_MOOD := -16.0
const JEALOUS_AFFECTION := -22.0
const JEALOUS_MOOD := -8.0
## Gelosia tra sposati (spouse_jealousy): sotto questa gelosia ci passa sopra; il peso
## del ricordo sul rivale e sul compagno, a gelosia 1.
const JEALOUS_MIN := 0.45
const RIVAL_WEIGHT := -35.0
const PARTNER_WEIGHT := -14.0
## Verbi dei ricordi (soggetto, oggetto): girano come ogni voce.
const VERB_TOGETHER := &"together_with"
const VERB_LEFT := &"broke_up_with"
const VERB_FANCIES := &"fancies"
const VERB_LET_DOWN := &"let_down"
const VERB_FLIRTED := &"flirted_with"
const VERB_MADE_JEALOUS := &"made_jealous"
## Ruoli di famiglia (NpcDefinition.family) di chi è sposato con lui.
const SPOUSE_ROLES: Array[StringName] = [&"moglie", &"marito"]
## Esiti di settle().
const TOGETHER := &"together"
const LET_DOWN := &"let_down"
## Come si legge in F3.
const LABELS := {
	Kind.FRIEND: "amico di %s", Kind.CRUSH: "ha un debole per %s",
	Kind.COUPLE: "sta con %s", Kind.EX: "ha chiuso con %s", Kind.FAMILY: "%s",
}


## Che legame sente `mind` verso `other_id` (asimmetrico, tranne la coppia).
static func kind(mind: NpcMind, other_id: StringName) -> Kind:
	var rel: Relationship = mind.relationships.get(other_id)
	if rel != null and rel.has_tag(TAG_COUPLE):
		return Kind.COUPLE
	if mind.family.has(other_id):
		return Kind.FAMILY
	if rel == null:
		return Kind.NONE
	if rel.attraction >= CRUSH:
		return Kind.CRUSH
	if rel.has_tag(TAG_EX):
		return Kind.EX
	if mind.regard_for(other_id) >= FRIEND_REGARD and rel.trust >= FRIEND_TRUST:
		return Kind.FRIEND
	return Kind.NONE


## Marito e moglie della scheda partono in coppia, già innamorati (scheda 14).
## Chiamata da NpcMind.from_definition() dopo le relazioni iniziali.
static func start_family(mind: NpcMind) -> void:
	for id: StringName in mind.family:
		if mind.family[id] in Childhood.SPOUSES:
			var rel := mind.relationship_with(id)
			rel.add_tag(TAG_COUPLE)
			rel.attraction = maxf(rel.attraction, LOVE)
			rel.chemistry = maxf(rel.chemistry, 0.8)


## Con chi sta, o &"".
static func partner_of(mind: NpcMind) -> StringName:
	for id: StringName in mind.relationships:
		if (mind.relationships[id] as Relationship).has_tag(TAG_COUPLE):
			return id
	return &""


static func attraction(mind: NpcMind, other_id: StringName) -> float:
	var rel: Relationship = mind.relationships.get(other_id)
	return rel.attraction if rel != null else 0.0


## L'intesa che `mind` sente per `other` (0..1), tirata a sorte la prima volta: di
## solito bassa, ogni tanto alta. Una grande differenza d'età la abbassa. Con un
## bambino, o tra genitori e figli, è zero per sempre (Childhood).
static func chemistry(mind: NpcMind, other_id: StringName, other_age: int, rng: RandomNumberGenerator) -> float:
	var rel := mind.relationship_with(other_id)
	var role: StringName = mind.family.get(other_id, &"")
	if Childhood.is_child(mind) or Childhood.is_child_age(other_age) or (role != &"" and not role in Childhood.SPOUSES):
		rel.chemistry = 0.0
		return 0.0
	if rel.chemistry < 0.0:
		var roll := rng.randf()
		var gap := absf(float(mind.age - other_age)) if mind.age > 0 and other_age > 0 else 0.0
		rel.chemistry = roll * roll * maxf(pow(0.5, gap / AGE_GAP), MIN_AGE_FACTOR)
	return rel.chemistry


## Quanto `mind` si lascia andare: il carattere (CharacterTraits.love_factor), e chi è
## già in coppia con un altro molto meno.
static func openness(mind: NpcMind, other_id: StringName) -> float:
	var f := CharacterTraits.love_factor(mind.personality)
	var partner := partner_of(mind)
	if partner != &"" and partner != other_id:
		f *= 0.25
	return f


## Due abitanti hanno chiacchierato: a chi si trova bene con l'altro cresce un poco
## l'attrazione, secondo l'intesa; a chi ce l'ha con lui passa.
static func after_chat(a: NpcMind, b: NpcMind, rng: RandomNumberGenerator) -> void:
	for pair: Array in [[a, b], [b, a]]:
		var mind: NpcMind = pair[0]
		var other: NpcMind = pair[1]
		var regard := mind.regard_for(other.npc_id)
		var rel := mind.relationship_with(other.npc_id)
		if regard < MindMemory.GRUDGE:
			rel.attraction = maxf(rel.attraction - 3.0, 0.0)
		elif regard >= 0.0:
			_warm(mind, other.npc_id, other.age, CHAT_GAIN * mind.satisfaction_factor(), rng)


## Una serata insieme (SocialIntentions.after_date): se l'altro è venuto l'attrazione
## cresce parecchio, e conta le serate; una buca la raffredda.
static func after_evening(mind: NpcMind, other: NpcMind, came: bool, rng: RandomNumberGenerator) -> void:
	after_evening_with(mind, other.npc_id, other.age, came, rng)


## Lo stesso, con chi non ha una mente (il giocatore).
static func after_evening_with(mind: NpcMind, other_id: StringName, other_age: int, came: bool, rng: RandomNumberGenerator) -> void:
	var rel := mind.relationship_with(other_id)
	if came:
		rel.evenings += 1
		_warm(mind, other_id, other_age, EVENING_GAIN, rng)
	else:
		rel.attraction = maxf(rel.attraction + STOOD_UP, 0.0)


## Qualcuno gli ha fatto il filo di persona (FlirtTalk): se c'è intesa l'attrazione
## cresce un poco. Restituisce di quanto è cresciuta.
static func after_flirt(mind: NpcMind, other_id: StringName, other_age: int, rng: RandomNumberGenerator) -> float:
	var rel := mind.relationship_with(other_id)
	var before := rel.attraction
	_warm(mind, other_id, other_age, FLIRT_GAIN, rng)
	return rel.attraction - before


## Un invito rifiutato.
static func turned_down(mind: NpcMind, other_id: StringName) -> void:
	var rel := mind.relationship_with(other_id)
	rel.attraction = maxf(rel.attraction + TURNED_DOWN, 0.0)


static func _warm(mind: NpcMind, other_id: StringName, other_age: int, amount: float, rng: RandomNumberGenerator) -> void:
	var rel := mind.relationship_with(other_id)
	var spark := maxf(chemistry(mind, other_id, other_age, rng) - SPARK, 0.0) / (1.0 - SPARK)
	rel.attraction = clampf(rel.attraction + amount * spark * openness(mind, other_id), 0.0, 100.0)


## `mind` ha sentito (e creduto, con affidabilità `m.reliability`) una voce. Se dice
## che piace a qualcuno che non gli dispiace, qualcosa si accende; se quel qualcuno
## non lo sopporta, gli dà solo fastidio. `ages`: id -> età (WorldContext.ages).
static func on_heard(mind: NpcMind, m: Memory, ages: Dictionary, rng: RandomNumberGenerator) -> void:
	if m == null or m.verb != VERB_FANCIES or m.object != mind.npc_id or m.subject == mind.npc_id or m.subject == AgentState.PLAYER_ID:
		return
	if mind.regard_for(m.subject) < MindMemory.GRUDGE:
		mind.relationship_with(m.subject).adjust(-2.0, 0.0)
		return
	_warm(mind, m.subject, int(ages.get(m.subject, 0)), FLATTERED * clampf(m.reliability, 0.0, 1.0), rng)


## Ha una cotta per `other_id` e non sta (ancora) con lui: vuole cercarlo. Restituisce
## la forza dell'intenzione (0 = no).
static func wants_to_court(mind: NpcMind, other_id: StringName) -> float:
	var rel: Relationship = mind.relationships.get(other_id)
	if rel == null or rel.attraction < CRUSH or rel.has_tag(TAG_COUPLE) or mind.regard_for(other_id) < 0.0:
		return 0.0
	return rel.attraction


## Dopo una serata insieme, con le due menti in mano: se tutti e due sono innamorati e
## liberi si mettono insieme (TOGETHER); se uno lo è da un pezzo e l'altro no, si
## dichiara e l'altro gli dice di no (LET_DOWN, `a` è chi ci resta male). &"" = niente.
static func settle(a: NpcMind, b: NpcMind, now: float) -> StringName:
	var ab := a.relationship_with(b.npc_id)
	var ba := b.relationship_with(a.npc_id)
	if ab.has_tag(TAG_COUPLE):
		return &""
	if ab.attraction >= LOVE and ba.attraction >= LOVE and partner_of(a) == &"" and partner_of(b) == &"":
		for pair: Array in [[a, ab, b], [b, ba, a]]:
			var mind: NpcMind = pair[0]
			var rel: Relationship = pair[1]
			rel.add_tag(TAG_COUPLE)
			rel.tags.erase(TAG_EX)
			rel.adjust_lasting(TOGETHER_AFFECTION, TOGETHER_AFFECTION)
			mind.agent.add_mood(TOGETHER_MOOD)
		return TOGETHER
	if ab.attraction >= LOVE and ba.attraction < CRUSH and ab.evenings >= EVENINGS_TO_CONFESS:
		ab.attraction *= 0.4
		ab.evenings = 0
		a.agent.add_mood(LET_DOWN_MOOD)
		_remember(a, b.npc_id, VERB_LET_DOWN, a.npc_id, LET_DOWN_WEIGHT, now)
		return LET_DOWN
	return &""


## Una volta al giorno per ogni mente: l'attrazione per chi non vede si spegne piano,
## chi sa che la persona che gli piace sta con un altro ci resta male (una volta, e
## quell'altro diventa un rivale), e chi non stima più il compagno lo lascia.
## Restituisce chi ha lasciato (id), perché chi ha in mano le due menti chiami left().
static func daily(mind: NpcMind, day: int) -> Array[StringName]:
	var dumped: Array[StringName] = []
	if mind.bonds_day == day:
		return dumped
	mind.bonds_day = day
	spouse_jealousy(mind, float(day - 1) * 24.0)
	for id: StringName in mind.relationships:
		var rel: Relationship = mind.relationships[id]
		if rel.has_tag(TAG_COUPLE):
			# marito e moglie non si lasciano: tengono il muso (spouse_jealousy, la stima)
			if mind.regard_for(id) < BREAK_BELOW and not is_spouse(mind, id):
				_end(rel)
				dumped.append(id)
			continue
		rel.attraction = maxf(rel.attraction - FADE_PER_DAY, 0.0)
		if rel.attraction >= CRUSH:
			_jealousy(mind, id)
	return dumped


## `mind` è stato lasciato da `by`: la storia finisce anche per lui, e fa male.
static func left(mind: NpcMind, by: StringName, now: float) -> void:
	var rel := mind.relationship_with(by)
	if not rel.has_tag(TAG_COUPLE):
		return
	_end(rel)
	mind.agent.add_mood(LEFT_MOOD)
	_remember(mind, by, VERB_LEFT, mind.npc_id, LEFT_WEIGHT, now)


static func _end(rel: Relationship) -> void:
	rel.tags.erase(TAG_COUPLE)
	rel.add_tag(TAG_EX)
	rel.attraction = minf(rel.attraction, 15.0)
	rel.evenings = 0


## Sa (l'ha visto o sentito) che `loved` sta con un altro: quell'altro è un rivale.
static func _jealousy(mind: NpcMind, loved: StringName) -> void:
	for m: Memory in mind.memory.memories:
		if m.verb != VERB_TOGETHER or (m.subject != loved and m.object != loved):
			continue
		var rival := m.object if m.subject == loved else m.subject
		if rival == mind.npc_id:
			continue
		var rel := mind.relationship_with(rival)
		if rel.has_tag(TAG_RIVAL):
			continue
		rel.add_tag(TAG_RIVAL)
		rel.adjust_lasting(JEALOUS_AFFECTION, -5.0)
		mind.agent.add_mood(JEALOUS_MOOD)


## `other_id` è il marito o la moglie di `mind` (NpcDefinition.family).
static func is_spouse(mind: NpcMind, other_id: StringName) -> bool:
	return SPOUSE_ROLES.has(StringName(mind.family.get(other_id, &"")))


## Gelosia tra sposati: `mind` ha visto o sentito dire che un altro fa il filo al suo
## compagno (o esce con lui), o che il compagno ha un debole per un altro. Secondo il
## carattere (CharacterTraits.jealousy) ci passa sopra oppure: quell'altro diventa un
## rivale (una volta sola), gli resta un ricordo brutto di lui ("fa il filo a Ines",
## che gira come ogni voce), tiene il muso al compagno (stima giù, umore giù) e, se è
## geloso abbastanza, va a dirglielo in faccia (SocialIntentions: TELL_OFF). Vale anche
## per il giocatore. Restituisce i rivali nuovi.
static func spouse_jealousy(mind: NpcMind, now: float) -> Array[StringName]:
	var found: Array[StringName] = []
	var partner := partner_of(mind)
	if partner == &"":
		return found
	var f := CharacterTraits.jealousy(mind.personality)
	if f < JEALOUS_MIN:
		return found
	for m: Memory in mind.memory.memories.duplicate():
		var rival := _rival_in(m, partner, mind.npc_id)
		if rival == &"" or found.has(rival):
			continue
		var rel := mind.relationship_with(rival)
		if rel.has_tag(TAG_RIVAL):
			continue
		rel.add_tag(TAG_RIVAL)
		rel.adjust_lasting(JEALOUS_AFFECTION * f, -5.0 * f)
		mind.agent.add_mood(JEALOUS_MOOD * f)
		if not (m.verb == VERB_FLIRTED and m.subject == rival and m.object == partner):
			_remember(mind, rival, VERB_FLIRTED, partner, RIVAL_WEIGHT * f, now)
		else:
			m.emotional_weight = minf(m.emotional_weight, RIVAL_WEIGHT * f)
		_remember(mind, partner, VERB_MADE_JEALOUS, mind.npc_id, PARTNER_WEIGHT * f, now)
		found.append(rival)
	return found


## Chi c'entra con il compagno in questo ricordo (fa il filo, ha un debole, ci sta
## insieme). &"" = nessuno.
static func _rival_in(m: Memory, partner: StringName, me: StringName) -> StringName:
	var other := &""
	match m.verb:
		VERB_FLIRTED:
			other = m.subject if m.object == partner else &""
		VERB_FANCIES, VERB_TOGETHER:
			if m.subject == partner:
				other = m.object
			elif m.object == partner:
				other = m.subject
	if other == me or other == partner or other == LockRules.SOMEONE:
		return &""
	return other


## Per F3: "sta con Rosa", "ha un debole per Giulia", "amico di Ernesto".
static func lines(mind: NpcMind, names: Dictionary = {}) -> PackedStringArray:
	var out := PackedStringArray()
	var people: Array = mind.relationships.keys()
	for id: StringName in mind.family:
		if not id in people:
			people.append(id)
	for id: StringName in people:
		var k := kind(mind, id)
		if k != Kind.NONE:
			var who := MemoryText.name_of(id, names)
			var text := String(LABELS[k]) % (who if k != Kind.FAMILY else "%s (%s)" % [who, mind.family[id]])
			if k == Kind.CRUSH or k == Kind.COUPLE:
				text += " (%d)" % int(attraction(mind, id))
			out.append(text)
		var rel: Relationship = mind.relationships.get(id)
		if rel != null and rel.has_tag(TAG_RIVAL):
			out.append("geloso di %s" % MemoryText.name_of(id, names))
	return out


static func _remember(mind: NpcMind, subject: StringName, verb: StringName, object: StringName, weight: float, now: float) -> void:
	var m := Memory.new()
	m.id = StringName("%s_%s_%s_%d" % [subject, verb, object, int(now / 24.0) + 1])
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	m.game_time = now
	mind.memory.add(m)

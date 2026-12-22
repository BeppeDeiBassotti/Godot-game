class_name Loathing
extends RefCounted
## Detestare qualcuno, e se farlo vedere (logica pura, aiutante di NpcMind come
## MindMemory). Richiesta dell'utente del 22/12/2026: alcuni abitanti si detestano
## davvero, chi apertamente e chi di nascosto.
##
## Detestare non è uno stato in più: è la stima molto bassa (`DETESTS`). Quello che
## questa classe aggiunge è **cosa ne fa vedere**:
## - **apertamente**: saluta a denti stretti, non attacca discorso, gira alla larga,
##   non ci fa affari, ne parla male con chiunque;
## - **di nascosto**: in faccia è cortese come con tutti (saluta, ci parla, ci fa
##   affari, non cambia strada), e ne parla male solo con chi non gli vuole bene.
## Chi nasconde e chi no lo dice la scheda (`NpcDefinition.loathing`, che diventa
## un'etichetta sulla `Relationship`) per gli odi vecchi; per quelli che nascono in
## partita lo decide il carattere. Una sfuriata toglie la maschera per sempre.
##
## Chi deve sapere come uno tratta in faccia un altro abitante legge `shown_regard()`,
## non la stima; chi deve sapere cosa prova davvero legge la stima come sempre.

## Stima da cui uno non è più "ce l'ho con lui": non lo può vedere.
const DETESTS := -45.0
## Etichette sulla Relationship (salvate con lei): come lo porta.
const TAG_HIDDEN := &"detesta_nascosto"
const TAG_OPEN := &"detesta_palese"
## I due modi nella scheda (`NpcDefinition.loathing`: altro_id -> modo).
const MODE_HIDDEN := &"nascosto"
const MODE_OPEN := &"palese"
## La stima che fa vedere chi nasconde: né caldo né freddo, come con uno qualunque.
const POLITE := 0.0
## Senza etichetta decide il carattere: sotto questo coraggio non lo dice in faccia.
const TIMID := 40.0
## Un odio vecchio (già nella base dell'affetto) spinge meno di un torto fresco:
## è lo sfondo di tutti i giorni, non una cosa da fare oggi.
const STANDING_STRENGTH := 0.6
## La tentazione di un dispetto (SocialIntentions.spite_chance) per un odio vecchio: ci
## convive da anni, non ruba qualcosa ogni settimana.
const STANDING_SPITE := 0.15
## Quanto pesa sul polso del paese rispetto a un rancore nato adesso.
const STANDING_TENSION := 0.1
## Peso, in chi ascolta, del ricordo "ha parlato male di X" detto senza un fatto.
const SLANDER := -8.0


## Vero se `mind` non può vedere `other` (stima sotto DETESTS).
static func detests(mind: NpcMind, other: StringName) -> bool:
	return mind.regard_for(other) <= DETESTS


## Vero se è un odio vecchio: sta nella base dell'affetto, non nei ricordi freschi.
static func standing(mind: NpcMind, other: StringName) -> bool:
	var rel: Relationship = mind.relationships.get(other)
	return rel != null and rel.baseline_affection <= DETESTS


## Vero se è un odio vecchio e adesso non c'è un torto fresco ad accenderlo.
static func dormant(mind: NpcMind, other: StringName) -> bool:
	return standing(mind, other) and MindMemory.fresh(mind, other) > MindMemory.GRUDGE


## Vero se lo detesta e non lo fa vedere. Con il giocatore vale sempre falso: lì
## decidono ostilità, reazioni e facce.
# TODO(dopo la 1.0): un abitante che detesta il giocatore di nascosto.
static func hides(mind: NpcMind, other: StringName) -> bool:
	if other == AgentState.PLAYER_ID or not detests(mind, other):
		return false
	var rel: Relationship = mind.relationships.get(other)
	if rel != null and rel.has_tag(TAG_OPEN):
		return false
	if rel != null and rel.has_tag(TAG_HIDDEN):
		return true
	var p := mind.personality
	if p == null or p.impulsivity >= SocialIntentions.HOT_IMPULSIVITY:
		return false
	return CharacterTraits.masks_feelings(p) or p.courage < TIMID


## La stima che fa vedere a `other` e a chi guarda: quella vera, oppure la cortesia
## di chi nasconde.
static func shown_regard(mind: NpcMind, other: StringName) -> float:
	return maxf(mind.regard_for(other), POLITE) if hides(mind, other) else mind.regard_for(other)


## Scrive nella mente appena nata il modo della scheda.
static func start(mind: NpcMind, other: StringName, mode: StringName) -> void:
	var rel := mind.relationship_with(other)
	rel.tags.erase(TAG_HIDDEN)
	rel.tags.erase(TAG_OPEN)
	rel.add_tag(TAG_HIDDEN if mode == MODE_HIDDEN else TAG_OPEN)


## Gliel'ha detto in faccia: da adesso non nasconde più niente.
static func reveal(mind: NpcMind, other: StringName) -> void:
	var rel: Relationship = mind.relationships.get(other)
	if rel == null or not detests(mind, other):
		return
	rel.tags.erase(TAG_HIDDEN)
	rel.add_tag(TAG_OPEN)


## Come sfoga un odio vecchio, quando non c'è un torto fresco: chi nasconde ne parla
## male alle spalle; chi non nasconde ne parla male se è uno che parla, se no gira
## alla larga. La sfuriata resta per i torti nuovi (e per il regista).
static func standing_kind(mind: NpcMind, other: StringName) -> StringName:
	if hides(mind, other):
		return Intention.BADMOUTH
	var p := mind.personality
	if p != null and p.sociability >= SocialIntentions.TALKER_SOCIABILITY:
		return Intention.BADMOUTH
	return Intention.AVOID


## Vero se di `about` con `listener` non ne sparla: lo detesta di nascosto, e l'altro
## gli vuole bene (glielo andrebbe a dire).
static func holds_tongue(speaker: NpcMind, listener: NpcMind, about: StringName) -> bool:
	return hides(speaker, about) and listener.regard_for(about) >= SocialTalk.PROTECTS_FROM


## `speaker` ne dice peste e corna di qualcuno a `listener`, anche senza un fatto da
## raccontare: a chi ascolta resta "ha parlato male di X", che gira come ogni voce e
## brucia se arriva all'interessato. Chi nasconde lo fa solo con chi non stima X.
## Restituisce di chi ha parlato male, o &"".
static func slander(speaker: NpcMind, listener: NpcMind, now: float) -> StringName:
	for i in speaker.intentions.of_kind(Intention.BADMOUTH):
		var about := i.toward
		if about == listener.npc_id or about == AgentState.PLAYER_ID or not detests(speaker, about):
			continue
		if holds_tongue(speaker, listener, about):
			continue
		var regard := listener.regard_for(about)
		var m := Memory.new()
		m.id = StringName("%s_badmouthed_%s_%d" % [speaker.npc_id, about, int(now / 24.0) + 1])
		m.subject = speaker.npc_id
		m.verb = &"badmouthed"
		m.object = about
		m.game_time = now
		m.emotional_weight = SLANDER + SocialTalk.BADMOUTHED_PER_REGARD * maxf(regard, 0.0)
		if listener.memory.knows(m.key()):
			continue
		if regard >= SocialTalk.PROTECTS_FROM:
			listener.relationship_with(speaker.npc_id).adjust(SocialTalk.DEFENDS_AFFECTION, SocialTalk.DEFENDS_TRUST)
		listener.memory.add(m)
		return about
	return &""


## Chi detesta, per F3: "Aldo (di nascosto)", "Tóni (apertamente)".
static func lines(mind: NpcMind, names: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for other: StringName in mind.relationships:
		if other != AgentState.PLAYER_ID and detests(mind, other):
			out.append("%s (%s)" % [MemoryText.name_of(other, names), "di nascosto" if hides(mind, other) else "apertamente"])
	return out

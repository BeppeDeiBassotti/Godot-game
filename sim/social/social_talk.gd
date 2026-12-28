class_name SocialTalk
extends RefCounted
## Le parole con uno scopo (logica pura, aiutante di RumorExchange): cosa un NPC sceglie
## di raccontare e cosa tace per via di quello che vuole dalle persone, e come lo prende
## chi ascolta. Vedi docs/schede/08_intenzioni_sociali.md.
##
## Sparlare: chi ha l'intenzione BADMOUTH verso qualcuno racconta per prima cosa il
## peggio che sa di lui, e chi ascolta ricorda anche chi è stato a parlarne male.
## Mettere in guardia: a qualcuno che stima racconta per primo il torto che gli hanno fatto.
## Difendere: non passa le cose brutte su chi stima, e chi le sente su un amico ci
## crede meno e guarda storto chi le racconta.

## Sopra questa stima non racconta in giro il male di qualcuno, e ci crede meno.
const PROTECTS_FROM := 30.0
## Quanto resta dell'affidabilità di una voce cattiva su un amico.
const DOUBT := 0.5
## Affetto e fiducia persi verso chi viene a raccontare male di un amico.
const DEFENDS_AFFECTION := -3.0
const DEFENDS_TRUST := -2.0
## Peso del ricordo "ha parlato male di X" in chi ascolta: di base, e in più per punto
## di stima che ha per X.
const BADMOUTHED := -10.0
const BADMOUTHED_PER_REGARD := -0.5
## Se arriva all'orecchio dell'interessato, per lui pesa almeno così.
const ABOUT_ME := -40.0


## Quello che `speaker` ha uno scopo per raccontare a `listener`, prima di ogni altra
## chiacchiera, o null. Lo dice anche se non è in vena di parlare.
static func pick(speaker: NpcMind, listener: NpcMind) -> Memory:
	for i in speaker.intentions.of_kind(Intention.BADMOUTH):
		if i.toward == listener.npc_id or Loathing.holds_tongue(speaker, listener, i.toward):
			continue
		var dirt := _worst_news(speaker, listener, func(m: Memory) -> bool: return m.subject == i.toward)
		if dirt != null:
			return dirt
	if speaker.regard_for(listener.npc_id) >= SocialIntentions.FOND:
		return _worst_news(speaker, listener, func(m: Memory) -> bool: return m.object == listener.npc_id)
	return null


## Vero se `speaker` sta sparlando: `m` è il male di qualcuno di cui vuole parlare male.
static func is_badmouthing(speaker: NpcMind, m: Memory) -> bool:
	var i := speaker.intentions.toward(m.subject)
	return i != null and i.kind == Intention.BADMOUTH and m.emotional_weight < 0.0


## Vero se `speaker` questo se lo tiene: è il male di qualcuno che stima.
static func protects(speaker: NpcMind, m: Memory) -> bool:
	return _is_blame(m) and m.subject != speaker.npc_id and speaker.regard_for(m.subject) >= PROTECTS_FROM


## `listener` sta per sentire `heard` da `speaker` (da chiamare prima di ricordarlo).
## Una voce cattiva su un amico la crede meno, e chi la porta gli piace meno; se
## l'altro stava sparlando, si ricorda anche quello. Una maldicenza su di lui brucia.
static func hear(speaker: NpcMind, listener: NpcMind, heard: Memory, badmouthing: bool, now: float) -> void:
	# da uno che detesta già se l'aspetta: è un'altra goccia, non una pugnalata
	if heard.verb == &"badmouthed" and heard.object == listener.npc_id and not Loathing.standing(listener, heard.subject):
		heard.emotional_weight = minf(heard.emotional_weight, ABOUT_ME)
	if not _is_blame(heard) or heard.subject == listener.npc_id:
		return
	var regard := listener.regard_for(heard.subject)
	if regard >= PROTECTS_FROM:
		heard.reliability *= DOUBT
		listener.relationship_with(speaker.npc_id).adjust(DEFENDS_AFFECTION, DEFENDS_TRUST)
	if badmouthing:
		var m := Memory.new()
		m.id = StringName("%s_badmouthed_%s_%d" % [speaker.npc_id, heard.subject, int(now / 24.0) + 1])
		m.subject = speaker.npc_id
		m.verb = &"badmouthed"
		m.object = heard.subject
		m.game_time = now
		m.emotional_weight = BADMOUTHED + BADMOUTHED_PER_REGARD * maxf(regard, 0.0)
		listener.memory.add(m)


## Una cosa brutta fatta da qualcuno (non da chi parla né da chi ascolta, se riguarda loro).
static func _is_blame(m: Memory) -> bool:
	return m.emotional_weight < 0.0 and MindMemory.JUDGED.has(m.verb)


## Il fatto peggiore che `speaker` sa, che `listener` non sa ancora e che passa `filter`.
static func _worst_news(speaker: NpcMind, listener: NpcMind, filter: Callable) -> Memory:
	var worst: Memory = null
	for m in speaker.memory.memories:
		if not _is_blame(m) or m.subject == speaker.npc_id or m.subject == listener.npc_id or not filter.call(m):
			continue
		if listener.memory.knows(m.key()) or protects(speaker, m) or SecretRules.keeps(speaker, m):
			continue
		if worst == null or MemoryStore.interest(m) > MemoryStore.interest(worst):
			worst = m
	return worst


## "X ha parlato male di Y" raccontato a uno a cui di Y non importa: non è una notizia.
## Gira solo verso l'interessato e verso chi lo stima; quello che dice il giocatore gira
## sempre. Prima erano 49 voci su 59 in due giorni di paese (diario del 28/12/2026).
static func idle_slander(m: Memory, listener: NpcMind) -> bool:
	if m.verb != &"badmouthed" or m.subject == AgentState.PLAYER_ID or m.object == listener.npc_id:
		return false
	return listener.regard_for(m.object) < PROTECTS_FROM

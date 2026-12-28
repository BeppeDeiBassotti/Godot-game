class_name CharacterTraits
extends RefCounted
## Le regole del carattere oltre i cinque assi: cosa fanno tratti, valori e gusti
## (Personality.traits / values / likes / dislikes). Logica pura, funzioni statiche:
## chi deve sapere "è riservato?", "quanto gli pesa un furto?", "gli piace questa
## azione?" chiede qui, così un tratto nuovo è una riga in TRAITS e un caso in una
## di queste funzioni. Vedi docs/schede/10_facce_e_carattere.md.

## I tratti conosciuti: id -> descrizione di cosa fanno (la legge F3).
const TRAITS := {
	&"riservato": "non racconta i suoi guai (obiettivi fermi o falliti) a chi non è in confidenza",
	&"taciturno": "parla poco: come riservato, e racconta meno voci",
	&"orgoglioso": "i torti gli passano più piano e non fa vedere quando è ferito",
	&"generoso": "dà una mano anche a chi stima poco e dice sì ai favori con meno confidenza",
	&"burbero": "le chiacchiere lo scaldano poco; ha la fronte aggrottata anche quando sta bene",
	&"caloroso": "le chiacchiere lo scaldano in fretta; sorride spesso",
	&"pettegolo": "racconta le voci più volentieri",
	&"calcolatore": "mostra la reazione che gli conviene, non quella che prova; più tentato dai dispetti",
	&"ambiguo": "non lascia capire cosa prova: mostra una reazione di comodo",
	&"ansioso": "si allarma per poco; ha spesso le sopracciglia alzate",
	&"leale": "quello che fanno a un suo amico, nel bene e nel male, gli pesa come se l'avessero fatto a lui",
	&"gentile": "perdona prima",
	&"idealista": "bugie e promesse mancate gli pesano di più",
	&"brillante": "crede meno alle voci che gli raccontano",
	&"stralunato": "lo sguardo gli vaga e si stupisce di tutto",
	&"caotico": "mente per divertirsi, anche quando non ha niente da nascondere",
	&"inquieto": "non tiene fermi gli occhi",
	&"lunatico": "vende secondo l'umore: su di giri fa lo sconto, giù di corda alza il prezzo",
	&"superstizioso": "morti e zombie gli mettono addosso una paura che dura di più",
	&"vanitoso": "un complimento lo conquista, una presa in giro non la manda giù",
	&"ipocondriaco": "si lava più spesso degli altri e i morti lo spaventano di più",
	&"codardo": "la paura gli dura di più e davanti alle minacce cede prima",
	&"testardo": "tiene il punto quando chiede conto di qualcosa, e i torti gli passano piano",
	&"ingenuo": "crede quasi a tutto quello che gli raccontano",
	&"geloso": "se un altro fa il filo alla moglie (o al marito) se ne accorge subito, tiene il muso e va a dirglielo in faccia",
}

## Chi mente per gioco, anche sulle domande non scomode (DialogueSession.is_chaotic()).
const CHAOTIC := &"caotico"

## Tratti che cambiano la grinta di chi chiede conto di qualcosa (vedi grit()).
const GRIT := {&"burbero": 10.0, &"orgoglioso": 5.0, &"testardo": 5.0, &"codardo": -8.0, &"gentile": -10.0, &"ansioso": -5.0}

## I valori conosciuti: id -> cosa pesa (0..100, 50 = indifferente).
const VALUES := {
	&"famiglia": "la casa e chi ci sta (pesa su visite e compagnia)",
	&"fede": "la chiesa: messa e preghiera gli piacciono di più o di meno",
	&"soldi": "la roba: furti e cose sparite gli pesano di più o di meno",
	&"verita": "bugie, promesse mancate e maldicenze gli pesano di più o di meno",
	&"lavoro": "sentirsi utile: le attività che danno scopo lo attirano di più",
	&"comunita": "il paese: compagnia, visite e chiacchiere contano di più",
}

## Quale valore tocca un verbo dei ricordi (per il peso sulla stima, MindMemory._worth()).
const VALUE_OF_VERB := {
	&"stole": &"soldi", &"stole_from": &"soldi", &"missing_item": &"soldi", &"took": &"soldi", &"debts": &"soldi", &"left_unpaid": &"soldi",
	&"lied_about": &"verita", &"broke_promise": &"verita", &"badmouthed": &"verita", &"suspected": &"verita",
	&"comforted": &"comunita", &"visited": &"comunita", &"kept_company": &"comunita", &"stood_up": &"comunita",
	&"helped": &"comunita", &"thanked": &"comunita", &"made_peace": &"comunita",
	&"chatted_nicely": &"comunita", &"shared_interest": &"comunita", &"pestered": &"lavoro",
	&"entered_home": &"famiglia", &"snooped_room": &"famiglia", &"entered_forbidden": &"famiglia", &"forced_lock": &"famiglia", &"picked_lock": &"famiglia", &"climbed_window": &"famiglia",
}
## Verbi che pesano di più a un idealista.
const IDEALIST_VERBS: Array[StringName] = [&"lied_about", &"broke_promise", &"badmouthed"]
const IDEALIST := 1.25
## Quanto pesano di più a un vanitoso i complimenti e le prese in giro.
const VANITY := {&"complimented": 1.4, &"mocked": 1.3, &"insulted": 1.2}
## Un valore al massimo (100) moltiplica il peso del verbo per questo; a 0 per il reciproco.
const VALUE_SPAN := 0.3
## Sotto questa socievolezza, senza tratti scritti, conta come riservato (le schede vecchie).
const RESERVED_SOCIABILITY := 40.0
## Affetto da cui un leale considera qualcuno un amico da difendere.
const LOYAL_FRIEND := 30.0
## Quanto un gusto sposta il punteggio di un'azione (+ se piace, - se no).
const TASTE := 0.2
## Quanto un valore al massimo sposta il punteggio delle azioni che lo riguardano.
const VALUE_ACTION := 0.2
## Con questa moralità e questa impulsività, anche senza tratti, nasconde quello che prova.
const MASK_MORALITY := 35.0
const MASK_IMPULSIVITY := 40.0
## Il generoso: di quanto si abbassano le soglie per aiutare e per i favori.
const GENEROUS_HELP_MORALITY := 15.0
const GENEROUS_HELP_REGARD := 10.0
const GENEROUS_FAVOUR := 5.0


## Non racconta i suoi guai a chi non è in confidenza (GoalTalk).
static func is_reserved(p: Personality) -> bool:
	if p == null:
		return false
	if p.traits.is_empty():
		return p.sociability < RESERVED_SOCIABILITY
	return p.has_trait(&"riservato") or p.has_trait(&"taciturno")


## Mostra una reazione di comodo invece di quella che prova (nuvoletta: vedi Reaction).
static func masks_feelings(p: Personality) -> bool:
	if p == null:
		return false
	if p.has_trait(&"calcolatore") or p.has_trait(&"ambiguo"):
		return true
	return p.morality < MASK_MORALITY and p.impulsivity < MASK_IMPULSIVITY


## Non fa vedere quando è ferito (mostra indifferenza; la faccia lo tradisce).
static func hides_hurt(p: Personality) -> bool:
	return p != null and p.has_trait(&"orgoglioso")


## Moltiplica la velocità con cui gli passano i torti (MindMemory.forgiveness()).
static func forgiveness_factor(p: Personality) -> float:
	if p == null:
		return 1.0
	var f := 1.0
	if p.has_trait(&"orgoglioso"):
		f *= 0.75
	if p.has_trait(&"testardo"):
		f *= 0.85
	if p.has_trait(&"gentile"):
		f *= 1.2
	return f


## Quanto gli dura di più il terrore nato da `cause` (Terror.CAUSE_*), per i suoi tratti.
static func dread_factor(p: Personality, cause: StringName) -> float:
	if p == null:
		return 1.0
	var f := 1.15 if p.has_trait(&"codardo") else 1.0
	if p.has_trait(&"superstizioso") and cause in [Terror.CAUSE_CORPSE, Terror.CAUSE_ZOMBIE]:
		f *= 1.2
	if p.has_trait(&"ipocondriaco") and cause == Terror.CAUSE_CORPSE:
		f *= 1.2
	return f


## Fegato in meno davanti a una minaccia (Persuasion.threat_courage): il codardo, e chi
## non regge chi alza la voce (Fears).
static func threat_weakness(p: Personality) -> float:
	if p == null:
		return 0.0
	return (12.0 if p.has_trait(&"codardo") else 0.0) + (10.0 if p.fears.has(&"urla") else 0.0)


## Moltiplica l'affetto guadagnato con le chiacchiere (PlayerTalk.gain_affection()).
static func chat_warmth(p: Personality) -> float:
	if p == null:
		return 1.0
	if p.has_trait(&"caloroso"):
		return 1.4
	if p.has_trait(&"burbero"):
		return 0.6
	return 1.0


## Moltiplica la voglia di raccontare voci (RumorExchange.tell()).
static func gossip_factor(p: Personality) -> float:
	if p == null:
		return 1.0
	if p.has_trait(&"pettegolo"):
		return 1.3
	if p.has_trait(&"taciturno"):
		return 0.7
	return 1.0


## Quanto meno crede a una voce raccontata dal giocatore (0..1 da togliere; negativo =
## ci crede di più).
static func doubt(p: Personality) -> float:
	if p == null:
		return 0.0
	return (0.15 if p.has_trait(&"brillante") else 0.0) - (0.2 if p.has_trait(&"ingenuo") else 0.0)


## Tratti che cambiano il gusto per le parolacce (swearing_taste).
const SWEARING := {&"burbero": 0.6, &"pettegolo": 0.2, &"gentile": -0.4, &"ansioso": -0.3, &"idealista": -0.3, &"orgoglioso": -0.2}


## Quanto tiene il punto quando chiede conto di qualcosa (Challenge.grit): burberi e
## orgogliosi di più, gentili e ansiosi di meno.
static func grit(p: Personality) -> float:
	if p == null:
		return 0.0
	var g := 0.0
	for t: StringName in GRIT:
		if p.has_trait(t):
			g += float(GRIT[t])
	return g


## Come prende una parolaccia detta davanti a lui (CrudeTalk): sotto zero gli dà
## fastidio, sopra zero lo diverte. Chi mette la fede sopra tutto non la manda giù.
static func swearing_taste(p: Personality) -> float:
	if p == null:
		return 0.0
	var t := (p.impulsivity - 50.0) / 100.0
	if p.value_of(&"fede") >= 70.0:
		t -= 1.0
	for id: StringName in p.traits:
		t += float(SWEARING.get(id, 0.0))
	return clampf(t, -1.0, 1.0)


## Si imbarazza in fretta (FlirtTalk: arrossisce invece di rispondere a tono).
static func is_shy(p: Personality) -> bool:
	return p != null and (is_reserved(p) or p.has_trait(&"ansioso"))


## Quanto si lascia andare quando qualcuno gli piace (Bonds.openness): chi mette la
## fede sopra tutto la combatte, i riservati ci mettono di più, i calorosi di meno.
static func love_factor(p: Personality) -> float:
	if p == null:
		return 1.0
	var f := 1.0
	if p.value_of(&"fede") >= 75.0:
		f *= 0.35
	if p.has_trait(&"caloroso") or p.has_trait(&"idealista"):
		f *= 1.25
	if p.has_trait(&"riservato") or p.has_trait(&"taciturno") or p.has_trait(&"orgoglioso"):
		f *= 0.8
	return f


## Quanto se la prende chi è sposato quando sa che un altro fa il filo al compagno, o
## che il compagno ha un debole per un altro (Bonds.spouse_jealousy). Sotto
## Bonds.JEALOUS_MIN ci passa sopra; da JEALOUS_CONFRONT va a dirglielo in faccia.
## Chi è impulsivo se la prende di più, chi è gentile o ha molta fede di meno, il
## calcolatore lo tiene per sé; il tratto "geloso" lo fa scattare sempre.
static func jealousy(p: Personality) -> float:
	if p == null:
		return 0.5
	var f := lerpf(0.3, 1.0, p.impulsivity / 100.0)
	if p.has_trait(&"geloso"):
		f = maxf(f, 1.0) * 1.5
	if p.has_trait(&"gentile") or p.value_of(&"fede") >= 75.0:
		f *= 0.6
	if p.has_trait(&"calcolatore"):
		f *= 0.8
	return f


## Da questa gelosia va ad affrontare il rivale (SocialIntentions: TELL_OFF).
const JEALOUS_CONFRONT := 1.0


## Quanto più facilmente gli viene la tentazione di un dispetto (SocialIntentions.spite_chance).
static func spite_factor(p: Personality) -> float:
	if p == null:
		return 1.0
	var f := 1.0
	if p.has_trait(&"calcolatore"):
		f *= 1.5
	if p.has_trait(&"gentile") or p.has_trait(&"leale"):
		f *= 0.5
	return f


## Di quanto si abbassano, per lui, la moralità e la stima che servono per aiutare.
static func help_ease(p: Personality) -> Vector2:
	if p != null and p.has_trait(&"generoso"):
		return Vector2(GENEROUS_HELP_MORALITY, GENEROUS_HELP_REGARD)
	return Vector2.ZERO


## Di quanto si abbassa l'intesa che serve per chiedergli un favore.
static func favour_ease(p: Personality) -> float:
	return GENEROUS_FAVOUR if p != null and p.has_trait(&"generoso") else 0.0


## Moltiplica il peso di un ricordo sulla stima secondo i valori (e l'idealismo).
## `on_friend` = il torto l'ha subito un suo amico (conta per il leale).
static func weight_factor(p: Personality, verb: StringName, on_friend: bool = false) -> float:
	if p == null:
		return 1.0
	var f := 1.0
	var value: StringName = VALUE_OF_VERB.get(verb, &"")
	if value != &"":
		f *= _value_scale(p.value_of(value))
	if p.has_trait(&"idealista") and IDEALIST_VERBS.has(verb):
		f *= IDEALIST
	if p.has_trait(&"vanitoso") and VANITY.has(verb):
		f *= float(VANITY[verb])
	f *= Fears.wrong_factor(p, verb)
	if on_friend and p.has_trait(&"leale"):
		f *= MindMemory.VICTIM
	return f


## Moltiplica il punteggio di un'azione secondo gusti e valori (NpcMind.choose_action()).
## Una mente senza gusti né valori dà sempre 1.
static func action_factor(p: Personality, a: NpcAction) -> float:
	if p == null or a == null:
		return 1.0
	var f := 1.0
	var tags: Array[StringName] = [a.id, a.target_place, a.target_tag, a.animation, a.station]
	f += TASTE * p.taste(tags)
	if a.animation in [&"pregare", &"celebrare"] or a.id == &"messa":
		f *= _action_scale(p.value_of(&"fede"))
	if a.satisfies.has(&"igiene") and p.has_trait(&"ipocondriaco"):
		f *= 1.25
	if a.satisfies.has(&"scopo"):
		f *= _action_scale(p.value_of(&"lavoro"))
	if a.satisfies.has(&"socialita"):
		f *= _action_scale(p.value_of(&"comunita"))
	return maxf(f, 0.1)


static func _value_scale(v: float) -> float:
	return lerpf(1.0 - VALUE_SPAN, 1.0 + VALUE_SPAN, clampf(v, 0.0, 100.0) / 100.0)


static func _action_scale(v: float) -> float:
	return lerpf(1.0 - VALUE_ACTION, 1.0 + VALUE_ACTION, clampf(v, 0.0, 100.0) / 100.0)


## Il carattere a parole, per F3: "riservato, orgoglioso · conta: verità, lavoro · gli piace: intagliare".
static func describe(p: Personality) -> String:
	if p == null:
		return ""
	var parts: PackedStringArray = []
	if not p.traits.is_empty():
		parts.append(", ".join(p.traits.map(func(t: StringName) -> String: return String(t))))
	var high: PackedStringArray = []
	var low: PackedStringArray = []
	for k: Variant in p.values:
		var v := float(p.values[k])
		if v >= 65.0:
			high.append(String(k))
		elif v <= 35.0:
			low.append(String(k))
	if not high.is_empty():
		parts.append("conta: " + ", ".join(high))
	if not low.is_empty():
		parts.append("non conta: " + ", ".join(low))
	if not p.likes.is_empty():
		parts.append("gli piace: " + ", ".join(p.likes.map(func(t: StringName) -> String: return String(t))))
	if not p.dislikes.is_empty():
		parts.append("non sopporta: " + ", ".join(p.dislikes.map(func(t: StringName) -> String: return String(t))))
	return " · ".join(parts)


## Prezzo di chi è lunatico (Bill): quello che chiede cambia con l'umore, da MOODY_HIGH
## quando è a terra a MOODY_LOW quando è su di giri. Gli altri: 1.
const MOODY_HIGH := 1.5
const MOODY_LOW := 0.7


static func moody_price(mind: NpcMind) -> float:
	if mind.personality == null or not mind.personality.has_trait(&"lunatico") or mind.agent == null:
		return 1.0
	return lerpf(MOODY_HIGH, MOODY_LOW, clampf(mind.agent.satisfaction / 100.0, 0.0, 1.0))

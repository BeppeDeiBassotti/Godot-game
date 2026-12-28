class_name DialogueOption
extends RefCounted
## Una riga scelta dal giocatore nella finestra di dialogo: una risposta del
## menu, un argomento, una persona, una voce, oppure un passaggio tra elenchi.
## La crea DialogueSession.options(); la UI mostra solo `label`.

enum Kind {
	CHOICE,         ## una DialogueChoice del menu (come va, insulto, arrivederci...)
	TOPIC,          ## un argomento (DialogueTopic)
	OPEN_CHAT,      ## apre l'elenco delle chiacchiere
	OPEN_PEOPLE,    ## apre l'elenco "Cosa pensa di..."
	PERSON,         ## chiede l'opinione su `person`
	OPEN_TELL,      ## apre l'elenco delle voci sentite
	TELL,           ## racconta la voce `memory`
	OPEN_INVENT,    ## apre l'elenco delle persone su cui inventare
	INVENT_PERSON,  ## sceglie su chi inventare
	INVENT,         ## inventa `template` su `person`
	BACK,           ## torna all'elenco principale
	ASK_ENTER,      ## alla porta: "Posso entrare?" (VisitRules)
	GIVE_ITEM,      ## porta all'NPC l'oggetto che gli manca per l'obiettivo `goal` (GoalTalk)
	ASK_FAVOUR,     ## chiede il favore `favour`: diventa un obiettivo dell'NPC
	COLLECT_FAVOUR, ## ritira il favore finito (`goal`)
	LIFE_GOAL,      ## chiede lo scopo di vita
	APOLOGIZE,      ## chiede scusa del torto che l'NPC ricorda (GrudgeTalk)
	PROMISE_YES,    ## l'NPC ha chiesto una mano: "ci penso io" (IntentTalk, è una promessa)
	PROMISE_NO,     ## l'NPC ha chiesto una mano: "non posso"
	INVITE_YES,     ## l'NPC ti ha invitato stasera: "ci sarò" (IntentTalk, se non vieni se lo ricorda)
	INVITE_NO,      ## l'NPC ti ha invitato stasera: "non posso"
	OPEN_ASK,       ## apre "Chiedi di…" (AskAbout)
	PICK_PERSON,    ## sceglie la persona di cui chiedere: apre le domande su `person`
	WHERE_IS,       ## "Dove trovo `person`?"
	BOND_WITH,      ## "In che rapporti siete con `person`?"
	OPEN_PLACES,    ## apre l'elenco dei posti
	PLACE,          ## chiede del posto `place`
	OPEN_VERIFY,    ## apre l'elenco delle voci da farsi confermare
	VERIFY,         ## "È vero che…?" sulla voce `memory`
	OPEN_SHOW,      ## apre "Mostra…" (ShowItem)
	SHOW,           ## mostra l'oggetto `item`
	TONE,           ## dice una cosa con il tono `tone` (ToneTalk)
	OPEN_PRESS,     ## apre "Cambia registro…": fare il filo, minacciare, accusare, calmare
	PRESS,          ## dice una cosa del tipo `act` (PhraseActs: FlirtTalk, PressTalk)
	TRADE,          ## comprare, vendere, barattare, contrattare: operazione `trade_op` (TradeTalk)
	CHALLENGE,      ## l'NPC chiede conto di una cosa d'altri che hai addosso: rispondi `move` (ChallengeTalk)
	NAME_SAY,       ## "Mi chiamo `spoken_name`." (NameTalk)
	NAME_NICKNAME,  ## "È un soprannome." quando ti chiede conto dei nomi diversi (NameTalk)
	NAME_REFUSE,    ## non dice il nome, o non spiega perché ne usa due (NameTalk)
	NAME_OFFER,     ## "Non mi sono presentato: mi chiamo…": apre la domanda del nome (NameTalk)
	OFFER,          ## offre la sostanza `item` (OfferTalk, scheda 16)
	ACTIVITY,       ## chiede di quello che sta facendo adesso: azione `act` (ActivityTalk)
	EXPLAIN,        ## l'NPC gli chiede conto di un torto: risponde `move` (ExplainTalk)
	PERMIT,         ## dal sindaco, in municipio: "Il patentino per i funghi" (PermitTalk, scheda 17)
	OPEN_INTERESTS, ## apre "Parliamo di…" (InterestTalk)
	INTEREST,       ## tira fuori il tema `act` (Interests)
	OPEN_GIFT,      ## apre "Regala…" (GiftTalk)
	GIFT,           ## regala l'oggetto `item`
	COUNTER_CHAT,   ## al banco: "Due chiacchiere…", ma sta lavorando (CounterTalk)
	CURIOUS,        ## risponde `answer` a una domanda dell'abitante sulla sua vita (CuriousTalk)
	THRESHOLD,      ## fermato sulle scale verso la parte privata: cosa risponde (ThresholdTalk)
	OPEN_SECRET,    ## apre "Quello che so…": i segreti di lui che il giocatore sospetta o sa (SecretTalk)
	PICK_SECRET,    ## sceglie il segreto `secret`: apre le leve
	SECRET_LEVER,   ## usa la leva `act` (SecretTalk.CONFRONT / SILENCE / BLACKMAIL) su `secret`
	QUEST_ASK,      ## "Ti serve una mano?": chi dà la missione `quest` la propone (QuestTalk)
	QUEST_YES,      ## accetta la missione proposta
	QUEST_NO,       ## la lascia stare, per ora
	QUEST_TURN_IN,  ## torna sulla missione in corso: la consegna o si fa dire cosa manca
	LAW,            ## l'appuntato gli contesta un fatto prima di multa o cella: risponde `move` (LawTalk)
	ALARM,          ## dopo uno sparo l'NPC gli chiede "sei stato tu?": risponde `move` (AlarmTalk, scheda 26)
	TRESPASS,       ## trovato in una stanza o nel cortile d'altri: cosa risponde (TrespassTalk)
	SCENE,          ## apre una scena scritta a mano che comincia con una riga (TalkScene.ON_ROW, scheda 19)
	QUEST_END,      ## chiude la missione `quest` con il finale `answer` (QuestEnding), parlando con lui
	RELAPSE,        ## a chi ha ripreso a bere, o a sua moglie: la riga `act` (RelapseTalk)
	WISH,           ## chiede cosa gli farebbe piacere (WishTalk)
	FEAR,           ## chiede di cosa ha paura (WishTalk)
}

var kind: Kind
var label: String
var choice: DialogueChoice
var topic: DialogueTopic
var person: StringName = &""
var place: StringName = &""
var item: ItemInstance
## ToneTalk.JOKE / KIND / BLUNT, per le righe TONE.
var tone: StringName = &""
var memory: Memory
var template: RumorTemplate
var goal: Goal
var favour: GoalDefinition
## La missione, per le righe QUEST_* (QuestTalk).
var quest: QuestDefinition
## PhraseActs.FLIRT / THREAT / ACCUSE / CALM, per le righe PRESS.
var act: StringName = &""
## Il segreto, per le righe PICK_SECRET e SECRET_LEVER.
var secret: Secret
## Challenge.Move, per le righe CHALLENGE; ExplainTalk.Move per le righe EXPLAIN.
var move: int = -1
## TradeTalk: l'operazione della riga e la cifra offerta (in euro, -1 = nessuna).
var trade_op: StringName = &""
var amount: int = -1
## I particolari della risposta (dove, quando, chi), per le righe CHALLENGE che li hanno.
var claim: Claim
## Il nome che il giocatore dice, per le righe NAME_SAY.
var spoken_name: String = ""
## La risposta (id di PlayerStory o una mossa di CuriousTalk), per le righe CURIOUS.
var answer: StringName = &""
## La percentuale di riuscita, se la riga è una prova (ingannare, intimidire, convincere):
## 5..95 (0 o 100 per un no o un sì sicuro a scuse, favori e "posso entrare?"), oppure -1 = non è una prova. La scrive Persuasion.annotate(); la finestra la
## mostra a destra. `chance_kind` è un Persuasion.Kind, `chance_why` i motivi a parole.
var chance: int = -1
var chance_kind: int = -1
var chance_why := PackedStringArray()
## Già chiesta (in questa conversazione, o per gli argomenti anche prima): la finestra
## la mostra in grigio. Si può scegliere lo stesso.
var asked: bool = false


static func make(p_kind: Kind, p_label: String) -> DialogueOption:
	var o := DialogueOption.new()
	o.kind = p_kind
	o.label = p_label
	return o


## true se sceglierla fa parlare l'NPC (altrimenti cambia solo l'elenco).
func npc_answers() -> bool:
	return kind in [Kind.CHOICE, Kind.TOPIC, Kind.PERSON, Kind.TELL, Kind.INVENT, Kind.ASK_ENTER,
		Kind.GIVE_ITEM, Kind.ASK_FAVOUR, Kind.COLLECT_FAVOUR, Kind.LIFE_GOAL, Kind.APOLOGIZE,
		Kind.PROMISE_YES, Kind.PROMISE_NO, Kind.INVITE_YES, Kind.INVITE_NO, Kind.CHALLENGE,
		Kind.WHERE_IS, Kind.BOND_WITH, Kind.PLACE, Kind.VERIFY, Kind.SHOW, Kind.TONE, Kind.PRESS, Kind.SECRET_LEVER, Kind.TRADE,
		Kind.NAME_SAY, Kind.NAME_NICKNAME, Kind.NAME_REFUSE, Kind.NAME_OFFER, Kind.OFFER, Kind.ACTIVITY, Kind.EXPLAIN, Kind.PERMIT,
		Kind.INTEREST, Kind.GIFT, Kind.COUNTER_CHAT, Kind.CURIOUS, Kind.THRESHOLD,
		Kind.QUEST_ASK, Kind.QUEST_YES, Kind.QUEST_NO, Kind.QUEST_TURN_IN, Kind.QUEST_END, Kind.ALARM, Kind.LAW, Kind.TRESPASS, Kind.RELAPSE, Kind.WISH, Kind.FEAR]


## La chiave con cui la conversazione ricorda di averla già chiesta ("" = non si segna:
## i passaggi tra elenchi, le risposte alle domande dell'abitante).
func ask_key() -> String:
	match kind:
		Kind.TOPIC:
			return "argomento:%s" % topic.id
		Kind.PERSON:
			return "opinione:%s" % person
		Kind.WHERE_IS:
			return "dove:%s" % person
		Kind.BOND_WITH:
			return "legame:%s" % person
		Kind.PLACE:
			return "posto:%s" % place
		Kind.VERIFY:
			return "vero:%s" % (memory.key() if memory != null else "")
		Kind.ACTIVITY:
			return "attivita:%s" % act
		Kind.LIFE_GOAL:
			return "scopo"
		Kind.WISH:
			return "desiderio"
		Kind.FEAR:
			return "paura"
		Kind.INTEREST:
			return "tema:%s" % act
	return ""

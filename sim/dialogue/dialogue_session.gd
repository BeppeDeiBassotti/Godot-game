class_name DialogueSession
extends RefCounted
## Una conversazione in corso tra il giocatore e un NPC.
##
## L'NPC dice una battuta; il giocatore sceglie una riga tra le opzioni
## (options()): un argomento (DialogueTopic, con botta e risposta e tre livelli
## di sincerità), due chiacchiere (DialogueChoice), l'opinione su un'altra
## persona, una voce da raccontare o da inventare. L'NPC risponde, e così via
## finché uno dei due chiude.
##
## Logica pura (R1, R11): la finestra ui/dialogue_box.gd la usa e la mostra,
## i test la usano direttamente. I fatti da ricordare (un insulto, domande
## sospette) non vengono scritti nella memoria da qui: la UI li manda a
## RumorBus.report() (R6).

enum View { ROOT, CHAT, FOLLOWUP, PEOPLE, TELL, INVENT_PEOPLE, INVENT_WHAT, ASK, PERSON_ASK, PLACES, VERIFY, SHOW, PRESS, INTERESTS, GIFT, SECRETS, SECRET_LEVERS }

## Quanti ricordi più interessanti l'NPC considera quando racconta le voci.
const RUMOR_CANDIDATES := 5
## Quanti argomenti al massimo nell'elenco principale (tasti 1–9).
const MAX_TOPICS := 4
## Quante righe mostra al massimo la finestra.
const MAX_ROWS := 9
## Quante voci al massimo nell'elenco da raccontare.
const MAX_TELL := 7
## Domande sullo stesso argomento senza novità prima che l'NPC si spazientisca.
const PATIENCE := 2
## ...e prima che chiuda la conversazione.
const PATIENCE_END := 4
## Affetto perso a ogni insistenza di troppo.
const INSIST_AFFECTION := -4.0
## Affetto perso sul momento a richiedere una cosa che ha già detto.
const REPEAT_AFFECTION := -1.5
## Fiducia guadagnata quando l'NPC si apre di un livello su un argomento.
const OPEN_UP_TRUST := 2.0

var mind: NpcMind
var books: Array[PhraseBook] = []
var menu: DialogueMenu
var topics: TopicBook
## Quello che sa il giocatore (sblocchi, voci da raccontare).
var knowledge: PlayerKnowledge
## L'ultima battuta dell'NPC.
var npc_line: String = "":
	set(value):
		npc_line = value
		npc_beats = PackedStringArray([value])
## Le frasi una dietro l'altra che formano npc_line (la finestra le mostra una alla volta).
## Chi assegna npc_line di nuovo ricomincia da una frase sola; then() ne aggiunge una.
var npc_beats := PackedStringArray()
## L'NPC era occupato (dorme) quando si è cominciato a parlare.
var busy: bool = false
var over: bool = false
var view: View = View.ROOT
## La scena scritta a mano che può cominciare con una riga (TalkScene.ON_ROW), o null: la
## mette e la fa partire la finestra (DialogueBox), qui compare solo tra le righe.
var scene_row: TalkScene
## Fatti nuovi da ricordare, come Memory senza ora: chi usa la sessione li
## prende con take_facts() e li manda a RumorBus.report().
var pending_facts: Array[Memory] = []
## id -> nome da mostrare (gli altri abitanti; vedi MemoryText).
var names: Dictionary = {}
## id -> età (da ctx.ages): di un bambino certe cose non si dicono.
var ages: Dictionary = {}
## Cosa ha imparato il giocatore in questa conversazione (per la UI).
var learned: Array[StringName] = []
## Di chi ha sentito fare il nome per la prima volta in questa conversazione (per la UI).
var heard_of: Array[StringName] = []
## Si parla sulla soglia: l'NPC è venuto ad aprire perché il giocatore ha bussato.
## La prima scelta è "Posso entrare?" (VisitRules).
var at_door: bool = false
## Risposta alla richiesta di entrare: VisitRules.Answer, oppure -1 se non chiesto.
var entry_answer: int = -1
## L'inventario del giocatore, per portare e ritirare oggetti (GoalTalk). Può mancare.
var player_inventory: Inventory
## In questa conversazione ha già chiesto lo scopo di vita.
var asked_life_goal: bool = false
## Ha già chiesto in questa conversazione cosa gli farebbe piacere e cosa teme (WishTalk).
var asked_wish: bool = false
var asked_fear: bool = false
## L'oggetto per cui l'NPC ha appena chiesto una mano e aspetta un sì o un no (IntentTalk).
var pending_ask: StringName = &""
## L'ora (ore di gioco totali) della serata a cui l'NPC ha appena invitato il giocatore, o -1.
var pending_invite: float = -1.0
## L'intenzione da cui viene l'invito (Intention.BE_WITH o COURT).
var invite_kind: StringName = &""
## Come ha preso l'arma che il giocatore ha addosso (ArmedRules.Stance), o -1.
var armed_stance: int = -1
## La sfida in corso (stato di Challenge.ask()): l'NPC ha chiesto conto di una cosa
## d'altri che il giocatore ha addosso e aspetta una risposta. Vuoto se non c'è.
var challenge: Dictionary = {}
## L'NPC gli sta chiedendo conto di un torto (ExplainTalk): {"memory"}; vuoto = no.
var explain: Dictionary = {}
## La domanda "sei stato tu?" dopo uno sparo (AlarmTalk, scheda 26): {alarm, tense}. Vuoto = nessuna.
var alarm_ask: Dictionary = {}
## Il colloquio con l'appuntato prima di multa o cella (LawTalk): il LawBook.hearing aperto. Vuoto = nessuno.
var law_ask: Dictionary = {}
## La domanda aperta di chi l'ha fermato sulle scale di casa sua (ThresholdTalk), o {}.
var threshold: Dictionary = {}
## La domanda aperta di chi l'ha trovato dove non deve stare (TrespassTalk): {where, room, verdict, hard}, o {}.
var trespass: Dictionary = {}
## Ha appena detto una bugia (in questa battuta): la reazione provata è l'allarme.
## Quante domande "Chiedi di…" ha già fatto in questa conversazione (AskAbout).
var asked: int = 0
## Le voci già chieste ("è vero che…?") in questa conversazione.
var checked: Array[String] = []
## I posti di cui si può chiedere in questo mondo (AskAbout.places(), presi all'apertura).
var askable_places: Array[StringName] = []
## Le righe già chieste in questa conversazione (DialogueOption.ask_key()): la finestra le mostra in grigio.
var _asked_keys: Dictionary = {}
## L'ultima situazione di frasario detta con say_or() (per i test e per F3).
var last_situation: StringName = &""
## Gli oggetti (uid) già mostrati in questa conversazione (ShowItem).
var shown: Array[int] = []
## I toni già usati in questa conversazione (ToneTalk).
var tones: Array[StringName] = []
## Quante volte l'abitante ha risposto in questa conversazione (TalkEnd).
var turns: int = 0
## In questa conversazione è successo qualcosa di storto (un fatto brutto, un tono che
## non è piaciuto, un tema che detesta): niente "due belle chiacchiere" (Warmth).
var soured := false
## È al banco della sua bottega: niente trattativa né chiacchiere, "Desidera altro?" (CounterTalk).
var at_counter := false
## Tiene bottega ma adesso non è al banco: non vende e non compra (CounterTalk.off_shift).
var off_shift := false
## Chi traduce in un Claim le risposte scritte a mano (di serie cerca parole chiave;
## un altro traduttore, anche un modello linguistico, si mette qui e nient'altro cambia).
var reader: PhraseReader = KeywordReader.new()
## Quello che il lettore sa del mondo: nomi, posti, l'ora, chi ascolta.
var lexicon := PhraseReader.Lexicon.new()
## Il luogo dove si sta parlando ("qui").
var here: StringName = &""
## L'ultima risposta scritta a mano, com'è stata capita (per la finestra e per F3).
var last_claim: Claim
## L'ultima frase scritta non aveva una riga dei menu né una regola: ha risposto il
## ripiego di FreeTalk (non capisce, chi?, dove?, non ora). La voce con Claude
## (LiveVoice) in quel caso risponde da sé.
var free_fallback := false
## Cosa ha già provato a parole in questa conversazione (PressTalk: calmare, accusare).
var pressed: Array[StringName] = []
## I patti sui segreti (WorldContext.secrets; uno vuoto nei test che non ne hanno) e il
## segreto scelto in "Quello che so…" (SecretTalk).
var secret_book := SecretBook.new()
var secret_pick: Secret
## L'offerta in sospeso di chi vuole comprarsi il silenzio (SecretTalk.opening).
var secret_offer: Secret
## Commercio (TradeTalk): la trattativa aperta e dove sta la cosa che vende, cosa si
## sta guardando (Deal.Side, -1 = niente), se si sceglie cosa dare in cambio, se ha
## lasciato perdere, e i suoi mobili qui (li mette la finestra del dialogo).
var deal: Deal
var deal_source: Inventory
var trade_view: int = -1
var bartering := false
var trade_closed := false
var stock: Array[Inventory] = []
## La domanda sul nome del giocatore che aspetta risposta (NameTalk.ASK o CLEAR), o &"".
var name_question: StringName = &""
## La domanda dell'abitante sulla vita del giocatore che aspetta risposta (CuriousTalk),
## e quante ne ha fatte in questa conversazione.
var curious: Dictionary = {}
## Le missioni (QuestTalk): il registro del giocatore e i modelli (id -> QuestDefinition),
## da WorldContext; null / vuoto nei test che non ne hanno bisogno. `quest_offer` è la
## missione appena proposta, in attesa del sì o del no.
var quests: QuestLog
var quest_defs: Dictionary = {}
var quest_offer: QuestDefinition
## Il mondo di quando si è aperto il dialogo, per le condizioni delle missioni (i finali
## leggono scene vissute e denunce: QuestFacts). Null nei test che non ne hanno bisogno.
var quest_ctx: WorldContext
var curious_count: int = 0
## Il giocatore (soldi e tasche), da ctx.player.
var player_agent: AgentState
## Aperture che prendono il posto del saluto invece di aggiungersi.
const COLD_OPENINGS: Array[StringName] = [&"intento_sfuriata", &"intento_sospetto"]
## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const FROM_YOU_LINE := "Me ne <<ha|hai>> già parlato <<lei|tu>>. Io ne so quanto prima."
const TO_ME_LINE := "A me? {persona}? Non mi risulta. Ma adesso ci sto attento."
const PRIVATE_LINE := "<<Abbia|Abbi>> pazienza: {sto}. Un momento e ci sono."
const REPEATED_LINE := "<<Gliel'ho|Te l'ho>> già detto, e più di una volta. Non ho altro da aggiungere."
var _just_lied := false
## Da questa onestà (Personality.morality) in su, a una domanda scomoda svia invece di mentire.
const HONEST_FROM := 50.0
var _ask_person: StringName = &""
var _used: Array[StringName] = []
var _told: Array[String] = []
var _followup: DialogueTopic
var _invent_person: StringName = &""


static func start(p_mind: NpcMind, ctx: WorldContext, p_books: Array[PhraseBook], p_menu: DialogueMenu, rng: RandomNumberGenerator, p_names: Dictionary = {}, p_topics: TopicBook = null, p_knowledge: PlayerKnowledge = null, p_threshold := false, p_trespass := {}) -> DialogueSession:
	var s := DialogueSession.new()
	s.mind = p_mind
	s.books = p_books
	s.menu = p_menu
	s.names = p_names
	s.topics = p_topics if p_topics != null else TopicBook.new()
	s.knowledge = p_knowledge if p_knowledge != null else PlayerKnowledge.new()
	s.ages = ctx.ages
	s.askable_places = AskAbout.places(ctx)
	s.here = ctx.player_place
	RoleRules.update(p_mind, ctx)  # dove è adesso: al lavoro, a casa, fuori (le battute ne tengono conto)
	s.at_counter = CounterTalk.at_counter(p_mind, ctx)
	s.off_shift = not s.at_counter and CounterTalk.keeps_shop(p_mind, ctx)
	s.lexicon.names = p_names
	s.lexicon.listener = p_mind.npc_id
	s.lexicon.hour = ctx.hour
	for place_id: StringName in ctx.places:
		s.lexicon.places.append(place_id)
	if ctx.player != null:
		s.player_inventory = ctx.player.inventory
		s.player_agent = ctx.player
	if ctx.secrets != null:
		s.secret_book = ctx.secrets
	s.quests = ctx.quests
	s.quest_defs = ctx.quest_defs
	s.quest_ctx = ctx
	# quello che sa per certo di un segreto lo può raccontare ("Ho sentito una cosa…")
	SecretTalk.make_tellable(s.knowledge, SecretRules.carried_ids(ctx.player), ctx.total_hours())
	var before := ReactionRules.snapshot(p_mind, AgentState.PLAYER_ID)
	# i nomi del giocatore sentiti in giro tornano? (PlayerNames)
	PlayerNames.notice(p_mind, ctx.total_hours())
	# un torto di cui chiedergli conto viene prima di tutto, saluto compreso (ExplainTalk)
	# dopo uno sparo, chi è venuto a vedere chiede conto a chi trova sul posto (AlarmTalk):
	# viene prima di tutto, e finché non risponde non si parla d'altro
	# l'appuntato che l'ha raggiunto gli contesta il fatto prima di tutto (LawTalk)
	var accuse := LawTalk.opening(s, ctx, rng)
	if accuse == "":
		accuse = AlarmTalk.opening(s, ctx, rng)
	if accuse == "":
		accuse = ExplainTalk.opening(s, ctx, rng)
	var opening: Array = [accuse, &"spiega"] if accuse != "" else PlayerTalk.open(p_mind, ctx, p_books, rng)
	# fermato sulle scale di casa sua: niente saluti, chiede dove va (ThresholdTalk)
	if p_threshold and accuse == "" and not PlayerTalk.UNAVAILABLE.has(opening[1]):
		opening = [ThresholdTalk.opening(s, ctx, rng), &"soglia"]
	# trovato in una stanza o nel cortile di casa sua: gli chiede conto (TrespassTalk)
	elif not p_trespass.is_empty() and accuse == "" and not PlayerTalk.UNAVAILABLE.has(opening[1]):
		opening = [TrespassTalk.opening(s, p_trespass, ctx, rng), &"fuoriposto"]
	s.npc_line = opening[0]
	s.busy = PlayerTalk.UNAVAILABLE.has(opening[1])
	# chi sa come si chiama il giocatore lo saluta per nome (NameTalk)
	if opening[1] == &"saluto":
		var by_name := NameTalk.greet(s, ctx, rng)
		if by_name != "":
			s.npc_line = by_name
	s.remember(&"talked_to", 0.0)
	if not s.busy and s.explain.is_empty() and s.alarm_ask.is_empty() and s.law_ask.is_empty() and s.threshold.is_empty() and s.trespass.is_empty():
		# un'arma addosso al giocatore viene prima del saluto, e può chiudere il discorso
		var high := ""
		var armed := WorldTalk.armed_opening(s, ctx, rng)
		if armed != "":
			s.npc_line = armed
		else:
			# ubriaco o fatto: lo si vede prima di tutto il resto (SubstanceSight, scheda 16)
			high = SubstanceSight.opening(s, ctx, rng)
			if high != "":
				# chi chiude il discorso per questo non fa prima il saluto di tutti i giorni
				if s.over:
					s.npc_line = high
				else:
					s.then(high)
		# poi una cosa d'altri che ha addosso: finché non risponde non si parla d'altro
		var asks := ChallengeTalk.opening(s, ctx, rng) if not s.over else ""
		if asks != "":
			s.npc_line = asks if armed == "" else armed
			if armed != "":
				s.then(asks)
		elif not s.over:
			# quello che aveva in mente per il giocatore lo dice subito, dopo il saluto;
			# se non aveva niente, commenta quello che sta succedendo (WorldTalk)
			# la prima volta si presenta (Acquaintance), prima di tutto il resto
			var intro := Acquaintance.introduce(s, ctx, rng) if armed == "" else ""
			if intro != "":
				s.then(intro)
				# si è presentato: adesso tocca al giocatore dire come si chiama (NameTalk)
				if s.knowledge.has_met(p_mind.npc_id):
					s.then(NameTalk.ask(s, ctx, rng))
			elif armed == "":
				# ha scoperto che in giro il giocatore usa un altro nome: prima di tutto, quello
				var doubt := NameTalk.opening(s, ctx, rng)
				if doubt != "":
					s.then(doubt)
			# ha appena commentato com'è conciato: per questa volta basta, niente inviti né meteo
			var free := s.name_question == &"" and high == ""
			var in_mind := IntentTalk.opening(s, ctx, rng) if free else ""
			if in_mind == "" and free:
				# sa che il giocatore sa: prova a comprarsi il silenzio (SecretTalk)
				in_mind = SecretTalk.opening(s, ctx, rng)
			if in_mind == "" and free:
				# una versione della sua vita che non torna: gliene chiede conto (CuriousTalk)
				in_mind = CuriousTalk.opening(s, ctx, rng)
			if in_mind == "" and free:
				in_mind = WorldTalk.opening(s, ctx, rng)
			if in_mind != "" and COLD_OPENINGS.has(s.last_situation):
				# una sfuriata non comincia con "Che bello vederti!": va dritto al punto
				s.npc_line = in_mind
			elif in_mind != "":
				s.then(in_mind)
	if not s.busy and s.explain.is_empty() and s.alarm_ask.is_empty() and s.law_ask.is_empty() and s.trespass.is_empty() and not s.over:
		# lo stai fermando di nuovo mentre ha fretta: te lo fa notare, o ti manda via (Hurry)
		var hurried := Hurry.opening(s, ctx, rng)
		if hurried != "":
			s.npc_line = hurried
	Acquaintance.listen(s, s.npc_line, ctx.total_hours())
	ReactionRules.after(p_mind, AgentState.PLAYER_ID, before, ctx.total_hours())
	if s.armed_stance >= 0:
		var afraid := s.armed_stance == ArmedRules.Stance.AFRAID
		ReactionRules.react(p_mind, Reaction.Kind.ALARM if afraid else Reaction.Kind.TRUST_DOWN, AgentState.PLAYER_ID, ctx.total_hours())
	return s


# --- Intesa -------------------------------------------------------------------

## Quanto l'NPC è disposto ad aprirsi col giocatore: fiducia + metà
## della stima (affetto più quello che ricorda di lui), meno metà del sospetto. Decide il livello delle risposte.
func rapport() -> float:
	return LineGrammar.rapport(mind)


func suspicion() -> float:
	var r: Relationship = mind.relationships.get(AgentState.PLAYER_ID)
	return r.suspicion if r != null else 0.0


# --- Opzioni -----------------------------------------------------------------

## Le righe che il giocatore può scegliere adesso (al massimo 9).
func options() -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if over:
		return out
	if busy:
		for c in available_choices():
			out.append(_choice_option(c))
		return out
	if not law_ask.is_empty():
		return LawTalk.options(self)
	if not alarm_ask.is_empty():
		return AlarmTalk.options(self)
	if not explain.is_empty():
		return ExplainTalk.options(self)
	if not threshold.is_empty():
		return ThresholdTalk.options(self)
	if not trespass.is_empty():
		return TrespassTalk.options(self)
	if not challenge.is_empty():
		return ChallengeTalk.options(self)
	if name_question != &"":
		return NameTalk.options(self)
	if not curious.is_empty():
		return CuriousTalk.options(self)
	if quest_offer != null:
		return QuestTalk.offer_options(self)
	if TradeTalk.active(self):
		return TradeTalk.options(self).slice(0, MAX_ROWS)
	match view:
		View.ROOT:
			if at_door and entry_answer < 0:
				out.append(DialogueOption.make(DialogueOption.Kind.ASK_ENTER, "Posso entrare?"))
			if scene_row != null:
				out.append(DialogueOption.make(DialogueOption.Kind.SCENE, scene_row.row))
			if at_counter:
				out.append_array(TradeTalk.root_options(self))  # al banco: comprare e vendere sempre in cima
			out.append_array(IntentTalk.root_options(self))
			out.append_array(SecretTalk.offer_options(self))
			out.append_array(QuestTalk.root_options(self, quest_ctx))
			out.append_array(GoalTalk.root_options(self))
			out.append_array(GrudgeTalk.root_options(self))
			# in alto, prima degli argomenti: al banco le righe sono tante e in fondo non ci starebbero
			out.append_array(RelapseTalk.root_options(self))
			out.append_array(PermitTalk.root_options(self))
			out.append_array(ActivityTalk.root_options(self))
			# prima le domande su quello che sta facendo, poi quelle mai fatte, poi le già fatte
			var listed := 0
			for t in _ordered(available_topics()):
				if listed >= MAX_TOPICS:
					break
				out.append(_topic_option(t))
				listed += 1
			out.append(CounterTalk.chat_row() if at_counter else DialogueOption.make(DialogueOption.Kind.OPEN_CHAT, "Due chiacchiere…"))
			if AskAbout.willing(self) and not AskAbout.kinds(self).is_empty():
				out.append(DialogueOption.make(DialogueOption.Kind.OPEN_ASK, "Chiedi di…"))
			if not ShowItem.showable(self).is_empty():
				out.append(DialogueOption.make(DialogueOption.Kind.OPEN_SHOW, "Mostra…"))
			out.append_array(SecretTalk.root_options(self))
			out.append_array(GiftTalk.root_options(self))
			# "Offri…" in basso, accanto al commercio: appena comprata una cosa non è
			# la prima che viene in mente di dargli indietro
			out.append_array(OfferTalk.root_options(self).filter(func(o: DialogueOption) -> bool: return not RelapseTalk.is_guarded(self, o)))
			if not at_counter:
				out.append_array(TradeTalk.root_options(self))
			if not _tellable().is_empty():
				out.append(DialogueOption.make(DialogueOption.Kind.OPEN_TELL, "Ho sentito una cosa…"))
			if menu != null and not menu.invented_rumors.is_empty() and not people().is_empty():
				out.append(DialogueOption.make(DialogueOption.Kind.OPEN_INVENT, "<<Sa|Sai>> cosa si dice in giro?…"))
			var closing: Array[DialogueOption] = []
			for c in available_choices():
				if c.ends_dialogue:
					closing.append(_choice_option(c))
			# le righe per andarsene non si tagliano mai: se l'elenco è lungo cede il mezzo
			out = out.slice(0, MAX_ROWS - closing.size())
			out.append_array(closing)
		View.CHAT:
			out.append_array(NameTalk.chat_options(self))
			out.append_array(GoalTalk.chat_options(self))
			out.append_array(InterestTalk.chat_options(self))
			for c in available_choices():
				if not c.ends_dialogue:
					out.append(_choice_option(c))
			out.append_array(ToneTalk.options(self))
			# l'ultima riga prima di "(Indietro)", che non si taglia mai
			out = out.slice(0, MAX_ROWS - 2)
			out.append(DialogueOption.make(DialogueOption.Kind.OPEN_PRESS, "Cambia registro…"))
			out.append(_back())
		View.PRESS:
			out.append_array(PressTalk.options(self))
			out.append(_back())
		View.SECRETS:
			out.append_array(SecretTalk.pick_options(self))
			out.append(_back())
		View.SECRET_LEVERS:
			out.append_array(SecretTalk.lever_options(self))
			out.append(_back())
		View.INTERESTS:
			out.append_array(InterestTalk.options(self))
			out.append(_back())
		View.GIFT:
			out.append_array(GiftTalk.options(self))
			out.append(_back())
		View.FOLLOWUP:
			for t in available_topics(_followup.id if _followup != null else &""):
				out.append(_topic_option(t))
			out.append(DialogueOption.make(DialogueOption.Kind.BACK, "Parliamo d'altro."))
		View.ASK:
			out.append_array(AskAbout.kinds(self))
			out.append(_back())
		View.PEOPLE:
			for id: StringName in people():
				var o := DialogueOption.make(DialogueOption.Kind.PICK_PERSON, "…%s" % MemoryText.name_of(id, names))
				o.person = id
				out.append(o)
			out.append(_back())
		View.PERSON_ASK:
			out.append_array(AskAbout.person_options(self, _ask_person))
			out.append(_back())
		View.PLACES:
			out.append_array(AskAbout.place_options(self))
			out.append(_back())
		View.SHOW:
			out.append_array(ShowItem.options(self))
			out.append(_back())
		View.VERIFY:
			out.append_array(AskAbout.verify_options(self))
			out.append(_back())
		View.TELL:
			for m in _tellable():
				var o := DialogueOption.make(DialogueOption.Kind.TELL, "«Ho sentito che %s.»" % MemoryText.describe(m, names))
				o.memory = m
				out.append(o)
			out.append(_back())
		View.INVENT_PEOPLE:
			for id: StringName in people():
				var o := DialogueOption.make(DialogueOption.Kind.INVENT_PERSON, "…su %s" % MemoryText.name_of(id, names))
				o.person = id
				out.append(o)
			out.append(_back())
		View.INVENT_WHAT:
			for tpl in menu.invented_rumors:
				if not tpl.fits(_invent_person, mind, ages):
					continue  # di un bambino non si dice che è pieno di debiti
				var o := DialogueOption.make(DialogueOption.Kind.INVENT, "«%s»" % tpl.text.format({"persona": MemoryText.name_of(_invent_person, names)}))
				o.person = _invent_person
				o.template = tpl
				out.append(o)
			out.append(_back())
	out = out.slice(0, MAX_ROWS)
	for o in out:
		o.asked = was_asked(o)
	return out


## Questa riga è già stata chiesta? Gli argomenti lo ricordano anche da una
## conversazione all'altra (mind.topic_progress), il resto solo in questa.
func was_asked(o: DialogueOption) -> bool:
	if o.kind == DialogueOption.Kind.TOPIC:
		return int((mind.topic_progress.get(o.topic.id, {}) as Dictionary).get("asks", 0)) > 0
	var key := o.ask_key()
	return key != "" and _asked_keys.has(key)


## C'è tra i suoi argomenti una domanda scritta apposta per l'azione `action_id`?
func has_topic_during(action_id: StringName) -> bool:
	for t in topics.topics:
		if t.during_actions.has(action_id) and _topic_visible(t):
			return true
	return false


func _ordered(list: Array[DialogueTopic]) -> Array[DialogueTopic]:
	var now: Array[DialogueTopic] = []
	var fresh: Array[DialogueTopic] = []
	var old: Array[DialogueTopic] = []
	for t in list:
		if not t.during_actions.is_empty() and _doing(t):
			now.append(t)
		elif int((mind.topic_progress.get(t.id, {}) as Dictionary).get("asks", 0)) == 0:
			fresh.append(t)
		else:
			old.append(t)
	return now + fresh + old


func _doing(t: DialogueTopic) -> bool:
	return mind.current != null and t.during_actions.has(mind.current.id) and ActionTalk.has_arrived(mind)


## Le risposte del menu (DialogueChoice) disponibili adesso, nell'ordine del menu.
func available_choices() -> Array[DialogueChoice]:
	var result: Array[DialogueChoice] = []
	if over or menu == null:
		return result
	for c in menu.choices:
		if c.once_per_conversation and _used.has(c.id):
			continue
		if c.is_available(mind, busy):
			result.append(c)
	return result


## Gli argomenti che il giocatore può tirare fuori. Con `parent` = &"" quelli
## dell'elenco principale (domande principali e seguiti già sbloccati),
## altrimenti solo i seguiti di quell'argomento.
func available_topics(parent: StringName = &"") -> Array[DialogueTopic]:
	var result: Array[DialogueTopic] = []
	for t in topics.topics:
		if not _topic_visible(t):
			continue
		if parent != &"" and t.parent_id != parent:
			continue
		result.append(t)
	return result


func _topic_visible(t: DialogueTopic) -> bool:
	if not knowledge.knows_all(t.requires_knowledge):
		return false
	if not t.hidden_by_knowledge.is_empty() and knowledge.knows_any(t.hidden_by_knowledge):
		return false
	if not t.requires_any_clue.is_empty() and not t.requires_any_clue.any(knowledge.has_clue):
		return false
	# una domanda che fa il nome di qualcuno che il giocatore non conosce non si può fare
	if Acquaintance.names_a_stranger(self, t.question):
		return false
	# una domanda su quello che fa: solo mentre lo fa, o se il giocatore ha visto la cosa
	if not t.during_actions.is_empty() and not _doing(t) and not knowledge.has_seen_any(t.seen_things):
		return false
	if t.parent_id != &"":
		var parent_state: Dictionary = mind.topic_progress.get(t.parent_id, {})
		if int(parent_state.get("level", 0)) < 1:
			return false
	# Sparisce quando l'NPC ha detto tutto quello che sa.
	var st: Dictionary = mind.topic_progress.get(t.id, {})
	return int(st.get("level", 0)) < _max_level(t)


func _max_level(t: DialogueTopic) -> int:
	if t.answer_truth != "" or t.lie != "":
		return 3
	if t.answer_half != "":
		return 2
	return 1


## Aggiunge una frase dopo quella che l'NPC sta già dicendo.
func then(more: String) -> void:
	var beats := npc_beats.duplicate()
	beats.append(more)
	npc_line = more if npc_line == "" else "%s %s" % [npc_line, more]
	npc_beats = beats if beats[0] != "" else PackedStringArray([more])


## Una frase di poche parole resta attaccata alla successiva.
const SHORT_BEAT_WORDS := 2

## Quando l'NPC dice più frasi di fila, una alla volta: Spazio o clic per la prossima,
## le risposte solo sull'ultima. Le frasi di una o due parole restano con la successiva.
static func beat_pages(beats: PackedStringArray, whole: String) -> PackedStringArray:
	if beats.size() < 2 or " ".join(beats) != whole:
		return PackedStringArray([whole])
	var pages: PackedStringArray = []
	var held := ""
	for b in beats:
		var text := b if held == "" else "%s %s" % [held, b]
		if b.split(" ", false).size() <= SHORT_BEAT_WORDS:
			held = text
		else:
			pages.append(text)
			held = ""
	if held != "":
		if pages.is_empty():
			pages.append(held)
		else:
			pages[pages.size() - 1] = "%s %s" % [pages[pages.size() - 1], held]
	return pages


# --- Scelte ------------------------------------------------------------------

## Il giocatore sceglie una riga. Se l'NPC risponde, npc_line cambia e la
## funzione restituisce true; se cambia solo l'elenco restituisce false.
func choose_option(o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> bool:
	var before := ReactionRules.snapshot(mind, AgentState.PLAYER_ID)
	_just_lied = false
	# nelle chiacchiere l'abitante ricambia con una domanda sua (CuriousTalk)
	# (non dopo un insulto: chi è appena stato offeso non si mette a fare domande)
	var friendly := o.kind != DialogueOption.Kind.CHOICE or o.choice.affection_delta >= 0.0
	var chatting := (view == View.CHAT and friendly and o.kind in [DialogueOption.Kind.CHOICE, DialogueOption.Kind.TONE]) or o.kind == DialogueOption.Kind.CURIOUS
	_choose(o, ctx, rng)
	var key := o.ask_key()
	if key != "":
		_asked_keys[key] = true
	if o.npc_answers():
		TalkEnd.after_turn(self, ctx, rng)
		if chatting:
			CuriousTalk.after_turn(self, ctx, rng)
		Acquaintance.listen(self, npc_line, ctx.total_hours())
		ReactionRules.after(mind, AgentState.PLAYER_ID, before, ctx.total_hours(), _just_lied)
	return o.npc_answers()


## L'abitante ha fatto al giocatore una domanda precisa e aspetta la risposta: gli
## chiede conto di una cosa d'altri (ChallengeTalk), lo ha invitato o gli ha chiesto
## una mano (IntentTalk), oppure gli ha appena fatto un prezzo ("per lei, 5 €") e si
## può rispondere con una cifra (TradeTalk).
func is_asked() -> bool:
	return not challenge.is_empty() or awaits_yes_or_no() or deal != null or name_question != &"" or not curious.is_empty()


## La domanda aperta vuole un sì o un no (invito, richiesta di una mano).
func awaits_yes_or_no() -> bool:
	return challenge.is_empty() and deal == null and name_question == &"" and curious.is_empty() and (pending_invite >= 0.0 or pending_ask != &"")


## Si può rispondere scrivendo? Solo quando l'abitante ha fatto una domanda precisa
## (is_asked): pochi momenti, in cui ogni risposta ha il suo seguito. La finestra
## mostra il campo solo allora.
func can_type() -> bool:
	return not over and not busy and is_asked()


## Il giocatore dice una cosa con parole sue. Il lettore la traduce in un Claim; se
## l'NPC sta chiedendo conto di una cosa d'altri la frase è la risposta (ChallengeTalk),
## altrimenti viene portata alla riga giusta dei menu o a PressTalk (FreeTalk). Da lì
## in poi vale tutto come per una riga scelta. Vero se l'NPC ha risposto.
func say_text(text: String, ctx: WorldContext, rng: RandomNumberGenerator) -> bool:
	if over or busy or text.strip_edges() == "":
		return false
	var before := ReactionRules.snapshot(mind, AgentState.PLAYER_ID)
	_just_lied = false
	free_fallback = false
	if not challenge.is_empty():
		npc_line = ChallengeTalk.answer_text(self, text, ctx, rng)
	elif name_question != &"" and NameTalk.is_answer(self, text):
		npc_line = NameTalk.answer_text(self, text, ctx, rng)
		CuriousTalk.after_turn(self, ctx, rng)
	elif not curious.is_empty() and CuriousTalk.is_answer(self, text):
		npc_line = CuriousTalk.answer_text(self, text, ctx, rng)
		CuriousTalk.after_turn(self, ctx, rng)
	else:
		# una domanda invece del nome: la domanda sul nome cade (si potrà dire dopo)
		name_question = &""
		curious = {}
		last_claim = ChallengeTalk.read(self, text)
		npc_line = FreeTalk.say(self, last_claim, ctx, rng)
		view = View.ROOT
		TalkEnd.after_turn(self, ctx, rng)
	Acquaintance.listen(self, npc_line, ctx.total_hours())
	ReactionRules.after(mind, AgentState.PLAYER_ID, before, ctx.total_hours(), _just_lied)
	return true


## Fa valere una riga come se il giocatore l'avesse scelta dall'elenco (per FreeTalk).
func run_option(o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> void:
	_choose(o, ctx, rng)


func option_for_choice(c: DialogueChoice) -> DialogueOption:
	return _choice_option(c)


## Le voci che il giocatore può raccontare adesso a questo NPC.
func tellable() -> Array[Memory]:
	return _tellable()


func _choose(o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> void:
	match o.kind:
		DialogueOption.Kind.CHOICE:
			choose(o.choice, ctx, rng)
		DialogueOption.Kind.TOPIC:
			ask_topic(o.topic, ctx, rng)
		DialogueOption.Kind.ACTIVITY:
			npc_line = ActivityTalk.ask(self, o, ctx, rng)
		DialogueOption.Kind.PERSON:
			npc_line = opinion_of(o.person, ctx, rng)
		DialogueOption.Kind.TELL:
			npc_line = hear_rumor(o.memory, ctx, rng)
		DialogueOption.Kind.INVENT:
			npc_line = hear_rumor(invent(o.person, o.template), ctx, rng)
			view = View.ROOT
		DialogueOption.Kind.OPEN_CHAT:
			view = View.CHAT
		DialogueOption.Kind.COUNTER_CHAT:
			npc_line = CounterTalk.busy_line(self, ctx, rng)
		DialogueOption.Kind.OPEN_ASK:
			view = View.ASK
		DialogueOption.Kind.OPEN_PEOPLE:
			view = View.PEOPLE
		DialogueOption.Kind.PICK_PERSON:
			_ask_person = o.person
			view = View.PERSON_ASK
		DialogueOption.Kind.OPEN_PLACES:
			view = View.PLACES
		DialogueOption.Kind.TONE:
			npc_line = ToneTalk.use(self, o.tone, ctx, rng)
		DialogueOption.Kind.OPEN_PRESS:
			view = View.PRESS
		DialogueOption.Kind.PRESS:
			npc_line = PressTalk.use(self, o.act, ctx, rng)
			view = View.ROOT
		DialogueOption.Kind.OPEN_SECRET:
			view = View.SECRETS
		DialogueOption.Kind.PICK_SECRET:
			secret_pick = o.secret
			view = View.SECRET_LEVERS
		DialogueOption.Kind.SECRET_LEVER:
			npc_line = SecretTalk.use(self, o, ctx, rng)
			view = View.ROOT
		DialogueOption.Kind.OPEN_SHOW:
			view = View.SHOW
		DialogueOption.Kind.SHOW:
			npc_line = ShowItem.react(self, o.item, ctx, rng)
			view = View.ROOT
		DialogueOption.Kind.OPEN_VERIFY:
			view = View.VERIFY
		DialogueOption.Kind.WHERE_IS:
			npc_line = AskAbout.where(self, o.person, ctx, rng)
		DialogueOption.Kind.BOND_WITH:
			npc_line = AskAbout.bond(self, o.person, ctx, rng)
		DialogueOption.Kind.PLACE:
			npc_line = AskAbout.place(self, o.place, ctx, rng)
		DialogueOption.Kind.VERIFY:
			npc_line = AskAbout.verify(self, o.memory, ctx, rng)
		DialogueOption.Kind.OPEN_TELL:
			view = View.TELL
		DialogueOption.Kind.OPEN_INVENT:
			view = View.INVENT_PEOPLE
		DialogueOption.Kind.INVENT_PERSON:
			_invent_person = o.person
			view = View.INVENT_WHAT
		DialogueOption.Kind.BACK:
			view = View.ROOT
		DialogueOption.Kind.ASK_ENTER:
			_ask_enter(ctx, rng)
		DialogueOption.Kind.GIVE_ITEM, DialogueOption.Kind.ASK_FAVOUR, DialogueOption.Kind.COLLECT_FAVOUR, DialogueOption.Kind.LIFE_GOAL:
			npc_line = GoalTalk.choose(self, o, ctx, rng)
		DialogueOption.Kind.WISH, DialogueOption.Kind.FEAR:
			npc_line = WishTalk.choose(self, o, ctx, rng)
		DialogueOption.Kind.APOLOGIZE:
			npc_line = GrudgeTalk.apologize(self, ctx, rng)
		DialogueOption.Kind.PROMISE_YES, DialogueOption.Kind.PROMISE_NO:
			npc_line = IntentTalk.answer(self, o.kind == DialogueOption.Kind.PROMISE_YES, ctx, rng)
		DialogueOption.Kind.INVITE_YES, DialogueOption.Kind.INVITE_NO:
			npc_line = IntentTalk.answer_invite(self, o.kind == DialogueOption.Kind.INVITE_YES, ctx, rng)
		DialogueOption.Kind.CHALLENGE:
			npc_line = ChallengeTalk.answer(self, o, ctx, rng)
		DialogueOption.Kind.TRADE:
			npc_line = TradeTalk.choose(self, o, ctx, rng)
		DialogueOption.Kind.NAME_SAY, DialogueOption.Kind.NAME_NICKNAME, DialogueOption.Kind.NAME_REFUSE, DialogueOption.Kind.NAME_OFFER:
			npc_line = NameTalk.choose(self, o, ctx, rng)
		DialogueOption.Kind.OFFER:
			npc_line = OfferTalk.choose(self, o, ctx, rng)
		DialogueOption.Kind.RELAPSE:
			npc_line = RelapseTalk.choose(self, o, ctx, rng)
		DialogueOption.Kind.PERMIT:
			npc_line = PermitTalk.choose(self, ctx, rng)
		DialogueOption.Kind.QUEST_ASK, DialogueOption.Kind.QUEST_YES, DialogueOption.Kind.QUEST_NO, DialogueOption.Kind.QUEST_TURN_IN, DialogueOption.Kind.QUEST_END:
			npc_line = QuestTalk.choose(self, o, ctx, rng)
		DialogueOption.Kind.ALARM:
			npc_line = AlarmTalk.answer(self, o, ctx, rng)
			view = View.ROOT
		DialogueOption.Kind.LAW:
			npc_line = LawTalk.answer(self, o, ctx, rng)
			view = View.ROOT
		DialogueOption.Kind.EXPLAIN:
			npc_line = ExplainTalk.answer(self, o, ctx, rng)
			view = View.ROOT
		DialogueOption.Kind.OPEN_INTERESTS:
			view = View.INTERESTS
		DialogueOption.Kind.INTEREST:
			npc_line = InterestTalk.talk(self, o.act, ctx, rng)
		DialogueOption.Kind.OPEN_GIFT:
			view = View.GIFT
		DialogueOption.Kind.GIFT:
			npc_line = GiftTalk.give(self, o.item, ctx, rng)
			view = View.ROOT
		DialogueOption.Kind.CURIOUS:
			npc_line = CuriousTalk.answer(self, o, ctx, rng)
		DialogueOption.Kind.THRESHOLD:
			npc_line = ThresholdTalk.answer(self, o, ctx, rng)
			view = View.ROOT
		DialogueOption.Kind.TRESPASS:
			npc_line = TrespassTalk.answer(self, o, ctx, rng)
			view = View.ROOT
	if o.npc_answers():
		mind.last_player_talk = ctx.total_hours()
		# Un elenco vuoto (tutto chiesto) riporta all'elenco principale.
		if not over and view != View.ROOT and (options().size() <= 1 or (view >= View.ASK and view < View.INTERESTS and not AskAbout.willing(self))):
			view = View.ROOT


## Alla porta: decide se far entrare il giocatore (VisitRules). Se dice di no, chiude.
func _ask_enter(ctx: WorldContext, rng: RandomNumberGenerator) -> void:
	# la riga mostra la percentuale: l'esito è quello (Persuasion), non un'altra regola
	var answer := VisitRules.Answer.LET_IN if Persuasion.grants(Persuasion.enter_chance(mind, ctx.hour), mind.npc_id, ctx) else VisitRules.Answer.REFUSE
	entry_answer = answer
	if answer == VisitRules.Answer.LET_IN:
		VisitRules.invite(mind, AgentState.PLAYER_ID, ctx.total_hours())
	else:
		VisitRules.refuse(mind, AgentState.PLAYER_ID)
	# in ogni caso sulla soglia il discorso finisce qui: con un sì la finestra si
	# chiude e il giocatore entra davvero; dentro può riattaccare discorso
	over = true
	var situation := VisitRules.answer_situation(mind, AgentState.PLAYER_ID, answer)
	npc_line = say_or(situation, ctx, rng, VisitRules.LINES[situation])
	if answer == VisitRules.Answer.REFUSE:
		var why := GrudgeTalk.refusal(self, &"porta_rancore", ctx, rng)
		if why != "":
			npc_line = why


## Il giocatore sceglie una risposta del menu: l'NPC risponde (npc_line) e la relazione cambia.
func choose(choice: DialogueChoice, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	_used.append(choice.id)
	var now := ctx.total_hours()
	if choice.affection_delta > 0.0:
		PlayerTalk.gain_affection(mind, choice.affection_delta, now, StringName("scelta_" + String(choice.id)))
	elif choice.affection_delta < 0.0 or choice.trust_delta != 0.0:
		mind.relationship_with(AgentState.PLAYER_ID).adjust_lasting(minf(choice.affection_delta, 0.0), choice.trust_delta)
	if choice.fact_verb != &"":
		remember(choice.fact_verb, choice.fact_weight)

	var text := ""
	match choice.reply:
		DialogueChoice.Reply.STATO:
			var low := mind.lowest_need()
			if low != null and low.value < PlayerTalk.COMPLAINT_THRESHOLD:
				text = PlayerTalk.say(books, &"lamentela", mind, ctx, rng, low.id)
		DialogueChoice.Reply.VOCE:
			text = _tell_rumor(ctx, rng)
	if text == "" and choice.reply_situation == &"cosa_fai":
		if ActionTalk.covering(mind) != null:
			lied()  # dice la copertura: è una bugia, e in faccia per un attimo si vede
		if ActionTalk.is_private(mind) and ActionTalk.has_arrived(mind):
			# al bagno o a lavarsi non si fanno battute sul lavoro: lo dice con riguardo
			text = say_or(&"cosa_fai_privato", ctx, rng, PRIVATE_LINE)
		else:
			text = GoalTalk.what_doing(self, ctx, rng)
	if text == "":
		text = PlayerTalk.say(books, choice.reply_situation, mind, ctx, rng)
	if text == "":
		text = "..."
	mind.last_player_talk = now
	npc_line = text
	if choice.ends_dialogue:
		over = true
	return text


## Il giocatore chiede di un argomento. L'NPC risponde al livello che
## l'intesa gli concede, ripete quello che ha già detto, rifiuta, cambia
## discorso, mente o si spazientisce. Restituisce la risposta.
func ask_topic(t: DialogueTopic, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var st := mind.topic_state(t.id)
	st["asks"] = int(st["asks"]) + 1
	var rel := mind.relationship_with(AgentState.PLAYER_ID)
	if t.sensitivity > 0.0:
		rel.add_suspicion(t.sensitivity)
	if t.about != &"":
		# fa domande su un segreto suo: non gli piace (su quello di un altro, no)
		remember(&"asked_about", -5.0 if mind.secret(t.secret_id) != null else 0.0, t.about)
	var known_level := int(st["level"])
	var level := t.level_for(rapport())
	var text := ""
	view = View.ROOT

	# la domanda è su una bestia che lui sa morta ("E il cane?"): non risponde al presente
	if PhraseBook._mourned(t.answer(maxi(level, 1)), mind) or PhraseBook._mourned(t.question, mind):
		text = say_or(&"bestia_morta", ctx, rng, AnimalHarm.LINES[&"bestia_morta"])
	elif t.style == DialogueTopic.Style.OLD and level > known_level and level >= 2 and t.secret_id != &"" and t.answer_surface != "" and rng.randf() < deflect_chance(t):
		# Troppo vicino al segreto: la prima volta dice solo il minimo,
		# poi cambia discorso.
		if known_level == 0:
			level = 1
		else:
			level = known_level
			text = say_or(&"cambia_discorso", ctx, rng, "Parliamo d'altro, che è meglio.")
			st["stuck"] = int(st.get("stuck", 0)) + 1
	if text != "":
		pass
	elif level > known_level:
		st["stuck"] = 0
		if _lies_now(t, level, rng):
			text = LineGrammar.render(t.lie, mind, rng, LineGrammar.PLAYER, true)
			st["lied"] = true
			_just_lied = true
			learn(t.lie_teaches, ctx)
		else:
			st["lied"] = false
			var said_now := t.answer(level)
			# scomoda, onesto, senza una frase per sviare: cambia discorso con le parole sue
			text = LineGrammar.render(said_now, mind, rng, LineGrammar.PLAYER, true) if said_now != "" else say_or(&"cambia_discorso", ctx, rng, "Parliamo d'altro, che è meglio.")
			for l in range(known_level + 1, level + 1):
				learn(t.teaches(l), ctx)
			_expose(t, level, ctx.total_hours())
		st["level"] = level
		rel.adjust_lasting(minf(t.affection_delta, 0.0), t.trust_delta + OPEN_UP_TRUST)
		if t.affection_delta > 0.0:
			PlayerTalk.gain_affection(mind, t.affection_delta, ctx.total_hours(), &"domanda")
		_followup = t
		view = View.FOLLOWUP
	else:
		st["stuck"] = int(st.get("stuck", 0)) + 1
		var stuck := int(st["stuck"])
		if stuck >= PATIENCE_END:
			text = say_or(&"basta", ctx, rng, "Basta. Ho detto basta.")
			soured = true
			rel.adjust_lasting(INSIST_AFFECTION, -2.0)
			over = true
		elif stuck >= PATIENCE and known_level > 0:
			# ha già risposto: non può dire "ho detto di no", dice che l'ha già detto
			text = say_or(&"ripetuto", ctx, rng, REPEATED_LINE)
			# ripetere una domanda già risposta è una svista, non un torto: dà fastidio sul momento
			soured = true
			rel.adjust(REPEAT_AFFECTION, 0.0)
		elif stuck >= PATIENCE:
			text = say_or(&"insistenza", ctx, rng, "Ancora? <<Gliel'ho|Te l'ho>> detto: non <<insista|insistere>>.")
			soured = true
			rel.adjust(INSIST_AFFECTION, 0.0)
		elif known_level == 0:
			text = LineGrammar.render(t.refusal, mind, rng, LineGrammar.PLAYER, true) if t.refusal != "" else say_or(&"rifiuto", ctx, rng, "Non sono cose che <<la|ti>> riguardano.")
		else:
			var said: String = t.answer_again(known_level, bool(st["lied"]))
			text = "%s %s" % [say_or(&"gia_detto", ctx, rng, "<<Gliel'ho|Te l'ho>> già detto."), LineGrammar.register(said, LineGrammar.uses_tu(mind))]
	npc_line = PlayerTalk.fill(text, mind, ctx.hour)
	return npc_line


## Probabilità (0..1) che, avvicinandosi al segreto, l'NPC cambi discorso.
func deflect_chance(_topic: DialogueTopic) -> float:
	var closed := 1.0 - mind.personality.sociability / 100.0
	return clampf(0.15 + closed * 0.35 + suspicion() / 200.0 - rapport() / 200.0, 0.0, 0.8)


## Dice la bugia invece della risposta di questo gradino?
##   OLD: al posto della verità, con probabilità lie_chance();
##   AWKWARD (scomoda): al primo gradino, sempre, se è disonesto (gli onesti sviano con answer_surface);
##   PLAIN (non scomoda): mai, salvo chi è caotico (CharacterTraits.CHAOTIC), per gioco, a ogni gradino.
func _lies_now(t: DialogueTopic, level: int, rng: RandomNumberGenerator) -> bool:
	if t.lie == "":
		return false
	match t.style:
		DialogueTopic.Style.AWKWARD:
			if level == 1 and not is_honest():
				return true
		DialogueTopic.Style.PLAIN:
			pass
		_:
			return level == 3 and rng.randf() < lie_chance(t)
	# per gioco: solo chi è caotico, anche su una risposta sincera
	return is_chaotic() and rng.randf() < clampf(t.lie_base / 100.0, 0.0, 0.9)


## Onesto: davanti a una domanda scomoda svia invece di mentire.
func is_honest() -> bool:
	return mind.personality.morality >= HONEST_FROM


## Caotico: mente per divertirsi, anche quando non ha niente da nascondere.
func is_chaotic() -> bool:
	return mind.personality.has_trait(CharacterTraits.CHAOTIC)


## Probabilità (0..1) che al posto della verità dica la bugia.
func lie_chance(t: DialogueTopic) -> float:
	return clampf(t.lie_base / 100.0 + suspicion() / 100.0 + (50.0 - mind.personality.morality) / 100.0, 0.0, 0.9)


## Cosa pensa l'NPC di `person`: dipende da affetto e fiducia veri tra i due.
func opinion_of(person: StringName, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var name := MemoryText.name_of(person, names)
	remember(&"asked_about", 0.0, person)
	if person == mind.npc_id:
		return say_or(&"opinione_se_stesso", ctx, rng, "Di me? Che <<vuole|vuoi>> che pensi.")
	if rapport() < -20.0:
		return say_or(&"opinione_rifiuto", ctx, rng, "Non parlo degli altri con <<lei|te>>.", {"persona": name})
	var text := PlayerTalk.say(books, &"opinione", mind, ctx, rng, &"", {"persona": name}, person)
	if text == "":
		text = "%s? Mah." % name
	knowledge.learn(StringName("opinione_%s_%s" % [mind.npc_id, person]), mind.npc_id, ctx.total_hours())
	return text


## Una voce inventata dal giocatore su `person` (falsa, a meno che per caso sia vera).
func invent(person: StringName, tpl: RumorTemplate) -> Memory:
	var m := Memory.new()
	m.subject = person
	m.verb = tpl.verb
	m.object = mind.npc_id if tpl.object == RumorTemplate.LISTENER else tpl.object
	m.emotional_weight = tpl.emotional_weight
	m.is_true = tpl.true_for.has(person)
	m.source = Memory.Source.HEARD
	m.origin = AgentState.PLAYER_ID
	m.heard_from = AgentState.PLAYER_ID
	m.reliability = 0.6
	return m


## Il giocatore racconta una voce (sentita o inventata). L'NPC la confronta
## con quello che sa, decide se crederci e reagisce. Restituisce la risposta.
func hear_rumor(m: Memory, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	_told.append(m.key())
	# aveva promesso di tacere? (SecretTalk: i patti rotti)
	SecretTalk.told_around(secret_book, knowledge.secrets_catalog(), m, ctx.total_hours())
	var name := MemoryText.name_of(m.subject, names)
	var rel := mind.relationship_with(AgentState.PLAYER_ID)
	var heard := m.retold(AgentState.PLAYER_ID, 0.0, rng)
	heard.reliability = m.reliability * remap(mind.trust_for(AgentState.PLAYER_ID), -100.0, 100.0, 0.4, 1.0)
	view = View.ROOT
	if m.subject == mind.npc_id:
		if m.is_true:
			# Una verità su di lui: si chiede come fa il giocatore a saperla.
			rel.add_suspicion(25.0)
			return say_or(&"voce_vera_su_di_me", ctx, rng, "Chi... chi <<gliel'ha|te l'ha>> detto?")
		RumorExchange.react_to_rumor_about_self(mind, heard)
		rel.adjust_lasting(-5.0, -5.0)
		return say_or(&"voce_falsa_su_di_me", ctx, rng, "Questa è una bugia, e <<lei lo sa|tu lo sai>>.")
	var own := mind.memory.find_by_key(m.key())
	if own != null and own.source == Memory.Source.HEARD and own.heard_from == AgentState.PLAYER_ID:
		# gliel'ha già detto (o chiesto) lui: non "lo sapevo già, me l'ha detto la mamma"
		return say_or(&"voce_da_te", ctx, rng, FROM_YOU_LINE, {"persona": name})
	if mind.memory.knows(m.key()):
		return say_or(&"voce_gia_nota", ctx, rng, "Lo so, lo so. Lo sanno tutti.", {"persona": name})
	var kind := Persuasion.Kind.DECEIVE if m.origin == AgentState.PLAYER_ID and not m.is_true else Persuasion.Kind.CONVINCE
	if not Persuasion.passes(rumor_belief(), mind.npc_id, kind, ctx):
		rel.adjust(0.0, -1.0)
		return say_or(&"non_ci_credo", ctx, rng, "Mah. Non ci credo.", {"persona": name})
	mind.memory.add(heard)
	rel.adjust_lasting(0.0, 1.0)
	if heard.object == mind.npc_id and heard.verb != Bonds.VERB_FANCIES:
		# una cosa che avrebbero fatto a lui e di cui non sa niente: ci crede a metà
		heard.reliability *= 0.5
		return say_or(&"voce_a_me", ctx, rng, TO_ME_LINE, {"persona": name})
	if heard.verb == Bonds.VERB_FANCIES and heard.object == mind.npc_id:
		# gli dicono che piace a qualcuno: se ci crede, qualcosa può accendersi (Bonds)
		Bonds.on_heard(mind, heard, ctx.ages, rng)
		return say_or(&"voce_piaccio", ctx, rng, "A me? Ma cosa dice... {persona}?", {"persona": name})
	return say_or(&"voce_nuova", ctx, rng, "Davvero? Questa non la sapevo.", {"persona": name})


## Quanto è disposto a credere a una voce raccontata dal giocatore (0..1): la fiducia
## in lui e il carattere. È il numero a destra della riga (Persuasion).
func rumor_belief() -> float:
	return clampf(0.3 + mind.trust_for(AgentState.PLAYER_ID) / 100.0 + mind.personality.trust / 200.0 + mind.personality.curiosity / 400.0 - CharacterTraits.doubt(mind.personality), 0.1, 0.95)


## Restituisce e svuota i fatti da mandare a RumorBus.report().
func take_facts() -> Array[Memory]:
	var facts := pending_facts.duplicate()
	pending_facts.clear()
	return facts


## Quanto l'NPC ha voglia di raccontare quello che sa al giocatore (0..1):
## dipende da quanto lo stima e dall'umore.
func willingness_to_tell() -> float:
	var affection := mind.regard_for(AgentState.PLAYER_ID)
	return clampf(0.35 + affection / 100.0 + (mind.satisfaction - 50.0) / 200.0, 0.05, 0.95)


# --- Interni ----------------------------------------------------------------

func _tell_rumor(ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	if rng.randf() > willingness_to_tell():
		return ""
	for m in mind.memory.most_interesting(RUMOR_CANDIDATES):
		# Non racconta al giocatore le cose che il giocatore stesso ha fatto,
		# né due volte la stessa cosa nella stessa conversazione.
		if m.subject == AgentState.PLAYER_ID or _told.has(m.key()) or SecretRules.keeps(mind, m):
			continue  # i segreti non escono come una voce qualunque (SecretSlip, le leve)
		_told.append(m.key())
		knowledge.hear(m.retold(mind.npc_id, 0.0, rng), ctx.total_hours())
		return PlayerTalk.say(books, &"voce", mind, ctx, rng, &"", {"voce": MemoryText.describe(m, names)})
	return ""


## Voci che il giocatore conosce e non ha ancora raccontato a questo NPC qui.
func _tellable() -> Array[Memory]:
	var out: Array[Memory] = []
	for m in knowledge.rumors.most_interesting(MAX_TELL + 3):
		if _told.has(m.key()) or m.heard_from == mind.npc_id:
			continue
		out.append(m)
		if out.size() >= MAX_TELL:
			break
	return out


## Gli altri abitanti di cui si può chiedere: quelli che il giocatore conosce o ha
## sentito nominare (Acquaintance), e lui stesso non serve chiederlo.
func people() -> Array[StringName]:
	var out: Array[StringName] = []
	for id: StringName in names:
		if id != mind.npc_id and knowledge.knows_person(id):
			out.append(id)
		if out.size() >= 8:
			break
	return out


func learn(ids: Array[StringName], ctx: WorldContext) -> void:
	for id in ids:
		if knowledge.learn(id, mind.npc_id, ctx.total_hours()):
			learned.append(id)


func _expose(t: DialogueTopic, level: int, hour: float) -> void:
	if t.secret_id == &"":
		return
	var s := mind.secret(t.secret_id)
	if s != null:
		# quello che ha detto è un indizio in più per il giocatore (SecretRules.level)
		SecretRules.told(knowledge, s, t.id, level, hour)
		return
	# il segreto di un altro, che lui conosce o ha intravisto: è la sua testimonianza
	var other := knowledge.secrets_catalog().find(t.secret_id)
	if other != null and level >= 2:
		ClueBook.testimony(knowledge, other, mind.npc_id, hour)


func say_or(situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator, fallback: String, extra: Dictionary = {}, topic: StringName = &"") -> String:
	last_situation = situation
	# ogni battuta al giocatore può chiamarlo per nome: {tuo_nome} (NameTalk, PlayerNames)
	if not extra.has("tuo_nome"):
		extra = extra.merged({"tuo_nome": mind.player_alias.name if mind.player_alias.name != "" else "forestiero"})
	var text := PlayerTalk.say(books, situation, mind, ctx, rng, topic, extra)
	if text != "":
		return text
	var listener: StringName = StringName(extra.get("ascolta", LineGrammar.PLAYER))
	return LineGrammar.finish(LineGrammar.render(fallback, mind, rng, listener, true), LineGrammar.registered(extra, mind, listener))


## Quello che ha appena detto è una bugia: la faccia lo tradisce per un attimo (ReactionRules).
func lied() -> void:
	_just_lied = true


func _choice_option(c: DialogueChoice) -> DialogueOption:
	var o := DialogueOption.make(DialogueOption.Kind.CHOICE, c.text)
	o.choice = c
	return o


func _topic_option(t: DialogueTopic) -> DialogueOption:
	var text := t.question
	if RepeatTalk.answered(mind, t):
		text = RepeatTalk.question(t, int((mind.topic_progress[t.id] as Dictionary).get("asks", 0)))
	var o := DialogueOption.make(DialogueOption.Kind.TOPIC, text)
	o.topic = t
	return o


func _back() -> DialogueOption:
	return DialogueOption.make(DialogueOption.Kind.BACK, "(Indietro)")


func remember(verb: StringName, weight: float, object: StringName = &"") -> void:
	if weight < 0.0:
		soured = true
	var m := Memory.new()
	m.subject = AgentState.PLAYER_ID
	m.verb = verb
	m.object = object if object != &"" else mind.npc_id
	m.emotional_weight = weight
	m.origin = mind.npc_id
	pending_facts.append(m)

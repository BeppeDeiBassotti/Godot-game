class_name NpcMind
extends RefCounted
## Il cervello di un NPC: bisogni + soddisfazione + memoria + relazioni + decisione (Utility AI).
## Non conosce nodi né scene: si testa da solo (vedi tests/unit/).
## Il corpo (actors/npc/npc.gd) legge `current` e `current_target` e li esegue.

signal action_changed(action: NpcAction)
## Emesso da TalkAction: RumorBus lo usa per far passare le voci.
@warning_ignore("unused_signal")
signal talked_with(other_id: StringName)
## Un impegno dell'agenda si è chiuso: `entry` è la voce (vedi Agenda), con l'esito.
## Lo emette MindPlanning, come il prossimo.
@warning_ignore("unused_signal")
signal commitment_resolved(entry: Dictionary)
## Un obiettivo a medio termine è avanzato, riuscito, fallito o si è fermato (GoalBook.Event).
@warning_ignore("unused_signal")
signal goal_changed(event: GoalBook.Event, goal: Goal)
## Ha lasciato il compagno `other_id` (Bonds.daily): chi ha in mano le due menti chiude
## la storia anche per l'altro e fa girare la voce.
@warning_ignore("unused_signal")
signal broke_up(other_id: StringName)

## Ore di gioco per cui un NPC non riprova una porta che ha trovato chiusa.
const SHUT_OUT_HOURS := 3.0
## Ore di gioco per cui non riprova un luogo che non è riuscito a raggiungere (strada bloccata).
const BLOCKED_PATH_HOURS := 1.0
## Ore di gioco oltre la durata dopo cui un'azione viene abbandonata (es. NPC bloccato).
const GIVE_UP_EXTRA_HOURS := 3.0
## Stesse soglie dell'AgentState, tenute qui per chi le leggeva dalla mente.
const SATISFACTION_RATE := AgentState.SATISFACTION_RATE
const CRITICAL_NEED := AgentState.CRITICAL_NEED
## Sotto questa soglia un bisogno può interrompere un'azione lunga che non lo soddisfa.
const URGENT_NEED := 15.0
## Ogni quanto riprova a mollare tutto per un bisogno urgente, se l'ultima volta non c'era
## niente di meglio da fare (6 minuti di gioco, circa 15 secondi veri).
const URGENT_RETRY_HOURS := 0.1
## Lo stesso per un impegno arrivato mentre fa altro (3 minuti di gioco, 7 secondi veri).
const COMMIT_RETRY_HOURS := 0.05
## Nella scelta pesata entrano solo le azioni con almeno questa frazione del punteggio migliore.
const PICK_WITHIN := 0.5
## Mentre dorme i bisogni calano più piano (di notte non si ha fame né sete come di giorno).
const SLEEP_DECAY := 0.4
## Con un bisogno urgente, l'azione che lo soddisfa vale questo tanto in più
## dell'impegno che chiama: prima si beve, poi si torna all'impegno.
const URGENT_OVER_COMMITMENT := 2.5
## Sotto questa soglia un bisogno è trascurato: passa davanti agli impegni da poco.
const NEGLECTED_NEED := 40.0
const MIN_RELIEF := 10.0
## Sopra questa energia non si mette a letto solo perché è l'ora.
const RESTED_ENERGY := 85.0
## Ore di sonno dopo cui un impegno lo sveglia (prima no: dormire non si interrompe).
const MIN_SLEEP_HOURS := 5.0

var npc_id: StringName
var display_name: String
## Il nome con cui lo chiamano (da NpcDefinition.short_name); vuoto = vedi first_name().
var short_name: String = ""
var age: int = 0
## La famiglia (da NpcDefinition.family): altro_id -> ruolo che l'altro ha per lui.
var family: Dictionary = {}
## L'ultimo giorno in cui ha fatto i conti con i suoi legami (Bonds.daily).
var bonds_day: int = 0
var home_place: StringName
## I suoi posti di lavoro: place_id -> mestiere ("osteria" -> "ostessa"). Da NpcDefinition.
var workplaces: Dictionary = {}
## Il ruolo che ha adesso (RoleRules: &"lavoro", &"casa", &"ospite", &"fuori") e il posto
## da cui viene. Si rifà a ogni tick dal posto in cui è: non si salva.
var role: StringName = RoleRules.OUT
var role_place: StringName = &""
var personality: Personality
## La lenta deriva del carattere: da dove è partito e perché è cambiato (CharacterDrift).
var drift := CharacterDrift.new()
## L'ultima reazione (cosa ha provato e cosa ha mostrato), per nuvoletta e faccia.
var reaction: Reaction
## Quello che ReactionRules.watch() ha visto al tick prima (ostilità, sospetto).
var reaction_watch: Dictionary = {}
## La parte comune col giocatore: id, inventario, bisogni e soddisfazione
## (vedi AgentState). Una mente creata a mano nei test ne ha una vuota.
var agent: AgentState = AgentState.create(&"")
## Bisogni e soddisfazione stanno nell'AgentState (R2): qui restano due
## scorciatoie, così `mind.needs` e `mind.satisfaction` continuano a funzionare.
var needs: Dictionary:           # StringName -> Need
	get:
		return agent.needs
	set(value):
		agent.needs = value
var satisfaction: float:
	get:
		return agent.satisfaction
	set(value):
		agent.satisfaction = value
var memory := MemoryStore.new()
## Conti di MindMemory già fatti per questa versione dei ricordi (id -> giudizio fresco).
var fresh_cache: Dictionary = {}
var fresh_cache_version := -1
## La paura dei luoghi (MindMemory.place_fear), rifatta in un giro solo quando i ricordi cambiano.
var place_fear_cache: Dictionary = {}
var place_fear_cache_version := -1
var relationships: Dictionary = {}   # StringName -> Relationship
var actions: Array[NpcAction] = []
## I segreti in cui è dentro, da padrone o da complice: modelli del catalogo, condivisi
## (SecretCatalog). E quelli d'altri che sa dall'inizio e si tiene. Non si salvano.
var secrets: Array[Secret] = []
var confided: Array[Secret] = []
## Le attività nascoste andate a vuoto (CovertRules): id del segreto -> {"scares": quante
## volte l'hanno fatto rinunciare, "wary_until": fino a che giorno salta le notti}.
var covert: Dictionary = {}
var phrase_book: PhraseBook
## La sua casa (dispensa, luci, porta). WorldState la registra in `households`.
var household: Household
## Chiavi sparite di cui si è già accorto (uid -> true): vedi LockRules.newly_noticed().
var noticed_missing_keys: Dictionary = {}
## Di chi si è accorto e quanto (id -> Awareness): vedi sim/perception/.
var awareness: Dictionary = {}
## Furti di cui non si è ancora accorto: uid -> {hour, item, suspect} (TheftRules).
var stolen_items: Dictionary = {}
## Chi ha bussato alla sua porta: id -> ora di gioco (VisitRules).
var knocks: Dictionary = {}
## Chi ha fatto entrare in casa: id -> fino a che ora di gioco è suo ospite.
var guests: Dictionary = {}

## Impegni fissi (modelli condivisi, non si modificano) e agenda viva di questi giorni.
var schedule: Array[Commitment] = []
var agenda := Agenda.new()
## Il tipo di giornata di oggi (DayFlavor): {"day", "kind", "skipped"}. Da salvare.
var day_plan: Dictionary = {}
var _now := 0.0                      # ore di gioco totali all'ultimo tick
## Obiettivi a medio termine (giorni o settimane): i loro passi entrano in agenda.
var goals := GoalBook.new()
## Cosa vuole da chi (intenzioni sociali: le regole sono in SocialIntentions).
var intentions := IntentionBook.new()
## Chi sta andando a soccorrere (moribondo a terra; Mortality.rescuer_for), o &"".
var rescuing: StringName = &""
## I passatempi che si è scelto secondo il carattere (id del catalogo, vedi HobbyChooser).
var hobbies: Array[StringName] = []
## Lo scopo di vita, a parole (lungo termine: per ora solo raccontato).
var life_goal := ""
## Obiettivi da cominciare al primo tick (quelli con starts_active).
var first_goals: Array[StringName] = []
## I favori che il giocatore gli può chiedere (modelli condivisi, vedi GoalTalk).
var favours: Array[GoalDefinition] = []

## Se non è null, le scelte di questo abitante le fa un modello da fuori (MindPilot:
## esperimento con Bill e Claude Haiku). Non si salva.
var pilot: MindPilot
var current: NpcAction
var current_target: StringName = &""  # luogo scelto per l'azione corrente
var current_elapsed: float = 0.0     # ore passate sul posto
var current_total: float = 0.0       # ore dall'inizio, viaggio compreso
## other_id -> ora di gioco (totale) dell'ultima chiacchierata (vedi TalkAction).
var last_talk_with: Dictionary = {}
## Altro abitante -> ore totali dell'ultima volta che si sono detti qualcosa ad alta voce
## (Chatter): ci si saluta una volta al giorno, non a ogni incontro.
var spoke_with: Dictionary = {}
## place_id -> ora di gioco (totale) in cui ha trovato la porta chiusa (vedi door_blocked()).
var shut_out_at: Dictionary = {}
## Quante volte ha dovuto rinunciare a una meta perché la strada era bloccata (debug e test).
var blocked_paths := 0
## place_id -> ore di gioco fino a cui non riprova ad andarci (strada bloccata).
var blocked_until: Dictionary = {}
## Le azioni finite da poco: chiave (RepeatRules.key_of) -> ora di gioco totale. Una cosa
## appena fatta non si rifà subito (RepeatRules).
var done_at: Dictionary = {}
var _was_terrified := false          # al tick prima era terrorizzato (non salvato: al caricamento ci ripensa)
var _shelter := &""                   # dove si rifugiava al tick prima (Panic.refuge)
var _hide: NpcAction                  # "Stare chiuso in casa" (MoodRules.hide_action), fatta al primo bisogno
## Fino a quest'ora di gioco non si rimette a dormire (wake()).
var awake_until: float = -1.0
var _started := false                # NpcAction.start() già chiamata per l'azione corrente
## L'ultimo bisogno urgente per cui ha cercato un'alternativa senza trovarla, e quando:
## non ci ripensa a ogni tick (era metà del costo del pensiero), ma ogni URGENT_RETRY_HOURS.
var _urgent_tried := &""
var _urgent_tried_at := -INF
## Lo stesso per l'impegno che scade: l'ultima volta che ci ha pensato senza cambiare niente.
var _commit_tried_at := -INF
## Ultimi punteggi calcolati (per la modalità debug).
var last_scores: Dictionary = {}     # StringName -> float
## Ora di gioco (totale) dell'ultima volta che ha parlato col giocatore; -1 = mai.
var last_player_talk: float = -1.0
## Ora di gioco (totale) dell'ultimo aumento di affetto verso il giocatore
## dovuto a una chiacchierata; -1 = mai (vedi PlayerTalk.gain_affection()).
var last_player_affection_gain: float = -1.0
## I gesti gentili del giocatore (Warmth): gesto -> ora dell'ultimo guadagno, più il
## giorno, l'affetto già dato oggi e i ricordi belli già cresciuti oggi. Da salvare.
var warmth: Dictionary = {}
## La pazienza consumata dal giocatore mentre ha fretta (Hurry): {"volte", "fino"}. Da salvare.
var hurry: Dictionary = {}
var recent_lines: Array[StringName] = []
## Parole che non dice più (AnimalHarm.mourned_words: il nome della bestia che sa morta).
## Derivate dal registro degli animali a ogni giro: non si salvano.
var mourned_words := PackedStringArray()
## Come parla (VoiceProfile, da data/dialogue/voci/<id>.tres; null = voce neutra).
var voice: VoiceProfile
## Tic e varianti detti da poco, da non ripetere subito (LineGrammar).
var recent_tics: Array[String] = []
## Cosa ha già detto al giocatore, per argomento (vedi DialogueTopic):
## topic_id -> {"level": 0..3, "asks": volte che è stato chiesto, "lied": bool}
var topic_progress: Dictionary = {}
## Fatti del mondo già detti al giocatore (WorldTalk): chiave del fatto -> giorno.
var told_player: Dictionary = {}
## Gli indizi del suo segreto (id di oggetto) che il giocatore gli ha già messo davanti
## (ShowItem): il segreto si scopre solo la prima volta. Da salvare.
var seen_clues: Array[StringName] = []
## Oggetti d'altri di cui ha già chiesto conto a chi li portava (Challenge): uid -> giorno.
var challenged: Dictionary = {}
## Per quali cose d'altri ha già rimproverato chi le aveva in mano: uid -> ora di gioco
## (WorldProperty.report_item_moved: non lo ripete ogni secondo). Da salvare.
var rebukes: Dictionary = {}
## Di quale morto sta andando a dare la notizia (LawRules), o &"". Da salvare.
var reporting: StringName = &""
## Quanto è attaccato a certi oggetti comuni (id del tipo -> 0..1), se scritto a mano:
## vedi Ownership.attachment(). Vuoto = si ricava da quello che fa.
var attachments: Dictionary = {}
## Come chiama il giocatore: il nome che gli ha detto e se ci crede (PlayerNames). Da salvare.
var player_alias := PlayerAlias.new()
## Quello che sa della vita del giocatore: risposte avute, sentite, da chiarire (CuriousTalk).
var story := StoryHeard.new()
## La ricaduta di chi aveva smesso di bere (Relapse.state): vuoto per tutti gli altri.
var vice: Dictionary = {}


## Crea una mente viva da una scheda. Duplica le risorse: due NPC non
## condividono mai lo stesso Need.
static func from_definition(def: NpcDefinition) -> NpcMind:
	var mind := NpcMind.new()
	mind.npc_id = def.id
	mind.display_name = def.display_name
	mind.short_name = def.short_name
	mind.age = def.age
	mind.home_place = def.home_place
	for place: Variant in def.workplaces:
		mind.workplaces[StringName(place)] = String(def.workplaces[place])
	mind.agent = AgentState.create(def.id)
	Money.give_start(mind.agent)  # i soldi di partenza del listino
	mind.personality = def.personality.living_copy() if def.personality else Personality.new()
	mind.drift = CharacterDrift.create(mind.personality)
	for n in def.needs:
		var copy: Need = n.duplicate()
		mind.needs[copy.id] = copy
	mind.satisfaction = mind.satisfaction_target()
	mind.actions = def.actions.duplicate()
	HobbyChooser.give(mind, HobbyCatalog.load_default())
	mind.schedule = def.schedule.duplicate()
	mind.life_goal = def.life_goal
	mind.favours = def.favours.duplicate()
	for item_id: Variant in def.attachments:
		mind.attachments[StringName(item_id)] = float(def.attachments[item_id])
	for g in def.goals:
		mind.goals.learn(g)
		if g != null and g.starts_active:
			mind.first_goals.append(g.id)
	SecretRules.attach(mind, SecretCatalog.shared(), 0.0)
	for other: Variant in def.initial_relationships:
		var v: Vector2 = def.initial_relationships[other]
		mind.relationships[StringName(other)] = Relationship.create(v.x, v.y)
	for other: Variant in def.loathing:
		Loathing.start(mind, StringName(other), StringName(def.loathing[other]))
	for other: Variant in def.family:
		mind.family[StringName(other)] = StringName(def.family[other])
	Bonds.start_family(mind)
	mind.phrase_book = def.phrase_book
	mind.voice = VoiceProfile.for_npc(def.id)
	if def.home_place != &"":
		mind.household = Household.create(def.home_place, def.id, def.key_habit, def.spare_key_spot, def.pantry_start)
	return mind


## Il nome con cui lo si chiama nelle battute, sulle porte e in F3: quello corto della
## scheda ("Pina") o la prima parola del nome. Chi costruisce un nome corto passa da qui.
func first_name() -> String:
	return short_name if short_name != "" else display_name.get_slice(" ", 0)


## Affetto verso `other_id` senza creare la relazione se non c'è (per leggere soltanto).
func affection_for(other_id: StringName) -> float:
	var r: Relationship = relationships.get(other_id)
	return r.affection if r != null else 0.0


## Fiducia verso `other_id` senza creare la relazione se non c'è (per leggere soltanto).
func trust_for(other_id: StringName) -> float:
	var r: Relationship = relationships.get(other_id)
	return r.trust if r != null else 0.0


## La stima: affetto più il giudizio fresco che viene dai ricordi (vedi MindMemory).
## È quello che le scelte leggono; non crea niente.
func regard_for(other_id: StringName) -> float:
	return MindMemory.regard_for(self, other_id)


## Il segreto con questo id, o null.
func secret(secret_id: StringName) -> Secret:
	for s in secrets:
		if s.id == secret_id:
			return s
	return null


## Lo stato di un argomento col giocatore (creato vuoto la prima volta).
func topic_state(topic_id: StringName) -> Dictionary:
	if not topic_progress.has(topic_id):
		topic_progress[topic_id] = {"level": 0, "asks": 0, "lied": false}
	return topic_progress[topic_id]


## Quanto si è accorto di `other_id` (creato se non c'è: si chiama solo quando lo percepisce).
func awareness_of(other_id: StringName) -> Awareness:
	if not awareness.has(other_id):
		awareness[other_id] = Awareness.create(other_id)
	return awareness[other_id]


## Grado di ostilità verso `other_id` (Hostility.Level), senza creare la relazione.
func hostility_toward(other_id: StringName) -> Hostility.Level:
	var r: Relationship = relationships.get(other_id)
	return r.hostility as Hostility.Level if r != null else Hostility.Level.NONE


## La relazione verso `other_id`, creata se non c'è: va usata solo per MODIFICARLA.
## Per leggere ci sono affection_for(), trust_for() e hostility_toward().
func relationship_with(other_id: StringName) -> Relationship:
	if not relationships.has(other_id):
		relationships[other_id] = Relationship.create(0.0, 0.0)
	return relationships[other_id]


## Bersaglio dell'umore, fattore e bisogno più basso: li calcola l'AgentState.
func satisfaction_target() -> float:
	return agent.satisfaction_target()


func satisfaction_factor() -> float:
	return agent.satisfaction_factor()


func lowest_need() -> Need:
	return agent.lowest_need()


## Il corpo ha trovato chiusa la porta del luogo dove stava andando: rinuncia,
## non ci riprova per SHUT_OUT_HOURS e sceglie subito qualcos'altro.
func door_blocked(ctx: WorldContext) -> void:
	if current_target == &"":
		return
	shut_out_at[current_target] = ctx.total_hours()
	if pilot != null:
		pilot.note("Hai trovato chiusa la porta di: %s." % String(current_target).replace("_", " "))
	_set_current(choose_action(ctx), ctx)


## Il corpo non riesce a raggiungere la meta (strada bloccata, ha già provato a
## tornare indietro e a chiedere aiuto): rinuncia, lascia perdere quel luogo per
## BLOCKED_PATH_HOURS e sceglie altro. Senza meta non cambia niente.
func path_blocked(ctx: WorldContext) -> void:
	if current_target == &"":
		return
	blocked_paths += 1
	blocked_until[current_target] = ctx.total_hours() + BLOCKED_PATH_HOURS
	if pilot != null:
		pilot.note("Non sei riuscito ad arrivare a: %s (strada bloccata)." % String(current_target).replace("_", " "))
	_set_current(choose_action(ctx), ctx)


func is_shut_out_of(place: StringName, now: float) -> bool:
	if blocked_until.has(place) and now < float(blocked_until[place]):
		return true
	return shut_out_at.has(place) and now - float(shut_out_at[place]) < SHUT_OUT_HOURS


## Svegliato di soprassalto (uno sparo vicino, scheda 26): lascia il letto, sceglie altro
## e per `hours` ore di gioco non si rimette a dormire. False se non dormiva.
func wake(ctx: WorldContext, hours: float) -> bool:
	if not is_asleep():
		return false
	awake_until = ctx.total_hours() + hours
	if pilot != null:
		pilot.note("Ti hanno svegliato di soprassalto.")
	_set_current(choose_action(ctx), ctx)
	return true


## Dorme adesso (azione in corso con l'animazione del sonno, già iniziata sul posto).
func is_asleep() -> bool:
	return current != null and _started and current.animation == &"dormire"


## A terra (AgentCondition, CombatRules): svenuto, moribondo o morto. Non vede, non
## sente, non fa niente.
func is_knocked_out() -> bool:
	return agent.condition.is_knocked_out(_now)


## A terra moribondo: senza soccorso muore (Mortality).
func is_dying() -> bool:
	return agent.condition.is_dying()


func is_dead() -> bool:
	return agent.condition.is_dead()


## Ore che gli restano se nessuno lo soccorre (0 se non è moribondo).
func dying_hours_left() -> float:
	return agent.condition.dying_hours_left(_now)


## Un "tick cognitivo": percepire/ricordare/valutare/scegliere/agire.
func tick(delta_hours: float, ctx: WorldContext) -> void:
	_now = ctx.total_hours()
	RoleRules.update(self, ctx)
	MindPlanning.plan(self, ctx)
	drift.update(self, ctx)
	ReactionRules.watch(self, _now)
	var decay_hours := delta_hours * (SLEEP_DECAY if is_asleep() else 1.0)
	agent.decay_needs(decay_hours, personality)
	MindMemory.fade(self, delta_hours, _now)
	for r: Relationship in relationships.values():
		r.drift_to_baseline(delta_hours)
		Hostility.tick(r, delta_hours)
	if household != null:
		household.cool_down(delta_hours)
	agent.condition.update(_now)
	SubstanceRules.step(agent, delta_hours, _now)  # sostanze in corpo e dipendenza (scheda 16)
	if is_knocked_out():
		agent.update_satisfaction(delta_hours)
		return  # a terra, svenuto: niente azioni né scelte finché non si rialza

	# nasce o passa il terrore: ci ripensa subito (revisione 13/12/2026, C1: prima restava
	# sull'azione di prima per ore, e a terrore finito ripartiva di colpo verso quella)
	var terrified := MoodRules.has(self, MoodRules.TERRIFIED, _now)
	var shelter := Panic.refuge(self, _now) if terrified else &""
	if terrified and shelter != home_place and (ctx.is_shut_out(npc_id, shelter) or is_shut_out_of(shelter, _now)):
		Panic.give_up_refuge(self)  # la porta del rifugio è chiusa: a casa
		shelter = home_place
	if terrified != _was_terrified or shelter != _shelter:
		_was_terrified = terrified
		_shelter = shelter
		_set_current(choose_action(ctx), ctx)

	if current != null:
		current_total += delta_hours
		if ctx.is_at(npc_id, current_target):
			if not _started:
				_started = true
				current.start(self, ctx)
			current_elapsed += delta_hours
			current.perform(self, delta_hours, ctx)
			agenda.note_progress(current.id, _now, delta_hours)

	MindPlanning.close_commitments(self, ctx)
	agent.update_satisfaction(delta_hours)

	# una cosa nascosta, e si accorge di qualcuno: per stanotte lascia perdere
	if CovertRules.check(self, ctx) != &"":
		_set_current(choose_action(ctx), ctx)
		return

	if _current_is_finished():
		if current != null and current_elapsed >= current.duration_hours:
			RepeatRules.note_done(self, current, _now)  # fatta davvero, non lasciata a metà
		_set_current(choose_action(ctx), ctx)
	elif pilot != null and pilot.active:
		# guidato da fuori: bisogni urgenti e impegni non lo interrompono da soli, glieli
		# si racconta e decide lui (MindPilot.watch)
		pilot.watch(self, ctx)
	elif current.interruptible:
		_interrupt_for_urgent_need(ctx)
		_interrupt_for_commitment(ctx)
	elif is_asleep() and current_elapsed >= MIN_SLEEP_HOURS:
		_interrupt_for_commitment(ctx)  # la sveglia: ha dormito abbastanza e c'è da fare


## Il prossimo impegno aperto, per il pannello di debug ("12:30 Pranzo"), o "".
func next_commitment() -> String:
	return agenda.next_text(_now)


## L'agenda riga per riga, con gli esiti (per il pannello di debug).
func agenda_lines() -> PackedStringArray:
	return agenda.lines(_now)


## Dà all'NPC un obiettivo che conosce (o gli insegna `def` e lo comincia): per gli
## eventi del Director e, più avanti, i favori chiesti dal giocatore. Null se non può.
func give_goal(def: GoalDefinition, day: int) -> Goal:
	goals.learn(def)
	return goals.start(def.id, day) if def != null else null


## I suoi obiettivi aperti a parole, per il pannello di debug e le frasi.
func goal_lines() -> PackedStringArray:
	var out: PackedStringArray = []
	for g in goals.open_goals():
		out.append(goals.text(g))
	return out


## L'ora di un impegno è arrivata mentre fa altro: lascia lì e ci va (se quello
## che sta facendo si può interrompere e non è la risposta a un bisogno urgente).
func _interrupt_for_commitment(ctx: WorldContext) -> void:
	if current == null:
		return
	var due := agenda.due(_now)
	if due.is_empty() or (due["actions"] as Array).has(String(current.id)):
		return
	if _started and current.duration_hours - current_elapsed < 0.5:
		return  # le azioni brevi si finiscono
	var urgent := lowest_need()
	if urgent != null and urgent.value < URGENT_NEED and really_satisfies(current, urgent.id):
		return
	if _now - _commit_tried_at < COMMIT_RETRY_HOURS:
		return  # ci ha appena pensato e non è cambiato niente: riprova tra poco
	_commit_tried_at = _now
	var alternative := choose_action(ctx)
	if alternative == null or alternative == current:
		return
	if agenda.is_committed(alternative.id, _now):
		_set_current(alternative, ctx)
	elif not agenda.is_committed(current.id, _now) and (urgent == null or urgent.value >= URGENT_NEED) \
			and not MoodRules.has(self, MoodRules.TERRIFIED, _now):  # chi è terrorizzato l'ora non la guarda
		# Un bisogno trascurato gli farebbe scegliere altro, ma non è urgente: l'ora è
		# l'ora, lascia lì e va all'impegno. Il bisogno lo sistema appena ha finito.
		for id: String in due["actions"]:
			for a in actions:
				if String(a.id) == id and a.is_available(self, ctx) and not _is_rested_for(a) and not _is_shut_out_for(a, ctx):
					_set_current(a, ctx)
					return


## Vero se l'impegno di `a` è in una casa dove adesso non si entra (chiusa a chiave, o
## ci ha già sbattuto il naso): l'ora non basta a rimandarcelo, altrimenti fa avanti e
## indietro tra la porta chiusa e quello che stava facendo.
func _is_shut_out_for(a: NpcAction, ctx: WorldContext) -> bool:
	var forced := agenda.place_for(a.id, ctx.total_hours())
	return forced != &"" and (ctx.is_shut_out(npc_id, forced) or is_shut_out_of(forced, ctx.total_hours()))


## Se un bisogno è diventato urgente e l'azione in corso non lo soddisfa,
## l'NPC molla tutto (es. smette di zappare l'orto perché muore di sete).
func _interrupt_for_urgent_need(ctx: WorldContext) -> void:
	if current.duration_hours - current_elapsed < 0.5:
		return  # le azioni brevi si finiscono
	var urgent := lowest_need()
	if urgent == null or urgent.value >= URGENT_NEED or _satisfies(current, urgent.id):
		return
	if urgent.id == _urgent_tried and _now - _urgent_tried_at < URGENT_RETRY_HOURS:
		return  # ci ha appena provato: niente di meglio, riprova tra poco
	var alternative := choose_action(ctx)
	if alternative != null and _satisfies(alternative, urgent.id):
		_set_current(alternative, ctx)
	else:
		_urgent_tried = urgent.id
		_urgent_tried_at = _now


## Vero se `action` è dormire e non ha sonno: l'ora di andare a letto non mette a
## dormire chi si è appena svegliato.
func _is_rested_for(action: NpcAction) -> bool:
	var energy: Need = needs.get(&"energia")
	return action.animation == &"dormire" and energy != null and energy.value > RESTED_ENERGY


## Come _satisfies(), ma solo se lo fa sul serio (almeno MIN_RELIEF punti l'ora):
## stare seduti non è la risposta al sonno.
static func really_satisfies(action: NpcAction, need_id: StringName) -> bool:
	for key: Variant in action.satisfies:
		if StringName(key) == need_id:
			return float(action.satisfies[key]) >= MIN_RELIEF
	return false


static func _satisfies(action: NpcAction, need_id: StringName) -> bool:
	for key: Variant in action.satisfies:
		if StringName(key) == need_id:
			return true
	return false


func _current_is_finished() -> bool:
	if current == null:
		return true
	if current.animation == &"dormire" and _started:
		# le ore dell'età, e a letto fino all'ora solita se per lui è ancora notte (SleepRules)
		return SleepRules.done(age, current_elapsed, current.in_routine(fposmod(_now, 24.0)))
	return current_elapsed >= current.duration_hours \
		or current_total >= current.duration_hours + GIVE_UP_EXTRA_HOURS


## Quello che stava facendo è finito adesso (la messa è finita: ci si alza tutti insieme).
func finish_current() -> void:
	if current != null:
		current_elapsed = maxf(current_elapsed, current.duration_hours)


## Cambia azione adesso, da fuori (MindPilot.apply_now: la decisione del modello).
func switch_to(action: NpcAction, ctx: WorldContext) -> void:
	_set_current(action, ctx)


func _set_current(action: NpcAction, ctx: WorldContext) -> void:
	current = action
	current_target = action.choose_target(self, ctx) if action != null else &""
	if pilot != null and action != null:
		current_target = pilot.target_for(action, current_target)
	if action != null and agenda.place_for(action.id, ctx.total_hours()) != &"":
		current_target = agenda.place_for(action.id, ctx.total_hours())  # la voce dice dove
	current_elapsed = 0.0
	current_total = 0.0
	_started = false
	_urgent_tried = &""
	_commit_tried_at = -INF
	action_changed.emit(action)


## Punteggia tutte le azioni e sceglie con estrazione pesata tra le prime 3.
## L'agenda dà un punteggio alto all'azione di un impegno aperto (anche se "non ne
## ha voglia"); un bisogno urgente passa comunque davanti.
func choose_action(ctx: WorldContext) -> NpcAction:
	var now := ctx.total_hours()
	var scored: Array = []
	var just_done: Array = []
	var top_committed := 0.0
	last_scores.clear()
	for a in actions:
		var mood := MoodRules.action_factor(self, a, ctx, now)
		var s := a.score(self, ctx) * CharacterTraits.action_factor(personality, a) * mood * DayFlavor.action_factor(self, a, ctx)
		s *= Fears.action_factor(self, a, ctx)  # la voglia, non gli impegni: quelli li tiene
		if SleepRules.too_early(self, a, fposmod(now, 24.0)):
			s = 0.0  # non è ora e non crolla: a letto ci va solo se lo chiama l'agenda
		var again := RepeatRules.willingness(self, a, now)
		if again < 1.0 and s > 0.0:
			just_done.append([s, a])  # appena fatta: per un po' niente (RepeatRules)
		s *= again
		var pull := agenda.pull(a.id, now) * mood
		if MealRules.too_full(self, a):
			s = 0.0  # è sazio: non si mette a tavola nemmeno se è l'ora
			pull = 0.0
		if CovertRules.is_covert_action(self, a.id):
			s = 0.0  # una cosa nascosta si fa solo quando l'impegno la chiama
		if now < awake_until and a.animation == &"dormire":
			s = 0.0  # l'hanno appena svegliato di soprassalto: per un po' non dorme
			pull = 0.0
		var forced := agenda.place_for(a.id, now)
		if forced != &"" and (ctx.is_shut_out(npc_id, forced) or is_shut_out_of(forced, now)):
			pull = 0.0  # la porta di quella casa è chiusa: oggi niente
			s = 0.0     # e non ci va nemmeno "di sua voglia": resterebbe piantato davanti alla porta
		if pull > 0.0:
			pull *= MindMemory.will_to_attend(self, ctx, forced if forced != &"" else a.target_place)
		if pull > 0.0 and a.is_available(self, ctx) and not _is_rested_for(a):
			s = maxf(s, pull)
			top_committed = maxf(top_committed, s)
		last_scores[a.id] = s
		if s > 0.0:
			scored.append([s, a])
	if top_committed > 0.0:
		MindPlanning.let_urgent_need_win(self, scored, top_committed, now)
	else:
		# anche senza impegni: chi non ne può più molla il lavoro o lo svago e ci pensa
		var lowest := lowest_need()
		if lowest != null and lowest.value < URGENT_NEED:
			var best_free: float = scored.reduce(func(high: float, x: Array) -> float: return maxf(high, x[0]), 0.0)
			MindPlanning.let_urgent_need_win(self, scored, best_free, now)
	if home_place != &"" and MoodRules.has(self, MoodRules.TERRIFIED, now):
		if _hide == null or _hide.target_place != Panic.refuge(self, now):
			_hide = Panic.hide_action(self, now)
		if Panic.is_away(self, now):
			return _hide  # rifugiato in chiesa o all'osteria: finché dura fa solo quello, neanche la messa
		last_scores[_hide.id] = MoodRules.HIDE_SCORE
		scored.append([MoodRules.HIDE_SCORE, _hide])
	# guidato da fuori (MindPilot): la decisione arrivata vince su punteggi e agenda; chi
	# è terrorizzato non la ascolta. Senza decisione sceglie la mente, e intanto la chiede.
	if pilot != null and pilot.active and not MoodRules.has(self, MoodRules.TERRIFIED, now):
		var piloted := pilot.take(self, ctx)
		if piloted != null:
			return piloted
	if scored.is_empty():
		scored = just_done  # non c'è proprio altro da fare: allora la rifà
	if scored.is_empty():
		return null
	scored.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	var best: float = scored[0][0]
	if agenda.is_committed((scored[0][1] as NpcAction).id, now):
		return scored[0][1]  # un impegno che vince non si tira a sorte
	var pressing := lowest_need()
	if pressing != null and pressing.value < URGENT_NEED and really_satisfies(scored[0][1], pressing.id):
		return scored[0][1]  # e nemmeno quello che risolve un bisogno urgente
	var top := scored.slice(0, 3).filter(func(x: Array) -> bool: return x[0] >= best * PICK_WITHIN)
	return _weighted_pick(top, ctx.rng)


static func _weighted_pick(candidates: Array, rng: RandomNumberGenerator) -> NpcAction:
	var total := 0.0
	for c: Array in candidates:
		total += c[0]
	var roll := rng.randf() * total
	for c: Array in candidates:
		roll -= c[0]
		if roll <= 0.0:
			return c[1]
	return candidates[-1][1]

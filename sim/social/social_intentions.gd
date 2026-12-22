class_name SocialIntentions
extends RefCounted
## Quando a un NPC viene in mente di volere qualcosa da qualcuno, quanto ci tiene e
## quando gli passa (logica pura, aiutante di NpcMind come MindMemory). Parte da tre
## cose che ci sono già: la stima (MindMemory), il carattere e come sta lui.
## Vedi docs/schede/08_intenzioni_sociali.md.
##
## Un'intenzione non comanda il corpo. Si realizza con un obiettivo che la nomina
## (GoalDefinition.intention, guardato da GoalTriggers) o pesando una scelta; chi la
## realizza chiama done().

## Sotto questa forza non gli viene in mente, e una che ci scende si spegne.
const MIN_STRENGTH := 30.0
## Quante ne tiene in testa insieme verso gli altri abitanti (le più forti). Quella
## verso il giocatore non entra nel conto: non toglie il posto a nessuno.
const MAX_HELD := 3
## Dopo questi giorni senza averla realizzata lascia perdere...
const GIVE_UP_DAYS := 4
## ...e per questi giorni non gli torna in mente; dopo averla realizzata, per questi.
const REST_AFTER_GIVING_UP := 3
const REST_AFTER_DONE := 5

## Un bene ricevuto che fa venire voglia di ricambiare (true = conta solo se l'oggetto
## del ricordo è lui). Per &"gave" l'oggetto è la cosa regalata, non la persona: il
## ricordo nasce solo in chi riceve il dono (GoalTalk), quindi visto = fatto a lui.
const THANK_VERBS := {&"comforted": true, &"helped": true, &"gave": false, &"lent_money": true}
## Quanto deve pesare ancora quel ricordo sulla stima, e punti di forza per punto.
const THANK_MIN := 4.0
const THANK_PER_POINT := 2.0
## Rancore (stima sotto zero) da cui gli viene voglia di fare qualcosa, e da cui si
## limita a starne alla larga.
const ACTIVE_GRUDGE := 25.0
const STRENGTH_PER_GRUDGE := 1.5
## Chi ha un rancore lo sfoga secondo il carattere: sopra questa impulsività va a dirlo
## in faccia; chi è socievole e poco retto ne parla male in giro; gli altri se ne
## stanno alla larga. Chi è retto e posato, con uno a cui teneva (affetto di base),
## vuole invece ricucire.
const HOT_IMPULSIVITY := 55.0
const FAIR_MORALITY := 60.0
const USED_TO_LIKE := 10.0
const TALKER_SOCIABILITY := 50.0
## Il dispetto (Intention.SPITE): solo chi ha la moralità sotto SPITE_MORALITY, e solo
## quando gli viene la tentazione. Un tiro al giorno per persona (il caso), con una
## probabilità che cresce con il rancore e con pochi scrupoli, al massimo SPITE_MAX_CHANCE;
## la tentazione dura SPITE_DAYS giorni.
const SPITE_MORALITY := 60.0
const SPITE_MAX_CHANCE := 0.35
const SPITE_DAYS := 3
## I rancori che possono diventare un dispetto: quelli tenuti dentro o detti alle spalle.
const STEWING: Array[StringName] = [Intention.AVOID, Intention.BADMOUTH]
## Chi è retto, passata la rabbia (stima tornata sopra MindMemory.GRUDGE), si pente di
## un torto che ha fatto lui finché se lo ricorda almeno così, con questa forza.
const REMORSE_SALIENCE := 0.3
const REMORSE_STRENGTH := 45.0
## Le cose che si dicono a voce: si fanno anche al volo, se ci si incontra (meet).
const SPOKEN: Array[StringName] = [Intention.THANK, Intention.MAKE_PEACE, Intention.TELL_OFF]
## Cosa resta all'altro quando l'intenzione è realizzata: il ricordo (verbo e peso) e
## l'umore. Le scuse prese male (torto grave) valgono COLD di questo.
const LEAVES := {
	Intention.THANK: {"verb": &"thanked", "weight": 24.0, "mood": 6.0},
	Intention.TELL_OFF: {"verb": &"told_off", "weight": -24.0, "mood": -6.0},
	Intention.MAKE_PEACE: {"verb": &"made_peace", "weight": 20.0, "mood": 5.0},
	Intention.HELP: {"verb": &"helped", "weight": 30.0, "mood": 8.0},
}
const COLD := 0.3
## Quanto pesa a chi l'ha fatta il ricordo di una sua sfuriata (materia per pentirsi).
const OWN_OUTBURST := -15.0
## Dopo aver fatto pace gli resta questa parte di quello che l'altro gli aveva fatto.
const FORGIVEN := 0.4
## Inviti (BE_WITH): l'azione che tutti hanno per un bicchiere in compagnia, fino a che
## ora del giorno si invita per la sera stessa, la fascia della serata e quanto dura.
const DATE_ACTION := &"bicchiere"
const INVITE_UNTIL := 17.5
const DATE_FROM := 18.0
const DATE_TO := 22.0
const DATE_HOURS := 1.0
const DATE_IMPORTANCE := 0.5
## Ritrovi di paese: sotto questa stima per chi invita non ci si va; quanto conta
## l'impegno; cosa resta di ognuno dei presenti e all'umore.
const GATHER_FROM := -10.0
const GATHER_IMPORTANCE := 0.6
const GATHER_COMPANY := 10.0
const GATHER_MOOD := 5.0
## Sotto questa stima l'invitato dice di no.
const ACCEPTS_FROM := -5.0
## Cosa resta di una serata: a chi c'era, di chi è venuto e di chi ha dato buca; a chi
## ha invitato, di chi ha detto di no.
const KEPT_COMPANY := 20.0
const STOOD_UP := -30.0
const TURNED_DOWN := -8.0
## Aiutare: sa (visto o sentito) che qualcuno è fermo con un obiettivo, lo stima almeno
## così ed è abbastanza retto. Finché il ricordo è vivo almeno così.
const HELPS_FROM := 10.0
const HELPS_MORALITY := 50.0
const HELP_SALIENCE := 0.4
const HELP_STRENGTH := 35.0
## Stima da cui gli viene voglia di stare con qualcuno, se ha bisogno di compagnia.
const FOND := 20.0
## La voglia di vedersi di chi sta insieme, anche quando non si sente solo (0..1).
const COUPLE_LONGING := 0.6
const LONELY_BELOW := 60.0


## Vero se a un obiettivo aperto manca ancora quell'oggetto.
static func _still_missing(mind: NpcMind, item: StringName) -> bool:
	for g in mind.goals.open_goals():
		var step := mind.goals.current_step(g)
		if step != null and step.needs_item == item and mind.agent.inventory.count(item) < step.needs_count:
			return true
	return false


## Da chiamare ogni mezz'ora di gioco (lo fa GoalTriggers.spawn prima di guardare gli
## inneschi): spegne le intenzioni passate e fa nascere quelle nuove.
static func update(mind: NpcMind, ctx: WorldContext) -> void:
	var book := mind.intentions
	for item: StringName in book.promises.keys():
		if not _still_missing(mind, item):
			# l'oggetto è arrivato da un'altra parte o l'obiettivo è chiuso: la promessa
			# non serve più e nessuno ne fa una colpa
			book.promises.erase(item)
		elif ctx.day > int(book.promises[item]):
			# il giocatore aveva detto "ci penso io" e non si è visto: peggio di un no
			book.promises.erase(item)
			_remember(mind, AgentState.PLAYER_ID, &"broke_promise", item, IntentTalk.BROKEN_PROMISE, ctx.total_hours())
	_roll_temptations(mind, ctx)
	for left: StringName in Bonds.daily(mind, ctx.day):
		mind.broke_up.emit(left)
	var kept: Array[Intention] = []
	for i in book.held:
		var now := _want(mind, i.toward, ctx.day)
		if _is_planned(mind, i):
			kept.append(i)  # ha già deciso di andarci: non cambia idea per strada
			continue
		if now.is_empty() or now["kind"] != i.kind:
			continue  # la causa è passata (o ha cambiato idea): si spegne senza strascichi
		if ctx.day - i.born_day >= GIVE_UP_DAYS:
			book.rest(i.kind, i.toward, ctx.day + REST_AFTER_GIVING_UP)
			continue
		i.strength = now["strength"]
		i.reason = now["reason"]
		kept.append(i)
	book.held = kept
	for person in _known_people(mind):
		if book.toward(person) != null:
			continue
		var want := _want(mind, person, ctx.day)
		if want.is_empty() or book.is_resting(want["kind"], person, ctx.day):
			continue
		var i := Intention.new()
		i.kind = want["kind"]
		i.toward = person
		i.strength = want["strength"]
		i.reason = want["reason"]
		i.born_day = ctx.day
		book.held.append(i)
	book.held.sort_custom(func(a: Intention, b: Intention) -> bool: return a.strength > b.strength)
	var extra := book.held.filter(func(i: Intention) -> bool: return i.toward != AgentState.PLAYER_ID).size() - MAX_HELD
	var at := book.held.size() - 1
	while extra > 0 and at >= 0:
		# dal fondo (le più deboli); restano il giocatore e le visite già in agenda
		if book.held[at].toward != AgentState.PLAYER_ID and not _is_planned(mind, book.held[at]):
			book.held.remove_at(at)
			extra -= 1
		at -= 1


## Quanto è probabile, in un giorno, che a uno con questo carattere venga la tentazione
## di fare un dispetto a chi stima `grudge` sotto zero. Zero per chi ha scrupoli.
static func spite_chance(p: Personality, grudge: float) -> float:
	if p == null or p.morality >= SPITE_MORALITY or p.impulsivity >= HOT_IMPULSIVITY or grudge < ACTIVE_GRUDGE:
		return 0.0
	var c := ((SPITE_MORALITY - p.morality) / 100.0 + 0.1) * clampf(grudge / 50.0, 0.0, 1.0)
	return clampf(c * CharacterTraits.spite_factor(p), 0.0, SPITE_MAX_CHANCE)


## Un tiro al giorno per ogni abitante con cui ce l'ha da almeno un giorno: se esce, per SPITE_DAYS giorni
## il rancore prende la strada del dispetto (vedi _grudge_kind).
static func _roll_temptations(mind: NpcMind, ctx: WorldContext) -> void:
	var book := mind.intentions
	for person in _known_people(mind):
		if person == AgentState.PLAYER_ID or int(book.tempt_rolled.get(person, 0)) == ctx.day:
			continue
		# a chi abita sotto lo stesso tetto non si ruba per dispetto: è roba di casa
		if Household.same_home(mind.npc_id, person, ctx.households):
			continue
		# un dispetto matura: ci deve rimuginare almeno da ieri, senza averlo già sfogato
		var held := book.toward(person)
		if held == null or held.born_day >= ctx.day or not STEWING.has(held.kind):
			continue
		var chance := spite_chance(mind.personality, -mind.regard_for(person))
		if Loathing.dormant(mind, person):
			chance *= Loathing.STANDING_SPITE
		if chance <= 0.0:
			continue
		book.tempt_rolled[person] = ctx.day
		if ctx.rng != null and ctx.rng.randf() < chance:
			book.tempted[person] = ctx.day + SPITE_DAYS


## C'è un obiettivo aperto nato da questa intenzione (la visita è in agenda).
static func _is_planned(mind: NpcMind, i: Intention) -> bool:
	for g in mind.goals.open_goals():
		var def: GoalDefinition = mind.goals.definitions.get(g.goal_id)
		if def != null and def.intention == i.kind and g.about == i.toward:
			return true
	return false


## L'ha fatto (la visita, la sfuriata): l'intenzione si chiude e per un po' non torna.
static func done(mind: NpcMind, kind: StringName, person: StringName, day: int) -> void:
	var book := mind.intentions
	book.held = book.held.filter(func(i: Intention) -> bool: return not (i.kind == kind and i.toward == person))
	# se aveva in agenda una visita per questo e gliel'ha già detto incontrandolo, non ci va più
	for g in mind.goals.open_goals():
		var def: GoalDefinition = mind.goals.definitions.get(g.goal_id)
		if def != null and def.intention == kind and g.about == person:
			mind.goals.drop(g, mind.agenda)
	book.rest(kind, person, day + REST_AFTER_DONE)


## L'intenzione si realizza: `doer` ringrazia `other`, gliene dice quattro o fa pace.
## Tocca tutte e due le menti, quindi lo chiama chi le ha in mano (WorldState a visita
## finita, meet() quando si parlano). False se quell'intenzione non c'è (già fatta).
## Per HELP serve `items` (il registro degli oggetti): gli porta quello che gli manca.
static func carry_out(doer: NpcMind, other: NpcMind, kind: StringName, now: float, items: ItemRegistry = null) -> bool:
	var held := doer.intentions.toward(other.npc_id)
	if held == null or held.kind != kind or not LEAVES.has(kind):
		return false
	var day := int(now / 24.0) + 1
	var effect: Dictionary = LEAVES[kind]
	var warmth := 1.0
	match kind:
		Intention.TELL_OFF:
			Loathing.reveal(doer, other.npc_id)  # detto in faccia: la maschera è caduta
			MindMemory.vent(doer, other.npc_id)
			_remember(doer, doer.npc_id, &"told_off", other.npc_id, OWN_OUTBURST, now)
		Intention.HELP:
			if not _bring_what_is_missing(doer, other, now, items):
				warmth = COLD  # non serviva più: resta il pensiero
		Intention.MAKE_PEACE:
			# chiede scusa del suo, se ne ha, e lascia andare quello dell'altro
			var mine := _own_wrong(doer, other.npc_id)
			if mine != null:
				mine.apologized = true
				if not MindMemory.apologize(other, doer.npc_id):
					warmth = COLD
			forgive(doer, other.npc_id)
	other.agent.add_mood(float(effect["mood"]) * warmth)
	_remember(other, doer.npc_id, effect["verb"], other.npc_id, float(effect["weight"]) * warmth, now)
	done(doer, kind, other.npc_id, day)
	return true


## Una scenata che non era in programma (un evento del regista: i due si trovano
## davanti con gente intorno): `doer` dice a `other` quello che pensa, qualunque cosa
## avesse in mente prima. Il motivo deve esserci già: chi chiama controlla il rancore.
static func outburst(doer: NpcMind, other: NpcMind, now: float) -> bool:
	var held := doer.intentions.toward(other.npc_id)
	if held == null:
		held = Intention.new()
		held.toward = other.npc_id
		held.born_day = int(now / 24.0) + 1
		doer.intentions.held.append(held)
	# la scenata vince su qualunque cosa avesse in mente per l'altro, anche una pace appena nata
	held.kind = Intention.TELL_OFF
	held.strength = 100.0
	var why := _worst_memory(doer, other.npc_id)
	held.reason = "" if why == null else why.key()
	return carry_out(doer, other, Intention.TELL_OFF, now)


## Lascia andare buona parte di quello che `person` gli ha fatto (ha fatto pace).
static func forgive(mind: NpcMind, person: StringName) -> void:
	for m in mind.memory.about(person):
		if m.emotional_weight < 0.0:
			m.salience *= FORGIVEN
	mind.memory.version += 1


## `doer` porta a `other` quello che manca al suo obiettivo fermo (gliene dà dei suoi,
## o se li procura: nascono dal registro). False se non c'era niente da portare.
static func _bring_what_is_missing(doer: NpcMind, other: NpcMind, now: float, items: ItemRegistry) -> bool:
	var pocket := other.agent.inventory
	for g in other.goals.open_goals():
		var step := other.goals.current_step(g)
		if g.state != Goal.State.BLOCKED or step == null or step.needs_item == &"" or pocket == null:
			continue
		var def := ItemDefinition.find(step.needs_item)
		for n in step.needs_count - pocket.count(step.needs_item):
			var own := doer.agent.inventory.find(step.needs_item) if doer.agent.inventory != null else null
			if own != null:
				Inventory.transfer(own, doer.agent.inventory, pocket, doer.npc_id, now)
			elif def != null and items != null:
				# TODO(0.11): con mestieri ed economia se lo deve procurare davvero
				# (un passo "procurarselo" come i ripieghi degli obiettivi), non nasce dal nulla.
				Inventory.transfer(items.create(def, other.npc_id), null, pocket, doer.npc_id, now)
		if pocket.count(step.needs_item) >= step.needs_count:
			other.goals.item_arrived(other.agenda, g)
			return true
	return false


## Due che si mettono a parlare: chi dei due aveva qualcosa da dire all'altro glielo
## dice adesso. Restituisce i tipi delle intenzioni realizzate (vuoto = chiacchiere).
static func meet(a: NpcMind, b: NpcMind, now: float, spoken: Array = []) -> Array[StringName]:
	var said: Array[StringName] = []
	for pair: Array in [[a, b], [b, a]]:
		var doer: NpcMind = pair[0]
		var other: NpcMind = pair[1]
		var held := doer.intentions.toward(other.npc_id)
		if held == null:
			continue
		var kind := held.kind
		var why := held.reason
		if kind == Intention.BE_WITH or kind == Intention.COURT:
			var answer := invite(doer, other, now, kind)
			if answer != INVITE_LATER:
				said.append(kind)
				spoken.append({"who": doer.npc_id, "to": other.npc_id, "kind": kind, "answer": answer, "reason": why})
		elif SPOKEN.has(kind) and carry_out(doer, other, kind, now):
			said.append(kind)
			spoken.append({"who": doer.npc_id, "to": other.npc_id, "kind": kind, "answer": &"", "reason": why})
	return said


## Esiti di invite(): accettato, rifiutato, oppure oggi non si può (è tardi, o non c'è
## un'ora libera per tutti e due) e ci riproverà.
const INVITE_ACCEPTED := &"accepted"
const INVITE_REFUSED := &"refused"
const INVITE_LATER := &"later"

## `host` invita `guest` a bere un bicchiere stasera: se l'altro ci sta, un impegno
## nuovo nell'agenda di tutti e due (voce con `with` = l'altro). Chi dice di no lascia
## un piccolo dispiacere. In ogni caso per un po' non lo invita di nuovo.
## `kind`: l'intenzione che lo muove (BE_WITH, o COURT se gli piace: un no brucia di più).
static func invite(host: NpcMind, guest: NpcMind, now: float, kind: StringName = Intention.BE_WITH) -> StringName:
	if Childhood.is_child(host) or Childhood.is_child(guest):
		done(host, kind, guest.npc_id, int(now / 24.0) + 1)  # un bambino all'osteria la sera no
		return INVITE_LATER
	if evening_slot(host, null, now) < 0.0:
		return INVITE_LATER
	if guest.regard_for(host.npc_id) < ACCEPTS_FROM:
		_remember(host, guest.npc_id, &"turned_down", host.npc_id, TURNED_DOWN, now)
		Bonds.turned_down(host, guest.npc_id)
		done(host, kind, guest.npc_id, int(now / 24.0) + 1)
		return INVITE_REFUSED
	var start := evening_slot(host, guest, now)
	if start < 0.0:
		return INVITE_LATER
	book_date(host, guest.npc_id, guest.display_name, start)
	book_date(guest, host.npc_id, host.display_name, start)
	done(host, kind, guest.npc_id, int(now / 24.0) + 1)
	return INVITE_ACCEPTED


## La prima ora di stasera libera per `host` e per `guest` (null = basta lui: il
## giocatore non ha un'agenda), o -1 se oggi non si può: è tardi o non c'è posto.
static func evening_slot(host: NpcMind, guest: NpcMind, now: float) -> float:
	var midnight := floorf(now / 24.0) * 24.0
	if now - midnight > INVITE_UNTIL:
		return -1.0
	var start := maxf(midnight + DATE_FROM, now + Agenda.LEAD_HOURS)
	while start + DATE_HOURS <= midnight + DATE_TO:
		var mine := host.agenda.free_slot(start, midnight + DATE_TO, DATE_HOURS)
		if mine < 0.0 or guest == null:
			return mine
		start = guest.agenda.free_slot(mine, midnight + DATE_TO, DATE_HOURS)
		if start < 0.0 or is_equal_approx(start, mine):
			return start
	return -1.0


## Mette in agenda a `mind` la serata con `other_id` (voce con `with`).
static func book_date(mind: NpcMind, other_id: StringName, other_name: String, start: float) -> Dictionary:
	var entry := mind.agenda.add(StringName("invito_%s" % other_id), "Un bicchiere con %s" % other_name,
			[DATE_ACTION], start, DATE_HOURS, DATE_IMPORTANCE)
	entry["with"] = String(other_id)
	return entry


## Un ritrovo per tutto il paese (un evento del regista: la castagnata): chi non è in
## rotta con chi invita e ha la serata libera si mette in agenda lo stesso impegno
## (voce con `group` = gli invitati e `event`). Solo gli adulti. Restituisce chi ha detto di sì.
static func gather(minds: Dictionary, host: StringName, event: StringName, label: String, start: float, hours: float) -> Array[StringName]:
	var coming: Array[StringName] = []
	# i bambini non sono invitati a bere un bicchiere la sera: non hanno l'azione
	# dell'impegno, lo mancherebbero e ci starebbero male per niente
	var adults: Array = minds.keys().filter(func(id: StringName) -> bool: return id == host or not Childhood.is_child(minds[id]))
	var invited: Array = adults.map(func(id: StringName) -> String: return String(id))
	for id: StringName in adults:
		var mind: NpcMind = minds[id]
		# chi organizza c'è comunque: la serata è sua, il resto aspetta
		if id != host and (mind.regard_for(host) < GATHER_FROM or not is_equal_approx(mind.agenda.free_slot(start, start + hours, hours), start)):
			continue
		var entry := mind.agenda.add(event, label, [DATE_ACTION], start, hours, GATHER_IMPORTANCE)
		entry["group"] = invited
		entry["event"] = String(event)
		entry["met"] = []
		coming.append(id)
	return coming


## Mentre è a un impegno preso con altri si segna chi vede lì (voce con `met`): il
## giocatore alla serata presa con lui, o chi c'è a un ritrovo. Da chiamare a ogni tick
## (MindPlanning), costa poco.
static func note_company(mind: NpcMind, ctx: WorldContext) -> void:
	var e := mind.agenda.due(ctx.total_hours())
	if e.has("group"):
		if float(e["started_at"]) < 0.0:
			return
		var met: Array = e["met"]
		for other in ctx.people_at(ctx.place_of(mind.npc_id), mind.npc_id):
			if not met.has(String(other)) and (other == AgentState.PLAYER_ID or (e["group"] as Array).has(String(other))):
				met.append(String(other))
		return
	if ctx.player_place == &"" or ctx.player_place != ctx.place_of(mind.npc_id):
		return
	if e.get("with", "") == String(AgentState.PLAYER_ID):
		e["met"] = true


## Un ritrovo si è chiuso per `mind` (voce con `group`): se c'era, gli resta un bel
## ricordo di ognuno di quelli che ha visto lì.
static func after_gathering(mind: NpcMind, entry: Dictionary, now: float) -> void:
	if not entry.has("group") or not _showed_up(entry):
		return
	for other: String in entry.get("met", []):
		_remember(mind, StringName(other), &"kept_company", mind.npc_id, GATHER_COMPANY, now)
	if not (entry.get("met", []) as Array).is_empty():
		mind.agent.add_mood(GATHER_MOOD)


## La serata presa con il giocatore si è chiusa: se l'NPC c'era, ricorda se è venuto.
## Con `rng` la serata conta anche per quello che lui prova (Bonds.after_evening_with).
static func after_date_with_player(mind: NpcMind, entry: Dictionary, now: float, rng: RandomNumberGenerator = null, player_age: int = 0) -> void:
	if not _showed_up(entry):
		return
	var came := bool(entry.get("met", false))
	if rng != null:
		Bonds.after_evening_with(mind, AgentState.PLAYER_ID, player_age, came, rng)
	_remember(mind, AgentState.PLAYER_ID, &"kept_company" if came else &"stood_up", mind.npc_id, KEPT_COMPANY if came else STOOD_UP, now)


## L'impegno preso in due si è chiuso per `mind` (voce con `with`): se lui c'era, gli
## resta il ricordo della serata con l'altro, o della buca. Lo chiama chi ha in mano
## le due menti (WorldState, su commitment_resolved).
## Con `rng` la serata conta anche per i legami (Bonds.after_evening).
static func after_date(mind: NpcMind, entry: Dictionary, other: NpcMind, now: float, rng: RandomNumberGenerator = null) -> void:
	if not _showed_up(entry):
		return
	var came := false
	for e in other.agenda.entries:
		# stesso invito = stessa persona, stesso giorno (l'ora può essere slittata per uno dei due)
		if e.get("with", "") == String(mind.npc_id) and int(e["day"]) == int(entry["day"]):
			came = _showed_up(e)
	if came:
		_remember(mind, other.npc_id, &"kept_company", mind.npc_id, KEPT_COMPANY, now)
	else:
		_remember(mind, other.npc_id, &"stood_up", mind.npc_id, STOOD_UP, now)
	if rng != null:
		Bonds.after_evening(mind, other, came, rng)


static func _showed_up(entry: Dictionary) -> bool:
	return float(entry["done"]) >= float(entry["duration"]) * Agenda.MISSED_RATIO


## Tra `people`, quello a cui ha qualcosa da dire (l'intenzione più forte). &"" = nessuno.
static func wants_to_speak_to(mind: NpcMind, people: Array[StringName]) -> StringName:
	for i in mind.intentions.held:
		if (SPOKEN.has(i.kind) or i.kind == Intention.BE_WITH) and people.has(i.toward):
			return i.toward
	return &""


## Verso chi ha l'intenzione `kind` più forte, tra `people`. &"" = verso nessuno.
static func target(mind: NpcMind, kind: StringName, people: Array) -> StringName:
	for i in mind.intentions.of_kind(kind):
		if people.has(i.toward):
			return i.toward
	return &""


## Per F3: "fare pace con Rosa (Rosa ha insultato Ernesto), forza 62".
static func lines(mind: NpcMind, names: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	for i in mind.intentions.held:
		var m := mind.memory.find_by_key(i.reason) if i.reason != "" else null
		var why := "" if m == null else " (%s)" % MemoryText.describe(m, names)
		out.append("%s%s, forza %.0f" % [i.label(names), why, i.strength])
	return out


## Cosa vorrebbe adesso da `person`: {"kind", "strength", "reason"}, o {} se niente.
## Un rancore viene prima di un grazie: finché ce l'ha con lui non pensa a ricambiare.
static func _want(mind: NpcMind, person: StringName, day: int = 0) -> Dictionary:
	var p := mind.personality if mind.personality != null else Personality.new()
	var regard := mind.regard_for(person)
	var best := {}
	var hurt := _hurt_by_friend(mind, p, person)
	if hurt >= ACTIVE_GRUDGE:
		best = _made(Intention.MAKE_PEACE, hurt * STRENGTH_PER_GRUDGE, _worst_memory(mind, person))
	elif -regard >= -MindMemory.GRUDGE:
		best = _made(_grudge_kind(p, -regard, person != AgentState.PLAYER_ID and mind.intentions.is_tempted(person, day)), -regard * STRENGTH_PER_GRUDGE, _worst_memory(mind, person))
		if _jealous_confront(mind, person):
			best["kind"] = Intention.TELL_OFF  # il geloso va a dirglielo in faccia
		elif Loathing.dormant(mind, person):
			# un odio vecchio senza un torto nuovo: niente sfuriate dal nulla, lo porta
			# come sa (alle spalle o alla larga) e non gli riempie la testa
			if best["kind"] != Intention.SPITE:
				best["kind"] = Loathing.standing_kind(mind, person)
			best["strength"] = float(best["strength"]) * Loathing.STANDING_STRENGTH
		elif best["kind"] == Intention.TELL_OFF and Loathing.hides(mind, person):
			best["kind"] = Intention.BADMOUTH  # chi nasconde non lo dice in faccia
	elif p.morality >= FAIR_MORALITY and _own_wrong(mind, person) != null:
		best = _made(Intention.MAKE_PEACE, REMORSE_STRENGTH * lerpf(0.8, 1.2, p.morality / 100.0), _own_wrong(mind, person))
	elif Bonds.wants_to_court(mind, person) > 0.0:
		best = _made(Intention.COURT, Bonds.wants_to_court(mind, person), null)
	else:
		var good := _good_turn(mind, person)
		if good != null:
			var c := MindMemory.contribution(mind, good)
			best = _made(Intention.THANK, (MIN_STRENGTH + c * THANK_PER_POINT) * lerpf(0.8, 1.2, p.morality / 100.0), good)
		elif regard >= HELPS_FROM - CharacterTraits.help_ease(p).y and p.morality >= HELPS_MORALITY - CharacterTraits.help_ease(p).x and _trouble_of(mind, person) != null:
			best = _made(Intention.HELP, (HELP_STRENGTH + regard * 0.5) * lerpf(0.8, 1.2, p.morality / 100.0), _trouble_of(mind, person))
		elif regard >= FOND and not Childhood.is_child(mind):
			# chi sta con qualcuno ha sempre un po' voglia di vederlo
			var lonely := maxf(_loneliness(mind), COUPLE_LONGING if Bonds.kind(mind, person) == Bonds.Kind.COUPLE else 0.0)
			if lonely > 0.0:
				best = _made(Intention.BE_WITH, regard * lonely * lerpf(0.6, 1.6, p.sociability / 100.0), null)
	if best.is_empty() or best["strength"] < MIN_STRENGTH:
		return {}
	return best


static func _made(kind: StringName, strength: float, why: Memory) -> Dictionary:
	return {"kind": kind, "strength": clampf(strength, 0.0, 100.0), "reason": "" if why == null else why.key()}


## Quanto gli brucia quello che gli ha fatto uno a cui teneva (il giudizio fresco in
## negativo), se è il tipo che vuole ricucire: retto e non impulsivo. Conta anche se la
## stima non è crollata: è un amico arrabbiato, non un nemico. 0 = non è il caso.
static func _hurt_by_friend(mind: NpcMind, p: Personality, person: StringName) -> float:
	var rel: Relationship = mind.relationships.get(person)
	if rel == null or rel.baseline_affection < USED_TO_LIKE:
		return 0.0
	if p.morality < FAIR_MORALITY or p.impulsivity >= HOT_IMPULSIVITY:
		return 0.0
	return -MindMemory.fresh(mind, person)


## È un rivale in amore (Bonds.spouse_jealousy) e lui è geloso abbastanza da affrontarlo.
static func _jealous_confront(mind: NpcMind, person: StringName) -> bool:
	var rel: Relationship = mind.relationships.get(person)
	return rel != null and rel.has_tag(Bonds.TAG_RIVAL) and CharacterTraits.jealousy(mind.personality) >= CharacterTraits.JEALOUS_CONFRONT


## Come sfoga un rancore di questa misura, secondo il carattere.
static func _grudge_kind(p: Personality, grudge: float, tempted: bool = false) -> StringName:
	if grudge < ACTIVE_GRUDGE:
		return Intention.AVOID
	if p.impulsivity >= HOT_IMPULSIVITY:
		return Intention.TELL_OFF  # chi è impulsivo lo dice in faccia, non fa le cose di nascosto
	if tempted:
		return Intention.SPITE
	if p.sociability >= TALKER_SOCIABILITY and p.morality < FAIR_MORALITY:
		return Intention.BADMOUTH
	return Intention.AVOID


## Il guaio di `person` che conosce e ricorda ancora bene: è fermo con un obiettivo.
static func _trouble_of(mind: NpcMind, person: StringName) -> Memory:
	for m in mind.memory.about(person):
		if m.verb == &"stuck_on" and m.salience >= HELP_SALIENCE:
			return m
	return null


## Un torto che ha fatto lui a `person`, che ricorda ancora e di cui non si è scusato.
static func _own_wrong(mind: NpcMind, person: StringName) -> Memory:
	for m in mind.memory.about(mind.npc_id):
		if m.object == person and m.emotional_weight < 0.0 and not m.apologized \
				and m.salience >= REMORSE_SALIENCE and MindMemory.JUDGED.has(m.verb):
			return m
	return null


static func _remember(mind: NpcMind, subject: StringName, verb: StringName, object: StringName, weight: float, now: float) -> void:
	var m := Memory.new()
	m.id = StringName("%s_%s_%s_%d" % [subject, verb, object, int(now / 24.0) + 1])
	m.subject = subject
	m.verb = verb
	m.object = object
	m.game_time = now
	m.emotional_weight = weight
	mind.memory.add(m)


## Il bene più fresco che `person` gli ha fatto e che pesa ancora, o null.
static func _good_turn(mind: NpcMind, person: StringName) -> Memory:
	var best: Memory = null
	var most := THANK_MIN
	for m in mind.memory.about(person):
		if not THANK_VERBS.has(m.verb) or m.source != Memory.Source.SEEN:
			continue
		if THANK_VERBS[m.verb] and m.object != mind.npc_id:
			continue
		var c := MindMemory.contribution(mind, m)
		if c >= most:
			most = c
			best = m
	return best


static func _worst_memory(mind: NpcMind, person: StringName) -> Memory:
	var worst: Memory = null
	var lowest := 0.0
	for m in mind.memory.about(person):
		var c := MindMemory.contribution(mind, m)
		if c < lowest:
			lowest = c
			worst = m
	return worst


## 0..1: quanto gli manca la compagnia (0 sopra LONELY_BELOW).
static func _loneliness(mind: NpcMind) -> float:
	var social: Need = mind.needs.get(&"socialita")
	if social == null or social.value >= LONELY_BELOW:
		return 0.0
	return 1.0 - social.value / LONELY_BELOW


## Le persone su cui ha qualcosa da pensare: quelle con cui ha un rapporto o di cui
## ricorda qualcosa.
static func _known_people(mind: NpcMind) -> Array[StringName]:
	var people: Array[StringName] = []
	people.assign(mind.relationships.keys())
	for m in mind.memory.memories:
		if not people.has(m.subject):
			people.append(m.subject)
	people.erase(mind.npc_id)
	people.erase(LockRules.SOMEONE)
	return people

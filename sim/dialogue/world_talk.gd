class_name WorldTalk
extends RefCounted
## Il mondo nelle battute (logica pura, aiutante di DialogueSession come IntentTalk):
## raccoglie dalla simulazione i fatti di conversazione (TalkFact) che un abitante
## potrebbe dire al giocatore adesso, li ordina per importanza e fa dire il primo dopo
## il saluto. Un'arma addosso al giocatore viene prima di tutto e può chiudere il
## discorso (ArmedRules). Qui si decide COSA dire; le parole sono nel frasario
## (situazioni `mondo_*`, facoltative, con le battute di ripiego qui sotto).
## Vedi docs/schede/11_dialoghi.md, sezione 2.

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"mondo_arma_paura": "<<Metta|Metti>> via {arma}. Finché ce <<l'ha|l'hai>> in mano, io con <<lei|te>> non parlo.",
	&"mondo_arma_casa": "Con {arma} in mano, in casa mia? Fuori. Subito.",
	&"mondo_arma_freddo": "Prima cosa: {arma} va tenut((o|a)) bass((o|a)). Qui non siamo in guerra.",
	&"mondo_arma_addosso": "Vedo che gira con {arma}. Qui non usa.",
	&"mondo_attrezzo": "<<Va|Vai>> a lavorare, con {arma}? Era ora che qualcuno lo facesse.",
	&"mondo_impegno_ora": "Mi prende nel mezzo: {impegno}.",
	&"mondo_impegno_ritardo": "A quest'ora dovrei già essere altrove: {impegno}. Sono in ritardo.",
	&"mondo_impegno": "Ho poco tempo. Alle {ora} ho da fare: {impegno}.",
	&"mondo_nebbia": "Che nebbia, oggi. Non si vede il campanile.",
	&"mondo_sereno": "Bella giornata, almeno quello.",
	&"mondo_velato": "Cielo coperto. Cambia il tempo.",
	&"mondo_notte": "A quest'ora in giro? La gente per bene dorme.",
	&"mondo_evento": "<<Ha|Hai>> sentito? Pare che {voce}.",
	&"mondo_ricordo_bene": "E non mi scordo che {motivo}.",
	&"mondo_ricordo_male": "E non <<creda|credere>> che mi sia scordato che {motivo}.",
	&"mondo_ferito": "Ma <<lei è|sei>> ferito. <<Si sieda, si faccia|Siediti, fatti>> vedere da qualcuno.",
	&"mondo_malato": "<<Ha|Hai>> una faccia che non mi piace. <<Cos'ha|Cos'hai>> mangiato?",
	&"mondo_legame_coppia": "<<Lo sa|Lo sai>> che io e {chi} ci vediamo? Ormai lo sa tutto il paese.",
	&"mondo_legame_cotta": "Non <<lo dica|dirlo>> in giro, ma {chi}... be'. Mi fa un certo effetto.",
	&"dopo_non_si_sa": "[[<<Ha|Hai>> saputo? {quando} {cosa}. E non si sa chi è stato. Io la porta la tengo chiusa.|{quando} {cosa}, <<lo sa|lo sai>>? Nessuno ha visto chi. Qui non era mai successo.|Brutta storia: {quando} {cosa}. Finché non si sa chi è stato, io col buio non esco.]]",
	&"mondo_niente": "Niente di nuovo. Qui non succede mai niente.",
	&"mondo_lungo_visto": "<<Ha|Hai>> [[una faccia...|gli occhi di chi non ha dormito.|il bianco negli occhi.]] Stanotte <<era|eri>> nel bosco. L'<<ha|hai>> visto anche <<lei|tu>>, quello lungo. Non <<ci torni|tornarci>>.",
	&"mondo_lungo_avviso": "Per i boschi, di notte, non <<ci vada|andarci>>. Lassù c'è quello lungo: chiama con la voce dei <<suoi|tuoi>>. Quelli su al bosco vecchio, prima di diventare così, li ha chiamati lui.",
}
## Sotto questa importanza un fatto non vale la pena di dirlo da solo dopo il saluto.
const MIN_IMPORTANCE := 10.0
## I fatti di paese che si dicono a chiunque senza farsi pregare (li sanno tutti).
const PUBLIC: Array[StringName] = [&"rang_alone", &"rang_bell", &"goat_missing", &"goat_back", &"made_a_scene", &"treated", &"invites_all", &"calmed", &"together_with", &"broke_up_with", &"saw_zombie"]
## Un fatto di paese o un ricordo sul giocatore si commenta finché è di oggi o di ieri.
const FRESH_HOURS := 24.0
## Un impegno si nomina da queste ore prima.
const SOON_HOURS := 2.0
## Giudizio minimo (punti di stima) perché un ricordo sul giocatore venga fuori da solo.
const WORTH_SAYING := 3.0
## Chi è riservato apre bocca sul mondo solo da questa importanza in su.
const RESERVED_FROM := 30.0
## Sotto questa salute il giocatore si vede che è ferito.
## Dei suoi legami parla al massimo una volta ogni tanti giorni, e una cotta la confida
## solo a chi stima almeno così.
const BOND_EVERY_DAYS := 3
const CONFIDES_FROM := 25.0
const HURT_BELOW := 60.0
const NIGHT_FROM := 23.0
const NIGHT_TO := 5.0
## Il Lungo: chi ti incontra entro tante ore da quando l'hai visto te lo legge in faccia;
## l'avviso di non andare per boschi lo danno una volta sola, la sera.
const LUNGO_SEEN_HOURS := 16.0
const LUNGO_WARN_FROM := 17.0
const LUNGO_WARN_TO := 23.0
const LUNGO_WARN_KEY := "lungo_avviso"


## Tutti i fatti che `mind` potrebbe dire al giocatore adesso, dal più importante.
## Non cambia niente: serve anche a F3. Quelli già detti oggi restano fuori.
static func collect(mind: NpcMind, ctx: WorldContext, names: Dictionary = {}) -> Array[TalkFact]:
	var out: Array[TalkFact] = []
	var now := ctx.total_hours()
	_armed(out, mind, ctx)
	_events(out, mind, now, names)
	_about_player(out, mind, now)
	var past := OldMemories.talk_fact(mind, ctx, names)
	if past != null:
		out.append(past)
	_player_state(out, mind, ctx)
	_commitments(out, mind, ctx)
	_bonds(out, mind, ctx, names)
	_woods(out, mind, ctx)
	_sky(out, mind, ctx)
	# nelle ore dopo un'emergenza, chi non sa chi è stato ne parla (AlarmAftermath)
	var after := AlarmAftermath.talk_fact(mind, ctx)
	if after != null:
		out.append(after)
	var unsaid: Array[TalkFact] = []
	for f in out:
		if int(mind.told_player.get(f.key, 0)) != ctx.day:
			unsaid.append(f)
	unsaid.sort_custom(func(a: TalkFact, b: TalkFact) -> bool: return a.importance > b.importance)
	return unsaid


## Quello che l'abitante aggiunge al saluto perché sta succedendo davvero, o "".
## Lo dice una volta al giorno. Una voce di paese detta così il giocatore la impara.
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var floor_importance := RESERVED_FROM if CharacterTraits.is_reserved(s.mind.personality) else MIN_IMPORTANCE
	for f in collect(s.mind, ctx, s.names):
		if f.kind == &"arma" and f.situation != &"mondo_attrezzo":
			continue  # l'arma ha già avuto la sua battuta (armed_opening)
		if f.importance < floor_importance:
			break
		return _tell(s, f, ctx, rng)
	return ""


## "Novità in paese?": il fatto di paese più fresco che non gli ha ancora detto, o "".
static func news(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	for f in collect(s.mind, ctx, s.names):
		if f.kind == &"evento":
			return _tell(s, f, ctx, rng)
	return ""


## Il giocatore si presenta con un'arma addosso: la battuta che prende il posto del
## saluto (o "" se non c'è niente da dire), con gli effetti: sospetto, il ricordo
## "girava armato" una volta al giorno, e chi ha paura o se lo trova in casa armato
## chiude il discorso. `felt` della reazione lo mette DialogueSession.start().
static func armed_opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var already := int(mind.told_player.get(ArmedRules.TOLD_KEY, 0)) == ctx.day
	var seen := ArmedRules.confront(mind, ctx)
	if seen.is_empty():
		return ""
	if seen["leaves"]:
		s.over = true
	elif already:
		return ""  # gliel'ha già detto oggi: non lo ripete a ogni saluto
	if seen["first"]:
		s.remember(ArmedRules.VERB, seen["weight"])
	# gliel'ha appena detto in faccia: non lo ripete ad alta voce appena si gira
	mind.reaction_watch["armed_at"] = ctx.total_hours()
	s.armed_stance = seen["stance"]
	var situation: StringName = seen["situation"]
	return s.say_or(situation, ctx, rng, LINES[situation], {"arma": MemoryText.that(seen["item"].display_name)})


## Per F3: "direbbe: mondo_evento 42 · mondo_nebbia 16".
static func describe(mind: NpcMind, ctx: WorldContext) -> String:
	var parts: PackedStringArray = []
	for f: TalkFact in collect(mind, ctx).slice(0, 4):
		parts.append(f.describe())
	return " · ".join(parts)


# --- Le fonti -----------------------------------------------------------------

static func _armed(out: Array[TalkFact], mind: NpcMind, ctx: WorldContext) -> void:
	var home := ArmedRules.in_home_of(mind, ctx)
	var seen := ArmedRules.sight(ctx.player, home, ctx.hour)
	var threat: ArmedRules.Threat = seen["threat"]
	if threat == ArmedRules.Threat.NONE:
		return
	var values := {"arma": MemoryText.that(seen["item"].display_name)}
	if threat == ArmedRules.Threat.TOOL:
		out.append(TalkFact.make(&"arma", 12.0, &"mondo_attrezzo", "attrezzo", values))
	elif ArmedRules.stance(mind, AgentState.PLAYER_ID, threat, seen["drawn"], home) != ArmedRules.Stance.CALM:
		out.append(TalkFact.make(&"arma", 70.0 + 10.0 * threat, &"mondo_arma_freddo", "arma", values))


## I fatti di paese freschi che ricorda (la campana, la capra, la scenata in piazza).
static func _events(out: Array[TalkFact], mind: NpcMind, now: float, names: Dictionary) -> void:
	for m in mind.memory.memories:
		if not PUBLIC.has(m.verb) or now - m.game_time > FRESH_HOURS or m.subject == AgentState.PLAYER_ID:
			continue
		if m.subject == mind.npc_id or m.object == mind.npc_id:
			continue  # dei fatti suoi parla in prima persona (vedi _bonds), non come di una notizia
		var age := clampf(1.0 - (now - m.game_time) / FRESH_HOURS, 0.0, 1.0)
		var f := TalkFact.make(&"evento", 20.0 + absf(m.emotional_weight) * 0.5 * (0.5 + 0.5 * age), &"mondo_evento", "evento|" + m.key(), {"voce": MemoryText.describe(m, names)})
		f.memory = m
		out.append(f)


## Quello che il giocatore gli ha fatto di recente e che gli pesa, nel bene o nel male.
## Se ha già un'intenzione verso di lui (grazie, sfuriata) ci pensa IntentTalk; chi
## nasconde quando è ferito il male non lo dice.
static func _about_player(out: Array[TalkFact], mind: NpcMind, now: float) -> void:
	if mind.intentions.toward(AgentState.PLAYER_ID) != null:
		return
	for m in MindMemory.reasons(mind, AgentState.PLAYER_ID, 3):
		if m.subject != AgentState.PLAYER_ID or now - m.game_time > FRESH_HOURS or m.apologized:
			continue
		var worth := MindMemory.contribution(mind, m)
		if absf(worth) < WORTH_SAYING:
			continue
		var good := worth > 0.0
		if not good and (CharacterTraits.hides_hurt(mind.personality) or CharacterTraits.masks_feelings(mind.personality)):
			continue
		var why: String = IntentTalk.GOOD_TURNS.get(m.verb, IntentTalk.SOMETHING_GOOD) if good else GrudgeTalk.TO_YOUR_FACE.get(m.verb, GrudgeTalk.SOMETHING)
		out.append(TalkFact.make(&"ricordo", 35.0 + minf(absf(worth), 30.0), &"mondo_ricordo_bene" if good else &"mondo_ricordo_male", "ricordo|" + m.key(), {"motivo": why}))
		return


## Come sta il giocatore, se si vede: ferito, o con i sintomi di qualcosa che ha
## mangiato. Lo dice chi non ce l'ha con lui.
static func _player_state(out: Array[TalkFact], mind: NpcMind, ctx: WorldContext) -> void:
	if ctx.player == null or mind.regard_for(AgentState.PLAYER_ID) < MindMemory.GRUDGE:
		return
	var c := ctx.player.condition
	if c.health < HURT_BELOW:
		out.append(TalkFact.make(&"stato", 50.0, &"mondo_ferito", "ferito"))
	elif not c.active_effects(ctx.total_hours()).is_empty():
		out.append(TalkFact.make(&"stato", 45.0, &"mondo_malato", "malato"))


## L'impegno in corso, o quello che comincia tra poco.
static func _commitments(out: Array[TalkFact], mind: NpcMind, ctx: WorldContext) -> void:
	var now := ctx.total_hours()
	var due := mind.agenda.due(now)
	if not due.is_empty() and not _is_private(due):
		# chi è al suo posto di lavoro, o sta già facendo quella cosa in compagnia, non se
		# ne scusa: la bottegaia al banco serve, chi chiacchiera in piazza chiacchiera
		if _is_doing(mind, due) and (RoleRules.on_duty(mind, mind.role_place) or _is_social(mind)):
			return
		# "mi prende nel mezzo" lo dice solo chi lo sta facendo davvero; chi è ancora
		# altrove (Rosa a casa all'ora del servizio) dice che è in ritardo
		var situation := &"mondo_impegno_ora" if _is_doing(mind, due) else &"mondo_impegno_ritardo"
		out.append(TalkFact.make(&"impegno", 18.0 + 20.0 * float(due["importance"]), situation, "impegno|%s" % due["id"], {"impegno": LineGrammar.lower_label(String(due["label"]))}))
		return
	for e in mind.agenda.entries:
		var start := float(e["start"])
		if e["outcome"] == "PENDING" and start > now and start - now <= SOON_HOURS and not _is_private(e):
			out.append(TalkFact.make(&"impegno", 12.0 + 20.0 * float(e["importance"]), &"mondo_impegno", "impegno|%s" % e["id"], {"impegno": LineGrammar.lower_label(String(e["label"])), "ora": Agenda.clock(start)}))
			return


## Sta facendo adesso una delle azioni di quell'impegno, arrivato sul posto?
static func _is_doing(mind: NpcMind, entry: Dictionary) -> bool:
	return mind.current != null and ActionTalk.has_arrived(mind) and (entry.get("actions", []) as Array).has(String(mind.current.id))


## Impegni di cui non si parla: andare a letto, il bagno, i giri di Michele nel bosco.
const PRIVATE_ACTIONS := ["dormire", "gabinetto", "lavarsi", "bosco_notte"]


## Quello che sta facendo è stare con gli altri (piazza, osteria, carte): parlare con
## qualcuno ne fa parte, non lo interrompe.
static func _is_social(mind: NpcMind) -> bool:
	return mind.current != null and float(mind.current.satisfies.get(&"socialita", 0.0)) > 0.0

static func _is_private(entry: Dictionary) -> bool:
	for id: Variant in entry.get("actions", []):
		if PRIVATE_ACTIONS.has(String(id)):
			return true
	return false


## I suoi legami (Bonds): con chi sta lo dice volentieri, una volta ogni BOND_EVERY_DAYS;
## una cotta la confida solo a chi stima e se non è uno che maschera o riservato.
static func _bonds(out: Array[TalkFact], mind: NpcMind, ctx: WorldContext, names: Dictionary) -> void:
	var slot := floori(ctx.day / float(BOND_EVERY_DAYS))
	for id: StringName in mind.relationships:
		if id == AgentState.PLAYER_ID:
			continue
		var who := MemoryText.name_of(id, names)
		match Bonds.kind(mind, id):
			Bonds.Kind.COUPLE:
				if mind.family.get(id, &"") in Childhood.SPOUSES:
					continue  # marito e moglie da una vita non sono una notizia da dare
				out.append(TalkFact.make(&"legame", 15.0, &"mondo_legame_coppia", "coppia|%s|%d" % [id, slot], {"chi": who}))
			Bonds.Kind.CRUSH:
				if mind.regard_for(AgentState.PLAYER_ID) >= CONFIDES_FROM and not CharacterTraits.is_reserved(mind.personality) and not CharacterTraits.masks_feelings(mind.personality):
					out.append(TalkFact.make(&"legame", 13.0, &"mondo_legame_cotta", "cotta|%s|%d" % [id, slot], {"chi": who}))


## Il Lungo (StalkerRules): se l'hai visto da poco te lo leggono in faccia; se no, la
## sera, ognuno ti avverte una volta sola di non andare per boschi col buio (prima di
## tutto se ti ha già seguito senza che tu lo vedessi).
static func _woods(out: Array[TalkFact], mind: NpcMind, ctx: WorldContext) -> void:
	if ctx.stalker == null:
		return
	if StalkerRules.hours_since_seen(ctx.stalker, ctx.total_hours()) <= LUNGO_SEEN_HOURS:
		out.append(TalkFact.make(&"lungo", 55.0, &"mondo_lungo_visto", "lungo_visto"))
		return
	var h := fposmod(ctx.hour, 24.0)
	if h >= LUNGO_WARN_FROM and h < LUNGO_WARN_TO and not mind.told_player.has(LUNGO_WARN_KEY):
		out.append(TalkFact.make(&"lungo", 21.0 + (10.0 if ctx.stalker.nights > 0 else 0.0), &"mondo_lungo_avviso", LUNGO_WARN_KEY))


## Il tempo che fa, e l'ora se è notte fonda e l'abitante non è a casa sua.
static func _sky(out: Array[TalkFact], mind: NpcMind, ctx: WorldContext) -> void:
	var h := fposmod(ctx.hour, 24.0)
	if (h >= NIGHT_FROM or h < NIGHT_TO) and not ArmedRules.in_home_of(mind, ctx):
		out.append(TalkFact.make(&"notte", 24.0, &"mondo_notte", "notte"))
		return
	if h < 6.0 or h >= 20.0:
		return  # col buio del cielo non si parla
	match Weather.for_day(ctx.day):
		Weather.Kind.NEBBIOSO:
			out.append(TalkFact.make(&"meteo", 16.0, &"mondo_nebbia", "meteo"))
		Weather.Kind.SERENO:
			out.append(TalkFact.make(&"meteo", 11.0, &"mondo_sereno", "meteo"))
		_:
			out.append(TalkFact.make(&"meteo", 10.0, &"mondo_velato", "meteo"))


# --- Interni ------------------------------------------------------------------

## Dice il fatto: lo segna come detto oggi e, se è una voce, il giocatore la impara.
static func _tell(s: DialogueSession, f: TalkFact, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	s.mind.told_player[f.key] = ctx.day
	if f.memory != null and not s.knowledge.rumors.knows(f.memory.key()):
		s.knowledge.hear(f.memory.retold(s.mind.npc_id, 0.0, rng), ctx.total_hours())
	var fallback: String = LINES[f.situation] if LINES.has(f.situation) else OldMemories.LINES[f.situation]
	return s.say_or(f.situation, ctx, rng, fallback, f.values)

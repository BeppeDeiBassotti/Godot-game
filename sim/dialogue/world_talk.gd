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
	&"mondo_arma_paura": "Metta via {arma}. Finché ce l'ha in mano, io con lei non parlo.",
	&"mondo_arma_casa": "Con {arma} in mano, in casa mia? Fuori. Subito.",
	&"mondo_arma_freddo": "Prima cosa: {arma} la tenga bassa. Qui non siamo in guerra.",
	&"mondo_arma_addosso": "Vedo che gira con {arma}. Qui non usa.",
	&"mondo_attrezzo": "Va a lavorare, con {arma}? Era ora che qualcuno lo facesse.",
	&"mondo_impegno_ora": "Mi prende nel mezzo: {impegno}.",
	&"mondo_impegno": "Ho poco tempo: alle {ora} ho {impegno}.",
	&"mondo_nebbia": "Che nebbia, oggi. Non si vede il campanile.",
	&"mondo_sereno": "Bella giornata, almeno quello.",
	&"mondo_velato": "Cielo coperto. Cambia il tempo.",
	&"mondo_notte": "A quest'ora in giro? La gente per bene dorme.",
	&"mondo_evento": "Ha sentito? Pare che {voce}.",
	&"mondo_ricordo_bene": "E non mi scordo che {motivo}.",
	&"mondo_ricordo_male": "E non creda che mi sia scordato che {motivo}.",
	&"mondo_niente": "Niente di nuovo. Qui non succede mai niente.",
}
## Sotto questa importanza un fatto non vale la pena di dirlo da solo dopo il saluto.
const MIN_IMPORTANCE := 10.0
## I fatti di paese che si dicono a chiunque senza farsi pregare (li sanno tutti).
const PUBLIC: Array[StringName] = [&"rang_alone", &"goat_missing", &"goat_back", &"made_a_scene", &"treated", &"invites_all", &"calmed"]
## Un fatto di paese o un ricordo sul giocatore si commenta finché è di oggi o di ieri.
const FRESH_HOURS := 24.0
## Un impegno si nomina da queste ore prima.
const SOON_HOURS := 2.0
## Giudizio minimo (punti di stima) perché un ricordo sul giocatore venga fuori da solo.
const WORTH_SAYING := 3.0
## Chi è riservato apre bocca sul mondo solo da questa importanza in su.
const RESERVED_FROM := 30.0
const NIGHT_FROM := 23.0
const NIGHT_TO := 5.0


## Tutti i fatti che `mind` potrebbe dire al giocatore adesso, dal più importante.
## Non cambia niente: serve anche a F3. Quelli già detti oggi restano fuori.
static func collect(mind: NpcMind, ctx: WorldContext, names: Dictionary = {}) -> Array[TalkFact]:
	var out: Array[TalkFact] = []
	var now := ctx.total_hours()
	_armed(out, mind, ctx)
	_events(out, mind, now, names)
	_about_player(out, mind, now)
	_commitments(out, mind, ctx)
	_sky(out, mind, ctx)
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
	var home := _in_home_of(mind, ctx)
	var seen := ArmedRules.sight(ctx.player, home, ctx.hour)
	var threat: ArmedRules.Threat = seen["threat"]
	var drawn: bool = seen["drawn"]
	var stance := ArmedRules.stance(mind, AgentState.PLAYER_ID, threat, drawn, home)
	if stance == ArmedRules.Stance.CALM:
		return ""
	var situation := &"mondo_arma_freddo"
	if not drawn:
		situation = &"mondo_arma_addosso"
	elif home:
		situation = &"mondo_arma_casa"
	elif stance == ArmedRules.Stance.AFRAID:
		situation = &"mondo_arma_paura"
	if drawn and (home or stance == ArmedRules.Stance.AFRAID):
		s.over = true
	elif int(mind.told_player.get("arma", 0)) == ctx.day:
		return ""  # gliel'ha già detto oggi: non lo ripete a ogni saluto
	if int(mind.told_player.get("arma", 0)) != ctx.day:
		var scale := 1.0 if drawn else 0.5
		mind.relationship_with(AgentState.PLAYER_ID).add_suspicion(float(ArmedRules.SUSPICION[threat]) * scale)
		s.remember(ArmedRules.VERB, float(ArmedRules.WEIGHT[threat]) * scale)
	mind.told_player["arma"] = ctx.day
	s.armed_stance = stance
	return s.say_or(situation, ctx, rng, LINES[situation], {"arma": MemoryText.that(seen["item"].display_name)})


## Per F3: "direbbe: mondo_evento 42 · mondo_nebbia 16".
static func describe(mind: NpcMind, ctx: WorldContext) -> String:
	var parts: PackedStringArray = []
	for f: TalkFact in collect(mind, ctx).slice(0, 4):
		parts.append(f.describe())
	return " · ".join(parts)


# --- Le fonti -----------------------------------------------------------------

static func _armed(out: Array[TalkFact], mind: NpcMind, ctx: WorldContext) -> void:
	var home := _in_home_of(mind, ctx)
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


## L'impegno in corso, o quello che comincia tra poco.
static func _commitments(out: Array[TalkFact], mind: NpcMind, ctx: WorldContext) -> void:
	var now := ctx.total_hours()
	var due := mind.agenda.due(now)
	if not due.is_empty():
		out.append(TalkFact.make(&"impegno", 18.0 + 20.0 * float(due["importance"]), &"mondo_impegno_ora", "impegno|%s" % due["id"], {"impegno": String(due["label"]).to_lower()}))
		return
	for e in mind.agenda.entries:
		var start := float(e["start"])
		if e["outcome"] == "PENDING" and start > now and start - now <= SOON_HOURS:
			out.append(TalkFact.make(&"impegno", 12.0 + 20.0 * float(e["importance"]), &"mondo_impegno", "impegno|%s" % e["id"], {"impegno": String(e["label"]).to_lower(), "ora": Agenda.clock(start)}))
			return


## Il tempo che fa, e l'ora se è notte fonda e l'abitante non è a casa sua.
static func _sky(out: Array[TalkFact], mind: NpcMind, ctx: WorldContext) -> void:
	var h := fposmod(ctx.hour, 24.0)
	if (h >= NIGHT_FROM or h < NIGHT_TO) and not _in_home_of(mind, ctx):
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
		s.knowledge.hear(f.memory.retold(s.mind.npc_id, 0.0, rng))
	return s.say_or(f.situation, ctx, rng, LINES[f.situation], f.values)


## Vero se il giocatore e l'abitante sono in un luogo che è dell'abitante (casa sua).
static func _in_home_of(mind: NpcMind, ctx: WorldContext) -> bool:
	var place: PlaceInfo = ctx.places.get(ctx.player_place)
	return place != null and place.owner_id == mind.npc_id and ctx.place_of(mind.npc_id) == ctx.player_place

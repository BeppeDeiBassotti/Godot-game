class_name ChallengeTalk
extends RefCounted
## La sfida nel dialogo con il giocatore (aiutante di DialogueSession come IntentTalk):
## se il giocatore ha addosso una cosa d'altri, l'NPC gliene chiede conto prima di ogni
## altro discorso, e finché non ha una risposta le righe sono solo le mosse di Challenge.
## Le regole stanno in Challenge; qui ci sono le righe del giocatore e i passaggi di mano.
## Vedi docs/schede/11_dialoghi.md, sezione 2c.

## Le righe del giocatore per ogni mossa; [a chi non è il padrone, al padrone].
const LABELS := {
	Challenge.Move.REFUSE: ["Non sono affari suoi.", "Non sono affari suoi."],
	Challenge.Move.FOUND: ["L'ho trovato per terra.", "L'ho trovato per terra."],
	Challenge.Move.GIVEN: ["Me l'ha dato {padrone}.", ""],
	Challenge.Move.MINE: ["È mio.", "Si sbaglia: è mio."],
	Challenge.Move.RETURN: ["Lo riporto a {padrone}.", "Tenga, è suo."],
}


## L'NPC chiede conto di quello che vede addosso al giocatore (in mano o alla cintura),
## o "" se non ha niente da chiedere. Da qui in poi `s.challenge` è la sfida in corso.
static func opening(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var item := Challenge.spotted(ctx.player, true)
	if not Challenge.wants_to_ask(s.mind, AgentState.PLAYER_ID, item, ctx.day):
		return ""
	s.challenge = Challenge.ask(s.mind, item, ctx.day)
	var situation := Challenge.opening_situation(s.mind, item)
	return s.say_or(situation, ctx, rng, Challenge.LINES[situation], _values(s))


## Le righe del giocatore finché la sfida è aperta. Dopo "dove? quando?" le righe sono
## i particolari della storia che ha raccontato (details()), non più le altre storie.
static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var owns := _owns(s)
	var story := int(s.challenge.get("story", -1))
	var probing := bool(s.challenge.get("probed", false)) and Challenge.CREDIBLE.has(story) and not bool(s.challenge.get("wants_back", false))
	if probing:
		out.append_array(details(s, story))
	for move: int in s.challenge.get("moves", []):
		if probing and Challenge.CREDIBLE.has(move):
			continue
		var label: String = LABELS[move][1 if owns else 0]
		var o := DialogueOption.make(DialogueOption.Kind.CHALLENGE, label.format(_values(s)))
		o.move = move
		out.append(o)
	return out


## I particolari tra cui scegliere per la storia `story`: frasi fatte con i posti e le
## ore del mondo, lette dallo stesso lettore delle risposte scritte a mano (così una
## riga scelta e una frase battuta valgono uguale).
static func details(s: DialogueSession, story: int) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var owner: String = _values(s)["padrone"]
	var elsewhere: Array[String] = []
	for id: StringName in s.askable_places:
		if id != s.here and AskAbout.PLACES.has(id) and not ClaimJudge.WILD.has(id):
			elsewhere.append(String(AskAbout.PLACES[id][1]))
	while elsewhere.size() < 2:
		elsewhere.append(["in piazza", "all'osteria"][elsewhere.size()])
	var morning := s.lexicon.hour < 11.0
	var recent := "ieri sera" if morning else "stamattina"
	var older := "ieri" if morning else "ieri sera"
	var sentences: Array[String] = []
	match story:
		Challenge.Move.FOUND:
			sentences = [
				"Qui, poco fa. Era per terra.",
				"%s, %s. Era per terra." % [_cap(elsewhere[0]), recent],
				"%s, %s. Era per terra." % [_cap(elsewhere[1]), older],
			]
		Challenge.Move.GIVEN:
			sentences = [
				"Me l'ha dato %s %s, a casa sua." % [owner, older],
				"Me l'ha dato %s %s, %s." % [owner, recent, elsewhere[0]],
				"Me l'ha dato %s tre giorni fa, %s." % [owner, elsewhere[1]],
			]
		Challenge.Move.MINE:
			sentences = ["L'ho comprato anni fa, lontano da qui.", "È di famiglia: ce l'ho da sempre."]
	sentences.append("Non ricordo di preciso.")
	for text: String in sentences:
		var o := DialogueOption.make(DialogueOption.Kind.CHALLENGE, text)
		o.move = story
		o.claim = read(s, text)
		o.claim.move = story
		out.append(o)
	return out


## Legge una frase con il lettore della conversazione (DialogueSession.reader).
## "Qui" diventa il posto dove si sta parlando.
static func read(s: DialogueSession, text: String) -> Claim:
	s.lexicon.owner = (s.challenge["item"] as ItemInstance).owner_id if not s.challenge.is_empty() else &""
	var claim := s.reader.read(text, s.lexicon)
	if claim == null:
		claim = Claim.new()
	claim.text = text
	if claim.place == &"qui":
		claim.place = s.here
	return claim


## Il giocatore sceglie una riga.
static func answer(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	return _resolve(s, o.move, o.claim if o.claim != null else Claim.make(o.move), ctx, rng)


## Il giocatore risponde con parole sue. Quello che il lettore non capisce l'NPC se lo
## fa ripetere una volta; la seconda lo prende per un rifiuto. Dopo "dove? quando?"
## bastano i particolari: la storia è quella di prima.
static func answer_text(s: DialogueSession, text: String, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var claim := read(s, text)
	s.last_claim = claim
	var story := int(s.challenge.get("story", -1))
	if claim.move < 0 and Challenge.CREDIBLE.has(story) and (claim.has_where() or claim.has_when() or claim.forgot):
		claim.move = story
	if claim.move < 0:
		s.challenge["confused"] = int(s.challenge.get("confused", 0)) + 1
		if int(s.challenge["confused"]) < 2:
			return s.say_or(&"sfida_non_capisce", ctx, rng, ClaimJudge.LINES[&"sfida_non_capisce"], _values(s))
		claim.move = Challenge.Move.REFUSE
	return _resolve(s, claim.move, claim, ctx, rng)


## L'NPC la prende secondo Challenge.resolve(). Se rende l'oggetto al padrone passa di
## mano qui; i ricordi vanno in s.pending_facts. Se la storia non regge per un motivo
## preciso (ClaimJudge), lo dice prima della battuta dell'esito.
static func _resolve(s: DialogueSession, move: int, claim: Claim, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var item: ItemInstance = s.challenge["item"]
	var values := _values(s)
	var res := Challenge.resolve(s.mind, AgentState.PLAYER_ID, s.challenge, move as Challenge.Move, rng, claim, ctx, s.names)
	for f: Dictionary in res["facts"]:
		s.remember(f["verb"], f["weight"], item.owner_id)
	if res["give_back"]:
		var from: Inventory = s.player_inventory if s.player_inventory != null else (ctx.player.inventory if ctx.player != null else null)
		if ctx.player != null and ctx.player.worn != null and ctx.player.worn.has(item):
			from = ctx.player.worn  # se lo toglie di dosso e glielo rende
		if from != null and s.mind.agent.inventory != null:
			Inventory.transfer(item, from, s.mind.agent.inventory, AgentState.PLAYER_ID, ctx.total_hours())
	if not res["again"]:
		s.challenge = {}
	if res["closes"]:
		s.over = true
	var line := ""
	var why: StringName = res["why"]
	if why != &"":
		var why_values := values.merged(res["why_values"], true)
		line = s.say_or(why, ctx, rng, ClaimJudge.LINES[why], why_values) + " "
	var situation: StringName = res["situation"]
	return line + s.say_or(situation, ctx, rng, Challenge.LINES[situation], values)


static func _cap(text: String) -> String:
	return text.left(1).to_upper() + text.substr(1)


## Fuori dal dialogo: l'NPC vede (Awareness) il giocatore, nello stesso luogo, con in
## mano una cosa d'altri di cui chiederebbe conto, e non ci ha appena provato. Il corpo
## (NpcApproach) gli va incontro come per le intenzioni.
static func wants_to_approach(mind: NpcMind, ctx: WorldContext, npc_place: StringName) -> bool:
	if ctx.player == null or ctx.total_hours() < mind.intentions.next_approach:
		return false
	if npc_place == &"" or npc_place != ctx.player_place or PlayerTalk.is_busy(mind):
		return false
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected:
		return false
	return Challenge.wants_to_ask(mind, AgentState.PLAYER_ID, Challenge.spotted(ctx.player), ctx.day)


static func _owns(s: DialogueSession) -> bool:
	return (s.challenge["item"] as ItemInstance).owner_id == s.mind.npc_id


static func _values(s: DialogueSession) -> Dictionary:
	var item: ItemInstance = s.challenge["item"]
	return {"oggetto": MemoryText.that(item.display_name), "padrone": MemoryText.name_of(item.owner_id, s.names), Challenge.LISTENER: Challenge.LISTENER_PLAYER}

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


## Le righe del giocatore finché la sfida è aperta.
static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var owns := _owns(s)
	for move: int in s.challenge.get("moves", []):
		var label: String = LABELS[move][1 if owns else 0]
		var o := DialogueOption.make(DialogueOption.Kind.CHALLENGE, label.format(_values(s)))
		o.move = move
		out.append(o)
	return out


## Il giocatore risponde: l'NPC la prende secondo Challenge.resolve(). Se rende
## l'oggetto al padrone passa di mano qui; i ricordi vanno in s.pending_facts.
static func answer(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var item: ItemInstance = s.challenge["item"]
	var values := _values(s)
	var res := Challenge.resolve(s.mind, AgentState.PLAYER_ID, s.challenge, o.move as Challenge.Move, rng)
	for f: Dictionary in res["facts"]:
		s.remember(f["verb"], f["weight"], item.owner_id)
	if res["give_back"]:
		var from: Inventory = s.player_inventory if s.player_inventory != null else (ctx.player.inventory if ctx.player != null else null)
		if from != null and s.mind.agent.inventory != null:
			Inventory.transfer(item, from, s.mind.agent.inventory, AgentState.PLAYER_ID, ctx.total_hours())
	if not res["again"]:
		s.challenge = {}
	if res["closes"]:
		s.over = true
	var situation: StringName = res["situation"]
	return s.say_or(situation, ctx, rng, Challenge.LINES[situation], values)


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

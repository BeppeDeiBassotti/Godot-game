class_name RelapseTalk
extends RefCounted
## La ricaduta nel dialogo (Relapse). Tre cose:
## - "Offri: vino" a chi aveva smesso: non decide OfferTalk ma quanto cede oggi
##   (Relapse.yield_chance), con la percentuale a destra della riga;
## - a chi ha ripreso, quando il giocatore lo sa: "Basta bere." e, se il giocatore sa
##   del bambino, "Pensa a Nino.", che è la leva più forte;
## - alla moglie che non lo sa ancora: "Gigi ha ripreso a bere."
## Logica pura: le battute passano da say_or con il ripiego in Relapse.LINES.

const STOP := &"basta"
const CHILD := &"bambino"
const TELL_SPOUSE := &"dillo"
## Chiave in NpcMind.told_player: il giorno dell'ultima volta che gliel'ha detto.
const TOLD_KEY := "ricaduta"

## "Basta bere.": base, quanto conta la stima, quanto toglie ogni gradino in più, e
## quanto toglie essere quello che gliel'ha rimesso in mano.
const STOP_BASE := 0.3
const STOP_REGARD := 0.3
const STOP_PER_STAGE := 0.08
const STOP_GUILTY := 0.2
## Nominare il bambino.
const CHILD_BONUS := 0.45
## Affetto: l'ha tirato fuori; ha avvisato la moglie.
const HELPED_AFFECTION := 6.0
const WARNED_AFFECTION := 4.0
## Umore di chi si sente fare la predica e non smette.
const PREACHED_MOOD := -3.0


## Le righe da mettere nell'elenco principale.
static func root_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var mind := s.mind
	# "Offri: vino" a chi aveva smesso sta qui in alto, non in fondo con le altre offerte
	if Relapse.is_recovering(mind.npc_id):
		out.append_array(OfferTalk.root_options(s).filter(func(o: DialogueOption) -> bool: return is_guarded(s, o)))
	if Relapse.is_recovering(mind.npc_id) and Relapse.wants_drink(mind) and player_knows(mind) \
			and int(mind.told_player.get(TOLD_KEY, 0)) != _day(s):
		out.append(_row(STOP, "Basta bere.", mind.npc_id))
		var child := StringName(Relapse.info(mind.npc_id)["child"])
		if _knows_secret(s, mind.npc_id):
			out.append(_row(CHILD, "Pensa a %s." % MemoryText.name_of(child, s.names), mind.npc_id))
	if s.quest_ctx == null:
		return out
	for id: StringName in Relapse.RECOVERING:
		if StringName(Relapse.info(id)["spouse"]) != mind.npc_id:
			continue
		var other: NpcMind = s.quest_ctx.minds.get(id)
		if other != null and not other.is_dead() and Relapse.stage(other) != Relapse.Stage.CLEAN \
				and not Relapse.knows(other, mind.npc_id) and player_knows(other):
			out.append(_row(TELL_SPOUSE, "%s ha ripreso a bere." % MemoryText.name_of(id, s.names), id))
	return out


## La riga "Offri…" `o` è per una cosa da cui l'abitante si tiene lontano.
static func is_guarded(s: DialogueSession, o: DialogueOption) -> bool:
	return o.item != null and Relapse.guards(s.mind, o.item.item_id)


## Il giocatore lo sa: gliel'ha dato lui il primo bicchiere, o ormai si vede.
static func player_knows(mind: NpcMind) -> bool:
	return Relapse.made_by(mind) == AgentState.PLAYER_ID or Relapse.stage(mind) >= Relapse.Stage.VISIBLE


## Quanto è probabile che "Basta bere." (o "Pensa a Nino.") lo convinca, 0..1.
static func stop_chance(s: DialogueSession, o: DialogueOption) -> float:
	var mind := s.mind
	var v := STOP_BASE + STOP_REGARD * clampf(mind.regard_for(AgentState.PLAYER_ID) / 100.0, -1.0, 1.0)
	v -= STOP_PER_STAGE * float(Relapse.stage(mind) - Relapse.Stage.HIDDEN)
	if o.act == CHILD:
		v += CHILD_BONUS
	elif Relapse.made_by(mind) == AgentState.PLAYER_ID:
		v -= STOP_GUILTY
	return clampf(v, 0.0, 1.0)


static func stop_factors(s: DialogueSession, o: DialogueOption) -> PackedStringArray:
	var out := PackedStringArray()
	var mind := s.mind
	if o.act == CHILD:
		out.append("Per il bambino farebbe tutto")
	elif Relapse.made_by(mind) == AgentState.PLAYER_ID:
		out.append("Gliel'hai messo in mano tu")
	if Relapse.stage(mind) >= Relapse.Stage.HEAVY:
		out.append("È andato troppo in là")
	if mind.regard_for(AgentState.PLAYER_ID) >= Persuasion.LIKES:
		out.append("Ti stima")
	return out


## Il giocatore offre da bere a chi aveva smesso (da OfferTalk.choose, che ha già
## segnato l'offerta di oggi). Restituisce la battuta.
static func offered(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var now := ctx.total_hours()
	var item := o.item
	var before := Relapse.stage(mind)
	var was_quitting := Relapse.is_quitting(mind)  # on_drink lo azzera: va letto prima
	var chance := Relapse.yield_chance(mind, AgentState.PLAYER_ID, ctx.weekday())
	if not Persuasion.grants(chance, mind.npc_id, ctx):
		Relapse.refused(mind)
		var no := &"offerta_ex_no"
		if Relapse.is_quitting(mind):
			no = &"offerta_ex_giurato" if bool(Relapse.state(mind)["firm"]) else &"offerta_ex_smette"
		return s.say_or(no, ctx, rng, Relapse.LINES[no])
	Inventory.transfer(item, s.player_inventory, mind.agent.inventory, mind.npc_id, now)
	Inventory.consume(item, mind.agent.inventory, mind.npc_id, now)
	SubstanceRules.take(mind.agent.condition, item.item_id, now)
	Relapse.on_drink(mind, item.item_id, AgentState.PLAYER_ID, ctx.day)
	s.remember(&"shared_substance", OfferTalk.SHARED_WEIGHT)
	PlayerTalk.gain_affection(mind, OfferTalk.AFFECTION, now, &"offerta")
	var yes := &"offerta_ex_si" if before == Relapse.Stage.CLEAN or was_quitting else &"offerta_ex_ancora"
	return s.say_or(yes, ctx, rng, Relapse.LINES[yes])


## Una delle righe di root_options.
static func choose(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var now := ctx.total_hours()
	if o.act == TELL_SPOUSE:
		var other: NpcMind = ctx.minds.get(o.person)
		if other != null and Relapse.caught_by_spouse(other, mind, ctx.day, now):
			PlayerTalk.gain_affection(mind, WARNED_AFFECTION, now, &"ricaduta")
		return s.say_or(&"ricaduta_detto_moglie", ctx, rng, Relapse.LINES[&"ricaduta_detto_moglie"])
	mind.told_player[TOLD_KEY] = ctx.day
	if Persuasion.passes(stop_chance(s, o), mind.npc_id, Persuasion.Kind.CONVINCE, ctx):
		Relapse.quit(mind, ctx.day, o.act == CHILD)
		PlayerTalk.gain_affection(mind, HELPED_AFFECTION, now, &"ricaduta")
		var yes := &"ricaduta_bambino_si" if o.act == CHILD else &"ricaduta_basta_si"
		return s.say_or(yes, ctx, rng, Relapse.LINES[yes])
	mind.agent.add_mood(PREACHED_MOOD)
	var no := &"ricaduta_basta_colpa" if o.act == STOP and Relapse.made_by(mind) == AgentState.PLAYER_ID else &"ricaduta_basta_no"
	return s.say_or(no, ctx, rng, Relapse.LINES[no])


static func _row(act: StringName, label: String, person: StringName) -> DialogueOption:
	var o := DialogueOption.make(DialogueOption.Kind.RELAPSE, label)
	o.act = act
	o.person = person
	return o


## Il giocatore sa il segreto che lega `id` al bambino.
static func _knows_secret(s: DialogueSession, id: StringName) -> bool:
	if s.knowledge == null:
		return false
	var wanted := StringName(Relapse.info(id)["secret"])
	for secret in s.knowledge.secrets_catalog().of(id):
		if secret.id == wanted:
			return SecretRules.level(s.knowledge, secret) >= SecretRules.Level.KNOWS
	return false


## Il giorno di gioco: dal contesto della conversazione, se c'è (come OfferTalk).
static func _day(s: DialogueSession) -> int:
	if s.quest_ctx != null:
		return s.quest_ctx.day
	return int(floor(maxf(s.mind.agent.condition.last_update(), 0.0) / 24.0)) + 1

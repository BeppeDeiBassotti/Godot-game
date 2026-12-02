class_name PassingTalk
extends RefCounted
## Le battute al passaggio (regole pure): cosa dice un abitante quando il giocatore gli
## passa vicino senza parlargli. Un saluto secondo la stima, "ancora lei?" se ce l'ha
## con lui, un commento su quello che fa (corre, cammina piegato, gira di notte).
## Il corpo (NpcVoice) misura la distanza e chiama remark(); qui si decide solo cosa
## dire e ogni quanto. Situazioni facoltative `passa_*` con ripiego in LINES.
## Vedi docs/schede/11_dialoghi.md, sezione 5.

## Cosa sta facendo il giocatore, visto dal corpo.
const RUNNING := &"corre"
const CROUCHING := &"accovacciato"
## Ore di gioco tra una battuta al passaggio e la successiva, per abitante.
const EVERY_HOURS := 2.0
## Dopo una conversazione vera non lo risaluta per queste ore.
const AFTER_TALK_HOURS := 1.0
## Da questa stima lo saluta da amico.
const FRIEND := 30.0
## Da questa socievolezza saluta anche uno che conosce appena.
const GREETS_FROM := 50.0
const SNEAK_SUSPICION := 2.0

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"passa_saluto": "<<Buongiorno|Ciao>>.",
	&"passa_amico": "Oh, <<guardi|guarda>> chi si vede!",
	&"passa_rancore": "Ancora <<Lei|tu>>.",
	&"passa_corsa": "Dove <<corre|corri>>, che non c'è fretta?",
	&"passa_accovacciato": "E <<Lei|tu>> cosa <<fa|fai>> lì piegato?",
	&"passa_notte": "A quest'ora in giro?",
	&"passa_saluto_nome": "<<Buongiorno|Ciao>>, {tuo_nome}.",
	&"passa_amico_nome": "Oh, {tuo_nome}!",
}
## Il saluto per nome di chi sa come si chiama il giocatore (PlayerNames).
const BY_NAME := {&"passa_saluto": &"passa_saluto_nome", &"passa_amico": &"passa_amico_nome"}


## Vero se è passato abbastanza dall'ultima battuta (controllo che non costa niente,
## da fare prima di costruire il contesto).
static func is_due(mind: NpcMind, now: float) -> bool:
	if now - float(mind.reaction_watch.get("passed_at", -INF)) < EVERY_HOURS:
		return false
	return mind.last_player_talk < 0.0 or now - mind.last_player_talk >= AFTER_TALK_HOURS


## Il giocatore gli passa vicino facendo `doing` (&"" = cammina). Restituisce
## {"situation", "values"} se ha qualcosa da dire, {} se sta zitto. In ogni caso
## segna l'incontro: ci riprova dopo EVERY_HOURS.
static func remark(mind: NpcMind, ctx: WorldContext, doing: StringName = &"") -> Dictionary:
	var now := ctx.total_hours()
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected or not is_due(mind, now):
		return {}
	if mind.is_asleep() or mind.is_knocked_out() or PlayerTalk.is_busy(mind):
		return {}
	# con chi è ostile o con un'arma addosso parlano altre regole (Hostility, ArmedRules)
	if Hostility.rank(mind.hostility_toward(AgentState.PLAYER_ID)) >= Hostility.rank(Hostility.Level.WARNING):
		return {}
	if ctx.player != null:
		var seen := ArmedRules.sight(ctx.player, ArmedRules.in_home_of(mind, ctx), ctx.hour)
		if int(seen["threat"]) > ArmedRules.Threat.TOOL:
			return {}
	mind.reaction_watch["passed_at"] = now
	var situation := pick(mind, ctx, doing)
	if situation == &"":
		return {}
	if situation == &"passa_accovacciato":
		mind.relationship_with(AgentState.PLAYER_ID).add_suspicion(SNEAK_SUSPICION)
	var values := {Challenge.LISTENER: Challenge.LISTENER_PLAYER}
	if BY_NAME.has(situation) and mind.player_alias.trusts_name():
		situation = BY_NAME[situation]
		values["tuo_nome"] = mind.player_alias.name
	return {"situation": situation, "values": values}


## Quale battuta, dalla più urgente: quello che fa di strano, il rancore, il saluto.
## Un riservato apre bocca solo per le prime due.
static func pick(mind: NpcMind, ctx: WorldContext, doing: StringName) -> StringName:
	var regard := mind.regard_for(AgentState.PLAYER_ID)
	var reserved := CharacterTraits.is_reserved(mind.personality)
	if doing == CROUCHING and regard < FRIEND:
		return &"passa_accovacciato"
	if regard < MindMemory.GRUDGE:
		return &"passa_rancore"
	var h := fposmod(ctx.hour, 24.0)
	if (h >= WorldTalk.NIGHT_FROM or h < WorldTalk.NIGHT_TO) and not ArmedRules.in_home_of(mind, ctx):
		return &"passa_notte"
	if reserved:
		return &""
	if doing == RUNNING:
		return &"passa_corsa"
	if regard >= FRIEND:
		return &"passa_amico"
	if mind.personality.sociability >= GREETS_FROM:
		return &"passa_saluto"
	return &""

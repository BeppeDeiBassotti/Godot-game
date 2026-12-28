class_name ArmedRules
extends RefCounted
## Cosa vuol dire, per un abitante, vedere qualcuno con un'arma in mano (logica pura).
## Conta quello che si vede: gli oggetti impugnati e, un gradino sotto, le armi vere
## portate alla cintura (i posti della barra rapida). Quello che sta solo nello zaino non
## si vede.
## Un attrezzo (pala, martello) è un'arma solo nel posto sbagliato: in casa d'altri o
## di notte. Chi ha fegato lo dice a muso duro, chi ne ha poco non parla finché
## l'arma è lì; a un amico si perdona il coltello, non la pistola.
## Vedi docs/schede/11_dialoghi.md, sezione 2.

enum Threat { NONE, TOOL, BLADE, GUN }
enum Stance { CALM, WARY, AFRAID }

const TAG_WEAPON := &"arma"
const TAG_GUN := &"arma_da_fuoco"
const TAG_TOOL := &"attrezzo"
## Di notte un attrezzo in mano non è più un attrezzo.
const NIGHT_FROM := 21.0
const NIGHT_TO := 6.0
## Da questa stima in su un'arma bianca in mano a quella persona non fa paura.
const TRUSTED := 30.0
## Sospetto che sale quando se la trova davanti armata, per minaccia.
const SUSPICION := {Threat.BLADE: 6.0, Threat.GUN: 15.0}
## Peso del ricordo "girava armato" (verbo `came_armed`).
const WEIGHT := {Threat.BLADE: -8.0, Threat.GUN: -20.0}
const VERB := &"came_armed"
## Ore di gioco prima che, vedendolo ancora armato, glielo ridica ad alta voce.
const NOTICE_EVERY_HOURS := 3.0
## Chiave in NpcMind.told_player: il giorno in cui ha già preso nota dell'arma.
const TOLD_KEY := "arma"
## Un'arma nella barra rapida si vede? No (13/12/2026): sul corpo del giocatore non c'è
## niente da vedere, e Giulia sgridava per un fucile che stava solo nell'inventario.
## Conta solo quello che uno ha in mano. Tornerà vero quando le armi alla cintura o a
## tracolla si vedranno addosso.
const BELT_SHOWS := false


## Quanto è un'arma questo tipo di oggetto, da solo.
static func threat_of(def: ItemDefinition) -> Threat:
	if def == null or not def.has_tag(TAG_WEAPON):
		return Threat.NONE
	if def.has_tag(TAG_GUN):
		return Threat.GUN
	if def.has_tag(TAG_TOOL):
		return Threat.TOOL
	return Threat.BLADE


## L'oggetto più minaccioso che `agent` ha in mano, o null.
static func carried(agent: AgentState) -> ItemInstance:
	if agent == null:
		return null
	var worst: ItemInstance = null
	for slot: StringName in [AgentState.SLOT_MAIN, AgentState.SLOT_OFF]:
		var item := agent.equipped_in(slot)
		if item != null and threat_of(item.definition) > (threat_of(worst.definition) if worst != null else Threat.NONE):
			worst = item
	return worst


## L'arma vera (da fuoco o bianca) più minacciosa che `agent` porta alla cintura senza
## averla in mano, o null. Un attrezzo alla cintura è solo un attrezzo.
static func worn(agent: AgentState) -> ItemInstance:
	if not BELT_SHOWS or agent == null or agent.hotbar == null:
		return null
	var worst: ItemInstance = null
	for item in agent.hotbar.slots:
		if item == null or agent.slot_of(item) != &"" or threat_of(item.definition) < Threat.BLADE:
			continue
		if worst == null or threat_of(item.definition) > threat_of(worst.definition):
			worst = item
	return worst


## Quello che un abitante vede addosso a `agent`: {"threat", "item", "drawn"}.
## `drawn` = ce l'ha in mano. Un attrezzo in mano diventa un'arma bianca in casa sua
## (`in_my_home`) o di notte; un'arma in mano conta più di una alla cintura.
static func sight(agent: AgentState, in_my_home: bool, hour: float) -> Dictionary:
	var held := carried(agent)
	var held_threat := threat_of(held.definition) if held != null else Threat.NONE
	if held_threat == Threat.TOOL and (in_my_home or is_night(hour)):
		held_threat = Threat.BLADE
	var belt := worn(agent)
	var belt_threat := threat_of(belt.definition) if belt != null else Threat.NONE
	if belt_threat > held_threat:
		return {"threat": belt_threat, "item": belt, "drawn": false}
	return {"threat": held_threat, "item": held, "drawn": held != null}


## Sono passate abbastanza ore dall'ultima volta che ha fatto caso a un'arma.
static func is_due(mind: NpcMind, now: float) -> bool:
	return now - float(mind.reaction_watch.get("armed_at", -99.0)) >= NOTICE_EVERY_HOURS


static func is_night(hour: float) -> bool:
	var h := fposmod(hour, 24.0)
	return h >= NIGHT_FROM or h < NIGHT_TO


## Come la prende `mind` davanti a `other_id` armato: dal fegato (Assault.courage, lo
## stesso della rissa) e dalla stima. Un attrezzo al posto giusto non fa niente; a un
## amico si perdona il coltello; un'arma alla cintura (`drawn` falso) mette a disagio ma
## non fa scappare nessuno, e un coltello alla cintura dà fastidio solo in casa propria.
static func stance(mind: NpcMind, other_id: StringName, t: Threat, drawn: bool = true, in_my_home: bool = false) -> Stance:
	if t <= Threat.TOOL:
		return Stance.CALM
	var regard := mind.regard_for(other_id)
	var gun := t == Threat.GUN
	if not gun and (regard >= TRUSTED or (not drawn and not in_my_home)):
		return Stance.CALM
	if not drawn:
		return Stance.WARY
	var c := Assault.courage(mind.personality, regard, mind.agent.condition.health, gun)
	# un amico con il fucile mette a disagio, non in fuga
	if c < Assault.FLEE_BELOW and regard < TRUSTED:
		return Stance.AFRAID
	return Stance.WARY


## Vero se il giocatore e `mind` sono in un luogo che è di `mind` (casa sua).
static func in_home_of(mind: NpcMind, ctx: WorldContext) -> bool:
	var place: PlaceInfo = ctx.places.get(ctx.player_place)
	return ctx.lives_at(mind.npc_id, place) and ctx.place_of(mind.npc_id) == ctx.player_place


## `mind` si trova davanti il giocatore armato (nel dialogo o vedendolo passare): cosa
## vede e come la prende, con gli effetti sulla mente. Vuoto se non c'è niente da dire.
## Altrimenti {"situation", "threat", "stance", "drawn", "item", "home", "first"}:
## `first` = è la prima volta di oggi (allora il sospetto sale, e chi chiama deve far
## nascere il ricordo `came_armed` con `weight`); `leaves` = non ci vuole avere a che fare
## finché l'arma è lì (ha paura, o è in casa sua).
static func confront(mind: NpcMind, ctx: WorldContext) -> Dictionary:
	var home := in_home_of(mind, ctx)
	var seen := sight(ctx.player, home, ctx.hour)
	var t: Threat = seen["threat"]
	var drawn: bool = seen["drawn"]
	var how := stance(mind, AgentState.PLAYER_ID, t, drawn, home)
	if how == Stance.CALM:
		return {}
	var situation := &"mondo_arma_freddo"
	if not drawn:
		situation = &"mondo_arma_addosso"
	elif home:
		situation = &"mondo_arma_casa"
	elif how == Stance.AFRAID:
		situation = &"mondo_arma_paura"
	var first := int(mind.told_player.get(TOLD_KEY, 0)) != ctx.day
	var scale := 1.0 if drawn else 0.5
	if first:
		mind.relationship_with(AgentState.PLAYER_ID).add_suspicion(float(SUSPICION[t]) * scale)
		mind.told_player[TOLD_KEY] = ctx.day
	return {
		"situation": situation, "threat": t, "stance": how, "drawn": drawn, "item": seen["item"], "home": home,
		"first": first, "weight": float(WEIGHT[t]) * scale, "leaves": drawn and (home or how == Stance.AFRAID),
	}


## Battute di ripiego di chi ha paura (o ne ha abbastanza) di uno per le armi, non per un
## furto: non grida "al ladro".
const FEAR_LINES := {
	&"arma_fuga": "[[Aiuto! È armato!|Aiuto! Ha un'arma!|Via, via! È armato!]]",
	&"arma_ostile": "[[Via di qui con quell'arma!|Metti via quell'arma e sparisci!|Qui armato non ci stai. Fuori!]]",
}
## I ricordi per cui uno fa paura per le armi: girava armato, ha sparato in paese.
const FEAR_VERBS: Array[StringName] = [VERB, Gunfire.VERB_VILLAGE, Gunfire.VERB_SHOTS]


## La battuta di `mind` verso `other` al grado di ostilità `level` quando il motivo sono
## le armi (lo ricorda armato o a sparare, e non gli ha mai visto rubare niente); &"" se
## il motivo è un altro. Scappa = arma_fuga; lo caccia o lo avverte = arma_ostile.
static func situation_for(mind: NpcMind, other: StringName, level: Hostility.Level) -> StringName:
	if level < Hostility.Level.WARNING or level == Hostility.Level.ATTACKING:
		return &""
	var armed := false
	for m: Memory in mind.memory.about(other):
		if m.subject != other:
			continue
		if m.verb in FEAR_VERBS:
			armed = true
	if not armed or Offense.victim_of_theft(mind, other) != &"":
		return &""
	return &"arma_fuga" if level == Hostility.Level.FLEEING else &"arma_ostile"


## A ogni tick, fuori dal dialogo: `mind` vede il giocatore (Awareness) e si accorge che
## è armato. Reagisce (nuvoletta), e davanti a un'arma da fuoco in mano chi ha paura
## scappa. Restituisce quello che confront() ha visto, perché WorldState faccia nascere
## il ricordo e il corpo lo dica ad alta voce; vuoto se non vede niente di nuovo.
## Lo ripete al massimo ogni NOTICE_EVERY_HOURS.
static func notice(mind: NpcMind, ctx: WorldContext) -> Dictionary:
	var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
	if aw == null or not aw.detected or mind.is_asleep() or mind.is_knocked_out():
		return {}
	var now := ctx.total_hours()
	if not is_due(mind, now):
		return {}
	var seen := confront(mind, ctx)
	if seen.is_empty():
		return {}
	mind.reaction_watch["armed_at"] = now
	var afraid: bool = seen["stance"] == Stance.AFRAID
	ReactionRules.react(mind, Reaction.Kind.ALARM if afraid else Reaction.Kind.TRUST_DOWN, AgentState.PLAYER_ID, now, afraid)
	if afraid and seen["drawn"] and seen["threat"] == Threat.GUN:
		Hostility.raise(mind.relationship_with(AgentState.PLAYER_ID), Hostility.Level.FLEEING)
	return seen

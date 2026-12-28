class_name GiftTalk
extends RefCounted
## "Regala…" (logica pura, aiutante di DialogueSession): il giocatore regala una cosa
## che ha addosso, e l'abitante la prende secondo quanto gli serve e gli piace. Una cosa
## che gli serve (Appraisal.want: fame, attrezzi suoi, obiettivi) e che vale scalda di
## più; una cosa dei suoi gusti, o il suo gioco preferito (Interests), moltissimo; una
## che non gli piace la rifiuta. La roba sua ritrovata la riprende ringraziando. Più
## regali nello stesso giorno valgono sempre meno, e c'è il tetto dei regali (Warmth).
## Le sostanze si offrono con "Offri…" (OfferTalk), le chiavi non si regalano.
## Confidenza (progressione): si regala solo a chi si è già conosciuto e non ce l'ha
## con il giocatore. Situazioni facoltative `regalo_*`, con ripiego in LINES.

## Righe al massimo nell'elenco.
const MAX_ROWS := 8
## Punti di gradimento per una cosa che gli serve (Appraisal.want 1 = normale)...
const NEED_POINTS := 3.0
## ...più quanto vale (radice del prezzo, così una pistola non compra un amico)...
const PRICE_POINTS := 1.0
## ...più tanto se è dei suoi gusti o è il suo gioco preferito.
const LIKED_POINTS := 7.0
## Sotto questo gradimento la prende per gentilezza ma non gli serve.
const USELESS_BELOW := 2.0
## Affetto al massimo per un regalo (prima del tetto del giorno).
const MAX_AFFECTION := 10.0
## Il peso del ricordo "mi ha regalato…" per punto di gradimento (con un minimo e un tetto).
const MEMORY_PER_POINT := 2.0
const MEMORY_MIN := 3.0
const MEMORY_CAP := 30.0
## Ogni regalo già fatto oggi divide il gradimento di (1 + questo × regali).
const REPEAT_FALLOFF := 0.6
## Affetto della roba sua che gli riporti.
const GIVE_BACK := 4.0
const GIVE_BACK_WEIGHT := 10.0
## Chiave in NpcMind.warmth: quanti regali oggi.
const COUNT_KEY := &"regali_n"
const WEAPON_TAGS: Array[StringName] = [&"arma_bianca", &"arma_da_fuoco", &"esplosivo", &"munizioni"]

## Un oggetto che ama, scritto nella sua scheda (Personality.gifts_loved): scalda più di
## uno solo dei suoi gusti. Quello che desidera proprio adesso (wish_items) di più ancora.
const TREASURED_POINTS := 5.0
const WISHED_POINTS := 5.0
const WISHED_MOOD := 8.0
## Affetto perso per un regalo che lo offende (Personality.gifts_hated).
const HATED_AFFECTION := -3.0

const LINES := {
	&"regalo_adora": "[[Questo?|Ma davvero?]] Per me? {oggetto}… <<Lei|Tu>> sì che <<ha|hai>> capito tutto. Grazie, davvero.",
	&"regalo_grazie": "[[Oh, grazie.|Gentile.|Be', grazie davvero.]] {oggetto} mi fa comodo.",
	&"regalo_tiepido": "[[Ah. Grazie, eh.|Uhm. Grazie, il pensiero è quello che conta.]] Non so bene cosa farmene, di {oggetto}, ma grazie.",
	&"regalo_no": "No, grazie: {oggetto} <<se lo tenga|tienilo>>. Non fa per me.",
	&"regalo_sogno": "{oggetto}! Era proprio quello che… Ma come <<ha|hai>> fatto a saperlo?",
	&"regalo_odia": "{oggetto}? A me? No. <<Se lo riprenda|Riprenditelo>>, e non ne parliamo più.",
	&"regalo_suo": "Ma questo è mio! {oggetto}… Lo cercavo. Grazie di avermelo riportato.",
}


## La riga "Regala…", se c'è qualcosa da regalare e c'è abbastanza confidenza.
static func root_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if willing(s) and not giftable(s).is_empty():
		out.append(DialogueOption.make(DialogueOption.Kind.OPEN_GIFT, "Regala…"))
	return out


## Accetta regali dal giocatore? Solo se lo conosce e non ce l'ha con lui.
static func willing(s: DialogueSession) -> bool:
	return s.knowledge.has_met(s.mind.npc_id) and s.mind.regard_for(AgentState.PLAYER_ID) > MindMemory.GRUDGE


## Le cose che si possono regalare (una per tipo).
static func giftable(s: DialogueSession) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if s.player_inventory == null:
		return out
	var seen: Array[StringName] = []
	for item in s.player_inventory.items:
		if item == null or item.definition == null or seen.has(item.item_id):
			continue
		if item.definition.is_key() or SubstanceRules.is_substance(item.item_id):
			continue
		seen.append(item.item_id)
		out.append(item)
	return out


static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for item: ItemInstance in giftable(s).slice(0, MAX_ROWS):
		var o := DialogueOption.make(DialogueOption.Kind.GIFT, MushroomLore.shown_name(item.definition, s.knowledge))
		o.item = item
		out.append(o)
	return out


## Quanto gli piace ricevere `def` adesso (senza il calo dei regali ripetuti).
## Negativo = lo rifiuta.
static func liking(mind: NpcMind, def: ItemDefinition) -> float:
	if hates(mind, def.id):
		return -1.0
	var treasured := mind.personality.gifts_loved.has(def.id)
	var wished := mind.personality.wish_items.has(def.id)
	var tags: Array[StringName] = def.tags.duplicate()
	tags.append(def.id)
	var topic := Interests.topic_of_item(def.id)
	if topic != &"":
		tags.append(topic)
	var taste := mind.personality.taste(tags)
	if taste < 0 and not treasured and not wished:
		return -1.0
	var weapon := false
	for t in WEAPON_TAGS:
		weapon = weapon or def.has_tag(t)
	if weapon and (Childhood.is_child(mind) or (mind.personality.morality >= 60.0 and not treasured)):
		return -1.0
	var points := minf(Appraisal.want(mind, def), 2.0) * NEED_POINTS + sqrt(float(Prices.base(def))) * PRICE_POINTS
	if taste > 0 or treasured or wished:
		points += LIKED_POINTS
	if treasured:
		points += TREASURED_POINTS
	if wished:
		points += WISHED_POINTS
	return points


## Un regalo così lo offende (è scritto nella sua scheda).
static func hates(mind: NpcMind, item_id: StringName) -> bool:
	return mind.personality.gifts_hated.has(item_id)


## Il giocatore gli regala `item`. Restituisce la sua battuta.
static func give(s: DialogueSession, item: ItemInstance, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var now := ctx.total_hours()
	var values := {"oggetto": MemoryText.that(item.display_name) if item != null else "", Challenge.LISTENER: Challenge.LISTENER_PLAYER}
	if item == null or s.player_inventory == null or not s.player_inventory.items.has(item):
		return s.say_or(&"regalo_no", ctx, rng, LINES[&"regalo_no"], values)
	if item.owner_id == mind.npc_id:
		Inventory.transfer(item, s.player_inventory, mind.agent.inventory, AgentState.PLAYER_ID, now)
		PlayerTalk.gain_affection(mind, GIVE_BACK, now, &"regalo")
		s.remember(&"gave_back", GIVE_BACK_WEIGHT, item.item_id)
		return s.say_or(&"regalo_suo", ctx, rng, LINES[&"regalo_suo"], values)
	var points := liking(mind, item.definition)
	if points < 0.0 and hates(mind, item.item_id):
		s.soured = true
		mind.relationship_with(AgentState.PLAYER_ID).adjust(HATED_AFFECTION, 0.0)
		ReactionRules.react(mind, Reaction.Kind.ANGER, AgentState.PLAYER_ID, now)
		return s.say_or(&"regalo_odia", ctx, rng, LINES[&"regalo_odia"], values)
	if points < 0.0:
		ReactionRules.react(mind, Reaction.Kind.PUZZLED, AgentState.PLAYER_ID, now)
		return s.say_or(&"regalo_no", ctx, rng, LINES[&"regalo_no"], values)
	Warmth._roll_day(mind, now)
	var given := float(mind.warmth.get(COUNT_KEY, 0.0))
	if float(mind.warmth.get(&"giorno_regali", -1.0)) != Warmth._day(now):
		given = 0.0
	mind.warmth[&"giorno_regali"] = Warmth._day(now)
	mind.warmth[COUNT_KEY] = given + 1.0
	points /= 1.0 + REPEAT_FALLOFF * given
	if not Inventory.transfer(item, s.player_inventory, mind.agent.inventory, AgentState.PLAYER_ID, now):
		return s.say_or(&"regalo_no", ctx, rng, LINES[&"regalo_no"], values)
	# il regalo è suo, adesso (se non era di qualcun altro)
	if item.owner_id == &"" or item.owner_id == AgentState.PLAYER_ID:
		item.owner_id = mind.npc_id
	PlayerTalk.gain_affection(mind, minf(points, MAX_AFFECTION), now, &"regalo")
	s.remember(&"gave", clampf(points * MEMORY_PER_POINT, MEMORY_MIN, MEMORY_CAP), item.item_id)
	if given < 1.0 and mind.personality.wish_items.has(item.item_id):
		mind.agent.add_mood(WISHED_MOOD)
		ReactionRules.react(mind, Reaction.Kind.LIKE, AgentState.PLAYER_ID, now)
		return s.say_or(&"regalo_sogno", ctx, rng, LINES[&"regalo_sogno"], values)
	var loved := mind.personality.gifts_loved.has(item.item_id) or mind.personality.taste([item.item_id, Interests.topic_of_item(item.item_id)]) > 0 or points >= LIKED_POINTS
	if loved:
		mind.agent.add_mood(4.0)
		ReactionRules.react(mind, Reaction.Kind.LIKE, AgentState.PLAYER_ID, now)
		return s.say_or(&"regalo_adora", ctx, rng, LINES[&"regalo_adora"], values)
	if points < USELESS_BELOW:
		return s.say_or(&"regalo_tiepido", ctx, rng, LINES[&"regalo_tiepido"], values)
	return s.say_or(&"regalo_grazie", ctx, rng, LINES[&"regalo_grazie"], values)

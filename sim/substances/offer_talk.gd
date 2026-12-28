class_name OfferTalk
extends RefCounted
## "Offri…" nel dialogo (scheda 16, S4): il giocatore offre una sostanza che ha addosso e
## l'abitante decide lui, secondo gusti, dipendenza, carattere e stima per il giocatore.
## Chi accetta la prende davanti a te (Inventory.transfer, poi SubstanceRules.take) e ti
## stima un po' di più; chi è molto morale prende la droga pesante come un'offesa; a un
## bambino è sempre no, ed è uno scandalo. Una volta al giorno per abitante.

## Quanto una sostanza attira di suo (prima di gusti, carattere e stima).
const APPEAL := {
	SubstanceRules.ALCOHOL: 15.0, SubstanceRules.NICOTINE: 5.0, SubstanceRules.CANNABIS: -10.0,
	SubstanceRules.COCAINE: -30.0, SubstanceRules.METH: -50.0,
}
## Da qui in su accetta (con un po' di caso: ± JITTER).
const ACCEPT_AT := 20.0
const JITTER := 10.0
## Chi ha l'effetto tra i gusti: tanto in più.
const LIKED := 60.0
## Moralità da cui una droga rifiutata è un'offesa; per la roba pesante (HEAVY) basta meno.
const OFFENDED_FROM := 55.0
const OFFENDED_FROM_HEAVY := 40.0
const HARD: Array[StringName] = [SubstanceRules.CANNABIS, SubstanceRules.COCAINE, SubstanceRules.METH]
## Cocaina e metanfetamina: l'offesa pesa di più, lascia il segno nel rapporto e chi
## non si offende ci resta comunque male (un po' di stima in meno).
const HEAVY: Array[StringName] = [SubstanceRules.COCAINE, SubstanceRules.METH]
const HEAVY_FACTOR := 2.0
const HEAVY_AFFECTION := -5.0
const HEAVY_TRUST := -8.0
const HEAVY_UNEASY_WEIGHT := -5.0
## Pesi dei ricordi.
const SHARED_WEIGHT := 5.0
const SHARED_LIKED_WEIGHT := 10.0
const OFFENDED_WEIGHT := -12.0
const CHILD_WEIGHT := -60.0
const CHILD_SUSPICION := 30.0
const AFFECTION := 3.0
## Attenzione: dentro le varianti [[a|b]] niente <<Lei|tu>>, perché la sbarra le spezza.
## Righe per una conversazione: al massimo due sostanze diverse.
const MAX_ROWS := 2
## Chiave in NpcMind.told_player: il giorno dell'ultima offerta.
const TOLD_KEY := "offerta"

const LINES := {
	&"offerta_si": "[[E va bene, ma solo un goccio, eh.|Ecco, questo sì che è parlare.|Non dico di no. Non dico mai di no, io.]]",
	&"offerta_no": "[[No, grazie. Non è roba per me.|Meglio di no, va'.|Un'altra volta, forse.]]",
	&"offerta_indignato": "Ma per chi mi <<ha|hai>> preso? Questa roba <<se la tenga|tienitela>>, e <<stia|stai>> lontano da me.",
	&"offerta_bambino": "Ma sei matto? Io lo dico alla mamma! Lo dico a tutti!",
}


## Le righe "Offri…" per le sostanze che il giocatore ha addosso.
static func root_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if s.player_inventory == null or int(s.mind.told_player.get(TOLD_KEY, 0)) == _day(s):
		return out
	var seen: Array[StringName] = []
	for item in s.player_inventory.items:
		if item == null or not SubstanceRules.is_substance(item.item_id) or seen.has(item.item_id):
			continue
		seen.append(item.item_id)
		var o := DialogueOption.make(DialogueOption.Kind.OFFER, "Offri: %s" % item.display_name.to_lower())
		o.item = item
		out.append(o)
		if out.size() >= MAX_ROWS:
			break
	return out


## Quanto gli va di prendere `item_id` adesso (sopra ACCEPT_AT accetta).
static func appeal(mind: NpcMind, item_id: StringName) -> float:
	var d: Dictionary = SubstanceRules.BY_ITEM.get(item_id, {})
	if d.is_empty():
		return -100.0
	var effect := StringName(d["effect"])
	var p := mind.personality
	var v := float(APPEAL.get(effect, 0.0))
	if p.likes.has(effect):
		v += LIKED
	v += Dependence.level(mind.agent.condition, effect) * 0.8
	v += (p.impulsivity - 50.0) * 0.4 + (50.0 - p.morality) * 0.6
	v += mind.regard_for(AgentState.PLAYER_ID) * 0.3
	return v


## Il giocatore offre `o.item`: l'abitante decide. Restituisce la sua battuta.
static func choose(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var now := ctx.total_hours()
	mind.told_player[TOLD_KEY] = ctx.day
	var item := o.item
	if item == null or s.player_inventory == null or not s.player_inventory.items.has(item):
		return s.say_or(&"offerta_no", ctx, rng, LINES[&"offerta_no"])
	var effect := StringName(SubstanceRules.BY_ITEM[item.item_id]["effect"])
	if Childhood.is_child(mind):
		s.remember(&"offered_drugs", CHILD_WEIGHT)
		mind.relationship_with(AgentState.PLAYER_ID).add_suspicion(CHILD_SUSPICION)
		s.over = true
		return s.say_or(&"offerta_bambino", ctx, rng, LINES[&"offerta_bambino"])
	if Relapse.guards(mind, item.item_id):
		return RelapseTalk.offered(s, o, ctx, rng)  # chi aveva smesso: decide la ricaduta
	if appeal(mind, item.item_id) + rng.randf_range(-JITTER, JITTER) >= ACCEPT_AT:
		Inventory.transfer(item, s.player_inventory, mind.agent.inventory, mind.npc_id, now)
		Inventory.consume(item, mind.agent.inventory, mind.npc_id, now)
		SubstanceRules.take(mind.agent.condition, item.item_id, now)
		s.remember(&"shared_substance", SHARED_LIKED_WEIGHT if mind.personality.likes.has(effect) else SHARED_WEIGHT)
		PlayerTalk.gain_affection(mind, AFFECTION, now, &"offerta")
		return s.say_or(&"offerta_si", ctx, rng, LINES[&"offerta_si"], {"oggetto": MemoryText.that(item.display_name)})
	var heavy := HEAVY.has(effect)
	if HARD.has(effect) and mind.personality.morality >= (OFFENDED_FROM_HEAVY if heavy else OFFENDED_FROM):
		s.remember(&"offered_drugs", OFFENDED_WEIGHT * (HEAVY_FACTOR if heavy else 1.0) * mind.personality.morality / 50.0)
		if heavy:
			mind.relationship_with(AgentState.PLAYER_ID).adjust_lasting(HEAVY_AFFECTION, HEAVY_TRUST)
		return s.say_or(&"offerta_indignato", ctx, rng, LINES[&"offerta_indignato"], {"oggetto": MemoryText.that(item.display_name)})
	if heavy and not mind.personality.likes.has(effect):
		# non si scandalizza, ma una riga di cocaina offerta così non fa una bella impressione
		s.remember(&"offered_drugs", HEAVY_UNEASY_WEIGHT)
	return s.say_or(&"offerta_no", ctx, rng, LINES[&"offerta_no"])


## Il giorno di gioco per la mente (dall'ultimo aggiornamento della sua condizione, che
## avviene a ogni tick): options() non riceve il contesto.
static func _day(s: DialogueSession) -> int:
	if s.quest_ctx != null:
		return s.quest_ctx.day  # nel gioco vero la condizione di chi non ha preso niente non si aggiorna
	return int(floor(maxf(s.mind.agent.condition.last_update(), 0.0) / 24.0)) + 1

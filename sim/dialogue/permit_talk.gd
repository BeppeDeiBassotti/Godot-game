class_name PermitTalk
extends RefCounted
## "Il patentino per i funghi" nel dialogo col sindaco (scheda 17): in municipio, mentre
## c'è lui, si pagano Ordinances.PERMIT_PRICE euro (Money.pay, al sindaco), il nome va nel
## registro del Comune (OrdinanceBook.permits) e si riceve il pezzo di carta
## (`patentino_funghi`, intestato al giocatore). Conta il registro, non la carta.
## Prezzo fisso: con il Comune non si contratta.


## La riga per il patentino, se chi parla è il sindaco ed è in municipio.
static func root_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if not is_offered(s):
		return out
	out.append(DialogueOption.make(DialogueOption.Kind.PERMIT,
		"Il patentino per i funghi (%s)" % Money.text(Ordinances.PERMIT_PRICE)))
	return out


## Il sindaco lo fa solo in municipio (dove lavora) e solo se l'ordinanza è affissa.
static func is_offered(s: DialogueSession) -> bool:
	var mind := s.mind
	if mind == null or Childhood.is_child(mind):
		return false
	if not (mind.workplaces.has(Ordinances.MAYOR_PLACE) or mind.workplaces.has(String(Ordinances.MAYOR_PLACE))):
		return false
	return s.here == Ordinances.MAYOR_PLACE


## Il giocatore chiede il patentino: paga e lo riceve, o non ha i soldi, o ce l'ha già.
static func choose(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var book: OrdinanceBook = ctx.ordinances
	var now := ctx.total_hours()
	var who := AgentState.PLAYER_ID
	if book != null and book.has_permit(who, now):
		return s.say_or(&"patentino_gia", ctx, rng, Ordinances.LINES[&"patentino_gia"])
	if s.player_agent == null or not Money.pay(s.player_agent, s.mind.agent, Ordinances.PERMIT_PRICE):
		return s.say_or(&"patentino_niente_soldi", ctx, rng, Ordinances.LINES[&"patentino_niente_soldi"])
	if book != null:
		book.grant_permit(who, now, Ordinances.PERMIT_DAYS)
	_hand_over(s, ctx, now)
	if s.knowledge != null:
		s.knowledge.learn(StringName("ordinanza_%s" % Ordinances.PERMIT), s.mind.npc_id, now)
	s.remember(Ordinances.VERB_PERMIT, 2.0)
	return s.say_or(&"patentino_fatto", ctx, rng, Ordinances.LINES[&"patentino_fatto"])


## Il pezzo di carta, intestato al giocatore (se il tipo d'oggetto esiste e c'è posto).
static func _hand_over(s: DialogueSession, ctx: WorldContext, now: float) -> void:
	var def := ItemDefinition.find(Ordinances.PERMIT_ITEM)
	if def == null or ctx.items == null or s.player_inventory == null:
		return
	# senza posto in tasca resta solo il registro (che è quello che conta)
	Inventory.transfer(ctx.items.create(def, AgentState.PLAYER_ID), null, s.player_inventory, s.mind.npc_id, now)

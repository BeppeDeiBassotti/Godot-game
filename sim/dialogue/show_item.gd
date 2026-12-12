class_name ShowItem
extends RefCounted
## "Mostra…" (logica pura, aiutante di DialogueSession): il giocatore fa vedere a un
## abitante una cosa speciale che ha con sé. Per ora solo poche cose (decisione
## dell'utente): i ricordi (foto, lettere, diari) e la roba dell'abitante stesso.
## Nessuna regola per oggetto: la reazione viene dai dati (di chi è l'oggetto, la sua
## storia, se è un indizio di un segreto: Secret.clues) e dal carattere.
## Mostrare insegna al giocatore `mostrato_<oggetto>_<abitante>`, e una prova che fa
## cedere insegna `prova_<segreto>`: gli argomenti scritti (DialogueTopic) possono
## chiederli con requires_knowledge. Vedi docs/schede/11_dialoghi.md, sezione 3.

## Il tag degli oggetti che si possono mostrare a chiunque.
const KEEPSAKE := &"ricordo"
## I soldi sono "ricordi" per il generatore dei modelli, ma non c'è niente da mostrare.
const NOT_SHOWN := &"soldi"
const MAX_SHOWN := 7
const CLUE_SUSPICION := 15.0
## Da questa intesa, davanti alla prova, cede.
const YIELDS_FROM := 30.0
## Da questa curiosità una carta che non lo riguarda la guarda volentieri.
const CURIOUS := 55.0

## Battute di ripiego (situazioni di frasario facoltative, stesso id).
const LINES := {
	&"mostra_prova_cede": "…Sì. È quello che <<pensa|pensi>>. Ma non qui, e non adesso.",
	&"mostra_prova_nega": "Mai vista. Non so cosa sia, e non mi interessa.",
	&"mostra_prova_turbato": "Dove l'<<ha|hai>> presa? <<La metta|Mettila>> via. Subito.",
	&"mostra_regalo": "<<Gliel'ho|Te l'ho>> dato io. <<Lo tenga|Tienilo>> da conto.",
	&"mostra_di_altri": "È roba di {padrone}. Io non ho visto niente.",
	&"mostra_curioso": "<<Mi faccia|Fammi>> vedere… {oggetto}. E dove l'<<ha|hai>> trovata, una cosa così?",
	&"mostra_niente": "E cosa dovrei <<dirle|dirti>>? Non l'ho mai vista.",
}


## Le cose che il giocatore può mostrare a questo abitante adesso: i ricordi che ha
## con sé e la roba di lui, una volta per conversazione.
static func showable(s: DialogueSession) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if s.player_inventory == null:
		return out
	for item in s.player_inventory.items:
		if item.definition == null or s.shown.has(item.uid):
			continue
		var special := item.definition.has_tag(KEEPSAKE) and not item.definition.has_tag(NOT_SHOWN)
		if special or (item.owner_id == s.mind.npc_id and not item.definition.is_key()):
			out.append(item)
			if out.size() >= MAX_SHOWN:
				break
	return out


static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	for item in showable(s):
		var o := DialogueOption.make(DialogueOption.Kind.SHOW, "…%s" % MushroomLore.shown_name(item.definition, s.knowledge).to_lower())
		o.item = item
		out.append(o)
	return out


## Il segreto di `mind` di cui `item_id` è un indizio, o null.
static func secret_for(mind: NpcMind, item_id: StringName) -> Secret:
	for sec in mind.secrets:
		if sec.clue_for(Clue.Kind.ITEM, item_id) != null:
			return sec
	return null


## Il giocatore mostra `item`. Restituisce la battuta dell'abitante; se la cosa è sua
## (o di un altro, e lui si impiccia) da qui parte la sfida (ChallengeTalk).
static func react(s: DialogueSession, item: ItemInstance, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	s.shown.append(item.uid)
	s.learn([StringName("mostrato_%s_%s" % [item.item_id, mind.npc_id])], ctx)
	var values := {
		"oggetto": MemoryText.that(item.display_name),
		"padrone": MemoryText.name_of(item.owner_id, s.names),
		Challenge.LISTENER: Challenge.LISTENER_PLAYER,
	}
	var line := ""
	var sec := secret_for(mind, item.item_id)
	if sec != null:
		line = _clue(s, sec, item, ctx, rng, values)
	# è roba d'altri: se è sua, o se si impiccia, ne chiede conto qui
	if Challenge.is_foreign(item, AgentState.PLAYER_ID) and not s.over:
		if Challenge.wants_to_ask(mind, AgentState.PLAYER_ID, item, ctx.day):
			s.challenge = Challenge.ask(mind, item, ctx.day)
			var asks := Challenge.opening_situation(mind, item)
			var text := s.say_or(asks, ctx, rng, Challenge.LINES[asks], values)
			return text if line == "" else "%s %s" % [line, text]
		if line == "" and item.owner_id != mind.npc_id and Challenge.recognises(mind, item):
			return s.say_or(&"mostra_di_altri", ctx, rng, LINES[&"mostra_di_altri"], values)
	if line != "":
		return line
	if item.owner_id == mind.npc_id:
		return s.say_or(&"mostra_regalo", ctx, rng, LINES[&"mostra_regalo"], values)
	var situation := &"mostra_curioso" if mind.personality.curiosity >= CURIOUS else &"mostra_niente"
	return s.say_or(situation, ctx, rng, LINES[situation], values)


## Si vede davanti un indizio del suo segreto: si spaventa, il segreto si scopre un po'
## (la prima volta), e secondo l'intesa e il carattere cede, nega o si chiude.
static func _clue(s: DialogueSession, sec: Secret, item: ItemInstance, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary) -> String:
	var mind := s.mind
	if not mind.seen_clues.has(item.item_id):
		mind.seen_clues.append(item.item_id)
		# adesso lui sa che l'hai trovato, e per te è un indizio (SecretRules.level)
		s.knowledge.find_clue(sec.clue_for(Clue.Kind.ITEM, item.item_id).id, ctx.total_hours(), SecretRules.HOW_SHOWN)
		mind.relationship_with(AgentState.PLAYER_ID).add_suspicion(CLUE_SUSPICION)
	ReactionRules.react(mind, Reaction.Kind.ALARM, AgentState.PLAYER_ID, ctx.total_hours())
	if s.rapport() >= YIELDS_FROM:
		s.learn([StringName("prova_%s" % sec.id)], ctx)
		return s.say_or(&"mostra_prova_cede", ctx, rng, LINES[&"mostra_prova_cede"], values)
	if CharacterTraits.masks_feelings(mind.personality) or mind.personality.morality < 45.0:
		s.lied()
		return s.say_or(&"mostra_prova_nega", ctx, rng, LINES[&"mostra_prova_nega"], values)
	return s.say_or(&"mostra_prova_turbato", ctx, rng, LINES[&"mostra_prova_turbato"], values)

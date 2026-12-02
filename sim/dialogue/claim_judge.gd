class_name ClaimJudge
extends RefCounted
## Come un abitante pesa quello che gli si racconta su una cosa d'altri (un Claim).
## Usa solo quello che LUI sa: cosa gli è già stato detto (da te o da altri), dov'era
## lui, cosa pensa della persona che nomini. Non conosce la verità e non la guarda mai.
## Il risultato moltiplica la credibilità di Challenge, oppure dice che la storia non
## sta in piedi ("caught"). Vedi docs/schede/11_dialoghi.md, sezione 2e.

## Verbi dei ricordi "ha detto che…" (soggetto = chi porta la cosa; oggetto = il padrone,
## o chi gliel'avrebbe data; id = STATEMENT_ID + uid dell'oggetto; place = dove dice).
const SAID := {Challenge.Move.FOUND: &"said_found", Challenge.Move.GIVEN: &"said_given", Challenge.Move.MINE: &"said_mine"}
const STATEMENT_ID := "detto_"
## Verbo del ricordo "dicono che abbia dato via roba di" (soggetto = la persona nominata).
const VERB_PASSED := &"passed_on"
## Un dove e un quando precisi rendono la storia più credibile.
const WHERE_BONUS := 1.2
const WHEN_BONUS := 1.15
## Dopo "dove? quando?" restare sul vago la rende meno credibile.
const VAGUE := 0.5
## "L'ho trovato lì" detto a chi in quel posto, a quell'ora, c'era.
const WAS_THERE := 0.2
## Trovato in casa di qualcuno: e cosa ci faceva, in casa?
const IN_A_HOME := 0.6
## Un ricordo di famiglia trovato in mezzo al bosco.
const UNLIKELY_PLACE := 0.6
const WILD: Array[StringName] = [&"bosco", &"pascolo", &"miniera"]
## Dare la colpa a uno che chi ascolta stima.
const BLAMES_A_FRIEND := 0.5
const BLAMES_A_FOE := 1.15
## Quanto pesano i ricordi che restano.
const WEIGHT_DISBELIEVED := -8.0
const WEIGHT_PASSED := -12.0
## Situazioni di frasario (facoltative) con la battuta di ripiego.
## Segnaposto: {oggetto}, {padrone}, {chi}, {luogo}.
const LINES := {
	&"sfida_colto_contraddice": "Un momento. Prima mi <<ha|hai>> raccontato un'altra storia. <<Si metta|Mettiti>> d'accordo con <<sé|te>> stesso.",
	&"sfida_colto_versione": "Strano. A {chi} <<ha|hai>> raccontato tutta un'altra storia.",
	&"sfida_colto_io": "Io? Io non <<le|ti>> ho dato proprio niente.",
	&"sfida_colto_casa": "In casa di {padrone}, <<dice|dici>>. E <<lei|tu>> in casa di {padrone} cosa ci <<faceva|facevi>>?",
	&"sfida_colto_cero": "{luogo}? C'ero anch'io, {luogo}, e per terra non c'era proprio niente.",
	&"sfida_non_ci_credo_su": "{chi}? No. {chi} una cosa così non la fa.",
	&"sfida_vago": "Non ricorda dove, non ricorda quando. Comodo.",
	&"sfida_non_capisce": "Non ho capito. <<Me lo dica|Dimmelo>> chiaro: dove <<l'ha|l'hai>> pres((o|a))?",
}


## Pesa `claim` detto da `carrier_id` a `asker` sull'oggetto della sfida `state`.
## Restituisce {"factor": moltiplica la credibilità, "caught": la storia non regge
## (non ci crede comunque), "why": situazione da dire se non ci crede (&"" = nessuna
## in particolare), "values": segnaposto in più}.
static func weigh(asker: NpcMind, carrier_id: StringName, state: Dictionary, claim: Claim, ctx: WorldContext, names: Dictionary = {}) -> Dictionary:
	var out := {"factor": 1.0, "caught": false, "why": &"", "values": {}}
	if claim == null or not SAID.has(claim.move):
		return out
	var item: ItemInstance = state["item"]
	var owner := item.owner_id
	var giver := giver_of(claim, owner)
	var factor := 1.0
	# i particolari: averli aiuta, non averli dopo che te li hanno chiesti no
	if claim.has_where():
		factor *= WHERE_BONUS
	if claim.has_when():
		factor *= WHEN_BONUS
	if bool(state.get("probed", false)) and (claim.forgot or not (claim.has_where() or claim.has_when())):
		factor *= VAGUE
		out["why"] = &"sfida_vago"
	match claim.move:
		Challenge.Move.GIVEN:
			if giver == asker.npc_id:
				return _caught(out, &"sfida_colto_io")
			if giver != owner:
				out["values"] = {"chi": MemoryText.name_of(giver, names)}
				if asker.regard_for(giver) >= SocialTalk.PROTECTS_FROM:
					factor *= BLAMES_A_FRIEND
					out["why"] = &"sfida_non_ci_credo_su"
				elif asker.regard_for(giver) < 0.0:
					factor *= BLAMES_A_FOE
		Challenge.Move.FOUND:
			var place := claim.place
			if place != &"" and (place == StringName("casa_%s" % owner) or (owner == asker.npc_id and place == asker.home_place)):
				return _caught(out, &"sfida_colto_casa")
			if String(place).begins_with("casa_") and place != &"casa_giocatore":
				factor *= IN_A_HOME
			elif claim.has_when() and ctx != null and was_there(asker, place, ctx.total_hours() - claim.hours_ago, ctx):
				factor *= WAS_THERE
				out["why"] = &"sfida_colto_cero"
				var phrase := Claim.place_phrase(place, names)
				out["values"] = {"luogo": phrase.left(1).to_upper() + phrase.substr(1)}
			elif WILD.has(place) and item.definition != null and item.definition.has_tag(&"ricordo"):
				factor *= UNLIKELY_PLACE
	# quello che ha già sentito: da te, o da altri a cui l'hai raccontata diversa
	for m: Memory in statements(asker, carrier_id, item):
		if contradicts(m, claim, owner):
			if m.source == Memory.Source.HEARD and m.heard_from != &"":
				out["values"] = {"chi": MemoryText.name_of(m.heard_from, names)}
				return _caught(out, &"sfida_colto_versione")
			return _caught(out, &"sfida_colto_contraddice")
	out["factor"] = factor
	return out


## Chi gliel'avrebbe data: la persona nominata, se no il padrone.
static func giver_of(claim: Claim, owner: StringName) -> StringName:
	return claim.who if claim != null and claim.who != &"" else owner


## Quello che `asker` sa che `carrier_id` ha già detto di questo oggetto.
static func statements(asker: NpcMind, carrier_id: StringName, item: ItemInstance) -> Array[Memory]:
	var id := _id(item)
	var out: Array[Memory] = []
	for m: Memory in asker.memory.memories:
		if m.id == id and m.subject == carrier_id:
			out.append(m)
	return out


## La versione ricordata `m` non va d'accordo con `claim`: un'altra storia, un altro
## nome, o un altro posto (se li ha detti tutte e due le volte).
static func contradicts(m: Memory, claim: Claim, owner: StringName) -> bool:
	if m.verb != SAID[claim.move]:
		return true
	if claim.move == Challenge.Move.GIVEN and m.object != giver_of(claim, owner):
		return true
	return m.place != &"" and claim.place != &"" and m.place != claim.place


## `asker` era in `place` a quell'ora (ore di gioco totali)? Lo sa dalla sua giornata:
## quello che sta facendo adesso e gli impegni di oggi a cui è andato davvero.
static func was_there(asker: NpcMind, place: StringName, at: float, ctx: WorldContext) -> bool:
	if place == &"":
		return false
	var now := ctx.total_hours()
	if ctx.place_of(asker.npc_id) == place and at >= now - asker.current_elapsed:
		return true
	for e: Dictionary in asker.agenda.entries:
		var start := float(e.get("start", 0.0))
		if float(e.get("done", 0.0)) <= 0.0 or at < start or at > start + float(e.get("duration", 0.0)):
			continue
		var where: StringName = StringName(e.get("place", &""))
		if where == &"":
			var ids: Array = e.get("actions", [])
			for a: NpcAction in asker.actions:
				if not ids.is_empty() and a.id == StringName(ids[0]):
					where = a.target_place
		if where == place:
			return true
	return false


## `asker` si ricorda cosa gli è stato detto (prende il posto di quello che gli avevi
## detto tu prima). Se nomini un altro e ci crede, gli resta anche "dicono che abbia
## dato via roba di…" su quella persona: una voce come le altre, che può girare.
static func note(asker: NpcMind, carrier_id: StringName, item: ItemInstance, claim: Claim, believed: bool, now: float) -> void:
	if claim == null or not SAID.has(claim.move):
		return
	var id := _id(item)
	for m: Memory in asker.memory.memories.duplicate():
		if m.id == id and m.subject == carrier_id and m.source != Memory.Source.HEARD:
			asker.memory.memories.erase(m)
	var giver := giver_of(claim, item.owner_id)
	var said := Memory.new()
	said.id = id
	said.subject = carrier_id
	said.verb = SAID[claim.move]
	said.object = giver if claim.move == Challenge.Move.GIVEN else item.owner_id
	said.place = claim.place
	said.game_time = now
	said.origin = asker.npc_id
	said.emotional_weight = 0.0 if believed else WEIGHT_DISBELIEVED
	asker.memory.add(said)
	if believed and claim.move == Challenge.Move.GIVEN and giver != item.owner_id and giver != asker.npc_id:
		var passed := Memory.new()
		passed.subject = giver
		passed.verb = VERB_PASSED
		passed.object = item.owner_id
		passed.game_time = now
		passed.source = Memory.Source.HEARD
		passed.heard_from = carrier_id
		passed.origin = carrier_id
		passed.reliability = 0.6
		passed.emotional_weight = WEIGHT_PASSED
		passed.is_true = false
		for h: Dictionary in item.history:
			if h.get("by", &"") == giver and h.get("to", &"") == carrier_id:
				passed.is_true = true
		asker.memory.add(passed)


static func _id(item: ItemInstance) -> StringName:
	return StringName("%s%d" % [STATEMENT_ID, item.uid])


static func _caught(out: Dictionary, why: StringName) -> Dictionary:
	out["caught"] = true
	out["factor"] = 0.0
	out["why"] = why
	return out

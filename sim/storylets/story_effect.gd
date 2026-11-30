class_name StoryEffect
extends Resource
## Un effetto di uno storylet, come dato. Tocca solo le menti (ricordi, umore); quello
## che deve succedere nel mondo (un suono) lo restituisce come evento e lo esegue
## l'autoload Director. Un effetto nuovo è un caso in apply().

## Ogni abitante ricorda il fatto `subject` / `verb` / `object` in `place`.
const REMEMBER := &"remember"
## Spinta passeggera all'umore di ogni abitante.
const MOOD := &"mood"
## Un suono nel mondo: `sound` in `place`, `times` volte.
const SOUND := &"sound"
## `role` dice a `other` in faccia quello che pensa (SocialIntentions.outburst).
const TELL_OFF := &"tell_off"
## `role` lascia andare buona parte di quello che `other` gli ha fatto.
const FORGIVE := &"forgive"
## `role` dice una battuta ad alta voce: situazione di frasario `verb` (facoltativa),
## battuta di ripiego `text`, con `{chi}` = `other`.
const SAY := &"say"
## `role` invita tutto il paese: stesso impegno (`verb` = id, `text` = nome) nell'agenda
## di chi ci sta, oggi dalle `hour` per `hours` ore (SocialIntentions.gather).
const GATHER := &"gather"
const KINDS: Array[StringName] = [REMEMBER, MOOD, SOUND, TELL_OFF, FORGIVE, SAY, GATHER]
## A chi tocca un ricordo o l'umore: tutti, chi è nel luogo di `role` (senza i
## protagonisti), oppure solo `role`.
const ALL := &"all"
const WITNESSES := &"witnesses"
const ROLE := &"role"
## Un testimone che ce l'ha con la vittima dà ragione a chi ha fatto la scenata: il
## ricordo cambia segno e pesa così tanto di meno.
const TAKES_SIDES := 0.5

@export var kind: StringName
@export var subject: StringName
@export var verb: StringName
@export var object: StringName
@export var place: StringName
## Peso emotivo del ricordo, o punti di umore, per un carattere medio.
@export var amount: float = 0.0
## Se c'è, il carattere sposta `amount`: con il tratto a 100 si aggiunge `trait_amount`,
## con il tratto a 0 si toglie (tratti: sociability, trust, curiosity, impulsivity, morality).
@export var trait_name: StringName
@export var trait_amount: float = 0.0
@export var sound: StringName
@export var times: int = 1
## I ruoli dello storylet di cui parla l'effetto. `subject` e `object` possono essere
## nomi di ruolo: diventano le persone vere.
@export var role: StringName
@export var other: StringName
@export var who: StringName = ALL
## I testimoni prendono le parti: chi ce l'ha con `object` vede la cosa al contrario.
@export var sides: bool = false
@export var text: String
@export var hour: float = 18.0
@export var hours: float = 1.5


func apply(minds: Dictionary, ctx: WorldContext, cast: Dictionary = {}) -> Array[Dictionary]:
	var doer: NpcMind = minds.get(cast.get(role, &""))
	var target: StringName = cast.get(other, &"")
	match kind:
		REMEMBER:
			var about: StringName = cast.get(subject, subject)
			var whom: StringName = cast.get(object, object)
			for mind in _audience(minds, ctx, cast):
				var m := Memory.new()
				m.id = StringName("%s_%s_%s_%d" % [about, verb, whom, ctx.day])
				m.subject = about
				m.verb = verb
				m.object = whom
				m.place = place if place != &"" or doer == null else ctx.place_of(doer.npc_id)
				m.game_time = ctx.total_hours()
				m.emotional_weight = amount_for(mind)
				if sides and mind.regard_for(whom) < MindMemory.GRUDGE:
					m.emotional_weight *= -TAKES_SIDES
				mind.memory.add(m)
		MOOD:
			for mind in _audience(minds, ctx, cast):
				mind.agent.add_mood(amount_for(mind))
		SOUND:
			return [{"kind": String(SOUND), "sound": String(sound), "place": String(place), "times": times}]
		TELL_OFF:
			if doer != null and minds.has(target):
				SocialIntentions.outburst(doer, minds[target], ctx.total_hours())
		FORGIVE:
			if doer != null and target != &"":
				SocialIntentions.forgive(doer, target)
		GATHER:
			if doer != null:
				SocialIntentions.gather(minds, doer.npc_id, verb, text, (ctx.day - 1) * 24.0 + hour, hours)
		SAY:
			if doer != null:
				return [{"kind": String(SAY), "npc": String(doer.npc_id), "situation": String(verb), "text": text, "about": String(target)}]
	return []


## Le menti a cui tocca l'effetto, secondo `who`.
func _audience(minds: Dictionary, ctx: WorldContext, cast: Dictionary) -> Array[NpcMind]:
	var out: Array[NpcMind] = []
	var doer: StringName = cast.get(role, &"")
	if who == ROLE:
		if minds.has(doer):
			out.append(minds[doer])
		return out
	var here: Array[StringName] = []
	if who == WITNESSES:
		here = ctx.people_at(ctx.place_of(doer))
	for id: StringName in minds:
		if who == ALL or (here.has(id) and not cast.values().has(id)):
			out.append(minds[id])
	return out


## Quanto pesa per questa persona: ognuno prende il fatto secondo il carattere.
func amount_for(mind: NpcMind) -> float:
	if trait_name == &"" or mind.personality == null:
		return amount
	return amount + (float(mind.personality.get(trait_name)) - 50.0) / 50.0 * trait_amount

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
const KINDS: Array[StringName] = [REMEMBER, MOOD, SOUND]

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


func apply(minds: Dictionary, ctx: WorldContext) -> Array[Dictionary]:
	match kind:
		REMEMBER:
			for mind: NpcMind in minds.values():
				var m := Memory.new()
				m.id = StringName("%s_%s_%s_%d" % [subject, verb, object, ctx.day])
				m.subject = subject
				m.verb = verb
				m.object = object
				m.place = place
				m.game_time = ctx.total_hours()
				m.emotional_weight = amount_for(mind)
				mind.memory.add(m)
		MOOD:
			for mind: NpcMind in minds.values():
				mind.agent.add_mood(amount_for(mind))
		SOUND:
			return [{"kind": String(SOUND), "sound": String(sound), "place": String(place), "times": times}]
	return []


## Quanto pesa per questa persona: ognuno prende il fatto secondo il carattere.
func amount_for(mind: NpcMind) -> float:
	if trait_name == &"" or mind.personality == null:
		return amount
	return amount + (float(mind.personality.get(trait_name)) - 50.0) / 50.0 * trait_amount

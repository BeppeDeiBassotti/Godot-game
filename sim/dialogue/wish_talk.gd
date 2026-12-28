class_name WishTalk
extends RefCounted
## I desideri e le paure nel dialogo (logica pura, aiutante di DialogueSession): il
## giocatore chiede "Cosa ti farebbe piacere?" e "Di cosa hai paura?". Si aprono con la
## confidenza, a gradini (regola dell'utente: "una progressione"): prima il desiderio
## piccolo di questi giorni, poi quello di quest'anno; quello di una vita resta lo scopo
## (GoalTalk). Quello che dice va nel taccuino. Il desiderio piccolo si può esaudire con
## un regalo (GiftTalk, Personality.wish_items).
## Situazioni: `desiderio_piccolo`, `desiderio_medio`, `desiderio_no`, `confida_paura`,
## `confida_paura_no`, con ripiego in LINES.

## Intesa che serve per farsi dire il desiderio piccolo, quello medio e la paura (ai
## riservati ne serve RESERVED_MORE in più).
const SMALL_RAPPORT := 8.0
const MEDIUM_RAPPORT := 25.0
const FEAR_RAPPORT := 20.0
const RESERVED_MORE := 10.0
## Affetto per essersi aperto (gesto "argomento", Warmth) e umore.
const OPENED_UP := 2.0

const SMALL_FACT := "desiderio_piccolo_"
const MEDIUM_FACT := "desiderio_medio_"
const FEAR_FACT := "confida_paura_"

const LINES := {
	&"desiderio_piccolo": "Una cosa piccola? {desiderio}.",
	&"desiderio_medio": "Quest'anno… {desiderio}. Ma non <<lo dica|dirlo>> in giro.",
	&"desiderio_no": "Cosa mi farebbe piacere? Eh, tante cose. Ma non le racconto al primo che passa.",
	&"confida_paura": "Se proprio <<vuole|vuoi>> saperlo: {paura}.",
	&"confida_paura_no": "Paura, io? [[Di niente.|E <<lei|tu>>, di cosa <<ha|hai>> paura?]]",
}


## Le righe in cima a "Parliamo di…": quello che c'è ancora da chiedergli di lui.
static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var p := s.mind.personality
	if p == null or not s.knowledge.has_met(s.mind.npc_id) or s.mind.regard_for(AgentState.PLAYER_ID) <= MindMemory.GRUDGE:
		return out
	if not s.asked_wish and _next_wish(s) > 0:
		out.append(DialogueOption.make(DialogueOption.Kind.WISH, "Cosa <<le|ti>> farebbe piacere?" if _next_wish(s) == 1 else "E una cosa che <<vorrebbe|vorresti>> davvero, quest'anno?"))
	if not s.asked_fear and not p.fears.is_empty() and not s.knowledge.knows(_fact(FEAR_FACT, s)):
		out.append(DialogueOption.make(DialogueOption.Kind.FEAR, "C'è qualcosa che <<le|ti>> fa paura?"))
	return out


## Il gradino che manca: 1 = piccolo, 2 = medio, 0 = sa già tutto (o non ne ha).
static func _next_wish(s: DialogueSession) -> int:
	var p := s.mind.personality
	if p.wish_small != "" and not s.knowledge.knows(_fact(SMALL_FACT, s)):
		return 1
	if p.wish_medium != "" and not s.knowledge.knows(_fact(MEDIUM_FACT, s)):
		return 2
	return 0


static func choose(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var p := s.mind.personality
	if o.kind == DialogueOption.Kind.FEAR:
		s.asked_fear = true
		if not _trusts(s, FEAR_RAPPORT):
			return _say(s, &"confida_paura_no", ctx, rng)
		return _open_up(s, FEAR_FACT, &"confida_paura", ctx, rng, {"paura": String(Fears.CATALOG.get(p.fears[0], p.fears[0]))})
	s.asked_wish = true
	var step := _next_wish(s)
	if step == 0 or not _trusts(s, SMALL_RAPPORT if step == 1 else MEDIUM_RAPPORT):
		return _say(s, &"desiderio_no", ctx, rng)
	if step == 1:
		return _open_up(s, SMALL_FACT, &"desiderio_piccolo", ctx, rng, {"desiderio": p.wish_small})
	return _open_up(s, MEDIUM_FACT, &"desiderio_medio", ctx, rng, {"desiderio": p.wish_medium})


static func _trusts(s: DialogueSession, needed: float) -> bool:
	return s.rapport() >= needed + (RESERVED_MORE if GoalTalk.is_reserved(s.mind) else 0.0)


static func _open_up(s: DialogueSession, prefix: String, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary) -> String:
	PlayerTalk.gain_affection(s.mind, OPENED_UP, ctx.total_hours(), &"argomento")
	s.learn([_fact(prefix, s)] as Array[StringName], ctx)
	return _say(s, situation, ctx, rng, values)


static func _fact(prefix: String, s: DialogueSession) -> StringName:
	return StringName(prefix + String(s.mind.npc_id))


## Il titolo nel taccuino ("" se il fatto non è di qui).
static func notebook_title(fact_id: String, names: Dictionary) -> String:
	for prefix: String in [SMALL_FACT, MEDIUM_FACT, FEAR_FACT]:
		if not fact_id.begins_with(prefix):
			continue
		var npc := StringName(fact_id.trim_prefix(prefix))
		var path := "res://data/npcs/%s.tres" % npc
		if not names.has(npc) or not ResourceLoader.exists(path):
			return ""
		var p := (load(path) as NpcDefinition).personality
		match prefix:
			SMALL_FACT:
				return "Gli farebbe piacere: %s" % p.wish_small
			MEDIUM_FACT:
				return "Quest'anno vorrebbe: %s" % p.wish_medium
		return "Ha paura di: %s" % Fears.describe(p)
	return ""


static func _say(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary = {}) -> String:
	return s.say_or(situation, ctx, rng, LINES[situation], values)

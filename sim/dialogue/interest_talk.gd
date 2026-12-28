class_name InterestTalk
extends RefCounted
## "Parliamo di…" (logica pura, aiutante di DialogueSession): il giocatore tira fuori
## un tema (Interests) e l'abitante risponde secondo i suoi gusti. Il suo tema
## preferito lo scalda davvero (Warmth: affetto e un ricordo bello che cresce giorno
## dopo giorno), uno che detesta lo annoia e gli rovina un po' la conversazione, gli
## altri gli sono indifferenti. Quello che il giocatore scopre va nel taccuino.
## Ogni tema una volta al giorno con lo stesso abitante. I temi personali si aprono
## solo con un po' di confidenza (Interests.min_rapport).
## Situazioni facoltative `interesse_ama_<tema>`, `interesse_ama`, `interesse_tiepido`,
## `interesse_odia_<tema>`, `interesse_odia`, con ripiego in LINES.

## Affetto (gesto "argomento", Warmth) quando si parla del suo tema preferito.
const LOVED := 3.0
## Umore guadagnato.
const LOVED_MOOD := 3.0
## Affetto perso sul momento con un tema che detesta.
const HATED := -1.5
## Prefissi dei fatti del taccuino: "gusto_<abitante>_<tema>", "detesta_<abitante>_<tema>".
const LIKES_FACT := "gusto_"
const HATES_FACT := "detesta_"

## Le battute per tema, se l'abitante ne ha (scritte così, la copertura delle voci le riconosce).
const OWN := {&"interesse_ama": "interesse_ama_%s", &"interesse_odia": "interesse_odia_%s"}

const LINES := {
	&"interesse_ama": "[[Ah, {tema}! Adesso sì che si ragiona.|{tema}? Me ne <<parli|parla>> pure, che ci passerei le giornate.|Oh, {tema}. Di questo potrei parlare fino a domani.]]",
	&"interesse_tiepido": "[[Mah, {tema}. Non è proprio il mio genere.|{tema}… sì, va be'. Ognuno ha le sue passioni.|Non ci capisco molto, di {tema}.]]",
	&"interesse_odia": "[[{tema}? Per carità, cambiamo discorso.|Ecco, proprio {tema}. Non mi ci far pensare.|No, {tema} no. Mi annoia a morte.]]",
}


## La riga "Parliamo di…" (nelle chiacchiere), se c'è almeno un tema da proporre o
## qualcosa da chiedergli di lui (WishTalk).
static func chat_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	if not topics(s).is_empty() or not WishTalk.options(s).is_empty():
		out.append(DialogueOption.make(DialogueOption.Kind.OPEN_INTERESTS, "Parliamo di…"))
	return out


## I temi da proporre adesso: prima quelli che il giocatore sa che gli piacciono, poi
## gli altri; non quelli già toccati oggi né quelli che chiedono più confidenza.
static func topics(s: DialogueSession) -> Array[StringName]:
	var known: Array[StringName] = []
	var rest: Array[StringName] = []
	var rapport := s.rapport()
	for id: StringName in Interests.TOPICS:
		if done_today(s.mind, id) or rapport < Interests.min_rapport(id):
			continue
		if s.knowledge.knows(fact(LIKES_FACT, s.mind.npc_id, id)):
			known.append(id)
		else:
			rest.append(id)
	return (known + rest).slice(0, Interests.MAX_ROWS)


static func options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = WishTalk.options(s)  # prima di lui: cosa vorrebbe, cosa teme
	for id: StringName in topics(s).slice(0, Interests.MAX_ROWS - out.size()):
		var o := DialogueOption.make(DialogueOption.Kind.INTEREST, Interests.row(id))
		o.act = id
		out.append(o)
	return out


## Ne ha già parlato oggi con il giocatore?
static func done_today(mind: NpcMind, id: StringName) -> bool:
	return float(mind.warmth.get(_key(id), -1.0)) >= Warmth._day(mind._now)


## Il giocatore tira fuori il tema `id`. Restituisce la battuta dell'abitante.
static func talk(s: DialogueSession, id: StringName, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	var now := ctx.total_hours()
	Warmth._roll_day(mind, now)
	mind.warmth[_key(id)] = Warmth._day(now)
	var tema := Interests.label(id)
	var values := {"tema": tema, Challenge.LISTENER: Challenge.LISTENER_PLAYER}
	match Interests.taste(mind, id):
		1:
			PlayerTalk.gain_affection(mind, LOVED, now, &"argomento")
			Warmth.remember_kindness(s, &"shared_interest", now)
			mind.agent.add_mood(LOVED_MOOD)
			s.knowledge.learn(fact(LIKES_FACT, mind.npc_id, id), mind.npc_id, now)
			ReactionRules.react(mind, Reaction.Kind.LIKE, AgentState.PLAYER_ID, now)
			return _say(s, &"interesse_ama", id, ctx, rng, values)
		-1:
			s.soured = true
			mind.relationship_with(AgentState.PLAYER_ID).adjust(HATED, 0.0)
			s.knowledge.learn(fact(HATES_FACT, mind.npc_id, id), mind.npc_id, now)
			return _say(s, &"interesse_odia", id, ctx, rng, values)
	return s.say_or(&"interesse_tiepido", ctx, rng, LINES[&"interesse_tiepido"], values)


## Il fatto del taccuino per un gusto scoperto.
static func fact(prefix: String, npc: StringName, id: StringName) -> StringName:
	return StringName("%s%s_%s" % [prefix, npc, id])


## Il titolo nel taccuino di un fatto di gusto ("" se non lo è).
static func notebook_title(fact_id: String, names: Dictionary) -> String:
	for prefix: String in [LIKES_FACT, HATES_FACT]:
		if not fact_id.begins_with(prefix):
			continue
		var rest := fact_id.trim_prefix(prefix)
		for npc: StringName in names:
			var head := "%s_" % npc
			if rest.begins_with(head) and Interests.is_topic(StringName(rest.trim_prefix(head))):
				var tema := Interests.label(StringName(rest.trim_prefix(head)))
				return ("Gli piace parlare di %s" if prefix == LIKES_FACT else "Non sopporta di parlare di %s") % tema
	return ""


## La sua battuta per il tema: prima quella sua per quel tema, poi quella generica.
static func _say(s: DialogueSession, situation: StringName, id: StringName, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary) -> String:
	var own := StringName(OWN[situation] % id) if OWN.has(situation) else situation
	var text := PlayerTalk.say(s.books, own, s.mind, ctx, rng, &"", values.merged({"tuo_nome": s.mind.player_alias.name if s.mind.player_alias.name != "" else "forestiero"}))
	if text != "":
		s.last_situation = own
		return text
	return s.say_or(situation, ctx, rng, LINES[situation], values)


static func _key(id: StringName) -> StringName:
	return StringName("tema_" + String(id))

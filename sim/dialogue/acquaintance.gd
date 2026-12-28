class_name Acquaintance
extends RefCounted
## Chi conosce il giocatore (logica pura, aiutante di DialogueSession). All'inizio non
## conosce nessuno. Un abitante lo si **conosce di persona** quando si presenta, al
## primo dialogo; di un altro si è **sentito parlare** quando qualcuno ne fa il nome
## (una battuta, una voce, una chiacchierata origliata). Solo di chi si conosce o si è
## sentito nominare si può chiedere, raccontare o inventare qualcosa. Lo stato sta in
## PlayerKnowledge.people; qui ci sono le regole. Vedi docs/schede/11_dialoghi.md,
## sezione 2i.

## Come si legge chi non si è ancora presentato.
const STRANGER := "???"
## Come si chiama nelle frasi chi non si è ancora presentato.
const STRANGER_WORDS := "uno sconosciuto"
## Situazioni di frasario (facoltative) con la battuta di ripiego.
const LINES := {
	&"presentazione": "Non ci conosciamo, mi pare. Io sono {nome}.",
	&"presentazione_no": "Chi sono io non <<la|ti>> riguarda.",
	&"scritto_non_conosci": "E chi sarebbe? <<Lei|Tu>> qui non <<conosce|conosci>> nessuno con quel nome.",
}


## Il giocatore sa chi è `id` (l'ha conosciuto o ne ha sentito parlare)?
static func knows(s: DialogueSession, id: StringName) -> bool:
	return s.knowledge.knows_person(id)


## Si presenta, se è la prima volta. Chi ce l'ha con il giocatore non dice il suo
## nome, e resta uno sconosciuto finché non gli passa. Restituisce la battuta, o "".
static func introduce(s: DialogueSession, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var mind := s.mind
	if s.knowledge.has_met(mind.npc_id):
		return ""
	if mind.regard_for(AgentState.PLAYER_ID) < MindMemory.GRUDGE or mind.hostility_toward(AgentState.PLAYER_ID) != Hostility.Level.NONE:
		return _say(s, &"presentazione_no", ctx, rng)
	s.knowledge.meet(mind.npc_id, ctx.total_hours())
	return _say(s, &"presentazione", ctx, rng, {"nome": mind.display_name})


## L'abitante ha appena detto `line`: di chi ha fatto il nome, il giocatore adesso ha
## sentito parlare. Restituisce gli id nuovi.
static func listen(s: DialogueSession, line: String, hour: float) -> Array[StringName]:
	var fresh: Array[StringName] = []
	if s.knowledge.knows_everyone:
		return fresh
	for id: StringName in mentioned(line, s.names):
		if id != s.mind.npc_id and s.knowledge.hear_of(id, s.mind.npc_id, hour):
			fresh.append(id)
	s.heard_of.append_array(fresh)
	return fresh


## Gli abitanti nominati in `text` (per nome intero, con la maiuscola).
static func mentioned(text: String, names: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	var padded := " %s " % _plain(text)
	for id: StringName in names:
		if padded.contains(" %s " % _plain(String(names[id]))):
			out.append(id)
	return out


## Il testo parla di qualcuno che il giocatore non conosce? (per le domande scritte
## degli argomenti: non si può chiedere "e Renato?" senza sapere chi è Renato)
static func names_a_stranger(s: DialogueSession, text: String) -> bool:
	if s.knowledge.knows_everyone:
		return false
	for id: StringName in mentioned(text, s.names):
		if id != s.mind.npc_id and not s.knowledge.knows_person(id):
			return true
	return false


## Il nome da mostrare sopra un corpo o in una finestra: quello vero solo se si è
## presentato (averne sentito parlare non dice che faccia ha).
static func shown_name(knowledge: PlayerKnowledge, id: StringName, real: String) -> String:
	return real if knows_name(knowledge, id) else STRANGER


## L'avviso di una voce origliata: "Hai sentito Rosa dire a Gigi: …". Chi non si è
## ancora presentato è "uno sconosciuto"; senza `listener_id` (o se parlava al
## giocatore) resta "Hai sentito Rosa dire: …".
static func overheard_text(knowledge: PlayerKnowledge, speaker_id: StringName, speaker_name: String, listener_id: StringName, listener_name: String, what: String) -> String:
	var who := speaker_name if knows_name(knowledge, speaker_id) else STRANGER_WORDS
	if listener_id == &"" or listener_id == LineGrammar.PLAYER or listener_id == AgentState.PLAYER_ID:
		return "Hai sentito %s dire: %s" % [who, what]
	var to := listener_name if knows_name(knowledge, listener_id) else STRANGER_WORDS
	return "Hai sentito %s dire a %s: %s" % [who, to, what]


## Il giocatore sa come si chiama chi ha davanti (si sono presentati)?
static func knows_name(knowledge: PlayerKnowledge, id: StringName) -> bool:
	return knowledge == null or knowledge.has_met(id)


## Toglie la punteggiatura, tiene le maiuscole: "Rosa," -> "Rosa", ma "rosa" non è Rosa.
static func _plain(text: String) -> String:
	var out := ""
	for ch in text:
		out += ch if (ch.to_lower() != ch.to_upper() or ch == " ") else " "
	return out


static func _say(s: DialogueSession, situation: StringName, ctx: WorldContext, rng: RandomNumberGenerator, values: Dictionary = {}) -> String:
	var all := {Challenge.LISTENER: Challenge.LISTENER_PLAYER}
	all.merge(values)
	return s.say_or(situation, ctx, rng, LINES[situation], all)

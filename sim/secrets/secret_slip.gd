class_name SecretSlip
extends RefCounted
## La testimonianza (scheda 18, S3): con "Chiedi di…" su una persona, chi sa un suo
## segreto può lasciarsi scappare qualcosa. Dipende da quanto stima il padrone, da
## quanto stima il giocatore, dal carattere e da quanto ha bevuto. Niente dadi: con
## gli stessi rapporti la risposta è la stessa. Logica pura.

## Stima per il giocatore da cui uno parla di un segreto che non gli è stato affidato.
const TALKS_FROM := 20.0
## Stima per il giocatore da cui tradisce una confidenza o un amico (da sobrio).
const BETRAYS_FROM := 60.0
## Lingua sciolta (SubstanceRules.loose_tongue) da cui parla anche chi non dovrebbe.
const DRUNK := 10.0
## Quanto un pettegolo abbassa le soglie, e quanto le alza un taciturno.
const GOSSIP_SHIFT := 30.0
const SITUATION := &"chiedi_segreto_scappa"
const LINES := {
	&"chiedi_segreto_scappa": "Io non <<Le|ti>> ho detto niente, eh. Ma {voce}.",
}


## Il segreto di `about` che `mind` si lascerebbe scappare con il giocatore, o null.
static func pick(mind: NpcMind, about: StringName, knowledge: PlayerKnowledge, catalog: SecretCatalog) -> Secret:
	for s in catalog.of(about):
		if s.owner_id != about or not s.has_fact() or s.holders().has(mind.npc_id):
			continue
		if SecretRules.belief(mind, s) <= 0.0:
			continue
		if knowledge.has_clue(Clue.heard_id(s.id)) or _already(knowledge, s, mind.npc_id):
			continue
		if SecretRules.level(knowledge, s) >= SecretRules.Level.KNOWS:
			continue
		if would_talk(mind, s):
			return s
	return null


## Ne parlerebbe con il giocatore.
static func would_talk(mind: NpcMind, s: Secret) -> bool:
	var regard := mind.regard_for(AgentState.PLAYER_ID)
	var loose := SubstanceRules.loose_tongue(mind.agent.condition) if mind.agent != null else 0.0
	var shift := (CharacterTraits.gossip_factor(mind.personality) - 1.0) / 0.3 * GOSSIP_SHIFT
	var entrusted := mind.confided.has(s) or mind.regard_for(s.owner_id) >= SocialTalk.PROTECTS_FROM
	if entrusted:
		return loose >= DRUNK or regard >= BETRAYS_FROM - shift
	return loose >= DRUNK or regard >= TALKS_FROM - shift


## Come lo dice: la versione annacquata se c'è (chi parla non dice mai tutto).
static func wording(s: Secret, names: Dictionary) -> String:
	var text := s.vague_as[0] if not s.vague_as.is_empty() else s.told_as
	if text == "":
		text = "{chi} ha qualcosa da nascondere"
	return text.format({"chi": MemoryText.name_of(s.owner_id, names)})


## Gli scappa: la battuta, l'indizio per il giocatore e il ricordo di averlo detto.
static func say(s: DialogueSession, secret: Secret, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	ClueBook.testimony(s.knowledge, secret, s.mind.npc_id, ctx.total_hours())
	var values := {"voce": wording(secret, s.names), "chi": MemoryText.name_of(secret.owner_id, s.names),
		Challenge.LISTENER: Challenge.LISTENER_PLAYER}
	return s.say_or(SITUATION, ctx, rng, LINES[SITUATION], values)


static func _already(knowledge: PlayerKnowledge, s: Secret, speaker: StringName) -> bool:
	var written := s.clue_for(Clue.Kind.TESTIMONY, speaker)
	return written != null and knowledge.has_clue(written.id)

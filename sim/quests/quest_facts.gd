class_name QuestFacts
extends RefCounted
## I VALORI che le condizioni delle missioni leggono (SceneGate.holds): gli stessi delle
## scene scritte a mano (SceneFacts), più quello che serve solo alle missioni. Con una
## mente sono i valori di quel dialogo (stima, fiducia, chi c'è); senza, solo quello che
## riguarda il giocatore (indizi, segreti, oggetti, scene vissute): bastano per i passi
## del menu e per i finali che si chiudono da soli. Logica pura.


static func collect(mind: NpcMind, ctx: WorldContext, knowledge: PlayerKnowledge, player: AgentState, here: StringName = &"") -> Dictionary:
	var book: SceneBook = ctx.scenes if ctx != null else null
	var values: Dictionary
	if mind != null:
		values = SceneFacts.collect(mind, ctx, knowledge, player, here, book, null, ctx.debts if ctx != null else null)
	else:
		values = SceneFacts.without_mind(ctx, knowledge, player, book)
	values[SceneGate.DENOUNCED] = denounced(ctx.secrets if ctx != null else null)
	return values


## I segreti che il giocatore ha denunciato all'appuntato, e lui l'ha presa sul serio
## (SecretTalk.denounce).
static func denounced(secrets: SecretBook) -> Array[StringName]:
	var out: Array[StringName] = []
	if secrets == null:
		return out
	for id: StringName in secrets.fired:
		if secrets.has_fired(id, SecretTalk.DENOUNCED):
			out.append(id)
	return out

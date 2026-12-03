class_name ExamCouch
extends StaticBody3D
## Il lettino dell'ambulatorio (scheda 14, N6): col tasto E il giocatore si sdraia e, se
## il medico è lì (Medicine.doctor_in), si fa visitare. Paga la visita (Money.pay, al
## medico) e la cura la decide Medicine.treat(); il fatto passa da RumorBus come ogni
## fatto. Messo da tools/modelli/genera_paese.py dai `mobili` dell'ambulatorio.

## Quello che si legge in basso (un avviso, non una battuta di dialogo).
const TEXT := {
	"manca": "Il dottore non c'è. Riceve il martedì e il venerdì mattina.",
	"soldi": "La visita costa %d €: non li hai.",
	Medicine.CURED: "%s ti visita, borbotta in latino e ti fa bere una cosa orrenda. Il malessere passa. (−%d €)",
	Medicine.PATCHED: "%s ti rimette in sesto: \"Vedremo, vedremo.\" (−%d €)",
	Medicine.HEALTHY: "%s ti visita da capo a piedi: \"Lei non ha niente. Per ora.\" (−%d €)",
}

@export var display_name := "Lettino"
## Il luogo dell'ambulatorio (quello dove lavora il medico).
@export var place_id: StringName = &"ambulatorio"


func interaction_hint() -> String:
	return "E: farsi visitare (%s, %d €)" % [display_name.to_lower(), Medicine.FEE]


func interact(by: Node) -> void:
	var agent: AgentState = by.get(&"agent") if by != null else null
	if agent == null or agent.id != AgentState.PLAYER_ID:
		return
	var doctor_id := Medicine.doctor_in(WorldState.minds, WorldState.npc_places, place_id)
	if doctor_id == &"":
		UsableFixture._toast(by, TEXT["manca"])
		return
	var doctor: NpcMind = WorldState.minds[doctor_id]
	if not Money.pay(agent, doctor.agent, Medicine.FEE):
		UsableFixture._toast(by, TEXT["soldi"] % Medicine.FEE)
		return
	var outcome := Medicine.treat(agent.condition, GameClock.time.total_hours)
	UsableFixture._toast(by, TEXT[outcome] % [doctor.first_name(), Medicine.FEE])
	RumorBus.report(RumorBus.make_fact(doctor_id, Medicine.VERB, AgentState.PLAYER_ID, place_id, Medicine.WEIGHT), [doctor_id] as Array[StringName])

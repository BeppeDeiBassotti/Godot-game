class_name CompanyConsideration
extends Consideration
## Quanto gli va la compagnia che c'è nel suo luogo: 0 se non c'è nessun altro NPC,
## 1 se sono persone che stima, meno se c'è qualcuno che non sopporta
## (MindMemory.company, vedi docs/schede/07_ricordi_e_scelte.md).


func input(mind: NpcMind, ctx: WorldContext) -> float:
	return MindMemory.company(mind, ctx.others_at_same_place(mind.npc_id))

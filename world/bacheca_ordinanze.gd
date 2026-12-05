class_name OrdinanceBoard
extends StaticBody3D
## La bacheca delle ordinanze davanti al municipio (scheda 17): sul modello niente
## scritte (il giocatore le trovava brutte, 05/12/2026); col tasto E il giocatore legge
## i manifesti in vigore (OrdinanceBook, in WorldState.ordinances): le ordinanze finiscono nel taccuino (`ordinanza_<id>`), come
## quando gliele spiega il sindaco o gliele fa pagare l'appuntato.
## Messa da tools/modelli/genera_paese.py (BACHECA_ORDINANZE). La stessa scena fa
## anche la bacheca della piazza (`kind` = &"paese"): appuntamenti della settimana,
## chi cerca qualcosa, avvisi. Cosa c'è scritto lo decide NoticeBoard (sim/world/),
## la finestra che si apre con E è ui/notice_screen.gd.

## Quale bacheca: NoticeBoard.ORDINANCES (municipio) o NoticeBoard.VILLAGE (piazza).
@export var kind: StringName = NoticeBoard.ORDINANCES


func interaction_hint() -> String:
	return "E: leggere la bacheca"


func interact(by: Node) -> void:
	var agent: AgentState = by.get(&"agent") if by != null else null
	if agent == null or agent.id != AgentState.PLAYER_ID:
		return
	var posted := _in_force()
	if kind == NoticeBoard.ORDINANCES:
		var now: float = GameClock.time.total_hours
		for def in posted:
			WorldState.player_knowledge.learn(StringName("ordinanza_%s" % def.id), &"", now)
	NoticeScreen.open_for(by, String(NoticeBoard.TITLES.get(kind, "Bacheca")), NoticeBoard.sheets(kind, posted, GameClock.time.day(), WorldState.minds))


func _in_force() -> Array[OrdinanceDefinition]:
	var book: OrdinanceBook = WorldState.ordinances
	return book.in_force(GameClock.time.day()) if book != null else ([] as Array[OrdinanceDefinition])

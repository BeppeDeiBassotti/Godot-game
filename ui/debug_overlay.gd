extends CanvasLayer
## Modalità debug (F3): strumento di design, solo per sviluppo.
## F3 passa da una modalità all'altra:
##   COMPATTA (all'avvio): orologio e una riga per NPC, piccola, in alto a sinistra;
##   COMPLETA: bisogni, punteggi utility, inventari e animazioni;
##   NASCOSTA.
## TODO(milestone 2): grafo delle relazioni e memorie sopra la testa degli NPC.

enum Mode { COMPATTA, COMPLETA, NASCOSTA }

var mode: Mode = Mode.COMPATTA

@onready var panel: PanelContainer = $Panel
@onready var label: Label = $Panel/Label


func _ready() -> void:
	mode = Mode.COMPATTA if OS.is_debug_build() else Mode.NASCOSTA
	_apply_mode()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_debug"):
		mode = ((mode + 1) % Mode.size()) as Mode
		_apply_mode()


func _apply_mode() -> void:
	visible = mode != Mode.NASCOSTA
	# Riduce il pannello alla dimensione del testo nuovo.
	panel.reset_size()


func _process(_delta: float) -> void:
	if not visible:
		return
	var lines: PackedStringArray = []
	if mode == Mode.COMPATTA:
		_compact(lines)
	else:
		_full(lines)
	var text := "\n".join(lines)
	if text != label.text:
		label.text = text
		panel.reset_size()


func _compact(lines: PackedStringArray) -> void:
	lines.append("%s  x%.0f" % [GameClock.time.formatted(), GameClock.speed])
	for mind: NpcMind in WorldState.minds.values():
		var doing := mind.current.display_name if mind.current != null else "-"
		lines.append("%s: %s · umore %.0f · affetto %.0f" % [mind.display_name.get_slice(" ", 0), doing, mind.satisfaction, mind.affection_for(AgentState.PLAYER_ID)])
	lines.append("F3 dettagli")


func _full(lines: PackedStringArray) -> void:
	lines.append("%s, %s   (velocità x%.0f)" % [GameClock.time.formatted(), GameClock.time.season(), GameClock.speed])
	var houses: PackedStringArray = []
	for h: Household in WorldState.households.values():
		houses.append("%s: dispensa %d%s%s" % [h.owner_id, h.pantry, " · luce" if h.lights_on else "", " · chiusa" if h.door_locked else ""])
	lines.append("Case: " + "  |  ".join(houses))
	if not WorldState.stuck_log.is_empty():
		var last: Dictionary = WorldState.stuck_log[-1]
		lines.append("Bloccati finora: %d (ultimo: %s verso %s)" % [WorldState.stuck_log.size(), last["npc"], last["target"]])
	lines.append("Coesione %.0f   Verità emersa %.0f" % [WorldState.cohesion(), WorldState.truth_emerged()])
	var player := get_tree().get_first_node_in_group(&"player") as Character
	if player != null and player.inventory != null:
		lines.append("Il tuo inventario: %s" % player.inventory.summary())
	if player != null:
		_nature(lines, player)
	var bodies: Dictionary = {}  # npc_id -> Character
	for node in get_tree().get_nodes_in_group(&"npc"):
		var c := node as Character
		if c != null:
			bodies[c.character_id] = c
	for mind: NpcMind in WorldState.minds.values():
		lines.append("")
		var doing := mind.current.display_name if mind.current != null else "-"
		lines.append("[%s] %s -> %s  (ora @%s)" % [mind.display_name, doing, mind.current_target, WorldState.npc_places.get(mind.npc_id, &"")])
		var cooldown := ""
		if mind.last_player_affection_gain >= 0.0:
			var left := PlayerTalk.AFFECTION_COOLDOWN_HOURS - (GameClock.time.total_hours - mind.last_player_affection_gain)
			if left > 0.0:
				cooldown = " (prossimo aumento tra %.0f min di gioco)" % (left * 60.0)
		lines.append("  soddisfazione %.0f (tende a %.0f) · affetto %.0f%s" % [mind.satisfaction, mind.satisfaction_target(), mind.affection_for(AgentState.PLAYER_ID), cooldown])
		var needs: PackedStringArray = []
		for n: Need in mind.needs.values():
			needs.append("%s %.0f" % [n.id, n.value])
		lines.append("  bisogni: " + ", ".join(needs))
		var scores: PackedStringArray = []
		for id: StringName in mind.last_scores:
			scores.append("%s %.2f" % [id, mind.last_scores[id]])
		lines.append("  utility: " + ", ".join(scores))
		var rel: Relationship = mind.relationships.get(AgentState.PLAYER_ID)
		var talked := 0
		for st: Dictionary in mind.topic_progress.values():
			if int(st.get("level", 0)) > 0:
				talked += 1
		lines.append("  ricordi: %d · fiducia %.0f · sospetto %.0f · argomenti aperti con te: %d" % [mind.memory.memories.size(), mind.trust_for(AgentState.PLAYER_ID), rel.suspicion if rel != null else 0.0, talked])
		var aw: Awareness = mind.awareness.get(AgentState.PLAYER_ID)
		var hostility := mind.hostility_toward(AgentState.PLAYER_ID)
		if aw != null or hostility != Hostility.Level.NONE:
			lines.append("  ti percepisce %.2f%s%s · %s · furti da notare: %d" % [
				aw.level if aw != null else 0.0,
				" (VISTO)" if aw != null and aw.detected else "",
				" · sa che sei in casa" if aw != null and aw.known_in_house != &"" else "",
				Hostility.NAMES[hostility], mind.stolen_items.size()])
		var body: Character = bodies.get(mind.npc_id)
		if body != null and body.inventory != null:
			var anim_name: StringName = body.model.anim.assigned_animation if body.model != null else &""
			lines.append("  inventario: %s · animazione: %s" % [body.inventory.summary(), anim_name])
		var nav: Variant = body.get(&"navigation") if body != null else null
		if nav is NpcNavigation:
			lines.append("  cammino: %s" % (nav as NpcNavigation).debug_text())
	lines.append("")
	lines.append("F3 nascondi · E raccogli/parla · G posa · Esc libera il mouse")


## Natura: mese, com'è il posto dove sei e cosa ci può nascere adesso; la tua salute.
func _nature(lines: PackedStringArray, player: Character) -> void:
	var month := NatureWorld.month()
	var h := NatureWorld.habitat_at(player.global_position)
	lines.append("Natura: %s · %s%s" % [NatureCalendar.month_name(month), h.describe(),
		"" if NatureWorld.terrain() != null else " (zone stimate: manca TerrainZones)"])
	var c := ForageLogic.candidates(NatureSpecies.all(), h, month, true)
	var names: PackedStringArray = []
	for s: NatureSpecies in c:
		names.append(s.common_name)
	lines.append("  qui ora: " + (", ".join(names) if not names.is_empty() else "niente"))
	if player.agent != null:
		var cond := player.agent.condition
		var eff: PackedStringArray = []
		for e in cond.active_effects(GameClock.time.total_hours):
			eff.append(String(e))
		lines.append("  salute %.0f%s%s" % [cond.health, (" · " + ", ".join(eff)) if not eff.is_empty() else "",
			" · qualcosa in incubazione" if cond.incubating(GameClock.time.total_hours) else ""])

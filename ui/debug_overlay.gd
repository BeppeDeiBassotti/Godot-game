extends CanvasLayer
## Modalità debug (F3): strumento di design, solo per sviluppo.
## F3 passa da una modalità all'altra:
##   NASCOSTA (all'avvio: lo stesso riassunto, più chiaro, è nel Tab, ui/village_panel.gd);
##   COMPATTA: orologio e una riga per NPC, piccola, in alto a sinistra;
##   COMPLETA: scheda dell'NPC più vicino (bisogni a barre, cosa fa e perché,
##     a cosa pensa, cosa ricorda, cosa pensa di te) e una riga per gli altri;
## TODO(strumenti): grafo delle relazioni e memorie sopra la testa degli NPC.

enum Mode { COMPATTA, COMPLETA, NASCOSTA }

var mode: Mode = Mode.NASCOSTA

@onready var panel: PanelContainer = $Panel
@onready var label: Label = $Panel/Label


func _ready() -> void:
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
	lines.append("%s  x%.0f" % [GameClock.time.formatted(), GameClock.speed * GameClock.game_speed])
	for mind: NpcMind in WorldState.minds.values():
		var doing := mind.current.display_name if mind.current != null else "-"
		lines.append("%s: %s · umore %.0f · affetto %.0f" % [mind.first_name(), doing, mind.satisfaction, mind.affection_for(AgentState.PLAYER_ID)])
	_deaths(lines)
	lines.append_array(Director.describe(false))
	lines.append("F3 dettagli")


func _full(lines: PackedStringArray) -> void:
	lines.append("%s, %s   (velocità x%.0f)" % [GameClock.time.formatted(), GameClock.time.season(), GameClock.speed * GameClock.game_speed])
	var skip: Dictionary = WorldState.skipping.last
	if not skip.is_empty():
		lines.append("Ultimo salto di tempo: da %s a %s (%.0f ore in %d ms)" % [Agenda.clock(skip["from"]), Agenda.clock(skip["to"]), float(skip["to"]) - float(skip["from"]), int(skip["ms"])])
	lines.append_array(Director.describe(true))
	var houses: PackedStringArray = []
	for h: Household in WorldState.households.values():
		houses.append("%s: dispensa %d%s%s" % [", ".join(h.members), h.pantry, " · luce" if h.lights_on else "", " · chiusa" if h.door_locked else ""])
	lines.append("Case: " + "  |  ".join(houses))
	lines.append("Luci accese: %s" % (", ".join(WorldState.lights.lit.keys()) if not WorldState.lights.lit.is_empty() else "nessuna"))
	var shops: PackedStringArray = []
	for id: StringName in WorldState.shops:
		shops.append("%s %s" % [MemoryText.pretty(id), "aperta" if WorldState.shops[id] else "chiusa"])
	if not shops.is_empty():
		lines.append("Botteghe: " + "  |  ".join(shops))
	if not WorldState.stuck_log.is_empty():
		var last: Dictionary = WorldState.stuck_log[-1]
		lines.append("Bloccati finora: %d (ultimo: %s verso %s)" % [WorldState.stuck_log.size(), last["npc"], last["target"]])
	# la coesione la dà il regista (stima media, Director.describe): qui solo la verità
	lines.append("Verità emersa %.0f" % WorldState.truth_emerged())
	var player := get_tree().get_first_node_in_group(&"player") as Character
	if player != null and player.inventory != null:
		lines.append("Il tuo inventario: %s" % player.inventory.summary())
	if player != null and player.agent != null and player.agent.carrying != null:
		var held := player.agent.carrying
		lines.append("Afferrato: %s (%.1f kg)%s%s" % [held.display_name, held.weight,
			(" · di %s" % held.owner_id) if held.owner_id != &"" and held.owner_id != player.character_id else "",
			" · portato via" if player.agent.carrying_away else ""])
	if player != null:
		_nature(lines, player)
	var lungo := get_tree().get_first_node_in_group(&"lungo") as Stalker
	if not WorldState.stalker_enabled:
		lines.append("Il Lungo: spento (menu di pausa)")
	else:
		lines.append("Il Lungo: %s%s" % [WorldState.stalker.describe(),
			(" · ti segue (%s)" % Stalker.Phase.keys()[lungo.phase].to_lower()) if lungo != null and lungo.haunting else ""])
	lines.append("Arena degli zombie: %s" % WorldState.waves.describe())
	if player != null:
		lines.append("Stanza: " + _room_line(player))
	lines.append("Legge: %s" % WorldState.law.describe(GameClock.time.total_hours))
	lines.append("Debiti: %s" % WorldState.debts.describe(GameClock.time.total_hours))
	lines.append("Ordinanze: %s" % WorldState.ordinances.describe(GameClock.time.day(), GameClock.time.total_hours))
	lines.append("Missioni: %s · funghi %s" % [WorldState.quests.describe(), "riconosciuti" if MushroomLore.recognises(WorldState.player_knowledge) else "sconosciuti (manca la guida)"])
	lines.append("Casa della zia: %s" % RenovationRules.describe(WorldState.house_jobs, WorldState.house))
	lines.append("Scene: %s" % WorldState.scene_works.describe())
	var bodies: Dictionary = {}  # npc_id -> Character
	for node in get_tree().get_nodes_in_group(&"npc"):
		var c := node as Character
		if c != null:
			bodies[c.character_id] = c
	# Scheda lunga per l'NPC più vicino a te, una riga per gli altri.
	var focus := _focus_id(player, bodies)
	var names: Dictionary = {}  # npc_id -> nome breve, per raccontare i ricordi
	for mind: NpcMind in WorldState.minds.values():
		names[mind.npc_id] = mind.first_name()
	for mind: NpcMind in WorldState.minds.values():
		if mind.npc_id == focus:
			lines.append("")
			NpcCard.detailed(lines, mind, WorldState.npc_places.get(mind.npc_id, &""), names, WorldState.make_context())
			# i suoi segreti (scheda 18): quanto ne sai tu e quanto sono usciti
			for s in mind.secrets:
				lines.append("  segreto%s: %s · tu: %s · uscito %.0f%s" % [" (bozza)" if s.draft else "", s.shown_title(true),
					SecretRules.LEVEL_NAMES[WorldState.secret_level(s)], WorldState.secret_exposure(s),
					"" if s.owner_id == mind.npc_id else " · di %s" % s.owner_id])
				var pact: Dictionary = WorldState.secrets.pacts.get(SecretTalk.pact_key(s, mind.npc_id), {})
				if not pact.is_empty():
					lines.append("    patto: %s%s%s" % [pact.get("kind", ""), " ×%d" % int(pact["count"]) if pact.has("count") else "",
						" (rotto)" if pact.has("broken") else ""])
				var fret := SecretAftermath.worry(WorldState.secrets, s, mind.npc_id, WorldState.secret_exposure(s),
					s.owner_id == mind.npc_id and WorldState.player_knowledge.has_clue(Clue.confessed_id(s.id)))
				if fret > 0.0:
					lines.append("    in pensiero: %.0f%%" % (fret * 100.0))
				var after := SecretAftermath.describe(WorldState.secrets, s)
				if after != "":
					lines.append("    " + after)
			var covert := CovertRules.describe(mind, GameClock.time.total_hours, GameClock.time.day())
			if covert != "":
				lines.append("  " + covert)
			var body: Character = bodies.get(mind.npc_id)
			if body != null and body.inventory != null:
				var anim_name: StringName = body.model.anim.assigned_animation if body.model != null else &""
				lines.append("  inventario: %s · animazione: %s" % [body.inventory.summary(), anim_name])
			var nav: Variant = body.get(&"navigation") if body != null else null
			if nav is NpcNavigation:
				lines.append("  cammino: %s" % (nav as NpcNavigation).debug_text())
			var cooldown := _affection_cooldown(mind)
			if cooldown != "":
				lines.append("  " + cooldown)
	lines.append("")
	for mind: NpcMind in WorldState.minds.values():
		if mind.npc_id != focus:
			NpcCard.short(lines, mind)
	_deaths(lines)
	lines.append("")
	lines.append("F3 nascondi · E raccogli/parla · G posa · Esc libera il mouse")


## In che stanza sei, di chi è e come ci stai agli occhi del padrone (RoomRules).
func _room_line(player: Character) -> String:
	var room := player.current_room
	var host: NpcMind = WorldState.minds.get(room.owner_id) if room != null else null
	if host == null:
		return RoomRules.describe(room, RoomRules.Verdict.FREE, GameClock.time.hour(), room == null or WorldState.property.room_open(room))
	return RoomRules.describe(room, WorldState.property.room_verdict(host, player.character_id, room), GameClock.time.hour(), WorldState.property.room_open(room))


## I morti del paese (per sempre: WorldState.deaths), di cosa e per mano di chi.
func _deaths(lines: PackedStringArray) -> void:
	for id: StringName in WorldState.deaths.dead:
		var d: Dictionary = WorldState.deaths.dead[id]
		var mind: NpcMind = WorldState.dead_minds.get(id)
		var who := mind.first_name() if mind != null else String(id)
		lines.append("MORTO: %s (%s%s)" % [who, d["cause"], (", da " + String(d["killer"])) if d["killer"] != "" else ""])


## L'NPC più vicino al giocatore (quello di cui mostrare la scheda lunga).
func _focus_id(player: Character, bodies: Dictionary) -> StringName:
	var best: StringName = &""
	var best_d := INF
	for id: StringName in bodies:
		var d := 0.0 if player == null else player.global_position.distance_squared_to((bodies[id] as Character).global_position)
		if d < best_d:
			best_d = d
			best = id
	return best


func _affection_cooldown(mind: NpcMind) -> String:
	if mind.last_player_affection_gain < 0.0:
		return ""
	var left := PlayerTalk.AFFECTION_COOLDOWN_HOURS - (GameClock.time.total_hours - mind.last_player_affection_gain)
	return "prossimo aumento di affetto tra %.0f min di gioco" % (left * 60.0) if left > 0.0 else ""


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
		var drugs := SubstanceRules.describe(cond, GameClock.time.total_hours)
		if drugs != "":
			lines.append("  sostanze: " + drugs)

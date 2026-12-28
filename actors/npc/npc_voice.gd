class_name NpcVoice
extends RefCounted
## Le battute che un NPC dice ad alta voce per quello che succede intorno: un furto
## visto, una cosa sparita, uno trovato in casa, il grado di ostilità verso il giocatore,
## e le battute chieste da un evento del regista. Qui si sceglie solo cosa dire; cosa
## pensa lo decide la mente. Tolto da npc.gd per tenerlo leggibile (come NpcDoorVisit).

## Secondi prima di poter ripetere una battuta di reazione (sospetto, furto).
const REACT_SAY_SECONDS := 5.0
## Secondi tra una battuta e l'altra in un botta e risposta tra abitanti.
const SECONDS_PER_LINE := 3.0
## Entro questi metri il giocatore sente quello che due abitanti si dicono.
const HEAR_RADIUS := 9.0
## Situazioni del frasario per ogni grado di ostilità.
const SITUATIONS := {
	Hostility.Level.SUSPICIOUS: &"furto_sospetto",
	Hostility.Level.WARNING: &"furto_avvertimento",
	Hostility.Level.HOSTILE: &"furto_ostile",
	Hostility.Level.FLEEING: &"furto_fuga",
}

## Entro questi metri il giocatore "gli passa vicino" (PassingTalk).
const PASS_RADIUS := 5.0
## Sopra questa velocità, con lo scatto premuto, il giocatore sta correndo.
const RUN_SPEED := 4.0
## Secondi tra due controlli del passaggio (il contesto costa).
const PASS_CHECK_SECONDS := 1.0

var _npc: Npc
var _quiet_left := 0.0
var _pass_check_left := 0.0


func _init(npc: Npc) -> void:
	_npc = npc
	WorldState.theft_witnessed.connect(_on_theft_witnessed)
	WorldState.thing_missed.connect(_on_thing_missed)
	WorldState.intruder_found.connect(_on_intruder_found)
	WorldState.thing_meddled.connect(_on_thing_meddled)
	WorldState.yard_event.connect(_on_yard_event)
	WorldState.room_event.connect(_on_room_event)
	WorldState.hit_reported.connect(_on_hit_reported)
	WorldState.armed_seen.connect(_on_armed_seen)
	WorldState.agent_died.connect(_on_agent_died)
	WorldState.corpse_found.connect(_on_corpse_found)
	Director.line_said.connect(_on_line_said)
	RumorBus.lines_spoken.connect(_on_lines_spoken)


func tick(delta: float) -> void:
	_quiet_left -= delta
	_pass_check_left -= delta


## Il giocatore gli passa vicino senza parlargli: un saluto, "ancora lei?" o un commento
## su quello che fa. Cosa dire e ogni quanto lo decide PassingTalk; qui solo la distanza.
func passing(player: Character) -> void:
	if _pass_check_left > 0.0 or not can_speak():
		return
	if player.global_position.distance_to(_npc.global_position) > PASS_RADIUS:
		return
	_pass_check_left = PASS_CHECK_SECONDS
	if not PassingTalk.is_due(_npc.mind, GameClock.time.total_hours):
		return
	if player.has_method(&"controls_locked") and player.call(&"controls_locked"):
		return  # sta parlando con qualcuno o ha una finestra aperta
	var doing := &""
	if player.is_crouching:
		doing = PassingTalk.CROUCHING
	elif player.wants_sprint and player.horizontal_speed() > RUN_SPEED:
		doing = PassingTalk.RUNNING
	var said := PassingTalk.remark(_npc.mind, WorldState.make_context(), doing)
	if said.is_empty():
		return
	var situation: StringName = said["situation"]
	_npc.say_line(LineGrammar.finish(_npc.line_for(situation, PassingTalk.LINES[situation]), said["values"]))
	hush(2.0)


func can_speak() -> bool:
	return _quiet_left <= 0.0


## Sta zitto per un po' (in multipli del tempo normale tra due reazioni).
func hush(times: float = 1.0) -> void:
	_quiet_left = REACT_SAY_SECONDS * times


## Dice la battuta per un grado di ostilità, se non ha appena parlato.
func react(level: Hostility.Level) -> void:
	if not can_speak():
		return
	_npc.say_line(reaction_line(level))
	hush()


## Battuta per un grado di ostilità: dal frasario (situazioni furto_sospetto,
## furto_avvertimento, furto_ostile, furto_fuga) o quella di ripiego. Se `other_id`
## gli ha messo le mani addosso le battute sono quelle della rissa (rissa_<grado>, Assault).
func reaction_line(level: Hostility.Level, other_id: StringName = AgentState.PLAYER_ID) -> String:
	var rel: Relationship = _npc.mind.relationships.get(other_id)
	var fight := Assault.situation_for(level)
	if fight != &"" and rel != null and rel.has_tag(Assault.TAG):
		return _npc.line_for(fight, Assault.LINES[fight], other_id)
	# gli ha toccato una bestia: non è un furto, niente "ridammelo" (AnimalHarm)
	var beast := AnimalHarm.situation_for(_npc.mind, other_id, level)
	if beast != &"":
		return _npc.line_for(beast, AnimalHarm.LINES[beast], other_id)
	# ha paura per un'arma, non per un furto: non grida "al ladro" (ArmedRules)
	var armed := ArmedRules.situation_for(_npc.mind, other_id, level)
	if armed != &"":
		return _npc.line_for(armed, ArmedRules.FEAR_LINES[armed], other_id)
	if not SITUATIONS.has(level):
		return "..."
	# la roba non era sua: non dice "ridammelo", dice "non è tuo, mettilo a posto"
	var victim := Offense.victim_of_theft(_npc.mind, other_id)
	var situation := StringName(String(SITUATIONS[level]).replace("furto_", "furto_altrui_"))
	if victim != &"" and Offense.LINES.has(situation) and not Offense.wronged_me(_npc.mind, other_id):
		return LineGrammar.finish(_npc.line_for(situation, Offense.LINES[situation], other_id), {"padrone": first_name_of(victim)})
	return _npc.line_for(SITUATIONS[level], Hostility.DEFAULT_LINES[level], other_id)


## L'hanno colto a rubare, o ha visto un furto: lo dice subito.
func caught(thief_id: StringName) -> void:
	_npc.say_line(reaction_line(_npc.mind.hostility_toward(thief_id)))
	hush()


## Ha visto qualcuno prendere roba di un altro (o sua, da casa o da terra).
func _on_theft_witnessed(thief_id: StringName, _victim_id: StringName, witnesses: Array[StringName]) -> void:
	if witnesses.has(_npc.mind.npc_id):
		caught(thief_id)


## Qualcuno ha colpito qualcun altro: la vittima e chi ha visto lo dicono subito.
func _on_hit_reported(attacker_id: StringName, victim_id: StringName, knocked_out: bool, reactions: Dictionary) -> void:
	var me := _npc.mind.npc_id
	if not reactions.has(me):
		return
	var situation := &""
	if me == victim_id and knocked_out:
		situation = &"rissa_a_terra"
	elif me != victim_id and reactions[me] == Hostility.Level.ATTACKING:
		situation = &"rissa_difende"
	if situation != &"":
		_npc.say_line(_npc.line_for(situation, Assault.LINES[situation], attacker_id))
	else:
		_npc.say_line(reaction_line(reactions[me] as Hostility.Level, attacker_id))
	hush()


## Un abitante è morto: chi è lì vicino e sveglio lo dice (Mortality.LINES).
func _on_agent_died(npc_id: StringName, _killer_id: StringName) -> void:
	var me := _npc.mind
	if npc_id == me.npc_id or me.is_dead() or me.is_asleep() or me.is_knocked_out():
		return
	var pos: Variant = WorldState.npc_positions.get(me.npc_id)
	var dead_body: Variant = null
	for c in _npc.get_tree().get_nodes_in_group(&"character"):
		if c is Character and (c as Character).character_id == npc_id:
			dead_body = (c as Character).global_position
	if not (pos is Vector3 and dead_body is Vector3) or (pos as Vector3).distance_to(dead_body) > Mortality.SEE_DISTANCE:
		return
	_npc.say_line(_npc.line_for(&"morto_trovato", Mortality.LINES[&"morto_trovato"]))
	hush(3.0)


## Ha trovato un corpo a terra: lo grida.
func _on_corpse_found(npc_id: StringName, _dead_id: StringName) -> void:
	if npc_id != _npc.mind.npc_id:
		return
	_npc.say_line(_npc.line_for(&"morto_trovato", Mortality.LINES[&"morto_trovato"]))
	hush(2.0)


## Ha visto il giocatore con un'arma addosso (ArmedRules) o conciato (SubstanceSight),
## da WorldState: glielo dice.
func _on_armed_seen(npc_id: StringName, situation: StringName, values: Dictionary) -> void:
	if npc_id != _npc.mind.npc_id or not can_speak():
		return
	var fallback: String = WorldTalk.LINES.get(situation, SubstanceSight.LINES.get(situation, SubstanceHabits.LINES.get(situation, Ordinances.LINES.get(situation, Terror.LINES.get(situation, AlarmRules.LINES.get(situation, Fears.LINES.get(situation, Panic.LINES.get(situation, Relapse.LINES.get(situation, "")))))))))
	_npc.say_line(LineGrammar.finish(_npc.line_for(situation, fallback), values))
	hush(2.0)


## Un botta e risposta tra abitanti (una chiacchierata, la sfida per una cosa d'altri):
## dice le sue battute al suo turno, una ogni SECONDS_PER_LINE.
func _on_lines_spoken(lines: Array[Dictionary]) -> void:
	if WorldState.skipping.active:
		return  # chiacchiere delle ore saltate: fuori scena, non si sentono
	var mine := false
	for i in lines.size():
		var line: Dictionary = lines[i]
		if line["who"] != _npc.mind.npc_id:
			continue
		mine = true
		var situation: StringName = line["situation"]
		var values: Dictionary = line["values"]
		var listener := StringName(values.get(Challenge.LISTENER, LineGrammar.PLAYER))
		var text := LineGrammar.finish(_npc.line_for(situation, line["fallback"], listener), values)
		if i == 0:
			_speak(text, line.get("memory"), listener)
		else:
			_npc.get_tree().create_timer(i * SECONDS_PER_LINE).timeout.connect(_speak.bind(text, line.get("memory"), listener))
	if mine:
		hush(lines.size() * SECONDS_PER_LINE / REACT_SAY_SECONDS)


## Dice una battuta di un copione; se racconta una voce e il giocatore è a portata
## d'orecchio, la sente anche lui (WorldState.overhear).
func _speak(text: String, memory: Variant, listener: StringName = &"") -> void:
	if not is_instance_valid(_npc) or not _npc.is_inside_tree():
		return
	_npc.say_line(text)
	var player := _npc.get_tree().get_first_node_in_group(&"player") as Node3D
	if memory is Memory and player != null and player.global_position.distance_to(_npc.global_position) <= HEAR_RADIUS:
		WorldState.overhear(memory, _npc.mind.npc_id, listener)


## Ha visto qualcuno con in mano una cosa d'altri, portarsela via o rimetterla a posto
## (WorldProperty): lo dice, con le parole giuste secondo di chi è la cosa.
func _on_thing_meddled(taker_id: StringName, owner_id: StringName, item_id: StringName, lines: Dictionary) -> void:
	var me := _npc.mind.npc_id
	if not lines.has(me):
		return
	var def := ItemDefinition.find(item_id)
	var what: String = def.display_name if def != null else String(item_id).replace("_", " ")
	var situation: StringName = lines[me]
	var values := {"oggetto": MemoryText.that(what), "padrone": first_name_of(owner_id)}
	_npc.say_line(LineGrammar.finish(_npc.line_for(situation, Offense.LINES[situation], taker_id), values))
	_npc.look_at_for(taker_id, 2.5)
	hush()


## Qualcuno è fermo da un pezzo attorno a casa sua (YardRules): lo saluta, gli chiede
## cosa ci fa, lo manda via.
func _on_yard_event(owner_id: StringName, who: StringName, situation: StringName) -> void:
	if owner_id != _npc.mind.npc_id:
		return
	_npc.say_line(_npc.line_for(situation, YardRules.LINES[situation], who))
	_npc.look_at_for(who, 2.5)
	hush()
	# "cosa ci fai lì?": viene a chiedertelo da vicino e apre il dialogo
	if situation == YardRules.SITUATIONS[YardRules.Event.ASK] and who == AgentState.PLAYER_ID:
		_npc.approach.call_over(_npc._player())


## L'ha visto in una stanza di casa sua dove non deve stare (RoomRules): lo rimanda di
## là, gli chiede cosa cerca, lo mette alla porta.
func _on_room_event(owner_id: StringName, who: StringName, situation: StringName, room_name: String) -> void:
	# se l'ha fermato aprendo il dialogo (TrespassTalk) le parole sono già lì
	if owner_id != _npc.mind.npc_id or DialogueBox.talking_with(_npc):
		return
	_npc.say_line(LineGrammar.finish(_npc.line_for(situation, RoomRules.fallback_line(situation), who), {"stanza": room_name}))
	_npc.look_at_for(who, 2.5)
	hush()


## Ti ha trovato in casa sua: se ti eri fatto invitare o sei di casa ti saluta,
## altrimenti si allarma (VisitRules.on_intruder).
func _on_intruder_found(owner_id: StringName, _intruder_id: StringName, reaction: int) -> void:
	if owner_id != _npc.mind.npc_id or reaction == VisitRules.Intrusion.GUEST:
		return
	var situation := &"intruso" if reaction == VisitRules.Intrusion.ALARMED else &"intruso_amico"
	_npc.say_line(_npc.line_for(situation, VisitRules.LINES[situation]))
	hush()


## Si è accorto che gli manca qualcosa: lo dice ad alta voce.
func _on_thing_missed(owner_id: StringName, item_id: StringName, suspect: StringName) -> void:
	if owner_id != _npc.mind.npc_id:
		return
	var def := ItemDefinition.find(item_id)
	var what: String = def.display_name if def != null else String(item_id).replace("_", " ")
	var values := {"oggetto": MemoryText.my(what), "chi": first_name_of(suspect)}
	var text := _npc.line_for(&"oggetto_sparito", "Dov'è finit((o|a)) {oggetto}? Qualcuno è entrato in casa!")
	if suspect != &"":
		text = _npc.line_for(&"oggetto_sparito_sospetto", "{oggetto} è sparit((o|a))... e qui c'è stato solo {chi}.")
	_npc.say_line(LineGrammar.finish(text, values))


## Un evento del regista gli fa dire una battuta (situazione di frasario facoltativa,
## con la battuta di ripiego; `{chi}` = l'altra persona dell'evento).
func _on_line_said(npc_id: StringName, situation: StringName, fallback: String, about: StringName) -> void:
	if WorldState.skipping.active:
		return
	if npc_id != _npc.mind.npc_id:
		return
	var listener: StringName = about if about != &"" else LineGrammar.PLAYER
	_npc.say_line(LineGrammar.finish(_npc.line_for(situation, fallback, listener), {"chi": first_name_of(about)}))
	hush()


## Il nome corto di `id` per una battuta ("Pina", non "Giuseppina").
static func first_name_of(id: StringName) -> String:
	var other: NpcMind = WorldState.minds.get(id)
	return other.first_name() if other != null else name_of(id).get_slice(" ", 0)


static func name_of(id: StringName) -> String:
	var other: NpcMind = WorldState.minds.get(id)
	return other.display_name if other != null else MemoryText.name_of(id, {})

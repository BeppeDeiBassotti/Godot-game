extends SceneTree
## Scena recitata dell'allarme di paese (scheda 26), quella che ha chiesto l'utente: di
## mattina il giocatore prende il fucile, va in piazza e spara a Giulia. Stampa il
## registro di tutto (chi lo vede col fucile, chi vede lo sparo, chi lo sente, chi grida
## cosa a chi, chi sceglie quale parte, chi avverte l'appuntato) e pretende che:
## - qualcuno veda o senta lo sparo, e ognuno di loro si prenda una parte;
## - chi ha visto e scappa sia terrorizzato;
## - chi ha solo sentito e ha fegato venga a vedere;
## - l'appuntato venga a saperlo (uno ci corre, o lo sente gridare, o l'ha visto lui).
## Uso: godot --headless --fixed-fps 30 --path . --script res://tests/soak/sparo_a_giulia.gd

const SETTLE_FRAMES := 600
## Fotogrammi col fucile in mano prima di sparare, e dopo lo sparo (a 30 al secondo).
const ARMED_FRAMES := 180
const AFTER_FRAMES := 3600
const SHOT_RADIUS := 90.0
## Le scene: `scena=pugno` (a mani nude a Gigi, all'osteria), `scena=katana` (un colpo di
## katana a Giulia). Senza niente: lo sparo a Giulia.
const SCENES := {
	"sparo": {"victim": &"giulia", "hour": 10.0, "weapon": &"fucile", "title": "Sparo a Giulia"},
	"pugno": {"victim": &"gigi", "hour": 11.0, "weapon": &"", "title": "Pugno a Gigi"},
	"katana": {"victim": &"giulia", "hour": 10.0, "weapon": &"katana", "title": "Katana a Giulia"},
}

var _scene := "sparo"
var VICTIM: StringName = &"giulia"
var HOUR := 10.0

var _frame := 0
var _phase := 0
var _count := 0
var _ws: Node
var _player: CharacterBody3D
var _victim: CharacterBody3D
var _events: Array[Dictionary] = []
## Chi è partito per andare a vedere, anche se per strada ha poi sentito gridare chi è
## stato e ha cambiato parte: alla fine della scena la sua parte dice già un'altra cosa.
var _went_to_check: Dictionary[StringName, bool] = {}
var _failures: Array[String] = []


func _initialize() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("scena=") and SCENES.has(arg.trim_prefix("scena=")):
			_scene = arg.trim_prefix("scena=")
	VICTIM = SCENES[_scene]["victim"]
	HOUR = SCENES[_scene]["hour"]
	change_scene_to_file("res://world/test_scene.tscn")


func _process(_delta: float) -> bool:
	if current_scene == null:
		return false
	# il salto dell'ora solo a navmesh cotta: prima, i corpi ricompaiono tutti sullo stesso
	# punto del luogo (uno dentro l'altro) e la fisica li spinge fin sul soffitto
	var region := get_first_node_in_group(&"navigazione")
	if _frame != 59 or region == null or bool(region.get(&"baked")):
		_frame += 1
	if _frame == 60:
		root.get_node(^"WorldState").skipping.skip_to_hour(HOUR)
	if _frame < SETTLE_FRAMES:
		return false
	match _phase:
		0:
			_ws = root.get_node(^"WorldState")
			_ws.npc_event.connect(func(npc_id: StringName, kind: StringName, detail: Dictionary) -> void:
				_events.append({"npc": npc_id, "kind": kind, "detail": detail})
				if kind == &"va_a_vedere":
					_went_to_check[npc_id] = true)
			_ws.armed_seen.connect(func(npc_id: StringName, situation: StringName, _values: Dictionary) -> void:
				if not String(situation).begins_with("allarme_"):
					_events.append({"npc": npc_id, "kind": &"arma_vista", "detail": {"reazione": situation}}))
			_ws.hit_reported.connect(_on_hit)
			_ws.noise_made.connect(func(pos: Vector3, _radius: float, kind: StringName) -> void:
				if _phase == 2 and String(kind).contains("sparo"):
					_shots.append("%s vicino a %s" % [kind, _nearest(pos)]))
			_player = get_first_node_in_group(&"player") as CharacterBody3D
			for n in get_nodes_in_group(&"npc"):
				if n.get(&"character_id") == VICTIM:
					_victim = n as CharacterBody3D
			if _victim == null:
				_fail("%s non c'è" % VICTIM)
				return _report()
			if _scene != "pugno" and _ws.npc_places.get(VICTIM, &"") != &"piazzetta":
				_fail("Giulia a quest'ora non è in piazza (è in: %s)" % _ws.npc_places.get(VICTIM, &"?"))
			print("=== %s ===" % SCENES[_scene]["title"])
			print("Ore %s. %s è in: %s" % [root.get_node(^"GameClock").time.formatted(), VICTIM, _ws.npc_places.get(VICTIM, &"?")])
			# il giocatore arriva a 9 metri da lei, col fucile in mano
			var away: Vector3 = _ws.place_position(&"piazza", _victim.global_position + Vector3(6, 0, 0)) - _victim.global_position
			away.y = 0.0
			away = away.normalized() if away.length() > 0.5 else Vector3(1, 0, 0)
			_player.global_position = _victim.global_position + away * (9.0 if _scene == "sparo" else 1.4) + Vector3(0, 0.3, 0)
			if SCENES[_scene]["weapon"] != &"":
				_arm()
			_phase = 1
		1:
			_count += 1
			if _count >= ARMED_FRAMES:
				print("--- col fucile in mano, prima dello sparo ---")
				_print_events()
				_shoot()
				_phase = 2
				_count = 0
		2:
			_count += 1
			_answer_officer()
			if _count >= AFTER_FRAMES:
				print("--- dopo lo sparo ---")
				_print_events()
				_check()
				return _report()
	return false


## L'appuntato che lo raggiunge prima gli contesta il fatto (LawTalk): il giocatore
## della prova accetta, e si conta che il colloquio c'è stato.
var _hearings := 0

func _answer_officer() -> void:
	var box := get_first_node_in_group(&"dialogue_box")
	if box == null or _count % 30 != 0:
		return
	var session: RefCounted = box.get(&"session")
	if session == null:
		return
	if (session.get(&"law_ask") as Dictionary).is_empty():
		# un altro discorso rimasto aperto: quando l'appuntato lo cerca il giocatore lo chiude
		if (_ws.law as LawBook).pursuit == AgentState.PLAYER_ID:
			box.call(&"close")
		return
	_hearings += 1
	if _hearings == 1:
		print(">>> L'APPUNTATO CONTESTA: «%s» · il giocatore accetta" % session.get(&"npc_line"))
	box.call(&"choose", 0)


func _arm() -> void:
	var agent: AgentState = _ws.agent_for(AgentState.PLAYER_ID)
	var def := load("res://data/items/%s.tres" % SCENES[_scene]["weapon"]) as ItemDefinition
	var item: ItemInstance = _ws.items.create(def, &"")
	if Inventory.transfer(item, null, agent.inventory, AgentState.PLAYER_ID, 0.0):
		agent.equip(item, AgentState.SLOT_MAIN)


func _shoot() -> void:
	if _scene != "sparo":
		var to := (_victim.global_position - _player.global_position).normalized()
		var with: StringName = SCENES[_scene]["weapon"]
		var damage: float = CombatRules.FIST_DAMAGE[CombatRules.Zone.TORSO]
		if with != &"":
			damage = (load("res://data/armi/%s.tres" % with) as Resource).get(&"damage")
		_victim.call(&"take_hit", damage, _victim.global_position + Vector3.UP, to, with if with != &"" else CombatRules.FIST, AgentState.PLAYER_ID)
		print(">>> COLPO a %s (%s)" % [VICTIM, with if with != &"" else &"a mani nude"])
		return
	var from := _player.global_position + Vector3(0.0, 1.5, 0.0)
	_ws.report_shot(AgentState.PLAYER_ID, from, SHOT_RADIUS, false)
	var dir := (_victim.global_position - _player.global_position).normalized()
	_victim.call(&"take_hit", 200.0, _victim.global_position + Vector3.UP, dir, &"fucile", AgentState.PLAYER_ID)
	print(">>> SPARO a Giulia, da %.0f metri" % _player.global_position.distance_to(_victim.global_position))


## La rissa (G3, proporzionata): chi ha colpito chi e con cosa in mano, e gli spari dopo
## il fatto (con chi era più vicino a chi ha sparato).
var _hits: Array[String] = []
var _hits_on_player := 0
var _shots: Array[String] = []
var _bad_weapons: Array[String] = []

func _on_hit(attacker_id: StringName, victim_id: StringName, knocked_out: bool, _reactions: Dictionary) -> void:
	if _phase != 2 or attacker_id == AgentState.PLAYER_ID:
		return
	var held := ArmedRules.carried(_ws.agent_for(attacker_id))
	var with := String(held.item_id) if held != null else "mani nude"
	_hits.append("%s colpisce %s con %s%s" % [attacker_id, victim_id, with, " (a terra)" if knocked_out else ""])
	if victim_id == AgentState.PLAYER_ID:
		_hits_on_player += 1
	var gun := held != null and ArmedRules.threat_of(held.definition) == ArmedRules.Threat.GUN
	if gun and attacker_id != LawRules.authority(_ws.minds):
		_bad_weapons.append("%s ha usato un'arma da fuoco (%s)" % [attacker_id, with])
	elif held != null and not gun and attacker_id != VICTIM and victim_id == AgentState.PLAYER_ID:
		# chi è venuto ad affrontarlo per una cosa fatta a un altro: a mani nude (G3)
		_bad_weapons.append("%s è venuto ad affrontarlo e l'ha colpito con %s invece che a mani nude" % [attacker_id, with])


func _nearest(pos: Vector3) -> String:
	if _player != null and _player.global_position.distance_to(pos) < 2.5:
		return "player"
	var best := "?"
	var best_d := 2.5
	for id: StringName in _ws.npc_positions:
		var d: float = (_ws.npc_positions[id] as Vector3).distance_to(pos)
		if d < best_d:
			best_d = d
			best = String(id)
	return best


var _printed := 0

func _print_events() -> void:
	for i in range(_printed, _events.size()):
		var e: Dictionary = _events[i]
		print("  %-11s %-18s %s" % [e["npc"], e["kind"], _plain(e["detail"])])
	_printed = _events.size()


func _check() -> void:
	var alarms: AlarmBook = _ws.alarms
	if alarms.alarms.is_empty():
		_fail("nessuna emergenza aperta")
		return
	var alarm := alarms.alarms[0]
	var now: float = root.get_node(^"GameClock").time.total_hours
	var saw := 0
	var heard := 0
	var checkers := 0
	var in_the_dark := 0  # svegli, hanno solo sentito e nessuno gli ha gridato chi è stato
	print("--- chi sa cosa, e che parte si è preso ---")
	for id: StringName in alarm.notes:
		var note: AlarmNote = alarm.notes[id]
		var mind: NpcMind = _ws.minds.get(id)
		print("  %-11s %-20s parte: %-28s sa chi: %s%s" % [id, AlarmNote.SOURCE_NAMES[note.source], AlarmRules.ROLE_NAMES[note.role], "sì" if note.knows_who() else "no", "  (dorme)" if mind != null and mind.is_asleep() else ""])
		if note.source == AlarmNote.Source.SAW:
			saw += 1
		elif note.source == AlarmNote.Source.HEARD:
			heard += 1
		if mind == null or not AlarmRules.is_able(mind):
			continue
		if note.role == AlarmRules.Role.NONE:
			_fail("%s sa dell'emergenza ma non ha deciso niente" % id)
		if note.role == AlarmRules.Role.FLEE and not Terror.is_terrified(mind, now):
			_fail("%s scappa ma non è terrorizzato" % id)
		if note.checked or note.role == AlarmRules.Role.CHECK or _went_to_check.has(id):
			checkers += 1
		elif note.source == AlarmNote.Source.HEARD and not note.knows_who():
			in_the_dark += 1
	print("--- la rissa ---")
	for h in _hits:
		print("  " + h)
	for sh in _shots:
		print("  sparo: " + sh)
	if _hits.is_empty() and _shots.is_empty():
		print("  nessun colpo dopo il fatto")
	for b in _bad_weapons:
		_fail(b)
	print("Hanno visto: %d. Hanno solo sentito: %d. Sono andati a vedere: %d. Autorità avvertita: %s (da %s)." % [saw, heard, checkers, "sì" if alarm.is_warned() else "NO", alarm.warned_by])
	var law: LawBook = _ws.law
	print("L'appuntato: %s" % law.describe(now))
	if _scene != "sparo" and law.pursuit != AgentState.PLAYER_ID and not law.is_jailed(AgentState.PLAYER_ID) and not law.settled.has(AgentState.PLAYER_ID):
		_fail("l'appuntato lo sa ma non si è mosso (né multa né arresto)")
	if (law.is_jailed(AgentState.PLAYER_ID) or law.settled.has(AgentState.PLAYER_ID)) and _hearings == 0:
		_fail("l'appuntato l'ha multato o portato in cella senza prima sentirlo")
	if saw + heard == 0:
		_fail("nessuno ha visto né sentito lo sparo")
	# se chi ha visto l'ha gridato a tutti, non serve che qualcuno vada a vedere
	if in_the_dark > 0 and checkers == 0:
		_fail("c'è chi ha solo sentito e non sa chi è stato, ma nessuno è andato a vedere")
	if not alarm.is_warned():
		_fail("l'appuntato non è stato avvertito")


## Come WorldAlarm._plain (qui non si può nominare: usa gli autoload, e questo script
## nasce prima di loro).
static func _plain(detail: Dictionary) -> String:
	var parts: Array[String] = []
	for key: String in detail:
		var v: Variant = detail[key]
		if v is float:
			parts.append("%s=%.0f" % [key, v])
		elif (v is StringName or v is String) and String(v) == "":
			continue
		elif v is bool and not v:
			continue
		else:
			parts.append("%s=%s" % [key, v])
	return ", ".join(parts)


func _fail(text: String) -> void:
	_failures.append(text)


func _report() -> bool:
	for f in _failures:
		print("FALLITO: " + f)
	print("=== Sparo a Giulia: %s ===" % ("tutto a posto" if _failures.is_empty() else "%d problemi" % _failures.size()))
	quit(0 if _failures.is_empty() else 1)
	return true

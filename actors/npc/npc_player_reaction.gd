class_name NpcPlayerReaction
extends RefCounted
## Le reazioni di un abitante al giocatore che vengono prima della routine, tolte da
## npc.gd per tenerlo leggibile: davanti a chi ha fatto una cosa grave (NpcDread), lo
## mena (NpcFight), scappa, lo insegue, lo tiene d'occhio, si ferma a guardarlo, o si
## gira se ha sentito qualcosa. Il grado lo decide la mente (Hostility); qui solo il corpo.

## Distanze delle reazioni al giocatore (metri).
const FLEE_DISTANCE := 15.0
const CHASE_DISTANCE := 12.0
const CHASE_STOP := 1.8
const WARN_DISTANCE := 6.0
## Chi scappa ma ti lascia avvicinare (Assault.keeps_fleeing): sotto WARY_DISTANCE
## indietreggia, sotto WARY_SPEAK ti dice di stargli lontano.
const WARY_DISTANCE := 1.6
const WARY_SPEAK := 6.0
## Oltre FLEE_DISTANCE, per tanto ancora non si riavvicina a chi lo spaventa.
const FLEE_WAIT_MARGIN := 6.0
## Quello che fa il corpo quando reagisce al giocatore, per la scritta (revisione I7).
const REACT_DOING := {
	Hostility.Level.FLEEING: "scappa da te", Hostility.Level.HOSTILE: "ce l'ha con te",
	Hostility.Level.ATTACKING: "ti mena", Hostility.Level.WARNING: "ti tiene d'occhio",
}

var _npc: Npc
## Secondi in cui resta fermo a guardare il giocatore (Npc.look_at_for).
var _stare_left := 0.0


func _init(npc: Npc) -> void:
	_npc = npc


func stare(seconds: float) -> void:
	_stare_left = seconds


## True se se ne occupa lui (e allora la routine aspetta); scrive anche cosa fa il
## corpo per la scritta (Npc.body_doing), se nessun altro l'ha già scritto.
func update(delta: float) -> bool:
	if not _react(delta):
		return false
	if _npc.body_doing == "":
		_npc.body_doing = REACT_DOING.get(_npc.mind.hostility_toward(AgentState.PLAYER_ID), "ti guarda")
	return true


func _react(delta: float) -> bool:
	var npc := _npc
	var mind := npc.mind
	npc.voice.tick(delta)
	var player := npc._player()
	if player == null or mind.is_asleep():
		return false
	npc.voice.passing(player)
	var to := player.global_position - npc.global_position
	to.y = 0.0
	var dist := to.length()
	var level := mind.hostility_toward(player.character_id)
	if npc.unharmable and level in [Hostility.Level.ATTACKING, Hostility.Level.HOSTILE]:
		level = Hostility.Level.FLEEING  # un bambino non mena e non insegue: scappa
	var aw: Awareness = mind.awareness.get(player.character_id)
	if level != Hostility.Level.ATTACKING and npc.dread.update(delta, player, dist, aw != null and aw.detected):
		npc.body_doing = "ha paura di te"
		return true
	if _stare_left > 0.0:
		# si ferma a guardarlo mentre gli dice qualcosa (un rimprovero, "cosa ci fai lì?")
		_stare_left -= delta
		npc.face(player.global_position, delta)
		return true
	match level:
		Hostility.Level.ATTACKING:
			if npc.fight.update(delta, player, dist):
				npc.voice.react(level)
				return true
		Hostility.Level.FLEEING:
			if dist < FLEE_DISTANCE:
				var running := player.wants_sprint and player.horizontal_speed() > 0.5
				var armed := ArmedRules.carried(player.agent) != null
				if npc.unharmable or Assault.keeps_fleeing(mind.relationships.get(player.character_id), armed, running):
					npc.move_input = npc.steer_to(npc.flee_point(to))
					npc.wants_sprint = true
					npc.voice.react(level)
					return true
				# viene piano e a mani vuote: lo tiene d'occhio, indietreggia se gli sta
				# addosso, ma lo lascia arrivare a distanza di parola (ExplainTalk)
				npc.face(player.global_position, delta)
				if dist < WARY_DISTANCE:
					npc.move_input = npc.steer_to(npc.flee_point(to))
				if dist < WARY_SPEAK and npc.voice.can_speak():
					npc.say_line(npc.line_for(&"rissa_diffida", Assault.LINES[&"rissa_diffida"]))
					npc.voice.hush(3.0)
				return true
			# non torna verso chi lo ha fatto scappare: se la sua meta gli è vicina,
			# aspetta a distanza (prima andava e tornava al confine, e restava bloccato)
			var goal := npc._target_position()
			if dist < FLEE_DISTANCE + FLEE_WAIT_MARGIN and not npc._reached(goal) and goal.distance_to(player.global_position) < dist:
				npc.face(player.global_position, delta)
				return true
		Hostility.Level.HOSTILE:
			if dist < CHASE_DISTANCE:
				if dist > CHASE_STOP:
					npc.move_input = npc.steer_to(player.global_position)
					npc.wants_sprint = dist > 4.0
				else:
					npc.face(player.global_position, delta)
				npc.voice.react(level)
				return true
		Hostility.Level.WARNING:
			if dist < WARN_DISTANCE and aw != null and aw.detected:
				npc.face(player.global_position, delta)
				npc.voice.react(level)
				return true
	# Ha sentito o intravisto qualcosa: si ferma e si gira a guardare.
	if aw != null and not aw.detected and aw.state() == Awareness.State.SUSPICIOUS:
		if aw.seeing:
			return false  # lo vede arrivare in piena vista: lo segue con lo sguardo, non chiede "chi c'è?"
		npc.face(player.global_position, delta)
		if npc.voice.can_speak():
			npc.say_line(npc.line_for(&"insospettito", "Chi c'è?"))
			npc.voice.hush(2.0)
		return true
	return false

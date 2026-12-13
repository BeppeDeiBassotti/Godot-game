class_name Npc
extends Character
## Un NPC: un Character il cui "cervello" è NpcMind (sim/), l'Utility AI.
## Qui si traduce la decisione della mente in intenzioni per il corpo:
## camminare verso il luogo, saltare gli ostacoli bassi, fare l'animazione
## dell'azione (NpcAction.animation), raccogliere oggetti (NpcAction.pick_up_item).
## Corpo, inventario e azioni fisiche sono gli stessi del giocatore.

const BASE_PHRASES: PhraseBook = preload("res://data/dialogue/base_phrases.tres")
## Raggio entro cui cerca l'oggetto da raccogliere, attorno al luogo dell'azione.
const PICK_UP_SEARCH_RADIUS := 8.0
## Battuta di ripiego quando resta bloccato e chiede aiuto (situazione `bloccato` del frasario).
const HELP_LINE := "Ehi! Non riesco a passare, qualcuno mi dà una mano?"

@export var definition: NpcDefinition
## Distanza entro cui l'NPC è considerato "arrivato" in un luogo.
@export var arrive_distance := 1.2

var mind: NpcMind
var _say_timer := 0.0
## Oggetto da raccogliere per l'azione corrente (null = nessuno / già fatto).
var _fetch_target: Pickup
var _fetch_done := false
## Sta facendo pipì all'aperto (per dirlo ai testimoni una volta sola, quando comincia).
var _relieving := false
## Trova la strada sulla navmesh del paese e si sblocca da solo (actors/npc/npc_navigation.gd).
var navigation: NpcNavigation
## Con chi sta parlando in un dialogo (null = nessuno): intanto sta fermo e lo guarda.
var conversation_partner: Node3D
var _player_cache: Character
## Distanze delle reazioni al giocatore (metri).
const FLEE_DISTANCE := 15.0
const CHASE_DISTANCE := 12.0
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

## Cosa fa il corpo adesso quando non segue la mente (scappa, trema, soccorre...), per la
## scritta sopra la testa; "" = fa quello che dice mind.current (revisione 13/12/2026, I7).
var body_doing := ""
const CHASE_STOP := 1.8
const WARN_DISTANCE := 6.0
## Entro questa distanza gli occhi seguono il giocatore (se il carattere lo porta).
const FACE_LOOK_DISTANCE := 8.0
## Oltre questa distanza dal giocatore viso e testa non si aggiornano: non si vedono.
const FACE_DETAIL_DISTANCE := 25.0
## Sopra questa velocità (m/s) sta camminando: chi ha fretta non si ferma a parlare (TalkGate).
const WALKING_SPEED := 0.6
const LATE_CHECK_SECONDS := 1.0
var _late := false
var _late_check := 0.0
## L'andatura dello stato del momento (MoodRules.gait), rifatta con il controllo del ritardo.
var _gait: Dictionary = {}

@onready var label: Label3D = $Label3D
@onready var perception: Node3D = $Perception


func _ready() -> void:
	if definition == null:
		push_error("%s: manca la NpcDefinition" % name)
		set_physics_process(false)
		return
	character_id = definition.id
	mind = NpcMind.from_definition(definition)
	agent = mind.agent  # inventario condiviso tra mente e corpo
	starting_items = definition.starting_items  # es. le chiavi di casa
	unharmable = Childhood.is_child(mind)  # i bambini non si possono ferire
	ragdoll_on_death = true  # da morto cade come un fantoccio (Ragdoll)
	super._ready()
	navigation = NpcNavigation.new(self, arrive_distance)
	spot = NpcSpot.new(self, navigation)
	navigation.gave_up.connect(_on_navigation_gave_up)
	mind.action_changed.connect(_on_action_changed)
	picked_up.connect(_on_picked_up)
	WorldState.register_npc(mind)
	WorldState.door_knocked.connect(_on_door_knocked)
	GameClock.time_skipped.connect(_on_time_skipped)
	door_visit = NpcDoorVisit.new(self)
	approach = NpcApproach.new(self, mind)
	fight = NpcFight.new(self)
	dread = NpcDread.new(self)
	reporter = NpcReport.new(self)
	alarm = NpcAlarm.new(self)
	law = NpcLaw.new(self)
	gun = NpcGun.new(self)
	rescuer = NpcRescue.new(self)
	zombie_flight = NpcZombieFlight.new(self)
	voice = NpcVoice.new(self)
	reflex = NpcReflex.new(self)
	glance = NpcGlance.new(self)
	investigate = NpcInvestigate.new(self)
	manners = NpcManners.new(self)
	# la nuvoletta sta sulla testa come un'altra testa poco più piccola, e la segue
	# (seduto, chino, a terra)
	_bubble = ReactionBubble.new()
	_bubble.name = "Reazione"
	var bubble_head: Node3D = model.get_node_or_null(^"Hips/Spine/Head") as Node3D if model != null else null
	if bubble_head != null:
		_bubble.position = ReactionBubble.ABOVE_HEAD
		bubble_head.add_child(_bubble)
	else:
		_bubble.position = Vector3(0, label.position.y - 0.2, 0)
		add_child(_bubble)
	if model != null:
		model.apply_appearance(definition.skin_color, definition.shirt_color, definition.pants_color, definition.hair_color, definition.shoes_color)
		model.scale = Vector3.ONE * body_scale()
		var head := model.get_node_or_null(^"Hips/Spine/Head") as Node3D
		if head != null:
			visage = CharacterFace.new()
			visage.name = "Faccia"
			head.add_child(visage)
			visage.build(definition.hair_color, definition.beard)
		if not CharacterOverride.apply(model, definition.id):
			CharacterOutfit.apply(model, definition)
		wardrobe = NpcLook.new(self)
		_make_gaze_pivot()
	# TODO(milestone 3): collegare perception.saw/heard a RumorBus.report().


## Va ad aprire la porta quando bussano (actors/npc/npc_door_visit.gd).
var door_visit: NpcDoorVisit
## Le battute dette ad alta voce per quello che succede (actors/npc/npc_voice.gd).
var voice: NpcVoice
## Il primo riflesso a quello che succede intorno: testa, corpo, sobbalzo (NpcReflex, scheda 25).
var reflex: NpcReflex
## Gli occhi sugli altri abitanti: chi passa, chi è a terra, un cenno (NpcGlance, scheda 25).
var glance: NpcGlance
## Va a vedere cos'è stato un rumore, o chi è finito a terra (NpcInvestigate, scheda 25).
var investigate: NpcInvestigate
## Come prende il modo di fare del giocatore: addosso, in mezzo, dietro, sotto mira (NpcManners).
var manners: NpcManners
## Va incontro al giocatore quando ha qualcosa da dirgli (actors/npc/npc_approach.gd).
var approach: NpcApproach
## Mena chi l'ha aggredito (actors/npc/npc_fight.gd).
var fight: NpcFight
var _stare_left := 0.0
## Come sta davanti a chi ha fatto una cosa grave: aggredisce, trema, scappa (NpcDread).
var dread: NpcDread
## Corre a dire di un morto a chi di dovere (NpcReport).
var reporter: NpcReport
## La sua parte in un'emergenza (scheda 26): correre dall'autorità, andare a vedere.
var alarm: NpcAlarm
## La legge (scheda 15): in cella ci resta; l'appuntato insegue i colpevoli (NpcLaw).
var law: NpcLaw
## L'appuntato e la sua pistola: la tira fuori e la usa se serve (NpcGun, scheda 17).
var gun: NpcGun
## Corre a soccorrere un moribondo (actors/npc/npc_rescue.gd).
var rescuer: NpcRescue
## Scappa dagli zombie e corre a chiudersi in casa (actors/npc/npc_zombie_flight.gd).
var zombie_flight: NpcZombieFlight
## Il posto preciso dell'attività in corso: sedile o postazione (vedi NpcSpot).
var spot: NpcSpot
## Nuvoletta della reazione sopra la testa (ui/reaction_bubble.gd): resta anche nel dialogo.
var _bubble: ReactionBubble
## Cambia abito secondo l'attività (actors/npc/npc_look.gd, OutfitRules).
var wardrobe: NpcLook
## Il viso (actors/character/character_face.gd): segue umore, carattere e reazioni.
var visage: CharacterFace


func _physics_process(delta: float) -> void:
	_think(delta)
	_keep_seat()
	if wardrobe != null:
		wardrobe.update(delta)
	super._physics_process(delta)


## Viso, nuvoletta e scritta sopra la testa: solo l'aspetto, una volta per fotogramma
## disegnato e non a ogni passo della fisica (su un PC lento la fisica fa anche due o
## tre passi per fotogramma, e ognuno rifaceva tutto).
func _process(delta: float) -> void:
	_update_label(delta)


## Il "cervello" del corpo: legge mind.current e imposta le intenzioni.
func _think(delta: float) -> void:
	if mind.is_dead():
		move_input = Vector3.ZERO
		activity = &""
		activity_prop = &""
		WorldState.corpses[mind.npc_id] = global_position  # chi ci arriva vicino lo trova
		return  # per sempre: il corpo resta a terra, la mente non pensa più
	WorldState.set_npc_position(mind.npc_id, global_position)
	var here := _current_place()
	WorldState.set_npc_place(mind.npc_id, here)
	move_input = Vector3.ZERO
	wants_sprint = false
	wants_crouch = false
	activity = &""
	activity_prop = &""
	navigation.idle()
	body_doing = ""
	if is_knocked_out():
		return  # a terra: Character mostra l'animazione, la mente aspetta che si rialzi
	if law.jailed():
		return  # in cella: il corpo resta dentro finché non esce
	reflex.tick(delta)
	glance.tick(delta)
	if conversation_partner != null:
		if seated:
			activity = spot.animation  # resta al suo posto anche se gli si parla
			activity_prop = spot.prop
		else:
			face(conversation_partner.global_position, delta)
		return
	if gun.update(delta):
		_stand_if_moving()
		body_doing = "pistola in pugno"
		return
	if reflex.freezes():
		activity = reflex.freeze_activity()
		body_doing = "sobbalza"
		return  # il sobbalzo: un attimo inchiodato prima di scappare o di fare altro
	if alarm.update(delta):
		_stand_if_moving()
		return  # corre dall'autorità o va a vedere cos'è stato (scheda 26)
	if zombie_flight.update(delta):
		_stand_if_moving()
		body_doing = zombie_flight.doing()
		return
	if rescuer.update(delta):
		_stand_if_moving()
		body_doing = "corre a soccorrere"
		return
	if rescuer.crippled(delta):
		body_doing = "chiama aiuto"
		return  # a terra con le gambe ferite: chiama aiuto e aspetta chi arriva
	if door_visit.update(delta):
		body_doing = "alla porta"
		return
	if _react_to_player(delta):
		_stand_if_moving()
		if body_doing == "":
			body_doing = REACT_DOING.get(mind.hostility_toward(AgentState.PLAYER_ID), "ti guarda")
		return
	if manners.update(delta, _player()):
		_stand_if_moving()
		body_doing = "si scansa"
		return  # un passo indietro, o gelato davanti alla mira
	if reflex.holds(delta):
		body_doing = "guarda cos'è stato"
		return  # si è girato a guardare cos'è stato: un momento, poi riprende
	if reporter.update(delta):
		_stand_if_moving()
		body_doing = "corre ad avvertire"
		return
	if law.update(delta):
		_stand_if_moving()
		return
	if investigate.update(delta):
		body_doing = "va a vedere"
		return
	if approach.update(delta, _player(), here):
		body_doing = "ti viene incontro"
		return
	if mind.current == null:
		return
	# Non è (più) sul posto: ci va, a meno che si sia allontanato apposta per
	# prendere l'oggetto che serve all'azione.
	if spot.is_taken():
		# va al suo posto (sedile, postazione) o c'è già: per la mente è sul posto dell'azione
		WorldState.set_npc_place(mind.npc_id, mind.current_target)
	elif mind.current_target != &"" and (here != mind.current_target or (navigation.in_doorway(global_position) and not navigation.in_doorway(_target_position())) or (_body_target() != mind.current_target and not _reached(_target_position()))) and not _is_fetching():
		# anche arrivato, se è sulla soglia fa ancora due passi dentro: lì chiude il passo e la porta
		move_input = steer_to(_target_position())
		wants_sprint = _is_late(delta) or bool(_gait.get("sprint", false))  # in ritardo o terrorizzato: corre (scheda 24, A3)
		return
	if _fetch_item(delta):
		return
	activity = spot.use(delta, mind.current_target if mind.current_target != &"" else here, mind.current, steer_to)
	wants_crouch = activity == &"accovacciato"
	# l'oggetto dell'attività solo se la fa davvero (non seduto per terra in mancanza di un posto)
	if activity != &"" and (activity == mind.current.animation or activity == spot.animation):
		activity_prop = ActivityProps.for_action(mind.current)
	_note_relief()


## Un abitante che fa pipì all'aperto (un'azione con l'animazione `orinare`, scheda 17):
## quando comincia, chi lo vede nell'abitato se lo ricorda (WorldOrdinances.peed).
func _note_relief() -> void:
	var peeing := activity == &"orinare"
	if peeing and not _relieving:
		WorldState.ordinance_watch.peed(mind.npc_id, global_position, is_indoor)
	_relieving = peeing


## Il luogo in cui si trova adesso, dalla posizione (R9): la meta se c'è arrivato,
## altrimenti il luogo più vicino entro `arrive_distance`, altrimenti nessuno.
func _current_place() -> StringName:
	var target := mind.current_target
	if target != &"" and not WorldState.places.has(target):
		return target  # meta che non esiste nella scena: come arrivato, per non girare a vuoto
	if target != &"" and navigation.is_settled_at(_target_position()):
		return target  # si è fermato a due passi dalla meta (c'è gente): è arrivato
	if target != &"" and _body_target() != target and _reached(_target_position()):
		return target  # terrorizzato accanto al letto: per la mente è in casa
	# i luoghi stanno fermi: se lui non si è mosso e la meta è la stessa, il luogo è quello di prima
	if global_position != _place_cache_at or target != _place_cache_target:
		_place_cache_at = global_position
		_place_cache_target = target
		_place_cache = WorldState.place_at(global_position, arrive_distance, target)
		# tra i muri di casa sua, lontano da ogni segnaposto: è "a casa" (revisione I1:
		# chi tremava in camera risultava per strada e non rispondeva alla porta). Non
		# quando la meta è la casa stessa: lì cammina fino al posto, non si ferma all'ingresso.
		if _place_cache == &"" and mind.home_place != &"" and target != mind.home_place \
				and current_house != &"" and _inside_own_home():
			_place_cache = mind.home_place
	return _place_cache


## Vero se è tra i muri dello stesso edificio della sua casa: non basta un edificio
## della famiglia (l'osteria di Rosa non è "casa" per chi ci va a bere).
func _inside_own_home() -> bool:
	var home: PlaceInfo = WorldState.places.get(mind.home_place)
	if home == null:
		return false
	var here := WorldState.buildings.building_at(global_position + Vector3.UP * 0.5)
	return here != &"" and here == WorldState.buildings.building_at(home.position + Vector3.UP * 0.5)


## Arrivato a `point`: a due passi, allo stesso piano, o fermato lì vicino (c'è un mobile).
func _reached(point: Vector3) -> bool:
	return navigation.is_settled_at(point) or (Vector2(point.x - global_position.x, point.z - global_position.z).length() <= arrive_distance \
		and absf(point.y - global_position.y) < 1.0)


var _place_cache: StringName = &""
var _place_cache_at := Vector3.INF
var _place_cache_target: StringName = &""


## Sta andando a prendere un oggetto per l'azione corrente.
func _is_fetching() -> bool:
	return not _fetch_done and _fetch_target != null and is_instance_valid(_fetch_target) and _fetch_target.is_available()


## Arrivato sul posto, se l'azione chiede di raccogliere qualcosa va a prenderlo.
## Restituisce true finché se ne sta occupando.
func _fetch_item(_delta: float) -> bool:
	if _fetch_done or not mind.current.wants_to_pick_up(mind):
		return false
	if is_busy():
		return true
	if _fetch_target == null or not is_instance_valid(_fetch_target) or not _fetch_target.is_available():
		_fetch_target = _find_pickup(mind.current.pick_up_item)
		if _fetch_target == null:
			_fetch_done = true  # niente da raccogliere qui: pazienza
			return false
	var to_item := _fetch_target.global_position - global_position
	to_item.y = 0.0
	if to_item.length() > reach * 0.6:
		move_input = steer_to(_fetch_target.global_position)
		return true
	if pick_up(_fetch_target):
		_fetch_done = true
		_fetch_target = null
		return true
	_fetch_done = true  # non ci sta nell'inventario o non raggiungibile
	return false


func _find_pickup(item_id: StringName) -> Pickup:
	var best: Pickup = null
	var best_dist := PICK_UP_SEARCH_RADIUS
	for node in get_tree().get_nodes_in_group(&"pickup"):
		var p := node as Pickup
		if p == null or p.item_id != item_id or not p.is_available():
			continue
		var d := global_position.distance_to(p.global_position)
		if d < best_dist:
			best_dist = d
			best = p
	return best


## Direzione in cui camminare per arrivare a `target`: segue la navmesh del paese
## (gira attorno alle case e agli altri, entra dalle porte) e si sblocca da solo.
func steer_to(target: Vector3) -> Vector3:
	return navigation.steer(target, get_physics_process_delta_time())


## Bloccato senza rimedio: chiede aiuto ad alta voce e lo dice alla mente, che
## per un po' lascia perdere quel luogo e sceglie altro.
func _on_navigation_gave_up() -> void:
	say_line(line_for(&"bloccato", HELP_LINE))
	if model != null and model.anim.has_animation(&"chiamare_aiuto"):
		model.play_action(&"chiamare_aiuto")
		get_tree().create_timer(2.5).timeout.connect(model.stop_action)
	WorldState.report_stuck(mind.npc_id, global_position, mind.current_target)
	mind.path_blocked(WorldState.make_context())


func _on_action_changed(action: NpcAction) -> void:
	spot.change_action(action)
	navigation.reset()
	_fetch_done = false
	_fetch_target = null


## Il tempo è saltato avanti (menu di pausa): la mente ha già vissuto quelle ore fuori
## scena (WorldSkip), il corpo ricompare dove lei lo vuole, già arrivato. Chi è a
## terra o morto resta dov'è.
func _on_time_skipped(_hours: float) -> void:
	if mind.is_dead() or is_knocked_out():
		return
	spot.release()
	conversation_partner = null
	if mind.current_target != &"" and WorldState.places.has(mind.current_target):
		global_position = navigation.free_spot(_target_position(), _bodies_near(_target_position()))
	velocity = Vector3.ZERO
	navigation.reset()
	WorldState.set_npc_position(mind.npc_id, global_position)
	WorldState.set_npc_place(mind.npc_id, mind.current_target)


## Dove stanno gli altri abitanti entro due metri da `point` (per non ricomparire uno
## dentro l'altro dopo un salto dell'ora).
func _bodies_near(point: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	for node: Node in get_tree().get_nodes_in_group(&"npc"):
		var other := node as Node3D
		if other != null and other != self and other.global_position.distance_to(point) < 2.0:
			out.append(other.global_position)
	return out


func _target_position() -> Vector3:
	if mind.current == null or mind.current_target == &"":
		return global_position
	if not WorldState.places.has(mind.current_target):
		return global_position
	return navigation.spot_near(WorldState.place_position(_body_target(), global_position))


## Il luogo dove il corpo va davvero. Di solito la meta della mente; chi è
## terrorizzato e torna a casa sua va invece fino al suo letto, al piano di sopra,
## lontano dalla porta (richiesta dell'utente del 12/12/2026: "mandali dentro").
## Per la mente resta "a casa": il letto è nella stessa casa.
func _body_target() -> StringName:
	var target := mind.current_target
	if target == mind.home_place and target != &"" and Terror.is_terrified(mind, GameClock.time.total_hours):
		var bed := StringName("letto_%s" % mind.npc_id)
		if WorldState.places.has(bed):
			return bed
	return target


## Una porta chiusa a chiave gli ha sbarrato la strada (vedi Door._refuse()).
func door_blocked(_door: Node) -> void:
	mind.door_blocked(WorldState.make_context())


## Chiamato dal giocatore quando preme E guardando l'NPC: apre il dialogo.
## Accovacciato invece prova a frugargli nelle tasche (Player.open_pockets()).
## Chi è ostile o scappa non si ferma a parlare.
func interact(player: Node) -> void:
	if needs_rescue() and player is Character:
		(player as Character).rescue(self)  # moribondo, o ferito alle gambe che non si regge
		return
	var can_rob := is_knocked_out() or (player is Character and (player as Character).is_crouching)
	if can_rob and player.has_method("open_pockets"):
		player.open_pockets(self)
		return
	if is_knocked_out():
		return
	var who := (player as Character).character_id if player is Character else AgentState.PLAYER_ID
	# chi corre dall'autorità per colpa sua si lascia fermare, una volta (AlarmTalk.stoppable)
	if who == AgentState.PLAYER_ID and AlarmTalk.stoppable(mind, WorldState.make_context()) != null:
		DialogueBox.open_for(self, player)
		return
	# chi sa di un fatto grave (un morto ammazzato, una sua bestia) non parla più
	if Offense.shuns(mind, who):
		say_line(dread.line())
		return
	var level := mind.hostility_toward(who)
	# chi è ostile o spaventato per qualcosa di meno ti lascia spiegare, una volta per
	# torto (ExplainTalk); a chi non ha più niente da spiegare, e a chi sta menando, no
	if Hostility.refuses_talk(level) and (level == Hostility.Level.ATTACKING or ExplainTalk.pending(mind, who) == null):
		# chi mena urla; gli altri dicono a parole che con te non parlano più
		var refusal := level != Hostility.Level.ATTACKING
		say_line(line_for(&"rissa_non_parlo", Assault.LINES[&"rissa_non_parlo"]) if refusal else voice.reaction_line(level))
		return
	DialogueBox.open_for(self, player)


## Lo stato del momento prima di aprire il dialogo (TalkGate): chi è terrorizzato o
## cammina di fretta non si ferma, dice la sua battuta sopra la testa e tira dritto.
## True se ha tirato dritto (il dialogo non si apre). Lo chiama DialogueBox.start().
func brushes_off() -> bool:
	if AlarmTalk.stoppable(mind, WorldState.make_context()) != null:
		return false  # il messaggero fermato: la corsa aspetta
	var gate := TalkGate.check(mind, GameClock.time.total_hours, is_walking())
	if gate.is_empty():
		return false
	var situation: StringName = gate["situation"]
	var values: Dictionary = gate["values"]
	say_line(LineGrammar.finish(line_for(situation, TalkGate.LINES[situation]), values))
	return true


## Una cosa più urgente è arrivata mentre parlava (TalkGate.interruption: terrore, un
## moribondo da soccorrere, un morto da denunciare), o è finito a terra: taglia e se ne va.
## Lo chiede DialogueBox ogni mezzo secondo.
func breaks_off() -> bool:
	if is_knocked_out() or mind.is_dead():
		return true  # a terra o morto: la finestra si chiude e basta
	var situation := TalkGate.interruption(mind, GameClock.time.total_hours)
	if situation == &"":
		return false
	say_line(line_for(situation, TalkGate.LINES[situation]))
	return true


## In ritardo per un impegno importante già cominciato (TalkEnd.pressing): ci va di corsa.
## Riletto ogni LATE_CHECK_SECONDS (l'agenda non cambia a ogni passo).
func _is_late(delta: float) -> bool:
	_late_check -= delta
	if _late_check <= 0.0:
		_late_check = LATE_CHECK_SECONDS
		var now: float = GameClock.time.total_hours
		var due := mind.agenda.due(now)
		_late = not due.is_empty() and float(due["importance"]) >= TalkEnd.IMPORTANT and now > float(due["start"])
		_gait = MoodRules.gait(MoodRules.state(mind, now))
		mood_pace = float(_gait["pace"])
	return _late


## Sta camminando (va da qualche parte), non fermo al suo posto.
func is_walking() -> bool:
	return Vector2(velocity.x, velocity.z).length() > WALKING_SPEED


## Suggerimento sotto il mirino: parlare o, accovacciati, rubare; a terra si deruba.
func interaction_hint() -> String:
	if mind.is_dead():
		return "E: fruga nelle tasche di %s (morto) · tieni E: trascinalo" % shown_name()
	if is_dying():
		return "E: soccorri %s, che sta morendo" % shown_name()
	if is_knocked_out():
		return "E: fruga nelle tasche di %s (svenuto, si riprenderà)" % shown_name()
	if needs_rescue():
		return "E: aiuta %s, che non si regge sulle gambe" % shown_name()
	var player := _player()
	if player != null and player.is_crouching:
		var r := TheftRules.can_attempt(mind, player.character_id, true)
		return "E: fruga nelle tasche di %s" % shown_name() if r == TheftRules.Result.OK else TheftRules.MESSAGES[r]
	return "E: parla"


## Il giocatore è stato sorpreso a rubargli qualcosa: si gira e reagisce.
func on_caught_stealing(thief: Character) -> void:
	voice.caught(thief.character_id)


## Si ferma a guardare `id` per `seconds` secondi (per ora solo il giocatore).
func look_at_for(id: StringName, seconds: float) -> void:
	if id == AgentState.PLAYER_ID and not seated:
		_stare_left = seconds


func flee_point(to: Vector3) -> Vector3:
	return _flee_point(to)


## Dove scappa lontano dal giocatore (`to` = dal corpo al giocatore): via di corsa;
## un bambino corre da un genitore, se ce n'è uno a portata (Childhood).
func _flee_point(to: Vector3) -> Vector3:
	if unharmable:
		var parents := {}
		for id in Childhood.parents_of(mind):
			if WorldState.minds.has(id) and WorldState.npc_positions.has(id):
				parents[id] = WorldState.npc_positions[id]
		var target := Childhood.flee_target(global_position, parents)
		if target != Vector3.INF and Vector2(target.x - global_position.x, target.z - global_position.z).length() > 1.5:
			return target
	return global_position - to.normalized() * 6.0


## Bussano alla porta di casa sua: se è in casa e sveglio va ad aprire.
func _on_door_knocked(owner_id: StringName, visitor_id: StringName, door: Door, visitor: Node3D) -> void:
	if owner_id != mind.npc_id or door_visit.is_active():
		return
	var at_home: bool = WorldState.is_at_home(mind.npc_id)
	var shout := TalkGate.door(mind, GameClock.time.total_hours) if at_home else &""
	if shout != &"":
		say_line(line_for(shout, TalkGate.LINES[shout]))  # grida da dentro, non viene ad aprire
		return
	if VisitRules.comes_to_door(mind, visitor_id, at_home):
		say_line(line_for(&"porta_chiede", VisitRules.LINES[&"porta_chiede"]))
		door_visit.start(door, visitor)


## Risposta data sulla soglia (DialogueBox, "Posso entrare?").
func door_answered(let_in: bool) -> void:
	door_visit.answered(let_in)


## Da seduto il corpo resta com'è la seduta (sedia, panca, panchina): girato dalla
## sua parte e con l'animazione da seduto, qualunque cosa abbia deciso il _think
## (guardare il giocatore, insospettirsi, salutare). Se invece deve camminare si alza.
func _keep_seat() -> void:
	if not seated:
		return
	if move_input.length() > 0.01:
		spot.release()
		return
	if is_instance_valid(spot.spot):
		rotation.y = spot.spot.global_rotation.y
	if spot.animation != &"":
		activity = spot.animation
		activity_prop = spot.prop


## Chi era seduto (o a una postazione) e adesso deve muoversi si alza: scappare,
## menare, correre a soccorrere qualcuno.
func _stand_if_moving() -> void:
	if seated and move_input.length() > 0.01:
		spot.release()


## Reazioni al giocatore che vengono prima della routine: scappa, lo insegue,
## lo avverte o si gira a guardare se ha sentito qualcosa. True se se ne occupa.
func _react_to_player(delta: float) -> bool:
	voice.tick(delta)
	var player := _player()
	if player == null or mind.is_asleep():
		return false
	voice.passing(player)
	var to := player.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	var level := mind.hostility_toward(player.character_id)
	if unharmable and level in [Hostility.Level.ATTACKING, Hostility.Level.HOSTILE]:
		level = Hostility.Level.FLEEING  # un bambino non mena e non insegue: scappa
	var aw: Awareness = mind.awareness.get(player.character_id)
	if level != Hostility.Level.ATTACKING and dread.update(delta, player, dist, aw != null and aw.detected):
		body_doing = "ha paura di te"
		return true
	if _stare_left > 0.0:
		# si ferma a guardarlo mentre gli dice qualcosa (un rimprovero, "cosa ci fai lì?")
		_stare_left -= delta
		face(player.global_position, delta)
		return true
	match level:
		Hostility.Level.ATTACKING:
			if fight.update(delta, player, dist):
				voice.react(level)
				return true
		Hostility.Level.FLEEING:
			if dist < FLEE_DISTANCE:
				var running := player.wants_sprint and player.horizontal_speed() > 0.5
				var armed := ArmedRules.carried(player.agent) != null
				if unharmable or Assault.keeps_fleeing(mind.relationships.get(player.character_id), armed, running):
					move_input = steer_to(_flee_point(to))
					wants_sprint = true
					voice.react(level)
					return true
				# viene piano e a mani vuote: lo tiene d'occhio, indietreggia se gli sta
				# addosso, ma lo lascia arrivare a distanza di parola (ExplainTalk)
				face(player.global_position, delta)
				if dist < WARY_DISTANCE:
					move_input = steer_to(_flee_point(to))
				if dist < WARY_SPEAK and voice.can_speak():
					say_line(line_for(&"rissa_diffida", Assault.LINES[&"rissa_diffida"]))
					voice.hush(3.0)
				return true
			# non torna verso chi lo ha fatto scappare: se la sua meta gli è vicina,
			# aspetta a distanza (prima andava e tornava al confine, e restava bloccato)
			var goal := _target_position()
			if dist < FLEE_DISTANCE + FLEE_WAIT_MARGIN and not _reached(goal) and goal.distance_to(player.global_position) < dist:
				face(player.global_position, delta)
				return true
		Hostility.Level.HOSTILE:
			if dist < CHASE_DISTANCE:
				if dist > CHASE_STOP:
					move_input = steer_to(player.global_position)
					wants_sprint = dist > 4.0
				else:
					face(player.global_position, delta)
				voice.react(level)
				return true
		Hostility.Level.WARNING:
			if dist < WARN_DISTANCE and aw != null and aw.detected:
				face(player.global_position, delta)
				voice.react(level)
				return true
	# Ha sentito o intravisto qualcosa: si ferma e si gira a guardare.
	if aw != null and not aw.detected and aw.state() == Awareness.State.SUSPICIOUS:
		if aw.seeing:
			return false  # lo vede arrivare in piena vista: lo segue con lo sguardo, non chiede "chi c'è?"
		face(player.global_position, delta)
		if voice.can_speak():
			say_line(line_for(&"insospettito", "Chi c'è?"))
			voice.hush(2.0)
		return true
	return false


## Una battuta detta ad alta voce, con la voce dell'abitante (LineGrammar);
## `listener` = a chi la dice (il giocatore, se non si sa).
func line_for(situation: StringName, fallback: String, listener: StringName = LineGrammar.PLAYER) -> String:
	var line := PhraseBook.pick(dialogue_books(), situation, mind, GameClock.time.hour(), WorldState.rng, &"", &"", MoodRules.state(mind, GameClock.time.total_hours))
	var text := LineGrammar.render(line.text if line != null else fallback, mind, WorldState.rng, listener, line == null or line.npc_id != &"")
	return PlayerTalk.with_greeting(text, mind, GameClock.time.hour())


func _player() -> Character:
	if _player_cache == null or not is_instance_valid(_player_cache):
		_player_cache = get_tree().get_first_node_in_group(&"player") as Character
	return _player_cache


## Frasario dell'NPC + frasario comune a tutti.
func dialogue_books() -> Array[PhraseBook]:
	var books: Array[PhraseBook] = [mind.phrase_book, BASE_PHRASES]
	if mind.voice != null and mind.voice.book != null:
		books.push_front(mind.voice.book)
	return books


## Gli argomenti di cui si può parlare con questo NPC
## (data/dialogue/argomenti/<id>.tres; vuoto se il file non c'è).
func dialogue_topics() -> TopicBook:
	var path := "res://data/dialogue/argomenti/%s.tres" % mind.npc_id
	if ResourceLoader.exists(path):
		return load(path) as TopicBook
	return TopicBook.new()


## Statura del corpo: quella della scheda, più piccola per un bambino (Childhood).
func body_scale() -> float:
	if definition == null:
		return 1.0
	return definition.height_scale * Childhood.body_scale(definition.age)


## Punto da guardare quando gli si parla (più o meno gli occhi).
func head_position() -> Vector3:
	var h := 1.55 * body_scale()
	return global_position + Vector3(0.0, h, 0.0)


func begin_conversation(partner: Node3D) -> void:
	conversation_partner = partner
	label.visible = false  # nome e battute sono già nella finestra di dialogo


func end_conversation() -> void:
	conversation_partner = null
	door_visit.conversation_ended()
	label.visible = true


func face(point: Vector3, delta: float) -> void:
	if seated:
		return  # da seduto resta girato come la seduta: guarda solo con gli occhi
	var to := point - global_position
	if Vector2(to.x, to.z).length() > 0.05:
		rotation.y = lerp_angle(rotation.y, atan2(-to.x, -to.z), clampf(turn_speed * delta, 0.0, 1.0))


## Il nome che il giocatore legge: quello vero solo dopo la presentazione (Acquaintance).
func shown_name() -> String:
	return Acquaintance.shown_name(WorldState.player_knowledge, mind.npc_id, mind.display_name)


func say_line(text: String) -> void:
	label.text = "%s: %s" % [shown_name(), text]
	_say_timer = 6.0


func _update_label(delta: float) -> void:
	_bubble.follow(mind.reaction, delta)
	_scale_label()
	if visage != null and _near_player(FACE_DETAIL_DISTANCE):
		var look: Variant = reflex.look_point()
		if look != null:
			pass  # un rumore, uno sparo: guarda là, anche mentre parla
		elif conversation_partner != null:
			look = conversation_partner.global_position + Vector3(0, 1.6, 0)
		elif glance.look_point() != null:
			look = glance.look_point()  # uno che passa
		elif _player() != null and _player().global_position.distance_to(global_position) < FACE_LOOK_DISTANCE:
			look = _player().global_position + Vector3(0, 1.6, 0)
		visage.follow(mind, look, delta)
		_turn_head(look, delta)
	if conversation_partner != null:
		return  # le battute sono nella finestra di dialogo
	if _say_timer > 0.0:
		_say_timer -= delta
		return
	var doing := "morto" if mind.is_dead() else ("moribondo" if is_dying() else ("a terra" if is_knocked_out() else (body_doing if body_doing != "" else (mind.current.display_name if mind.current != null else "..."))))
	label.text = "%s\n%s" % [shown_name(), doing]


func _near_player(distance: float) -> bool:
	var p := _player()
	return p == null or conversation_partner != null or p.global_position.distance_squared_to(global_position) < distance * distance


## Quanto gira la testa verso chi guarda (oltre agli occhi) e quanto in fretta.
const HEAD_TURN_MAX := deg_to_rad(40.0)
const HEAD_TILT_MAX := deg_to_rad(15.0)
const HEAD_TURN_SPEED := 5.0
## Un perno sotto la testa animata: l'animazione muove "Head", lo sguardo gira questo.
var _gaze_pivot: Node3D


func _make_gaze_pivot() -> void:
	var head := model.get_node_or_null(^"Hips/Spine/Head") as Node3D
	if head == null:
		return
	_gaze_pivot = Node3D.new()
	_gaze_pivot.name = "Sguardo"
	var parts := head.get_children()
	head.add_child(_gaze_pivot)
	for part in parts:
		part.reparent(_gaze_pivot, false)


## Dove guarda la testa, in pianta (la vista parte da qui: actors/npc/perception.gd).
## Sdraiato o senza testa da girare vale la direzione del corpo.
func gaze_forward() -> Vector3:
	var body := -global_transform.basis.z
	if _gaze_pivot == null or not _gaze_pivot.is_inside_tree():
		return body
	var head := -_gaze_pivot.global_transform.basis.z
	head.y = 0.0
	# un capo chino (dorme, zappa) non guarda per terra: conta dove punta il corpo più il giro della testa
	return body.rotated(Vector3.UP, _gaze_pivot.rotation.y) if head.length() < 0.5 or head.dot(body) < 0.0 else head.normalized()


## Gira un po' la testa verso `look` (dove guarda, o null = dritto davanti).
func _turn_head(look: Variant, delta: float) -> void:
	if _gaze_pivot == null:
		return
	var yaw := 0.0
	var pitch := 0.0
	if look is Vector3 and not is_knocked_out() and not mind.is_dead():
		var head := _gaze_pivot.get_parent() as Node3D
		var local := head.global_transform.affine_inverse() * (look as Vector3)
		if local.z < 0.0:  # davanti: dietro le spalle non si gira
			yaw = clampf(atan2(-local.x, -local.z), -HEAD_TURN_MAX, HEAD_TURN_MAX)
			pitch = clampf(atan2(local.y, Vector2(local.x, local.z).length()), -HEAD_TILT_MAX, HEAD_TILT_MAX)
	var k := clampf(HEAD_TURN_SPEED * delta, 0.0, 1.0)
	_gaze_pivot.rotation.y = lerp_angle(_gaze_pivot.rotation.y, yaw, k)
	_gaze_pivot.rotation.x = lerp_angle(_gaze_pivot.rotation.x, pitch, k)


## La scritta sopra la testa segue la testa (seduto, chino, a terra), sempre alla
## stessa distanza sopra di lei, in proporzione alla statura (cappelli compresi).
const LABEL_ABOVE_HEAD := 0.72


func _follow_head_with_label() -> void:
	var head := model.get_node_or_null(^"Hips/Spine/Head") as Node3D if model != null else null
	if head == null:
		return
	label.global_position = head.global_position + Vector3.UP * (LABEL_ABOVE_HEAD * body_scale())


## Grandezza della scritta: le regole comuni di FloatingLabel (si legge anche da lontano).
func _scale_label() -> void:
	_follow_head_with_label()
	FloatingLabel.fit(label)


## Come il giocatore: ciò che raccoglie lo tiene in mano, se la mano è libera
## (Ernesto torna dal bosco con la legna in mano).
func _on_picked_up(item: ItemInstance) -> void:
	if equipped == null and slot_of(item) == &"":
		equip(item, AgentState.SLOT_MAIN)

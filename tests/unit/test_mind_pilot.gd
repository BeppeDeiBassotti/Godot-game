extends TestCase
## Un abitante guidato da fuori (MindPilot, esperimento con Bill e Claude Haiku): il
## modello sceglie solo tra le azioni offerte, la decisione arrivata vince sui punteggi,
## spento tutto torna come prima, e racconta solo quello che ha deciso lui.

const DEF: NpcDefinition = preload("res://data/npcs/bill.tres")
const ROSA: NpcDefinition = preload("res://data/npcs/rosa.tres")


func _ctx(hour := 13.0) -> WorldContext:
	var ctx := WorldContext.new()
	ctx.day = 2
	ctx.hour = hour
	ctx.rng = seeded_rng()
	var tags: Array[StringName] = [&"acqua", &"strada"]
	var none: Array[StringName] = []
	for id: StringName in [&"piazzetta", &"fermata", &"riparo_bill", &"osteria"]:
		ctx.places[id] = PlaceInfo.create(id, Vector3.ZERO, tags if id in [&"piazzetta", &"fermata"] else none, 0.0, 24.0, &"bill" if id == &"riparo_bill" else &"")
	ctx.places[&"casa_rosa"] = PlaceInfo.create(&"casa_rosa", Vector3.ZERO, [], 0.0, 24.0, &"rosa")
	ctx.npc_places = {&"bill": &"fermata", &"rosa": &"piazzetta"}
	return ctx


func _bill() -> NpcMind:
	var mind := NpcMind.from_definition(DEF)
	mind.pilot = MindPilot.new()
	mind.pilot.active = true
	return mind


func _minds(bill: NpcMind) -> Dictionary:
	return {&"bill": bill, &"rosa": NpcMind.from_definition(ROSA)}


func _reply(d: Dictionary) -> Dictionary:
	return {"type": "message", "stop_reason": "end_turn", "content": [{"type": "text", "text": "Ecco:\n" + JSON.stringify(d)}]}


func test_message_offers_only_what_the_world_allows() -> void:
	var bill := _bill()
	var ctx := _ctx()
	var msg := PilotPrompt.decide_message(bill, ctx, _minds(bill), "prova")
	var text: String = msg.text
	var actions: Dictionary = msg.offered.actions
	assert_true(actions.has("elemosina") and actions.has("pilota_andare") and actions.has("pilota_parlare"))
	assert_true(text.contains("Chiedere spiccioli in piazza"))
	assert_true(text.contains("Per abitudine adesso faresti"), "vede anche cosa farebbe la mente normale")
	assert_true(text.contains("Rosa") and text.contains("prova"))
	var places: Array = msg.offered.places["pilota_andare"]
	assert_true(places.has(&"osteria") and places.has(&"riparo_bill"))
	assert_false(places.has(&"casa_rosa"), "in casa d'altri non ci va di sua voglia")
	assert_eq(msg.offered.people, [&"rosa"] as Array[StringName])


func test_system_prompt_gives_the_pilot_his_secrets() -> void:
	var bill := _bill()
	bill.secrets.assign(SecretCatalog.shared().of(&"bill"))
	var p := PilotPrompt.decide_system(bill, LiveVoice.card_for(&"bill"))
	assert_true(p.contains("capo") and p.contains("corriera"))
	assert_true(p.contains("Guglielmo"), "sa chi è davvero: decide lui se dirlo")
	assert_true(p.contains("JSON") and p.contains("racconta"))


func test_read_accepts_a_good_decision_and_refuses_the_rest() -> void:
	var bill := _bill()
	var ctx := _ctx()
	var offered: Dictionary = PilotPrompt.decide_message(bill, ctx, _minds(bill), "").offered
	var ok := PilotPrompt.read(_reply({"azione": "pilota_parlare", "con": "rosa", "perche": "Ha sempre un euro.", "dice": "Rosa! Capo!"}), offered, ctx)
	assert_eq(ok.error, "")
	assert_eq(ok.place, &"piazzetta", "il posto è dov'è lei")
	assert_eq(ok.talk_to, &"rosa")
	assert_eq(ok.say, "Rosa! Capo!")
	assert_true(str(PilotPrompt.read(_reply({"azione": "volare"}), offered, ctx).error) != "")
	assert_true(str(PilotPrompt.read(_reply({"azione": "pilota_andare", "posto": "casa_rosa"}), offered, ctx).error) != "")
	assert_true(str(PilotPrompt.read(_reply({"azione": "pilota_parlare", "con": "aldo"}), offered, ctx).error) != "")
	assert_true(str(PilotPrompt.read({"type": "error", "error": {"message": "no"}}, offered, ctx).error) != "")
	assert_true(str(PilotPrompt.read({"content": [{"type": "text", "text": "non so"}]}, offered, ctx).error) != "")
	# un posto sbagliato per un'azione con il posto fisso si ignora: lo sa la simulazione
	var fixed := PilotPrompt.read(_reply({"azione": "elemosina", "posto": "luna"}), offered, ctx)
	assert_eq(fixed.error, "")
	assert_eq(fixed.place, &"")


func test_decision_wins_over_scores_and_goes_where_told() -> void:
	var bill := _bill()
	var ctx := _ctx()
	var offered: Dictionary = PilotPrompt.decide_message(bill, ctx, _minds(bill), "").offered
	bill.pilot.pending = PilotPrompt.read(_reply({"azione": "pilota_andare", "posto": "osteria", "perche": "Ho sete."}), offered, ctx)
	bill.tick(0.01, ctx)
	assert_eq(bill.current.id, MindPilot.GO_ID)
	assert_eq(bill.current_target, &"osteria")
	assert_true(bill.pilot.own_current)
	assert_eq(bill.pilot.last_why, "Ho sete.")
	# finita l'azione senza una decisione nuova: sceglie la mente e intanto la chiede
	bill.current_elapsed = 10.0
	bill.tick(0.01, ctx)
	assert_true(bill.current != null and bill.current.id != MindPilot.GO_ID)
	assert_false(bill.pilot.own_current)
	assert_true(bill.pilot.ask_now != "")


func test_apply_now_switches_and_terror_wins() -> void:
	var bill := _bill()
	var ctx := _ctx()
	bill.tick(0.01, ctx)
	var offered: Dictionary = PilotPrompt.decide_message(bill, ctx, _minds(bill), "").offered
	bill.pilot.pending = PilotPrompt.read(_reply({"azione": "pilota_parlare", "con": "rosa"}), offered, ctx)
	assert_true(bill.pilot.apply_now(bill, ctx))
	assert_eq(bill.current.id, MindPilot.TALK_ID)
	assert_eq(bill.current_target, &"piazzetta")
	assert_eq(bill.pilot.partner([&"rosa", &"gigi"] as Array[StringName]), &"rosa")
	# una decisione non più valida (il posto si è chiuso) non si applica
	bill.pilot.pending = PilotPrompt.read(_reply({"azione": "pilota_andare", "posto": "osteria"}), offered, ctx)
	(ctx.places[&"osteria"] as PlaceInfo).close_hour = 1.0
	assert_false(bill.pilot.apply_now(bill, ctx))
	assert_eq(bill.current.id, MindPilot.TALK_ID)


func test_switched_off_is_the_usual_mind() -> void:
	var a := NpcMind.from_definition(DEF)
	var b := _bill()
	b.pilot.active = false
	b.pilot.pending = {"action": b.pilot.go_action(), "place": &"osteria"}
	var ctx_a := _ctx()
	var ctx_b := _ctx()
	for i in 40:
		a.tick(0.1, ctx_a)
		b.tick(0.1, ctx_b)
		assert_eq(b.current.id if b.current != null else &"", a.current.id if a.current != null else &"", "stessa scelta al tick %d" % i)


func test_tells_only_what_he_chose() -> void:
	var bill := _bill()
	var rosa := NpcMind.from_definition(ROSA)
	var fact := Memory.new()
	fact.subject = &"aldo"
	fact.verb = &"stole"
	fact.object = &"gigi"
	fact.emotional_weight = -40.0
	bill.memory.add(fact)
	assert_eq(RumorExchange.tell(bill, rosa, seeded_rng()), null, "non ha deciso di raccontare niente")
	assert_false(rosa.memory.knows(fact.key()))
	bill.pilot.tell = [fact.key()]
	var heard := RumorExchange.tell(bill, rosa, seeded_rng())
	assert_not_null(heard)
	assert_true(rosa.memory.knows(fact.key()))
	assert_eq(heard.heard_from, &"bill")


func test_talk_prompt_lets_him_decide_but_keeps_facts() -> void:
	var bill := _bill()
	bill.voice = VoiceProfile.for_npc(&"bill")
	bill.pilot.last_why = "Aspetto uno."
	var topics: Array[DialogueTopic] = []
	var sys := PilotPrompt.talk_system(bill, LiveVoice.card_for(&"bill"), topics, 0.0, seeded_rng())
	assert_true(sys.contains("FATTO") and sys.contains("SUGGERIMENTO") and sys.contains("capo"))
	var ctx := _ctx()
	var free := PilotPrompt.talk_turn(bill, null, ctx, "Che fai?", "Aspetto, capo.", false)
	assert_true(free.contains("SUGGERIMENTO") and free.contains("Aspetto uno.") and free.contains("Che fai?"))
	assert_true(PilotPrompt.talk_turn(bill, null, ctx, "Compro.", "Tre euro.", true).contains("(FATTO)"))

extends TestCase
## Le facce (sim/character/face_rules.gd): espressione dall'umore e dal carattere,
## la micro-espressione di chi maschera, lo stile dello sguardo.


func _mind(id: String, mood := 70.0) -> NpcMind:
	var m := NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))
	m.satisfaction = mood
	return m


func test_ernesto_frowns_rosa_smiles() -> void:
	var e := FaceRules.base(_mind("ernesto"))
	var r := FaceRules.base(_mind("rosa"))
	assert_true(float(e["brow_angle"]) >= 0.4, "Ernesto è aggrottato anche quando sta bene")
	assert_true(float(r["mouth_curve"]) > float(e["mouth_curve"]) + 0.3, "Rosa sorride più di Ernesto")
	assert_true(float(r["mouth_curve"]) >= 0.5)


func test_mood_moves_the_mouth() -> void:
	var happy := FaceRules.base(_mind("giulia", 80.0))
	var sad := FaceRules.base(_mind("giulia", 15.0))
	assert_true(float(happy["mouth_curve"]) > 0.2 and float(sad["mouth_curve"]) < -0.4)
	assert_true(float(sad["brow_angle"]) < 0.0, "sopracciglia tristi")


func test_hostility_shows_on_the_face() -> void:
	var m := _mind("giulia")
	m.relationship_with(AgentState.PLAYER_ID).hostility = Hostility.Level.HOSTILE
	assert_true(float(FaceRules.base(m)["brow_angle"]) >= 0.8)


func test_knocked_out_keeps_eyes_shut_and_makes_no_faces() -> void:
	var m := _mind("rosa")
	m.agent.condition.take_damage(500.0, 0.0, AgentState.PLAYER_ID, 2.0)
	assert_true(m.is_knocked_out())
	ReactionRules.react(m, Reaction.Kind.ANGER, AgentState.PLAYER_ID, 0.0)
	var e := FaceRules.expression(m, 0.1)
	assert_true(float(e["lids"]) >= 0.9, "occhi chiusi")
	assert_almost(float(e["mouth_curve"]), 0.0, 0.01, "niente sorriso né smorfia")
	assert_eq(FaceRules.gaze(m), FaceRules.Gaze.AHEAD)


func test_masked_reaction_flashes_the_truth_then_the_mask() -> void:
	var m := _mind("rosa")
	ReactionRules.react(m, Reaction.Kind.ALARM, AgentState.PLAYER_ID, 1.0)
	assert_eq(FaceRules.reaction_on_face(m.reaction, 0.1), Reaction.Kind.ALARM, "per un attimo la verità")
	assert_eq(FaceRules.reaction_on_face(m.reaction, FaceRules.MICRO_SECONDS + 0.1), Reaction.Kind.LIKE, "poi il sorriso")
	assert_eq(FaceRules.reaction_on_face(m.reaction, FaceRules.HOLD_SECONDS + 0.1), Reaction.Kind.NONE, "poi la faccia di sempre")
	assert_true(float(FaceRules.expression(m, 0.1)["brow_lift"]) >= 0.9, "sopracciglia su nell'attimo vero")
	var g := _mind("giulia")
	ReactionRules.react(g, Reaction.Kind.ANGER, AgentState.PLAYER_ID, 1.0)
	assert_eq(FaceRules.reaction_on_face(g.reaction, 0.1), Reaction.Kind.ANGER, "chi non maschera mostra subito")


func test_proud_ernesto_hides_anger_but_the_face_betrays_him() -> void:
	var m := _mind("ernesto")
	ReactionRules.react(m, Reaction.Kind.ANGER, AgentState.PLAYER_ID, 1.0)
	assert_eq(m.reaction.shown, Reaction.Kind.NONE)
	assert_eq(FaceRules.reaction_on_face(m.reaction, 0.1), Reaction.Kind.ANGER)
	assert_eq(FaceRules.expression(m, 1.0), FaceRules.base(m), "poi fa finta di niente")


func test_gaze_follows_character() -> void:
	assert_eq(FaceRules.gaze(_mind("giulia")), FaceRules.Gaze.FOLLOW, "Giulia, curiosa, ti segue con gli occhi")
	assert_eq(FaceRules.gaze(_mind("ernesto")), FaceRules.Gaze.SIDEWAYS, "Ernesto, che non si fida, guarda di sbieco")
	assert_eq(FaceRules.gaze(_mind("rosa")), FaceRules.Gaze.FOLLOW, "Rosa, curiosa")
	var o := _mind("ottavio")
	assert_eq(FaceRules.gaze(o), FaceRules.Gaze.WANDER, "Ottavio, stralunato")
	o.satisfaction = 10.0
	assert_eq(FaceRules.gaze(o), FaceRules.Gaze.DOWN, "giù di morale guarda in basso")
	var r := _mind("rosa")
	r.relationship_with(AgentState.PLAYER_ID).adjust_lasting(-60.0, 0.0)
	assert_eq(FaceRules.gaze(r), FaceRules.Gaze.SIDEWAYS, "chi ce l'ha con te ti guarda storto")


func test_describe_reads_well() -> void:
	assert_true(FaceRules.describe(_mind("ernesto")).contains("aggrottato"))
	assert_true(FaceRules.describe(_mind("rosa")).contains("sorride"))

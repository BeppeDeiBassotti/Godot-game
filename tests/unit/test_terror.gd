extends TestCase
## Lo stato "terrorizzato" (Terror, MoodRules): suo, non verso il giocatore, con una
## causa. Spari sentiti (dal secondo colpo), morti visti, zombie.


func _mind(id: StringName) -> NpcMind:
	return NpcMind.from_definition(load("res://data/npcs/%s.tres" % id))


func test_one_shot_is_not_enough_two_are() -> void:
	var rosa := _mind(&"rosa")
	assert_false(Terror.on_shot(rosa, false, 10.0), "un colpo solo: si gira e basta")
	assert_false(Terror.is_terrified(rosa, 10.0))
	assert_true(Terror.on_shot(rosa, false, 10.05), "al secondo: terrore")
	assert_true(Terror.is_terrified(rosa, 11.0))
	assert_eq(Terror.cause_of(rosa), Terror.CAUSE_SHOTS)
	assert_true(rosa.household.is_cautious(), "si chiude in casa a chiave")
	assert_false(Terror.is_terrified(rosa, 20.0), "poi passa")


func test_shots_far_apart_are_forgotten_and_seeing_counts_double() -> void:
	var a := _mind(&"giulia")
	Terror.on_shot(a, false, 10.0)
	assert_false(Terror.on_shot(a, false, 12.0), "due colpi a ore di distanza non spaventano")
	var b := _mind(&"giulia")
	assert_true(Terror.on_shot(b, true, 10.0), "chi vede sparare si spaventa subito")


func test_more_corpses_more_terror() -> void:
	var a := _mind(&"ernesto")
	var b := _mind(&"ernesto")
	Terror.on_corpse(a, 1, 5.0)
	Terror.on_corpse(b, 3, 5.0)
	assert_true(Terror.is_terrified(a, 6.0))
	assert_eq(Terror.cause_of(a), Terror.CAUSE_CORPSE)
	assert_true(MoodRules.until_of(b, MoodRules.TERRIFIED) > MoodRules.until_of(a, MoodRules.TERRIFIED), "tre morti fanno più paura di uno")


func test_status_survives_save_and_shows_in_debug() -> void:
	var a := _mind(&"rosa")
	Terror.on_corpse(a, 1, 5.0)
	var b := _mind(&"rosa")
	MindSave.load_dict(b, JSON.parse_string(JSON.stringify(SaveCodec.plain(MindSave.to_dict(a)))))
	assert_true(Terror.is_terrified(b, 6.0), "salvato con la mente")
	assert_true(MoodRules.describe(b, 6.0, Terror.CAUSE_NAMES).contains("terrorizzato"))
	assert_eq(MoodRules.describe(b, 50.0), "", "tranquillo: niente riga")


func test_terror_is_a_mood_above_the_scale() -> void:
	var a := _mind(&"rosa")
	var calm := MoodRules.word(a, 5.0)
	assert_true(calm != "terrorizzato")
	Terror.on_corpse(a, 1, 5.0)
	assert_eq(MoodRules.word(a, 6.0), "terrorizzato", "finché dura scavalca contento/scontento")
	assert_eq(MoodRules.word(a, 50.0), MoodRules.scale_word(a.satisfaction), "poi torna la scala")


## Scheda 24, gioco punitivo: chi ha visto sparare in paese ricorda il colpevole.
func _saw_shooting(mind: NpcMind, now: float) -> void:
	var fact := Memory.new()
	fact.subject = AgentState.PLAYER_ID
	fact.verb = Gunfire.VERB_VILLAGE
	fact.place = &"piazzetta"
	fact.game_time = now
	fact.emotional_weight = Gunfire.WEIGHT_VILLAGE
	mind.memory.add(fact)


func test_seeing_the_shooter_again_brings_terror_back() -> void:
	var rosa := _mind(&"rosa")
	_saw_shooting(rosa, 10.0)
	assert_true(Offense.shuns(rosa, AgentState.PLAYER_ID), "sparare in paese è un fatto grave: non ti parla")
	assert_false(Terror.is_terrified(rosa, 15.0))
	assert_true(Terror.on_culprit_seen(rosa, AgentState.PLAYER_ID, 15.0), "ti rivede: lo grida")
	assert_true(Terror.is_terrified(rosa, 15.5), "e torna terrorizzata")
	assert_eq(Terror.cause_of(rosa), Terror.CAUSE_RETURN)
	assert_false(Terror.on_culprit_seen(rosa, AgentState.PLAYER_ID, 15.1), "non grida a ogni sguardo")


func test_neighbours_who_know_hear_the_shout() -> void:
	var ines := _mind(&"ines")
	assert_false(Terror.on_culprit_shouted(ines, AgentState.PLAYER_ID, 15.0), "chi non sa niente non si spaventa per un grido")
	_saw_shooting(ines, 10.0)
	assert_true(Terror.on_culprit_shouted(ines, AgentState.PLAYER_ID, 15.0))


func test_the_brave_confront_instead_of_hiding() -> void:
	for id: StringName in [&"ernesto", &"toni", &"cuccurullo", &"rosa", &"ines", &"giulia", &"bill", &"gigi"]:
		var m := _mind(id)
		_saw_shooting(m, 10.0)
		var brave := Offense.stance(m, AgentState.PLAYER_ID) == Offense.Stance.AGGRESSIVE
		Terror.on_culprit_seen(m, AgentState.PLAYER_ID, 15.0)
		# l'appuntato non si rintana mai (Terror.on_duty): è il suo mestiere
		assert_eq(Terror.is_terrified(m, 15.2), not brave and not Terror.on_duty(m), "%s: chi ha fegato ti affronta, gli altri si chiudono in casa" % id)


## Scheda 24, A3: è la mente che sceglie di restare a casa, non il corpo che la scavalca.
func test_terrified_mind_does_not_want_to_go_out() -> void:
	var rosa := _mind(&"rosa")
	var ctx := WorldContext.new()
	var home := PlaceInfo.create(&"casa_rosa", Vector3.ZERO)
	home.owner_id = &"rosa"
	ctx.places = {&"casa_rosa": home, &"osteria": PlaceInfo.create(&"osteria", Vector3(10, 0, 0))}
	var out := NpcAction.new()
	out.target_place = &"osteria"
	var bed := NpcAction.new()
	bed.target_place = &"casa_rosa"
	assert_eq(MoodRules.action_factor(rosa, out, ctx, 10.0), 1.0, "calma: va all'osteria come sempre")
	Terror.on_corpse(rosa, 1, 10.0)
	assert_true(MoodRules.action_factor(rosa, out, ctx, 10.5) < 0.1, "terrorizzata: fuori casa non ci vuole andare")
	assert_eq(MoodRules.action_factor(rosa, bed, ctx, 10.5), 1.0, "a casa sua sì")


## Scheda 24, A6: dove ha visto un morto ci torna malvolentieri.
func test_marked_places_are_avoided() -> void:
	var giulia := _mind(&"giulia")
	var ctx := WorldContext.new()
	ctx.places = {&"fontana": PlaceInfo.create(&"fontana", Vector3.ZERO), &"piazzetta": PlaceInfo.create(&"piazzetta", Vector3(5, 0, 0))}
	var drink := NpcAction.new()
	drink.target_place = &"fontana"
	var walk := NpcAction.new()
	walk.target_place = &"piazzetta"
	var m := Memory.new()
	m.subject = &"player"
	m.verb = &"killed"
	m.object = &"ottavio"
	m.place = &"fontana"
	m.emotional_weight = -100.0
	giulia.memory.add(m)
	assert_true(MoodRules.action_factor(giulia, drink, ctx, 100.0) < 0.3, "alla fontana dove ha visto il morto non ci va")
	assert_eq(MoodRules.action_factor(giulia, walk, ctx, 100.0), 1.0, "in piazza sì")
	m.salience = MemoryStore.MARK_FLOOR
	giulia.memory.version += 1  # come fa decay() a ogni tick
	var later := MoodRules.action_factor(giulia, drink, ctx, 2000.0)
	assert_true(later > 0.5 and later < 1.0, "mesi dopo ci torna, ma un po' di disagio resta: %.2f" % later)


func test_shaken_after_terror_walks_slow_and_avoids_company() -> void:
	var rosa := _mind(&"rosa")
	rosa.satisfaction = 60.0
	Terror.terrify(rosa, 3.0, Terror.CAUSE_SHOTS, 10.0)
	var until := MoodRules.until_of(rosa, MoodRules.TERRIFIED)
	assert_eq(MoodRules.state(rosa, 11.0), MoodRules.TERRIFIED)
	assert_true(bool(MoodRules.gait(MoodRules.state(rosa, 11.0))["sprint"]), "terrorizzata corre")
	assert_eq(MoodRules.state(rosa, until + 1.0), MoodRules.SHAKEN, "passato il terrore resta scossa")
	assert_eq(MoodRules.word(rosa, until + 1.0), "scosso")
	assert_true(float(MoodRules.gait(MoodRules.SHAKEN)["pace"]) < 1.0, "scossa cammina piano")
	var chat := NpcAction.new()
	chat.satisfies = {&"socialita": 10.0}
	var ctx := WorldContext.new()
	assert_true(MoodRules.action_factor(rosa, chat, ctx, until + 1.0) < 0.5, "scossa non cerca compagnia")
	assert_eq(MoodRules.state(rosa, until + MoodRules.SHAKEN_HOURS + 1.0), &"", "dopo qualche ora torna tranquilla")
	assert_eq(MoodRules.action_factor(rosa, chat, ctx, until + MoodRules.SHAKEN_HOURS + 1.0), 1.0)
	rosa.satisfaction = 10.0
	assert_eq(MoodRules.state(rosa, until + MoodRules.SHAKEN_HOURS + 1.0), MoodRules.ANGRY, "scontenta in fondo: arrabbiata")


func test_courage_sets_the_panic_threshold_and_how_long_it_lasts() -> void:
	var brave := _mind(&"ernesto")
	var timid := _mind(&"gigi")
	assert_eq(Terror.shots_to_panic(brave), Terror.SHOTS_TO_PANIC + 1, "Ernesto regge un colpo in più")
	assert_eq(Terror.shots_to_panic(timid), 1, "Gigi va nel panico al primo colpo")
	assert_true(Terror.on_shot(timid, false, 1.0), "un colpo solo e Gigi è terrorizzato")
	assert_false(Terror.on_shot(brave, false, 1.0), "Ernesto al primo colpo no")
	assert_true(Terror.nerve(brave) < 1.0 and Terror.nerve(timid) > 1.0, "a chi ha coraggio passa prima")
	var p := Personality.new()
	p.courage = 90.0
	var q := Personality.new()
	q.courage = 10.0
	assert_true(Assault.courage(p, 0.0, 100.0, false) >= Assault.FIGHT_AT, "chi ha coraggio affronta")
	assert_true(Assault.courage(q, 0.0, 100.0, false) < Assault.FIGHT_AT, "chi non ne ha cede")
	assert_true(Assault.courage(Personality.new(), 0.0, 100.0, false) == 40.0, "a carattere tutto 50 come prima")


func test_a_far_shot_counts_half_and_the_woods_do_not_terrify() -> void:
	# revisione I2: a 5 m e a 100 m era lo stesso, e anche a caccia nel bosco
	assert_eq(Terror.shot_share(10.0, 100.0, true, false), 1.0, "vicino conta intero")
	assert_eq(Terror.shot_share(80.0, 100.0, true, false), Terror.FAR_SHARE, "lontano conta metà")
	assert_eq(Terror.shot_share(80.0, 100.0, true, true), 1.0, "chi vede sparare in paese conta intero")
	assert_eq(Terror.shot_share(10.0, 100.0, false, false), 0.0, "nel bosco chi sente non si spaventa")
	var rosa := _mind(&"rosa")
	assert_false(Terror.on_shot(rosa, false, 10.0, Terror.FAR_SHARE))
	assert_false(Terror.on_shot(rosa, false, 10.01, Terror.FAR_SHARE), "due colpi lontani non bastano")
	assert_false(Terror.on_shot(rosa, false, 10.02, 0.0), "uno nel bosco non conta")
	assert_false(Terror.is_terrified(rosa, 10.03))
	assert_true(Terror.on_shot(rosa, false, 10.03, 1.0), "poi uno vicino: terrore")
	var gigi := _mind(&"gigi")
	assert_false(Terror.on_shot(gigi, false, 1.0, Terror.FAR_SHARE), "anche il pauroso regge un colpo lontano")


func test_the_officer_does_not_hide() -> void:
	var cop := _mind(&"cuccurullo")
	assert_false(Terror.on_corpse(cop, 3, 5.0), "tre morti: l'appuntato non si rintana")
	assert_false(Terror.is_terrified(cop, 5.5))
	Terror.on_shot(cop, true, 6.0)
	Terror.on_shot(cop, true, 6.01)
	assert_false(Terror.is_terrified(cop, 6.1), "e nemmeno per gli spari")

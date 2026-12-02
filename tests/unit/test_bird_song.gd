extends TestCase
## Gli uccelli stanno sugli alberi (sim/audio/bird_song.gd): cantano da lì, non da
## addosso al giocatore, e volano via se ci si avvicina.


## Un filare di alberi lungo x, ogni 5 metri, come li dà TerrainZones.trees_near().
func _row(listener: Vector3, from_x: float, count: int) -> Array[Dictionary]:
	var trees: Array[Dictionary] = []
	for i in count:
		var p := Vector3(from_x + i * 5.0, 0.0, 0.0)
		var d := Vector2(p.x - listener.x, p.z - listener.z).length()
		if d <= BirdSong.HEAR_RADIUS:
			trees.append({"species": &"faggio", "position": p, "distance": d})
	return trees


func _at(p: Vector3) -> Array[Vector3]:
	var a: Array[Vector3] = [p]
	return a


func test_no_trees_no_birds() -> void:
	var s := BirdSong.new()
	var empty: Array[Dictionary] = []
	var out := s.update(Vector3.ZERO, empty, _at(Vector3.ZERO), 1.0, 1.0, seeded_rng())
	assert_eq(s.perches.size(), 0)
	assert_eq((out.songs as Array).size(), 0)
	assert_almost(BirdSong.bed_amount(0), BirdSong.BED_MIN)
	assert_true(BirdSong.bed_amount(200) > BirdSong.bed_amount(20), "nel bosco fitto il coro è più forte")


func test_birds_perch_on_trees_away_from_the_listener() -> void:
	var s := BirdSong.new()
	var me := Vector3.ZERO
	var trees := _row(me, -40.0, 17)
	var rng := seeded_rng()
	var heard := 0
	for i in 40:
		var out := s.update(me, trees, _at(me), 1.0, 0.5, rng)
		heard += (out.songs as Array).size()
	assert_true(s.perches.size() > 0, "con gli alberi intorno ci sono uccelli")
	for p in s.perches:
		var on_tree := false
		for t in trees:
			on_tree = on_tree or t.position == p
		assert_true(on_tree, "ogni posatoio è un albero vero")
		assert_true(Vector2(p.x, p.z).length() >= BirdSong.SETTLE_MIN, "non si posano vicino a chi ascolta")
	assert_true(heard > 0, "in venti secondi qualcuno canta")


func test_walking_up_to_a_tree_scares_them_away() -> void:
	var s := BirdSong.new()
	var me := Vector3.ZERO
	var trees := _row(me, 15.0, 4)  # alberi a 15, 20, 25, 30 m
	var rng := seeded_rng()
	s.update(me, trees, _at(me), 1.0, 0.5, rng)
	assert_true(s.perches.size() > 0)
	var perch: Vector3 = s.perches[0]
	# il giocatore va sotto l'albero
	var under := perch + Vector3(1.0, 0.0, 0.0)
	var out := s.update(under, _row(under, 15.0, 4), _at(under), 1.0, 0.5, rng)
	assert_true((out.flushed as Array).has(perch), "lo stormo si alza con un frullo d'ali")
	assert_false(s.perches.has(perch), "e non resta su quell'albero")
	# torna indietro: per un po' su quell'albero non tornano
	s.update(me, trees, _at(me), 1.0, 0.5, rng)
	assert_false(s.perches.has(perch), "l'albero lasciato resta vuoto per un po'")


func test_birds_do_not_follow_the_player() -> void:
	var s := BirdSong.new()
	var rng := seeded_rng()
	var trees := _row(Vector3.ZERO, -40.0, 17)
	s.update(Vector3.ZERO, trees, _at(Vector3.ZERO), 1.0, 0.5, rng)
	var before := s.perches.duplicate()
	assert_true(before.size() > 0)
	# il giocatore se ne va lontano, dove non ci sono alberi
	var far := Vector3(300.0, 0.0, 0.0)
	var none: Array[Dictionary] = []
	var out := s.update(far, none, _at(far), 1.0, 0.5, rng)
	assert_eq(s.perches.size(), 0, "gli uccelli restano sui loro alberi, lontani")
	assert_eq((out.flushed as Array).size(), 0, "nessuno li ha spaventati: semplicemente non si sentono più")


func test_birds_sleep_at_night() -> void:
	var s := BirdSong.new()
	var trees := _row(Vector3.ZERO, -40.0, 17)
	s.update(Vector3.ZERO, trees, _at(Vector3.ZERO), 0.0, 0.5, seeded_rng())
	assert_eq(s.perches.size(), 0)
	assert_eq(BirdSong.wanted_perches(80, 0.0), 0)
	assert_true(BirdSong.wanted_perches(80, 1.0) <= BirdSong.MAX_PERCHES)


func test_bird_chorus_follows_the_trees() -> void:
	var forest := SoundRules.ambience_mix(12.0, 90)
	var village := SoundRules.ambience_mix(12.0, 0)
	assert_true(forest[&"amb_uccelli"] > village[&"amb_uccelli"] * 5.0, "il coro di fondo sta nel bosco")
	assert_almost(SoundRules.ambience_mix(23.0, 90)[&"amb_uccelli"], 0.0)

extends TestCase
## Gli oggetti per terra visti dalla simulazione (sim/items/world_items.gd): scheda 20,
## debito S-a.

const STUMP := Vector3(-4.4, 0.0, -0.3)


func _filled() -> WorldItems:
	var w := WorldItems.new()
	w.put(7, STUMP, 10.0, &"", &"casa_ernesto", &"e_cortile")
	w.put(12, Vector3(0, 0, 0), 11.0, &"player", &"piazza")
	w.put(3, Vector3(1, 0, 0), 12.0, &"rosa", &"piazza")
	return w


func test_put_take_and_where() -> void:
	var w := _filled()
	assert_true(w.has(7))
	assert_eq(w.position_of(7), STUMP)
	assert_eq(w.room_of(7), &"e_cortile")
	assert_eq(w.place_of(12), &"piazza")
	assert_eq(w.dropped_by(12), &"player")
	assert_almost(w.hours_there(12, 14.0), 3.0)
	w.take(12)
	assert_false(w.has(12))
	assert_eq(w.position_of(12), Vector3.INF)
	assert_eq(w.dropped_by(12), &"")
	w.put(0, Vector3.ZERO, 1.0)
	assert_false(w.has(0), "un oggetto senza uid non si registra")


func test_near_is_sorted_by_distance() -> void:
	var w := _filled()
	assert_eq(w.near(Vector3(0.9, 0, 0), 3.0), [3, 12] as Array[int])
	assert_eq(w.near(Vector3(50, 0, 50), 3.0), [] as Array[int])
	assert_eq(w.in_place(&"piazza"), [3, 12] as Array[int])
	assert_eq(w.in_room(&"e_cortile"), [7] as Array[int])
	assert_eq(w.in_room(&""), [] as Array[int])


func test_move_keeps_who_and_when() -> void:
	var w := _filled()
	w.move(12, Vector3(2, 0, 2), &"osteria", &"osteria_sala")
	assert_eq(w.position_of(12), Vector3(2, 0, 2))
	assert_eq(w.room_of(12), &"osteria_sala")
	assert_eq(w.dropped_by(12), &"player")
	assert_almost(w.hours_there(12, 11.5), 0.5)
	w.move(99, Vector3.ZERO)
	assert_false(w.has(99))


func test_owner_notices_what_is_not_in_its_place() -> void:
	var w := _filled()
	w.set_home(7, STUMP, &"e_cortile", &"ernesto")
	assert_true(w.is_home(7))
	assert_true(w.is_home(12), "chi non ha un posto è sempre al suo posto")
	assert_eq(w.out_of_place(&"ernesto"), [] as Array[int])
	# spostata di poco: va ancora bene
	w.move(7, STUMP + Vector3(0.3, 0, 0), &"casa_ernesto", &"e_cortile")
	assert_true(w.is_home(7))
	# portata in piazza: fuori posto, ma si sa dov'è
	w.move(7, Vector3(0, 0, 3), &"piazza")
	assert_eq(w.out_of_place(&"ernesto"), [7] as Array[int])
	assert_false(w.is_gone(7))
	# raccolta: sparita
	w.take(7)
	assert_true(w.is_gone(7))
	assert_eq(w.out_of_place(&"ernesto", &"e_cortile"), [7] as Array[int])
	assert_eq(w.out_of_place(&"ernesto", &"e_cucina"), [] as Array[int], "si guarda solo la stanza chiesta")
	assert_eq(w.out_of_place(&"rosa"), [] as Array[int])
	# rimessa a posto
	w.put(7, STUMP, 20.0, &"player", &"casa_ernesto", &"e_cortile")
	assert_eq(w.out_of_place(&"ernesto"), [] as Array[int])


func test_round_trip_through_json() -> void:
	var w := _filled()
	w.set_home(7, STUMP, &"e_cortile", &"ernesto")
	var x := WorldItems.new()
	x.load_dict(JSON.parse_string(JSON.stringify(w.to_dict())))
	assert_eq(x.entries.size(), 3)
	assert_true(x.position_of(7).is_equal_approx(STUMP))
	assert_eq(x.dropped_by(3), &"rosa")
	assert_almost(x.hours_there(12, 14.0), 3.0)
	assert_true(x.has_home(7))
	assert_true(x.is_home(7))
	x.take(7)
	assert_eq(x.out_of_place(&"ernesto"), [7] as Array[int])
	var old := WorldItems.new()
	old.load_dict({})
	assert_true(old.is_empty(), "un salvataggio vecchio: nessun oggetto registrato")

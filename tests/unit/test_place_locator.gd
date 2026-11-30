extends TestCase
## Il luogo di un personaggio si ricava dalla posizione (R9, debito D6).


func _places() -> Dictionary:
	var out := {}
	for p: PlaceInfo in [
		PlaceInfo.create(&"piazzetta", Vector3(0, 0, 0)),
		PlaceInfo.create(&"tavolo_ernesto", Vector3(20, 0, 0)),
		PlaceInfo.create(&"letto_ernesto", Vector3(21, 3, 0)),
	]:
		out[p.id] = p
	return out


func test_nearest_place_within_radius() -> void:
	assert_eq(PlaceLocator.place_at(Vector3(0.5, 0, 0.5), _places(), 1.2), &"piazzetta")


func test_far_from_everything_is_nowhere() -> void:
	assert_eq(PlaceLocator.place_at(Vector3(8, 0, 0), _places(), 1.2), &"")


func test_action_without_place_still_has_a_place() -> void:
	# Chi fa un'azione senza meta in piazza è in piazza, non "da nessuna parte".
	assert_eq(PlaceLocator.place_at(Vector3(0, 0, 1), _places(), 1.2, &""), &"piazzetta")


func test_destination_wins_when_reached() -> void:
	# Tra tavolo e letto (vicini in pianta) vale quello dove stava andando.
	var pos := Vector3(20.6, 0, 0)
	assert_eq(PlaceLocator.place_at(pos, _places(), 1.2, &"letto_ernesto"), &"letto_ernesto")
	assert_eq(PlaceLocator.place_at(pos, _places(), 1.2, &"tavolo_ernesto"), &"tavolo_ernesto")


func test_destination_not_reached_does_not_count() -> void:
	# Va verso il tavolo ma sta passando dalla piazza: è in piazza.
	assert_eq(PlaceLocator.place_at(Vector3(0.3, 0, 0), _places(), 1.2, &"tavolo_ernesto"), &"piazzetta")


func test_other_floor_is_ignored_without_destination() -> void:
	# Al piano terra sotto il letto: senza meta non è "a letto".
	assert_eq(PlaceLocator.place_at(Vector3(21.5, 0, 0), _places(), 1.2), &"")


func test_unknown_destination_is_ignored() -> void:
	assert_eq(PlaceLocator.place_at(Vector3(0, 0, 0), _places(), 1.2, &"luogo_inesistente"), &"piazzetta")

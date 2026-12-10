extends TestCase
## Scheda 24, A2: chi voleva sedersi e non trova una sedia non si siede per terra.


func test_no_seat_means_standing_not_sitting_on_nothing() -> void:
	for anim: StringName in SeatRules.SEATED:
		assert_true(SeatRules.without_seat(anim) != &"seduto", "%s senza sedia: niente seduto per terra" % anim)
	assert_eq(SeatRules.without_seat(&"mangiare_seduto"), &"mangiare", "mangia in piedi")
	assert_eq(SeatRules.without_seat(&"bere_seduto"), &"bere")
	assert_eq(SeatRules.without_seat(&"seduto"), &"", "sta in piedi e basta")
	assert_eq(SeatRules.without_seat(&"zappare"), &"zappare", "chi lavora in piedi lo fa lo stesso")

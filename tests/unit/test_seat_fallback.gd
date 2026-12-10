extends TestCase
## Scheda 24, A2: chi voleva sedersi e non trova una sedia non si siede per terra.


func _action(animation: StringName) -> NpcAction:
	var a := NpcAction.new()
	a.animation = animation
	return a


func test_no_seat_means_standing_not_sitting_on_nothing() -> void:
	for anim: StringName in NpcSpot.SEATED:
		assert_true(NpcSpot._fallback(_action(anim)) != &"seduto", "%s senza sedia: niente seduto per terra" % anim)
	assert_eq(NpcSpot._fallback(_action(&"mangiare_seduto")), &"mangiare", "mangia in piedi")
	assert_eq(NpcSpot._fallback(_action(&"bere_seduto")), &"bere")
	assert_eq(NpcSpot._fallback(_action(&"seduto")), &"", "sta in piedi e basta")
	assert_eq(NpcSpot._fallback(_action(&"zappare")), &"zappare", "chi lavora in piedi lo fa lo stesso")

extends TestCase
## Regole pure del prato (sim/world/meadow_rules.gd).


func test_same_tile_gives_the_same_grass() -> void:
	var a := MeadowRules.candidates(Vector2i(3, -5))
	var b := MeadowRules.candidates(Vector2i(3, -5))
	assert_eq(a.size(), MeadowRules.TUFT_SIDE * MeadowRules.TUFT_SIDE)
	assert_eq(a, b, "stesso quadrato, stessi ciuffi")
	assert_true(a != MeadowRules.candidates(Vector2i(4, -5)), "quadrati diversi, prato diverso")
	var blades := MeadowRules.carpet(Vector2i(3, -5))
	assert_eq(blades.size(), MeadowRules.CARPET_SIDE * MeadowRules.CARPET_SIDE)
	assert_eq(blades, MeadowRules.carpet(Vector2i(3, -5)), "stesso quadrato, stesso tappeto")


func test_candidates_stay_inside_their_tile() -> void:
	var tile := Vector2i(-2, 7)
	for c in MeadowRules.candidates(tile) + MeadowRules.carpet(tile):
		assert_eq(MeadowRules.tile_of(Vector3(c["x"], 0.0, c["z"])), tile)


func test_grass_thins_with_distance() -> void:
	assert_eq(MeadowRules.keep_fraction(5.0), 1.0)
	assert_eq(MeadowRules.keep_fraction(MeadowRules.THIN_FROM), 1.0)
	var mid := MeadowRules.keep_fraction((MeadowRules.THIN_FROM + MeadowRules.END) * 0.5)
	assert_true(mid < 1.0 and mid > MeadowRules.MIN_KEEP, "a metà strada se ne vede una parte")
	assert_eq(MeadowRules.keep_fraction(MeadowRules.END + 20.0), MeadowRules.MIN_KEEP)


func test_only_green_ground_is_meadow() -> void:
	assert_true(MeadowRules.is_meadow_color(Color(0.3, 0.6, 0.2)), "verde = prato")
	assert_false(MeadowRules.is_meadow_color(Color(0.5, 0.5, 0.5)), "grigio = roccia o strada")
	assert_false(MeadowRules.is_meadow_color(Color(0.55, 0.4, 0.25)), "marrone = terra battuta")
	assert_false(MeadowRules.is_meadow_color(Color(0.3, 0.5, 0.8)), "azzurro = acqua")


func test_rocks_and_bushes_are_stable_and_inside() -> void:
	var tile := Vector2i(1, 2)
	var a := MeadowRules.big_candidates(tile)
	assert_eq(a, MeadowRules.big_candidates(tile))
	for c in a:
		assert_true(int(c["kind"]) >= 0 and int(c["kind"]) < MeadowRules.BIG_RADIUS.size())
		assert_eq(Vector2i(floori(float(c["x"]) / MeadowRules.BIG_TILE), floori(float(c["z"]) / MeadowRules.BIG_TILE)), tile)


## I fili partono dal verde del terreno: lo stesso conto dello shader, che ravviva solo il verde.
func test_ground_color_brightens_only_the_green() -> void:
	var green := Color(0.3, 0.42, 0.16)
	assert_true(MeadowRules.ground_color(green).v > green.srgb_to_linear().v, "il prato in gioco è più vivo della tavolozza")
	var grey := Color(0.5, 0.5, 0.5)
	assert_almost(MeadowRules.ground_color(grey).v, grey.srgb_to_linear().v, 0.001, "la roccia resta com'è")

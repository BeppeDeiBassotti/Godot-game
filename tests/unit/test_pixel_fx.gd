extends TestCase
## Le particelle a pixel delle armi: la misura di ogni quadratino sta nel QuadMesh,
## perché con il billboard la scala delle particelle non veniva applicata e ogni
## quadratino usciva largo un metro.


func _quad_size(preset: StringName, scale := 1.0) -> float:
	var p := PixelFx._make(PixelFx.PRESETS[preset], scale)
	var size := (p.mesh as QuadMesh).size.x
	p.free()
	return size


func test_le_particelle_delle_armi_sono_di_pochi_centimetri() -> void:
	for preset: StringName in [&"lampo", &"scintille", &"polvere", &"sangue", &"sangue_zombie", &"bossolo"]:
		var size := _quad_size(preset)
		assert_true(size <= 0.05, "%s: quadratino di %.3f m, troppo grosso" % [preset, size])
		assert_almost(size, float(PixelFx.PRESETS[preset][7]), 0.001, String(preset))


func test_la_scala_cambia_la_misura_del_quadratino() -> void:
	assert_almost(_quad_size(&"fumo", 0.45), float(PixelFx.PRESETS[&"fumo"][7]) * 0.45, 0.001)
	assert_true(_quad_size(&"esplosione", 2.0) > _quad_size(&"esplosione", 1.0))


func test_stesso_quadratino_per_la_stessa_misura() -> void:
	var a := PixelFx._make(PixelFx.PRESETS[&"polvere"], 1.0)
	var b := PixelFx._make(PixelFx.PRESETS[&"polvere"], 1.0)
	assert_true(a.mesh == b.mesh, "la stessa misura riusa lo stesso QuadMesh")
	a.free()
	b.free()

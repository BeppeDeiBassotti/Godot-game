@tool
extends EditorScenePostImport
## Rifinisce le case quando Godot le importa (assets/modelli/<edificio>.glb): il file .glb
## non sa dire queste tre cose. Lo collega tools/modelli/genera_case.py nel .import.

## Oltre questa distanza battiscopa, pavimenti ad assi e piastrelle non si disegnano: da
## fuori, attraverso i vetri, non si distinguono.
const INTERNI_FINO_A := 30.0


func _post_import(scene: Node) -> Object:
	for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(s) as BaseMaterial3D
			# l'ombra negli angoli sta nei colori dei vertici (vestito_casa.ombre)
			if mat != null and mat.resource_name == "palette_ombre":
				mat.vertex_color_use_as_albedo = true
		# l'ombra per terra la fanno già i muri dritti che stanno sotto la pelle
		if mi.name in [&"Vestito", &"Interni"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if mi.name == &"Interni":
			mi.visibility_range_end = INTERNI_FINO_A
	return scene

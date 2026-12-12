extends SceneTree
## Esporta gli abitanti in file .glb da aprire in Blender (uno per abitante e per abito).
## I personaggi non sono file: sono costruiti da codice (corpo, capelli, capi, faccia).
## Questo strumento li costruisce come nel gioco e li scrive in una cartella.
##
## Uso (anche da cartella pulita): godot --headless --path . --script res://tools/esporta/esporta_personaggi.gd -- out=percorso/cartella [solo=ernesto] [animazioni=1]
## Senza `out=` scrive in res://esportati/personaggi (cartella ignorata da git).

const MODEL_SCENE := "res://actors/character/character_model.tscn"


func _initialize() -> void:
	var out := "res://esportati/personaggi"
	var solo := ""
	var animazioni := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
		elif a.begins_with("solo="):
			solo = a.substr(5)
		elif a == "animazioni=1":
			animazioni = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var n := 0
	var dir := DirAccess.open("res://data/npcs")
	var files: Array[String] = []
	for f in dir.get_files():
		if f.ends_with(".tres"):
			files.append(f)
	files.sort()
	for f in files:
		var def := load("res://data/npcs/" + f) as NpcDefinition
		if def == null:
			continue
		var id := f.get_basename()
		if solo != "" and solo != id:
			continue
		var looks: Array[StringName] = [&""]
		for k: Variant in def.looks.keys():
			looks.append(StringName(k))
		for look in looks:
			var d := def.with_look(look)
			var name := id if look == &"" else "%s__%s" % [id, look]
			n += _export(d, "%s/%s.glb" % [out, name], name, animazioni)
	# il giocatore: l'omino con i colori di base
	if solo == "" or solo == "giocatore":
		n += _export(null, "%s/giocatore.glb" % out, "giocatore", animazioni)
	print("Esportati %d modelli in %s" % [n, ProjectSettings.globalize_path(out)])
	quit(0)


func _export(def: NpcDefinition, path: String, label: String, animazioni: bool) -> int:
	var model := (load(MODEL_SCENE) as PackedScene).instantiate() as Node3D
	if def != null:
		model.apply_appearance(def.skin_color, def.shirt_color, def.pants_color, def.hair_color, def.shoes_color)
		var head := model.get_node_or_null(^"Hips/Spine/Head") as Node3D
		if head != null:
			var face := CharacterFace.new()
			face.name = "Faccia"
			head.add_child(face)
			face.build(def.hair_color, def.beard)
		CharacterOutfit.apply(model, def)
		model.scale = Vector3.ONE * def.height_scale
	_bake_materials(model)
	if not animazioni:
		var ap := model.get_node_or_null(^"AnimationPlayer")
		if ap != null:
			model.remove_child(ap)
			ap.free()
	model.name = label
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_scene(model, state)
	if err == OK:
		err = doc.write_to_filesystem(state, path)
	model.free()
	if err != OK:
		push_error("Esportazione fallita per %s (%d)" % [label, err])
		return 0
	return 1


## Il glTF non legge `material_override`: lo copia sulla mesh, così i colori arrivano in Blender.
func _bake_materials(node: Node) -> void:
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.material_override != null and m.mesh != null:
			var mesh := m.mesh.duplicate() as Mesh
			for s in mesh.get_surface_count():
				mesh.surface_set_material(s, m.material_override)
			m.mesh = mesh
			m.material_override = null

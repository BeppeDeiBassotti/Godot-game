class_name CharacterOverride
extends RefCounted
## Un personaggio ritoccato a mano in Blender. Se in `assets/modelli/personaggi/` c'è il
## file `<abitante>.glb` (o `<abitante>__<abito>.glb`, esportato da
## tools/esporta/esporta_personaggi.gd), i pezzi del corpo, i capelli e i capi disegnati
## lì prendono il posto di quelli costruiti da codice. L'animazione resta quella
## dell'omino: i pezzi si agganciano ai nodi con lo stesso nome (Hips, Spine, Head...),
## quindi in Blender quei nomi non vanno cambiati. La faccia (occhi, bocca, barba) resta
## quella del gioco, perché si muove. Senza file, non cambia niente.

const DIR := "res://assets/modelli/personaggi/"


static func path_for(id: StringName, look: StringName = &"") -> String:
	var name := String(id) if look == &"" else "%s__%s" % [id, look]
	return DIR + name + ".glb"


## Mette i pezzi del file al posto di quelli generati. Torna true se c'era il file.
## `model` è l'omino (CharacterModel) già colorato; l'abito va tolto con `restore`.
static func apply(model: Node3D, id: StringName, look: StringName = &"") -> bool:
	var path := path_for(id, look)
	if model == null or not ResourceLoader.exists(path):
		return false
	var scene := load(path) as PackedScene
	if scene == null:
		return false
	var src := scene.instantiate() as Node3D
	var hips := src.find_child("Hips", true, false) as Node3D
	if hips == null:
		src.free()
		push_warning("%s: manca il nodo Hips, file ignorato" % path)
		return false
	var base := hips.get_parent()
	# via i pezzi del corpo generati (la faccia e gli oggetti in mano restano)
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		var part := StringName(mi.get_meta(&"part", &""))
		if part != &"" and part != &"face":
			(mi as Node3D).visible = false
			mi.set_meta(&"sostituito", true)
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		var parent := mi.get_parent() as Node3D
		if parent == null or _under_face(mi, base):
			continue
		var rel := base.get_path_to(parent)
		var target := model.get_node_or_null(NodePath(str(rel))) as Node3D
		if target == null:
			continue
		parent.remove_child(mi)
		mi.set_meta(&"outfit", true)  # CharacterOutfit.clear() lo toglie
		mi.set_meta(&"part", &"face")  # niente ricolorazione: i colori sono quelli del file
		target.add_child(mi)
	src.free()
	return true


## Rimette visibili i pezzi generati (prima di cambiare abito).
static func restore(model: Node3D) -> void:
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		if mi.has_meta(&"sostituito"):
			(mi as Node3D).visible = true
			mi.remove_meta(&"sostituito")


static func _under_face(n: Node, base: Node) -> bool:
	var p := n
	while p != null and p != base:
		if p.name == &"Faccia":
			return true
		p = p.get_parent()
	return false

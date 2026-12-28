extends TestCase
## La casa della zia si può sistemare davvero (scheda 21, C2b): nel paese (world/paese.tscn,
## generato da tools/modelli/genera_paese.py) ci sono abbastanza materiali per tutti i
## lavori, tra la dispensa del negozio della Pina, i mucchi per terra e i mobili, e la zia
## ha lasciato in casa gli attrezzi che servono. Legge la scena come testo: è veloce.

const Build := preload("res://tools/build_renovation.gd")
const SCENE := "res://world/paese.tscn"


## Quanti pezzi di ogni oggetto ci sono nella scena del paese: item_id -> pezzi.
## `only_in`: se non è vuoto, conta solo i contenitori con quel container_id.
func _count_in_scene(only_in: String = "") -> Dictionary:
	var text := FileAccess.get_file_as_string(SCENE)
	var paths := {}  # id della risorsa esterna -> oggetto
	var re_ext := RegEx.create_from_string('\\[ext_resource type="PackedScene" path="res://assets/oggetti/([a-z_0-9]+)\\.tscn" id="([^"]+)"\\]')
	for m in re_ext.search_all(text):
		paths[m.get_string(2)] = m.get_string(1)
	var out := {}
	var current := ""
	var re_id := RegEx.create_from_string('&"([a-z_0-9]+)"')
	var re_node := RegEx.create_from_string('parent="Mobili" instance=ExtResource\\("([^"]+)"\\)')
	for line in text.split("\n"):
		if line.begins_with("container_id = "):
			current = line.trim_prefix('container_id = &"').trim_suffix('"')
		elif line.begins_with("[node "):
			current = ""
			var n := re_node.search(line)
			if n != null and only_in == "" and paths.has(n.get_string(1)):
				var id: String = paths[n.get_string(1)]
				out[id] = int(out.get(id, 0)) + 1
		elif line.begins_with("content_ids = ") and (only_in == "" or current == only_in):
			for m in re_id.search_all(line):
				out[m.get_string(1)] = int(out.get(m.get_string(1), 0)) + 1
	return out


func test_every_material_can_be_found_in_the_village() -> void:
	var catalog := RenovationCatalog.new()
	for j in Build.jobs():
		catalog.add(j)
	var have := _count_in_scene()
	var need := catalog.all_materials()
	assert_false(need.is_empty())
	for id: StringName in need:
		assert_true(int(have.get(String(id), 0)) >= int(need[id]),
			"%s: nel paese ce ne sono %d, ne servono %d" % [id, int(have.get(String(id), 0)), int(need[id])])


func test_the_aunt_left_her_tools_at_home() -> void:
	var catalog := RenovationCatalog.new()
	for j in Build.jobs():
		catalog.add(j)
	var at_home := _count_in_scene("credenza_player")
	for job in catalog.ordered():
		for tool in job.tools:
			assert_true(int(at_home.get(String(tool), 0)) > 0, "manca l'attrezzo %s nella credenza di casa" % tool)


func test_the_shop_pantry_and_the_aunts_cupboard_hold_all_their_goods() -> void:
	# un contenitore troppo piccolo perde in silenzio quello che non ci sta (ItemContainer._ready)
	var text := FileAccess.get_file_as_string(SCENE)
	for cid: String in ["credenza_pina_2", "credenza_player"]:
		var at := text.find('container_id = &"%s"' % cid)
		assert_true(at > 0, cid)
		var block := text.substr(at, text.find("\n\n", at) - at)
		var slots := int(block.get_slice("max_slots = ", 1).get_slice("\n", 0)) if block.contains("max_slots") else 12
		var kg := float(block.get_slice("max_weight = ", 1).get_slice("\n", 0)) if block.contains("max_weight") else 40.0
		var inv := Inventory.create(StringName(cid), kg, slots)
		var registry := ItemRegistry.new()
		var ids := _count_in_scene(cid)
		var total := 0
		var stored := 0
		for id: String in ids:
			var def := ItemDefinition.find(StringName(id))
			assert_true(def != null, "oggetto sconosciuto %s" % id)
			for _k in int(ids[id]):
				total += 1
				if def != null and Inventory.transfer(registry.create(def, &"pina"), null, inv, &"pina", 0.0):
					stored += 1
		assert_eq(stored, total, "%s: ci stanno %d pezzi su %d" % [cid, stored, total])

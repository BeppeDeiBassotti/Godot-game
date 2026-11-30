extends SceneTree
## Stampa le righe di override.cfg che trasformano in errore ogni avviso di GDScript
## oggi attivo come avviso (livello 1). Usato da tools/ci/controlla_avvio.sh per far
## fallire la CI sugli avvisi, senza cambiare project.godot (nell'editor restano avvisi).


func _initialize() -> void:
	print("[debug]")
	for p in ProjectSettings.get_property_list():
		var key: String = p["name"]
		if key.begins_with("debug/gdscript/warnings/") and ProjectSettings.get_setting(key) is int and int(ProjectSettings.get_setting(key)) == 1:
			print("%s=2" % key.trim_prefix("debug/"))
	quit()

extends RefCounted
## Il guardaroba di ogni abitante (ClothingRules): dai colori e dai capi della scheda fa i
## capi veri (data/items/capo_*.tres) e scrive NpcDefinition.clothes, abito per abito:
## di tutti i giorni (&""), lavoro, casa, pigiama, festa. Lo chiama tools/build_npcs.gd
## alla fine; i tipi uguali (stesse scarpe nere) si fanno una volta sola.
## Regola d'arte dell'utente: i capi sono volumi veri (CharacterOutfit, world/items/capo.gd).

const ITEMS_DIR := "res://data/items/"
const SCENE := "res://world/items/capo.tscn"

## Chi non ha una casa con un baule non ha cambi (Bill dorme sotto la tettoia).
const NO_WARDROBE: Array[StringName] = [&"bill"]
## Chi la domenica resta com'è: la tonaca è già l'abito buono, l'appuntato è in divisa.
const NO_FEAST: Array[StringName] = [&"don_livio", &"cuccurullo", &"bill"]
const WOMEN: Array[StringName] = [&"rosa", &"giulia", &"ines", &"pina", &"chiara"]
## Chi fa lavori sporchi a casa (OutfitRules.MESSY_JOBS) e non ha già un abito da lavoro.
const WORK := {
	&"don_livio": {"shirt": Color(0.36, 0.36, 0.34), "pants": Color(0.22, 0.2, 0.18), "shoes": Color(0.24, 0.17, 0.11), "accent": Color(0.3, 0.24, 0.18), "outfit": [&"bretelle", &"maniche_su", &"stivali"]},
}
## Pigiami: un colore a testa, smorzati (docs/STILE.md).
const PYJAMAS: Array[Color] = [Color(0.7, 0.74, 0.84), Color(0.74, 0.82, 0.72), Color(0.84, 0.74, 0.74), Color(0.8, 0.78, 0.66), Color(0.72, 0.7, 0.82), Color(0.66, 0.78, 0.8)]
const SWEATERS: Array[Color] = [Color(0.5, 0.36, 0.28), Color(0.34, 0.42, 0.34), Color(0.4, 0.4, 0.46), Color(0.56, 0.5, 0.38), Color(0.46, 0.3, 0.32), Color(0.3, 0.36, 0.48)]
const SLIPPERS := Color(0.45, 0.2, 0.18)
const FEAST_SHIRT := Color(0.9, 0.88, 0.82)
const FEAST_DARK := Color(0.16, 0.17, 0.2)
const FEAST_SHOES := Color(0.1, 0.09, 0.09)

## [nome, colore, forme: maschile, femminile, maschile plurale, femminile plurale]
const COLORS := [
	["bianco", Color(0.9, 0.88, 0.82), ["bianco", "bianca", "bianchi", "bianche"]],
	["grigio", Color(0.5, 0.5, 0.5), ["grigio", "grigia", "grigi", "grigie"]],
	["nero", Color(0.12, 0.12, 0.13), ["nero", "nera", "neri", "nere"]],
	["rosso", Color(0.62, 0.2, 0.22), ["rosso", "rossa", "rossi", "rosse"]],
	["bordeaux", Color(0.42, 0.16, 0.2), ["bordeaux", "bordeaux", "bordeaux", "bordeaux"]],
	["rosa", Color(0.8, 0.55, 0.62), ["rosa", "rosa", "rosa", "rosa"]],
	["arancio", Color(0.82, 0.55, 0.15), ["arancione", "arancione", "arancioni", "arancioni"]],
	["giallo", Color(0.85, 0.75, 0.3), ["giallo", "gialla", "gialli", "gialle"]],
	["beige", Color(0.78, 0.72, 0.6), ["beige", "beige", "beige", "beige"]],
	["marrone", Color(0.4, 0.3, 0.2), ["marrone", "marrone", "marroni", "marroni"]],
	["verde", Color(0.3, 0.42, 0.3), ["verde", "verde", "verdi", "verdi"]],
	["blu", Color(0.18, 0.24, 0.42), ["blu", "blu", "blu", "blu"]],
	["azzurro", Color(0.5, 0.62, 0.78), ["azzurro", "azzurra", "azzurri", "azzurre"]],
	["viola", Color(0.45, 0.35, 0.55), ["viola", "viola", "viola", "viola"]],
]
## Nomi dei capi: [nome, forma del colore (0..3)].
const HATS := {&"coppola": ["Coppola", 1], &"kepi": ["Berretto da appuntato", 0], &"lana": ["Berretto di lana", 0], &"cappello": ["Cappello", 0]}

## Tipi già fatti in questo giro: chiave -> ItemDefinition.
var made: Dictionary = {}


## Il guardaroba di `d`: scrive `d.clothes` e torna i tipi nuovi da salvare.
func build(d: NpcDefinition, index: int) -> void:
	var everyday := _from_look(d.id, d.shirt_color, d.pants_color, d.shoes_color, d.accent_color, d.headwear, d.outfit)
	var clothes := {"": everyday}
	if NO_WARDROBE.has(d.id):
		d.clothes = clothes
		return
	var pyj := PYJAMAS[index % PYJAMAS.size()]
	var slippers := _item(ClothingRules.FEET, "Pantofole", 3, SLIPPERS, SLIPPERS, [], &"")
	var pyjama: Array[StringName] = [
		_item(ClothingRules.TORSO, "Pigiama", 0, pyj, Color(0.92, 0.92, 0.9), [&"pigiama"], &""),
		_item(ClothingRules.LEGS, "Pantaloni del pigiama", 2, pyj.darkened(0.06), pyj, [], &"", pyj),
		slippers,
	]
	var old: Dictionary = d.looks.get(&"pigiama", d.looks.get("pigiama", {}))
	if old.has("headwear") and StringName(old["headwear"]) != &"":
		pyjama.append(_hat(StringName(old["headwear"]), old.get("accent", Color.WHITE)))
	clothes["pigiama"] = pyjama
	# in casa: un maglione (il prete resta in tonaca), i pantaloni di sempre, le pantofole
	var torso := everyday.filter(func(id: StringName) -> bool: return (made[id] as ItemDefinition).wear_slot == ClothingRules.TORSO)
	var legs := everyday.filter(func(id: StringName) -> bool: return (made[id] as ItemDefinition).wear_slot == ClothingRules.LEGS)
	var home: Array[StringName] = []
	if d.outfit.has(&"tonaca"):
		home.append_array(torso)
	else:
		home.append(_item(ClothingRules.TORSO, "Maglione", 0, SWEATERS[index % SWEATERS.size()], SWEATERS[index % SWEATERS.size()], [], &""))
	home.append_array(legs)
	home.append(slippers)
	clothes["casa"] = home
	for look: Variant in d.looks:
		if String(look) == "pigiama":
			continue
		var l: Dictionary = d.looks[look]
		clothes[String(look)] = _from_look(d.id, l.get("shirt", d.shirt_color), l.get("pants", d.pants_color), l.get("shoes", d.shoes_color), l.get("accent", d.accent_color), StringName(l.get("headwear", d.headwear)), _names(l.get("outfit", d.outfit)))
	if WORK.has(d.id) and not clothes.has("lavoro"):
		var w: Dictionary = WORK[d.id]
		clothes["lavoro"] = _from_look(d.id, w["shirt"], w["pants"], w["shoes"], w["accent"], &"", _names(w["outfit"]))
	if not NO_FEAST.has(d.id):
		var feast: Array[StringName] = []
		if WOMEN.has(d.id):
			feast.append(_item(ClothingRules.TORSO, "Camicetta della festa", 1, FEAST_SHIRT, FEAST_SHIRT, [&"colletto"], &""))
			feast.append(_item(ClothingRules.LEGS, "Gonna della festa", 1, d.pants_color, FEAST_DARK, [&"gonna"], &""))
		elif d.age < 14:
			feast.append(_item(ClothingRules.TORSO, "Camicia della festa", 1, FEAST_SHIRT, FEAST_SHIRT, [&"colletto"], &""))
			feast.append_array(legs)
		else:
			feast.append(_item(ClothingRules.TORSO, "Camicia della festa con gilet", 1, FEAST_SHIRT, FEAST_DARK, [&"colletto", &"gilet_v"], &""))
			feast.append(_item(ClothingRules.LEGS, "Pantaloni della festa", 2, FEAST_DARK, FEAST_DARK, [], &""))
			if d.headwear != &"" and d.headwear != &"lana":
				feast.append(_hat(&"cappello", FEAST_DARK))
		feast.append(_item(ClothingRules.FEET, "Scarpe buone", 3, FEAST_SHOES, FEAST_SHOES, [], &""))
		clothes["festa"] = feast
	d.clothes = clothes


func _names(list: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	for g: Variant in list:
		out.append(StringName(g))
	return out


## Un abito intero dai colori e dai capi di una scheda (o di un vecchio `looks`).
func _from_look(_who: StringName, shirt: Color, pants: Color, shoes: Color, accent: Color, headwear: StringName, outfit: Array[StringName]) -> Array[StringName]:
	var parts := {ClothingRules.TORSO: [], ClothingRules.LEGS: [], ClothingRules.FEET: []}
	for g in outfit:
		if ClothingRules.PART_SLOT.has(g):
			(parts[ClothingRules.PART_SLOT[g]] as Array).append(g)
	var out: Array[StringName] = []
	if headwear != &"":
		out.append(_hat(headwear, accent))
	var torso: Array = parts[ClothingRules.TORSO]
	var torso_name := _torso_name(torso)
	out.append(_item(ClothingRules.TORSO, torso_name[0], torso_name[1], shirt, accent, _names(torso), &""))
	var legs: Array = parts[ClothingRules.LEGS]
	if legs.has(&"gonna"):
		out.append(_item(ClothingRules.LEGS, "Gonna", 1, pants, accent, _names(legs), &""))
	else:
		out.append(_item(ClothingRules.LEGS, "Pantaloni", 2, pants, accent, _names(legs), &""))
	var feet: Array = parts[ClothingRules.FEET]
	out.append(_item(ClothingRules.FEET, "Stivali" if feet.has(&"stivali") else "Scarpe", 2 if feet.has(&"stivali") else 3, shoes, shoes, _names(feet), &""))
	return out


static func _torso_name(parts: Array) -> Array:
	if parts.has(&"tonaca"):
		return ["Tonaca", 1]
	if parts.has(&"camice"):
		return ["Camice", 0]
	if parts.has(&"grembiule"):
		return ["Camicia con grembiule", 1]
	if parts.has(&"gilet") or parts.has(&"gilet_v"):
		return ["Camicia con gilet", 1]
	if parts.has(&"fascia"):
		return ["Camicia con fascia da sindaco", 1]
	if parts.has(&"sciarpa"):
		return ["Maglia con sciarpa", 1]
	if parts.has(&"bretelle"):
		return ["Camicia da lavoro con bretelle", 1]
	return ["Camicia", 1]


func _hat(kind: StringName, color: Color) -> StringName:
	var row: Array = HATS.get(kind, ["Cappello", 0])
	return _item(ClothingRules.HEAD, row[0], row[1], color, color, [], kind)


## Il tipo di un capo (lo crea la prima volta). `form` = 0 maschile, 1 femminile, 2 maschile
## plurale, 3 femminile plurale: per accordare il colore nel nome.
func _item(slot: StringName, noun: String, form: int, color: Color, accent: Color, parts: Array[StringName], headwear: StringName, name_color := Color(-1, -1, -1)) -> StringName:
	var shown := color if slot != ClothingRules.HEAD else accent
	if name_color.r >= 0.0:
		shown = name_color
	var name := "%s %s" % [noun, color_word(shown, form)]
	var key := "%s|%s|%s|%s|%s|%s" % [noun, slot, color.to_html(false), accent.to_html(false), ",".join(PackedStringArray(parts)), headwear]
	for id: StringName in made:
		if (made[id] as ItemDefinition).get_meta(&"key", "") == key:
			return id
	var base := "capo_" + _slug(name)
	var id := StringName(base)
	var n := 2
	while made.has(id):
		id = StringName("%s_%d" % [base, n])
		n += 1
	var d := ItemDefinition.new()
	d.id = id
	d.display_name = name
	d.description = DESCRIPTIONS[slot]
	d.wear_slot = slot
	d.wear_color = color
	d.wear_accent = accent
	d.wear_parts = parts
	d.wear_headwear = headwear
	d.weight = {ClothingRules.HEAD: 0.2, ClothingRules.TORSO: 0.6, ClothingRules.LEGS: 0.6, ClothingRules.FEET: 1.0}[slot]
	d.volume = {ClothingRules.HEAD: 1.0, ClothingRules.TORSO: 3.0, ClothingRules.LEGS: 3.0, ClothingRules.FEET: 4.0}[slot]
	d.scene_path = SCENE
	d.tags = [&"vestito"]
	d.set_meta(&"key", key)
	made[id] = d
	return id


const DESCRIPTIONS := {
	&"testa": "Si porta in testa. Clic destro nell'inventario: Indossa.",
	&"busto": "Si porta addosso, sopra. Clic destro nell'inventario: Indossa.",
	&"gambe": "Si porta sulle gambe. Clic destro nell'inventario: Indossa.",
	&"piedi": "Si porta ai piedi. Clic destro nell'inventario: Indossa.",
}


static func color_word(c: Color, form: int) -> String:
	var best: Array = COLORS[0]
	var best_d := INF
	for row: Array in COLORS:
		var k: Color = row[1]
		var dist := Vector3(c.r - k.r, c.g - k.g, c.b - k.b).length()
		if dist < best_d:
			best_d = dist
			best = row
	return (best[2] as Array)[form]


static func _slug(text: String) -> String:
	var s := text.to_lower()
	for pair: Array in [["à", "a"], ["è", "e"], ["é", "e"], ["ì", "i"], ["ò", "o"], ["ù", "u"], ["'", ""]]:
		s = s.replace(pair[0], pair[1])
	var out := ""
	for ch in s:
		out += ch if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9") else "_"
	while out.contains("__"):
		out = out.replace("__", "_")
	return out.trim_suffix("_")


## Salva i tipi fatti (prima toglie quelli vecchi: un capo che non c'è più sparisce).
func save_all() -> void:
	for file in DirAccess.get_files_at(ITEMS_DIR):
		if file.begins_with("capo_") and file.ends_with(".tres"):
			DirAccess.remove_absolute(ITEMS_DIR + file)
	for id: StringName in made:
		var d: ItemDefinition = made[id]
		d.remove_meta(&"key")
		var err := ResourceSaver.save(d, "%s%s.tres" % [ITEMS_DIR, id])
		if err != OK:
			push_error("capo %s: errore %d" % [id, err])

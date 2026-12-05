class_name TestPlaces
extends RefCounted
## Luoghi finti per i test, con le stesse posizioni, tag, orari e proprietari
## della scena del paese (world/paese.tscn, generata da tools/modelli/genera_paese.py).

const HOMES := {
	&"ernesto": [Vector3(-16.3, 0, 11.5), Vector3(-16.9, 2.8, 10.6)],
	&"rosa": [Vector3(18.8, 0, 7.7), Vector3(19.4, 2.9, 6.3)],
	&"don_livio": [Vector3(-19.9, 0, -3.5), Vector3(-19.6, 3.0, -5.1)],
	&"giulia": [Vector3(10.8, 0, -17.4), Vector3(12.2, 2.7, -16.5)],
	&"ottavio": [Vector3(33.6, 0, 1.1), Vector3(33.6, 2.8, 2.9)],
	&"pina": [Vector3(6.3, 2.9, 29.8), Vector3(9.6, 2.9, 29.0)],  # sopra il negozio
	&"aldo": [Vector3(-28.2, 3.0, 9.7), Vector3(-29.6, 3.0, 3.5)],  # sopra il municipio
	&"ettore": [Vector3(-8.9, 2.8, -29.2), Vector3(-12.1, 2.8, -28.0)],  # sopra l'ambulatorio
	&"cuccurullo": [Vector3(-6.1, 2.9, 30.9), Vector3(-10.3, 2.9, 29.8)],  # sopra la caserma
}


static func village() -> Dictionary:
	var list: Array[PlaceInfo] = [
		PlaceInfo.create(&"piazzetta", Vector3(0, 0, 2.8), [&"acqua", &"strada"]),
		PlaceInfo.create(&"osteria", Vector3(20.2, 0, -3.3), [&"acqua", &"bagno"], 7.0, 24.0),
		PlaceInfo.create(&"negozio", Vector3(7.6, 0, 24.6), [&"spesa", &"bottega"], 7.5, 19.5),
		PlaceInfo.create(&"chiesa", Vector3(-13.7, 0, -15.2)),
		PlaceInfo.create(&"municipio", Vector3(-23.9, 0, 5.5), [&"pubblico"]),
		PlaceInfo.create(&"ambulatorio", Vector3(-9.5, 0, -24.0), [&"pubblico"]),
		PlaceInfo.create(&"caserma", Vector3(-7.7, 0, 25.6), [&"pubblico"]),
		PlaceInfo.create(&"cella", Vector3(-10.0, 0, 29.5), [&"pubblico"]),
		PlaceInfo.create(&"stalla", Vector3(26.4, 0, -6.3), [&"bagno"]),
		PlaceInfo.create(&"prato_capre", Vector3(21.5, 0, -12.8)),
		PlaceInfo.create(&"fermata", Vector3(2.6, 0, 37.2), [&"strada"]),
		PlaceInfo.create(&"bosco", Vector3(-29.7, 0, -26.8)),
		PlaceInfo.create(&"miniera", Vector3(-15.4, 1.2, -71.1)),
	]
	for owner: StringName in HOMES:
		var pos: Array = HOMES[owner]
		list.append(PlaceInfo.create(StringName("casa_" + owner), pos[0], [&"acqua", &"casa", &"bagno"], 0.0, 24.0, owner))
		list.append(PlaceInfo.create(StringName("letto_" + owner), pos[1], [&"letto"], 0.0, 24.0, owner))
	# chi abita con un altro (scheda 14): il suo letto in casa d'altri
	list.append(PlaceInfo.create(&"letto_michele", Vector3(-13.1, 2.8, 9.4), [&"letto"], 0.0, 24.0, &"michele"))
	list.append(PlaceInfo.create(&"letto_nino", Vector3(6.2, 2.9, 24.6), [&"letto"], 0.0, 24.0, &"nino"))
	# la maestra: la sua casetta non si chiama come lei
	list.append(PlaceInfo.create(&"casa_maestra", Vector3(7.5, 0, -28.0), [&"acqua", &"casa", &"bagno"], 0.0, 24.0, &"chiara"))
	list.append(PlaceInfo.create(&"letto_chiara", Vector3(6.5, 2.6, -28.2), [&"letto"], 0.0, 24.0, &"chiara"))
	# il margaro: la baita è tutta casa sua (la casa è all'abbeveratoio), più l'alpeggio e le piante
	list.append(PlaceInfo.create(&"baita_margaro", Vector3(-45.7, 0, -20.9), [&"acqua", &"casa", &"bagno"], 0.0, 24.0, &"toni"))
	list.append(PlaceInfo.create(&"letto_toni", Vector3(-48.4, 0, -20.8), [&"letto"], 0.0, 24.0, &"toni"))
	list.append(PlaceInfo.create(&"alpeggio", Vector3(-50.0, 0, -29.0)))
	list.append(PlaceInfo.create(&"canapaia", Vector3(-54.2, 0, -26.4)))
	# Bill: la tettoia vicino alla fermata è casa sua (non un edificio), col sacco a pelo
	list.append(PlaceInfo.create(&"riparo_bill", Vector3(-4.4, 0, 38.2), [&"casa", &"riparo", &"strada"], 0.0, 24.0, &"bill"))
	list.append(PlaceInfo.create(&"letto_bill", Vector3(-6.1, 0, 39.2), [&"letto", &"riparo"], 0.0, 24.0, &"bill"))
	var d := {}
	for p in list:
		d[p.id] = p
	return d


static func position_of(places: Dictionary, place_id: StringName) -> Vector3:
	var p: PlaceInfo = places.get(place_id)
	return p.position if p != null else Vector3.ZERO

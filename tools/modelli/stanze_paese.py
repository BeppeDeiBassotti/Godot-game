"""Le stanze di ogni edificio, scritte in data/terreno/stanze.json (scheda 20).

Le scatole vengono dalle piante vere (`House.vani`, riempito da kit_casa.py e dalle
latrine) e restano nelle coordinate dell'edificio: la scena le mette al loro posto con
la trasformazione della casa (RoomMap.set_frame). Qui si dice solo che cosa è ogni vano,
di chi è e quanto è riservato; il formato è quello di sim/world/room_info.gd.

Lo chiama genera_paese.py alla fine; da solo non fa niente.
"""

from __future__ import annotations

import json
from pathlib import Path

FORMAT = 1
PLAYER = "player"  # AgentState.PLAYER_ID

# Che cosa è ogni vano, casa per casa: vano -> (kind, label, access, keepers).
# I vani che una casa non nomina prendono quelli di COMUNI.
COMUNI = {
	"davanti": ("cucina", "cucina", "GUESTS", []),
	"dietro": ("dispensa", "dispensa", "PRIVATE", []),
	"cantina": ("cantina", "cantina", "PRIVATE", []),
	"camera": ("camera", "camera da letto", "PRIVATE", []),
	"pianerottolo": ("pianerottolo", "pianerottolo", "PRIVATE", []),
	"bagno": ("bagno", "bagno", "PRIVATE", []),
	"retro": ("ripostiglio", "ripostiglio", "PRIVATE", []),
	"latrina": ("latrina", "latrina", "PUBLIC", []),  # è fuori dai muri: usarla non è entrare in casa
}
CASE = {
	"casa_ernesto": ("ernesto", {
		"davanti": ("cucina", "cucina e tinello", "GUESTS", []),
		# la cantina nel sottoscala: solo Ernesto, nemmeno Ines (scheda 20)
		"cantina": ("cantina", "cantina", "FORBIDDEN", ["ernesto"]),
		"camera": ("camera", "camera di Ernesto e Ines", "PRIVATE", []),
		"retro": ("camera", "camera di Michele", "PRIVATE", ["michele"]),
	}),
	"casa_rosa": ("rosa", {
		"dietro": ("tinello", "tinello", "GUESTS", []),
		"camera": ("camera", "camera di Rosa e Gigi", "PRIVATE", []),
		"retro": ("guardaroba", "guardaroba", "PRIVATE", []),
	}),
	"casa_don_livio": ("don_livio", {
		"dietro": ("studio", "studio", "PRIVATE", []),
	}),
	"casa_giulia": ("giulia", {
		"davanti": ("soggiorno", "soggiorno e cucina", "GUESTS", []),
		"dietro": ("camera_oscura", "camera oscura", "PRIVATE", []),
	}),
	"casa_ottavio": ("ottavio", {}),
	"casa_maestra": ("chiara", {
		"davanti": ("cucina", "cucina e tinello", "GUESTS", []),
		"dietro": ("studio", "studio della maestra", "PRIVATE", []),
	}),
	# la casa della zia: tutto del giocatore, ogni stanza un pezzo da sistemare (0.11)
	"casa_giocatore": (PLAYER, {
		"davanti": ("stanzone", "stanzone", "GUESTS", []),
		"dietro": ("cucina", "cucina rotta", "GUESTS", []),
		"retro": ("soffitta", "soffitta", "PRIVATE", []),
	}),
}
# Edifici con una parte di tutti sotto e la casa di qualcuno sopra: ogni vano ha anche il
# suo luogo. edificio -> (padrone, apre, chiude, {vano: (kind, label, access, luogo)})
_COMUNE, _CASA_ALDO = "municipio", "casa_aldo"
MISTI = {
	"municipio": ("aldo", 8.0, 19.0, {
		"atrio": ("atrio", "atrio del municipio", "PUBLIC", _COMUNE),
		"corridoio": ("corridoio", "corridoio del municipio", "PUBLIC", _COMUNE),
		"ufficio": ("ufficio", "ufficio del sindaco", "PUBLIC", _COMUNE),
		"sala": ("sala", "sala del consiglio", "PUBLIC", _COMUNE),
		"aula": ("aula", "aula della scuoletta", "PUBLIC", _COMUNE),
		"biblioteca": ("biblioteca", "biblioteca", "PUBLIC", _COMUNE),
		"bagno_pubblico": ("bagno", "bagno del municipio", "PUBLIC", _COMUNE),
		"archivio": ("archivio", "archivio comunale", "PRIVATE", _COMUNE),
		"scala": ("ingresso", "scala di casa di Aldo", "PRIVATE", _CASA_ALDO),
		"pianerottolo": ("pianerottolo", "corridoio di Aldo", "PRIVATE", _CASA_ALDO),
		"cucina": ("cucina", "cucina di Aldo", "GUESTS", _CASA_ALDO),
		"salotto": ("tinello", "salotto di Aldo", "GUESTS", _CASA_ALDO),
		"studio": ("studio", "studio di Aldo", "PRIVATE", _CASA_ALDO),
		"bagno": ("bagno", "bagno di Aldo", "PRIVATE", _CASA_ALDO),
		"camera": ("camera", "camera di Aldo", "PRIVATE", _CASA_ALDO),
		"ospiti": ("camera", "camera degli ospiti", "PRIVATE", _CASA_ALDO),
		"guardaroba": ("guardaroba", "guardaroba", "PRIVATE", _CASA_ALDO),
	}),
}


def _sopra(who: str, casa: str) -> dict:
	"""Le stanze di chi abita sopra la sua bottega (edifici_paese.arreda_appartamento)."""
	return {
		"scala": ("ingresso", f"scala di casa {who}", "PRIVATE", casa),
		"pianerottolo": ("pianerottolo", f"pianerottolo {who}", "PRIVATE", casa),
		"camera": ("cucina", f"cucina e soggiorno {who}", "GUESTS", casa),
		"retro": ("camera", f"camera {who}", "PRIVATE", casa),
		"bagno": ("bagno", f"bagno {who}", "PRIVATE", casa),
	}


MISTI["negozio"] = ("pina", 7.5, 19.5, {
	"davanti": ("bottega", "negozio", "PUBLIC", "negozio"),
	"dietro": ("retrobottega", "retrobottega", "PRIVATE", "negozio"),
	**_sopra("della Pina", "casa_pina"),
})
MISTI["caserma"] = ("cuccurullo", 7.0, 21.0, {
	"davanti": ("ufficio", "ufficio dell'appuntato", "PUBLIC", "caserma"),
	"dietro": ("archivio", "cella e reperti", "PRIVATE", "caserma"),
	**_sopra("dell'appuntato", "casa_cuccurullo"),
})
MISTI["ambulatorio"] = ("ettore", 8.0, 19.0, {
	"davanti": ("attesa", "sala d'attesa", "PUBLIC", "ambulatorio"),
	"dietro": ("studio", "studio del medico", "PUBLIC", "ambulatorio"),
	**_sopra("del dottore", "casa_ettore"),
})
MISTI["osteria"] = ("rosa", 7.0, 24.0, {
	"davanti": ("sala", "sala dell'osteria", "PUBLIC", "osteria"),
	"dietro": ("cucina", "cucina dell'osteria", "PRIVATE", "osteria"),
	"dispensa": ("dispensa", "dispensa dell'osteria", "PRIVATE", "osteria"),
	"latrina": ("latrina", "latrina dei clienti", "PUBLIC", "osteria"),
	"scala": ("ingresso", "scala delle camere", "GUESTS", "osteria"),
	"pianerottolo": ("pianerottolo", "pianerottolo delle camere", "GUESTS", "osteria"),
	"camera": ("camera", "camera grande dei forestieri", "GUESTS", "osteria"),
	"retro": ("camera", "camera piccola dei forestieri", "GUESTS", "osteria"),
	"bagno": ("bagno", "bagno dei forestieri", "GUESTS", "osteria"),
})
MISTI["chiesa"] = ("don_livio", 6.0, 21.0, {
	"navata": ("navata", "chiesa", "PUBLIC", "chiesa"),
	"sacrestia": ("sacrestia", "sacrestia", "PRIVATE", "chiesa"),
})
MISTI["baita_margaro"] = ("toni", 0.0, 24.0, {
	"stanza": ("stanza", "baita", "GUESTS", "baita_margaro"),
	"casera": ("casera", "casera di Tóni", "PRIVATE", "baita_margaro"),
	"latrina": ("latrina", "latrina", "PUBLIC", "baita_margaro"),
})


def _box(v: dict) -> list[float]:
	return [round(v["x0"], 3), round(v["y0"], 3), round(v["z0"], 3), round(v["x1"], 3), round(v["y1"], 3), round(v["z1"], 3)]


def _room(building: str, place: str, owner: str, vano: str, v: dict, what: tuple, open_close=(0.0, 24.0)) -> dict:
	kind, label, access, keepers = what
	return {
		"id": f"{building}_{vano}", "building": building, "place": place, "owner": owner,
		"kind": kind, "label": label, "access": access, "storey": int(v.get("piano", 0)),
		"outdoor": access == "OPEN", "box": _box(v), "keepers": list(keepers),
		"open": open_close[0], "close": open_close[1],
	}


def stanze(houses: dict) -> list[dict]:
	"""Le voci di stanze.json, dagli edifici già costruiti (nome -> House)."""
	out: list[dict] = []
	for building, (owner, names) in CASE.items():
		house = houses.get(building)
		if house is None:
			continue
		for vano, v in house.vani.items():
			what = names.get(vano, COMUNI.get(vano))
			if what is None:
				raise ValueError(f"{building}: il vano {vano} non ha un nome in stanze_paese.py")
			out.append(_room(building, building, owner, vano, v, what))
	for building, (owner, a, c, names) in MISTI.items():
		house = houses.get(building)
		if house is None:
			continue
		for vano, v in house.vani.items():
			kind, label, access, place = names[vano]
			hours = (a, c) if access == "PUBLIC" and kind != "latrina" else (0.0, 24.0)
			# la chiesa è di nessuno: aperta o chiusa non è mai casa di Don Livio
			whose = "" if kind == "navata" else owner
			out.append(_room(building, place, whose, vano, v, (kind, label, access, []), hours))
	return out


def scrivi(houses: dict, root: Path) -> Path:
	path = root / "data" / "terreno" / "stanze.json"
	rooms = stanze(houses)
	path.write_text(json.dumps({"format": FORMAT, "rooms": rooms}, ensure_ascii=False, indent="\t") + "\n")
	print(f"{path.relative_to(root)}: {len(rooms)} stanze")
	return path

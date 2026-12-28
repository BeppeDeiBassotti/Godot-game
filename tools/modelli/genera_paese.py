"""Genera world/paese.tscn: la valle con il paese montato (case, piazza, strade, alberi, luoghi).

Uso (dalla cartella del progetto, dopo genera_case.py e genera_paesaggio.py):
    python3 tools/modelli/genera_paese.py

La scena contiene:
- "Navigazione" (NavigationRegion3D con world/navigazione.gd): terreno, case, arredo e
  pineta. All'avvio cuoce la navmesh, così gli NPC girano attorno ai muri ed entrano dalle porte;
- "Montagne" di sfondo;
- "Luoghi": i Marker3D con world/place_marker.gd (piazzetta, osteria, case, bosco, ...),
  messi nei punti giusti dentro e davanti alle case (vedi arredo_interni.arreda_casa).

Per spostare una casa cambia LAYOUT qui sotto e rilancia: i luoghi la seguono.
Rigenerare sovrascrive le modifiche fatte a mano nell'editor a paese.tscn.
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

import edifici_paese
from arredo_interni import SOPRA_CONTENITORI  # noqa: E402
import indizi_paese  # noqa: E402
import stanze_paese  # noqa: E402
from vestito_casa import vasi_di_gerani  # noqa: E402
import genera_case  # noqa: E402
import valle  # noqa: E402
from terreno import ARENA, ARENA_COLLAR, ARMERIA, MINE, arena_level, height  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "world" / "paese.tscn"
M = "res://assets/modelli/"
P = M + "paesaggio/"

# Edifici del paese, disposizione scelta dall'utente il 23/12/2026. Sulla piazza stanno gli
# edifici di tutti: (nome del modello, angolo in gradi, distanza dal centro), girati verso la
# fontana (angolo 0 = sud, +Z, da dove arriva la strada; 90 = est, +X; 180 = nord, miniera).
# Le case private stanno lungo la strada e sui vialetti (terreno.VIALETTI): (nome, x, z, verso
# in gradi), dove il verso è la direzione in cui guarda la porta (0 = +Z, 90 = +X).
# Tra i muri di due edifici restano almeno 5 metri.
LAYOUT = [
	("chiesa", 213, 24.0),
	("municipio", -22.0, -1.0, 90),
	("caserma", -13.5, 19.0, 135),  # non a 125: la navmesh perdeva il passaggio per la cella
	("negozio", 42, 21.0),
	("osteria", 96, 21.5),
	("ambulatorio", 148, 21.5),
	("casa_giocatore", 11.8, 33.0, -90),
	("casa_ernesto", -13.0, 35.5, 90),
	("casa_giulia", 12.0, -35.5, -90),
	("casa_maestra", -12.0, -37.5, 90),
	("casa_don_livio", -31.0, -19.5, 90),
	("casa_rosa", 30.5, -21.0, -55),
	("casa_ottavio", 31.5, 18.5, -90),
]
# La baita del margaro sta fuori dal paese, a ovest sul sentiero del bosco, con la porta
# verso il paese (+X): (x, z, rotazione). Il terreno lì è già in piano a quota 0.
BAITA = (-47.0, -22.0, math.pi / 2)
# Dove Tóni porta Bianchina a pascolare (luogo "alpeggio"), nella stessa radura della baita.
ALPEGGIO = (-50.0, -29.0)
# Le piante di canapa di Tóni, nascoste dietro il recinto della capra (scheda 16, N7).
CANAPA = [(-55.5, -26.5), (-56.3, -25.6), (-55.2, -27.6)]
CANAPAIA = (-54.2, -26.4)  # il luogo davanti alle piante

# Luoghi dentro le case: (place_id, edificio, punto dell'edificio, tag, apertura, chiusura)
# All'osteria si beve gratis e si fa la spesa (la piccola bottega di Rosa al bancone).
LUOGHI_CASE = [
	("osteria", "osteria", "bancone", ["acqua", "bagno", "bottega"], 7.0, 24.0),
	("chiesa", "chiesa", "dentro", [], 0.0, 24.0),
	("casa_giocatore", "casa_giocatore", "dentro", [], 0.0, 24.0),
	# edifici nuovi, ancora vuoti: i tag (bagno, spesa, casa) arrivano con chi ci abita
	# uffici pubblici (tag "pubblico"): chi ci entra in orario non è in casa di chi abita di
	# sopra; a ufficio chiuso sì (la cella invece è sempre la cella)
	("municipio", "municipio", "dentro", ["pubblico"], 8.0, 19.0),
	("negozio", "negozio", "dentro", ["spesa", "bottega"], 7.5, 19.5),  # la spesa si fa dalla Pina
	("caserma", "caserma", "dentro", ["pubblico"], 7.0, 21.0),
	("cella", "caserma", "cella", ["pubblico"], 0.0, 24.0),  # la cella della caserma (scheda 15)
	("ambulatorio", "ambulatorio", "dentro", ["pubblico"], 8.0, 19.0),
]

# Case degli NPC: (proprietario, edificio). Per ognuna: "casa_<id>" al lavello (tag acqua e casa:
# la fontanella di casa, preferita alle altre fonti) e "letto_<id>" accanto al letto, entrambi
# del proprietario (owner_id). Le lampade sono in world/luci_stanze.gd, una per stanza.
# Edifici che sono tutti casa (niente bottega sotto): il luogo di casa ha il nome dell'edificio.
CASE_INTERE = {"baita_margaro"}


def casa_di(owner: str, building: str) -> str:
	"""Il luogo "casa" di chi abita in `building`: la casa stessa, o casa_<id> sopra una bottega."""
	return building if building.startswith("casa_") or building in CASE_INTERE else f"casa_{owner}"


CASE_NPC = [
	("ernesto", "casa_ernesto"),
	("rosa", "casa_rosa"),
	("don_livio", "casa_don_livio"),
	("giulia", "casa_giulia"),
	("ottavio", "casa_ottavio"),
	# chi abita sopra la sua bottega: la casa è un luogo a parte (casa_<id>), al lavello di sopra
	("pina", "negozio"),
	("aldo", "municipio"),  # il sindaco, sopra il comune (casa_aldo)
	("ettore", "ambulatorio"),  # il medico, sopra l'ambulatorio (casa_ettore)
	("chiara", "casa_maestra"),  # la maestra
	("toni", "baita_margaro"),  # il margaro, fuori paese: la baita è tutta casa sua
	("cuccurullo", "caserma"),  # l'appuntato, sopra la caserma (casa_cuccurullo)
]

def luogo_di(building: str, place: list) -> str:
	"""Il luogo di una postazione o di un sedile: quello scritto accanto, o l'edificio. Il
	segnaposto dell'appartamento sopra una bottega (edifici_paese.CASA_SOPRA) diventa la casa
	di chi ci abita (casa_pina sopra il negozio), così lavarsi, gabinetto, cucina e tavola
	sono di casa sua; se di sopra non abita ancora nessuno restano della bottega."""
	if not place:
		return building
	if place[0] == edifici_paese.CASA_SOPRA:
		for owner, b in CASE_NPC:
			if b == building:
				return casa_di(owner, building)
		return building
	return place[0]


BOSCO = (-29.7, -26.8)  # radura nel bosco a nord-ovest, dove si fa legna
# Imbocco della miniera: in cima ai tornanti (terreno.MINE_PATH), con la sua rotazione.
MINIERA = MINE
# Piazzale sotto la miniera, a ovest della strada che sale a nord: il luogo "miniera" degli
# abitanti (Giulia ci va a fotografarla), dentro la navmesh. L'imbocco è troppo in alto e
# troppo lontano per la navmesh del paese: lassù ci arriva solo il giocatore.
PIAZZALE_MINIERA = (-15.4, -71.1)
FERMATA = (3.6, 43.0)
# il riparo di Bill (N9): la tettoia di lamiera dall'altra parte della strada, pochi metri
# dopo la fermata, con l'apertura verso la strada (+X): (x, z, rotazione)
RIPARO = (-6.0, 47.5, math.pi / 2)
# la bacheca delle ordinanze davanti al municipio, a destra della porta (coordinate dell'edificio)
BACHECA_ORDINANZE = (2.7, 0.0, 7.0)
# l'armeria (genera_armeria.py + world/armeria.tscn) e la cava dell'arena degli zombie
# (world/arena_cava.tscn) stanno a nord: posizioni in terreno.py (ARMERIA, ARENA), che
# spiana e scava il terreno sotto.
# davanti alla cassetta della posta della fermata (coordinate del modello, guarda verso −Z)
FERMATA_POSTA = (-0.7, 0.0, 0.7)


def rot_y(th: float, x: float, z: float) -> tuple[float, float]:
	"""Ruota un punto (x, z) del modello: il +Z del modello finisce in direzione (sin th, cos th)."""
	c, s = math.cos(th), math.sin(th)
	return x * c + z * s, -x * s + z * c


def tr(x: float, y: float, z: float, th: float = 0.0, s: float = 1.0) -> str:
	c, sn = math.cos(th) * s, math.sin(th) * s
	return f"Transform3D({c:.4f}, 0, {sn:.4f}, 0, {s:.4f}, 0, {-sn:.4f}, 0, {c:.4f}, {x:.3f}, {y:.3f}, {z:.3f})"


def polar(r: float, deg: float) -> tuple[float, float]:
	a = math.radians(deg)
	return r * math.sin(a), r * math.cos(a)


def face_center(x: float, z: float) -> float:
	return math.atan2(-x, -z)


def ground(x: float, z: float) -> float:
	return float(height(x, z))


class Scene:
	def __init__(self) -> None:
		self.ext: list[str] = []
		self.ids: dict[str, str] = {}
		self.nodes: list[str] = []
		self.subs: list[str] = []  # sub_resource (forme delle porte), prima dei nodi
		self.contenitori: dict = {}  # (edificio, tipo, quale) → id del mobile messo in scena

	def res(self, path: str, typ: str = "PackedScene") -> str:
		if path not in self.ids:
			i = f"{len(self.ext) + 1}_{Path(path).stem}"
			self.ids[path] = i
			self.ext.append(f'[ext_resource type="{typ}" path="{path}" id="{i}"]')
		return self.ids[path]

	def node(self, text: str) -> None:
		self.nodes.append(text.strip("\n") + "\n")

	def instance(self, name: str, parent: str, path: str, transform: str, extra: str = "") -> None:
		self.node(f'[node name="{name}" parent="{parent}" instance=ExtResource("{self.res(path)}")]\ntransform = {transform}' + (f"\n{extra}" if extra else ""))

	def scritta(self, name: str, parent: str, at: tuple[float, float, float], text: str, lettering: str, height: float, width: float, color: str) -> None:
		"""Una scritta in rilievo (world/scritta.gd) con il davanti verso +Z del genitore.
		`height` = altezza delle maiuscole, `width` = larghezza massima, in metri."""
		self.node(
			f'[node name="{name}" type="MeshInstance3D" parent="{parent}"]\n'
			f'transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {at[0]:.3f}, {at[1]:.3f}, {at[2]:.3f})\n'
			f'script = ExtResource("{self.res("res://world/scritta.gd", "Script")}")\n'
			f'text = "{text}"\nlettering = &"{lettering}"\nheight = {height}\nmax_width = {width}\ncolor = Color({color}, 1)'
		)

	def place(self, place_id: str, x: float, y: float, z: float, tags: list[str], open_h: float = 0.0, close_h: float = 24.0, owner: str = "") -> None:
		lines = [
			f'[node name="{place_id}" type="Marker3D" parent="Luoghi"]',
			f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {x:.3f}, {y:.3f}, {z:.3f})",
			f'script = ExtResource("{self.res("res://world/place_marker.gd", "Script")}")',
			f'place_id = &"{place_id}"',
		]
		if tags:
			lines.append("tags = Array[StringName]([" + ", ".join(f'&"{t}"' for t in tags) + "])")
		if open_h != 0.0 or close_h != 24.0:
			lines.append(f"open_hour = {open_h}")
			lines.append(f"close_hour = {close_h}")
		if owner:
			lines.append(f'owner_id = &"{owner}"')
		self.node("\n".join(lines))

	def seat(self, name: str, x: float, y: float, z: float, yaw: float, place: str) -> None:
		"""Posto a sedere (world/sedile.gd): chi fa un'azione "seduto" lì vicino ci va."""
		self.node(
			f'[node name="{name}" type="Marker3D" parent="Sedili"]\n'
			f"transform = {tr(x, y, z, yaw)}\n"
			f'script = ExtResource("{self.res("res://world/sedile.gd", "Script")}")\n'
			f'place_id = &"{place}"'
		)

	# Lo sgabello vero su cui ci si siede a certe postazioni: se l'hanno portato via, si lavora in piedi.
	SEDUTI_SU = {"intagliare": "ceppo", "mungere": "sgabello"}

	def station(self, name: str, kind: str, x: float, y: float, z: float, yaw: float, place: str) -> None:
		"""Postazione di un'attività (world/postazione.gd): dove l'NPC si mette per farla."""
		self.node(
			f'[node name="{name}" type="Marker3D" parent="Postazioni"]\n'
			f"transform = {tr(x, y, z, yaw)}\n"
			f'script = ExtResource("{self.res("res://world/postazione.gd", "Script")}")\n'
			f'kind = &"{kind}"\n'
			f'place_id = &"{place}"'
			+ (f'\nseat_item = &"{self.SEDUTI_SU[kind]}"' if kind in self.SEDUTI_SU else "")
		)

	def stair_link(self, name: str, a: tuple, b: tuple) -> None:
		"""Collegamento di navigazione lungo la scala: gli NPC salgono al letto anche
		se la navmesh cotta non unisce i due piani (scala stretta tra muro e ringhiera)."""
		self.node(
			f'[node name="{name}" type="NavigationLink3D" parent="Scale"]\n'
			f"start_position = Vector3({a[0]:.3f}, {a[1]:.3f}, {a[2]:.3f})\n"
			f"end_position = Vector3({b[0]:.3f}, {b[1]:.3f}, {b[2]:.3f})\n"
			# costa meno della navmesh: si sale dal piede della scala, non dal fianco
			"travel_cost = 0.3"
		)

	def street_light(self, name: str, x: float, y: float, z: float) -> None:
		"""Luce di un lampione: si accende da sola quando fa buio (world/luce_lampione.gd)."""
		self.node(
			f'[node name="{name}" type="OmniLight3D" parent="Luci"]\n'
			f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {x:.3f}, {y:.3f}, {z:.3f})\n"
			f"visible = false\nlight_color = Color(1, 0.8, 0.52, 1)\nlight_energy = 0.0\nomni_range = 12.0\nomni_attenuation = 1.1\n"
			f'script = ExtResource("{self.res("res://world/luce_lampione.gd", "Script")}")'
		)


# Mobili e cose ingombranti che si spostano afferrandole (E tenuto, GrabRules): edificio →
# [(oggetto, di lato rispetto alla porta, in fuori dalla porta, rotazione in gradi)]. Il padrone
# è quello dell'edificio (ABITANTI, PADRONI): portarli via è prenderli. Quelli fuori dalle case
# restano un po' discosti dalla porta, per non intralciare chi entra.
# TODO(milestone 2): le sedie e gli sgabelli dentro le case sono ancora parte del modello della
# casa; diventeranno mobili da spostare quando si sistemeranno gli interni.
MOBILI = {
	"casa_giocatore": [("sedia", 1.3, 1.5, 200), ("cassa", -1.4, 1.4, 10)],
	"casa_ernesto": [("sgabello", 1.3, 1.5, 0), ("cassa", -1.4, 1.5, -15)],
	"casa_rosa": [("sedia", 1.3, 1.4, 160)],
	"casa_ottavio": [("sgabello", 1.3, 1.6, 0), ("sacco", -1.4, 1.4, 30)],
	"casa_giulia": [("sedia", 1.3, 1.4, 190)],
	"casa_don_livio": [("sedia", -1.3, 1.4, 170)],
	"osteria": [("sedia", 1.6, 1.8, 180), ("sedia", 2.3, 1.9, 150), ("sedia", -1.6, 1.8, 200), ("damigiana", -2.4, 1.3, 0)],
	# contro il muro, di fianco alle cassette di frutta: davanti chiudevano il giro attorno alla frutta
	"negozio": [("sacco", 3.6, 0.8, 20), ("cassa", -1.45, 0.8, 0)],
}

# Oggetti veri attorno ai modelli del paesaggio (genera_paesaggio.py), come punti["oggetti"]
# degli edifici: tipo, x, y, z, giro, padrone, fermo. Il riparo di Bill e la cascina.
CASCINA_W = 14.0  # come in genera_paesaggio.cascina()
OGGETTI_FUORI = {
	"riparo": [
		("cassetta", 0.8, 0.0, -0.45, 0.0, "bill", True), ("vino", 0.66, 0.175, -0.5, 0.0, "bill", True), ("lattina", 0.92, 0.175, -0.38, 0.0, "bill", True),
		("borsa_spesa", 0.68, 0.0, 0.2, 0.3, "bill", True), ("borsa_spesa", 1.02, 0.0, 0.35, 1.4, "bill", True),
	],
	"cascina": [("carriola", CASCINA_W / 2 + 0.95, 0.0, 3.0, 0.2, "", True), ("forcone", CASCINA_W / 2 + 0.15, 0.0, 2.0, math.pi / 2, "", True)],
}

# Serrature delle case: la chiave ha id "chiave_<lock_id>" (data/items/, la crea il sistema delle chiavi).
SERRATURE = {
	"casa_ernesto": "casa_ernesto", "casa_rosa": "casa_rosa", "casa_don_livio": "casa_don_livio",
	"casa_giulia": "casa_giulia", "casa_ottavio": "casa_ottavio", "casa_giocatore": "casa_giocatore",
	"osteria": "osteria",  # la chiude Rosa quando se ne va (ShopRules); la chiave l'ha lei
	"negozio": "negozio",  # la chiude la Pina; una chiave ce l'ha lei, l'altra Nino
	"casa_maestra": "casa_maestra",
	"baita_margaro": "baita_margaro",  # Tóni la chiude quando va via; la chiave di scorta è sotto il sasso
}
# Porte interne con la serratura: la cella della caserma (scheda 15, chiave all'appuntato).
SERRATURE_INTERNE = {"cella": "cella"}
# Chi abita in ogni casa (proprietario degli oggetti nei contenitori).
ABITANTI = {
	"casa_ernesto": "ernesto", "casa_rosa": "rosa", "casa_don_livio": "don_livio",
	"casa_giulia": "giulia", "casa_ottavio": "ottavio", "casa_giocatore": "player",
	"negozio": "pina",  # la bottega e la casa di sopra sono della Pina
	"ambulatorio": "ettore",  # l'ambulatorio e la casa di sopra: il medico
	"municipio": "aldo",  # il comune (l'archivio) e l'appartamento di sopra: il sindaco
	"casa_maestra": "chiara",
	"baita_margaro": "toni",
	"caserma": "cuccurullo",  # la caserma e la stanza di sopra: l'appuntato
}
# Mobili fuori dalle case con un padrone: la dispensa dell'osteria è di Rosa.
PADRONI = {"osteria": "rosa"}
# Edifici con la porta aperta di giorno a tutti (gli altri senza serratura restano accostati).
PUBBLICI = {"chiesa", "municipio", "ambulatorio", "caserma"}
# Botteghe: aperte solo quando dentro c'è chi ci lavora (NpcDefinition.workplaces), e
# allora la porta si spalanca da sola; senza di lui chiuse (a chiave, se hanno la
# serratura). Vedi sim/world/shop_rules.gd. Apre e chiude con la Pina.
BOTTEGHE = {"osteria", "negozio"}
# Insegne sulle facciate: edificio → (testo, grandezza, colore)
# edificio: (testo, mano di Scritta, altezza delle maiuscole, larghezza massima, colore)
INSEGNE = {
	"osteria": ("Al Cervo", "osteria", 0.27, 2.0, "0.95, 0.82, 0.5"),
	"municipio": ("MUNICIPIO", "lapide", 0.17, 1.9, "0.24, 0.22, 0.21"),
	"negozio": ("Alimentari", "bottega", 0.2, 1.9, "0.95, 0.87, 0.66"),
	"caserma": ("CARABINIERI", "smalto", 0.19, 2.1, "0.95, 0.95, 0.92"),
}
# Cosa c'è nei contenitori di ogni casa all'inizio. Una copia della chiave di casa sta
# sempre dentro casa; l'altra la porta addosso il proprietario.
CONTENUTI = {
	"casa_ernesto": {
		"frigo": ["patata", "patata", "cipolla", "cavolo"],
		"credenza": ["coltello", "lettera_ines", "chiave_casa_ernesto", "pietra_focaia"],
		"comodino": ["foto_squadra_1974", "chiave_cantina_ernesto"],
		# la grappa clandestina di Ernesto, nascosta (scheda 16)
		# la doppietta del padre, mai denunciata (HomeGuns)
		"baule": ["rotolo_banconote", "sega", "grappa", "grappa", "grappa", "fucile"],
	},
	"casa_rosa": {
		"frigo": ["pomodoro", "uva", "mela", "mela"],
		"credenza": ["lettere_altrui", "chiave_casa_rosa", "chiave_osteria"],
		"comodino": ["offerta_societa"],
		"baule": ["cassa_osteria"],
	},
	"casa_don_livio": {
		"frigo": ["patata", "carota"],
		"credenza": ["busta_offerte", "chiave_casa_don_livio"],
		"comodino": ["diario_parroco"],
		"baule": ["foto_seminario"],
	},
	"casa_giulia": {
		"frigo": ["pomodoro", "mela", "pera"],
		"credenza": ["lettera_licenziamento", "chiave_casa_giulia"],
		"comodino": ["taccuino_giulia", "foto_nonno", "sigaretta", "sigaretta", "sigaretta", "accendino"],
		"baule": ["cacciavite"],
	},
	"casa_ottavio": {
		"credenza": ["formaggio", "formaggio", "latte", "latte", "pane", "patata", "salame"],
		"comodino": ["foto_ginevra", "pipa", "trinciato", "trinciato"],
		"baule": ["barattolo_monete", "chiave_casa_ottavio", "scatola_cartucce"],
	},
	"casa_giocatore": {
		"credenza": ["lettera_zia", "chiave_casa_giocatore", "pane", "formaggio", "mela", "mela", "borraccia", "torcia", "fiaccola", "lanterna", "candela", "fiammiferi", "bende", "bende", "stecca",
			# gli attrezzi della zia per i lavori di casa (scheda 21): ci sono già tutti
			"martello", "sega", "cacciavite", "chiave_inglese", "secchio"],
	},
	# quello che Rosa vende al banco (E2 lo farà rifornire dal suo mestiere)
	# gli edifici nuovi: contenitori vuoti e senza padrone finché non arriva chi ci abita
	# la Pina: di sopra la sua roba, nel retro la dispensa del negozio (credenza_2: la merce)
	"negozio": {
		"frigo": ["latte", "formaggio", "mela"],
		"credenza": ["pane", "cipolla"],
		"comodino": ["barattolo_monete"],
		"credenza_2": ["pane", "pane", "pane", "formaggio", "formaggio", "salame", "salame", "latte", "latte",
			"patata", "patata", "patata", "carota", "carota", "cipolla", "mela", "mela", "pera", "pomodoro", "uva", "vino", "torcia", "fiaccola", "lanterna",
			"candela", "candela", "candela", "fiammiferi", "fiammiferi", "accendino",
			"mazzo_carte", "mazzo_carte", "dama", "tombola", "scacchiera",
			# la ferramenta per la casa della zia (scheda 21, C2b): quello che non si trova in giro
			"chiodi", "chiodi", "chiodi", "chiodi", "chiodi", "chiodi", "vetro", "vetro", "vetro", "vetro",
			"mastice", "mastice", "guarnizione", "guarnizione", "guarnizione", "rubinetto",
			"calce", "calce", "calce", "calce", "tela", "tela", "tubo", "tubo", "tubo",
			"cardine", "cardine", "cardine", "cardine", "asse", "asse", "asse", "asse"],
	},
	"municipio": {
		"frigo": ["formaggio", "pane"],
		"credenza": ["vino", "pane"],
		"comodino": ["rotolo_banconote"],
	},
	"casa_maestra": {
		"frigo": ["latte", "mela", "pera"],
		"credenza": ["pane", "chiave_casa_maestra"],
		"comodino": ["mirtilli"],
	},
	# il medico: di sopra la sua roba, giù l'armadietto dei farmaci (credenza_2)
	"ambulatorio": {
		"frigo": ["latte", "formaggio", "mela"],
		"credenza": ["pane", "vino"],
		"comodino": ["barattolo_monete"],
		"credenza_2": ["arnica", "arnica", "grappa", "bende", "bende", "bende", "stecca", "stecca"],
	},
	# le sostanze (scheda 16): canne nella baita di Tóni, i reperti sequestrati in caserma
	# di sopra la roba dell'appuntato, giù l'armadio dei reperti (credenza_2)
	"caserma": {
		"frigo": ["latte", "formaggio"],
		"credenza": ["pane", "pane", "sigaretta", "sigaretta", "accendino"],
		"credenza_2": ["cocaina", "cocaina", "metanfetamina"],
	},
	"baita_margaro": {
		"credenza": ["pietra_focaia", "canna", "canna", "canna", "canna", "cime_canapa", "formaggio", "formaggio", "pane"],
		"baule": ["chiave_baita_margaro", "trinciato", "fucile"],
	},
	# il cassetto della sacrestia: la pistola del Biondo, sotto i paramenti (HomeGuns)
	"chiesa": {
		"comodino": ["pistola"],
	},
	"osteria": {
		# in fondo il mazzo delle carte del giovedì (Interests)
		"credenza": ["minestra", "minestra", "minestra", "pane", "pane", "pane", "formaggio", "salame", "salame", "vino", "vino", "vino", "mazzo_carte", "fiammiferi"],
	},
}
# Contenitori più capienti del solito (container_id -> caselle, kg): la dispensa del negozio
# tiene tutta la merce della Pina, la credenza della zia anche i suoi attrezzi.
CAPIENZA = {"credenza_pina_2": (48, 200.0), "credenza_player": (20, 60.0)}
# I materiali per la casa della zia che stanno in giro per il paese (scheda 21, C2b), messi
# in ordine come li terrebbe chi li ha: le assi di Ernesto accatastate contro il muro accanto
# alla legnaia, le piode cadute dal tetto della zia impilate dietro la casa, i mattoni
# refrattari e i tubi da stufa accanto al banco della miniera, i fasci di paglia nella stalla
# della cascina. Ogni mucchio è una Catasta; quelli degli edifici sono in coordinate
# dell'edificio con un `ancoraggio` (-1/0/+1 per la metà della larghezza e della
# profondità, così seguono la pianta se la casa cambia misura). Le assi di Ernesto sono sue
# (prenderle è rubare), le piode del giocatore, il resto di nessuno.
class Catasta:
	def __init__(self, kind: str, count: int, per_row: int, step: float, layer_h: float,
			x: float = 0.0, z: float = 0.0, yaw: float = 0.0, owner: str = "", anchor: tuple = (0, 0)):
		self.kind, self.count, self.per_row, self.step, self.layer_h = kind, count, per_row, step, layer_h
		self.x, self.z, self.yaw, self.owner, self.anchor = x, z, yaw, owner, anchor

	def pieces(self) -> list[tuple[float, float, float]]:
		"""(di fianco, in su, verso) di ogni pezzo rispetto al centro della catasta: file da
		`per_row` affiancate di `step`, una sopra l'altra di `layer_h`."""
		out = []
		for k in range(self.count):
			row = min(self.per_row, self.count - (k // self.per_row) * self.per_row)
			out.append(((k % self.per_row - (row - 1) / 2) * self.step, (k // self.per_row) * self.layer_h, 0.0))
		return out


MATERIALI_SPARSI = {
	# otto assi di un metro, quattro per strato, contro il muro ovest accanto alla legnaia
	"casa_ernesto": [Catasta("asse", 8, 4, 0.125, 0.026, x=-0.3, z=1.95, owner="ernesto", anchor=(-1, 0))],
	# dieci piode in due pile da cinque, contro il muro di dietro
	"casa_giocatore": [Catasta("pioda", 10, 2, 0.5, 0.031, x=-0.3, z=-0.35, owner="player", anchor=(0, -1))],
}
NOMI_CONTENITORI = {"frigo": "Frigorifero", "credenza": "Credenza", "comodino": "Comodino", "baule": "Baule"}


def _basis(x_axis, y_axis) -> list[tuple]:
	"""Colonne di una base destrorsa con X e Y dati: Z = X × Y."""
	zx = (x_axis[1] * y_axis[2] - x_axis[2] * y_axis[1], x_axis[2] * y_axis[0] - x_axis[0] * y_axis[2], x_axis[0] * y_axis[1] - x_axis[1] * y_axis[0])
	return [x_axis, y_axis, zx]


def _tr_basis(cols: list[tuple], o: tuple) -> str:
	X, Y, Z = cols
	v = [X[0], Y[0], Z[0], X[1], Y[1], Z[1], X[2], Y[2], Z[2]]
	return "Transform3D(" + ", ".join(f"{a:.4f}" for a in v) + f", {o[0]:.3f}, {o[1]:.3f}, {o[2]:.3f})"


def _rot_vec(th: float, v: tuple) -> tuple:
	x, z = rot_y(th, v[0], v[2])
	return (x, v[1], z)


def porta(sc: "Scene", node_name: str, glb: str, d: dict, place: tuple, props: dict, axis=(0.0, 1.0, 0.0), script: str = "res://world/porta.gd") -> None:
	"""Una porta (world/porta.gd) dal cardine annotato nel modello della casa.
	place = (x, z, th) della casa; d = {"hinge", "u", "width", "height", e "open" o "n"}."""
	hx, hz, th = place
	u = _rot_vec(th, d["u"])
	ax = _rot_vec(th, axis)
	cols = _basis(u, ax)
	lx, lz = rot_y(th, d["hinge"][0], d["hinge"][2])
	origin = (hx + lx, d["hinge"][1], hz + lz)
	# verso dove si apre: l'angolo positivo porta l'anta verso −Z locale
	open_dir = _rot_vec(th, d.get("open") or tuple(-c for c in d["n"]))
	sign = 1.0 if sum(a * b for a, b in zip(open_dir, cols[2])) < 0 else -1.0
	sid = f"forma_{node_name}"
	w, h = d["width"], d["height"]
	sc.subs.append(f'[sub_resource type="BoxShape3D" id="{sid}"]\nsize = Vector3({w:.3f}, {h:.3f}, 0.06)\n')
	lines = [
		f'[node name="{node_name}" type="AnimatableBody3D" parent="Porte"]',
		f"transform = {_tr_basis(cols, origin)}",
		f'script = ExtResource("{sc.res(script, "Script")}")',
		f'door_id = &"{node_name}"',
		f"open_angle_deg = {sign * props.pop('angle', 95.0):.1f}",
	]
	for k, v in props.items():
		if isinstance(v, bool):
			lines.append(f"{k} = {'true' if v else 'false'}")
		elif isinstance(v, str) and k.endswith("_id"):
			lines.append(f'{k} = &"{v}"')
		else:
			lines.append(f'{k} = "{v}"' if isinstance(v, str) else f"{k} = {v}")
	sc.node("\n".join(lines))
	sc.instance("Anta", f"Porte/{node_name}", f"{M}porte/{glb}.glb", "Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0)")
	sc.node(
		f'[node name="Forma" type="CollisionShape3D" parent="Porte/{node_name}"]\n'
		f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {w / 2:.3f}, {h / 2:.3f}, 0)\n"
		f'shape = SubResource("{sid}")'
	)


def scrivi_scene_contenitori() -> None:
	"""world/contenitori/<tipo>.tscn: corpo statico + modello + forma + world/contenitore.gd."""
	sys.path.insert(0, str(Path(__file__).parent))
	from arredo_interni import CONTENITORI
	out = ROOT / "world" / "contenitori"
	out.mkdir(parents=True, exist_ok=True)
	for kind, fn in CONTENITORI.items():
		_mesh, (w, h, d) = fn()
		cls = kind.capitalize()
		(out / f"{kind}.tscn").write_text(f"""[gd_scene load_steps=4 format=3]

[ext_resource type="Script" path="res://world/contenitore.gd" id="1_cont"]
[ext_resource type="PackedScene" path="res://assets/modelli/arredo/{kind}.glb" id="2_mod"]

[sub_resource type="BoxShape3D" id="BoxShape3D_cont"]
size = Vector3({w:.3f}, {h:.3f}, {d:.3f})

[node name="{cls}" type="StaticBody3D"]
script = ExtResource("1_cont")
display_name = "{NOMI_CONTENITORI[kind]}"

[node name="Modello" parent="." instance=ExtResource("2_mod")]

[node name="Forma" type="CollisionShape3D" parent="."]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, {h / 2:.3f}, 0)
shape = SubResource("BoxShape3D_cont")
""")


def mobili(sc: "Scene", houses: dict, where: dict) -> None:
	"""Le cose ingombranti davanti alle case (MOBILI): Pickup che si spostano con E tenuto."""
	for name, rows in MOBILI.items():
		if name not in houses or not houses[name].doors:
			continue
		x, z, th, _p = where[name]
		d = houses[name].doors[0]
		u, n = d["u"], d.get("n") or tuple(-c for c in d["open"])
		cx = d["hinge"][0] + u[0] * d["width"] / 2
		cz = d["hinge"][2] + u[2] * d["width"] / 2
		owner = ABITANTI.get(name, PADRONI.get(name, ""))
		for k, (kind, side, out, deg) in enumerate(rows):
			lx = cx + u[0] * side + n[0] * out
			lz = cz + u[2] * side + n[2] * out
			dx, dz = rot_y(th, lx, lz)
			wx, wz = x + dx, z + dz
			lines = [
				f'[node name="{kind}_{name}_{k + 1}" parent="Mobili" instance=ExtResource("{sc.res(f"res://assets/oggetti/{kind}.tscn")}")]',
				f"transform = {tr(wx, max(ground(wx, wz), 0.0) + 0.02, wz, th + math.radians(deg))}",
			]
			if owner:
				lines.append(f'owner_id = &"{owner}"')
			sc.node("\n".join(lines))


def oggetti_sparsi(sc: "Scene", where: dict) -> None:
	"""Gli oggetti veri che un edificio lascia in giro (punti["oggetti"]: tipo, x, y, z, yaw in
	coordinate del modello, e se c'è un sesto valore il padrone, "" = di nessuno), come il
	ceppo di Ernesto con l'accetta e la legna: Pickup sotto Mobili, del padrone
	dell'edificio. Quelli piccoli si raccolgono, il ceppo si sposta. Quelli posati in alto
	(su un ripiano o un tavolo: y > 0,2 m) partono fermi (`freeze`), così non scivolano
	giù: si sbloccano quando qualcuno li prende."""
	for name, (x, z, th, punti) in where.items():
		for k, entry in enumerate((punti or {}).get("oggetti", [])):
			kind, lx, ly, lz, yaw = entry[:5]
			owner = entry[5] if len(entry) > 5 and entry[5] is not None else ABITANTI.get(name, PADRONI.get(name, ""))
			frozen = entry[6] if len(entry) > 6 and entry[6] is not None else ly > 0.2
			solid = len(entry) > 7 and entry[7]
			steso = len(entry) > 8 and entry[8]
			dx, dz = rot_y(th, lx, lz)
			wx, wz = x + dx, z + dz
			# ly è dove poggia il fondo: l'origine di molti modelli sta al centro, si alza
			# di quanto il modello scende sotto l'origine (o una bottiglia affonda nel ripiano)
			lift = (0.005 if frozen else 0.02) - _fondo_oggetto(kind, steso)
			wy = max(ground(wx, wz), 0.0) + lift + ly
			# le cose di MOBILI (davanti alla porta) hanno già preso lo stesso nome
			tag = "_dentro" if k < len(MOBILI.get(name, [])) and MOBILI[name][k][0] == kind else ""
			lines = [
				f'[node name="{kind}_{name}{tag}_{k + 1}" parent="Mobili" instance=ExtResource("{sc.res(_scena_oggetto(kind))}")]',
				f"transform = {tr_steso(wx, wy, wz, th + yaw) if steso else tr(wx, wy, wz, th + yaw)}",
			]
			if owner:
				lines.append(f'owner_id = &"{owner}"')
			if frozen:
				lines.append("freeze = true")
			if solid:
				lines.append("solid = true")
			sc.node("\n".join(lines))
		for k, (x0, z0, x1, z1, h) in enumerate((punti or {}).get("ostacoli", [])):
			corners = [rot_y(th, px, pz) for px, pz in ((x0, z0), (x1, z0), (x1, z1), (x0, z1))]
			ostacolo_navmesh(sc, f"{name}_{k + 1}", [(x + dx, z + dz) for dx, dz in corners], h)


def ostacolo_navmesh(sc: "Scene", name: str, corners: list, h: float) -> None:
	"""Un buco nella navmesh sotto degli oggetti `solid` (NavigationObstacle3D che agisce solo
	alla cottura): chi cammina ci gira attorno come faceva con il mobile disegnato."""
	y = min(max(ground(x, z), 0.0) for x, z in corners) - 0.3
	flat = ", ".join(f"{x:.3f}, 0, {z:.3f}" for x, z in corners)
	sc.node(
		f'[node name="{name}" type="NavigationObstacle3D" parent="Navigazione/Ostacoli"]\n'
		f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, {y:.3f}, 0)\n"
		f"height = {h + 0.6:.2f}\nvertices = PackedVector3Array({flat})\n"
		"affect_navigation_mesh = true\navoidance_enabled = false"
	)


def tr_steso(x: float, y: float, z: float, yaw: float) -> str:
	"""Come tr(), ma l'oggetto è coricato sul fianco: la sua altezza (+Y) va verso −X."""
	c, s = math.cos(yaw), math.sin(yaw)
	return f"Transform3D(0, {-c:.5f}, {s:.5f}, 1, 0, 0, 0, {s:.5f}, {c:.5f}, {x:.3f}, {y:.3f}, {z:.3f})"


_FONDI: dict[str, tuple[float, float]] = {}


def _fondo_oggetto(kind: str, steso: bool = False) -> float:
	"""Quanto scende sotto l'origine il modello di un oggetto (genera_oggetti.py): 0 per
	quelli fatti a mano (la legna) e per chi ha l'origine sul fondo."""
	if not _FONDI:
		import genera_oggetti
		for item in genera_oggetti.CATALOGO:
			low = item.model().bounds()[0]
			_FONDI[item.id] = (min(0.0, low[1]), min(0.0, low[0]))
	return _FONDI.get(kind, (0.0, 0.0))[1 if steso else 0]


def _catasta(sc: "Scene", c: Catasta, node: str, ox: float, oz: float, th: float) -> None:
	"""Mette i pezzi della catasta `c` attorno a (ox, oz) nel mondo, girata di `th`: tutti
	fermi (`freeze`), si sbloccano quando qualcuno li prende."""
	for k, (side, up, _f) in enumerate(c.pieces()):
		dx, dz = rot_y(th + c.yaw, side, 0.0)
		wx, wz = ox + dx, oz + dz
		lines = [
			f'[node name="{node}_{k + 1}" parent="Mobili" instance=ExtResource("{sc.res(_scena_oggetto(c.kind))}")]',
			f"transform = {tr(wx, max(ground(wx, wz), 0.0) + 0.005 + up, wz, th + c.yaw)}",
		]
		if c.owner:
			lines.append(f'owner_id = &"{c.owner}"')
		lines.append("freeze = true")
		sc.node("\n".join(lines))


def materiali_sparsi(sc: "Scene", houses: dict, where: dict) -> None:
	"""Le cataste di MATERIALI_SPARSI accanto agli edifici, in coordinate dell'edificio."""
	for name, piles in MATERIALI_SPARSI.items():
		x, z, th, _p = where[name]
		st = houses[name].st
		for r, c in enumerate(piles):
			lx = c.anchor[0] * st.width / 2 + c.x
			lz = c.anchor[1] * st.depth / 2 + c.z
			dx, dz = rot_y(th, lx, lz)
			_catasta(sc, c, f"{c.kind}_{name}_catasta{r + 1}", x + dx, z + dz, th)


def materiali_luoghi(sc: "Scene", spots: list) -> None:
	"""Cataste in un posto che non è un edificio (la miniera, la cascina): (Catasta, x, z,
	verso) in coordinate del mondo."""
	for c, x0, z0, th in spots:
		_catasta(sc, c, f"{c.kind}_luogo_{int(abs(x0))}_{int(abs(z0))}", x0, z0, th)


def _scena_oggetto(kind: str) -> str:
	"""La scena di un oggetto: assets/oggetti/ (generati) o world/items/ (fatti a mano, la legna)."""
	gen = ROOT / "assets" / "oggetti" / f"{kind}.tscn"
	return f"res://assets/oggetti/{kind}.tscn" if gen.exists() else f"res://world/items/{kind}.tscn"


# Come si chiamano a schermo le porte interne delle case a stanze (kit_casa.interni).
NOMI_PORTE_INTERNE = {
	"porta_casa_aldo": "Porta di casa di Aldo", "porta_scala": "Porta delle scale", "porta_ufficio": "Ufficio del sindaco",
	"porta_sala": "Sala del consiglio", "porta_archivio": "Archivio", "porta_biblioteca": "Biblioteca", "porta_aula": "Aula",
	"porta_bagno_pubblico": "Bagno", "porta_salotto": "Porta del salotto", "porta_studio": "Porta dello studio",
	"porta_ospiti": "Porta della camera degli ospiti", "porta_guardaroba": "Porta del guardaroba",
	"porta_latrina": "Porta della latrina", "porta_bagno": "Porta del bagno", "porta_camera": "Porta della camera", "porta_retro": "Porta della stanza", "porta_dietro": "Porta",
	# (nome della porta, edificio): dove il nome generico non dice abbastanza
	("porta_dietro", "negozio"): "Porta del retrobottega", ("porta_dietro", "caserma"): "Cella e reperti",
	("porta_dietro", "ambulatorio"): "Studio del medico", ("porta_dietro", "osteria"): "Cucina dell'osteria",
	"porta_dispensa": "Dispensa", "porta_sacrestia": "Sacrestia", "porta_casera": "Casera"}


def porte_e_contenitori(sc: "Scene", houses: dict, where: dict) -> None:
	scrivi_scene_contenitori()
	for name, house in houses.items():
		x, z, th, _p = where[name]
		for k, d in enumerate(house.doors):
			props: dict = {"display_name": "Porta"}
			node = f"porta_{name}" + (f"_{k}" if k else "")
			if d.get("interna"):
				# porta interna della pianta a stanze (il bagno, scheda 20): niente serratura,
				# gli abitanti la aprono da soli
				node = f"{d['node']}_{name}"
				props = {"display_name": NOMI_PORTE_INTERNE.get((d["node"], name), NOMI_PORTE_INTERNE.get(d["node"], "Porta")), "angle": 100.0, "inner": True}
				if d.get("aperta"):
					props["start_open"] = True  # le stanze di tutti: aula, biblioteca, sala
			elif d.get("node"):
				# porta interna con il suo nome (la cella della caserma): chiusa, la serratura
				# arriva con chi ne ha la chiave
				node = f"{d['node']}_{name}"
				props = {"display_name": "Porta della " + d["node"], "npc_auto_open": False, "angle": 100.0, "inner": True}
				if d["node"] in SERRATURE_INTERNE:
					props["lock_id"] = SERRATURE_INTERNE[d["node"]]
			elif name in SERRATURE:
				props["lock_id"] = SERRATURE[name]
			elif name in PUBBLICI:
				props["start_open"] = True  # chiesa, comune, ambulatorio: aperti
			if name in BOTTEGHE and not d.get("node"):
				props["shop_id"] = name  # si apre e si chiude con la bottega
			porta(sc, node, f"{name}_{k}", d, (x, z, th), props)
		# finestra che si apre e si scavalca: l'ingresso alternativo (world/finestra.gd)
		for k, d in enumerate(house.windows):
			porta(sc, f"finestra_{name}" + (f"_{k}" if k else ""), f"{name}_finestra_{k}", d, (x, z, th),
				{"display_name": "Finestra", "place_id": name, "npc_auto_open": False, "angle": 100.0}, script="res://world/finestra.gd")
		if house.cellar:
			c = house.cellar
			porta(sc, f"cantina_{name.removeprefix('casa_')}", f"{name}_cantina", c["door"], (x, z, th),
				{"display_name": "Porta della cantina", "lock_id": "cantina_" + name.removeprefix("casa_"), "angle": 90.0})
			t = dict(c["trapdoor"], open=(0.0, 1.0, 0.0))
			porta(sc, f"botola_{name.removeprefix('casa_')}", f"{name}_botola", t, (x, z, th),
				{"display_name": "Botola", "lock_id": "botola_" + name.removeprefix("casa_"), "sealed": True,
				"sealed_text": "Chiusa con una catena e un lucchetto. Da sotto sale un'aria fredda.", "angle": 0.0},
				axis=t["axis"])
		# contenitori
		owner = ABITANTI.get(name, PADRONI.get(name, ""))
		contents = CONTENUTI.get(name, {})
		used_ids: dict[str, int] = {}
		for cdef in house.contenitori:
			kind = cdef["kind"]
			if kind not in contents and name not in CONTENUTI:
				continue
			cx, cy, cz = cdef["pos"]
			dx, dz = rot_y(th, cx, cz)
			cid = f"{kind}_{owner}" if name in ABITANTI else f"{kind}_{name}"
			# due contenitori dello stesso tipo nello stesso edificio (la credenza
			# dell'appartamento di sopra e l'archivio del piano terra): il secondo
			# prende "_2", altrimenti Godot trova due nodi con lo stesso nome
			used_ids[cid] = used_ids.get(cid, 0) + 1
			nth = used_ids[cid]
			first = nth == 1  # il contenuto di CONTENUTI va solo al primo
			if not first:
				cid = f"{cid}_{nth}"
			sc.contenitori[(name, kind, nth)] = cid  # per gli indizi chiusi nei mobili (indizi_paese.py)
			sc.contenitori[("@pos", cid)] = (x + dx, cy, z + dz)
			path = f"res://world/contenitori/{kind}.tscn"
			lines = [
				f'[node name="{cid}" parent="Navigazione/Contenitori" instance=ExtResource("{sc.res(path)}")]',
				f"transform = {tr(x + dx, cy, z + dz, th + cdef['rot'])}",
				f'container_id = &"{cid}"',
				f'owner_id = &"{cdef.get("owner", owner)}"',
				f'place_id = &"{name}"',
			]
			if cdef.get("name"):
				lines.append(f'display_name = "{cdef["name"]}"')
			if cid in CAPIENZA:
				lines += [f"max_slots = {CAPIENZA[cid][0]}", f"max_weight = {CAPIENZA[cid][1]:.1f}"]
			# il secondo dello stesso tipo prende il suo contenuto da "<tipo>_2" (la dispensa del negozio)
			items = contents.get(kind, []) if first else contents.get(f"{kind}_{nth}", [])
			if items:
				lines.append("content_ids = Array[StringName]([" + ", ".join(f'&"{i}"' for i in items) + "])")
			sc.node("\n".join(lines))
			# sopra il mobile di casa (non sugli archivi e le dispense con un nome) le cose vere:
			# la candela sul comodino, piatti e bottiglia sulla credenza
			if not cdef.get("name") and getattr(house, "punti", None) is not None:
				sopra = house.punti.setdefault("oggetti", [])
				for okind, ox, oy, oz, oyaw in SOPRA_CONTENITORI.get(kind, []):
					rx, rz = rot_y(cdef["rot"], ox, oz)
					sopra.append((okind, cx + rx, cy + oy, cz + rz, cdef["rot"] + oyaw))
		# stufa da accendere con la legna: un corpo sopra quella del modello
		if house.stufa is not None:
			sx, sz = house.stufa
			dx, dz = rot_y(th, sx, sz)
			sid = "forma_stufa"
			if not any(sid in sub for sub in sc.subs):
				sc.subs.append(f'[sub_resource type="BoxShape3D" id="{sid}"]\nsize = Vector3(0.66, 0.9, 0.66)\n')
			sc.node(
				f'[node name="stufa_{name}" type="StaticBody3D" parent="Navigazione/Contenitori"]\n'
				f"transform = {tr(x + dx, 0.0, z + dz, th)}\n"
				f'script = ExtResource("{sc.res("res://world/stufa.gd", "Script")}")'
				+ (f'\nneeds_job = &"{house.stufa_lavoro}"' if house.stufa_lavoro else "")
			)
			sc.node(
				f'[node name="Forma" type="CollisionShape3D" parent="Navigazione/Contenitori/stufa_{name}"]\n'
				"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.45, 0)\n"
				f'shape = SubResource("{sid}")'
			)
		# mobili da usare col tasto E: letto, rubinetto, gabinetto (world/mobile_uso.gd)
		for k, mob in enumerate(house.mobili):
			mx, my, mz = mob["pos"]
			dx, dz = rot_y(th, mx, mz)
			w, h, d = mob["size"]
			sid = f"forma_mobile_{w:.2f}_{h:.2f}_{d:.2f}".replace(".", "_")
			if not any(f'id="{sid}"' in sub for sub in sc.subs):
				sc.subs.append(f'[sub_resource type="BoxShape3D" id="{sid}"]\nsize = Vector3({w:.3f}, {h:.3f}, {d:.3f})\n')
			mid = f"{mob['name'].lower()}_{name}" + (f"_{k}" if k else "")
			lines = [
				f'[node name="{mid}" type="StaticBody3D" parent="Navigazione/Contenitori"]',
				f"transform = {tr(x + dx, my, z + dz, th)}",
				"collision_layer = 4",  # lo strato degli oggetti: non ferma chi cammina e non entra nella navmesh
				"collision_mask = 0",
			]
			if mob.get("script"):
				# un mobile con un comportamento suo (il lettino dell'ambulatorio: world/lettino.gd)
				lines += [
					f'script = ExtResource("{sc.res(mob["script"], "Script")}")',
					f'display_name = "{mob["name"]}"',
					f'place_id = &"{name}"',
				]
			else:
				lines += [
					f'script = ExtResource("{sc.res("res://world/mobile_uso.gd", "Script")}")',
					f'display_name = "{mob["name"]}"',
					f'activity = ExtResource("{sc.res("res://data/attivita/" + mob["activity"] + ".tres", "Resource")}")',
					f'owner_id = &"{ABITANTI.get(name, "")}"',
				]
			if mob.get("alt"):
				lines.append(f'alt_activity = ExtResource("{sc.res("res://data/attivita/" + mob["alt"] + ".tres", "Resource")}")')
			sc.node("\n".join(lines))
			sc.node(
				f'[node name="Forma" type="CollisionShape3D" parent="Navigazione/Contenitori/{mid}"]\n'
				f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, {h / 2:.3f}, 0)\n"
				f'shape = SubResource("{sid}")'
			)


def muri(house) -> str:
	"""La pianta dei muri (larghezza, profondità), centrata sull'origine dell'edificio:
	"in casa" vale solo lì dentro (world/navigazione.gd → BuildingZones), non nell'orto,
	sotto la legnaia o sulla scala fuori che stanno nello stesso modello."""
	return f"metadata/muri = Vector2({house.st.width:.3f}, {house.st.depth:.3f})"


def controlla_terreno(name: str, house, x: float, z: float, th: float) -> None:
	"""Il terreno sotto un edificio deve stare sotto il pavimento (4 cm): se il versante ci
	entra ci si ferma qui, invece di trovare l'erba in salotto."""
	w, d = house.st.width / 2, house.st.depth / 2
	for i in range(9):
		for k in range(9):
			dx, dz = rot_y(th, -w + i * w / 4, -d + k * d / 4)
			if ground(x + dx, z + dz) > 0.03:
				raise ValueError(f"{name}: il terreno sale sopra il pavimento, spostalo in LAYOUT")


def main() -> None:
	sc = Scene()
	sc.subs.append('[sub_resource type="BoxShape3D" id="forma_fontana_bere"]\nsize = Vector3(3.5, 1.0, 3.5)\n')
	nav = "Navigazione"
	# --- edifici --------------------------------------------------------------
	builders = {
		"casa_ernesto": genera_case.casa_ernesto, "casa_rosa": genera_case.casa_rosa,
		"casa_don_livio": genera_case.casa_don_livio, "casa_giulia": genera_case.casa_giulia,
		"casa_ottavio": genera_case.casa_ottavio, "casa_giocatore": genera_case.casa_giocatore,
		"osteria": genera_case.osteria, "chiesa": genera_case.chiesa,
		**edifici_paese.EDIFICI,
	}
	where: dict[str, tuple[float, float, float, dict]] = {}
	houses = {}
	for name, *dove in LAYOUT:
		house = builders[name]()[0]
		houses[name] = house
		vasi_di_gerani(house)
		if len(dove) == 2:
			x, z = polar(dove[1], dove[0])
			th = face_center(x, z)
		else:
			x, z, th = dove[0], dove[1], math.radians(dove[2])
		where[name] = (x, z, th, house.punti)
		controlla_terreno(name, house, x, z, th)
		sc.instance(name, f"{nav}/Case", f"{M}{name}.glb", tr(x, 0.0, z, th), muri(house))
		if house.st.lavori:
			# i pezzi che cambiano con i lavori del giocatore, e da dove esce il fumo del camino
			sc.instance("Lavori", f"{nav}/Case/{name}", f"{M}{name}_lavori.glb", tr(0.0, 0.0, 0.0, 0.0),
				f'script = ExtResource("{sc.res("res://world/aspetto_casa.gd", "Script")}")\n'
				f"chimney = Vector3({house.st.width / 4:.3f}, {house.h_ridge + 1.05:.3f}, {-house.st.depth / 4:.3f})\n"
				f'stove_id = &"stufa_{name}"')
	bx, bz, b_th = BAITA
	houses["baita_margaro"] = builders["baita_margaro"]()[0]
	vasi_di_gerani(houses["baita_margaro"])
	where["baita_margaro"] = (bx, bz, b_th, houses["baita_margaro"].punti)
	sc.instance("baita_margaro", f"{nav}/Case", f"{M}baita_margaro.glb", tr(bx, 0.0, bz, b_th), muri(houses["baita_margaro"]))
	# le stanze di ogni edificio, nelle sue coordinate (scheda 20)
	stanze_paese.scrivi(houses, ROOT)

	def world(name: str, local: tuple[float, float, float]) -> tuple[float, float, float]:
		x, z, th, _p = where[name]
		dx, dz = rot_y(th, local[0], local[2])
		return x + dx, local[1], z + dz

	# insegne: l'osteria, il comune, il negozio, la caserma
	for building, (text, lettering, height, width, color) in INSEGNE.items():
		ix, iy, iz = where[building][3]["insegna"]
		sc.scritta("Insegna", f"{nav}/Case/{building}", (ix, iy, iz), text, lettering, height, width, color)

	# --- arredo della piazza --------------------------------------------------
	def put(kind: str, name: str, x: float, z: float, th: float = 0.0, s: float = 1.0, y: float | None = None) -> None:
		yy = ground(x, z) if y is None else y
		sc.instance(name, f"{nav}/Arredo", f"{P}{kind}.glb", tr(x, yy, z, th, s))

	for k, deg in enumerate([45, 135, 225, 315]):
		x, z = polar(4.6, deg)
		th = face_center(x, z) + math.pi
		put("panchina", f"Panchina{k + 1}", x, z, th)
		for j, dx in enumerate((-0.45, 0.45)):
			ox, oz = rot_y(th, dx, 0.0)
			sc.seat(f"Panchina{k + 1}_{j + 1}", x + ox, ground(x, z), z + oz, th, "piazzetta")
	for k, deg in enumerate([20, 95, 160, 200, 250, 340]):
		x, z = polar(10.0, deg)
		th = face_center(x, z) + math.pi
		put("lampione", f"Lampione{k + 1}", x, z, th)
		# la lanterna sporge di 0,5 m sul davanti del palo, a 3 m d'altezza
		ox, oz = rot_y(th, 0.0, 0.5)
		sc.street_light(f"LuceLampione{k + 1}", x + ox, ground(x, z) + 2.9, z + oz)
	for k, deg in enumerate([48, 228]):
		x, z = polar(11.8, deg)
		put("tiglio", f"Tiglio{k + 1}", x, z, math.radians(deg))
	for k, deg in enumerate([130, 290]):
		x, z = polar(9.6, deg)
		put("fioriera", f"Fioriera{k + 1}", x, z)
	# fioriere di vari tipi sparse per la piazza e l'abitato (stile arredo piazza)
	for k, (kind, r, deg, th) in enumerate([
		("fioriera_cassetta", 7.4, 5, 0.0), ("fioriera_tinozza", 7.2, 75, 0.0), ("fioriera_alta", 7.4, 255, 0.0), ("fioriera_tinozza", 8.8, 330, 0.0), ("fioriera_cassetta", 8.6, 105, 1.57),
	]):
		x, z = polar(r, deg)
		put(kind, f"FiorieraSparsa{k + 1}", x, z, th)
	x, z = polar(9.0, -15)
	put("bacheca", "Bacheca", x, z, face_center(x, z))
	x, z = polar(12.5, 180 + 18)
	put("carretto", "Carretto", x, z, math.radians(30))
	# qualche albero tra le case (fuori dagli edifici della 0.7)
	for k, (r, deg, kind) in enumerate([(31, 40, "larice"), (31, -57, "abete_medio"), (37, 268, "larice"), (31, 158, "abete_medio"), (38, 288, "abete_medio"), (33, 105, "larice")]):
		x, z = polar(r, deg)
		put(kind, f"Albero{k + 1}", x, z, k * 1.3, 0.8)
	# l'albero gigante: un abete bianco molto più alto di tutti gli altri, ben visibile dalla piazza
	x, z = (34.0, 36.0)
	put("abete_medio", "AlberoGigante", x, z, 0.4, 2.6)
	# i tronchi sono solidi (la chioma no): un cilindro per albero, che scala con lui;
	# come quelli della pineta (world/pineta.gd), e la navmesh ci gira attorno
	sc.subs.append('[sub_resource type="CylinderShape3D" id="forma_tronco"]\nheight = 4.0\nradius = 0.3\n')
	for name in [f"Albero{k + 1}" for k in range(6)] + ["AlberoGigante"]:
		sc.node(f'[node name="Tronco" type="StaticBody3D" parent="{nav}/Arredo/{name}"]')
		sc.node(
			f'[node name="Forma" type="CollisionShape3D" parent="{nav}/Arredo/{name}/Tronco"]\n'
			"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 2, 0)\n"
			'shape = SubResource("forma_tronco")'
		)
	# cartelli sulle due strade (world/cartelli/: il modello e le sue scritte)
	def sign(scene: str, name: str, x: float, z: float, th: float) -> None:
		sc.instance(name, f"{nav}/Arredo", f"res://world/cartelli/{scene}.tscn", tr(x, ground(x, z), z, th))

	sign("cartello_paese", "CartelloPaese", 3.4, 48.0, 0.0)
	# il segnavia a nord si legge uscendo dal paese: girato di 45° verso la strada, così
	# le frecce della miniera e del passo puntano avanti e quella del paese torna indietro
	sign("segnavia", "CartelloUscita", -3.4, -45.0, math.pi / 4)
	# fermata della corriera, rivolta verso la strada
	put("fermata", "Fermata", FERMATA[0], FERMATA[1], -math.pi / 2)  # stesso angolo della postazione "posta"
	sc.scritta("Scritta", f"{nav}/Arredo/Fermata", (0.0, 2.13, 0.075), "FERMATA", "smalto", 0.1, 0.52, "0.96, 0.96, 0.94")
	put("riparo", "RiparoBill", RIPARO[0], RIPARO[1], RIPARO[2])
	# la bacheca delle ordinanze (world/bacheca_ordinanze.gd): si legge con E
	bx, _by, bz = world("municipio", BACHECA_ORDINANZE)
	b_yaw = where["municipio"][2]
	put("bacheca", "BachecaOrdinanze", bx, bz, b_yaw)
	sc.subs.append('[sub_resource type="BoxShape3D" id="forma_bacheca"]\nsize = Vector3(1.5, 2.2, 0.5)\n')
	# tutte e due le bacheche si leggono con E: quella del municipio (ordinanze) e quella
	# della piazza (appuntamenti, chi cerca qualcosa, avvisi: sim/world/notice_board.gd)
	for board, kind in (("BachecaOrdinanze", "ordinanze"), ("Bacheca", "paese")):
		sc.node(
			f'[node name="Leggere" type="StaticBody3D" parent="{nav}/Arredo/{board}"]\n'
			"collision_layer = 4\ncollision_mask = 0\n"
			f'script = ExtResource("{sc.res("res://world/bacheca_ordinanze.gd", "Script")}")\n'
			f'kind = &"{kind}"'
		)
		sc.node(
			f'[node name="Forma" type="CollisionShape3D" parent="{nav}/Arredo/{board}/Leggere"]\n'
			"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 1.1, 0)\n"
			'shape = SubResource("forma_bacheca")'
		)
	# la corda del campanile (world/corda_campana.gd): ci si arrampica fino alla cella, e
	# lassù la campana (world/campana_chiesa.gd) si suona con E. Coordinate della chiesa.
	corda = houses["chiesa"].punti_corda
	cx, _cy, cz = corda["base"]
	top = corda["cima"]
	sc.subs.append(f'[sub_resource type="BoxShape3D" id="forma_corda"]\nsize = Vector3(0.16, {top + 1.4:.2f}, 0.16)\n')
	sc.subs.append('[sub_resource type="SphereShape3D" id="forma_campana"]\nradius = 0.32\n')
	sc.node(
		f'[node name="CordaCampana" type="StaticBody3D" parent="{nav}/Case/chiesa"]\n'
		f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {cx:.3f}, 0, {cz:.3f})\n"
		"collision_layer = 4\ncollision_mask = 0\n"
		f'script = ExtResource("{sc.res("res://world/corda_campana.gd", "Script")}")\n'
		f"top_y = {top:.2f}\nlanding_x = {corda['dentro']:.2f}"
	)
	sc.node(
		f'[node name="Forma" type="CollisionShape3D" parent="{nav}/Case/chiesa/CordaCampana"]\n'
		f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, {0.6 + (top + 1.4) / 2:.3f}, 0)\n"
		'shape = SubResource("forma_corda")'
	)
	bx, by, bz = corda["campana"]
	sc.node(
		f'[node name="Campana" type="StaticBody3D" parent="{nav}/Case/chiesa"]\n'
		f"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, {bx:.3f}, {by:.3f}, {bz:.3f})\n"
		"collision_layer = 4\ncollision_mask = 0\n"
		f'script = ExtResource("{sc.res("res://world/campana_chiesa.gd", "Script")}")'
	)
	sc.node(
		f'[node name="Forma" type="CollisionShape3D" parent="{nav}/Case/chiesa/Campana"]\n'
		'shape = SubResource("forma_campana")'
	)
	# miniera in cima ai tornanti, con l'ingresso verso chi sale
	mx, mz, m_th = MINIERA[:3]
	put("miniera", "Miniera", mx, mz, m_th, y=ground(mx, mz))
	sc.scritta("Scritta", f"{nav}/Arredo/Miniera", (1.9, 1.18, 0.835), "PERICOLO\\nDI CROLLO", "smalto", 0.085, 0.82, "0.55, 0.08, 0.06")

	# --- luoghi ---------------------------------------------------------------
	# "strada": i posti all'aperto dove Bill la fa (azione pipi_fuori, scheda 17)
	sc.place("piazzetta", 0.0, 0.0, 2.8, ["acqua", "strada"])
	for place_id, building, point, tags, o, c in LUOGHI_CASE:
		x, y, z = world(building, where[building][3][point])
		sc.place(place_id, x, y, z, tags, o, c)
	for owner, building in CASE_NPC:
		punti = where[building][3]
		home = casa_di(owner, building)
		# il punto di casa sta tra i muri (BuildingZones): il lavello, o "casa" se l'acqua è fuori
		x, y, z = world(building, punti.get("casa", punti["acqua"]))
		sc.place(home, x, y, z, ["acqua", "casa", "bagno"], owner=owner)
		x, y, z = world(building, punti["letto"])
		sc.place(f"letto_{owner}", x, y, z, ["letto"], owner=owner)
		for other, point in punti.get("letti_extra", {}).items():  # chi abita con lui (scheda 14)
			x, y, z = world(building, point)
			sc.place(f"letto_{other}", x, y, z, ["letto"], owner=other)
		if "scala_giu" in punti:  # la baita è a un piano solo
			sc.stair_link(f"Scala_{owner}", world(building, punti["scala_giu"]), world(building, punti["scala_su"]))
	# le lampade di ogni stanza (world/luci_stanze.gd) le appende il gioco dalla pianta delle stanze;
	# qui solo dove il modello ha già la sua lampada a muro: i bagni
	muro = [world(b, where[b][3]["luce_bagno"]) for b in sorted(where) if "luce_bagno" in where[b][3]]
	sc.node(
		'[node name="LuciStanze" type="Node3D" parent="."]\n'
		f'script = ExtResource("{sc.res("res://world/luci_stanze.gd", "Script")}")\n'
		"wall_lamps = Array[Vector3]([" + ", ".join(f"Vector3({x:.3f}, {y:.3f}, {z:.3f})" for x, y, z in muro) + "])"
	)
	ow = genera_case.casa_ottavio()[0].st.width
	x, y, z = world("casa_ottavio", (-ow / 2 - 3.75, 0.0, 4.8))
	sc.place("stalla", x, y, z, ["bagno"])  # c'è la latrina di Ottavio
	# pascolo delle capre di Ottavio, oltre la stalla
	x, y, z = world("casa_ottavio", (-ow / 2 - 12.0, 0.0, 2.0))
	sc.place("prato_capre", x, ground(x, z), z, [])
	sc.place("bosco", BOSCO[0], ground(*BOSCO), BOSCO[1], [])
	px, pz = PIAZZALE_MINIERA
	sc.place("miniera", px, ground(px, pz), pz, [])
	dx, dz = rot_y(m_th, 1.6, 6.5)
	# all'imbocco della miniera c'è il banco da lavoro: lì si copiano le chiavi
	sc.place("imbocco_miniera", mx + dx, ground(mx + dx, mz + dz), mz + dz, ["fabbro"])
	sc.place("fermata", FERMATA[0] - 1.0, 0.0, FERMATA[1] + 1.2, ["strada"])
	# il riparo di Bill: per la simulazione è casa sua (ci dorme, lì lo vanno a trovare),
	# ma non è un edificio (BuildingZones): passarci davanti non è entrare in casa di nessuno
	rx, rz, r_th = RIPARO
	dx, dz = rot_y(r_th, 0.3, 1.6)
	sc.place("riparo_bill", rx + dx, ground(rx + dx, rz + dz), rz + dz, ["casa", "riparo", "strada"], owner="bill")
	dx, dz = rot_y(r_th, -0.7, -0.1)
	sc.place("letto_bill", rx + dx, ground(rx + dx, rz + dz), rz + dz, ["letto", "riparo"], owner="bill")
	# il pascolo alto di Tóni, nella radura della baita oltre la latrina (N7)
	ax, az = ALPEGGIO
	sc.place("alpeggio", ax, ground(ax, az), az, [])
	# le piante di canapa dietro il recinto: lì Tóni raccoglie le cime per la pipa
	cx, cz = CANAPAIA
	sc.place("canapaia", cx, ground(cx, cz), cz, [])

	# --- porte, contenitori, luci, cantina ---------------------------------------
	porte_e_contenitori(sc, houses, where)

	# --- cascina con il pascolo ------------------------------------------------
	cx, cz, c_th = valle.CASCINA
	put("cascina", "Cascina", cx, cz, c_th)
	rx, rz = valle.RECINTO
	put("recinto_pascolo", "RecintoPascolo", rx, rz, 0.0)
	# mucche e capre sono animali vivi: world/natura.tscn (actors/animal/)
	# davanti alle arcate della stalla e dentro il pascolo
	dx, dz = rot_y(c_th, 0.0, 6.0)
	sc.place("cascina", cx + dx, ground(cx + dx, cz + dz), cz + dz, [])
	# la sella del cavallo: appoggiata sulla mangiatoia in fondo alla stalla, dentro la
	# cascina (RideRules). Senza padrone, come il resto della cascina.
	sx, sz = rot_y(c_th, -4.5, -2.4)
	sc.node("\n".join([
		f'[node name="sella_cascina" parent="Mobili" instance=ExtResource("{sc.res("res://assets/oggetti/sella.tscn")}")]',
		f"transform = {tr(cx + sx, max(ground(cx + sx, cz + sz), 0.0) + 0.72, cz + sz, c_th + 0.4)}",
	]))
	sc.place("pascolo", rx, ground(rx, rz), rz, [])

	# posti a sedere dentro gli edifici (banchi della chiesa, panche delle tavolate)
	for building, (bx, bz, th, punti) in where.items():
		for i, (sx, sy, sz, yaw, *place) in enumerate(punti.get("sedili", []) if punti else []):
			x, y, z = world(building, (sx, sy, sz))
			sc.seat(f"{building}_{i + 1}", x, y, z, th + yaw, luogo_di(building, place))

	# postazioni delle attività (cucinare, servire, carte, mungere, messa, campana)
	for building, (bx, bz, th, punti) in where.items():
		count: dict[str, int] = {}
		for kind, sx, sy, sz, yaw, *place in punti.get("postazioni", []) if punti else []:
			count[kind] = count.get(kind, 0) + 1
			x, y, z = world(building, (sx, sy, sz))
			sc.station(f"{building}_{kind}_{count[kind]}", kind, x, y, z, th + yaw, luogo_di(building, place))
	fth = -math.pi / 2
	dx, dz = rot_y(fth, FERMATA_POSTA[0], FERMATA_POSTA[2])
	px, pz = FERMATA[0] + dx, FERMATA[1] + dz
	sc.station("fermata_posta_1", "posta", px, ground(px, pz), pz, fth, "fermata")
	# la panchina sotto il tettuccio della fermata (genera_paesaggio.py: da x 0,6 a 2,4, z −0,4
	# nel modello): due posti, guardando la strada. Ci si siede Bill il pomeriggio e la notte
	for j, bx in enumerate((1.05, 1.95)):
		dx, dz = rot_y(fth, bx, -0.4)
		sc.seat(f"Fermata_{j + 1}", FERMATA[0] + dx, ground(FERMATA[0] + dx, FERMATA[1] + dz), FERMATA[1] + dz, fth + math.pi, "fermata")
	# lo sgabello da mungitura di Tóni al pascolo, con il secchio: si munge seduti (postazione
	# "mungere" del luogo alpeggio). Roba sua, che si può prendere come tutto il resto
	sx, sz = ALPEGGIO[0] + 1.2, ALPEGGIO[1] + 0.8
	for kind, ox in (("sgabello", 0.0), ("secchio", 0.45)):
		sc.node(
			f'[node name="{kind}_alpeggio" parent="Mobili" instance=ExtResource("{sc.res(_scena_oggetto(kind))}")]\n'
			f"transform = {tr(sx + ox, max(ground(sx + ox, sz), 0.0) + 0.02 - _fondo_oggetto(kind, False), sz, 0.0)}\n"
			f'owner_id = &"toni"'
		)
	sc.station("alpeggio_mungere_1", "mungere", sx, ground(sx, sz), sz, 0.0, "alpeggio")
	# il sacco a pelo (genera_paesaggio.riparo): ci si sdraia con la testa sul cuscino, verso il fondo
	dx, dz = rot_y(RIPARO[2], -0.7, -0.05)
	sc.station("riparo_letto_1", "letto", RIPARO[0] + dx, ground(RIPARO[0] + dx, RIPARO[1] + dz) + 0.05, RIPARO[1] + dz, RIPARO[2] + math.pi, "riparo_bill")

	# --- scena ------------------------------------------------------------------
	valle.export()
	trees = [sc.res(P + f"{k}.glb") for k in valle.TREE_KINDS]
	shrubs = [sc.res(P + f"arbusto_{k}.glb") for k in valle.SHRUB_KINDS]
	body = [
		'[sub_resource type="NavigationMesh" id="navmesh"]',
		"geometry_parsed_geometry_type = 1",
		"geometry_collision_mask = 4294967291",  # non lo strato 3: oggetti e porte spalancate
		"cell_size = 0.1",
		"cell_height = 0.1",
		"agent_height = 1.7",
		"agent_radius = 0.3",
		"agent_max_climb = 0.3",
		"agent_max_slope = 40.0",
		"filter_baking_aabb = AABB(-100, -10, -90, 175, 60, 175)",
		"",
		'[node name="Paese" type="Node3D"]',
		"",
		f'[node name="{nav}" type="NavigationRegion3D" parent="."]',
		'navigation_mesh = SubResource("navmesh")',
		f'script = ExtResource("{sc.res("res://world/navigazione.gd", "Script")}")',
		"",
		f'[node name="Terreno" parent="{nav}" instance=ExtResource("{sc.res(P + "terreno.glb")}")]',
		"",
		f'[node name="Fontana" parent="{nav}" instance=ExtResource("{sc.res(M + "fontana.glb")}")]',
		"",
		# alla fontana si beve (world/mobile_uso.gd): una forma più larga della vasca, sullo strato degli oggetti
		f'[node name="fontana_bere" type="StaticBody3D" parent="{nav}/Fontana"]',
		"collision_layer = 4",
		"collision_mask = 0",
		f'script = ExtResource("{sc.res("res://world/mobile_uso.gd", "Script")}")',
		'display_name = "Fontana"',
		f'activity = ExtResource("{sc.res("res://data/attivita/bere.tres", "Resource")}")',
		"",
		f'[node name="Forma" type="CollisionShape3D" parent="{nav}/Fontana/fontana_bere"]',
		"transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0.5, 0)",
		'shape = SubResource("forma_fontana_bere")',
		"",
		f'[node name="Getti" type="Node3D" parent="{nav}/Fontana"]',
		f'script = ExtResource("{sc.res("res://world/getti_fontana.gd", "Script")}")',
		"",
		f'[node name="Case" type="Node3D" parent="{nav}"]',
		"",
		f'[node name="Arredo" type="Node3D" parent="{nav}"]',
		"",
		f'[node name="Pineta" type="Node3D" parent="{nav}"]',
		f'script = ExtResource("{sc.res("res://world/pineta.gd", "Script")}")',
		"tree_scenes = Array[PackedScene]([" + ", ".join(f'ExtResource("{t}")' for t in trees) + "])",
		'layout_json = "res://data/terreno/valle.json"',
		"",
		f'[node name="Montagne" parent="." instance=ExtResource("{sc.res(P + "montagne.glb")}")]',
		"",
		# arbusti: fuori da Navigazione, senza collisioni (ci si passa attraverso)
		'[node name="Sottobosco" type="Node3D" parent="."]',
		f'script = ExtResource("{sc.res("res://world/sottobosco.gd", "Script")}")',
		"shrub_scenes = Array[PackedScene]([" + ", ".join(f'ExtResource("{t}")' for t in shrubs) + "])",
		'layout_json = "res://data/terreno/valle.json"',
		"",
		'[node name="Luoghi" type="Node3D" parent="."]',
		"",
		# le porte stanno fuori da Navigazione: la navmesh passa dalle porte anche se sono chiuse
		'[node name="Porte" type="Node3D" parent="."]',
		"",
		f'[node name="Contenitori" type="Node3D" parent="{nav}"]',
		"",
		'[node name="Luci" type="Node3D" parent="."]',
		"",
		'[node name="Scale" type="Node3D" parent="."]',
		"",
		'[node name="Sedili" type="Node3D" parent="."]',
		"",
		'[node name="Postazioni" type="Node3D" parent="."]',
		"",
		# dove la navmesh non passa: sotto le cataste, le botti e le balle, che sono oggetti
		f'[node name="Ostacoli" type="Node3D" parent="{nav}"]',
		"",
		# sedie, casse, damigiane: oggetti veri (world/items/pickup.gd), fuori da Navigazione
		'[node name="Mobili" type="Node3D" parent="."]',
		"",
		# le cose da guardare da vicino che sono indizi (world/indizio.gd, indizi_paese.py)
		'[node name="Indizi" type="Node3D" parent="."]',
		"",
	]
	# armeria (aggiunta per ultima, così le altre risorse tengono il loro numero):
	# la scena con lo script che mette armi e munizioni sui banchi
	ax, az = ARMERIA
	sc.instance("Armeria", f"{nav}/Case", "res://world/armeria.tscn", tr(ax, ground(ax, az), az, 0.0))
	sc.place("armeria", ax, ground(ax, az), az, [])
	mobili(sc, houses, where)
	fuori = {
		"riparo": (*RIPARO, {"oggetti": OGGETTI_FUORI["riparo"]}),
		"cascina": (*valle.CASCINA, {"oggetti": OGGETTI_FUORI["cascina"]}),
	}
	# le botti di Rosa davanti all'osteria: oggetti veri, pesanti, che si spostano afferrandoli
	for k, (r, deg) in enumerate([(15.2, 76), (15.7, 74), (15.0, 73)]):
		x, z = polar(r, deg)
		fuori[f"piazza_{k + 1}"] = (x, z, 0.0, {"oggetti": [("botte", 0.0, 0.0, 0.0, k, "rosa", True, True)], "ostacoli": [(-0.36, -0.36, 0.36, 0.36, 0.8)]})
	oggetti_sparsi(sc, {**where, **fuori})
	# i materiali della casa della zia (scheda 21, C2b): cataste accanto alle case, e i
	# mattoni refrattari e i tubi da stufa vecchi accanto al banco della miniera, la paglia
	# nella stalla della cascina
	materiali_sparsi(sc, houses, where)
	mx, mz, m_th = MINIERA[:3]
	cx, cz, c_th = valle.CASCINA
	spots = []
	# accanto al banco della miniera: sei mattoni in due strati, due tubi da stufa in piedi
	for c, lx, lz in ((Catasta("mattone", 6, 3, 0.23, 0.061), 3.4, 6.2), (Catasta("tubo_stufa", 2, 2, 0.15, 0.0), 3.4, 7.0)):
		dx, dz = rot_y(m_th, lx, lz)
		spots.append((c, mx + dx, mz + dz, m_th))
	# nella stalla della cascina, accanto alla mangiatoia della sella: cinque fasci, tre sotto e due sopra
	dx, dz = rot_y(c_th, -3.2, -2.6)
	spots.append((Catasta("paglia", 5, 3, 0.21, 0.19), cx + dx, cz + dz, c_th))
	materiali_luoghi(sc, spots)
	# --- gli indizi da guardare da vicino (scheda 18): la tabella è in indizi_paese.py ---
	def a_terra(x: float, z: float) -> tuple[float, float, float]:
		return (x, max(ground(x, z), 0.0), z)

	rx, rz, r_th = RIPARO
	ow = genera_case.casa_ottavio()[0].st.width
	carretto = polar(12.5, 180 + 18)
	mondo = {
		"riparo_bill": a_terra(rx + rot_y(r_th, 0.3, 1.6)[0], rz + rot_y(r_th, 0.3, 1.6)[1]),
		"letto_bill": a_terra(rx + rot_y(r_th, -0.7, -0.1)[0], rz + rot_y(r_th, -0.7, -0.1)[1]),
		"fermata": a_terra(FERMATA[0] - 1.0, FERMATA[1] + 1.2),
		"panca_fermata": a_terra(FERMATA[0] + 0.8, FERMATA[1] - 0.6),
		"stalla": world("casa_ottavio", (-ow / 2 - 3.75, 0.0, 4.8)),
		"fienile": world("casa_ottavio", (-ow / 2 - 5.5, 0.0, 1.5)),
		"canapaia": a_terra(*CANAPAIA),
		"sasso_alpeggio": a_terra(ALPEGGIO[0] - 4.0, ALPEGGIO[1] - 3.0),
		"larice_alpeggio": a_terra(ALPEGGIO[0] + 3.5, ALPEGGIO[1] - 4.5),
		"carretto": a_terra(*carretto),
	}
	indizi_paese.scrivi(sc, where, world, mondo, sc.contenitori, sc.res("res://world/indizio.gd", "Script"))
	# le piante di canapa di Tóni (fuori da Navigazione: le cime si raccolgono e ricrescono)
	for i, (cx, cz) in enumerate(CANAPA):
		sc.instance(f"Canapa{i + 1}", "Mobili", "res://world/nature/pianta_canapa.tscn", tr(cx, ground(cx, cz), cz, i * 1.3))
	# la cava dell'arena, per ultima (le risorse di prima tengono il loro numero): fuori dalla
	# Navigazione (gli abitanti non ci vanno, gli zombie dell'orda camminano dritti), con il
	# bordo di terra largo quanto lo scavo di terreno.py
	cx, cz, c_th = ARENA
	sc.instance("ArenaCava", ".", "res://world/arena_cava.tscn", tr(cx, arena_level(), cz, c_th), f"ground_half = {ARENA_COLLAR:.1f}")
	body[0:0] = sc.subs
	# l'intestazione si scrive alla fine, quando tutte le risorse esterne sono note
	head = f"[gd_scene load_steps={len(sc.ext) + len(sc.subs) + 2} format=3]\n\n" + "\n".join(sc.ext) + "\n\n"
	text = head + "\n".join(body) + "\n" + "\n".join(sc.nodes)
	OUT.write_text(text)
	print(f"{OUT.relative_to(ROOT)}: {len(sc.nodes)} nodi")
	for name, (x, z, th, _p) in where.items():
		print(f"  {name:15s} ({x:6.1f}, {z:6.1f}) guarda verso {math.degrees(th):6.1f}°")


if __name__ == "__main__":
	main()

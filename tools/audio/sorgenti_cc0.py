"""Elenco dei suoni scaricati (tutti CC0) e da dove vengono.

È l'unica fonte di verità per i suoni registrati:
- `importa_cc0.py` li scarica, li converte in OGG e scrive i crediti;
- `genera_suoni.py` NON rigenera gli id che stanno qui (altrimenti tornerebbero i .wav).

Stile: cartoon, puliti, coerenti con il low poly (scelta dell'utente, 01/12/2026).
Solo licenza CC0: si possono ridistribuire nel repository senza obblighi.
Per aggiungere un suono: una riga in SUONI, poi `python3 tools/audio/importa_cc0.py`.
"""

# Pacchetti: copia su GitHub (da qui si scarica, a commit fisso) e fonte originale (per i crediti).
PACCHETTI = {
	"kenney_impact": {
		"nome": "Impact Sounds",
		"autore": "Kenney (www.kenney.nl)",
		"licenza": "CC0 1.0",
		"originale": "https://kenney.nl/assets/impact-sounds",
		"git": "https://github.com/Boyquotes/kenney-impact-sounds-for-godot.git",
		"commit": "999dd1684873f8b020a3aa5b26e713da21688924",
		"cartella": "addons/kenney impact sounds",
	},
	"kenney_rpg": {
		"nome": "RPG Audio (50 RPG sound effects)",
		"autore": "Kenney (www.kenney.nl)",
		"licenza": "CC0 1.0",
		"originale": "https://opengameart.org/content/50-rpg-sound-effects",
		"git": "https://github.com/zuujis-cc0/opengameart-kenney-sound-effect.git",
		"commit": "675577412f226513294863c9a4ef8271f46cd7f2",
		"cartella": "50-rpg-sound-effects/RPGsounds_Kenney/OGG",
	},
	"sfx_kit": {
		"nome": "SFX Kit",
		"autore": "Wyzowl",
		"licenza": "CC0 1.0",
		"originale": "https://github.com/wyzowl/sfx-kit",
		"git": "https://github.com/wyzowl/sfx-kit.git",
		"commit": "92780e7ab0cdfb557497a988089c47f46e8c7412",
		"cartella": "sounds",
	},
	"oga": {
		"nome": "OpenGameArt CC0 (copia 1)",
		"autore": "vari autori di OpenGameArt",
		"licenza": "CC0 1.0",
		"originale": "https://opengameart.org",
		"git": "https://github.com/zuujis-cc0/opengameart-sound-effect.git",
		"commit": "ab006b44403a6a01cd85bfe149f324e6bd4c8a3f",
		"cartella": "",
	},
	"oga-3": {
		"nome": "OpenGameArt CC0 (copia 3)",
		"autore": "vari autori di OpenGameArt",
		"licenza": "CC0 1.0",
		"originale": "https://opengameart.org",
		"git": "https://github.com/zuujis-cc0/opengameart-sound-effect-3.git",
		"commit": "3b62423ed6c29b2a5e173209edb3686f8dff6c18",
		"cartella": "",
	},
	"oga-8": {
		"nome": "OpenGameArt CC0 (copia 8)",
		"autore": "vari autori di OpenGameArt",
		"licenza": "CC0 1.0",
		"originale": "https://opengameart.org",
		"git": "https://github.com/zuujis-cc0/opengameart-sound-effect-8.git",
		"commit": "f6a6985c6e6afd51e6219e77f01a789f82cc0c66",
		"cartella": "",
	},
	"oga-9": {
		"nome": "OpenGameArt CC0 (copia 9)",
		"autore": "vari autori di OpenGameArt",
		"licenza": "CC0 1.0",
		"originale": "https://opengameart.org",
		"git": "https://github.com/zuujis-cc0/opengameart-sound-effect-9.git",
		"commit": "4c8ca812745b12d1bc4322097e7869a861de629e",
		"cartella": "",
	},
	"oga-10": {
		"nome": "OpenGameArt CC0 (copia 10)",
		"autore": "vari autori di OpenGameArt",
		"licenza": "CC0 1.0",
		"originale": "https://opengameart.org",
		"git": "https://github.com/zuujis-cc0/opengameart-sound-effect-10.git",
		"commit": "4e1ae3c0e08f0be5286bda943d45a87d8ee20cb3",
		"cartella": "",
	},
}


def _serie(prefisso: str, pacchetto: str, nomi: list[str], **opz) -> list[tuple]:
	"""prefisso_1, prefisso_2, ... dai file `nomi` (varianti dello stesso suono)."""
	return [(f"{prefisso}_{i}", pacchetto, n, opz) for i, n in enumerate(nomi, 1)]


def _kenney5(base: str) -> list[str]:
	return [f"{base}_{i:03d}.ogg" for i in range(5)]


# (id nel gioco, pacchetto, file dentro la cartella del pacchetto, opzioni)
# Opzioni: "picco" (0..1, volume massimo dopo la normalizzazione), "taglia" (secondi massimi),
# "loop" (suono d'ambiente continuo: niente taglio del silenzio, loop nel .import),
# "autore" e "fonte" (per i crediti, quando il pacchetto è una raccolta di autori diversi).


def _oga(autore: str, pagina: str) -> dict:
	return {"autore": autore, "fonte": "https://opengameart.org/content/" + pagina}


_BABY = _oga("Technopeasant", "baby-animals-sounds-pack")
_UNDEAD = _oga("AntumDeluge", "undead-moans")
_TOY = _oga("JumboSizedFish", "toy-double-barrel-shotgun-sounds")
SUONI: list[tuple] = [
	# Passi: la superficie viene da SoundRules (erba, pietra, legno, ghiaia)
	*_serie("passo_erba", "kenney_impact", _kenney5("footstep_grass"), picco=0.4),
	*_serie("passo_pietra", "kenney_impact", _kenney5("footstep_concrete"), picco=0.4),
	*_serie("passo_legno", "kenney_impact", _kenney5("footstep_wood"), picco=0.45),
	# la neve di Kenney scricchiola come la ghiaia dei sentieri
	*_serie("passo_ghiaia", "kenney_impact", _kenney5("footstep_snow"), picco=0.4),
	# Corpo e oggetti
	*_serie("salto", "kenney_rpg", ["cloth1.ogg", "cloth2.ogg", "cloth3.ogg", "cloth4.ogg"], picco=0.5),
	*_serie("atterraggio", "kenney_impact", _kenney5("impact_soft_medium"), picco=0.7),
	*_serie("raccogli", "kenney_rpg", ["handleSmallLeather.ogg", "handleSmallLeather2.ogg"], picco=0.6),
	*_serie("posa", "kenney_rpg", ["dropLeather.ogg", "bookPlace1.ogg", "bookPlace2.ogg", "bookPlace3.ogg"], picco=0.6),
	# Porte, serrature, contenitori
	*_serie("porta_apri", "kenney_rpg", ["doorOpen_1.ogg", "doorOpen_2.ogg"], picco=0.6),
	*_serie("porta_chiudi", "kenney_rpg", ["doorClose_1.ogg", "doorClose_2.ogg", "doorClose_3.ogg", "doorClose_4.ogg"], picco=0.75),
	("porta_bloccata", "kenney_rpg", "metalLatch.ogg", {"picco": 0.7}),
	("chiave", "kenney_rpg", "metalClick.ogg", {"picco": 0.6}),
	# Botte e lame
	*_serie("colpo", "kenney_impact", _kenney5("impact_punch_medium"), picco=0.8),
	*_serie("fendente", "sfx_kit", ["whooshes/whoosh-fast-soft.wav", "whooshes/whoosh-fast-medium.wav"], picco=0.55),
	("fendente_machete", "sfx_kit", "whooshes/whoosh-fast-hard.wav", {"picco": 0.6}),
	("fendente_katana", "sfx_kit", "swishes-and-zips/swish-hard.wav", {"picco": 0.6}),
	("fendente_spada", "sfx_kit", "whooshes/whoosh-medium-hard.wav", {"picco": 0.65}),
	*_serie("parata", "kenney_impact", _kenney5("impact_metal_medium"), picco=0.7),
	# la parata a tempo fa "ding": si capisce al volo che è andata bene
	("parata_perfetta", "kenney_impact", "impact_bell_heavy_000.ogg", {"picco": 0.8, "taglia": 1.2}),
	*_serie("granata_rimbalzo", "kenney_impact", _kenney5("impact_metal_light"), picco=0.5),
	("a_vuoto", "kenney_rpg", "metalClick.ogg", {"picco": 0.5}),
	# Animali: versi da cartone (pacchetto "Baby Animals"), il cinghiale grugnisce
	("cane", "oga-8", "baby-animals-sounds-pack/baby-animals_0/Bark.ogg", {"picco": 0.8, **_BABY}),
	("mucca", "oga-8", "baby-animals-sounds-pack/baby-animals_0/Moo.ogg", {"picco": 0.8, **_BABY}),
	("capra", "oga-8", "baby-animals-sounds-pack/baby-animals_0/Bleat.ogg", {"picco": 0.7, **_BABY}),
	("maiale", "oga-8", "baby-animals-sounds-pack/baby-animals_0/Squeal.ogg", {"picco": 0.7, **_BABY}),
	("pecora", "oga-8", "baby-animals-sounds-pack/baby-animals_0/Baa.ogg", {"picco": 0.7, **_BABY}),
	("cavallo", "oga-8", "baby-animals-sounds-pack/baby-animals_0/Whinny.ogg", {"picco": 0.75, **_BABY}),
	("gatto", "oga-8", "baby-animals-sounds-pack/baby-animals_0/Meow.ogg", {"picco": 0.7, **_BABY}),
	("cinghiale", "oga", "boar-0/boar_0.ogg", {"picco": 0.8, **_oga("fvcalderan", "boar-0")}),
	# Zombie
	*[(f"zombie_verso_{i}", "oga-10", f"undead-moans/undead-moans/undead-{n}.ogg", {"picco": 0.75, **_UNDEAD})
		for i, n in enumerate([1, 2, 4], 1)],
	("zombie_morso", "oga-9", "zombie-noises-and-moans/zombienoises/zombienoise3.ogg",
		{"picco": 0.8, **_oga("ianzazz", "zombie-noises-and-moans")}),
	("zombie_morte", "oga-9", "zombie-noises-and-moans/zombienoises/zombienoise1.ogg",
		{"picco": 0.8, **_oga("ianzazz", "zombie-noises-and-moans")}),
	# Botti: fucile e pistola "giocattolo", esplosione corta e tonda
	("sparo_fucile", "oga-3", "toy-double-barrel-shotgun-sounds/toy-double-barrel-shotgun-right-trigger.wav", {"picco": 0.95, **_TOY}),
	("sparo_pistola", "oga-3", "toy-double-barrel-shotgun-sounds/toy-double-barrel-shotgun-left-trigger.wav", {"picco": 0.9, **_TOY}),
	("ricarica", "oga-3", "toy-double-barrel-shotgun-sounds/toy-double-barrel-shotgun-cocked.wav", {"picco": 0.55, **_TOY}),
	*_serie("esplosione", "oga-9", ["explosions-4/explosion3.ogg", "explosions-4/explosion1_0.ogg"],
		picco=0.98, taglia=2.5, **_oga("EZduzziteh", "explosions-4")),
	# Gesti di tutti i giorni
	*_serie("mangia", "oga-9", [f"7-eating-crunches/crunch_-_tito/crunch.{i}.ogg" for i in (2, 3, 5, 7)],
		picco=0.6, **_oga("StarNinjas", "7-eating-crunches")),
	("spacca_legna", "oga-3", "woodcutting/woodcutting_0.ogg", {"picco": 0.75, **_oga("fvcalderan", "woodcutting")}),
	("zappa", "oga-9", "shovel-sound/shovel_0.ogg", {"picco": 0.6, **_oga("themightyglider", "shovel-sound")}),
	# Ambiente (in loop)
	("amb_grilli", "oga-9", "crickets-ambient-noise-loopable/crickets_1.mp3",
		{"picco": 0.5, "loop": True, **_oga("Wolfgang_", "crickets-ambient-noise-loopable")}),
	("amb_uccelli", "oga-10", "ambient-bird-sounds/birds-isaiah658_0.ogg",
		{"picco": 0.6, "loop": True, **_oga("isaiah658", "ambient-bird-sounds")}),
	("amb_fiume", "oga-9", "waterflow-sound/waterflow.mp3",
		{"picco": 0.7, "loop": True, **_oga("TyberiusGames", "waterflow-sound")}),
]


def ids_coperti() -> set[str]:
	"""Gli id (senza variante) che arrivano da qui: il generatore li salta."""
	out: set[str] = set()
	for nome, *_ in SUONI:
		parti = nome.rsplit("_", 1)
		out.add(parti[0] if len(parti) == 2 and parti[1].isdigit() else nome)
	return out

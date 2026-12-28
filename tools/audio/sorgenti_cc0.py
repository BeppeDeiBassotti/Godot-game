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
	"kenney_casino": {
		"nome": "Casino Audio (54 casino sound effects)",
		"autore": "Kenney (www.kenney.nl)",
		"licenza": "CC0 1.0",
		"originale": "https://opengameart.org/content/54-casino-sound-effects-cards-dice-chips",
		"git": "https://github.com/zuujis-cc0/opengameart-kenney-sound-effect.git",
		"commit": "675577412f226513294863c9a4ef8271f46cd7f2",
		"cartella": "54-casino-sound-effects-cards-dice-chips/kenney_casino-audio/Audio",
	},
	"kenney_interfaccia": {
		"nome": "Interface Sounds",
		"autore": "Kenney (www.kenney.nl)",
		"licenza": "CC0 1.0",
		"originale": "https://opengameart.org/content/interface-sounds",
		"git": "https://github.com/zuujis-cc0/opengameart-kenney-sound-effect.git",
		"commit": "675577412f226513294863c9a4ef8271f46cd7f2",
		"cartella": "interface-sounds/kenney_interfaceSounds/Audio",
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
	"oga-6": {
		"nome": "OpenGameArt CC0 (copia 6)",
		"autore": "vari autori di OpenGameArt",
		"licenza": "CC0 1.0",
		"originale": "https://opengameart.org",
		"git": "https://github.com/zuujis-cc0/opengameart-sound-effect-6.git",
		"commit": "b76336673acf60555705512a96937609958984ed",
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
# "inizio" (da che secondo prendere il pezzo, con "taglia"), "passa_alto" (Hz: toglie i rimbombi),
# "semitoni" (più grave se negativo, e più lento), "ripeti" (secondi a cui ripetere lo stesso colpo),
# "soglia" (dB sotto il picco: tace tutto quello che è più piano, per togliere un fruscio continuo),
# "spinta" (dB: alza il corpo di un suono tutto picchi, che altrimenti si sente appena),
# "loop" (suono d'ambiente continuo: niente taglio del silenzio, loop nel .import),
# "autore" e "fonte" (per i crediti, quando il pacchetto è una raccolta di autori diversi).


def _oga(autore: str, pagina: str) -> dict:
	return {"autore": autore, "fonte": "https://opengameart.org/content/" + pagina}


_BABY = _oga("Technopeasant", "baby-animals-sounds-pack")
_UNDEAD = _oga("AntumDeluge", "undead-moans")
_TOY = _oga("JumboSizedFish", "toy-double-barrel-shotgun-sounds")
_DUCK = "rubberduck"
_OWLISH = "OwlishMedia"
_RELOAD = "2-gun-reloads/gun_reload_-_starninjas/gun_reload.2.ogg"
_BIRDS = _oga("isaiah658", "ambient-bird-sounds")
# Dove comincia e quanto dura ogni canto nella registrazione degli uccelli
_SONGS = [(24.8, 1.6), (19.1, 1.2), (7.9, 1.7), (14.95, 1.5), (21.6, 0.5)]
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
	# Botti: pistola "giocattolo" (il fucile ha un tonfo profondo generato da genera_suoni.py), esplosione corta e tonda
	("sparo_pistola", "oga-3", "toy-double-barrel-shotgun-sounds/toy-double-barrel-shotgun-left-trigger.wav", {"picco": 0.9, **_TOY}),
	("ricarica", "oga-3", "toy-double-barrel-shotgun-sounds/toy-double-barrel-shotgun-cocked.wav", {"picco": 0.55, **_TOY}),
	*_serie("esplosione", "oga-9", ["explosions-4/explosion3.ogg", "explosions-4/explosion1_0.ogg"],
		picco=0.98, taglia=2.5, **_oga("EZduzziteh", "explosions-4")),
	# Gesti di tutti i giorni
	*_serie("mangia", "oga-9", [f"7-eating-crunches/crunch_-_tito/crunch.{i}.ogg" for i in (2, 3, 5, 7)],
		picco=0.6, **_oga("StarNinjas", "7-eating-crunches")),
	("spacca_legna", "oga-3", "woodcutting/woodcutting_0.ogg", {"picco": 0.75, **_oga("fvcalderan", "woodcutting")}),
	("zappa", "oga-9", "shovel-sound/shovel_0.ogg", {"picco": 0.6, **_oga("themightyglider", "shovel-sound")}),
	("bevi_1", "oga-10", "sound-effects-pack/Owlish Media Sound Effects/Impacts/gulp1.wav",
		{"picco": 0.6, **_oga(_OWLISH, "sound-effects-pack")}),
	("bevi_2", "oga-10", "sound-effects-pack/Owlish Media Sound Effects/Impacts/gulp2.wav",
		{"picco": 0.6, **_oga(_OWLISH, "sound-effects-pack")}),
	*_serie("acqua", "oga-10", [f"100-cc0-sfx/100-CC0-SFX_0/splash_0{i}.ogg" for i in (1, 2)],
		picco=0.5, **_oga(_DUCK, "100-cc0-sfx")),
	("sciacquone", "oga-10", "100-cc0-sfx/100-CC0-SFX_0/toilet_02.ogg", {"picco": 0.6, "spinta": 7, "taglia": 4.0, **_oga(_DUCK, "100-cc0-sfx")}),
	# il tè versato nella tazza: gocce e rivolo
	("pipi", "oga-6", "teapot-sounds/pour_tea.wav",
		{"picco": 0.4, "spinta": 8, "inizio": 2.3, "taglia": 2.4, "passa_alto": 200, **_oga("liltechdude", "teapot-sounds")}),
	("mungi", "oga-10", "202-more-sound-effects/MoreSounds/Misc/Nasal_Spray.wav",
		{"picco": 0.45, "spinta": 6, "taglia": 0.3, "passa_alto": 400, **_oga(_OWLISH, "202-more-sound-effects")}),
	*_serie("pentola", "kenney_rpg", ["metalPot1.ogg", "metalPot2.ogg", "metalPot3.ogg"], picco=0.45),
	*_serie("intaglio", "kenney_rpg", ["knifeSlice.ogg", "knifeSlice2.ogg"], picco=0.4),
	*_serie("carta", "kenney_casino", ["card-slide-4.ogg", "card-place-2.ogg", "card-shove-3.ogg", "card-slide-7.ogg"],
		picco=0.4, spinta=6, passa_alto=150),
	("russa_1", "oga-10", "80-cc0-creture-sfx-2/80-CC0-creature-sfx-2/snore_02.ogg",
		{"picco": 0.5, "semitoni": -3, **_oga(_DUCK, "80-cc0-creture-sfx-2")}),
	("russa_2", "oga-10", "80-cc0-creature-sfx/80-CC0-creature-SFX_0/snore.ogg",
		{"picco": 0.5, "semitoni": -6, **_oga(_DUCK, "80-cc0-creature-sfx")}),
	*_serie("monete", "kenney_rpg", ["handleCoins.ogg", "handleCoins2.ogg"], picco=0.5, spinta=9),
	# toc toc toc: lo stesso colpo di nocche tre volte
	("bussa_1", "kenney_impact", "impact_wood_medium_002.ogg", {"picco": 0.85, "ripeti": [0.0, 0.2, 0.4]}),
	("bussa_2", "kenney_impact", "impact_wood_medium_003.ogg", {"picco": 0.85, "ripeti": [0.0, 0.18, 0.38]}),
	("campana", "kenney_impact", "impact_bell_heavy_001.ogg", {"picco": 0.9, "spinta": 5, "semitoni": -7}),
	# Grimaldello: scatti di cricchetto
	*_serie("scasso", "sfx_kit", ["mechanical/mechanical-ratchet-light.wav", "mechanical/mechanical-ratchet-heavy.wav"], picco=0.5),
	# Armi: fuochi d'artificio e botti, non registrazioni di guerra
	("sparo_ak47", "oga-9", "25-cc0-bang-firework-sfx/25-CC0-bang-sfx/shot_01.ogg", {"picco": 0.9, "spinta": 5, **_oga(_DUCK, "25-cc0-bang-firework-sfx")}),
	("sparo_fucile_cecchino", "oga-9", "25-cc0-bang-firework-sfx/25-CC0-bang-sfx/cannon_02.ogg",
		{"picco": 0.95, "spinta": 4, **_oga(_DUCK, "25-cc0-bang-firework-sfx")}),
	("sparo_lanciamissili", "oga-10", "missile-sound/missile.wav",
		{"picco": 0.9, "spinta": 3, "inizio": 0.8, "taglia": 1.6, "passa_alto": 80, **_oga("mikeask", "missile-sound")}),
	("granata_lancio", "sfx_kit", "whooshes/whoosh-medium-medium.wav", {"picco": 0.6}),
	# caricatore che esce e che entra: due pezzi della stessa ricarica
	("ricarica_fuori", "oga-9", _RELOAD, {"picco": 0.6, "spinta": 8, "inizio": 0.1, "taglia": 0.35, **_oga("StarNinjas", "2-gun-reloads")}),
	("ricarica_dentro", "oga-9", _RELOAD, {"picco": 0.7, "spinta": 6, "inizio": 0.95, "taglia": 0.35, **_oga("StarNinjas", "2-gun-reloads")}),
	("colpo_subito", "sfx_kit", "impacts/impact-heavy-hard.wav", {"picco": 0.95, "spinta": 5}),
	*_serie("fischio_proiettile", "sfx_kit", ["swishes-and-zips/zip-out-hard.wav", "swishes-and-zips/zip-out-medium.wav"], picco=0.7),
	# Uccelli sugli alberi e fusa
	*[(f"cinguettio_{i}", "oga-10", "ambient-bird-sounds/birds-isaiah658_0.ogg",
		{"picco": 0.55, "inizio": da, "taglia": dura, "spinta": 5, "passa_alto": 1000, **_BIRDS}) for i, (da, dura) in enumerate(_SONGS, 1)],
	("frullo", "oga-6", "various-sound-effects-0/snd_batwings.wav",
		{"picco": 0.6, "spinta": 7, "passa_alto": 150, **_oga("Spring Spring", "various-sound-effects-0")}),
	("fusa", "oga-9", "cat-purr-meow/cat_purrsleepy_loop.wav",
		{"picco": 0.5, "taglia": 2.6, "passa_alto": 60, **_oga("Kerzoven", "cat-purr-meow")}),
	# Il Lungo
	*_serie("lungo_ramo", "oga-10", [f"100-cc0-metal-and-wood-sfx/100-CC0-wood-metal-SFX/wood_breaking_0{i}.ogg" for i in (1, 2)],
		picco=0.7, **_oga(_DUCK, "100-cc0-metal-and-wood-sfx")),
	("lungo_respiro", "oga-10", "80-cc0-creature-sfx/80-CC0-creature-SFX_0/breath.ogg",
		{"picco": 0.6, "semitoni": -8, "ripeti": [0.0, 1.2], **_oga(_DUCK, "80-cc0-creature-sfx")}),
	("lungo_stridio", "oga-8", "evil-screech-1/evil_screech_1.ogg",
		{"picco": 0.9, "inizio": 0.3, "taglia": 1.1, **_oga("Nocturnal_Vanguard", "evil-screech-1")}),
	("lungo_sussurro", "oga-10", "creepy-incoherent-chanting/Creepychanting/chant2.wav",
		{"picco": 0.5, **_oga(_OWLISH, "creepy-incoherent-chanting")}),
	# Finestre, pulsanti e taccuino: schiocchi morbidi, più acuto chi apre e più grave chi chiude
	("ui_apri", "kenney_interfaccia", "drop_001.ogg", {"picco": 0.6, "spinta": 6}),
	("ui_chiudi", "kenney_interfaccia", "drop_003.ogg", {"picco": 0.55, "spinta": 4}),
	("ui_clic", "kenney_interfaccia", "select_002.ogg", {"picco": 0.5}),
	*_serie("pagina", "kenney_rpg", ["bookFlip2.ogg", "bookFlip3.ogg"], picco=0.4, spinta=10),
	# Stufa accesa (in loop): solo gli scoppiettii, con il silenzio in mezzo (niente fruscii continui: sembrano il mare)
	("fuoco", "oga-9", "fireplace-sound-loop/fire.wav",
		{"picco": 0.5, "spinta": 4, "soglia": -20, "loop": True, "passa_alto": 1000, **_oga("PagDev", "fireplace-sound-loop")}),
	# Ambiente (in loop)
	("amb_grilli", "oga-9", "crickets-ambient-noise-loopable/crickets_1.mp3",
		{"picco": 0.5, "loop": True, **_oga("Wolfgang_", "crickets-ambient-noise-loopable")}),
	("amb_uccelli", "oga-10", "ambient-bird-sounds/birds-isaiah658_0.ogg",
		{"picco": 0.6, "loop": True, **_oga("isaiah658", "ambient-bird-sounds")}),
	("amb_fiume", "oga-9", "waterflow-sound/waterflow.mp3",
		{"picco": 0.7, "loop": True, **_oga("TyberiusGames", "waterflow-sound")}),
]


def id_base(nome: str) -> str:
	"""L'id senza variante: "passo_erba_2" -> "passo_erba"."""
	parti = nome.rsplit("_", 1)
	return parti[0] if len(parti) == 2 and parti[1].isdigit() else nome


def ids_coperti() -> set[str]:
	"""Gli id (senza variante) che arrivano da qui: il generatore li salta."""
	return {id_base(nome) for nome, *_ in SUONI}

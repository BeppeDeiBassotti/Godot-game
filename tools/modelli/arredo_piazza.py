"""Arredo della piazza (panchina, lampione, fioriera, bacheca, carretto, botte, cartello).

Stile: low-poly a facce piene, forme tozze e un po' caricaturali (spessori generosi,
cappelli sporgenti, dettagli grossi che si leggono a 10 metri), solo colori di palette.png.
Ognuna restituisce (modello, collisione) come le altre funzioni di genera_paesaggio.py.
Le misure d'ingombro (larghezza della panchina, posto della lanterna, quote del cartello)
sono rimaste quelle di prima: la scena paese.tscn e le luci dipendono da quelle.
"""
from __future__ import annotations

import math
import random

from lowpoly import Mesh, by_normal


def panchina() -> tuple[Mesh, Mesh]:
	"""Panchina da piazza di montagna: piedritti di pietra tozzi con muschio, assi spesse
	di due legni alternati, schienale inclinato con le teste dei montanti, braccioli a riccio."""
	m, c = Mesh(), Mesh()
	for x in (-0.78, 0.78):
		# piedritto: zoccolo largo, corpo che si stringe, cappello sporgente
		m.box((x - 0.14, 0, -0.3), (x + 0.14, 0.1, 0.3), "pietra_scura")
		m.box((x - 0.1, 0.1, -0.25), (x + 0.1, 0.4, 0.25), "pietra")
		m.box((x - 0.13, 0.4, -0.29), (x + 0.13, 0.47, 0.29), "pietra_chiara")
		m.box((x - 0.115, 0.05, 0.1), (x + 0.115, 0.17, 0.26), "muschio")  # muschio all'angolo
		# bracciolo: montante tornito e piano con la testa tonda davanti
		m.box((x - 0.045, 0.47, -0.2), (x + 0.045, 0.7, -0.12), "legno_scuro")
		m.box((x - 0.07, 0.7, -0.27), (x + 0.07, 0.76, 0.22), "legno_scuro")
		m.prism_y((x, 0, -0.27), 0.09, 6, 0.7, 0.8, "legno_scuro")
	# sedile: cinque assi grosse con un po' di gioco, due toni
	for i in range(5):
		z = -0.24 + i * 0.105
		m.box((-0.99, 0.47, z), (0.99, 0.53, z + 0.095), "legno" if i % 2 == 0 else "legno_chiaro")
	# traversa sotto il sedile e bulloni di ferro sul davanti
	m.box((-0.78, 0.41, -0.18), (0.78, 0.47, -0.12), "legno_scuro")
	for x in (-0.7, 0.7):
		m.prism_y((x, 0, -0.245), 0.02, 5, 0.53, 0.545, "ferro")
	# schienale: quattro assi larghe inclinate + due montanti che sporgono col cappello
	for i in range(4):
		y = 0.6 + i * 0.15
		dz = 0.26 + (y - 0.5) * 0.28
		m.box((-0.99, y, dz), (0.99, y + 0.13, dz + 0.05), "legno" if i % 2 == 0 else "legno_chiaro")
	for x in (-0.68, 0.0, 0.68):
		m.obox((x, 0.9, 0.34), (1, 0, 0), (0, 1, 0.28), 0.08, 0.95, 0.07, "legno_scuro")
	for x in (-0.68, 0.68):
		m.box((x - 0.06, 1.4, 0.4), (x + 0.06, 1.46, 0.5), "legno_scuro")  # testa del montante
	c.box((-0.99, 0, -0.3), (0.99, 0.5, 0.36), "pietra")
	return m, c


def lampione() -> tuple[Mesh, Mesh]:
	"""Lampione di ferro battuto: base a gradini con fasce d'ottone, fusto che si assottiglia,
	braccio con riccio e un cestello di gerani appeso, lanterna a sei vetri con cappello a cuspide.
	La lanterna resta a 0,5 m davanti al palo, a 2,9–3,08 m (la luce è messa lì da genera_paese.py)."""
	m, c = Mesh(), Mesh()
	m.frustum((0, 0, 0), 0.24, 0.2, 0.0, 0.1, 8, "pietra_scura")
	m.frustum((0, 0, 0), 0.19, 0.12, 0.1, 0.42, 8, "ferro")
	m.frustum((0, 0, 0), 0.15, 0.15, 0.42, 0.47, 8, "ottone")
	m.frustum((0, 0, 0), 0.075, 0.045, 0.47, 3.2, 8, "ferro")
	for y, r in ((0.9, 0.09), (1.55, 0.075), (2.4, 0.07)):
		m.frustum((0, 0, 0), r, r, y, y + 0.06, 8, "ottone")
	# braccio ricurvo: tre pezzi che salgono e vanno in avanti, più un riccio sotto
	m.obox((0, 3.12, 0.12), (0, 0, 1), (0, 1, 0), 0.3, 0.07, 0.06, "ferro")
	m.obox((0, 3.14, 0.36), (0, 0, 1), (0, 1, -0.2), 0.3, 0.06, 0.05, "ferro")
	m.obox((0, 2.86, 0.16), (0, 0, 1), (0, 1, 0), 0.26, 0.05, 0.04, "ferro")
	m.obox((0, 2.97, 0.28), (0, 0, 1), (0, 1, 0.9), 0.2, 0.05, 0.04, "ferro")
	m.prism_y((0, 0, 0.5), 0.02, 4, 3.08, 3.2, "ferro")  # gancio della lanterna
	# lanterna a sei lati: piatto, vetri chiari, montanti, tetto a cuspide, pomello
	m.frustum((0, 0, 0.5), 0.115, 0.13, 2.84, 2.9, 6, "ferro")
	m.frustum((0, 0, 0.5), 0.1, 0.135, 2.9, 3.06, 6, "vetro_lume")
	for i in range(6):
		a = math.tau * i / 6
		m.prism_y((math.cos(a) * 0.13, 0, 0.5 + math.sin(a) * 0.13), 0.012, 4, 2.9, 3.06, "ferro")
	m.frustum((0, 0, 0.5), 0.17, 0.12, 3.06, 3.12, 6, "ferro")
	m.frustum((0, 0, 0.5), 0.12, 0.0, 3.12, 3.3, 6, "ferro")
	m.prism_y((0, 0, 0.5), 0.025, 6, 3.3, 3.34, "ottone")
	# cestello di gerani appeso al fusto (dalla parte del braccio, alto 2,1 m)
	m.frustum((0, 0, -0.2), 0.14, 0.1, 1.95, 2.12, 7, "rame")
	m.frustum((0, 0, -0.2), 0.15, 0.15, 2.12, 2.15, 7, "ruggine")
	m.obox((0, 2.1, -0.11), (0, 0, 1), (0, 1, 0), 0.14, 0.05, 0.03, "ferro")
	rng = random.Random(3)
	for _ in range(6):
		a, r = rng.random() * math.tau, rng.random() * 0.1
		m.frustum((math.cos(a) * r, 0, -0.2 + math.sin(a) * r), 0.07, 0.0, 2.14, 2.27, 5, "edera")
		m.frustum((math.cos(a) * r * 0.8, 0, -0.2 + math.sin(a) * r * 0.8), 0.05, 0.0, 2.24, 2.33, 5, "geranio" if rng.random() < 0.7 else "giallo")
	c.box((-0.14, 0, -0.14), (0.14, 3.2, 0.14), "ferro")
	return m, c


def fioriera() -> tuple[Mesh, Mesh]:
	"""Vaso di pietra a otto lati con bordo sporgente e un cespuglio bombato di gerani."""
	m, c = Mesh(), Mesh()
	m.frustum((0, 0, 0), 0.5, 0.58, 0.0, 0.12, 8, "pietra_scura")
	m.frustum((0, 0, 0), 0.43, 0.54, 0.12, 0.46, 8, "pietra_chiara")
	m.frustum((0, 0, 0), 0.56, 0.56, 0.46, 0.56, 8, "pietra")
	m.frustum((0, 0, 0), 0.5, 0.5, 0.56, 0.58, 8, "terra")
	m.frustum((0, 0, 0), 0.5, 0.52, 0.24, 0.28, 8, "muschio")
	rng = random.Random(5)
	# fogliame: una cupola bassa di edera, poi grappoli di fiori a pallone
	m.lathe([(0.0, 0.0), (0.38, 0.0), (0.46, 0.18), (0.34, 0.34), (0.0, 0.42)], 7, "edera", center=(0, 0.56, 0))
	for _ in range(11):
		a, r = rng.random() * math.tau, 0.08 + rng.random() * 0.3
		x, z = math.cos(a) * r, math.sin(a) * r
		y = 0.86 + (0.3 - r) * 0.35
		col = "geranio" if rng.random() < 0.6 else ("giallo" if rng.random() < 0.6 else "bianco")
		m.lathe([(0.0, -0.09), (0.09, -0.02), (0.07, 0.07), (0.0, 0.1)], 5, col, center=(x, y, z))
	c.prism_y((0, 0, 0), 0.58, 8, 0.0, 0.58, "pietra")
	return m, c


def bacheca() -> tuple[Mesh, Mesh]:
	"""Bacheca degli avvisi: due montanti con cappello, tettuccio di piode sporgente con gronda
	di legno, pannello di sughero con cornice, avvisi appuntati con le puntine e un nastro rosso."""
	m, c = Mesh(), Mesh()
	for x in (-0.68, 0.68):
		m.box((x - 0.07, 0, -0.07), (x + 0.07, 2.2, 0.07), "legno_scuro")
		m.box((x - 0.1, 0, -0.1), (x + 0.1, 0.12, 0.1), "pietra")  # piede di pietra
	# cornice e sughero
	m.box((-0.64, 0.82, -0.05), (0.64, 1.96, 0.04), "legno")
	m.box((-0.56, 0.9, 0.04), (0.56, 1.88, 0.05), "cartone")
	# tettuccio a due falde con gronda
	m.extrude([(-0.9, 2.08, -0.4), (0.9, 2.08, -0.4), (0.9, 2.38, 0.0), (-0.9, 2.38, 0.0)], (0, 0.06, 0), "piode_scura")
	m.extrude([(-0.9, 2.38, 0.0), (0.9, 2.38, 0.0), (0.9, 2.08, 0.4), (-0.9, 2.08, 0.4)], (0, 0.06, 0), "piode_scura")
	m.box((-0.92, 2.04, -0.42), (0.92, 2.1, -0.36), "legno_scuro")
	m.box((-0.92, 2.04, 0.36), (0.92, 2.1, 0.42), "legno_scuro")
	m.box((-0.06, 2.38, -0.02), (0.06, 2.45, 0.02), "legno_scuro")  # colmo
	# panchina-mensola sotto il pannello (per posare una cosa)
	m.box((-0.64, 0.78, -0.05), (0.64, 0.82, 0.12), "legno_scuro")
	# avvisi
	for (x, y, w, h, col) in [(-0.34, 1.56, 0.34, 0.44, "bianco"), (0.04, 1.66, 0.26, 0.24, "intonaco_ocra"), (0.32, 1.4, 0.3, 0.42, "bianco"), (-0.16, 1.12, 0.38, 0.26, "azzurro"), (0.18, 1.1, 0.2, 0.2, "crema")]:
		m.box((x - w / 2, y - h / 2, 0.05), (x + w / 2, y + h / 2, 0.056), col)
		m.box((x - 0.012, y + h / 2 - 0.05, 0.056), (x + 0.012, y + h / 2 - 0.026, 0.066), "geranio")  # puntina
	m.box((-0.5, 1.2, 0.056), (-0.5 + 0.1, 1.5, 0.062), "geranio")  # nastro rosso
	c.box((-0.78, 0, -0.1), (0.78, 2.2, 0.1), "legno")
	return m, c


def carretto() -> tuple[Mesh, Mesh]:
	"""Carretto di legno con le sponde ad assi, ruote grosse a otto raggi, stanghe e un cumulo di fieno."""
	m, c = Mesh(), Mesh()
	m.box((-0.62, 0.45, -0.92), (0.62, 0.54, 0.92), "legno")
	for sx in (-1, 1):
		for k in range(3):
			y = 0.54 + k * 0.12
			m.box((sx * 0.62 - 0.04, y, -0.92), (sx * 0.62 + 0.04, y + 0.1, 0.92), "legno_chiaro" if k % 2 else "legno_vecchio")
		for z in (-0.9, 0, 0.9):
			m.box((sx * 0.62 - 0.06, 0.5, z - 0.04), (sx * 0.62 + 0.06, 0.92, z + 0.04), "legno_scuro")
	for sz in (-1, 1):
		for k in range(3):
			y = 0.54 + k * 0.12
			m.box((-0.62, y, sz * 0.92 - 0.04), (0.62, y + 0.1, sz * 0.92 + 0.04), "legno_chiaro" if k % 2 == 0 else "legno_vecchio")
	m.box((-0.05, 0.4, -0.5), (0.05, 0.46, 0.5), "ferro")  # asse
	for sx in (-1, 1):
		tmp = Mesh()
		tmp.frustum((0, 0, 0), 0.5, 0.5, -0.06, 0.06, 12, "ferro")
		tmp.frustum((0, 0, 0), 0.47, 0.47, -0.04, 0.04, 12, "legno")
		for pts, name in tmp.faces:
			m.faces.append(([(sx * 0.74 + p[1], 0.5 + p[0], p[2]) for p in pts], name))
		for i in range(4):
			ang = i * math.pi / 4 + 0.2
			m.obox((sx * 0.74, 0.5, 0.0), (0, 0, 1), (0, math.cos(ang), math.sin(ang)), 0.06, 0.92, 0.05, "legno_scuro")
		m.box((sx * 0.74 - 0.09, 0.4, -0.09), (sx * 0.74 + 0.09, 0.6, 0.09), "ferro")
	for sx in (-0.34, 0.34):
		m.box((sx - 0.04, 0.4, 0.9), (sx + 0.04, 0.5, 2.1), "legno_vecchio")
	m.box((-0.34, 0.4, 2.0), (0.34, 0.46, 2.08), "legno_vecchio")  # traversa delle stanghe
	m.lathe([(0.0, 0.0), (0.5, 0.0), (0.56, 0.12), (0.4, 0.3), (0.0, 0.38)], 7, "fieno", center=(0, 0.54, -0.2))
	m.box((-0.2, 0.74, -0.45), (0.0, 0.8, 0.1), "paglia")
	c.box((-0.8, 0, -0.95), (0.8, 0.95, 0.95), "legno")
	return m, c


def botte() -> tuple[Mesh, Mesh]:
	"""Botte panciuta con quattro cerchi di ferro, fondo di legno scuro e il cannello di ottone."""
	m, c = Mesh(), Mesh()
	m.lathe([(0.26, 0.0), (0.34, 0.14), (0.39, 0.38), (0.34, 0.62), (0.26, 0.76)], 10, by_normal("legno_chiaro", "legno"))
	for y, r in ((0.07, 0.3), (0.26, 0.375), (0.5, 0.375), (0.68, 0.3)):
		m.frustum((0, 0, 0), r, r, y, y + 0.045, 10, "ferro")
	m.frustum((0, 0, 0), 0.26, 0.26, 0.76, 0.79, 10, "legno_scuro")
	m.prism_y((0, 0, 0), 0.07, 6, 0.79, 0.81, "legno_chiaro")  # tappo
	m.obox((0, 0.3, 0.4), (1, 0, 0), (0, 1, 0), 0.07, 0.07, 0.16, "ottone")  # cannello
	m.obox((0, 0.27, 0.49), (1, 0, 0), (0, 1, 0), 0.05, 0.1, 0.04, "ottone")
	c.prism_y((0, 0, 0), 0.38, 8, 0.0, 0.79, "legno")
	return m, c


def cartello() -> tuple[Mesh, Mesh]:
	"""Cartello d'ingresso del paese: tavola bianca con cornice di legno e cappello a falde,
	pali di legno scuro con la punta a cappello e due pietre al piede.

	La tavola resta a 1,5–2,1 m e la scritta (Label3D della scena) sta davanti, a z = 0,04.
	I pali stanno dietro la tavola, così non coprono il testo."""
	m, c = Mesh(), Mesh()
	for x in (-0.58, 0.58):
		m.box((x - 0.06, 0, -0.14), (x + 0.06, 2.12, -0.02), "legno_scuro")
		m.frustum((x, 0, -0.08), 0.1, 0.0, 2.12, 2.3, 4, "legno_scuro", rot=math.pi / 4)  # punta
		m.box((x - 0.12, 0, -0.2), (x + 0.12, 0.16, 0.04), "pietra")  # sasso al piede
		m.box((x - 0.09, 0.16, -0.17), (x + 0.09, 0.2, 0.01), "muschio")
	m.box((-0.8, 1.46, -0.03), (0.8, 2.14, 0.0), "legno")
	m.box((-0.74, 1.52, 0.0), (0.74, 2.08, 0.02), "legno_scuro")
	m.box((-0.7, 1.56, 0.02), (0.7, 2.04, 0.03), "bianco")
	m.box((-0.86, 2.14, -0.06), (0.86, 2.2, 0.08), "legno_scuro")  # cappello di legno
	c.box((-0.7, 0, -0.2), (0.7, 2.2, 0.03), "legno")
	return m, c


def fioriera_cassetta() -> tuple[Mesh, Mesh]:
	"""Cassetta di legno lunga su due ceppi, con gerani rossi e rosa che ricadono davanti."""
	m, c = Mesh(), Mesh()
	for x in (-0.55, 0.55):
		m.box((x - 0.09, 0, -0.2), (x + 0.09, 0.14, 0.2), "legno_scuro")
	for k in range(3):
		y = 0.14 + k * 0.12
		m.box((-0.8, y, -0.27), (0.8, y + 0.11, -0.22), "legno" if k % 2 == 0 else "legno_chiaro")
		m.box((-0.8, y, 0.22), (0.8, y + 0.11, 0.27), "legno" if k % 2 == 0 else "legno_chiaro")
	for x in (-0.8, 0.8):
		m.box((x - 0.03, 0.14, -0.27), (x + 0.03, 0.5, 0.27), "legno_scuro")
	m.box((-0.78, 0.4, -0.22), (0.78, 0.46, 0.22), "terra")
	rng = random.Random(11)
	for i in range(7):
		x = -0.66 + i * 0.22
		m.lathe([(0.0, 0.0), (0.14, 0.04), (0.15, 0.16), (0.0, 0.24)], 5, "edera", center=(x, 0.44, rng.uniform(-0.08, 0.08)))
		m.lathe([(0.0, -0.07), (0.1, -0.02), (0.08, 0.06), (0.0, 0.09)], 5, "geranio" if i % 2 == 0 else "intonaco_rosa", center=(x + rng.uniform(-0.04, 0.04), 0.78, rng.uniform(-0.08, 0.08)))
	c.box((-0.8, 0, -0.27), (0.8, 0.5, 0.27), "legno")
	return m, c


def fioriera_tinozza() -> tuple[Mesh, Mesh]:
	"""Mezza botte con i cerchi di ferro e un cespuglio di fiori gialli e bianchi (margherite)."""
	m, c = Mesh(), Mesh()
	m.lathe([(0.34, 0.0), (0.42, 0.14), (0.45, 0.34), (0.4, 0.5)], 10, by_normal("legno_chiaro", "legno"))
	for y, r in ((0.06, 0.37), (0.4, 0.44)):
		m.frustum((0, 0, 0), r, r, y, y + 0.04, 10, "ferro")
	m.frustum((0, 0, 0), 0.4, 0.4, 0.5, 0.52, 10, "terra")
	m.lathe([(0.0, 0.0), (0.36, 0.0), (0.4, 0.16), (0.28, 0.3), (0.0, 0.34)], 7, "verde_foglia", center=(0, 0.52, 0))
	rng = random.Random(13)
	for i in range(9):
		a, r = rng.random() * math.tau, 0.05 + rng.random() * 0.28
		m.lathe([(0.0, -0.06), (0.07, -0.01), (0.05, 0.05), (0.0, 0.07)], 5, "giallo" if i % 3 else "bianco", center=(math.cos(a) * r, 0.86 + (0.3 - r) * 0.2, math.sin(a) * r))
	c.prism_y((0, 0, 0), 0.44, 8, 0.0, 0.55, "legno")
	return m, c


def fioriera_aiuola() -> tuple[Mesh, Mesh]:
	"""Aiuola rialzata con un bordo di sassi, un cipresso-abetino al centro e fiori viola e arancio."""
	m, c = Mesh(), Mesh()
	rng = random.Random(17)
	n = 10
	for i in range(n):
		a = math.tau * i / n
		m.prism_y((math.cos(a) * 0.95, 0, math.sin(a) * 0.95), 0.22 + rng.random() * 0.06, 5, 0.0, 0.2 + rng.random() * 0.08, "pietra" if i % 2 else "pietra_chiara", rot=a)
	m.frustum((0, 0, 0), 0.88, 0.8, 0.0, 0.22, 10, "terra")
	m.frustum((0, 0, 0), 0.8, 0.8, 0.22, 0.24, 10, "erba")
	m.frustum((0, 0, 0), 0.1, 0.08, 0.24, 0.4, 6, "corteccia")
	m.frustum((0, 0, 0), 0.4, 0.0, 0.34, 1.0, 6, "abete")
	m.frustum((0, 0, 0), 0.3, 0.0, 0.8, 1.35, 6, "abete_chiaro")
	for i in range(14):
		a, r = rng.random() * math.tau, 0.4 + rng.random() * 0.35
		col = ("uva", "zucca", "giallo", "geranio")[i % 4]
		m.lathe([(0.0, -0.05), (0.07, 0.0), (0.0, 0.1)], 5, col, center=(math.cos(a) * r, 0.34, math.sin(a) * r))
	c.prism_y((0, 0, 0), 1.1, 8, 0.0, 0.3, "pietra")
	return m, c


def fioriera_alta() -> tuple[Mesh, Mesh]:
	"""Vaso alto su piedistallo, con l'edera che ricade e fiori bianchi: da mettere accanto alle porte."""
	m, c = Mesh(), Mesh()
	m.box((-0.3, 0, -0.3), (0.3, 0.12, 0.3), "pietra_scura")
	m.box((-0.22, 0.12, -0.22), (0.22, 0.62, 0.22), "pietra_chiara")
	m.box((-0.28, 0.62, -0.28), (0.28, 0.7, 0.28), "pietra")
	m.lathe([(0.2, 0.7), (0.3, 0.84), (0.34, 1.02), (0.4, 1.12)], 8, "cotto")
	m.frustum((0, 0, 0), 0.4, 0.4, 1.12, 1.16, 8, "ruggine")
	m.frustum((0, 0, 0), 0.36, 0.36, 1.16, 1.18, 8, "terra")
	m.lathe([(0.0, 0.0), (0.34, 0.0), (0.4, 0.18), (0.22, 0.34), (0.0, 0.38)], 7, "edera", center=(0, 1.18, 0))
	for sx, sz in ((0.34, 0.0), (-0.3, 0.2), (0.0, -0.34)):
		m.frustum((sx, 0, sz), 0.07, 0.03, 0.78, 1.14, 4, "edera")  # festoni che pendono
	rng = random.Random(19)
	for i in range(7):
		a, r = rng.random() * math.tau, rng.random() * 0.25
		m.lathe([(0.0, -0.06), (0.08, -0.01), (0.06, 0.06), (0.0, 0.08)], 5, "bianco" if i % 2 else "intonaco_rosa", center=(math.cos(a) * r, 1.6 - r * 0.3, math.sin(a) * r))
	c.box((-0.3, 0, -0.3), (0.3, 1.18, 0.3), "pietra")
	return m, c

"""Genera l'armeria: un capanno di legno e pietra con banchi e rastrelliere.

Uso (dalla cartella del progetto):
    python3 tools/modelli/genera_armeria.py

Crea assets/modelli/armeria/armeria.glb con il modello e la collisione (nodo
"Collisione-colonly"). Coordinate locali: origine al centro del pavimento, la porta
guarda verso -X. I punti dove appoggiare armi e munizioni stanno in world/armeria.gd
(BANCHI): se sposti i banchi qui, aggiornali anche là. La mette nel paese
genera_paese.py (ARMERIA), sotto la Navigazione: gli NPC ci girano attorno.
"""
from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))

from lowpoly import Mesh, by_normal, save_glb  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "assets" / "modelli" / "armeria"

# Misure (metri)
LX, LZ = 8.0, 6.0      # pianta esterna
H = 3.0                # altezza dei muri
T = 0.25               # spessore dei muri
DOOR_W, DOOR_H = 1.4, 2.3
TABLE_H = 0.9


def muri(m: Mesh, c: Mesh) -> None:
	x0, x1, z0, z1 = -LX / 2, LX / 2, -LZ / 2, LZ / 2
	def wall(mn, mx) -> None:
		"""Zoccolo di pietra e sopra assi vecchie; nella collisione un blocco solo."""
		m.box(mn, (mx[0], min(mx[1], 0.9), mx[2]), "pietra")
		m.box((mn[0], max(mn[1], 0.9), mn[2]), mx, "legno_vecchio")
		c.box(mn, mx, "pietra")

	wall((x0, 0, z0), (x1, H, z0 + T))           # nord
	wall((x0, 0, z1 - T), (x1, H, z1))           # sud
	wall((x1 - T, 0, z0), (x1, H, z1))           # fondo
	# davanti (-X) con la porta in mezzo
	wall((x0, 0, z0), (x0 + T, H, -DOOR_W / 2))
	wall((x0, 0, DOOR_W / 2), (x0 + T, H, z1))
	wall((x0, DOOR_H, -DOOR_W / 2), (x0 + T, H, DOOR_W / 2))
	# pavimento di assi
	m.box((x0 + T, 0.0, z0 + T), (x1 - T, 0.05, z1 - T), "legno")
	c.box((x0, -0.2, z0), (x1, 0.05, z1), "legno")
	# stipiti e architrave
	for z in (-DOOR_W / 2 - 0.08, DOOR_W / 2):
		m.box((x0 - 0.04, 0, z), (x0 + T + 0.02, DOOR_H, z + 0.08), "trave")
	m.box((x0 - 0.04, DOOR_H, -DOOR_W / 2 - 0.08), (x0 + T + 0.02, DOOR_H + 0.12, DOOR_W / 2 + 0.08), "trave")
	# travi d'angolo
	for x, z in ((x0, z0), (x0, z1 - 0.2), (x1 - 0.2, z0), (x1 - 0.2, z1 - 0.2)):
		m.box((x - 0.02, 0, z - 0.02), (x + 0.22, H, z + 0.22), "trave")
	# finestrelle con le sbarre sui lati lunghi
	for z_face, sign in ((z0, -1), (z1, 1)):
		for x in (-1.5, 1.8):
			zf = z_face - sign * 0.02
			m.box((x - 0.45, 1.6, zf - 0.03 if sign < 0 else zf), (x + 0.45, 2.3, zf + 0.03 if sign > 0 else zf), "vetro_lume")
			for k in range(4):
				bx = x - 0.33 + k * 0.22
				m.box((bx - 0.015, 1.6, zf - 0.05), (bx + 0.015, 2.3, zf + 0.05), "ferro")


def tetto(m: Mesh, c: Mesh) -> None:
	over = 0.4
	x0, x1, z0, z1 = -LX / 2 - over, LX / 2 + over, -LZ / 2 - over, LZ / 2 + over
	ridge = H + 1.4
	for zs, ze in ((z0, 0.0), (0.0, z1)):
		y_s = H - 0.1
		poly = [(x0, y_s, zs), (x1, y_s, zs), (x1, ridge, ze), (x0, ridge, ze)] if zs < 0 else \
			[(x0, ridge, zs), (x1, ridge, zs), (x1, y_s, ze), (x0, y_s, ze)]
		m.extrude(poly, (0, 0.12, 0), by_normal("piode", "legno_scuro"))
	# timpani
	for x in (-LX / 2, LX / 2 - T):
		m.extrude([(x, H, -LZ / 2), (x, H, LZ / 2), (x, ridge - 0.05, 0.0)], (T, 0, 0), "legno_vecchio")
	c.box((-LX / 2, H - 0.05, -LZ / 2), (LX / 2, H + 0.1, LZ / 2), "legno")  # soffitto: "al chiuso"
	# insegna sopra la porta: tavola gialla
	sx = -LX / 2 - 0.08
	m.box((sx - 0.04, DOOR_H + 0.2, -1.1), (sx, DOOR_H + 0.62, 1.1), "giallo")
	m.box((sx - 0.05, DOOR_H + 0.18, -1.12), (sx - 0.04, DOOR_H + 0.64, -1.08), "trave")
	m.box((sx - 0.05, DOOR_H + 0.18, 1.08), (sx - 0.04, DOOR_H + 0.64, 1.12), "trave")
	# la scritta "ARMERIA" è un Label3D in world/armeria.tscn


def banco(m: Mesh, c: Mesh, xa: float, xb: float, za: float, zb: float) -> None:
	m.box((xa, TABLE_H - 0.06, za), (xb, TABLE_H, zb), "legno_chiaro")
	for x in (xa + 0.05, xb - 0.12):
		for z in (za + 0.05, zb - 0.12):
			m.box((x, 0, z), (x + 0.07, TABLE_H - 0.06, z + 0.07), "legno_scuro")
	m.box((xa + 0.1, 0.25, za + 0.1), (xb - 0.1, 0.29, zb - 0.1), "legno")  # ripiano basso
	c.box((xa, 0, za), (xb, TABLE_H, zb), "legno")


def rastrelliera(m: Mesh, x: float, z0: float, z1: float) -> None:
	"""Sul muro di fondo: assi con i pioli (decorazione: le armi vere stanno sui banchi)."""
	m.box((x - 0.06, 1.2, z0), (x, 1.32, z1), "legno_scuro")
	m.box((x - 0.06, 2.1, z0), (x, 2.22, z1), "legno_scuro")
	k = z0 + 0.3
	while k < z1 - 0.2:
		m.box((x - 0.2, 1.3, k - 0.02), (x, 1.34, k + 0.02), "ferro")
		m.box((x - 0.2, 2.2, k - 0.02), (x, 2.24, k + 0.02), "ferro")
		k += 0.45


def casse(m: Mesh, c: Mesh) -> None:
	"""Casse di munizioni e un bidone in un angolo, per riempire."""
	for x, z, s, col in ((2.9, -2.3, 0.6, "verde_scuri"), (2.9, -1.65, 0.6, "verde_scuri"), (2.95, -2.0, 0.5, "verde_scuri")):
		y = 0.0 if s == 0.6 else 0.6
		m.box((x - s / 2, y, z - s / 2 * 0.9), (x + s / 2, y + s * 0.95, z + s / 2 * 0.9), col)
		m.box((x - s / 2 - 0.01, y + s * 0.4, z - s / 2 * 0.9 - 0.01), (x + s / 2 + 0.01, y + s * 0.5, z + s / 2 * 0.9 + 0.01), "giallo")
	c.box((2.6, 0, -2.6), (3.2, 1.2, -1.35), "legno")
	m.frustum((2.9, 0, 2.3), 0.3, 0.3, 0.0, 0.9, 8, "rosso_scuri")
	m.frustum((2.9, 0, 2.3), 0.31, 0.31, 0.3, 0.34, 8, "ferro")
	c.box((2.6, 0, 2.0), (3.2, 0.9, 2.6), "ferro")


def armeria() -> tuple[Mesh, Mesh]:
	m, c = Mesh(), Mesh()
	muri(m, c)
	tetto(m, c)
	# banchi: lungo il muro nord (armi da fuoco), lungo il muro sud (lame) e il bancone in fondo
	banco(m, c, -2.6, 2.2, -LZ / 2 + T + 0.05, -LZ / 2 + T + 0.95)
	banco(m, c, -2.6, 2.2, LZ / 2 - T - 0.95, LZ / 2 - T - 0.05)
	banco(m, c, 2.4, 3.3, -1.1, 1.1)
	rastrelliera(m, LX / 2 - T, -1.2, 1.2)
	casse(m, c)
	# lampada appesa
	m.box((-0.01, 2.6, -0.01), (0.01, H, 0.01), "ferro")
	m.frustum((0, 0, 0), 0.25, 0.08, 2.45, 2.6, 8, "ferro")
	m.frustum((0, 0, 0), 0.08, 0.08, 2.4, 2.45, 8, "vetro_lume")
	return m, c


def main() -> None:
	OUT.mkdir(parents=True, exist_ok=True)
	m, c = armeria()
	save_glb(OUT / "armeria.glb", [("Modello", m, True), ("Collisione-colonly", c, False)], "../palette.png")
	print(f"armeria: {m.triangle_count()} triangoli")


if __name__ == "__main__":
	main()

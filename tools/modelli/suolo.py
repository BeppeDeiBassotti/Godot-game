"""Il suolo attorno al paese: triangoli piccoli e irregolari, gobbe, molti verdi e terra nuda.

Prende il posto dei quadrati da 4 m di `terreno.build_terrain` in due anelli: fino a NEAR
quadrati dal centro ognuno è diviso in 5 (facce da 80 cm), fino a FAR in 2 (facce da 2 m).
Niente texture: le facce si leggono dalla forma e dal colore. Il rilievo si spegne sotto
tutto quello che poggia per terra (case, steccati, oggetti di world/paese.tscn, tronchi),
lungo strade e sentieri e sulle rive del torrente, così niente resta sospeso o sepolto.
"""
import json
import math
import random
import re
from pathlib import Path

import numpy as np

import strade
from lowpoly import Mesh, newell

ROOT = Path(__file__).resolve().parents[2]
NEAR, NEAR_SPLIT = 18, 5  # quadrati da 4 m dal centro (72 m), parti per lato
FAR, FAR_SPLIT = 30, 2  # 120 m
RELIEF = (0.40, 0.20, 0.24)  # metri: gobbe larghe 7 m, gobbe da 3 m, tremolio di ogni vertice
JITTER = 0.35  # quanto un vertice si sposta di lato (parte del lato di una faccia)
MAX_BUMP = 0.55  # pendenza massima di una gobba (29 gradi): oltre, camminando ci si pianta
CLIFF = 1.3  # da questa pendenza (52 gradi) è una parete
BUILDINGS = "Navigazione/Case"


def covers(i: int, j: int, n: int, reach: int = FAR) -> bool:
	"""Il quadrato (i, j) del terreno lo fa questo modulo?"""
	c = n // 2
	return c - reach <= i < c + reach and c - reach <= j < c + reach


def build(T, coarse: strade.Ground) -> tuple[Mesh, Mesh, "Ground"]:
	"""(terreno vicino, sassolini sulla terra nuda, quota vera del terreno finito)."""
	rng = random.Random(77)
	things = _things(T)
	out, stones = Mesh(), Mesh()
	patches = [_Patch(T, coarse, FAR, FAR_SPLIT, things, 78, hole=NEAR), _Patch(T, coarse, NEAR, NEAR_SPLIT, things, 77)]
	patches[0].paint(out, stones, rng, hole=NEAR)
	patches[1].paint(out, stones, rng)
	return out, stones, Ground(coarse, patches)


class Ground:
	"""Come `strade.Ground`, ma sui triangoli finiti: strade e rive ci si appoggiano."""

	def __init__(self, coarse: strade.Ground, patches: list) -> None:
		self.coarse, self.patches = coarse, patches

	def __call__(self, x, z):
		x = np.atleast_1d(np.asarray(x, dtype=float))
		z = np.atleast_1d(np.asarray(z, dtype=float))
		out = self.coarse(x, z)
		for patch in self.patches:
			patch.fill(out, x, z)
		return out


class _Patch:
	"""Un quadrato di terreno a maglia fine, centrato sul paese."""

	def __init__(self, T, coarse: strade.Ground, reach: int, split: int, things: list, seed: int, hole: int = 0) -> None:
		self.reach, self.split = reach, split
		self.m = m = 2 * reach * split
		self.step = T.CELL / split
		rng = np.random.default_rng(seed)
		first = coarse.n // 2 - reach
		u, v = np.meshgrid(np.arange(m + 1) / split, np.arange(m + 1) / split, indexing="ij")
		# il bordo, e quello del buco che fa un altro pezzo, restano sui lati dei quadrati
		# grandi: nessuna fessura col terreno accanto
		inner = np.zeros_like(u)
		inner[1:-1, 1:-1] = 1.0
		if hole:
			lo, hi = (reach - hole) * split, (reach + hole) * split
			inner[lo:hi + 1, lo:hi + 1] = 0.0
		u = u + (rng.random(u.shape) - 0.5) * 2 * JITTER / split * inner
		v = v + (rng.random(u.shape) - 0.5) * 2 * JITTER / split * inner
		i = np.clip(np.floor(u).astype(int), 0, 2 * reach - 1)
		j = np.clip(np.floor(v).astype(int), 0, 2 * reach - 1)
		fu, fv = u - i, v - j
		i, j = i + first, j + first

		def bilinear(a):
			return a[i, j] * (1 - fu) * (1 - fv) + a[i + 1, j] * fu * (1 - fv) + a[i + 1, j + 1] * fu * fv + a[i, j + 1] * (1 - fu) * fv

		self.x, self.z = x, z = bilinear(coarse.X), bilinear(coarse.Z)
		y = coarse(x.ravel(), z.ravel()).reshape(x.shape)
		y = np.where(np.isnan(y), bilinear(coarse.H), y)
		self.path = T.path_distance(x, z)
		self.river = np.abs(x - T.river_x(z))
		slope = np.hypot(*np.gradient(y, self.step))
		k = T._smooth(0.6, 4.0, self.path) * T._smooth(8.8, 12.0, self.river) * T._smooth(27.0, 36.0, np.hypot(x, z))
		k = k * (1.0 - 0.8 * T._smooth(0.25, 0.5, slope)) * _clear_of(things, x, z, max(0.6, self.step)) * inner
		waves = RELIEF[0] * _wave(T, x, z, 7.0, 31.0) + RELIEF[1] * _wave(T, x, z, 3.2, 57.0)
		waves += (rng.random(x.shape) - 0.5) * RELIEF[2]
		self.k = k = self._walkable(y, k, waves)
		self.y = y + k * waves
		self.tone = T.NOISE(x / 11.0 + 300.0, z / 11.0)
		self.dirt = T.NOISE(x / 5.0 + 900.0, z / 5.0)
		self.wear = T.NOISE(x / 2.4 + 50.0, z / 2.4)
		# ogni quadratino si taglia sulla diagonale più corta: facce mai a fettine
		p = np.stack([self.x, self.y, self.z], axis=-1)
		a, b, c, d = p[:-1, :-1], p[1:, :-1], p[1:, 1:], p[:-1, 1:]
		ac = ((a - c)[..., [0, 2]] ** 2).sum(-1) < ((b - d)[..., [0, 2]] ** 2).sum(-1)
		pick = lambda s, t: np.where(ac[..., None], s, t)
		self.tris = np.stack([
			np.stack([pick(a, a), pick(d, d), pick(c, b)], axis=2),
			np.stack([pick(a, d), pick(c, c), pick(b, b)], axis=2)], axis=2)

	def _walkable(self, y, k, waves):
		"""Abbassa le gobbe dove una faccia verrebbe troppo ripida: due facce ripide che si
		guardano fermano chi cammina. Un pendio già ripido di suo non lo diventa di più; le
		pareti di roccia, dove non si sale comunque, restano come sono."""
		steep = self._steepness(y)
		limit = np.maximum(MAX_BUMP, steep * 1.02)
		for _ in range(16):
			bad = (self._steepness(y + k * waves) > limit) & (steep < CLIFF)
			if not bad.any():
				break
			touched = np.zeros(k.shape, dtype=bool)
			for a, b in ((0, 0), (1, 0), (0, 1), (1, 1)):
				touched[a:a + bad.shape[0], b:b + bad.shape[1]] |= bad
			k = np.where(touched, k * 0.75, k)
		return k

	def _steepness(self, y):
		"""Per ogni quadratino, la pendenza della più ripida delle facce possibili."""
		p = np.stack([self.x, y, self.z], axis=-1)
		a, b, c, d = p[:-1, :-1], p[1:, :-1], p[1:, 1:], p[:-1, 1:]
		worst = np.zeros(a.shape[:2])
		for tri in ((a, b, c), (a, c, d), (a, b, d), (b, c, d)):
			n = np.cross(tri[1] - tri[0], tri[2] - tri[0])
			worst = np.maximum(worst, np.hypot(n[..., 0], n[..., 2]) / np.maximum(np.abs(n[..., 1]), 1e-6))
		return worst

	def fill(self, out, x, z) -> None:
		"""Scrive in `out` la quota dei triangoli sotto i punti che cadono in questo quadrato."""
		edge = self.reach * self.split * self.step
		inside = np.nonzero((np.abs(x) < edge + 1.0) & (np.abs(z) < edge + 1.0))[0]
		if not len(inside):
			return
		px, pz = x[inside], z[inside]
		found = np.full(px.shape, np.nan)
		gi = np.floor((px + edge) / self.step).astype(int)
		gj = np.floor((pz + edge) / self.step).astype(int)
		for di in (0, -1, 1, -2, 2):
			for dj in (0, -1, 1, -2, 2):
				i, j = np.clip(gi + di, 0, self.m - 1), np.clip(gj + dj, 0, self.m - 1)
				for t in range(2):
					tri = self.tris[i, j, t]
					strade.Ground._fill(found, px, pz, [(tri[:, v, 0], tri[:, v, 2], tri[:, v, 1]) for v in range(3)])
		hit = ~np.isnan(found)
		out[inside[hit]] = found[hit]

	def paint(self, out: Mesh, stones: Mesh, rng: random.Random, hole: int = 0) -> None:
		"""Le facce con il loro colore; `hole` = quadrati al centro che fa un altro pezzo."""
		lo, hi = (self.reach - hole) * self.split, (self.reach + hole) * self.split
		for i in range(self.m):
			for j in range(self.m):
				if lo <= i < hi and lo <= j < hi:
					continue
				for t in range(2):
					tri = [tuple(p) for p in self.tris[i, j, t].tolist()]
					up = newell(tri)
					if up[1] < 0:
						tri.reverse()
						up = newell(tri)
					out.faces.append((tri, self._color(i, j, 1.0 - up[1], tri, stones, rng)))

	def _color(self, i: int, j: int, slope: float, tri: list, stones: Mesh, rng: random.Random) -> str:
		tone = self.tone[i, j] + rng.uniform(-0.26, 0.26)
		if slope > 0.38:
			return "roccia_monte" if tone > 0.45 else "roccia_monte_scura"
		path = self.path[i, j]
		dirt = self.dirt[i, j] + rng.uniform(-0.09, 0.09) + slope * 0.4 if self.k[i, j] > 0.02 else 0.0
		if dirt > 0.86 or (path < 0.9 and self.wear[i, j] > 0.55):
			if path > 0.5 and rng.random() < 0.22:
				x, y, z = (sum(p[a] for p in tri) / 3 for a in range(3))
				r = rng.choice((0.07, 0.1, 0.16, 0.24))
				strade._stone(stones, x, y, z, r, r * 0.6, rng.choice(("masso_a", "masso_b", "masso_c")), rng)
			return rng.choice(("zolla_a", "zolla_b"))
		if dirt > 0.76:
			return rng.choice(("erba_secca", "suolo_c", "suolo_secco"))
		if self.river[i, j] < 13.0 and tone < 0.5:
			return rng.choice(("muschio", "suolo_b"))
		if tone > 0.66:
			return rng.choice(("erba_scura", "suolo_b"))
		if tone > 0.5:
			return rng.choice(("erba", "suolo_b"))
		if tone > 0.34:
			return rng.choice(("erba", "suolo_a"))
		return rng.choice(("suolo_a", "suolo_c", "suolo_c"))


def _wave(T, x, z, width: float, off: float):
	return T.NOISE(x / width + off, z / width - off) * 2.0 - 1.0


# --- cosa poggia per terra ----------------------------------------------------

def _clear_of(things: list, x, z, flat: float):
	"""0 sotto le cose, 1 da qualche metro in là. things: (x, z, raggio libero, sfumatura) e,
	per le case, (matrice inversa, origine, scatola). `flat` = metri del tutto piatti attorno a
	ogni punto: almeno il lato di una faccia, o il triangolo sotto la cosa resta storto."""
	k = np.ones(x.shape)
	fx, fz = x.ravel(), z.ravel()
	out = k.ravel()
	for soft, pts in things[0].items():
		pts = np.array(sorted(pts))
		for start in range(0, len(fx), 4000):
			part = slice(start, start + 4000)
			d = np.sqrt(((fx[part, None] - pts[None, :, 0]) ** 2 + (fz[part, None] - pts[None, :, 1]) ** 2).min(axis=1))
			t = np.clip((d - flat) / soft, 0.0, 1.0)
			out[part] *= t * t * (3 - 2 * t)
	for inv, origin, box in things[1]:
		lx = inv[0, 0] * (fx - origin[0]) + inv[0, 2] * (fz - origin[2])
		lz = inv[2, 0] * (fx - origin[0]) + inv[2, 2] * (fz - origin[2])
		dx = np.maximum(np.maximum(box[0][0] - lx, lx - box[1][0]), 0.0)
		dz = np.maximum(np.maximum(box[0][2] - lz, lz - box[1][2]), 0.0)
		t = np.clip((np.hypot(dx, dz) - max(0.9, flat)) / 2.5, 0.0, 1.0)
		out *= t * t * (3 - 2 * t)
	return out.reshape(x.shape)


def _things(T) -> tuple[dict, list]:
	"""({sfumatura: punti a terra}, [case]) dalla scena del paese e dagli alberi della valle."""
	points: dict = {1.2: set(), 1.8: set()}
	houses = []
	limit = (FAR + 1) * T.CELL

	def add(soft: float, x: float, z: float) -> None:
		if abs(x) < limit and abs(z) < limit:
			points[soft].add((round(x * 2) / 2, round(z * 2) / 2))

	for t in json.loads((ROOT / "data" / "terreno" / "valle.json").read_text())["trees"]:
		add(1.2, t[0], t[2])
	models: dict = {}
	for path, parent, model, m in _scene_nodes((ROOT / "world" / "paese.tscn").read_text()):
		if path.startswith("Navigazione/Terreno") or np.allclose(m[:3, 3], 0.0):
			continue
		add(1.8, m[0, 3], m[2, 3])
		if not model.endswith(".glb"):
			continue
		if model not in models:
			models[model] = _glb_vertices(ROOT / model.removeprefix("res://"))
		v = models[model]
		if parent == BUILDINGS:
			houses.append((np.linalg.inv(m[:3, :3]), m[:3, 3], (v.min(axis=0), v.max(axis=0))))
			continue
		low = v[v[:, 1] < v[:, 1].min() + 0.5]
		for x, _y, z in (low @ m[:3, :3].T + m[:3, 3]):
			add(1.8, x, z)
	return points, houses


def _scene_nodes(text: str):
	"""(percorso, padre, modello o "", matrice globale) di ogni nodo 3D di una scena .tscn."""
	ext = {}
	for m in re.finditer(r'\[ext_resource [^\]]*path="([^"]+)"[^\]]*id="([^"]+)"', text):
		ext[m[2]] = m[1]
	world = {"": np.eye(4), ".": np.eye(4)}
	for block in text.split("\n[node ")[1:]:
		head, _, body = block.partition("]\n")
		name = re.search(r'name="([^"]+)"', head)[1]
		parent = re.search(r'parent="([^"]+)"', head)
		if parent is None:
			continue
		parent = parent[1]
		path = name if parent == "." else parent + "/" + name
		local = np.eye(4)
		xf = re.search(r'^transform = Transform3D\(([^)]+)\)', body, re.M)
		pos = re.search(r'^position = Vector3\(([^)]+)\)', body, re.M)
		if xf:
			v = [float(a) for a in xf[1].split(",")]
			local[:3, :3] = np.array(v[:9]).reshape(3, 3)
			local[:3, 3] = v[9:]
		elif pos:
			local[:3, 3] = [float(a) for a in pos[1].split(",")]
		world[path] = world.get(parent, np.eye(4)) @ local
		used = re.search(r'instance=ExtResource\("([^"]+)"\)', head)
		yield path, parent, ext.get(used[1], "") if used else "", world[path]


def _glb_vertices(path: Path) -> np.ndarray:
	"""I vertici di un modello, nelle coordinate del modello."""
	data = path.read_bytes()
	size = int.from_bytes(data[12:16], "little")
	doc = json.loads(data[20:20 + size])
	blob = data[28 + size:]
	out = [np.zeros((1, 3))]

	def visit(index: int, m: np.ndarray) -> None:
		node = doc["nodes"][index]
		local = np.eye(4)
		if "matrix" in node:
			local = np.array(node["matrix"]).reshape(4, 4).T
		else:
			x, y, z, w = node.get("rotation", (0, 0, 0, 1))
			local[:3, :3] = np.array([
				[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)],
				[2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
				[2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]]) * np.array(node.get("scale", (1, 1, 1)))
			local[:3, 3] = node.get("translation", (0, 0, 0))
		m = m @ local
		if "mesh" in node:
			for prim in doc["meshes"][node["mesh"]]["primitives"]:
				acc = doc["accessors"][prim["attributes"]["POSITION"]]
				view = doc["bufferViews"][acc["bufferView"]]
				start = view.get("byteOffset", 0) + acc.get("byteOffset", 0)
				stride = view.get("byteStride", 12) // 4
				v = np.frombuffer(blob, "<f4", (acc["count"] - 1) * stride + 3, start)
				v = np.stack([v[a::stride][:acc["count"]] for a in range(3)], axis=1)
				out.append(v @ m[:3, :3].T + m[:3, 3])
		for child in node.get("children", ()):
			visit(child, m)

	for root in doc["scenes"][doc.get("scene", 0)]["nodes"]:
		visit(root, np.eye(4))
	return np.concatenate(out)

class_name ForageLogic
extends RefCounted
## Decide cosa nasce in un punto: regole pure su NatureSpecies + Habitat + mese.
## Niente nodi, casualità solo dal RandomNumberGenerator passato (ARCHITETTURA R11).


## Quanto è probabile che la specie nasca qui in questo mese (0 = mai).
static func weight(s: NatureSpecies, h: Habitat, month: int) -> float:
	if s == null or h == null or not s.grows_in_month(month):
		return 0.0
	if h.altitude < s.min_altitude or h.altitude > s.max_altitude:
		return 0.0
	if s.needs_pasture and not h.pasture:
		return 0.0
	if s.avoids_pasture and h.pasture:
		return 0.0
	if not s.hosts.is_empty() and not h.has_any_tree(s.hosts):
		return 0.0
	match s.river:
		NatureSpecies.River.NEAR:
			if h.river_distance > s.river_distance:
				return 0.0
		NatureSpecies.River.FAR:
			if h.river_distance < s.river_distance:
				return 0.0
	var w := s.abundance
	# più alberi ospiti attorno = più micelio
	if not s.hosts.is_empty():
		var n := 0
		for t in s.hosts:
			n += int(h.trees.get(t, 0))
		w *= 1.0 + min(n - 1, 4) * 0.25
	# al bordo della fascia di quota nasce meno
	var span := s.max_altitude - s.min_altitude
	if span > 0.0 and span < 3000.0:
		var t := (h.altitude - s.min_altitude) / span
		w *= 0.5 + 0.5 * sin(PI * clampf(t, 0.0, 1.0))
	return w


## Tutte le specie che possono nascere qui adesso, con il loro peso.
static func candidates(pool: Array, h: Habitat, month: int, include_found_by: bool = false) -> Dictionary:
	var out := {}
	for s: NatureSpecies in pool:
		if s.found_by != &"" and not include_found_by:
			continue
		var w := weight(s, h, month)
		if w > 0.0:
			out[s] = w
	return out


## Sceglie una specie a caso, pesata (null se qui adesso non nasce niente).
static func pick(pool: Array, h: Habitat, month: int, rng: RandomNumberGenerator) -> NatureSpecies:
	var c := candidates(pool, h, month)
	var total := 0.0
	for w: float in c.values():
		total += w
	if total <= 0.0:
		return null
	var r := rng.randf() * total
	for s: NatureSpecies in c:
		r -= c[s]
		if r <= 0.0:
			return s
	return c.keys().back()


## Quanti esemplari far nascere insieme.
static func cluster_size(s: NatureSpecies, rng: RandomNumberGenerator) -> int:
	return rng.randi_range(s.cluster_min, maxi(s.cluster_min, s.cluster_max))

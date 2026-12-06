class_name WaveRules
extends RefCounted
## Le regole dell'orda a ondate nell'arena degli zombie (piano 0.10): quanti zombie a
## ondata, quanto diventano duri e svelti, di che tipo, ogni quanto escono, la pausa e
## il premio. Lo stato è un WaveState (WorldState.waves); il corpo dell'arena
## (world/arena_zombie.gd) chiama start() dalla leva, tick() a ogni fotogramma e fa
## quello che dicono gli eventi restituiti, on_kill() quando uno zombie cade.
## Niente caso: la stessa ondata è sempre fatta uguale.
##
## Tutti i tempi sono in secondi reali (un'ondata è una faccenda di minuti, non di ore
## di gioco).

## I tre tipi: lo zombie di sempre, il corridore (svelto e fragile, dalla terza
## ondata) e il bruto (grosso, lento e durissimo, uno ogni cinque ondate).
const NORMAL := &"zombie"
const RUNNER := &"corridore"
const BRUTE := &"bruto"

## [salute, passo, statura] rispetto allo zombie di data/zombie/zombie.tres.
const KINDS := {
	NORMAL: [1.0, 1.0, 1.0],
	RUNNER: [0.55, 1.5, 0.92],
	BRUTE: [3.0, 0.8, 1.3],
}

## Quanti zombie nella prima ondata, quanti in più a ogni ondata, e il tetto.
const FIRST_COUNT := 4
const COUNT_STEP := 2
const MAX_COUNT := 40
## Quanti possono stare fuori insieme: pochi all'inizio, poi una folla.
const FIRST_ALIVE := 3
const MAX_ALIVE := 12
## Ogni ondata hanno più salute e più passo, fino al tetto.
const HEALTH_STEP := 0.1
const MAX_HEALTH_FACTOR := 3.0
const SPEED_STEP := 0.03
const MAX_SPEED_FACTOR := 1.45
## Nessuno zombie corre più di così (il giocatore di corsa fa 6 m/s: si scappa sempre).
const MAX_RUN_SPEED := 5.2
## Dalla terza ondata un decimo sono corridori, poi di più, fino a quattro su dieci.
const RUNNERS_FROM := 3
const RUNNER_SHARE_STEP := 0.1
const MAX_RUNNER_SHARE := 0.4
## Un bruto in più ogni tante ondate, in fondo alla fila.
const BRUTE_EVERY := 5
const MAX_BRUTES := 4

## Secondi tra la leva e il primo zombie, tra uno zombie e l'altro, tra due ondate.
const FIRST_DELAY := 3.0
const SPAWN_INTERVAL := 2.5
const SPAWN_INTERVAL_STEP := 0.15
const MIN_SPAWN_INTERVAL := 0.6
const PAUSE_SECONDS := 20.0
## Per quanti secondi il giocatore può stare fuori dalla fossa prima che l'orda si sciolga.
const LEAVE_GRACE := 8.0
## Gli zombie dell'arena ti vedono ovunque nella fossa, e il corpo sparisce presto.
const ARENA_SIGHT := 120.0
const CORPSE_SECONDS := 8.0

## Il premio: euro per ondata, un extra alle ondate "tonde", e la roba (munizioni a
## giro, una granata ogni tre ondate, un razzo ogni cinque).
const EURO_PER_WAVE := 3
const EURO_BONUS := 10
const BONUS_EVERY := 5
const AMMO := [&"scatola_proiettili", &"scatola_cartucce", &"scatola_7_62", &"scatola_cecchino"]
const GRENADE_EVERY := 3

## Perché un'orda finisce (stop()).
const END_LEFT := &"uscito"
const END_DOWN := &"caduto"
const END_LEVER := &"leva"


static func wave_size(wave: int) -> int:
	return clampi(FIRST_COUNT + (wave - 1) * COUNT_STEP, FIRST_COUNT, MAX_COUNT)


static func max_alive(wave: int) -> int:
	return clampi(FIRST_ALIVE + wave - 1, FIRST_ALIVE, MAX_ALIVE)


static func health_factor(wave: int) -> float:
	return clampf(1.0 + (wave - 1) * HEALTH_STEP, 1.0, MAX_HEALTH_FACTOR)


static func speed_factor(wave: int) -> float:
	return clampf(1.0 + (wave - 1) * SPEED_STEP, 1.0, MAX_SPEED_FACTOR)


static func spawn_interval(wave: int) -> float:
	return maxf(SPAWN_INTERVAL - (wave - 1) * SPAWN_INTERVAL_STEP, MIN_SPAWN_INTERVAL)


static func brutes(wave: int) -> int:
	@warning_ignore("integer_division")
	return mini(wave / BRUTE_EVERY, MAX_BRUTES)


static func runner_share(wave: int) -> float:
	return clampf((wave - RUNNERS_FROM + 1) * RUNNER_SHARE_STEP, 0.0, MAX_RUNNER_SHARE)


## Chi esce in questa ondata, nell'ordine: zombie e corridori mescolati in modo
## regolare, i bruti per ultimi.
static func composition(wave: int) -> Array[StringName]:
	var out: Array[StringName] = []
	var big := brutes(wave)
	var rest := wave_size(wave) - big
	var share := runner_share(wave)
	for i in rest:
		var runner := floori((i + 1) * share + 0.0001) > floori(i * share + 0.0001)
		out.append(RUNNER if runner else NORMAL)
	for i in big:
		out.append(BRUTE)
	return out


## I numeri di uno zombie di tipo `kind` all'ondata `wave`: una copia di `base`
## (data/zombie/zombie.tres) con salute e passo cresciuti. `base` non viene toccata.
static func zombie_for(base: ZombieData, wave: int, kind: StringName) -> ZombieData:
	var k: Array = KINDS.get(kind, KINDS[NORMAL])
	var z: ZombieData = base.duplicate()
	z.health = base.health * health_factor(wave) * float(k[0])
	var pace := speed_factor(wave) * float(k[1])
	z.walk_speed = base.walk_speed * pace
	z.run_speed = minf(base.run_speed * pace, MAX_RUN_SPEED)
	z.sight = ARENA_SIGHT
	z.hearing = ARENA_SIGHT
	z.corpse_seconds = CORPSE_SECONDS
	return z


## Quanto è alto un tipo rispetto a uno zombie normale (per il modello).
static func stature(kind: StringName) -> float:
	return float((KINDS.get(kind, KINDS[NORMAL]) as Array)[2])


## Il premio per aver superato l'ondata `wave`: {"euro": int, "items": Array[StringName]}.
static func reward(wave: int) -> Dictionary:
	var euro := EURO_PER_WAVE * wave
	var items: Array[StringName] = [AMMO[(wave - 1) % AMMO.size()]]
	if wave % GRENADE_EVERY == 0:
		items.append(&"granata")
	if wave % BONUS_EVERY == 0:
		euro += EURO_BONUS
		items.append(&"razzo")
	return {"euro": euro, "items": items}


## La leva: fa partire l'orda dalla prima ondata. False se è già in corso.
static func start(s: WaveState) -> bool:
	if s.is_running():
		return false
	s.runs += 1
	s.best_before = s.best_wave
	s.run_cleared = 0
	s.run_kills = 0
	s.run_euro = 0
	_begin(s, 1, FIRST_DELAY)
	return true


## La leva durante la pausa: la prossima ondata arriva subito. False se non è in pausa.
static func skip_pause(s: WaveState) -> bool:
	if s.phase != WaveState.Phase.PAUSE:
		return false
	s.pause_left = 0.0
	return true


## Fa passare `delta` secondi. Restituisce quello che il corpo dell'arena deve fare:
## {"type": &"spawn", "kind": tipo} fa uscire uno zombie (già contato tra i vivi),
## {"type": &"cleared", "wave": n, "reward": premio} ondata superata, comincia la pausa,
## {"type": &"started", "wave": n} la pausa è finita e comincia l'ondata n.
static func tick(s: WaveState, delta: float) -> Array[Dictionary]:
	var events: Array[Dictionary] = []
	if s.phase == WaveState.Phase.FIGHT:
		s.spawn_in -= delta
		if s.spawn_in <= 0.0 and not s.queue.is_empty() and s.alive < max_alive(s.wave):
			s.spawn_in = spawn_interval(s.wave)
			s.alive += 1
			events.append({"type": &"spawn", "kind": s.queue.pop_front()})
		elif s.queue.is_empty() and s.alive <= 0:
			var prize := reward(s.wave)
			s.run_cleared = s.wave
			s.run_euro += int(prize["euro"])
			s.best_wave = maxi(s.best_wave, s.wave)
			s.phase = WaveState.Phase.PAUSE
			s.pause_left = PAUSE_SECONDS
			events.append({"type": &"cleared", "wave": s.wave, "reward": prize})
	elif s.phase == WaveState.Phase.PAUSE:
		s.pause_left -= delta
		if s.pause_left <= 0.0:
			_begin(s, s.wave + 1, spawn_interval(s.wave + 1))
			events.append({"type": &"started", "wave": s.wave})
	return events


## Uno zombie dell'orda è caduto.
static func on_kill(s: WaveState) -> void:
	if s.phase != WaveState.Phase.FIGHT or s.alive <= 0:
		return
	s.alive -= 1
	s.run_kills += 1
	s.total_kills += 1


## Uno zombie dell'orda è sparito senza essere abbattuto (caduto fuori dal mondo):
## non conta tra gli abbattuti, ma l'ondata non resta bloccata ad aspettarlo.
static func on_lost(s: WaveState) -> void:
	if s.phase == WaveState.Phase.FIGHT and s.alive > 0:
		s.alive -= 1


## L'orda finisce (il giocatore è uscito, è caduto, o non c'è più): l'arena torna
## ferma. Restituisce il riassunto {"wave": ondate superate, "kills", "euro",
## "record": primato battuto, "reason"}; vuoto se non c'era un'orda.
static func stop(s: WaveState, reason: StringName) -> Dictionary:
	if not s.is_running():
		return {}
	var out := {"wave": s.run_cleared, "kills": s.run_kills, "euro": s.run_euro,
		"record": s.run_cleared > s.best_before, "reason": reason}
	s.last_wave = s.run_cleared
	s.phase = WaveState.Phase.IDLE
	s.wave = 0
	s.queue.clear()
	s.alive = 0
	s.spawn_in = 0.0
	s.pause_left = 0.0
	return out


static func _begin(s: WaveState, wave: int, delay: float) -> void:
	s.phase = WaveState.Phase.FIGHT
	s.wave = wave
	s.queue = composition(wave)
	s.alive = 0
	s.spawn_in = delay
	s.pause_left = 0.0

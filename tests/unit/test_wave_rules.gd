extends TestCase
## L'orda a ondate dell'arena degli zombie (sim/combat/wave_rules.gd): le ondate
## crescono, gli zombie diventano più duri e svelti, corridori e bruti arrivano dopo,
## la pausa, il premio, i primati che si salvano.


## Fa uscire e abbatte tutti gli zombie dell'ondata in corso; restituisce gli eventi visti.
func _play_wave(s: WaveState) -> Array[Dictionary]:
	var seen: Array[Dictionary] = []
	for step in 4000:
		for e: Dictionary in WaveRules.tick(s, 0.25):
			seen.append(e)
			if e["type"] == &"spawn":
				WaveRules.on_kill(s)
			elif e["type"] == &"cleared":
				return seen
	return seen


func _count(events: Array[Dictionary], type: StringName) -> int:
	var n := 0
	for e: Dictionary in events:
		if e["type"] == type:
			n += 1
	return n


func test_waves_grow_up_to_a_cap() -> void:
	assert_eq(WaveRules.wave_size(1), WaveRules.FIRST_COUNT)
	assert_true(WaveRules.wave_size(5) > WaveRules.wave_size(2), "ogni ondata sono di più")
	assert_eq(WaveRules.wave_size(500), WaveRules.MAX_COUNT, "ma non all'infinito")
	assert_true(WaveRules.max_alive(8) > WaveRules.max_alive(1), "e ne escono di più insieme")
	assert_eq(WaveRules.max_alive(500), WaveRules.MAX_ALIVE)
	assert_true(WaveRules.spawn_interval(10) < WaveRules.spawn_interval(1), "e più in fretta")
	assert_almost(WaveRules.spawn_interval(500), WaveRules.MIN_SPAWN_INTERVAL, 0.0001)


func test_zombies_get_tougher_and_faster_but_never_outrun_the_player() -> void:
	var base := ZombieData.load_default()
	var health := base.health
	var first := WaveRules.zombie_for(base, 1, WaveRules.NORMAL)
	var tenth := WaveRules.zombie_for(base, 10, WaveRules.NORMAL)
	assert_almost(first.health, base.health, 0.001, "la prima ondata è lo zombie di sempre")
	assert_true(tenth.health > first.health * 1.5, "alla decima incassano molto di più")
	assert_true(tenth.run_speed > first.run_speed)
	assert_almost(base.health, health, 0.001, "la scheda condivisa non viene toccata")
	var late := WaveRules.zombie_for(base, 400, WaveRules.RUNNER)
	assert_true(late.run_speed <= WaveRules.MAX_RUN_SPEED + 0.001, "di corsa (6 m/s) si scappa sempre")
	assert_almost(WaveRules.health_factor(400), WaveRules.MAX_HEALTH_FACTOR, 0.0001)
	assert_true(first.sight >= 100.0, "nell'arena ti vedono ovunque")


func test_runners_and_brutes_come_later() -> void:
	assert_false(WaveRules.composition(1).has(WaveRules.RUNNER), "la prima ondata è di zombie normali")
	assert_false(WaveRules.composition(2).has(WaveRules.RUNNER))
	assert_true(WaveRules.composition(4).has(WaveRules.RUNNER), "dalla terza i corridori")
	assert_false(WaveRules.composition(4).has(WaveRules.BRUTE))
	var fifth := WaveRules.composition(5)
	assert_eq(fifth.size(), WaveRules.wave_size(5))
	assert_eq(fifth.count(WaveRules.BRUTE), 1, "alla quinta il primo bruto")
	assert_eq(fifth[-1], WaveRules.BRUTE, "che esce per ultimo")
	assert_eq(WaveRules.composition(10).count(WaveRules.BRUTE), 2)
	assert_eq(WaveRules.composition(500).count(WaveRules.BRUTE), WaveRules.MAX_BRUTES)
	var late := WaveRules.composition(30)
	assert_true(late.count(WaveRules.RUNNER) <= ceili(late.size() * WaveRules.MAX_RUNNER_SHARE), "i corridori non sono mai la maggioranza")
	assert_eq(WaveRules.composition(7), WaveRules.composition(7), "la stessa ondata è sempre uguale")
	var base := ZombieData.load_default()
	var runner := WaveRules.zombie_for(base, 5, WaveRules.RUNNER)
	var brute := WaveRules.zombie_for(base, 5, WaveRules.BRUTE)
	var plain := WaveRules.zombie_for(base, 5, WaveRules.NORMAL)
	assert_true(runner.run_speed > plain.run_speed and runner.health < plain.health, "svelto e fragile")
	assert_true(brute.run_speed < plain.run_speed and brute.health > plain.health * 2.0, "lento e durissimo")
	assert_true(WaveRules.stature(WaveRules.BRUTE) > 1.0)


func test_lever_starts_the_horde_only_once() -> void:
	var s := WaveState.new()
	assert_false(s.is_running())
	assert_true(WaveRules.start(s))
	assert_true(s.is_running())
	assert_eq(s.wave, 1)
	assert_eq(s.runs, 1)
	assert_false(WaveRules.start(s), "già in corso")
	assert_eq(s.runs, 1)
	assert_true(WaveRules.tick(s, 0.1).is_empty(), "il primo non esce subito")


func test_a_wave_sends_everyone_and_never_too_many_at_once() -> void:
	var s := WaveState.new()
	WaveRules.start(s)
	var out := 0
	var most := 0
	for step in 400:
		for e: Dictionary in WaveRules.tick(s, 0.5):
			if e["type"] == &"spawn":
				out += 1
		most = maxi(most, s.alive)
	assert_eq(out, WaveRules.max_alive(1), "senza abbatterne nessuno si fermano al tetto")
	assert_eq(most, WaveRules.max_alive(1))
	assert_eq(s.left(), WaveRules.wave_size(1))
	assert_eq(s.phase, WaveState.Phase.FIGHT, "e l'ondata non finisce da sola")


func test_clearing_a_wave_pays_and_pauses_then_the_next_one_starts() -> void:
	var s := WaveState.new()
	WaveRules.start(s)
	var seen := _play_wave(s)
	assert_eq(_count(seen, &"spawn"), WaveRules.wave_size(1))
	assert_eq(_count(seen, &"cleared"), 1)
	assert_eq(s.phase, WaveState.Phase.PAUSE)
	assert_eq(s.run_kills, WaveRules.wave_size(1))
	assert_eq(s.best_wave, 1)
	assert_eq(s.run_euro, int(WaveRules.reward(1)["euro"]))
	assert_true(WaveRules.tick(s, WaveRules.PAUSE_SECONDS - 1.0).is_empty(), "la pausa dura")
	var after := WaveRules.tick(s, 1.5)
	assert_eq(after.size(), 1)
	assert_eq(after[0]["type"], &"started")
	assert_eq(s.wave, 2)
	assert_eq(s.phase, WaveState.Phase.FIGHT)
	assert_eq(s.queue.size(), WaveRules.wave_size(2))


func test_lever_during_the_pause_skips_it() -> void:
	var s := WaveState.new()
	assert_false(WaveRules.skip_pause(s), "da ferma non c'è niente da saltare")
	WaveRules.start(s)
	assert_false(WaveRules.skip_pause(s), "né durante l'ondata")
	_play_wave(s)
	assert_true(WaveRules.skip_pause(s))
	var after := WaveRules.tick(s, 0.1)
	assert_eq(after[0]["type"], &"started")
	assert_eq(s.wave, 2)


func test_rewards_grow_and_round_waves_pay_more() -> void:
	var first := WaveRules.reward(1)
	var fourth := WaveRules.reward(4)
	var fifth := WaveRules.reward(5)
	assert_true(int(fourth["euro"]) > int(first["euro"]))
	assert_true(int(fifth["euro"]) >= int(fourth["euro"]) + WaveRules.EURO_BONUS, "l'ondata tonda paga l'extra")
	assert_eq((first["items"] as Array).size(), 1, "una scatola di munizioni")
	assert_true((WaveRules.reward(3)["items"] as Array).has(&"granata"))
	assert_true((fifth["items"] as Array).has(&"razzo"))
	for wave in range(1, 16):
		for id: StringName in WaveRules.reward(wave)["items"]:
			assert_not_null(ItemDefinition.find(id), "il premio %s esiste tra gli oggetti" % id)


func test_stopping_keeps_the_records() -> void:
	var s := WaveState.new()
	assert_true(WaveRules.stop(s, WaveRules.END_LEFT).is_empty(), "da ferma non c'è niente da chiudere")
	WaveRules.start(s)
	_play_wave(s)
	WaveRules.skip_pause(s)
	WaveRules.tick(s, 0.1)
	_play_wave(s)
	WaveRules.skip_pause(s)
	WaveRules.tick(s, 0.1)
	WaveRules.tick(s, 10.0)  # ne esce uno della terza ondata
	var end := WaveRules.stop(s, WaveRules.END_DOWN)
	assert_eq(end["wave"], 2, "due ondate superate")
	assert_true(end["record"])
	assert_eq(end["reason"], WaveRules.END_DOWN)
	assert_eq(end["kills"], WaveRules.wave_size(1) + WaveRules.wave_size(2))
	assert_false(s.is_running())
	assert_eq(s.alive, 0)
	assert_eq(s.best_wave, 2)
	assert_eq(s.last_wave, 2)
	# un'orda peggiore non tocca il primato
	WaveRules.start(s)
	_play_wave(s)
	var second := WaveRules.stop(s, WaveRules.END_LEFT)
	assert_false(second["record"])
	assert_eq(s.best_wave, 2)
	assert_eq(s.last_wave, 1)
	assert_eq(s.runs, 2)


func test_a_lost_zombie_does_not_block_the_wave() -> void:
	var s := WaveState.new()
	WaveRules.start(s)
	var kills := 0
	var cleared := false
	for step in 4000:
		for e: Dictionary in WaveRules.tick(s, 0.25):
			if e["type"] == &"spawn":
				if kills == 0:
					WaveRules.on_lost(s)
					kills = -1
				else:
					WaveRules.on_kill(s)
			elif e["type"] == &"cleared":
				cleared = true
		if cleared:
			break
	assert_true(cleared, "l'ondata si chiude lo stesso")
	assert_eq(s.run_kills, WaveRules.wave_size(1) - 1, "ma lo zombie sparito non conta")


func test_records_survive_a_save_through_json_and_a_running_horde_does_not() -> void:
	var s := WaveState.new()
	WaveRules.start(s)
	_play_wave(s)
	WaveRules.skip_pause(s)
	WaveRules.tick(s, 0.1)
	var text := JSON.stringify(s.to_dict())
	var back := WaveState.from_dict(JSON.parse_string(text))
	assert_eq(back.best_wave, 1)
	assert_eq(back.total_kills, s.total_kills)
	assert_eq(back.runs, 1)
	assert_false(back.is_running(), "dopo un caricamento l'arena è ferma")
	assert_eq(back.wave, 0)
	var old := WaveState.from_dict({})
	assert_eq(old.best_wave, 0, "un salvataggio di prima si carica")
	assert_true(back.describe().contains("primato 1"))

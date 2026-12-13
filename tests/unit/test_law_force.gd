extends TestCase
## L'appuntato e la sua pistola (scheda 17, O3, sim/law/law_force.gd): avverte chi ha una
## pistola in mano, spara solo a chi ha appena fatto violenza e ha ancora un'arma in mano,
## mai prima dell'avvertimento né fuori tiro; i suoi colpi in servizio non sono una colpa.

const G := ArmedRules.Threat


func test_niente_arma_niente_pistola() -> void:
	assert_eq(LawForce.level(G.NONE, 0.0), LawForce.Level.NONE, "a mani nude non tira fuori la pistola")
	assert_eq(LawForce.level(G.TOOL, 0.0), LawForce.Level.NONE, "un attrezzo non basta")


func test_pistola_in_mano_solo_avvertimento() -> void:
	assert_eq(LawForce.level(G.GUN, INF), LawForce.Level.WARN, "chi ha una pistola in mano si prende l'avvertimento")
	assert_eq(LawForce.level(G.BLADE, INF), LawForce.Level.NONE, "un coltello in mano senza violenza: basta la multa")


func test_violenza_recente_spara() -> void:
	assert_eq(LawForce.level(G.GUN, 0.02), LawForce.Level.SHOOT, "ha appena sparato e ha ancora l'arma")
	assert_eq(LawForce.level(G.BLADE, 0.05), LawForce.Level.SHOOT, "ha appena colpito col coltello in mano")
	assert_eq(LawForce.level(G.BLADE, LawForce.RECENT_VIOLENCE_HOURS + 0.05), LawForce.Level.NONE, "passato un po', la violenza è finita")
	assert_eq(LawForce.level(G.NONE, 0.0), LawForce.Level.NONE, "ha posato l'arma: non spara")


func test_prima_avverte_poi_spara() -> void:
	var lvl := LawForce.Level.SHOOT
	assert_false(LawForce.may_fire(lvl, 0.0, 5.0), "subito dopo l'avvertimento no")
	assert_false(LawForce.may_fire(lvl, LawForce.WARN_SECONDS - 0.1, 5.0), "aspetta tutto l'avvertimento")
	assert_true(LawForce.may_fire(lvl, LawForce.WARN_SECONDS, 5.0), "dopo l'avvertimento spara")
	assert_false(LawForce.may_fire(lvl, LawForce.WARN_SECONDS, LawForce.MAX_RANGE + 1.0), "fuori tiro si avvicina")
	assert_false(LawForce.may_fire(LawForce.Level.WARN, 99.0, 5.0), "a chi ha solo l'arma in mano non spara mai")


## In proporzione (scheda 26, G3): a una lama spara solo se gli viene addosso.
func test_contro_una_lama_spara_solo_da_vicino() -> void:
	var lvl := LawForce.Level.SHOOT
	var w := LawForce.WARN_SECONDS
	assert_false(LawForce.may_fire(lvl, w, 5.0, ArmedRules.Threat.BLADE), "a cinque metri tiene la pistola puntata")
	assert_true(LawForce.may_fire(lvl, w, LawForce.BLADE_FIRE_DISTANCE, ArmedRules.Threat.BLADE), "gli arriva addosso: spara")
	assert_true(LawForce.may_fire(lvl, w, 20.0, ArmedRules.Threat.GUN), "a un'arma da fuoco anche da lontano")


func test_da_lontano_sbaglia_di_piu() -> void:
	assert_almost(LawForce.spread(0.0), LawForce.SPREAD_NEAR)
	assert_almost(LawForce.spread(LawForce.MAX_RANGE * 2.0), LawForce.SPREAD_FAR)
	assert_true(LawForce.spread(20.0) > LawForce.spread(5.0))


func test_appuntato_ha_la_pistola() -> void:
	var d: NpcDefinition = load("res://data/npcs/cuccurullo.tres")
	var found := false
	for item: ItemDefinition in d.starting_items:
		if item != null and item.id == LawForce.SERVICE_GUN:
			found = true
	assert_true(found, "Cuccurullo ha l'arma di servizio")
	assert_not_null(WeaponData.for_item(LawForce.SERVICE_GUN), "la pistola è un'arma da fuoco vera")


func test_colpi_in_servizio_non_sono_colpa() -> void:
	assert_false(MindMemory.JUDGED.has(LawForce.VERB_FIRED), "non pesa sulla stima")
	assert_false(Offense.GRADES.has(LawForce.VERB_FIRED), "per il paese non è un fatto da giudicare")
	var m := Memory.new()
	m.subject = &"cuccurullo"
	m.verb = LawForce.VERB_FIRED
	m.object = AgentState.PLAYER_ID
	assert_true(MemoryText.describe(m, {&"cuccurullo": "Cuccurullo"}).contains("sparato"), "il ricordo si racconta")


## Revisione del 13/12/2026 (I3): la violenza recente è quella che l'appuntato sa, non
## un registro che sa tutto.
func test_violenza_solo_se_l_appuntato_la_sa() -> void:
	var cop := NpcMind.from_definition(load("res://data/npcs/cuccurullo.tres"))
	var me := AgentState.PLAYER_ID
	assert_eq(LawForce.hours_since_violence(cop, me, 10.0), INF, "non ha visto niente: per lui non è successo")
	var m := Memory.new()
	m.subject = me
	m.verb = Assault.VERB_HIT
	m.object = &"gigi"
	m.game_time = 10.0
	m.emotional_weight = -40.0
	cop.memory.add(m)
	assert_true(LawForce.hours_since_violence(cop, me, 10.05) <= LawForce.RECENT_VIOLENCE_HOURS, "l'ha visto colpire adesso")
	assert_true(LawForce.hours_since_violence(cop, me, 11.0) > LawForce.RECENT_VIOLENCE_HOURS, "un'ora dopo non è più 'adesso'")
	assert_eq(LawForce.hours_since_violence(cop, &"ernesto", 10.05), INF, "e vale solo per chi l'ha fatto")


func test_violenza_gridata_in_un_allarme() -> void:
	var rng := seeded_rng()
	var cop := NpcMind.from_definition(load("res://data/npcs/cuccurullo.tres"))
	var book := AlarmBook.new()
	var alarm := book.open(Alarm.KIND_WOUND, AgentState.PLAYER_ID, &"giulia", ArmedRules.Threat.BLADE, Vector3.ZERO, &"piazza", 10.0)
	assert_eq(LawForce.hours_since_violence(cop, AgentState.PLAYER_ID, 10.02, book), INF, "nessuno gliel'ha detto")
	book.sense(alarm, cop, true, 5.0, 10.0, rng)
	assert_true(LawForce.hours_since_violence(cop, AgentState.PLAYER_ID, 10.02, book) <= LawForce.RECENT_VIOLENCE_HOURS, "adesso lo sa")

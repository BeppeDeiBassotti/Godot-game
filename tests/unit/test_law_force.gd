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

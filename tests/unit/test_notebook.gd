extends TestCase
## Il taccuino (sim/dialogue/notebook.gd): pagine fatte solo di quello che il
## giocatore sa davvero, e le voci sentite che si salvano.

const ME := AgentState.PLAYER_ID
const NAMES := {&"ernesto": "Ernesto", &"rosa": "Rosa", &"giulia": "Giulia"}

var knowledge: PlayerKnowledge


func _init() -> void:
	knowledge = PlayerKnowledge.new()


func _rumor(subject: StringName, verb: StringName, object: StringName, from: StringName, weight: float = -40.0) -> Memory:
	var m := Memory.new()
	m.subject = subject
	m.verb = verb
	m.object = object
	m.emotional_weight = weight
	m.source = Memory.Source.HEARD
	m.heard_from = from
	m.origin = from
	m.reliability = 0.6
	m.game_time = 30.0
	knowledge.hear(m)
	return m


func test_rumors_page_says_who_told_and_who_confirmed() -> void:
	var m := _rumor(&"ernesto", &"stole", &"rosa", &"giulia")
	var mine := _rumor(&"rosa", &"stole", &"giulia", ME)
	mine.origin = ME
	knowledge.confirm(m.key(), &"rosa", true)
	var rows := Notebook.rumors(knowledge, NAMES)
	assert_eq(rows.size(), 2)
	var row: Dictionary = rows.filter(func(r: Dictionary) -> bool: return r["key"] == m.key())[0]
	assert_eq(row["from"], "Giulia")
	assert_eq(row["confirmed_by"], ["Rosa"] as Array[String])
	assert_true(row["seen"] and not row["yours"])
	assert_true(String(row["text"]).begins_with("Ernesto"), row["text"])
	assert_true(float(row["solid"]) >= PlayerKnowledge.CONFIRMED_SEEN)
	var other: Dictionary = rows.filter(func(r: Dictionary) -> bool: return r["key"] == mine.key())[0]
	assert_true(other["yours"], "quella che ha inventato lui è segnata")


func test_heard_rumors_are_saved() -> void:
	var m := _rumor(&"ernesto", &"stole", &"rosa", &"giulia")
	knowledge.learn(&"incidente_74", &"rosa", 12.0)
	var again := PlayerKnowledge.from_dict(knowledge.to_dict())
	assert_true(again.rumors.knows(m.key()))
	var back := again.rumors.find_by_key(m.key())
	assert_eq(back.heard_from, &"giulia")
	assert_eq(back.source, Memory.Source.HEARD)
	assert_almost(back.emotional_weight, -40.0)
	assert_true(again.knows(&"incidente_74"))


func test_clues_have_readable_titles() -> void:
	knowledge.found_item(&"foto_nonno", 5.0)
	knowledge.learn(&"mostrato_foto_nonno_giulia", &"giulia", 6.0)
	knowledge.learn(&"incidente_74", &"rosa", 7.0)
	knowledge.learn(&"opinione_rosa_ernesto", &"rosa", 8.0)
	var rows := Notebook.clues(knowledge, NAMES, {&"incidente_74": "Nel 1974 in miniera è successo qualcosa"})
	assert_eq(rows.size(), 3, "le opinioni non sono indizi")
	assert_eq(rows[0]["title"], "Nel 1974 in miniera è successo qualcosa", "il titolo scritto nei dati vince")
	assert_eq(rows[0]["from"], "Rosa")
	assert_eq(rows[1]["title"], "Hai mostrato fotografia del nonno a Giulia")
	assert_eq(rows[2]["title"], "Hai trovato: fotografia del nonno")
	assert_eq(rows[2]["from"], "")
	var rosa: Dictionary = Notebook.people(knowledge, NAMES).filter(func(r: Dictionary) -> bool: return r["id"] == &"rosa")[0]
	assert_eq(rosa["opinions"], ["Ernesto"] as Array[String])
	assert_eq(rosa["told"].size(), 1)


func test_pending_lists_promises_and_invites() -> void:
	var rosa := NpcMind.from_definition(load("res://data/npcs/rosa.tres"))
	rosa.goals.goals.clear()
	rosa.agenda.entries.clear()
	rosa.intentions.promises[&"cipolla"] = 3
	var e := rosa.agenda.add(&"bicchiere", "Un bicchiere all'osteria", [&"bicchiere"], 68.0, 2.0)
	e["with"] = String(ME)
	var rows := Notebook.pending([rosa], 4, 60.0, NAMES)
	assert_eq(rows.size(), 2)
	assert_eq(rows[0]["kind"], &"promessa")
	assert_true(rows[0]["late"], "la scadenza è passata")
	assert_true(String(rows[0]["text"]).contains("cipolla"), rows[0]["text"])
	assert_eq(rows[1]["kind"], &"invito")
	assert_true(String(rows[1]["text"]).contains("20:00"), rows[1]["text"])


func test_contradiction_when_a_lie_can_be_confronted() -> void:
	var lie_topic := DialogueTopic.new()
	lie_topic.id = &"dove_eri"
	lie_topic.lie_teaches = [&"ernesto_dice_di_riposo"]
	var confront := DialogueTopic.new()
	confront.id = &"confronto"
	confront.question = "Mi aveva detto che era di riposo."
	confront.requires_knowledge = [&"ernesto_dice_di_riposo", &"ernesto_caposquadra_voce"]
	var book := TopicBook.new()
	book.topics = [lie_topic, confront]
	var books := {&"ernesto": book}
	knowledge.learn(&"ernesto_dice_di_riposo", &"ernesto", 1.0)
	assert_eq(Notebook.contradictions(knowledge, books, NAMES).size(), 0, "manca l'altra metà")
	knowledge.learn(&"ernesto_caposquadra_voce", &"rosa", 2.0)
	var rows := Notebook.contradictions(knowledge, books, NAMES)
	assert_eq(rows.size(), 1)
	assert_eq(rows[0]["liar"], "Ernesto")
	assert_eq(rows[0]["question"], "Mi aveva detto che era di riposo.")

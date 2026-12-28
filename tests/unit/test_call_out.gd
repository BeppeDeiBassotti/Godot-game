extends TestCase
## I dialoghi forzati (sim/dialogue/call_out.gd): l'abitante chiama il giocatore da
## qualche metro, la finestra non si chiude per una spinta, Esc vuol dire tirare dritto;
## chi mena si trattiene davanti all'appuntato e con chi è in cella (Justice.holds_back).

const P := AgentState.PLAYER_ID


func test_calls_from_the_counter_not_from_outside() -> void:
	assert_true(CallOut.can_call(6.0, true), "dal bancone, nello stesso locale")
	assert_false(CallOut.can_call(6.0, false), "da un altro edificio no")
	assert_false(CallOut.can_call(CallOut.CALL_DISTANCE + 0.5, true), "troppo lontano")


func test_forced_talk_survives_a_push() -> void:
	assert_true(CallOut.keep_distance(true) > CallOut.CALL_DISTANCE, "resta aperto oltre la chiamata")
	assert_almost(CallOut.keep_distance(false), CallOut.TALK_DISTANCE)


func test_walking_off_the_officer_is_resisting() -> void:
	var s := DialogueSession.new()
	var h := {"officer": &"cuccurullo", "culprit": P, "outcome": "", "in_cell": false}
	s.law_ask = h
	assert_true(CallOut.pending(s))
	assert_eq(CallOut.walked_off(s, WorldContext.new()), &"legge_resiste")
	assert_eq(String(h["outcome"]), LawTalk.REFUSED, "come «Io con lei non vengo»")
	assert_true(s.over)
	assert_false(CallOut.pending(s))


func test_walking_off_in_the_cell_is_silence() -> void:
	var s := DialogueSession.new()
	var h := {"officer": &"cuccurullo", "culprit": P, "outcome": "", "in_cell": true}
	s.law_ask = h
	assert_eq(CallOut.walked_off(s, WorldContext.new()), &"legge_non_creduto")
	assert_eq(String(h["outcome"]), LawTalk.NOT_BELIEVED)


func test_answered_talk_is_not_pending() -> void:
	var s := DialogueSession.new()
	s.law_ask = {"officer": &"cuccurullo", "culprit": P, "outcome": LawTalk.ACCEPTED}
	assert_false(CallOut.pending(s))
	assert_eq(CallOut.walked_off(s, WorldContext.new()), &"")
	assert_false(CallOut.pending(null))


func test_nobody_hits_through_the_bars() -> void:
	var book := LawBook.new()
	assert_false(Justice.holds_back(&"pina", P, book, &"cuccurullo"), "per strada, senza appuntato, mena")
	book.jailed[P] = {"until": 50.0}
	assert_true(Justice.holds_back(&"pina", P, book, &"cuccurullo"), "in cella no")


func test_waits_while_the_officer_talks() -> void:
	var book := LawBook.new()
	book.hearing = {"officer": &"cuccurullo", "culprit": P, "outcome": ""}
	assert_true(Justice.holds_back(&"pina", P, book, &"cuccurullo"), "l'appuntato gli sta parlando")
	assert_false(Justice.holds_back(&"cuccurullo", P, book, &"cuccurullo"), "l'appuntato non si trattiene")
	assert_false(Justice.holds_back(&"pina", &"gigi", book, &"cuccurullo"), "un altro sì che lo mena")
	book.hearing["outcome"] = LawTalk.REFUSED
	assert_false(Justice.holds_back(&"pina", P, book, &"cuccurullo"), "ha rotto il colloquio: si torna alle mani")


func test_fallback_lines_exist() -> void:
	for id: StringName in [&"soglia_ignorata", &"legge_resiste", &"legge_non_creduto"]:
		assert_true(CallOut.fallback(id) != "" and CallOut.fallback(id) != "Ehi!", String(id))
	var text: String = Justice.LINES[&"rissa_trattenuta"]
	assert_eq(text.count("[["), text.count("]]"))
	assert_eq(text.count("<<"), text.count(">>"))


## Senza prove niente cella (regola dell'utente del 15/12/2026).
func test_hearsay_is_no_proof_but_a_corpse_is() -> void:
	var m := Memory.new()
	m.verb = &"hit"
	m.source = Memory.Source.HEARD
	assert_false(Justice.proves(m), "la parola della vittima non basta")
	m.source = Memory.Source.SEEN
	assert_true(Justice.proves(m), "l'ha visto lui")
	m.verb = &"killed"
	m.source = Memory.Source.HEARD
	assert_true(Justice.proves(m), "per un morto basta il sospetto")
	assert_false(Justice.proves(null))

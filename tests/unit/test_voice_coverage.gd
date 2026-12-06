extends TestCase
## La copertura delle voci (sim/dialogue/voice_coverage.gd, scheda 19): caselle, fondo
## nello stato peggiore, doppioni.

const ROLES: Array[StringName] = [&"casa", &"fuori"]


func _line(situation: StringName, text: String, npc: StringName = &"rosa") -> DialogueLine:
	var l := DialogueLine.new()
	l.situation = situation
	l.text = text
	l.npc_id = npc
	return l


func _friend(l: DialogueLine) -> DialogueLine:
	l.min_affection = 30.0
	return l


func test_keys_follow_the_generator() -> void:
	var l := _line(&"lamentela", "Ho fame.")
	l.need_id = &"fame"
	assert_eq(VoiceCoverage.key_of(l), "lamentela:fame")
	var o := _line(&"opinione", "Ernesto è un orso.")
	o.about_id = &"ernesto"
	assert_eq(VoiceCoverage.key_of(o), "opinione@su=ernesto")
	assert_eq(VoiceCoverage.situation_of("lamentela:fame"), "lamentela")
	assert_eq(VoiceCoverage.situation_of("opinione@su=ernesto"), "opinione")


func test_missing_thin_and_full() -> void:
	var lines: Array[DialogueLine] = [
		_line(&"rifiuto", "No."), _line(&"rifiuto", "Non insistere."),
		_line(&"basta", "Basta."),
		_line(&"saluto", "Ciao."), _line(&"saluto", "Salve."),
	]
	var required: Array[String] = ["rifiuto", "basta", "saluto", "congedo"]
	var r := VoiceCoverage.report(&"rosa", lines, required, ROLES)
	assert_eq(r["missing"], ["congedo"] as Array[String], "senza frasi sue")
	assert_eq(r["full"], 1, "solo il rifiuto è pieno")
	assert_eq(r["thin"].size(), 2, "una sola per basta, due saluti su quattro")
	for t: Dictionary in r["thin"]:
		if t["key"] == "saluto":
			assert_eq(t["wanted"], VoiceCoverage.MIN_FREQUENT, "il saluto si sente spesso")
			assert_eq(t["count"], 2)
		else:
			assert_eq(t["count"], 1)
	assert_almost(VoiceCoverage.percent(r), 25.0)


func test_lines_of_others_do_not_count() -> void:
	var lines: Array[DialogueLine] = [_line(&"rifiuto", "No.", &"ernesto"), _line(&"rifiuto", "Mai.", &"")]
	var r := VoiceCoverage.report(&"rosa", lines, ["rifiuto"] as Array[String], ROLES)
	assert_eq(r["missing"].size(), 1, "le frasi comuni e quelle degli altri non sono sue")


func test_variants_count_as_lines() -> void:
	assert_eq(VoiceCoverage.forms("Ciao."), 1)
	assert_eq(VoiceCoverage.forms("[[Ciao|Salve|Ehilà]], [[tesoro|caro]]."), 6)
	var lines: Array[DialogueLine] = [_line(&"rifiuto", "[[No|Mai|Neanche morta]].")]
	var r := VoiceCoverage.report(&"rosa", lines, ["rifiuto"] as Array[String], ROLES)
	assert_eq(r["full"], 1, "tre varianti sono tre battute all'orecchio")


func test_hole_when_every_line_has_a_condition() -> void:
	# tre saluti, tutti da amici: con un forestiero non ne resta nessuno
	var lines: Array[DialogueLine] = [
		_friend(_line(&"rifiuto", "A te lo direi, ma no.")), _friend(_line(&"rifiuto", "Tesoro, no.")),
	]
	var r := VoiceCoverage.report(&"rosa", lines, ["rifiuto"] as Array[String], ROLES)
	assert_eq(r["holes"].size(), 1)
	assert_eq(r["full"], 0)
	assert_true(String(r["holes"][0]["state"]).contains("nemico") or String(r["holes"][0]["state"]) != "", "dice in che stato manca")


func test_floor_is_the_worst_state() -> void:
	var night := _line(&"rifiuto", "A quest'ora no.")
	night.from_hour = 21.0
	night.to_hour = 5.0
	var home := _line(&"rifiuto", "In casa mia no.")
	home.role = &"casa"
	var lines: Array[DialogueLine] = [_line(&"rifiuto", "No."), _line(&"rifiuto", "Proprio no."), night, home]
	var bottom := VoiceCoverage.floor_of(lines, ROLES)
	assert_eq(bottom["count"], 2, "di giorno e fuori casa restano le due di sempre")
	assert_true(String(bottom["state"]).contains("in giro"), "lo stato peggiore è fuori casa: %s" % bottom["state"])


func test_bonus_lines_do_not_hold_a_box() -> void:
	var grudge := _line(&"rifiuto", "Dopo quello che hai detto, no.")
	grudge.remembers_verb = &"insulted"
	var lines: Array[DialogueLine] = [grudge]
	var r := VoiceCoverage.report(&"rosa", lines, ["rifiuto"] as Array[String], ROLES)
	assert_eq(r["holes"].size(), 1, "una frase legata a un torto non regge la casella da sola")


func test_generic_complaint_covers_each_need() -> void:
	var lines: Array[DialogueLine] = [_line(&"lamentela", "Non sto bene."), _line(&"lamentela", "Oggi non va.")]
	var r := VoiceCoverage.report(&"rosa", lines, ["lamentela:fame"] as Array[String], ROLES)
	assert_eq(r["full"], 1)


func test_repeats_same_and_near() -> void:
	var lines: Array[DialogueLine] = [
		_line(&"rifiuto", "Non sono cose che ti riguardano, tesoro."),
		_line(&"basta", "Non sono cose che ti riguardano, tesoro!"),
		_line(&"congedo", "Torna quando vuoi, la porta è sempre aperta per te."),
		_line(&"congedo", "Torna quando vuoi, la porta è sempre aperta, per te."),
		_line(&"congedo", "Ciao, e salutami tua madre."),
		_line(&"saluto", "Mh."), _line(&"chiacchiera", "Mh."),
	]
	var found := VoiceCoverage.repeats(VoiceCoverage.boxes(&"rosa", lines))
	assert_eq(found.size(), 2, "una identica tra due caselle, una identica nella stessa; 'Mh.' non conta")
	for x: Dictionary in found:
		assert_true(x["same"], "a parte la punteggiatura sono la stessa frase")
	var near: Array[DialogueLine] = [
		_line(&"congedo", "Torna quando vuoi, la porta dell'osteria resta aperta."),
		_line(&"congedo", "Torna quando vuoi: la porta dell'osteria resta sempre aperta."),
	]
	var almost := VoiceCoverage.repeats(VoiceCoverage.boxes(&"rosa", near))
	assert_eq(almost.size(), 1)
	assert_false(almost[0]["same"], "quasi uguali, non identiche")


func test_shared_between_villagers() -> void:
	var voices := {
		&"rosa": VoiceCoverage.boxes(&"rosa", [_line(&"rifiuto", "Non sono cose che ti riguardano.")] as Array[DialogueLine]),
		&"gigi": VoiceCoverage.boxes(&"gigi", [_line(&"basta", "Non sono cose che ti riguardano!", &"gigi"), _line(&"saluto", "Oh.", &"gigi")] as Array[DialogueLine]),
	}
	var shared := VoiceCoverage.shared(voices)
	assert_eq(shared.size(), 1)
	assert_eq(shared[0]["who"].size(), 2)


func test_real_voices_load_and_measure() -> void:
	# la voce vera di Rosa: il rapporto si fa e ha il saluto tra le caselle coperte
	var voice: VoiceProfile = load("res://data/dialogue/voci/rosa.tres")
	assert_not_null(voice)
	var r := VoiceCoverage.report(&"rosa", voice.book.lines, ["saluto", "situazione_che_non_esiste"] as Array[String], [&"casa", &"fuori", &"lavoro", &"ospite"] as Array[StringName])
	assert_eq(r["missing"], ["situazione_che_non_esiste"] as Array[String])
	assert_true(r["lines"] > 100, "Rosa ha centinaia di frasi sue")


## P5: con una memoria lunga chi ha tre frasi per una situazione le dice tutte prima di
## ripeterne una, e poi riparte da quella detta da più tempo.
func test_lines_are_all_said_before_one_comes_back() -> void:
	var book := PhraseBook.new()
	for text: String in ["Prima frase di prova.", "Seconda frase di prova.", "Terza frase di prova."]:
		var line := DialogueLine.new()
		line.situation = &"chiacchiera"
		line.npc_id = &"abitante_a"
		line.text = text
		book.lines.append(line)
	var mind := NpcMind.new()
	mind.npc_id = &"abitante_a"
	var rng := seeded_rng()
	var order: Array[StringName] = []
	for i in 9:
		# in mezzo dice altro, come in una chiacchierata vera
		for j in 5:
			PlayerTalk.note_said(mind, StringName("altro %d %d" % [i, j]))
		var said := PhraseBook.pick([book], &"chiacchiera", mind, 10.0, rng)
		PlayerTalk.note_said(mind, StringName(said.text))
		order.append(StringName(said.text))
	for i in range(0, 9, 3):
		var trio := {order[i]: true, order[i + 1]: true, order[i + 2]: true}
		assert_eq(trio.size(), 3, "tre frasi diverse prima di ripetersi: %s" % [order.slice(i, i + 3)])
	for i in range(3, 9):
		assert_eq(order[i], order[i - 3], "riparte da quella detta da più tempo")


func test_a_line_said_again_is_remembered_once() -> void:
	var mind := NpcMind.new()
	PlayerTalk.note_said(mind, &"a")
	PlayerTalk.note_said(mind, &"b")
	PlayerTalk.note_said(mind, &"a")
	assert_eq(mind.recent_lines, [&"b", &"a"] as Array[StringName])
	for i in PlayerTalk.MEMORY_OF_LINES + 5:
		PlayerTalk.note_said(mind, StringName("n%d" % i))
	assert_eq(mind.recent_lines.size(), PlayerTalk.MEMORY_OF_LINES)

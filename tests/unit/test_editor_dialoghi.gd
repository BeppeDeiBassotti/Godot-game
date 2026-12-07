extends TestCase
## I dati dell'editor dei dialoghi (addons/editor_dialoghi): le frasi e gli argomenti di
## Bill come file di dati (DialogueSources) e la mappa delle scene in Ink (InkMap).

const INK := """# scena: prova
VAR soldi = 0
-> apre

=== apre ===
Bill: "Capo."
// una nota
* [Per cosa? #stima +5] -> bambola
* [Niente.] -> END

=== bambola ===
Bill: "Una bambola." #faccia triste
* [Tieni. #serve soldi >= 13]
  {riuscita: -> si | -> no}

=== si ===
Bill: "Grazie." #finale si #stima +30
-> END

=== no ===
Bill: "Peccato." #finale no #stima -1
-> END
"""


func test_le_frasi_di_bill_sono_dati_e_ci_sono_tutte() -> void:
	var lines := DialogueSources.load_lines(&"bill")
	assert_true(lines.size() > 400, "situazioni: %d" % lines.size())
	assert_true(lines.has("saluto"))
	var voice := load("res://data/dialogue/voci/bill.tres") as VoiceProfile
	var n := 0
	for key: String in lines:
		n += (lines[key] as Array).size()
		assert_eq(DialogueSources.check_key(key), "", key)
	assert_eq(voice.book.lines.size(), n, "il frasario del gioco viene dai dati")
	assert_true(DialogueSources.editable_npcs().has(&"bill"))


func test_chiavi_controllate_e_dette_a_parole() -> void:
	assert_eq(DialogueSources.check_key("saluto@notte@su=rosa+"), "")
	assert_true(DialogueSources.check_key("saluto@tardi").contains("tardi"))
	assert_true(DialogueSources.check_key("saluto bello") != "")
	assert_eq(DialogueSources.describe_key("saluto@notte@su=rosa+"), "saluto · di notte · parlando di rosa (se gli piace)")


func test_argomenti_andata_e_ritorno() -> void:
	var dicts := DialogueSources.load_topic_dicts(&"bill")
	assert_eq(dicts.size(), 8)
	assert_eq(DialogueSources.check_topics(dicts).size(), 0)
	for d in dicts:
		var t := DialogueSources.topic_from_dict(d)
		assert_eq(DialogueSources.topic_to_dict(t), d, "argomento %s" % d["id"])
	var lattina := DialogueSources.topic_from_dict(dicts.filter(func(x: Dictionary) -> bool: return x["id"] == "b_lattina")[0])
	assert_eq(lattina.secret_id, &"lattina")
	assert_true(lattina.teaches_truth.has(&"bill_figlia"))
	var book := load("res://data/dialogue/argomenti/bill.tres") as TopicBook
	assert_eq(book.topics.size(), 8)


func test_argomenti_sbagliati() -> void:
	var bad: Array[Dictionary] = [{"id": "a"}, {"id": "a"}, {"id": "b", "parent_id": "zzz"}, {"id": "con spazio"}]
	var problems := DialogueSources.check_topics(bad)
	assert_eq(problems.size(), 3, str(problems))


func test_mappa_di_una_scena_in_ink() -> void:
	var m := InkMap.parse(INK)
	assert_eq(Array(m.names()), ["apre", "bambola", "si", "no"])
	assert_eq(m.start(), "apre")
	var c := m.choices("apre")
	assert_eq(c.size(), 2)
	assert_eq(c[0]["text"], "Per cosa?")
	assert_eq(Array(c[0]["tags"]), ["stima +5"])
	assert_eq(c[0]["targets"], ["bambola"])
	assert_eq(c[1]["targets"], [], "END non è un riquadro")
	assert_eq(m.choices("bambola")[0]["targets"], ["si", "no"], "anche le righe sotto la scelta")
	assert_eq(m.ending("si"), "si")
	assert_eq(Array(m.lines_of("bambola")), ["Bill: \"Una bambola.\""])
	assert_eq(m.to_text(), INK, "riscrive il file uguale")


func test_cambiare_la_mappa() -> void:
	var m := InkMap.parse(INK)
	m.set_choice_target("apre", 1, "no")
	assert_eq(m.choices("apre")[1]["targets"], ["no"])
	var nuovo := m.add_knot("altra strada")
	assert_eq(nuovo, "altra_strada")
	m.add_choice("apre", "E poi?", nuovo)
	assert_eq(m.choices("apre")[2]["targets"], ["altra_strada"])
	m.set_body("si", "Bill: \"Grazie mille.\" #finale si #stima +30\n-> END")
	assert_eq(Array(m.lines_of("si")), ["Bill: \"Grazie mille.\""])
	m.remove_knot("no")
	assert_false(m.names().has("no"))
	var again := InkMap.parse(m.to_text())
	assert_eq(Array(again.names()), Array(m.names()))
	assert_true(again.to_text().contains("* [E poi?] -> altra_strada"))


func test_la_scena_vera_di_bill_si_legge() -> void:
	var m := InkMap.parse(FileAccess.get_file_as_string("res://data/dialogue/ink/sei_anni.ink"))
	assert_eq(m.start(), "apre")
	assert_eq(m.knots.size(), 8)
	assert_eq(m.choices("apre").size(), 3)
	assert_eq(m.to_text(), FileAccess.get_file_as_string("res://data/dialogue/ink/sei_anni.ink"))

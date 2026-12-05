extends TestCase
## I titoli del taccuino (sim/dialogue/notebook_titles.gd) e le parole della
## finestra (Notebook.when, due_text, solid_word): ogni fatto degli argomenti scritti ha un titolo
## leggibile, e date, scadenze e solidità si leggono come in un taccuino.

const NPCS := [&"ernesto", &"rosa", &"don_livio", &"giulia", &"ottavio", &"ines", &"michele", &"gigi", &"pina", &"nino", &"aldo", &"chiara", &"ettore", &"toni", &"cuccurullo", &"bill"]


func test_every_fact_of_the_topics_has_a_title() -> void:
	for id: StringName in NPCS:
		var book: TopicBook = load("res://data/dialogue/argomenti/%s.tres" % id)
		for t: DialogueTopic in book.topics:
			var facts: Array[StringName] = []
			facts.append_array(t.teaches_surface)
			facts.append_array(t.teaches_half)
			facts.append_array(t.teaches_truth)
			facts.append_array(t.lie_teaches)
			facts.append_array(t.requires_knowledge)
			facts.append_array(t.hidden_by_knowledge)
			for f in facts:
				if String(f).begins_with(Notebook.ITEM):
					continue  # si intitola da sé
				assert_true(NotebookTitles.TITLES.has(f), "%s: manca il titolo di %s" % [id, f])


func test_titles_are_used_and_read_well() -> void:
	for f: StringName in NotebookTitles.TITLES:
		var title := Notebook.title(f, {}, NotebookTitles.TITLES)
		assert_eq(title, NotebookTitles.TITLES[f])
		assert_false(title.contains("_") or title.ends_with("."), "titolo: " + title)
		assert_eq(title.left(1), title.left(1).to_upper(), "maiuscola: " + title)


func test_lie_page_names_the_liar_with_a_title() -> void:
	var k := PlayerKnowledge.new()
	k.learn(&"ernesto_dice_di_riposo", &"ernesto", 10.0)
	k.learn(&"ernesto_caposquadra_voce", &"rosa", 12.0)
	var books := {&"ernesto": load("res://data/dialogue/argomenti/ernesto.tres") as TopicBook}
	var rows := Notebook.contradictions(k, books, {&"ernesto": "Ernesto", &"rosa": "Rosa"}, NotebookTitles.TITLES)
	assert_false(rows.is_empty())
	assert_eq(rows[0]["liar"], "Ernesto")
	assert_eq(rows[0]["lie"], NotebookTitles.TITLES[&"ernesto_dice_di_riposo"])


func test_when_reads_like_a_notebook() -> void:
	var now := 2 * 24.0 + 15.0  # giorno 3, ore 15
	assert_eq(Notebook.when(now - 1.5, now), "oggi, 13:30")
	assert_eq(Notebook.when(24.0 + 9.0, now), "ieri, 9:00")
	assert_eq(Notebook.when(5.0, now), "giorno 1")


func test_due_and_solid_words() -> void:
	assert_eq(Notebook.due_text(0, 3, false), "senza scadenza")
	assert_eq(Notebook.due_text(3, 3, false), "entro oggi")
	assert_eq(Notebook.due_text(4, 3, false), "entro domani")
	assert_eq(Notebook.due_text(6, 3, false), "entro il giorno 6")
	assert_eq(Notebook.due_text(2, 3, true), "scaduta: giorno 2")
	assert_eq(Notebook.solid_word(0.9), "bene")
	assert_eq(Notebook.solid_word(0.5), "così così")
	assert_eq(Notebook.solid_word(0.1), "poco")

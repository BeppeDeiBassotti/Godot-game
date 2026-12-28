extends TestCase
## Il registro della partita (sim/diagnostics/event_log.gd): ripetizioni, vista eventi,
## conti dei problemi, abitanti che cambiano idea, scatti e lentezze.


func test_same_line_soon_counts_instead_of_repeating() -> void:
	var rec := EventLog.new()
	assert_not_null(rec.add(EventLog.Kind.BLOCCO, "Rosa ferma", "g1 10:00", 0))
	assert_eq(rec.add(EventLog.Kind.BLOCCO, "Rosa ferma", "g1 10:00", 3000), null, "ripetuta subito: niente riga nuova")
	assert_eq(rec.entries.size(), 1)
	assert_eq(rec.entries[0].count, 2)
	assert_true(EventLog.panel_line(rec.entries[0]).ends_with("×2"), "la finestra mostra il conto")
	assert_not_null(rec.add(EventLog.Kind.BLOCCO, "Rosa ferma", "g1 11:00", 3000 + EventLog.REPEAT_MS + 1), "dopo un po' è una riga nuova")


func test_events_view_skips_actions_and_hours() -> void:
	var rec := EventLog.new()
	rec.add(EventLog.Kind.AZIONE, "Ernesto: Orto", "g1 08:00", 0)
	rec.add(EventLog.Kind.EVENTO, "furto", "g1 08:01", 1)
	rec.add(EventLog.Kind.ORA, "— sono le 9 —", "g1 09:00", 2)
	assert_eq(rec.recent(10, false).size(), 1)
	assert_eq(rec.recent(10, true).size(), 3)
	assert_eq(rec.recent(2, true)[0].text, "furto", "le ultime due, in ordine")


func test_problem_count_and_summary() -> void:
	var rec := EventLog.new()
	rec.add(EventLog.Kind.ERRORE, "a", "g1 08:00", 0)
	rec.add(EventLog.Kind.ERRORE, "a", "g1 08:00", 1)
	rec.add(EventLog.Kind.EVENTO, "b", "g1 08:00", 2)
	rec.add(EventLog.Kind.IA, "c", "g1 08:00", 3)
	assert_eq(rec.problem_count(), 3, "le ripetizioni contano, i fatti no")
	assert_true(rec.summary().contains("ERRORE 2"))
	assert_eq(EventLog.file_line(rec.entries[0]), "g1 08:00  ERRORE  a")


func test_keeps_only_last_entries() -> void:
	var rec := EventLog.new()
	for i in EventLog.KEEP + 30:
		rec.add(EventLog.Kind.EVENTO, "fatto %d" % i, "g1 08:00", i)
	assert_eq(rec.entries.size(), EventLog.KEEP)
	assert_eq(rec.entries[-1].text, "fatto %d" % (EventLog.KEEP + 29))


func test_flip_watch_warns_once_for_many_changes() -> void:
	var w := EventLog.FlipWatch.new()
	var warned := ""
	for i in EventLog.FlipWatch.LIMIT:
		warned = w.changed(&"rosa", "orto" if i % 2 == 0 else "osteria", i * 1000)
	assert_true(warned.contains("orto → osteria"), "troppi cambi in poco tempo")
	assert_eq(w.changed(&"rosa", "orto", 7000), "", "un avviso solo per un po'")
	var calm := EventLog.FlipWatch.new()
	for i in EventLog.FlipWatch.LIMIT:
		warned = calm.changed(&"ernesto", "a%d" % i, i * 60000)
	assert_eq(warned, "", "cambi lontani nel tempo vanno bene")


func test_frame_watch_hitch_and_slow() -> void:
	var w := EventLog.FrameWatch.new()
	assert_true(w.frame(0.5).begins_with("scatto"), "un fotogramma di mezzo secondo")
	assert_eq(w.frame(0.5), "", "il secondo scatto subito dopo non si ripete")
	var said := ""
	for i in 200:
		var s := w.frame(0.05)  # 20 fotogrammi al secondo
		if s != "":
			said = s
	assert_true(said.contains("lento"), "20 fps per qualche secondo")
	var fast := EventLog.FrameWatch.new()
	said = ""
	for i in 600:
		var s := fast.frame(1.0 / 60.0)
		if s != "":
			said = s
	assert_eq(said, "", "a 60 fps niente")


func test_since_gives_only_new_lines_with_who() -> void:
	var rec := EventLog.new()
	rec.add(EventLog.Kind.VEDE, "Rosa vede te", "g1 08:00", 0, [&"rosa", &"player"] as Array[StringName])
	var first := rec.since(0)
	assert_eq(first.size(), 1)
	assert_eq(first[0]["tipo"], "vede")
	assert_true((first[0]["chi"] as Array).has(&"rosa"))
	rec.add(EventLog.Kind.SENTE, "Bill sente sparo", "g1 08:01", 1, [&"bill"] as Array[StringName])
	assert_eq(rec.since(int(first[0]["serial"])).size(), 1, "solo la riga nuova")
	assert_eq(rec.recent(10, true, &"bill").size(), 1, "filtro su un abitante")


func test_sphere_lines_have_their_tag_and_survive_a_big_file() -> void:
	var rec := EventLog.new()
	rec.add(EventLog.Kind.SFERA, "Domanda: perché Rosa scappa?", "g1 09:00", 0)
	assert_eq(rec.since(0)[0]["tipo"], "sfera")
	assert_true(EventLog.file_line(rec.entries[0]).contains("SFERA"))
	assert_true(EventLog.KEEP_WHEN_BIG.has(EventLog.Kind.SFERA), "la chat con la sfera resta anche nel file grande")
	assert_false(EventLog.PROBLEMS.has(EventLog.Kind.SFERA), "una domanda non è un problema")

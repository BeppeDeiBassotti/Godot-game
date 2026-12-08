extends TestCase
## Le frasi dette una dietro l'altra si mostrano una alla volta (DialogueSession.then, DialogueSession.beat_pages).


func test_then_tiene_le_frasi_separate() -> void:
	var s := DialogueSession.new()
	s.npc_line = "Oh, lo sbirro ce l'ha con me."
	s.then("Io sono Bill, capo.")
	s.then("E tu?")
	assert_eq(s.npc_line, "Oh, lo sbirro ce l'ha con me. Io sono Bill, capo. E tu?")
	assert_eq(s.npc_beats.size(), 3)
	s.npc_line = "Basta."
	assert_eq(s.npc_beats.size(), 1, "una battuta nuova ricomincia da una frase sola")


func test_le_frasi_corte_restano_con_la_successiva() -> void:
	var s := DialogueSession.new()
	s.npc_line = "Ehi, capo."
	s.then("Io sono Bill e abito sotto la lamiera.")
	s.then("E tu? Ce l'hai un nome?")
	var pages := DialogueSession.beat_pages(s.npc_beats, s.npc_line)
	assert_eq(pages.size(), 2)
	assert_eq(pages[0], "Ehi, capo. Io sono Bill e abito sotto la lamiera.")


func test_una_battuta_cambiata_a_mano_resta_intera() -> void:
	var pages := DialogueSession.beat_pages(PackedStringArray(["Uno due tre.", "Quattro cinque sei."]), "Altro testo")
	assert_eq(pages.size(), 1)
	assert_eq(pages[0], "Altro testo")

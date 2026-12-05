extends TestCase
## Le bacheche del paese (NoticeBoard): cosa c'è appeso.


func test_village_board_has_week_and_notices() -> void:
	var sheets := NoticeBoard.sheets(NoticeBoard.VILLAGE, [] as Array[OrdinanceDefinition], 4, {})
	assert_eq(String(sheets[0]["title"]), "Questa settimana")
	var week: Array = sheets[0]["rows"]
	assert_true(String(week[0]).begins_with("Oggi"), "si comincia da oggi")
	assert_true(String(week[0]).contains("Carte"), "il giorno 4 è giovedì: le carte")
	assert_eq(String(sheets[-1]["title"]), "Avvisi")


func test_ordinance_board_says_when_empty() -> void:
	var sheets := NoticeBoard.sheets(NoticeBoard.ORDINANCES, [] as Array[OrdinanceDefinition], 1, {})
	assert_eq((sheets[0]["rows"] as Array).size(), 1)
	assert_true(String(sheets[0]["rows"][0]).contains("nessuna"))

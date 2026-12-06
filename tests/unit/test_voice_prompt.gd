extends TestCase
## La voce con un LLM locale (VoicePrompt): nelle istruzioni al modello entra solo
## quello che l'intesa concede; le verità sopra il livello non ci arrivano mai.

const DEF: NpcDefinition = preload("res://data/npcs/bill.tres")
const TOPICS: TopicBook = preload("res://data/dialogue/argomenti/bill.tres")


func _prompt(rapport: float) -> String:
	return VoicePrompt.system_prompt(DEF, VoiceProfile.for_npc(&"bill"), TOPICS, rapport, seeded_rng())


func test_low_rapport_hides_the_truth() -> void:
	var p := _prompt(0.0)
	assert_false(p.contains("Guglielmo"), "il nome vero di Bill non deve arrivare al modello")
	assert_false(p.contains("Ernesto"), "chi gli vende la roba non deve arrivare al modello")
	assert_true(p.contains("La corriera è la mia famiglia"), "la facciata sì")
	assert_true(p.contains("Sono di passaggio"), "la bugia pronta per chi insiste")


func test_high_rapport_lets_the_truth_in() -> void:
	var p := _prompt(80.0)
	assert_true(p.contains("Guglielmo Ferraris"), "da amico dice chi è")
	assert_false(p.contains("Su questo non dire di più. Se insistono"), "niente bugie da amico")


func test_prompt_has_voice_and_rules() -> void:
	var p := _prompt(10.0)
	assert_true(p.contains("Bill"))
	assert_true(p.contains("capo"), "gli esempi di voce ci sono")
	assert_false(p.contains("{"), "nessun segnaposto rimasto")
	assert_eq(p, _prompt(10.0), "stesso seme, stesse istruzioni")


func test_messages_keep_recent_history() -> void:
	var history: Array = []
	for i in 20:
		history.append({"role": "user" if i % 2 == 0 else "assistant", "content": str(i)})
	var msgs := VoicePrompt.messages("sys", history, " ciao ")
	assert_eq(msgs.size(), 1 + VoicePrompt.HISTORY_MESSAGES + 1)
	assert_eq(str((msgs[0] as Dictionary).role), "system")
	assert_eq(str((msgs.back() as Dictionary).content), "ciao")


func test_clean_strips_noise() -> void:
	var raw := "<think>devo stare attento</think>Bill: *si gratta la testa* \"Capo. Capo. Un euro?\""
	assert_eq(VoicePrompt.clean(raw, "Bill"), "Capo. Capo. Un euro?")
	assert_eq(VoicePrompt.clean("<think>non finisce mai", "Bill"), "")


func test_clean_cuts_long_replies_at_a_sentence() -> void:
	var raw := ""
	for i in 30:
		raw += "Questa è una frase di Bill. "
	var t := VoicePrompt.clean(raw, "Bill")
	assert_true(t.length() <= VoicePrompt.MAX_REPLY_CHARS)
	assert_true(t.ends_with("."))


func test_situation_goes_in_when_given() -> void:
	var p := VoicePrompt.system_prompt(DEF, VoiceProfile.for_npc(&"bill"), TOPICS, 10.0, seeded_rng(), "Ti hanno appena dato cinque euro.")
	assert_true(p.contains("COSA STA SUCCEDENDO ADESSO"))
	assert_true(p.contains("cinque euro"))
	assert_false(_prompt(10.0).contains("COSA STA SUCCEDENDO ADESSO"))

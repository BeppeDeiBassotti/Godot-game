class_name MemoryText
extends RefCounted
## Trasforma un ricordo (Memory) in una frase da dire, per raccontare le voci
## nel dialogo: "il forestiero ha parlato con Ernesto in piazza".
## Logica pura: i nomi arrivano da fuori (id -> nome visibile).

## Come si dice ogni verbo. {s} = chi, {o} = cosa/chi, {luogo} = " in piazza" o "".
## Un verbo nuovo usato con RumorBus.make_fact() va aggiunto qui.
const VERBS := {
	&"talked_to": "{s} ha parlato con {o}{luogo}",
	&"insulted": "{s} ha insultato {o}{luogo}",
	&"took": "{s} ha preso {o}{luogo}",
	&"stole": "{s} ha rubato {o}{luogo}",
	&"went_to": "hanno visto {s} andare verso {o}",
	&"lied_about": "{s} ha mentito su {o}",
	&"gave": "{s} ha regalato {o}{luogo}",
	&"asked_about": "{s} fa un sacco di domande su {o}",
	&"night_at_mine": "{s} va di notte alla miniera",
	&"sells": "{s} sta vendendo {o} di nascosto",
	&"reads_mail": "{s} apre la posta degli altri",
	&"hides": "{s} nasconde {o} in casa",
	&"talks_to_goat": "{s} parla con le capre, e le capre rispondono",
	&"debts": "{s} è pieno di debiti",
	&"missing_key": "{s} non trova più la {o}",
	&"forced_lock": "{s} ha forzato la serratura{luogo}",
	&"picked_lock": "{s} armeggiava con la serratura{luogo}",
	&"opened_window": "{s} ha aperto una finestra{luogo}",
	&"climbed_window": "{s} è passato dalla finestra{luogo}",
	&"stole_from": "{s} ha rubato a {o}{luogo}",
	&"missing_item": "{s} ha fatto sparire {o}{luogo}",
	&"missed": "{s} oggi ha saltato un impegno ({o})",
	&"achieved": "{s} ce l'ha fatta: {o}",
	&"gave_up_on": "{s} ha lasciato perdere: {o}",
	&"comforted": "{s} è stato vicino a {o} in un brutto momento",
	&"stuck_on": "{s} è fermo con una cosa a cui teneva: {o}",
	&"visited": "{s} è passato a trovare {o}",
	&"thanked": "{s} ha ringraziato {o}",
	&"made_peace": "{s} ha fatto pace con {o}",
	&"kept_company": "{s} ha bevuto un bicchiere con {o}",
	&"traded_with": "{s} ha fatto un affare con {o}",
	&"lowballed": "{s} ha offerto una miseria a {o}",
	&"stood_up": "{s} ha dato buca a {o}",
	&"turned_down": "{s} ha detto di no a un invito di {o}",
	&"badmouthed": "{s} ha parlato male di {o}",
	&"helped": "{s} ha dato una mano a {o}",
	&"broke_promise": "{s} aveva promesso di portare una cosa e non si è visto ({o})",
	&"told_off": "{s} è andato a dirne quattro a {o}",
	&"entered_home": "{s} è entrato in casa di {o}",
	&"made_a_scene": "{s} ha fatto una scenata a {o} davanti a tutti{luogo}",
	&"treated": "{s} ha offerto da bere a tutti{luogo}",
	&"calmed": "{s} ha messo una buona parola per {o}",
	&"invites_all": "stasera da {s} c'è la {o}: sono invitati tutti",
	&"goat_missing": "Ginevra, la capra di {s}, è sparita dalla stalla",
	&"goat_back": "Ginevra, la capra di {s}, è tornata da sola",
	&"suspected": "dicono che {s} c'entri con la sparizione di {o}",
	&"rang_alone": "stanotte la campana ha suonato da sola",
	&"saw_zombie": "uno di quelli del bosco è sceso in paese, l'hanno visto{luogo}",
	&"came_armed": "{s} gira con un'arma in mano{luogo}",
	&"together_with": "{s} e {o} stanno insieme",
	&"broke_up_with": "{s} ha lasciato {o}",
	&"fancies": "{s} ha un debole per {o}",
	&"let_down": "{s} ha detto di no a {o}",
	&"carries_item_of": "{s} gira con roba di {o}",
	&"gave_back": "{s} ha reso a {o} quello che era suo",
	&"said_found": "{s} dice di aver trovato per terra una cosa di {o}{luogo}",
	&"said_given": "{s} ha una cosa d'altri e dice che gliel'ha data {o}",
	&"said_mine": "{s} dice che è sua una cosa di {o}",
	&"passed_on": "{s} avrebbe dato via roba di {o}",
	&"threatened": "{s} ha minacciato {o}{luogo}",
	&"accused": "{s} ha dato del delinquente a {o}",
	&"flirted_with": "{s} ha fatto il filo a {o}",
	&"cursed_at": "{s} ha coperto di insulti {o}",
	&"hit": "{s} ha messo le mani addosso a {o}{luogo}",
	&"knocked_out": "{s} ha pestato {o} fino a lasciarlo a terra{luogo}",
	&"nearly_killed": "{s} ha quasi ammazzato {o}{luogo}",
	&"killed": "{s} ha ammazzato {o}{luogo}",
	&"saved": "{s} ha salvato la vita a {o}{luogo}",
	&"died": "{s} è morto{luogo}",
	&"shots_fired": "{s} ha sparato in paese{luogo}",
	&"blew_up": "{s} ha fatto saltare qualcosa: un botto da far tremare i vetri{luogo}",
	&"hurt_animal": "{s} ha ferito una bestia di {o}{luogo}",
	&"killed_animal": "{s} ha ammazzato una bestia di {o}{luogo}",
}


## `names`: id -> nome da mostrare (gli NPC). Il giocatore è sempre "il forestiero".
static func describe(m: Memory, names: Dictionary) -> String:
	var template: String = VERBS.get(m.verb, "{s} e {o}: qualcosa è successo{luogo}")
	var place := "" if m.place == &"" else " (%s)" % pretty(m.place)
	return template.format({
		"s": name_of(m.subject, names),
		"o": name_of(m.object, names),
		"luogo": place,
	})


static func name_of(id: StringName, names: Dictionary) -> String:
	if id == AgentState.PLAYER_ID:
		return "il forestiero"
	if names.has(id):
		return String(names[id])
	return pretty(id)


## &"casa_ernesto" -> "casa ernesto"
static func pretty(id: StringName) -> String:
	return String(id).replace("_", " ")


## "quella pistola", "quel coltello", "quell'accetta", "quello zaino": il nome di un
## oggetto con il dimostrativo giusto, in minuscolo. Il genere si indovina dalla prima
## parola (finisce in -a = femminile), con le eccezioni in FEMININE.
const FEMININE: Array[String] = ["chiave", "croce", "carne"]

static func that(item_name: String) -> String:
	var n := item_name.to_lower()
	var first := n.get_slice(" ", 0)
	if first == "":
		return "quella roba"
	var vowel := "aeiou".contains(first[0])
	if first.ends_with("a") or FEMININE.has(first):
		return ("quell'" if vowel else "quella ") + n
	if vowel:
		return "quell'" + n
	var harsh := first[0] == "z" or (first[0] == "s" and first.length() > 1 and not "aeiou".contains(first[1]))
	return ("quello " if harsh else "quel ") + n

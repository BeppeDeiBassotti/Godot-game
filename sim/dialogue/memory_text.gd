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
	&"talks_to_goat": "{s} parla con la sua capra, e la capra risponde",
	&"debts": "{s} è pieno di debiti",
	&"left_unpaid": "{s} non ha pagato quello che deve a {o}",
	&"drinks_again": "{s} ha ripreso a bere", &"made_relapse": "{s} ha rimesso il bicchiere in mano a {o}",
	&"paid_back": "{s} ha saldato il suo debito con {o}",
	&"lent_money": "{s} ha prestato dei soldi a {o}",
	&"forgave_debt": "{s} ha condonato un debito a {o}",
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
	&"complimented": "{s} ha fatto un complimento a {o}",
	&"amused": "{s} ha fatto ridere {o}",
	&"shared_interest": "{s} ha chiacchierato con {o} di una cosa che gli piace",
	&"chatted_nicely": "{s} ha fatto due belle chiacchiere con {o}",
	&"pestered": "{s} ha trattenuto {o} quando aveva fretta",
	&"traded_with": "{s} ha fatto un affare con {o}",
	&"lowballed": "{s} ha offerto una miseria a {o}",
	&"stood_up": "{s} ha dato buca a {o}",
	&"turned_down": "{s} ha detto di no a un invito di {o}",
	&"badmouthed": "{s} ha parlato male di {o}",
	&"helped": "{s} ha dato una mano a {o}",
	&"broke_promise": "{s} aveva promesso di portare una cosa e non si è visto ({o})",
	&"told_off": "{s} è andato a dirne quattro a {o}",
	&"snooped_room": "{s} ha ficcato il naso nelle stanze di {o}",
	&"entered_forbidden": "{s} è entrato dove {o} non fa entrare nessuno",
	&"entered_home": "{s} è entrato in casa di {o}",
	&"made_a_scene": "{s} ha fatto una scenata a {o} davanti a tutti{luogo}",
	&"treated": "{s} ha offerto da bere a tutti{luogo}",
	&"calmed": "{s} ha messo una buona parola per {o}",
	&"invites_all": "stasera da {s} c'è la {o}: sono invitati tutti",
	&"goat_missing": "{o}, la capra di {s}, è sparita",
	&"goat_back": "{o}, la capra di {s}, è tornata da sola",
	&"suspected": "dicono che {s} c'entri con la sparizione di {o}",
	&"rang_alone": "stanotte la campana ha suonato da sola",
	&"rang_bell": "{s} è salito sul campanile e ha suonato la campana a martello",
	&"saw_zombie": "uno di quelli del bosco è sceso in paese, l'hanno visto{luogo}",
	&"came_armed": "{s} gira con un'arma in mano{luogo}",
	# i segreti (scheda 18): di solito parla `Secret.told_as`, queste sono il ripiego
	&"odd_habit": "{s} ha una stranezza che non dice a nessuno",
	&"lied_about_self": "{s} non è quello che racconta di essere",
	&"served_time": "{s} è stato in prigione",
	&"cheats_on": "{s} ha un'altra storia",
	&"fathered": "{s} ha un figlio che non ha mai riconosciuto",
	&"hides_kin": "{s} ha un parente che finge di non conoscere",
	&"gambles": "{s} si gioca i soldi",
	&"uses_drugs": "{s} si droga di nascosto",
	&"distills": "{s} fa la grappa di nascosto",
	&"bigamy": "{s} era già sposato",
	&"snoops": "{s} ficca il naso nelle cose degli altri",
	&"embezzled": "{s} ha preso soldi che non erano suoi",
	&"cooks_drugs": "{s} fabbrica droga",
	&"swindles": "{s} imbroglia la gente",
	&"impersonates": "{s} si fa passare per un altro",
	&"fakes_profession": "{s} fa un mestiere senza averne il titolo",
	&"deals": "{s} vende roba",
	&"harmed": "{s} ha fatto del male a qualcuno",
	&"ran_over": "{s} ha investito una persona ed è scappato",
	&"seen_high": "{s} l'hanno visto ubriaco fradicio, o fatto di chissà cosa{luogo}",
	&"shared_substance": "{s} e {o} hanno bevuto e fumato insieme{luogo}",
	&"offered_drugs": "{s} va in giro a offrire droga, anche a {o}{luogo}",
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
	&"intimidated": "{s} ha fatto il prepotente con {o}{luogo}",
	&"blackmailed": "{s} ha ricattato {o}",
	&"betrayed_secret": "{s} ha tradito la parola data a {o}",
	# i fatti che nascono nelle scene scritte a mano (scheda 19)
	&"mocked": "{s} ha preso in giro {o} davanti a tutti",
	&"told_child": "{s} ha detto a un bambino una cosa che non gli toccava dire, su {o}",
	&"preyed_on_sick": "{s} ha chiesto soldi a {o}, che è in un brutto momento, per tenere la bocca chiusa",
	&"left_village": "{s} se n'è andato per sempre: {o}",
	&"in_the_way": "{s} ha fatto sloggiare {o} dalla piazza",
	&"talked_after_years": "{s} e {o} si sono parlati, dopo anni",
	&"paid_secretly": "{s} passa soldi di nascosto a {o}",
	&"burned_letters": "{s} ha fatto bruciare a {o} certe lettere",
	&"padded_bills": "{s} sbagliava i conti a suo favore",
	&"accused": "{s} ha dato del delinquente a {o}",
	&"flirted_with": "{s} ha fatto il filo a {o}",
	&"made_jealous": "{s} ha fatto ingelosire {o}",
	&"cured": "{s} ha curato {o}{luogo}",
	&"cursed_at": "{s} ha coperto di insulti {o}",
	&"hit": "{s} ha messo le mani addosso a {o}{luogo}",
	&"knocked_out": "{s} ha pestato {o} fino a lasciarlo a terra{luogo}",
	&"nearly_killed": "{s} ha tentato di uccidere {o}{luogo}",
	&"killed": "{s} ha ammazzato {o}{luogo}",
	&"saved": "{s} ha salvato la vita a {o}{luogo}",
	&"died": "{s} è morto{luogo}",
	&"shots_fired": "{s} ha sparato in paese{luogo}",
	&"shot_in_village": "{s} si è messo a sparare in mezzo al paese{luogo}",
	&"blew_up": "{s} ha fatto saltare qualcosa: un botto da far tremare i vetri{luogo}",
	&"hurt_animal": "{s} ha ferito {bestia} di {o}{luogo}",
	&"killed_animal": "{s} ha ammazzato {bestia} di {o}{luogo}",
	&"introduced_as": "{s} dice di chiamarsi {o}",
	&"two_names": "{s} gira con più di un nome: {o}",
	&"gave_false_name": "{s} ha dato un nome falso a {o}",
	&"moved_thing": "{s} metteva le mani sulla roba di {o}{luogo}",
	&"took_away": "{s} si è portato via roba di {o}{luogo}",
	&"loitered": "{s} si aggirava attorno a casa di {o}",
	&"death_reported": "della morte di {s} è già stato avvertito chi di dovere",
	&"arrested": "{s} ha messo in cella {o}",
	&"fined": "{s} ha fatto la multa a {o}{luogo}",
	&"escaped_cell": "{s} è scappato dalla cella della caserma",
	&"tampered_bars": "{s} cercava di forzare le sbarre della cella",
	&"broke_bars": "{s} ha divelto le sbarre della finestrella della cella",
	&"forcing_bars": "qualcuno armeggiava con le sbarre della caserma",
	&"peed_in_public": "{s} l'hanno visto fare pipì per strada{luogo}",
	&"foraged_unlicensed": "{s} raccoglie funghi senza il patentino{luogo}",
	&"armed_in_village": "{s} girava armato in paese{luogo}, contro l'ordinanza",
	&"got_permit": "{s} ha fatto il patentino per i funghi in municipio",
	&"did_quest": "{s} ha fatto un lavoro per {o}",
	&"officer_fired": "{s} ha sparato a {o}{luogo}",
	&"fired_defending": "{s} ha tirato fuori il fucile e ha sparato per difendersi{luogo}",
}


## Le bestie con un nome (AnimalRegistry): nei racconti si chiamano così.
const PETS := {&"ginevra": "Ginevra", &"bianchina": "Bianchina", &"cane_ottavio": "Otto", &"maiale_ernesto": "la Contessa"}
## Come si dice una bestia con un nome in un fatto sul suo padrone (Memory.about):
## "ha ammazzato Otto, il cane di Ottavio". Una bestia senza nome resta "una bestia".
const PET_KINDS := {&"ginevra": "Ginevra, la capra", &"bianchina": "Bianchina, la capra", &"cane_ottavio": "Otto, il cane", &"maiale_ernesto": "la Contessa, il maiale"}
## Le bestie con un nome che non sono di nessuno (il gatto della piazza): il fatto non ha padrone.
const STRAYS := {&"gatto": "il gatto della piazza"}
const NO_PET := "una bestia"


## `names`: id -> nome da mostrare (gli NPC). Il giocatore è "il forestiero", a meno che
## `names` non dica come lo chiama chi racconta (PlayerNames.names_for).
static func describe(m: Memory, names: Dictionary) -> String:
	# quello che il giocatore ha raccontato di sé (PlayerStory)
	if m.verb == PlayerStory.VERB:
		return PlayerStory.describe(m, names)
	var template: String = VERBS.get(m.verb, "{s} e {o}: qualcosa è successo{luogo}")
	# un segreto si racconta con le sue parole (Secret.told_as, con {s} = il padrone)
	var secret := SecretCatalog.shared().by_fact(m.key())
	if secret != null and secret.told_as != "":
		return secret.told_as.format({"s": name_of(m.subject, names)})
	# il luogo detto a voce: "all'osteria", non "(osteria)"
	var place := ""
	if ActionTalk.TOWARD.has(m.place):
		place = " %s" % String(ActionTalk.TOWARD[m.place])
	elif String(m.place).begins_with("casa_"):
		place = " a %s" % pretty(m.place)
	elif m.place != &"":
		place = " (%s)" % pretty(m.place)
	if STRAYS.has(m.about) and m.object == &"":
		template = template.replace("{bestia} di {o}", String(STRAYS[m.about]))
	return template.format({
		"s": name_of(m.subject, names),
		"o": name_of(m.object, names),
		"bestia": String(PET_KINDS.get(m.about, NO_PET)),
		"luogo": place,
	})


static func name_of(id: StringName, names: Dictionary) -> String:
	if PETS.has(id):
		return String(PETS[id])
	if id == AgentState.PLAYER_ID:
		return String(names[id]) if names.has(id) else "il forestiero"
	if names.has(id):
		return String(names[id])
	return pretty(id)


## &"casa_ernesto" -> "casa ernesto"
static func pretty(id: StringName) -> String:
	return String(id).replace("_", " ")


## "quella pistola", "quel coltello", "quell'accetta", "quello zaino", "quelle lettere":
## il nome di un oggetto con il dimostrativo giusto. Di un nome doppio ("Boletus edulis -
## porcino") resta quello comune; i nomi propri dentro restano maiuscoli ("di Ginevra").
## Il genere si indovina dalla prima parola (finisce in -a = femminile), con le eccezioni.
const FEMININE: Array[String] = ["chiave", "croce", "carne", "pelle", "stella"]
const MASCULINE: Array[String] = ["lanciamissili"]
const PLURAL_F: Array[String] = ["lettere", "cartucce", "fragole"]
const PLURAL_M: Array[String] = ["caricatori", "mirtilli", "soldi"]
const DEMONSTRATIVES: Array[String] = ["quella ", "quelle ", "quello ", "quel ", "quei ", "quegli ", "quell'",
	"il mio ", "la mia ", "le mie ", "i miei ", "lo "]

static func that(item_name: String) -> String:
	var n := common_name(item_name)
	var first := n.get_slice(" ", 0).to_lower()
	if first == "":
		return "quella roba"
	var vowel := "aeiou".contains(first[0])
	if PLURAL_F.has(first):
		return "quelle " + n
	if PLURAL_M.has(first):
		return ("quegli " if vowel else "quei ") + n
	if is_feminine(n):
		return ("quell'" if vowel else "quella ") + n
	if vowel:
		return "quell'" + n
	var harsh := first[0] == "z" or (first[0] == "s" and first.length() > 1 and not "aeiou".contains(first[1]))
	return ("quello " if harsh else "quel ") + n


## "il mio coltello", "la mia fotografia di Ginevra", "le mie lettere".
static func my(item_name: String) -> String:
	var n := common_name(item_name)
	var first := n.get_slice(" ", 0).to_lower()
	if PLURAL_F.has(first):
		return "le mie " + n
	if PLURAL_M.has(first):
		return "i miei " + n
	return ("la mia " if is_feminine(n) else "il mio ") + n


## Il nome da dire a voce: la parte dopo " - " (i funghi hanno anche il nome latino),
## con la minuscola all'inizio se non è una sigla ("AK-47").
static func common_name(item_name: String) -> String:
	var n := item_name.strip_edges()
	var dash := n.rfind(" - ")
	if dash >= 0:
		n = n.substr(dash + 3)
	if n.length() > 1 and n[1] == n[1].to_lower():
		n = n[0].to_lower() + n.substr(1)
	return n


## Il nome di una cosa (anche già con "quella" davanti) è femminile?
static func is_feminine(thing: String) -> bool:
	var n := thing.strip_edges().to_lower()
	for d: String in DEMONSTRATIVES:
		if n.begins_with(d):
			n = n.substr(d.length())
			break
	var first := n.get_slice(" ", 0)
	if MASCULINE.has(first) or PLURAL_M.has(first):
		return false
	return first.ends_with("a") or FEMININE.has(first) or PLURAL_F.has(first)

extends SceneTree
## Genera i lavori della casa della zia (scheda 21) in data/casa/<id>.tres: cosa c'è
## da fare, con che materiali e attrezzi, in quante ore, chi è del mestiere e cosa dà
## alla casa. Per cambiare un lavoro si cambia qui e si rigenera.
## Uso:  godot --headless --path . --script res://tools/build_renovation.gd

const DIR := "res://data/casa/"
## I materiali che non hanno ancora il loro oggetto in data/items/ (li aggiunge
## tools/modelli/genera_oggetti.py). Quando un oggetto arriva, toglilo da qui:
## tests/unit/test_renovation.gd controlla che l'elenco sia giusto.
const AWAITED_ITEMS: Array[StringName] = [
	&"asse", &"chiodi", &"pioda", &"vetro", &"mastice", &"cardine", &"tubo_stufa",
	&"mattone", &"calce", &"tubo", &"guarnizione", &"rubinetto", &"paglia", &"tela",
]


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	var all := jobs()
	var ok := true
	for j in all:
		ok = ok and ResourceSaver.save(j, DIR + String(j.id) + ".tres") == OK
	print("lavori della casa: %s (%d)" % ["ok" if ok else "ERRORE", all.size()])
	quit()


static func jobs() -> Array[RenovationJob]:
	return [
		# --- il tetto ---
		job(&"tetto_travi", &"tetto", "Rinforzare i travetti del tetto",
			"Tre travetti sono marci e il colmo si è seduto: da sotto si vede il cielo.",
			"I travetti nuovi tengono. Il tetto è ancora aperto, ma non viene più giù.",
			{&"asse": 4, &"chiodi": 2}, [&"martello", &"sega"], 6.0, 2.0,
			{RenovationRules.SHELTER: 0.3}, [],
			{&"ernesto": 1.5, &"toni": 1.2, &"ottavio": 1.2},
			"Mi darebbe una mano a rinforzare i travetti del tetto?", 14.0, 2.0),
		job(&"tetto_piode", &"tetto", "Rimettere le piode",
			"Metà delle piode è scivolata giù: quando piove, piove anche dentro.",
			"Le piode sono tornate al loro posto, una sull'altra. Dentro non piove più.",
			{&"pioda": 8, &"calce": 1}, [&"martello"], 8.0, 3.0,
			{RenovationRules.SHELTER: 0.7}, [&"tetto_travi"],
			{&"toni": 1.5, &"ottavio": 1.3, &"ernesto": 1.2},
			"Mi passerebbe le piode mentre le rimetto sul tetto?", 14.0, 3.0),
		# --- le finestre ---
		job(&"finestre_scuri", &"finestre", "Raddrizzare gli scuri",
			"Gli scuri pendono da un cardine solo e sbattono a ogni colpo di vento.",
			"Gli scuri chiudono dritti e non sbattono più.",
			{&"asse": 2, &"chiodi": 1, &"cardine": 4}, [&"martello", &"cacciavite"], 3.0, 0.0,
			{RenovationRules.WARMTH: 0.1}, [],
			{&"ernesto": 1.3},
			"Mi darebbe una mano con gli scuri di casa?", 10.0, 1.5),
		job(&"finestre_vetri", &"finestre", "Mettere i vetri",
			"Alle finestre non c'è un vetro intero: c'è del cartone, e il cartone è fradicio.",
			"Vetri nuovi, stuccati per bene: la luce entra e il vento no.",
			{&"vetro": 4, &"mastice": 1}, [&"cacciavite"], 4.0, 0.0,
			{RenovationRules.WARMTH: 0.3}, [],
			{&"don_livio": 1.3},
			"Mi darebbe una mano a mettere i vetri?", 10.0, 2.0),
		# --- la stufa ---
		job(&"stufa_canna", &"stufa", "Rifare la canna fumaria",
			"La canna è tappata da un nido e arrugginita a metà: se accendi, il fumo torna in casa.",
			"La canna tira. Sul tetto il comignolo fuma dritto.",
			{&"tubo_stufa": 2, &"calce": 1}, [&"secchio", &"martello"], 3.0, 1.0,
			{RenovationRules.WARMTH: 0.2}, [&"tetto_travi"],
			{&"gigi": 1.3, &"toni": 1.2},
			"Mi terrebbe la canna da sotto mentre la infilo dal tetto?", 10.0, 1.5),
		job(&"stufa_focolare", &"stufa", "Rifare il focolare della stufa",
			"I mattoni del focolare si sbriciolano tra le dita e lo sportello non chiude.",
			"Mattoni nuovi, sportello che chiude: la stufa tiene il fuoco fino a mattina.",
			{&"mattone": 6, &"calce": 1}, [&"martello"], 4.0, 0.0,
			{RenovationRules.WARMTH: 0.4}, [&"stufa_canna"],
			{&"toni": 1.2, &"gigi": 1.2},
			"Mi darebbe una mano a rifare il focolare della stufa?", 10.0, 2.0),
		# --- il letto ---
		job(&"letto_telaio", &"letto", "Costruire il telaio del letto",
			"Si dorme su due bancali. Uno è spaccato.",
			"Un telaio di assi, quattro gambe, niente che scricchiola.",
			{&"asse": 4, &"chiodi": 1}, [&"sega", &"martello"], 3.0, 0.0,
			{RenovationRules.REST: 0.4}, [],
			{&"ernesto": 1.5},
			"Mi darebbe una mano a fare un letto come si deve?", 10.0, 1.5),
		job(&"letto_materasso", &"letto", "Fare un pagliericcio nuovo",
			"Il materasso della zia è sfondato e lercio. Meglio non chiedersi di cosa.",
			"Un pagliericcio nuovo, che sa di fieno. Ci si dorme.",
			{&"paglia": 4, &"tela": 2}, [], 2.0, 0.0,
			{RenovationRules.REST: 0.6}, [&"letto_telaio"],
			{&"ines": 1.4, &"rosa": 1.2, &"ottavio": 1.2},
			"Mi darebbe una mano a cucire un pagliericcio?", 8.0, 1.0),
		# --- l'acqua ---
		job(&"acqua_tubi", &"acqua", "Cambiare i tubi marci",
			"Dal rubinetto esce un filo d'acqua color ruggine, e sotto il lavatoio gocciola.",
			"Tubi nuovi fino al muro. Non gocciola più niente.",
			{&"tubo": 3, &"guarnizione": 2}, [&"chiave_inglese"], 4.0, 1.0,
			{RenovationRules.WATER: 0.6}, [],
			{&"gigi": 1.4},
			"Mi terrebbe i tubi mentre li stringo?", 10.0, 1.5),
		job(&"acqua_rubinetto", &"acqua", "Montare il rubinetto nuovo",
			"Il rubinetto è una crosta di ruggine: si apre a calci e non si chiude.",
			"Un rubinetto d'ottone che si apre con due dita. L'acqua esce chiara.",
			{&"rubinetto": 1, &"guarnizione": 1}, [&"chiave_inglese", &"cacciavite"], 2.0, 0.0,
			{RenovationRules.WATER: 0.4}, [&"acqua_tubi"],
			{&"gigi": 1.4},
			"Mi darebbe una mano a montare il rubinetto?", 8.0, 1.0),
	]


static func job(id: StringName, area: StringName, label: String, before: String, after: String,
		materials: Dictionary, tools: Array[StringName], hours: float, min_help: float, effects: Dictionary,
		requires: Array[StringName], skilled: Dictionary, ask: String, rapport: float, session: float) -> RenovationJob:
	var j := RenovationJob.new()
	j.id = id
	j.area = area
	j.label = label
	j.before_text = before
	j.after_text = after
	j.materials = materials
	j.tools = tools
	j.hours = hours
	j.min_help_hours = min_help
	j.effects = effects
	j.requires = requires
	j.skilled = skilled
	j.ask_help = ask
	j.help_rapport = rapport
	j.help_session = session
	return j

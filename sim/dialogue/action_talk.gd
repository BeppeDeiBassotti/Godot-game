class_name ActionTalk
extends RefCounted
## Come un abitante dice a parole quello che sta facendo (logica pura, aiutante di
## PlayerTalk): i segnaposto {sto} ("sto spaccando la legna") e {azione} ("spaccare la
## legna"). Il nome di un'azione (`NpcAction.display_name`) è scritto per chi guarda F3,
## in terza persona ("Cucinare per lei e Nino", "Il giro della piazza, a farsi vedere",
## "Sparire nel bosco"): detto così in bocca a lui stona o tradisce quello che non
## direbbe mai. Qui c'è come lo dice lui, in prima persona.
##
## Tre regole:
##  - finché è per strada non lo sta ancora facendo: "sto andando all'osteria";
##  - le cose private (il bagno, lavarsi) si dicono con riguardo;
##  - un'azione che non è nella tabella passa dal gerundio di PlayerTalk, come prima.
## Un'azione nuova con un nome che in prima persona stona è una riga in SAYS (chiave
## "azione" oppure "azione@abitante"). Lo controlla test_action_talk.gd.

## Azioni di cui non si dà il dettaglio a uno che lo chiede.
const PRIVATE: Array[StringName] = [&"gabinetto", &"lavarsi", &"dormire"]
## Azioni durante le quali non si chiacchiera: a messa si sta zitti (chi parla riceve
## un "shh, dopo" e basta).
const HUSHED: Array[StringName] = [&"messa", &"messa_mattina"]
## Senza niente da fare.
const IDLE := "non sto facendo niente di speciale"
const IDLE_NAME := "niente di speciale"
## Come lo dice chi lo sta facendo: [frase per {sto}, nome per {azione}].
const SAYS := {
	"gabinetto": ["ho una cosa mia da sbrigare", "una cosa mia"],
	"lavarsi": ["mi sto dando una sistemata", "darmi una sistemata"],
	"dormire": ["sto dormendo", "dormire"],
	"riposare": ["mi sto riposando un momento", "riposarmi un momento"],
	"bere": ["sto bevendo un sorso d'acqua", "bere un sorso d'acqua"],
	"mangiare": ["sto mangiando un boccone", "mangiare un boccone"],
	"pranzo_osteria": ["sto mangiando all'osteria", "mangiare all'osteria"],
	"pranzo_sacco": ["sto mangiando un boccone al pascolo", "mangiare un boccone al pascolo"],
	"bicchiere": ["sto bevendo un bicchiere in compagnia", "un bicchiere in compagnia"],
	"osteria": ["sto bevendo un bicchiere", "un bicchiere all'osteria"],
	"osteria@don_livio": ["sto facendo una briscola", "una briscola"],
	"osteria@giulia": ["bevo qualcosa e faccio due domande", "due domande all'osteria"],
	"osteria@pina": ["bevo un bicchiere e sento cosa si dice", "un bicchiere all'osteria"],
	"osteria@aldo": ["bevo un bicchiere, in qualità di sindaco", "un bicchiere all'osteria"],
	"carte": ["sto giocando a carte", "la partita a carte"],
	"grappa": ["mi sto bevendo un grappino", "un grappino"],
	"spesa": ["sto facendo la spesa", "fare la spesa"],
	"visita": ["sto facendo una visita", "una visita"],
	"messa": ["sono a messa", "la messa"],
	"messa@don_livio": ["sto dicendo messa", "dire messa"],
	"messa_mattina": ["sto dicendo la messa del mattino", "la messa del mattino"],
	"campana": ["sto suonando la campana", "suonare la campana"],
	"canonica": ["sto leggendo il breviario", "leggere il breviario"],
	"orto_canonica": ["sto curando l'orto della canonica", "curare l'orto della canonica"],
	"visite": ["sto facendo il giro delle case", "il giro delle case"],
	"visite_piazza": ["scambio due parole con chi passa", "due parole con chi passa"],
	"visita_conforto": ["sto facendo visita a chi sta male", "far visita a chi sta male"],
	"intagliare": ["sto intagliando il legno", "intagliare il legno"],
	"legna": ["sto spaccando la legna", "spaccare la legna"],
	"orto": ["sto lavorando nell'orto", "lavorare nell'orto"],
	"bosco": ["faccio due passi verso il bosco", "due passi verso il bosco"],
	"bosco@michele": ["guardo gli alberi", "guardare gli alberi"],
	"bosco_notte": ["guardo gli alberi", "guardare gli alberi"],
	"giro_piazza": ["sto facendo due passi in piazza", "due passi in piazza"],
	"giro_piazza@aldo": ["faccio il giro della piazza: un sindaco si deve far vedere", "il giro della piazza"],
	"giro_piazza@gigi": ["faccio due chiacchiere in piazza", "due chiacchiere in piazza"],
	"piazza": ["faccio due chiacchiere in piazza", "due chiacchiere in piazza"],
	"servire": ["sto servendo ai tavoli", "servire ai tavoli"],
	"cucinare": ["sto cucinando", "cucinare"],
	"cucinare@rosa": ["sto cucinando per l'osteria", "cucinare per l'osteria"],
	"cucinare@pina": ["sto cucinando per me e Nino", "cucinare per me e Nino"],
	"cucinare@ines": ["sto cucinando per i miei", "cucinare per i miei"],
	"posta": ["sto ritirando la posta alla corriera", "ritirare la posta"],
	"provviste": ["sto ritirando le provviste alla corriera", "ritirare le provviste"],
	"banco": ["sto asciugando i bicchieri", "asciugare i bicchieri"],
	"cantina": ["sto tirando su il vino dalla cantina", "tirare su il vino"],
	"bottega": ["sono al banco del negozio", "stare al banco"],
	"conti": ["sto facendo i conti del negozio", "fare i conti"],
	"aiutare": ["do una mano alla mamma in negozio", "dare una mano in negozio"],
	"cane": ["corro dietro a Otto, il cane di Ottavio", "correre dietro a Otto"],
	"giocare": ["sto giocando", "giocare"],
	"giocare@michele": ["sto qui per conto mio", "stare per conto mio"],
	"compiti": ["sto facendo i compiti", "fare i compiti"],
	"scuola": ["sono a scuola", "la scuola"],
	"con_la_mamma": ["sto con la mamma", "stare con la mamma"],
	"faccende": ["sto sbrigando le faccende di casa", "le faccende di casa"],
	"rammendare": ["rammendo, e intanto scambio due parole con chi passa", "rammendare"],
	"lavoro_remoto": ["sto lavorando col portatile", "lavorare col portatile"],
	"ricerche": ["sto riordinando i miei appunti sulla miniera", "riordinare gli appunti"],
	"foto_bosco": ["sto fotografando il bosco", "fotografare il bosco"],
	"foto_miniera": ["sto fotografando la miniera", "fotografare la miniera"],
	"stalla": ["sto mungendo e governando le bestie", "governare le bestie"],
	"stalla_sera": ["sto facendo la mungitura della sera", "la mungitura della sera"],
	"pascolo": ["sono al pascolo con le capre", "stare dietro alle capre"],
	"ginevra": ["sto parlando con Ginevra", "parlare con Ginevra"],
	"cercare": ["sto cercando Ginevra", "cercare Ginevra"],
	"timbrare": ["sto timbrando le carte", "timbrare le carte"],
	"ordinanze": ["sto scrivendo un'ordinanza", "scrivere un'ordinanza"],
	"pipi_fuori": ["sto facendo un bisogno", "fare un bisogno"],
	"pipi_fuori@bill": ["la faccio qui, capo, girati", "farla per strada"],
	"cercare@toni": ["sto cercando Bianchina", "cercare Bianchina"],
	"avanzi": ["mangio quello che c'è nel sacchetto", "mangiare dal sacchetto"],
	"sciacquarsi": ["mi do una sciacquata alla fontana", "sciacquarmi"],
	"elemosina": ["chiedo due spiccioli a chi passa", "chiedere spiccioli"],
	"panchina": ["sto sulla panchina della fermata", "stare sulla panchina"],
	"bighellonare": ["giro, capo, giro", "girare"],
	"giro_notte": ["giro di notte, capo, che di giorno c'è troppa gente", "girare di notte"],
	"osteria@bill": ["vedo se qualcuno offre un bicchiere", "scroccare un bicchiere"],
	"roba": ["faccio una cosa mia, capo", "una cosa sua"],
	"corriera": ["aspetto uno, con la corriera", "aspettare uno alla fermata"],
	"visita_bill": ["vado a dire due parole a Bill", "due parole a Bill"],
	"pratiche": ["sto sbrigando le pratiche", "le pratiche"],
	"insegnare": ["sto facendo lezione", "fare lezione"],
	"correggere": ["sto correggendo i quaderni", "correggere i quaderni"],
	"leggere": ["sto leggendo", "leggere"],
	"passeggiata": ["passeggio col mio libro", "passeggiare col libro"],
	"poesie": ["sto scrivendo due versi", "scrivere due versi"],
	"ambulatorio": ["sto ricevendo in ambulatorio", "ricevere in ambulatorio"],
	"visite_mediche": ["sto facendo le visite a domicilio", "le visite a domicilio"],
	"ricette": ["sto scrivendo le ricette", "scrivere le ricette"],
	"febbre": ["mi sto misurando la febbre", "misurarmi la febbre"],
	"riviste": ["sto leggendo una rivista medica", "leggere una rivista medica"],
	"passeggiata@ettore": ["faccio due passi, per la circolazione", "due passi per la circolazione"],
	"mungere": ["sto mungendo la capra", "mungere la capra"],
	"toma": ["sto facendo la toma", "fare la toma"],
	"pascolo@toni": ["sono all'alpeggio con Bianchina", "stare all'alpeggio con Bianchina"],
	"bianchina": ["sto facendo due chiacchiere con la capra", "due chiacchiere con la capra"],
	"toma_pina": ["sto portando la toma alla Pina", "portare la toma alla Pina"],
	"osteria@toni": ["bevo un bicchiere, poi risalgo", "un bicchiere prima di risalire"],
	# le sue erbe: ne parla poco e di sbieco (il resto lo dice l'argomento "Che cosa fumi?")
	"canna": ["mi sto facendo una fumata", "una fumata"],
	"pipa": ["mi fumo la pipa", "la pipa della sera"],
	"piante": ["sto badando alle mie piante", "badare alle mie piante"],
	# l'appuntato: tutto in linguaggio da verbale; i "reperti" sono la sua cocaina e non lo dice
	"verbali": ["sto redigendo i verbali", "redigere i verbali"],
	"rapporti": ["sto stendendo un rapporto", "stendere un rapporto"],
	"pattuglia": ["sono in servizio di pattuglia", "il servizio di pattuglia"],
	"telefonata": ["sto telefonando a casa, a mammà", "telefonare a mammà"],
	"sigaretta": ["mi fumo una sigaretta, fuori servizio un momento", "una sigaretta"],
	"reperti": ["sto controllando i reperti, cose d'ufficio", "controllare i reperti"],
	"osteria@cuccurullo": ["prendo un caffè corretto, per il freddo", "un caffè corretto"],
}
## Dove sta andando, finché è per strada: luogo -> "all'osteria".
const TOWARD := {
	&"osteria": "all'osteria", &"piazzetta": "in piazza", &"chiesa": "in chiesa", &"bosco": "verso il bosco",
	&"negozio": "al negozio", &"municipio": "in municipio", &"stalla": "alla stalla", &"pascolo": "al pascolo",
	&"prato_capre": "dalle capre", &"cascina": "alla cascina", &"fermata": "alla fermata della corriera",
	&"miniera": "su verso la miniera", &"imbocco_miniera": "su verso la miniera", &"ambulatorio": "all'ambulatorio",
	&"caserma": "in caserma", &"baita_margaro": "su alla baita", &"riparo_bill": "alla tettoia di Bill", &"alpeggio": "all'alpeggio",
}
## Cose che per strada si dicono senza dire dove ("sto andando in bagno" non si dice).
const ON_THE_WAY := "sto andando a sbrigare una cosa"


## Quando non ha più impegni oggi, {dopo_dove} dice questo.
const LATER_NOWHERE := "dalle mie parti"


## I segnaposto del rimando: dove e quando lo si trova dopo, dal prossimo impegno di oggi
## che non è ancora cominciato. {dopo_dove} = "all'osteria", "a casa", "in chiesa";
## {dopo_ora} = "18:00" (vuoto se non ha più impegni). Un impegno di nascosto non lo dice:
## si salta (CovertRules).
static func later_values(mind: NpcMind, names: Dictionary = {}) -> Dictionary:
	var out := {"dopo_dove": LATER_NOWHERE, "dopo_ora": ""}
	if mind == null or mind.agenda == null:
		return out
	for e: Dictionary in mind.agenda.entries:
		if not Agenda.is_open(e) or float(e["start"]) <= mind._now or e.has("covert"):
			continue
		var place := later_place(mind, e)
		if place == &"":
			continue
		out["dopo_dove"] = "a casa" if place == mind.home_place else Claim.place_phrase(place, names)
		out["dopo_ora"] = Agenda.clock(float(e["start"]))
		return out
	return out


## Il posto di una voce d'agenda: quello scritto nella voce, o la meta della sua azione.
static func later_place(mind: NpcMind, entry: Dictionary) -> StringName:
	if entry.has("place") and String(entry["place"]) != "":
		return StringName(entry["place"])
	for a in mind.actions:
		if (entry["actions"] as Array).has(String(a.id)) and a.target_place != &"":
			return a.target_place
	return &""


## La frase per {sto}: cosa sta facendo `mind` adesso, detto da lui.
static func clause(mind: NpcMind) -> String:
	if mind == null or mind.current == null:
		return IDLE
	var action := mind.current
	var cover := covering(mind)
	if cover != null:
		action = cover  # sta facendo una cosa di nascosto: dice l'altra (CovertRules)
	elif not has_arrived(mind):
		return going(mind)
	var row := _row(mind, action.id)
	if not row.is_empty():
		return row[0]
	return PlayerTalk.doing_clause(PlayerTalk.action_name(action.display_name))


## Il nome per {azione}: l'azione detta come una cosa ("spaccare la legna").
static func name(mind: NpcMind) -> String:
	if mind == null or mind.current == null:
		return IDLE_NAME
	var cover := covering(mind)
	var action := cover if cover != null else mind.current
	var row := _row(mind, action.id)
	if not row.is_empty():
		return row[1]
	var n := PlayerTalk.action_name(action.display_name)
	return n if n != "" else IDLE_NAME


## L'azione che dice di fare mentre ne fa una di nascosto (null se non nasconde niente).
static func covering(mind: NpcMind) -> NpcAction:
	if mind == null or mind.current == null:
		return null
	var id := CovertRules.cover_of(mind, mind._now)
	if id == &"":
		return null
	for a in mind.actions:
		if a.id == id:
			return a
	return null


## È arrivato dove l'azione si fa (la mente ha cominciato a farla)?
static func has_arrived(mind: NpcMind) -> bool:
	return mind.current_elapsed > 0.0 or mind.current_target == &""


## Per strada: "sto andando all'osteria", "sto tornando a casa".
static func going(mind: NpcMind) -> String:
	var action := mind.current
	if PRIVATE.has(action.id) and action.id != &"dormire":
		return ON_THE_WAY
	var target := mind.current_target
	if target == mind.home_place or String(target).begins_with("letto_"):
		return "sto andando a letto" if action.id == &"dormire" else "sto tornando a casa"
	if TOWARD.has(target):
		return "sto andando %s" % TOWARD[target]
	if String(target).begins_with("casa_"):
		return "sto andando a fare una visita"
	return ON_THE_WAY


## Vero se di questa azione non si chiedono i particolari.
static func is_private(mind: NpcMind) -> bool:
	return mind != null and mind.current != null and PRIVATE.has(mind.current.id)


static func _row(mind: NpcMind, action_id: StringName) -> Array:
	var own := "%s@%s" % [action_id, mind.npc_id]
	if SAYS.has(own):
		return SAYS[own]
	return SAYS.get(String(action_id), [])


## Vero se adesso è in un momento in cui non si parla (a messa, arrivato e seduto).
static func is_hushed(mind: NpcMind) -> bool:
	return mind != null and mind.current != null and HUSHED.has(mind.current.id) and mind.current_elapsed > 0.0

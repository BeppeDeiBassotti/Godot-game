class_name ActivityTalk
extends RefCounted
## Domande su quello che l'abitante sta facendo adesso (logica pura, aiutante di
## DialogueSession): chi zappa si sente chiedere dell'orto, chi munge delle bestie,
## chi serve ai tavoli della serata. La riga compare in cima all'elenco solo mentre
## l'abitante fa davvero quella cosa (è arrivato e ci sta lavorando), una volta per
## conversazione; chiesta di nuovo resta in grigio.
##
## Un'attività nuova di cui si può chiedere è una riga in QUESTIONS; come risponde un
## abitante preciso sta nel suo frasario, situazione "attivita_<azione>"
## (tools/voci/<abitante>.gd), con la risposta qui sotto come ripiego.

## Azione -> [domanda del giocatore, risposta di ripiego].
const QUESTIONS := {
	"elemosina": ["Come va la raccolta?", "Poco. La gente ha le tasche cucite."],
	"corriera": ["Aspetti qualcuno?", "Uno. Deve arrivare con la corriera."],
	"orto": ["Come va l'orto?", "Va come vuole lui. Io zappo, il resto lo fa il tempo."],
	"orto_canonica": ["Come va l'orto?", "Va come vuole lui. Io zappo, il resto lo fa il tempo."],
	"legna": ["Tanta legna da fare?", "Quella che serve per l'inverno. Qui l'inverno è lungo."],
	"intagliare": ["Cosa <<sta|stai>> intagliando?", "Un pezzo di legno. Vedremo cosa ne viene fuori."],
	"stalla": ["Come stanno le bestie?", "Stanno bene. Mangiano, e fanno il latte."],
	"stalla_sera": ["Come stanno le bestie?", "Stanno bene. Mangiano, e fanno il latte."],
	"pascolo": ["Come va al pascolo?", "L'erba c'è. Le capre vanno dove vogliono, e io dietro."],
	"servire": ["C'è tanta gente oggi?", "Quella di sempre. Ma hanno fame tutti insieme."],
	"cucinare": ["Cosa c'è di buono in pentola?", "Roba semplice. Quella che c'è."],
	"banco": ["Giornata lunga, al banco?", "Come le altre. Si versa, si asciuga, si ascolta."],
	"cantina": ["Com'è il vino quest'anno?", "Si lascia bere. Che è già qualcosa."],
	"bottega": ["Come vanno gli affari?", "Si tira avanti. In un paese così, cosa <<vuole|vuoi>>."],
	"conti": ["Tornano, i conti?", "Tornano quando pagano tutti."],
	"posta": ["È arrivata posta?", "Qualche lettera. Bollette, più che altro."],
	"provviste": ["È arrivata la roba dalla corriera?", "È arrivata. Manca sempre qualcosa, ma è arrivata."],
	"canonica": ["Cosa <<sta|stai>> leggendo?", "Il breviario. Le stesse pagine da una vita."],
	"campana": ["Per cosa suona la campana?", "Per l'ora. La gente si regola su quella."],
	"visite": ["Da chi <<va|vai>> in visita?", "Da chi è solo. Un saluto fa bene a tutti."],
	"visita_conforto": ["Da chi <<va|vai>> in visita?", "Da chi sta male. Un saluto fa bene a tutti."],
	"lavoro_remoto": ["A cosa <<sta|stai>> lavorando?", "Lavoro mio, di città. Quando c'è linea."],
	"ricerche": ["Cosa <<sta|stai>> scrivendo?", "Appunti. Metto in ordine quello che ho trovato."],
	"foto_bosco": ["Cosa <<fotografa|fotografi>>?", "La luce tra gli alberi. Cambia ogni mezz'ora."],
	"foto_miniera": ["Cosa <<fotografa|fotografi>>?", "L'imbocco della miniera. Prima che crolli del tutto."],
	"faccende": ["Tanto da fare in casa?", "Sempre. Una casa non si finisce mai."],
	"rammendare": ["Cosa <<sta|stai>> rammendando?", "Calze e ginocchia di pantaloni. Come sempre."],
	"carte": ["Chi vince?", "Chi ha le carte buone. Stasera non sono io."],
	"timbrare": ["Tante carte da timbrare?", "Abbastanza. Un timbro alla volta."],
	"pratiche": ["Tante pratiche?", "Abbastanza. Una alla volta."],
	"ordinanze": ["Cosa <<sta|stai>> scrivendo?", "Un'ordinanza. Qualcuno le deve scrivere."],
	"insegnare": ["Come va la scuola?", "Bene. Sono pochi, ma fanno per venti."],
	"correggere": ["Sono bravi, i ragazzi?", "Bravi. Quando si ricordano di studiare."],
	"leggere": ["Cosa <<sta|stai>> leggendo?", "Un libro che ho già letto. Fa compagnia."],
	"poesie": ["Cosa <<sta|stai>> scrivendo?", "Due righe. Niente di che."],
	"compiti": ["Sono difficili, i compiti?", "Un po'."],
	"giocare": ["A cosa giochi?", "A niente. Gioco."],
	"cane": ["È tuo, il cane?", "No. È di Ottavio. Però viene con me."],
	"aiutare": ["Aiuti la mamma?", "Sì. Metto a posto le scatole."],
	"ambulatorio": ["Tanta gente, oggi?", "Poca. Meglio così, per loro."],
	"visite_mediche": ["Da chi <<va|vai>> in visita?", "Da chi non può scendere in ambulatorio."],
	"ricette": ["Cosa <<sta|stai>> scrivendo?", "Ricette. Ognuno ha la sua."],
	"riviste": ["Cosa <<sta|stai>> leggendo?", "Una rivista. Ci si tiene aggiornati."],
	"grappa": ["È buona, la grappa?", "Scalda. Che è quello che deve fare."],
	"mungere": ["Quanto latte fa, la capra?", "Quello che vuole lei. Oggi è di buon umore."],
	"toma": ["Come si fa la toma?", "Latte, caglio e pazienza. Soprattutto pazienza."],
	"toma_pina": ["Quanta toma <<porta|porti>> giù?", "Due forme. Il resto me lo mangio io."],
	"canna": ["Cosa <<fuma|fumi>>?", "Erbe di montagna. Fanno bene alle ossa."],
	"piante": ["Che piante sono?", "Piante mie. Crescono e basta."],
	"verbali": ["Cosa <<sta|stai>> scrivendo?", "Verbali. Si dà atto, si mette a verbale, si firma."],
	"pattuglia": ["Tutto tranquillo?", "Per ora. Il per ora è la parte importante."],
	"sigaretta": ["Me ne <<offre|offri>> una?", "Sono contate. Come tutto, quassù."],
}


## L'azione di cui si può chiedere adesso, o &"" (non è arrivato, è una cosa privata,
## non c'è una domanda per quello che fa).
static func current(s: DialogueSession) -> StringName:
	var mind := s.mind
	if mind.current == null or not ActionTalk.has_arrived(mind) or ActionTalk.is_private(mind):
		return &""
	return mind.current.id if QUESTIONS.has(String(mind.current.id)) else &""


## La riga per l'elenco principale (vuoto se non c'è niente da chiedere).
static func root_options(s: DialogueSession) -> Array[DialogueOption]:
	var out: Array[DialogueOption] = []
	var id := current(s)
	# la domanda scritta a mano nei suoi argomenti viene prima di quella generica
	if id == &"" or s.has_topic_during(id):
		return out
	var o := DialogueOption.make(DialogueOption.Kind.ACTIVITY, String(QUESTIONS[String(id)][0]))
	o.act = id
	out.append(o)
	return out


static func ask(s: DialogueSession, o: DialogueOption, ctx: WorldContext, rng: RandomNumberGenerator) -> String:
	var row: Array = QUESTIONS.get(String(o.act), [])
	if row.is_empty():
		return s.say_or(&"chiacchiera", ctx, rng, "Eh.")
	if s.was_asked(o):
		return s.say_or(&"ripetuto", ctx, rng, DialogueSession.REPEATED_LINE)
	return s.say_or(StringName("attivita_%s" % o.act), ctx, rng, String(row[1]))

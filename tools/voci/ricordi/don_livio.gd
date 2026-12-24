extends RefCounted
## Le battute di Don Livio sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/don_livio.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"Per {chi} ho detto messa. {quando}, sa? E alla consacrazione mi è venuto in mente il Suo viso. Il Signore mi perdoni.",
			"Su {chi} ho messo io la prima terra. Cioè, il becchino. Cioè, io. E Lei, figliolo, dorme?",
		],
		"passato_spari": [
			"Da quando ha sparato, {quando}, a ogni tappo dell'osteria io dico un'Ave Maria. Ne dico moltissime.",
			"Lei {quando} ha sparato in paese. La colomba dell'altare è di gesso, e si è spaventata anche lei.",
		],
		"passato_botte": [
			"L'altra guancia gliel'ho già porta {quando}, ehm, senza volerlo. Di guance ne ho due, figliolo. Sono finite.",
			"{quando} Lei mi ha messo le mani addosso. Io La perdono. Il ginocchio no. Il ginocchio è laico.",
		],
		"passato_botte_altri": [
			"Io prego per {chi} e prego per Lei. Per Lei, dopo quel giorno, ci metto il doppio del tempo.",
			"Ho visto come ha ridotto {chi}. Venga a confessarsi. Cioè, venga quando non c'è nessuno. Cioè, avverta, prima.",
		],
		"passato_furto": [
			"Da quel giorno manca qualcosa, qui. San Dismas era un ladro ed è in paradiso, figliolo. Però lui si è pentito.",
			"«Non rubare» è il settimo. Lei {quando} se l'è saltato. Capita a chi legge in fretta.",
		],
		"passato_minaccia": [
			"Le parole che mi ha detto {quando} le sento la sera, quando spengo le candele. Ne lascio accesa una, adesso.",
			"Mi ha fatto paura, {quando}. Libera nos a malo. Il «malo», ehm, aveva la Sua giacca.",
		],
		"passato_tradito": [
			"{quando} mi sono fidato della Sua parola. Anche Pietro ha detto di no tre volte. Lei è stato più svelto.",
			"La fiducia è una virtù teologale. No, quella è la fede. Comunque {quando} me l'ha fatta perdere.",
		],
		"passato_insulto": [
			"Quello che mi ha detto {quando}… ehm. L'ho cercato in latino. In latino è quasi bello. Quasi.",
			"Non porto rancore, figliolo. Porto memoria. Quella parola di allora ce l'ho qui, tra il breviario e il fegato.",
		],
		"passato_bestia": [
			"San Francesco parlava ai lupi. Lei {quando}, a una povera bestia… no. Non riesco a finire la frase.",
			"Le bestie non hanno peccato, mai. È per questo che quello che ha fatto pesa il doppio.",
		],
		"passato_salvato": [
			"Io in cielo ho sempre guardato con qualche dubbio. Poi, quel giorno, è arrivato Lei. Cioè, dalla porta, non dal cielo.",
			"Sono vivo per opera Sua. Lo dico nelle preghiere, e per una volta so a chi le mando.",
		],
		"passato_aiuto": [
			"Quello che ha fatto per me {quando} vale più di una predica. Delle mie, almeno.",
			"Ripensavo alla Sua gentilezza di quella volta. Deo gratias. E grazie a Lei, che era più vicino.",
		],
		"passato_compagnia": [
			"{quando} siamo stati bene, vero? Per un'ora non ho detto neanche un «cioè». Cioè, quasi.",
			"Quelle due chiacchiere tra noi mi hanno fatto bene, figliolo. In confessionale parlano sempre gli altri.",
		],
		"passato_abitudine": [
			"Lei ormai passa più spesso di chi viene a messa. E si ferma di più. Io, ehm, ne sono contento.",
			"Quando non La vedo mi domando se sta bene. È una preghiera anche quella, credo.",
		],
		"passato_perdonato": [
			"Quella vecchia storia è assolta. Tre Ave Maria, le ho dette io per Lei. Così siamo a posto.",
			"Ego te absolvo, per la faccenda di quella volta. Davvero, stavolta. Mi sento leggero anch'io.",
		],
		"chiedi_legame_detesta": [
			"Con {chi}, ehm… il Signore dice di amare il prossimo. Non ha mai conosciuto {chi} da vicino.",
			"{chi} e io non ci parliamo. È brutto, per un prete. È brutto e, cioè, riposante.",
		],
		"chiedi_legame_detesta_segreto": [
			"Che resti tra noi, figliolo: non sopporto {chi}. Porgo la mano, e dentro la tasca l'altra fa le corna. Che Dio mi perdoni.",
			"In confessione dovrei andarci io, per quello che penso di {chi}. Sorrido, sorrido. Mi fa male la faccia.",
		],
		"banco_fuori_turno": [
			"Adesso no, figliolo. Passi quando è aperto. Bussate e vi sarà aperto, ma agli orari giusti.",
			"Ehm, ora non è il momento. Ripassi. Cioè, non subito.",
		],
		"segreto_ammette:gemello": [
			"Lino. Mi chiamo Lino. Livio è in Argentina dal '98, con una signora. La mamma voleva un figlio prete, e io… avevo la stessa faccia.",
		],
		"segreto_nega:gemello": [
			"Un fratello? Ehm, siamo tutti fratelli. Il latino si dimentica, figliolo, a una certa età. Anche la mano con cui si scrive.",
		],
		"segreto_grato:gemello": [
			"È la prima volta in tanti anni che qualcuno sa come mi chiamo e resta seduto. Se ripassa Le racconto della mamma.",
		],
		"ricatto_rifiuta:gemello": [
			"No. Ho mentito a mia madre per farla contenta. Non mentirò a Lei per farLa ricca. Vada, per carità.",
		],
		"ricatto_paga:gemello": [
			"{soldi}. Dalle offerte. Che sarebbero per un prete vero. Santo cielo, che pasticcio.",
		],
		"segreto_ammette:lettere_alla_pina": [
			"Le scrivo la domenica sera. Non le spedisco. Conta le caramelle a voce alta, l'ha mai sentita? Ecco. Io aspetto che arrivi a dodici.",
		],
		"segreto_nega:lettere_alla_pina": [
			"Nel breviario? Sono preghiere. Cominciano con «Cara» perché, ehm, Santa Cara. Santa Chiara. Chiara.",
		],
		"segreto_grato:lettere_alla_pina": [
			"Grazie, figliolo. Se arrossisco quando passa Lei, dica pure che è la stufa. Anche d'agosto.",
		],
		"ricatto_rifiuta:lettere_alla_pina": [
			"Si può far pagare tutto, ma non questo. È l'unica cosa pulita che ho in quel breviario. Vada via.",
		],
		"ricatto_paga:lettere_alla_pina": [
			"{soldi}. Li prenda. Ma le lettere no. Quelle non hanno prezzo e, ehm, neanche francobollo.",
		],
		"segreto_ammette:miniera": [
			"Insegnavo chimica, a Biella. La ricetta è mia. Poi il tetto della chiesa pioveva dentro e io… mea culpa. Mea grandissima culpa, al novantanove per cento di purezza.",
		],
		"segreto_nega:miniera": [
			"La bilancia? È per le ostie. La diocesi è, ehm, molto precisa sul peso. Di notte pregavo.",
		],
		"segreto_grato:miniera": [
			"Lei tace e io non merito niente. È esattamente quello che i preti chiamano grazia. Adesso capisco la parola.",
		],
		"ricatto_rifiuta:miniera": [
			"No, figliolo. Con quella roba ho già venduto l'anima una volta. Non me ne avanza una per Lei.",
		],
		"ricatto_paga:miniera": [
			"{soldi}. Sono già sporchi, non si senta in colpa. Cioè, si senta in colpa. Almeno Lei.",
		],
	}

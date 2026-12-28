extends RefCounted
## Le battute di Ettore sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/ettore.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"{chi}. L'ora del decesso l'ho scritta io, {quando}. La causa la conoscevo: sta passando adesso, sulle Sue gambe.",
			"Il cuore di {chi} ha smesso {quando}. Il Suo, a quanto vedo, batte regolare. È questo che non mi spiego.",
		],
		"passato_spari": [
			"Da quando ha sparato, {quando}, ho un fischio nell'orecchio sinistro. In si bemolle. Pessima prognosi.",
			"{quando} Lei ha sparato in paese e io ho finito le gocce per il cuore. Le mie, non quelle dei pazienti.",
		],
		"passato_botte": [
			"La lesione che mi ha procurato {quando} è guarita, dicono. Dicono i manuali. La lesione non li ha letti.",
			"Quando La vedo mi sale la pressione: centosessanta su cento. Da quel giorno. Me la misuro apposta.",
		],
		"passato_botte_altri": [
			"I punti a {chi} li ho messi io, {quando}. Li ho contati. Lei quanti ne ha contati, mentre picchiava?",
			"Ho curato quello che Lei ha fatto a {chi}. C'è una cosa che non si sutura, caro. Le lascio indovinare.",
		],
		"passato_furto": [
			"Da quel giorno mi manca della roba. Diagnosi: mano lunga. È una patologia. Lei la conosce bene.",
			"{quando} Lei si è servito da solo, a casa mia o quasi. Da allora chiudo a chiave anche il termometro.",
		],
		"passato_minaccia": [
			"Le Sue minacce di quella volta mi hanno tolto il sonno. Il sonno, alla mia età, non ricresce.",
			"Lei {quando} mi ha minacciato. Verba volant, dicono. Le Sue sono rimaste sullo stomaco.",
		],
		"passato_tradito": [
			"La fiducia è un organo delicato. Lei {quando} me l'ha asportata senza anestesia.",
			"Ho provato a credere di nuovo alla Sua parola, dopo quel giorno. Rigetto. Il corpo è saggio.",
		],
		"passato_insulto": [
			"Quello che mi ha dato {quando} l'ho cercato nel prontuario. Non è una malattia. Peccato, l'avrei curata.",
			"L'insulto di quella volta: cicatrizzato male. Tira, quando cambia il tempo e quando arriva Lei.",
		],
		"passato_bestia": [
			"Le bestie non sanno descrivere il dolore, caro. Lo guardano e basta. Quello sguardo io l'ho visto.",
			"Io non sono un veterinario, ma quello che ha fatto a quella bestia lo so diagnosticare benissimo.",
		],
		"passato_salvato": [
			"Per prognosi io dovevo essere morto. L'ha smentita Lei. È la prima volta che sono contento di avere sbagliato.",
			"Ogni mattina mi misuro il polso. C'è. E ogni mattina, ahimè, mi tocca pensare bene di Lei.",
		],
		"passato_aiuto": [
			"Quello che ha fatto per me {quando} mi ha giovato più delle pastiglie. E senza effetti collaterali.",
			"La Sua gentilezza di quella volta la ricordo, sa? Terapia breve, beneficio lungo. Raro.",
		],
		"passato_compagnia": [
			"{quando}, in compagnia Sua, mi sono scordato di misurarmi la febbre. Un'ora intera. Se ne rende conto?",
			"Siamo stati bene, {quando}. Io stare bene non lo dico mai: porta scalogna. Ma tant'è.",
		],
		"passato_abitudine": [
			"Lei ormai è una cura a dosi regolari. Se la sospende, declino ogni responsabilità.",
			"Quando un giorno non passa, mi preoccupo. Poi penso che sia morto. Poi arriva. Non lo faccia più.",
		],
		"passato_perdonato": [
			"Quel vecchio malanno tra noi è in completa remissione. Non lo grattiamo.",
			"Per la storia di quella volta: guarigione clinica. Resta una cicatrice piccola, dà carattere.",
		],
		"chiedi_legame_detesta": [
			"{chi}? Allergia. Riconosciuta, documentata, e nota a tutto il paese.",
			"Io e {chi}? Incompatibilità. Come certi farmaci: presi insieme, si finisce all'ospedale.",
		],
		"chiedi_legame_detesta_segreto": [
			"Segreto professionale: {chi} mi provoca l'orticaria. Saluto con la mano in tasca, così non si vede che mi gratto.",
			"Glielo dico sottovoce: {chi} mi resta sullo stomaco. Ma visito con tanta gentilezza che nessuno se n'è mai accorto.",
		],
		"banco_fuori_turno": [
			"L'ambulatorio è chiuso. Se non sanguina, torni in orario. Se sanguina, tamponi e torni in orario.",
			"Adesso non esercito. Anche i medici riposano. Male, ma riposano.",
		],
		"segreto_ammette:specializzazione": [
			"Mi mancava un esame. Uno. Quello lassù, in cornice, è di mio cugino: si chiama come me, ha studiato di più. Eppure nessuno è mai morto. Quasi nessuno.",
		],
		"segreto_nega:specializzazione": [
			"Pavia. L'ho fatta a Pavia. O Torino, che è vicina. L'anno sul diploma è un errore di stampa, capita ai migliori.",
		],
		"segreto_grato:specializzazione": [
			"Lei non sa cosa mi ha tolto di dosso. Trent'anni che aspetto che qualcuno chieda il numero di matricola. Grazie, caro.",
		],
		"ricatto_rifiuta:specializzazione": [
			"Lo dica, lo dica. E poi al prossimo febbrone chi chiama, mio cugino? Fuori.",
		],
		"ricatto_paga:specializzazione": [
			"{soldi}. Mi costava meno dare l'esame. Era Anatomia, ahimè. La detestavo.",
		],
		"segreto_ammette:bara": [
			"Noce massiccio. Modello Riposo. Ogni tanto mi ci stendo, per abituarmi. Le dirò: per la schiena è ottima.",
		],
		"segreto_nega:bara": [
			"Nel ripostiglio c'è un armadio per le lenzuola. Orizzontale. Con le maniglie. È un armadio svedese.",
		],
		"segreto_grato:bara": [
			"Molto gentile. In cambio Le faccio la prognosi: vivrà a lungo. Lunghissimo. Quasi mi dispiace per Lei.",
		],
		"ricatto_rifiuta:bara": [
			"Per una bara? Caro mio, quella è l'unica cosa in casa mia che ho pagato fino all'ultimo centesimo. No.",
		],
		"ricatto_paga:bara": [
			"{soldi}. Erano per il cuscino di raso. Riposerò sul cotone, pazienza.",
		],
		"segreto_ammette:carte_segnate": [
			"Un puntino d'ago sul dorso, sull'angolo. Ci vuole mano ferma. Gigi perde sempre, e io ogni giovedì mi dico «l'ultima». Habitus. Vizio.",
		],
		"segreto_nega:carte_segnate": [
			"È statistica, caro. Chi osserva, vince. La lente è per leggere, ho la vista di un uomo di cent'anni.",
		],
		"segreto_grato:carte_segnate": [
			"Grazie. Giovedì, giuro, lo faccio vincere. Una mano. La prima, che è quella che conta meno.",
		],
		"ricatto_rifiuta:carte_segnate": [
			"Ho il mazzo segnato e secondo Lei non riconosco un bluff? Non pago. Buonasera.",
		],
		"ricatto_paga:carte_segnate": [
			"{soldi}. Sono quelli di Gigi, a voler essere precisi. Un giro lungo, per finire in tasca Sua.",
		],
	}

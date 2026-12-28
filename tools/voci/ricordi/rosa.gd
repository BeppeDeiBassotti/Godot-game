extends RefCounted
## Le battute di Rosa sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/rosa.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"La sedia di {chi} non la do più a nessuno, tesoro. A nessuno. E tu {quando}… non mi far parlare. Per una volta non mi far parlare.",
			"Detto tra noi: ho visto il funerale di {chi} dalla finestra, perché non mi tenevano le gambe. Tu dov'eri?",
		],
		"passato_spari": [
			"Da quando hai sparato, {quando}, ho perso metà clienti la sera. Metà! L'altra metà beve il doppio, ma non è quello il punto.",
			"Madonna santa, {quando}! Ho ancora il buco nella memoria. Il botto, e poi io sotto il tavolo sei con il rosario. E la moka sul fuoco.",
		],
		"passato_botte": [
			"Le mani addosso a me, {quando}. A me! Io il tuo nome l'ho servito a tutti, tesoro. Come antipasto.",
			"Me lo ricordo ogni volta che alzo un vassoio. Fa male qui. Fa male. E tu lo sai perché.",
		],
		"passato_botte_altri": [
			"Quello che hai fatto a {chi} qui dentro si racconta ancora. E io, detto tra noi, non aggiungo niente. Non serve. Non serve proprio.",
			"{chi}, dopo quel giorno, qui al banco non teneva fermo il bicchiere. L'ho visto io. L'ho visto io, tesoro.",
		],
		"passato_furto": [
			"Da quel giorno mi manca roba. Io so tutto di tutti, tesoro: vuoi che non sappia le tue mani?",
			"Quello che hai preso {quando} ha un prezzo. Tutto ha un prezzo. Il tuo, da me, è salito.",
		],
		"passato_minaccia": [
			"{quando} mi hai minacciata, e io ho fatto finta di niente davanti ai clienti. Davanti! Dietro ho rotto tre piatti.",
			"Quelle parole le so a memoria, tesoro. A memoria. Le dico anche con la tua voce, vengono benissimo.",
		],
		"passato_tradito": [
			"{quando} mi avevi dato la parola. Io, detto tra noi, le parole degli altri le do in giro. La mia, mai.",
			"Mi hai fatto fare la figura della scema, {quando}. A me. Che la figura della scema la faccio fare agli altri!",
		],
		"passato_insulto": [
			"Quello che mi hai detto {quando} l'ho sentito benissimo. Benissimo. Gli orecchini li metto apposta.",
			"Tesoro, io dimentico i nomi, i compleanni, il sale. Ma quello che mi hai detto {quando}, no.",
		],
		"passato_bestia": [
			"Povera bestia. Povera bestia! {quando} qui non ha mangiato nessuno. Io ho buttato via una teglia intera. Per causa tua.",
			"Uno che fa male a una bestia, il caffè glielo faccio lo stesso. Ma amaro. Lo zucchero te lo devi meritare.",
		],
		"passato_salvato": [
			"Tesoro mio. Se sono qui a romperti le orecchie, è merito tuo. Tuo! Da me non paghi. Mai più. Be', il vino sì.",
			"Lo racconto a tutti che mi hai salvato la vita. A tutti! Nella mia versione piovono anche sassi, ma il succo è quello.",
		],
		"passato_aiuto": [
			"Quel piacere che mi hai fatto, tesoro, non me lo sono scordato. Io i piaceri li segno. Sul cuore, non sul conto.",
			"Detto tra noi: {quando} sei stato un signore. Un signore. L'ho detto anche a quelli che non me l'hanno chiesto.",
		],
		"passato_compagnia": [
			"Ma quanto siamo stati bene, {quando}? Quanto? Non ho neanche origliato gli altri tavoli.",
			"Ripensavo a quella volta, tesoro, e ridevo da sola con la moka. Gigi ha pensato che ridevo della sua. Figurati!",
		],
		"passato_abitudine": [
			"Eccolo, il mio cliente! Se tardi cinque minuti chiedo in giro. Cinque! Poi dicono che sono curiosa.",
			"Tu qui ormai sei di casa, tesoro. Ti manca solo il grembiule. Ne ho uno, eh. Ne ho uno.",
		],
		"passato_perdonato": [
			"Quella storia tra noi? Roba vecchia, tesoro. Ne ho di più fresche. Molto più fresche!",
			"Acqua passata, dai. L'ho raccontata così tante volte che non mi fa più neanche rabbia.",
		],
		"chiedi_legame_detesta": [
			"{chi}? Tesoro, non farmi cominciare. Non farmi cominciare! …Troppo tardi: è una persona impossibile, e lo sa tutto il paese.",
			"Io e {chi}? Cane e gatto. E il gatto sono io, che ho le unghie più curate.",
		],
		"chiedi_legame_detesta_segreto": [
			"Detto tra noi, ma tra noi davvero: {chi} mi dà sui nervi solo a respirare. E io «tesoro, un caffè?». Tesoro un corno!",
			"Vieni qui, abbassa la testa. Con {chi} sorrido, sorrido. E poi il caffè lo faccio col fondo della moka. Quello di ieri.",
		],
		"banco_fuori_turno": [
			"Adesso no, tesoro. Adesso sono una signora qualunque. Quando apro l'osteria torno Rosa.",
			"Il banco è chiuso! Chiuso! Anche una moka ha bisogno di raffreddarsi.",
		],
		"segreto_ammette:posta_aperta": [
			"Col vapore della moka, tesoro. Tre minuti e la busta si apre da sola, come un fiore. Come fai a non guardare? Come fai? Poi richiudo. Con la colla buona!",
		],
		"segreto_nega:posta_aperta": [
			"La posta la porta tardi la corriera! E l'umidità scolla le buste. Le scolla e le rincolla. È un fenomeno.",
		],
		"segreto_grato:posta_aperta": [
			"Tesoro, tu sei un santo. La tua posta, da oggi, la tengo chiusa. Chiusa! Al massimo la guardo in controluce.",
		],
		"ricatto_rifiuta:posta_aperta": [
			"Ricatti me? Io ho letto la posta di tutto il paese, tesoro. Tutto. Vuoi proprio che cominciamo a raccontare?",
		],
		"ricatto_paga:posta_aperta": [
			"{soldi}. Più il francobollo. Ridi, ridi. Il francobollo l'ho sempre rimesso a posto!",
		],
		"segreto_ammette:malattia_rosa": [
			"Sono malata, tesoro. Quella brutta. Il mercoledì non vado dalla sarta. Vado in ospedale. A Gigi non l'ho detto, perché poi smette di far ridere. E già adesso non fa ridere.",
		],
		"segreto_nega:malattia_rosa": [
			"A Torino vado dalla sarta! Ho una sarta bravissima. Lentissima, ma bravissima. Le pastiglie sono per la digestione.",
		],
		"segreto_grato:malattia_rosa": [
			"Vieni qui. No, niente faccia triste, che la faccia triste la so fare da sola. Grazie. Grazie davvero.",
		],
		"ricatto_rifiuta:malattia_rosa": [
			"…Tu vuoi dei soldi. Per questo. Tesoro, io ho sentito di tutto, a quel banco, in trent'anni. Una cosa così non l'avevo mai sentita. Esci.",
		],
		"ricatto_paga:malattia_rosa": [
			"{soldi}. Erano per il viaggio di mercoledì. Vorrà dire che questo mercoledì resto a casa. Contento?",
		],
		"segreto_ammette:agnolotti": [
			"Surgelati, tesoro. Bertoldi, dodici minuti, acqua salata. A farli per davvero ci vogliono due giorni. Due giorni! E qui a mezzogiorno hanno fame.",
		],
		"segreto_nega:agnolotti": [
			"La pasta la tiro io, la mattina presto! Così presto che non mi vede nessuno. Nessuno!",
		],
		"segreto_grato:agnolotti": [
			"Bravo. E il burro e salvia, almeno quello, è mio. Il burro e la salvia. Stasera porzione doppia.",
		],
		"ricatto_rifiuta:agnolotti": [
			"Per un agnolotto? Ma dillo, dillo! Tanto li mangiano tutti da anni e fanno anche la scarpetta. Fuori!",
		],
		"ricatto_paga:agnolotti": [
			"{soldi}. Ci compravo quattro scatoloni. Quattro! Hai idea di quanti pranzi della domenica sono?",
		],
	}

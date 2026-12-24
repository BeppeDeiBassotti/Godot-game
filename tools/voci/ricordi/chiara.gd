extends RefCounted
## Le battute di Chiara sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/chiara.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"In classe il banco di chi manca lo lascio libero un giorno. Per {chi} l'ho lasciato libero nella testa. È ancora lì. E tu passi.",
			"«Ed è subito sera.» Quella di {chi} è stata {quando}. Il verso è di Quasimodo. Il resto è tuo.",
		],
		"passato_spari": [
			"Da quando hai sparato, {quando}, i bambini disegnano tutti la stessa cosa. Non ho avuto il cuore di mettere il voto.",
			"{quando} hai sparato e io ho fatto cantare i bambini, forte, per coprire. Abbiamo cantato per un'ora. Avevo le ginocchia di carta.",
		],
		"passato_botte": [
			"Ho detto ai bambini che ero caduta, {quando}. Una maestra non dovrebbe dire bugie. Me l'hai fatta dire tu.",
			"Il segno è andato via. Io però, quando alzi una mano, conto ancora fino a tre.",
		],
		"passato_botte_altri": [
			"Quello che hai fatto a {chi} non si corregge con la penna rossa. Ci ho pensato. Non si corregge e basta.",
			"A scuola insegno che si parla, prima. Tu {quando}, con {chi}, il «prima» l'hai saltato.",
		],
		"passato_furto": [
			"Ti sei preso una cosa mia, {quando}. «Prendere in prestito» ha un seguito, sai? Si chiama restituire.",
			"Da quel giorno manca della roba. Ho fatto l'appello due volte. Risultava assente, e risultavi presente tu.",
		],
		"passato_minaccia": [
			"Le minacce di quella volta erano pure sgrammaticate. Mi hanno fatto paura lo stesso. Uffa.",
			"Mi hai minacciata, {quando}. Io cito i poeti quando ho paura. Ho finito i poeti.",
		],
		"passato_tradito": [
			"Una promessa è un futuro semplice. La tua, {quando}, era un condizionale. Dovevo accorgermene.",
			"Mi ero fidata, {quando}. Bella parola, fiducia. Tre sillabe. Tu le hai rotte tutte e tre.",
		],
		"passato_insulto": [
			"Quella parola di allora l'ho segnata sul registro. Non il mio: quello dentro. È indelebile, scritta a penna.",
			"{quando} mi hai insultata e io ti ho corretto il congiuntivo. Poi a casa ho pianto. Il congiuntivo era giusto, tra l'altro.",
		],
		"passato_bestia": [
			"I bambini mi hanno chiesto della bestia. {quando}. Ho aperto la bocca e non è uscito neanche un verso.",
			"«O cavallina, cavallina storna»… Pascoli piangeva per una bestia. Tu {quando} non hai fatto una piega.",
		],
		"passato_salvato": [
			"Sono viva, ed è un indicativo presente. Grazie a te. Io ci metto il punto esclamativo, scusa: sono viva!",
			"Ho cercato una poesia per dirti grazie. Non ce n'è una giusta. Allora la dico io: mi hai salvata. Fine. Non fa rima.",
		],
		"passato_aiuto": [
			"Quello che hai fatto per me {quando}: dieci e lode. E io dieci e lode non lo do mai.",
			"Sai che ai bambini ho dato un tema su quella cosa? «Un gesto gentile.» Non ho fatto nomi. Avevo gli occhi lucidi, però.",
		],
		"passato_compagnia": [
			"{quando} siamo stati così bene! Ho dormito con la finestra aperta. Metaforicamente. Fa freddo.",
			"Ripensavo a quella volta. Si dice «ripensavo», imperfetto: è una cosa che non è ancora finita.",
		],
		"passato_abitudine": [
			"Quando passi suona la campanella. Quella mia, intendo. È una metafora. Niente, sono contenta.",
			"Sei l'unico che non fa mai assenze. Ti dovrei dare un premio. Una stellina?",
		],
		"passato_perdonato": [
			"Quella vecchia cosa l'ho cancellata. Con la gomma buona, quella che non lascia il segno.",
			"Pagina nuova, dai. Quella là l'abbiamo già letta, e non era neanche scritta bene.",
		],
		"chiedi_legame_detesta": [
			"{chi}? No. E ho finito gli eufemismi, te lo dico chiaro: no.",
			"Tra me e {chi} c'è un punto. Non una virgola. Un punto, e a capo. Lo sanno tutti.",
		],
		"chiedi_legame_detesta_segreto": [
			"Non dirlo: {chi} mi manda fuori dai gangheri. Sorrido come nelle foto di classe. Hai presente? Con i denti.",
			"In confidenza: con {chi} uso tutti i congiuntivi giusti. È il mio modo di tenere le distanze.",
		],
		"banco_fuori_turno": [
			"Adesso no, scusa. È suonata la campanella, sono fuori orario.",
			"Ripassa quando è aperto! «Il tempo è un bambino che gioca.» Il mio, adesso, riposa.",
		],
		"segreto_ammette:trasferimento": [
			"Sì, ho chiesto il trasferimento. Mesi fa. Ogni mattina guardo se c'è posta e spero di no. Poi spero di sì. Si può sperare in due direzioni?",
		],
		"segreto_nega:trasferimento": [
			"Io qui sto benissimo! Benissimo. L'ho detto due volte? È un rafforzativo.",
		],
		"segreto_grato:trasferimento": [
			"Grazie. Se lo sanno i bambini smettono di volermi bene in anticipo. I bambini fanno così, per portarsi avanti.",
		],
		"ricatto_rifiuta:trasferimento": [
			"Ho chiesto di andarmene, non ho ucciso nessuno! Anzi, sai cosa? Mi stai convincendo a partire. Fuori!",
		],
		"ricatto_paga:trasferimento": [
			"{soldi}. Era il biglietto della corriera. Solo andata. Vedi? Adesso resto. Contento?",
		],
		"segreto_ammette:fiamma_dolomiti": [
			"«Lui la guardò, selvaggio, tra le capre.» Sì. Sono io Fiamma Dolomiti. Il margaro dell'ultimo libro è… un personaggio inventato. Inventatissimo. Se lo scopre Tóni mi trasferisco sulla luna.",
		],
		"segreto_nega:fiamma_dolomiti": [
			"Correggo bozze per una casa editrice. Certe bozze sono molto… calde. Io metto solo le virgole.",
		],
		"segreto_grato:fiamma_dolomiti": [
			"Grazie! Nel prossimo ti ci metto. Vuoi essere un guardacaccia o un conte decaduto? Il conte ha più scene.",
		],
		"ricatto_rifiuta:fiamma_dolomiti": [
			"Un ricatto! Al capitolo sei! Che banalità. Fiamma ti avrebbe già buttato giù da un dirupo. Esci!",
		],
		"ricatto_paga:fiamma_dolomiti": [
			"{soldi}. I diritti d'autore di «Il margaro selvaggio». Due anni di vendite. Sì, sono tutti qui.",
		],
		"segreto_ammette:soldi_scuola": [
			"Di notte, in piazza, dove prende. Gioco col telefono. Ho perso i miei, poi quelli che non avevo, poi quelli della scuola. Tre verbi, tutti al passato. Vorrei che fosse passato.",
		],
		"segreto_nega:soldi_scuola": [
			"È aumentato il gasolio! E i gessetti. Hai idea di quanto costano i gessetti? Ecco, neanch'io… cioè, tanto.",
		],
		"segreto_grato:soldi_scuola": [
			"Non lo dici? Allora aiutami. Non a nasconderlo. A smettere. È la prima volta che lo chiedo a qualcuno.",
		],
		"ricatto_rifiuta:soldi_scuola": [
			"Mettiti in coda! Quelli di Torino scrivono lettere, almeno. Tu non hai fatto neanche la minuta. Vattene.",
		],
		"ricatto_paga:soldi_scuola": [
			"{soldi}. Sai cosa sono? Pastelli. Dodici scatole. Io ho già toccato il fondo della scuola, adesso ci sei anche tu.",
		],
	}

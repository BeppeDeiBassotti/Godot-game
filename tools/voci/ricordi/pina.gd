extends RefCounted
## Le battute della Pina sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/pina.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"Il conto di {chi} l'ho chiuso {quando}. Con una riga. Ne ho chiusi tanti, guardi, ma quella riga mi è venuta storta.",
			"Uno, due, tre… mi fermo sempre dove si metteva {chi} a far la fila. E poi alzo gli occhi e c'è Lei.",
		],
		"passato_spari": [
			"Da quando ha sparato, {quando}, Nino si nasconde dietro le scatole di pelati. Sono sei scatole. Le ho contate con lui, sotto.",
			"{quando} Lei ha sparato e io ho perso il conto. In vent'anni di negozio, mai perso il conto. Quella volta sì.",
		],
		"passato_botte": [
			"Le mani addosso, a me, {quando}. Quella non è a debito. Quella è a vita.",
			"Sotto il banco adesso tengo il mattarello. Grande. Da quel giorno. Indovini per chi.",
		],
		"passato_botte_altri": [
			"A {chi} ho mandato due etti di prosciutto e un cerotto, {quando}. Il cerotto lo dovrei mettere sul Suo conto.",
			"Io vendo a tutti, guardi. Ma a Lei, dopo quello che ha fatto a {chi}, il resto lo appoggio sul banco. Non in mano.",
		],
		"passato_furto": [
			"Da quel giorno mi manca della merce. So il peso, so il prezzo, e so anche le dita. E poi? Cos'altro?",
			"Quello che si è preso {quando} l'ho segnato. Con gli interessi. Gli interessi, sa, crescono anche di notte.",
		],
		"passato_minaccia": [
			"{quando} Lei mi ha minacciata, e io ho sorriso e Le ho chiesto «e poi? cos'altro?». Mi tremavano le mani, sotto il banco.",
			"Quelle Sue parole le ho pesate. Tre etti e mezzo di cattiveria, senza la carta.",
		],
		"passato_tradito": [
			"{quando} mi aveva dato la Sua parola. Io a credito ci do la pasta, guardi, ma la fiducia ormai solo in contanti.",
			"Lei {quando} è mancato di parola. Uno. Al due chiudo il conto. Al tre chiudo la porta.",
		],
		"passato_insulto": [
			"Quello che mi ha detto {quando} l'ho scritto sul quaderno. In rosso. Sotto ci ho lasciato lo spazio per le scuse. È ancora bianco.",
			"Io ne sento tante, al banco. Ma quella tua non era da banco. Era da stalla.",
		],
		"passato_bestia": [
			"Quella bestiolina, {quando}. Nino ci ha pianto due giorni. Due giorni, li ho contati. Chi me li ridà?",
			"Io il macinato lo vendo, guardi, non faccio la santa. Ma quello che ha fatto Lei è un'altra cosa.",
		],
		"passato_salvato": [
			"Nino ha ancora la mamma, e io so grazie a chi. Il Suo conto l'ho strappato. Io! Strappato un conto!",
			"Mi ha salvato la vita, e io so quanto costa tutto, qui dentro. Quello no. Quello non ha il cartellino.",
		],
		"passato_aiuto": [
			"La gentilezza di quella volta l'ho scritta dalla parte dell'avere. È una pagina che uso poco. È ancora nuova.",
			"Lei {quando} mi ha dato una mano senza chiedere niente. Ho aspettato il conto. Non è arrivato. Sono rimasta di sasso.",
		],
		"passato_compagnia": [
			"{quando} siamo stati proprio bene. Un'oretta. Io un'oretta la passo a contare, di solito. Quella non l'ho contata.",
			"Ripensavo a quelle nostre quattro chiacchiere. Quattro, per modo di dire. Saranno state quaranta.",
		],
		"passato_abitudine": [
			"La aspettavo. Ho già il pacchettino pronto. Se un giorno non viene mi resta il pacchettino, e mi resta male.",
			"Lei è un cliente fisso. E poi? E poi, guardi, è anche una compagnia.",
		],
		"passato_perdonato": [
			"Quella vecchia faccenda l'ho depennata. Una riga sopra, bella dritta. Pari e patta.",
			"Conto chiuso, per quella volta. Non mi deve niente. Quasi mi dispiace, mi ci ero abituata.",
		],
		"chiedi_legame_detesta": [
			"{chi}? Quando entra, giro il cartello su «chiuso». Alle dieci di mattina. Lo sanno tutti.",
			"Con {chi} parlo a cifre. «Tre e venti.» Basta. Neanche «grazie».",
		],
		"chiedi_legame_detesta_segreto": [
			"Glielo dico piano, che il banco ha orecchie: non posso soffrire {chi}. Peso giusto, sorriso giusto, e dentro conto fino a cento.",
			"Con {chi} sono sempre gentile, ha notato? Costa pochissimo, la gentilezza. È l'unico sconto che faccio.",
		],
		"banco_fuori_turno": [
			"Adesso sono chiusa. Il negozio, e anch'io. Ripassi all'orario, che è scritto grosso.",
			"Fuori orario non vendo neanche uno spillo. E poi? E poi niente, buona serata.",
		],
		"segreto_ammette:quaderno_debiti": [
			"Due quaderni. Uno vero, e uno col dieci per cento sopra. Uno, due. Lo sapevo che prima o poi arrivava qualcuno che sa contare.",
		],
		"segreto_nega:quaderno_debiti": [
			"Sono gli interessi, tesoro. Li fanno tutti. Le banche li fanno, e non Le regalano neanche la caramella.",
		],
		"segreto_grato:quaderno_debiti": [
			"Guardi, il Suo conto lo tengo sul quaderno vero. È un onore, sa? Ci sta solo Lei.",
		],
		"ricatto_sfida:quaderno_debiti": [
			"Lei vuole una percentuale sulla mia percentuale? Ma si ascolta? Quella è la porta, si apre a spinta.",
		],
		"ricatto_paga:quaderno_debiti": [
			"{soldi}. Li metto a bilancio alla voce «umidità». Un po' di umidità ce l'hanno tutti.",
		],
		"segreto_ammette:bruno_non_torna": [
			"Tre anni. La giacca è ancora lì, la spolvero. Cioè, non la spolvero. È partito con la corriera delle sette e io alle sette e un quarto ho detto a tutti: «torna sabato». Quanti sabati sono, in tre anni?",
		],
		"segreto_nega:bruno_non_torna": [
			"Bruno è in giro con la corriera. Torna la settimana prossima. Turni lunghi. Sa com'è, i turni.",
		],
		"segreto_grato:bruno_non_torna": [
			"Grazie. Nino chiede, sa? Ogni tanto. E io taglio il salame. Ne ho tagliato tanto, di salame, in questi anni.",
		],
		"ricatto_mani:bruno_non_torna": [
			"Mio marito se n'è andato, e Lei viene a farci la cresta? Venga, venga più vicino. Il mattarello non lo vede bene, da lì.",
		],
		"ricatto_sfida:bruno_non_torna": [
			"Lo dica. Così sabato non devo più dire che torna sabato. Mi fa un favore, guardi.",
		],
		"ricatto_paga:bruno_non_torna": [
			"{soldi}. Lui, quando è andato via, almeno non ha chiesto niente.",
		],
		"segreto_ammette:vincita": [
			"Quattrocentomila. Sei numeri. Li ho contati undici volte, poi ho incorniciato la schedina e sono scesa ad aprire il negozio. Cosa dovevo fare, stare a letto?",
		],
		"segreto_nega:vincita": [
			"Ma se arriviamo a fine mese per miracolo! Vede questa? È una moneta da due centesimi. Io la raccolgo.",
		],
		"segreto_grato:vincita": [
			"Bravo. Se lo sanno, vengono tutti a prestito. Io così so chi mi vuole bene e chi mi vuole bene per il pane.",
		],
		"ricatto_sfida:vincita": [
			"Io rincorro la gente per due euro e secondo Lei ne regalo a Lei? Non ha capito con chi parla. Fuori.",
		],
		"ricatto_paga:vincita": [
			"{soldi}. Mi restano trecentonovantanovemila e qualcosa. Il «qualcosa» lo so a memoria. Mi ha rovinato la cifra tonda.",
		],
	}

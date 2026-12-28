extends RefCounted
## Le battute di Nino sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/nino.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"La mamma dice che {chi} è in cielo. Ma i grandi, quando passi tu, smettono di parlare. Perché?",
			"{chi} mi salutava sempre. {quando} ha smesso. Si smette così? Tutto in una volta?",
		],
		"passato_spari": [
			"Quando hai sparato, {quando}, sono stato sotto il banco con la mamma. Contava le scatole. Io contavo lei.",
			"Hai ancora il fucile? {quando} hai fatto BUM e io mi sono fatto… niente. Non mi sono fatto niente.",
		],
		"passato_botte": [
			"{quando} mi hai fatto male. La maestra dice che si dice «perché». Allora: perché?",
			"Non vengo vicino. La mamma ha detto due metri. Li ho misurati coi piedi.",
		],
		"passato_botte_altri": [
			"Ho visto cosa hai fatto a {chi}. Poi ho giocato a biglie ma non mi divertivo.",
			"{chi} ti ha fatto qualcosa? No? E allora perché {quando} hai menato? I grandi non lo spiegano.",
		],
		"passato_furto": [
			"{quando} mi mancava una cosa. L'ho cercata dappertutto. Anche nelle tasche dell'altro giubbotto. Ce l'hai tu?",
			"La mamma dice: chi ruba un uovo ruba un bue. Tu il bue ce l'hai già?",
		],
		"passato_minaccia": [
			"Quella cosa brutta che mi hai detto {quando}, l'ho sognata. Nel sogno però avevo un cane grandissimo.",
			"Mi hai fatto paura, {quando}. Non l'ho detto alla mamma. Cioè, l'ho detto solo alla mamma.",
		],
		"passato_tradito": [
			"Avevi promesso! {quando}! Le promesse col mignolo non scadono, lo sai?",
			"Ti ho aspettato, {quando}. Poi era buio. Poi la mamma ha detto «vedi?». Che cosa dovevo vedere?",
		],
		"passato_insulto": [
			"Ho chiesto alla maestra cosa vuol dire la parola che mi hai detto {quando}. È diventata rossa.",
			"{quando} mi hai detto una cosa brutta. Io ne so una peggio. Ma non la dico, che sono educato.",
		],
		"passato_bestia": [
			"Perché hai fatto male a quella bestia? Non sapeva neanche parlare. Non poteva dire basta.",
			"Se ti compri un cane, me lo dici? Così lo avverto.",
		],
		"passato_salvato": [
			"Tu mi hai salvato! Lo racconto a tutti! Nella mia versione c'è anche un drago, ti dispiace?",
			"La mamma dice che ti devo la vita. Posso darti anche la figurina doppia?",
		],
		"passato_aiuto": [
			"Mi ricordo di quella volta, che mi hai aiutato! L'ho detto alla maestra e ho preso «bravo» anch'io.",
			"Sai quella cosa bella che hai fatto {quando}? La voglio fare anch'io a qualcuno. Però più grande.",
		],
		"passato_compagnia": [
			"{quando} mi sono divertito un sacco! Lo rifacciamo? Adesso? Domani? Adesso?",
			"Ti ricordi {quando}? Io sì! Ho riso così tanto che mi è uscita la gazzosa dal naso. Cioè, l'aria.",
		],
		"passato_abitudine": [
			"Eccoti! Lo sapevo! Ho detto alla mamma: adesso arriva. E lei: chi? E io: lui!",
			"Passi sempre a salutarmi. Gli altri grandi hanno fretta. Tu perché no?",
		],
		"passato_perdonato": [
			"Non sono più arrabbiato per quella cosa. Mi è passato mentre mangiavo il gelato.",
			"Facciamo che quella cosa non è successa? Io ho già fatto. Tocca a te.",
		],
		"chiedi_legame_detesta": [
			"{chi}? Bleah. No no no. Lo sanno tutti!",
			"Io con {chi} non ci gioco. Neanche se è l'ultima persona del mondo. Neanche a briscola.",
		],
		"chiedi_legame_detesta_segreto": [
			"Non lo dici a nessuno? {chi} non mi piace. Dico «buongiorno» perché la mamma mi guarda.",
			"Shhh. A {chi} faccio la linguaccia. Però quando si gira, che sono educato.",
		],
		"banco_fuori_turno": [
			"Adesso è chiuso! La mamma dice che bisogna rispettare gli orari. Anche tu.",
			"Io non posso vendere niente. L'ultima volta ho dato le caramelle a metà. Metà caramella.",
		],
		"segreto_ammette:papa_carabiniere": [
			"L'appuntato è il mio papà. L'ho scoperto io! Camminiamo uguale. Guarda: uno, due, uno, due. Però lui ancora non lo sa. Glielo dico quando sono alto.",
		],
		"segreto_nega:papa_carabiniere": [
			"Me l'ha detto un uccellino. Non posso dire quale. Era marrone.",
		],
		"segreto_grato:papa_carabiniere": [
			"Grazie! Quando il mio papà mi fa vicecarabiniere, tu sei il secondo che non arresto. La prima è la mamma.",
		],
		"ricatto_rifiuta:papa_carabiniere": [
			"Lo dico al mio papà carabiniere! E ti mette in cella! Con l'acqua fredda!",
		],
		"ricatto_paga:papa_carabiniere": [
			"{soldi}. Erano per il cappello da carabiniere. Adesso devo farlo di cartone.",
		],
		"segreto_ammette:spia_di_rosa": [
			"La Rosa mi dà due caramelle se le dico cosa si dice in negozio. Tre se si dice di lei. Io non faccio la spia. Faccio il… racconto.",
		],
		"segreto_nega:spia_di_rosa": [
			"Le caramelle me le ha regalate la Rosa perché sono bravo. Bravo a fare cosa? Bravo e basta.",
		],
		"segreto_grato:spia_di_rosa": [
			"Se vuoi, per te ascolto gratis. Cioè, una caramella. Ma piccola.",
		],
		"ricatto_rifiuta:spia_di_rosa": [
			"No! Se lo dici alla mamma, io dico alla Rosa che sei tu quello che parla. Ecco!",
		],
		"ricatto_paga:spia_di_rosa": [
			"{soldi}. Le caramelle le ho mangiate. Vuoi le carte?",
		],
		"segreto_ammette:statua_rotta": [
			"Volevo solo battere il cinque alla santa. La mano è venuta via. Il dito ce l'ho ancora, nella scatola. Hanno dato la colpa a Michele, lui non ha detto niente, e io… zitto. Sono cattivo?",
		],
		"segreto_nega:statua_rotta": [
			"È caduta da sola! Le statue cadono. Di notte. Quando sono stanche.",
		],
		"segreto_grato:statua_rotta": [
			"Davvero non lo dici? Allora domani a Michele do la mia merenda. Tutta la settimana. Tranne giovedì che c'è il cioccolato.",
		],
		"ricatto_rifiuta:statua_rotta": [
			"Non ho soldi! Ho nove anni! Ho un dito di santa, vuoi quello?",
		],
		"ricatto_paga:statua_rotta": [
			"{soldi}. Erano per aggiustare la mano. Adesso la santa come fa?",
		],
	}

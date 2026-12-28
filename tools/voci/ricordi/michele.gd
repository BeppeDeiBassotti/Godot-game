extends RefCounted
## Le battute di Michele sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/michele.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"{chi} non c'è più. {quando}. Al suo posto, in piazza, c'è uno spazio. Ci passo di lato.",
			"So chi è stato, con {chi}. Lo sai anche tu. Non dico altro.",
		],
		"passato_spari": [
			"Quando hai sparato gli uccelli sono andati via. Era {quando}. Ne sono tornati undici.",
			"Il rumore di quella volta non è finito. È solo lontano.",
		],
		"passato_botte": [
			"Mi hai fatto male, {quando}. Quel giorno ho contato i sassi della strada. Erano duecentosei.",
			"Non mi avvicino. Ricordo le mani.",
		],
		"passato_botte_altri": [
			"Ho visto {chi} per terra, {quando}. Il papà dice di non guardare. Io guardo.",
			"{chi} adesso cammina sul lato opposto al tuo. Non lo sa. Io sì.",
		],
		"passato_furto": [
			"La roba di quella volta so dov'è finita. Lo sa anche la gazza.",
			"Quella cosa era mia. Lo spazio vuoto l'ho tenuto. È grande così.",
		],
		"passato_minaccia": [
			"{quando} parlavi piano. Quelli che gridano fanno meno paura.",
			"Mh. Ricordo cosa hai detto. Di notte lo sento uguale.",
		],
		"passato_tradito": [
			"Avevi detto una cosa, {quando}. Poi ne hai fatta un'altra. L'ho segnato.",
			"Le promesse sono ghiaccio. Tu {quando} ci hai saltato sopra.",
		],
		"passato_insulto": [
			"Quella parola di allora. L'ho scritta su un foglio e l'ho messa nel torrente. È tornata su.",
			"Mh. Le parole restano. Anche quella.",
		],
		"passato_bestia": [
			"La bestia ti guardava. {quando}. Non era arrabbiata. Era peggio.",
			"Gli animali se lo dicono tra loro. Adesso lo sanno tutti.",
		],
		"passato_salvato": [
			"Ero dalla parte del buio. Mi hai preso per la manica. È ancora lunga, la manica.",
			"Se ti perdi nel bosco, stai fermo. Ti vengo a prendere io. Così siamo pari.",
		],
		"passato_aiuto": [
			"Quello che hai fatto {quando}. L'ho messo nella scatola delle cose che tengo.",
			"{quando} sei stato gentile. Non hai fatto domande, dopo. Era la parte migliore.",
		],
		"passato_compagnia": [
			"{quando} siamo stati zitti insieme. Eri bravo.",
			"Ho pensato a quella volta. Mh. Era giusta.",
		],
		"passato_abitudine": [
			"Sapevo che arrivavi. I passi ormai li conosco.",
			"Vieni sempre. Anche gli alberi restano. È una cosa buona.",
		],
		"passato_perdonato": [
			"È passata. L'ho cancellata con la gomma. Si vede ancora, ma poco.",
			"Mh. Va bene. Adesso va bene.",
		],
		"chiedi_legame_detesta": [
			"{chi}? No.",
			"Dove c'è {chi}, io non ci sono.",
		],
		"chiedi_legame_detesta_segreto": [
			"{chi} ha due facce. Io saluto quella davanti.",
			"Mh. {chi} no. Ma non dirlo. Io non l'ho detto.",
		],
		"banco_fuori_turno": [
			"No. Adesso no.",
			"È chiuso. Anch'io.",
		],
		"segreto_ammette:gazza": [
			"Lei porta le cose che luccicano e io le tengo. Sotto il ponte. Gli occhiali, un ditale, una chiave. Non rubo. Lei regala.",
		],
		"segreto_nega:gazza": [
			"Le gazze sono tutte uguali. Non ne conosco.",
		],
		"segreto_grato:gazza": [
			"Allora la gazza ti lascerà qualcosa sul davanzale. Non chiedere di chi era.",
		],
		"ricatto_sfida:gazza": [
			"Dillo. Lei vola via. Tu no.",
		],
		"ricatto_paga:gazza": [
			"{soldi}. Luccicavano. Me li aveva portati lei.",
		],
		"segreto_ammette:poesie": [
			"Sì, le ho scritte io. Una per ognuno. Parlo poco perché le parole buone le tengo per il quaderno. La tua non è finita.",
		],
		"segreto_nega:poesie": [
			"Sono i compiti.",
		],
		"segreto_grato:poesie": [
			"Puoi leggerne una. La scegli tu, ma a occhi chiusi.",
		],
		"ricatto_sfida:poesie": [
			"Fallo. Poi nella tua poesia ci scrivo questo.",
		],
		"ricatto_paga:poesie": [
			"{soldi}. Era per un quaderno nuovo. Scriverò più piccolo.",
		],
		"segreto_ammette:disegno_miniera": [
			"Il papà entra nella montagna con la luce. Ha una faccia da mosca, di gomma. Io ero lì per conto mio. Non mi ha visto. L'ho disegnato, così non dovevo dirlo.",
		],
		"segreto_nega:disegno_miniera": [
			"È inventato. I papà non hanno la faccia da mosca.",
		],
		"segreto_grato:disegno_miniera": [
			"Se lo sa la mamma, piange. Se lo sa il papà, smette di fischiare. Grazie.",
		],
		"ricatto_sfida:disegno_miniera": [
			"No. È il mio papà. Vai via.",
		],
		"ricatto_paga:disegno_miniera": [
			"{soldi}. Adesso il disegno non c'è. Non c'è mai stato.",
		],
	}

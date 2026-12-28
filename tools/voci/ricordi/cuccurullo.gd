extends RefCounted
## Le battute dell'appuntato sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/cuccurullo.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"Il fascicolo di {chi} è ancora aperto. Lo tengo sulla scrivania, non nell'armadio. Lo guardo io e lui guarda me.",
			"{chi} non c'è più, da quel giorno. Il sottoscritto in tanti anni ne ha visti pochi, di morti. Quello me lo sogno, e ci sta pure Lei.",
		],
		"passato_spari": [
			"{quando} Lei ha sparato nel mio paese. A Napoli almeno facevano finta che erano i botti.",
			"Da quel giorno degli spari dormo con gli stivali. Lo metta a verbale Lei, che a me viene male.",
		],
		"passato_botte": [
			"{quando} Lei ha messo le mani addosso all'Arma. L'Arma ha una spalla che scrocchia, da allora. Sente? Ecco.",
			"Le botte di quella volta non stanno solo negli atti. Stanno nella schiena. Quando mi piego, penso a Lei.",
		],
		"passato_botte_altri": [
			"Lo stato in cui ha lasciato {chi} l'ho descritto in tre pagine, {quando}. Non le auguro di leggerle. Anzi, sì.",
			"Io {chi} lo vedo passare, e poi vedo passare Lei. Il sottoscritto fa due conti, e i conti non li dimentica.",
		],
		"passato_furto": [
			"{quando} è sparita della roba mia. A un appuntato! Al paese mio questo si chiama coraggio, o scemenza.",
			"La refurtiva di quella volta sta ancora in una casella vuota del registro. La casella ha già un nome a matita.",
		],
		"passato_minaccia": [
			"Minaccia a pubblico ufficiale, {quando}. Articolo e comma li so a memoria. La faccia Sua pure.",
			"Quello che mi ha detto {quando} gliel'ho perdonato? No. L'ho solo messo a protocollo.",
		],
		"passato_tradito": [
			"{quando} Lei mi aveva dato la Sua parola. Mammà diceva: chi manca una volta, manca due. E mammà non sbagliava mai.",
			"La parola Sua, dopo quel giorno, il sottoscritto la accetta solo in triplice copia.",
		],
		"passato_insulto": [
			"Oltraggio, {quando}. Potevo farLe il verbale. Non l'ho fatto perché avrei dovuto scriverci quella parola.",
			"Quello che mi ha detto {quando} me lo ripeto davanti allo specchio. Per vedere se è vero. Quasi mai.",
		],
		"passato_bestia": [
			"Maltrattamento di animale, {quando}. Il reato più triste che ho a registro. La vittima non poteva neanche firmare.",
			"Quella bestia non ha sporto denuncia. La sporgo io, ogni volta che La guardo.",
		],
		"passato_salvato": [
			"Se il sottoscritto è in servizio, è grazie a Lei. A mammà gliel'ho scritto. Vuole mandarLe le sfogliatelle.",
			"Io La dovrei controllare. Poi mi ricordo chi mi ha rimesso in piedi, e guardo da un'altra parte. Per un minuto.",
		],
		"passato_aiuto": [
			"Quello che ha fatto per me {quando} non è un reato, purtroppo: non ho un modulo dove scriverlo. Me lo ricordo e basta.",
			"Il sottoscritto tiene due registri. In quello bello, {quando}, c'è il nome Suo.",
		],
		"passato_compagnia": [
			"{quando}, in compagnia Sua, mi sono scordato del freddo. Quassù, si rende conto? Del freddo.",
			"Ripensavo a quelle chiacchiere nostre. Mi pareva di stare giù al paese. Mancava solo il mare.",
		],
		"passato_abitudine": [
			"Ormai La aspetto. Le otto il caffè, poi il registro, poi Lei. Il registro è il meno bello dei tre.",
			"Lei passa sempre a salutare. In caserma è il movimento più grosso della settimana.",
		],
		"passato_perdonato": [
			"Il fascicolo di quella storia tra noi è chiuso. L'ho usato per accendere la stufa. Faceva pure caldo.",
			"Per i fatti di quella volta: non luogo a procedere. Una stretta di mano e via.",
		],
		"chiedi_legame_detesta": [
			"{chi}? Tra noi ci sta il gelo, e non parlo del clima. Lo sanno pure le pietre.",
			"Io con {chi} parlo solo per iscritto. E a mezzo raccomandata.",
		],
		"chiedi_legame_detesta_segreto": [
			"Riservato: {chi} mi dà il prurito alle manette. Faccio il saluto militare perché così tengo la mano occupata.",
			"Non lo verbalizzi: quando incrocio {chi}, sorrido, e dentro ho già scritto tre pagine di addebiti.",
		],
		"banco_fuori_turno": [
			"Fuori servizio. Se è urgente gridi. Se non è urgente, torni in orario.",
			"Adesso non sono di turno. Il sottoscritto pure tiene diritto a cinque minuti.",
		],
		"segreto_ammette:reperti": [
			"Una riga. Poi il registro si corregge a penna. Poi un'altra riga. Quassù le notti sono lunghe e l'armadio ce l'ho io. Mi faccio schifo, va bene?",
		],
		"segreto_nega:reperti": [
			"Il naso? È il freddo! Qua si gela. E il sacchetto pesa meno perché… si asciuga. La roba si asciuga.",
		],
		"segreto_grato:reperti": [
			"Lei mi poteva rovinare e non l'ha fatto. Da oggi, se La vedo dove non dovrebbe stare, il sottoscritto ha bisogno degli occhiali.",
		],
		"ricatto_mani:reperti": [
			"Lei viene in caserma mia a ricattare me? Adesso vede quanto è lungo questo corridoio.",
		],
		"ricatto_sfida:reperti": [
			"Lo dica al comando. Poi mi dica anche chi ci mettono, quassù, al posto mio. Nessuno. Ci mettono nessuno.",
		],
		"ricatto_paga:reperti": [
			"{soldi}. E l'armadio dei reperti Lei non l'ha mai visto. Neanche io, se è per questo.",
		],
		"segreto_ammette:punizione": [
			"Ho ammanettato il nipote del questore. Mangiava una graffa, sembrava sospetto. Il giorno dopo ero su una corriera. A mammà ho detto maresciallo.",
		],
		"segreto_nega:punizione": [
			"La montagna l'ho chiesta io. Per l'aria. I polmoni. Ho la domanda firmata, da qualche parte.",
		],
		"segreto_grato:punizione": [
			"Grazie. Se un giorno arriva una lettera per il «Maresciallo Cuccurullo», non rida. È mammà.",
		],
		"ricatto_sfida:punizione": [
			"Più in giù di così dove mi mandano? Qua finisce la strada. Lo dica pure.",
		],
		"ricatto_paga:punizione": [
			"{soldi}. Metà dello stipendio di un maresciallo. Peccato che io prendo quello di un appuntato.",
		],
		"segreto_ammette:bergamo": [
			"E va bene. Ma dica piano. Bergamo. Treviglio, per la precisione. Il napoletano l'ho imparato dai film, che i carabinieri simpatici sono tutti di lì. Pota.",
		],
		"segreto_nega:bergamo": [
			"Io? Napoli nel cuore, sempre! 'O sole, 'o mare, la… la polenta. La pizza! Volevo dire la pizza.",
		],
		"segreto_grato:bergamo": [
			"Grazie. Non sa che fatica, tutto il giorno. Tra noi, se vuole, parlo normale. Si dà atto. Ecco, questo mi viene uguale.",
		],
		"ricatto_sfida:bergamo": [
			"E chi ci crede? Mi senta: «Uè, guagliò». Perfetto. Vada, vada a dirlo.",
		],
		"ricatto_paga:bergamo": [
			"{soldi}. Pota. Volevo dire: mannaggia.",
		],
		"denuncia_presa:soldi_scuola": [
			"Il fondo della scuola? La maestra? Mannaggia. Mi porti il registro. Lo leggo stanotte, e domani vado a bussare. Piano, che ci stanno i bambini.",
		],
		"denuncia_parole:soldi_scuola": [
			"La signorina Rovere? Quella corregge pure i miei verbali. Senza il registro davanti io non ci credo.",
		],
		"denuncia_presa:gemello": [
			"Sostituzione di persona. Un prete. Quindi le mie confessioni… Madonna. Quante cose ho detto a uno di Biella. Procedo.",
		],
		"denuncia_parole:gemello": [
			"Un gemello, dice. E io che scrivo, «due gocce d'acqua»? Mi serve un foglio, una foto, qualcosa.",
		],
		"denuncia_presa:miniera": [
			"La montagna. Allora la fanno qua sopra! Troppo pulita, l'ho sempre detto che era troppo pulita. Questo è il caso che mi riporta a Napoli. Nessuno si muova.",
		],
		"denuncia_parole:miniera": [
			"Mi sta dicendo che là sopra cucinano. Lo penso da un anno. Ma pensare non è una prova: mi porti qualcosa da mettere in un sacchetto.",
		],
		"denuncia_presa:roba_a_bill": [
			"Il vecchio Bonfanti. La domenica, alla fermata. E io che gli compro le uova. Va bene, metto a verbale.",
		],
		"denuncia_parole:roba_a_bill": [
			"Ernesto? Con quella barba da presepe? Mi serve di più della parola Sua. A Bill l'ho chiesto cento volte, e ride.",
		],
		"denuncia_presa:grappa_ernesto": [
			"Distillazione clandestina. Sequestro l'alambicco. Il contenuto lo… lo esamino. Con calma. A piccoli sorsi.",
		],
		"denuncia_parole:grappa_ernesto": [
			"La grappa di Ernesto? Mezzo paese ha la bottiglia in cantina. Mi dica dov'è l'alambicco, non dov'è la sete.",
		],
		"denuncia_presa:specializzazione": [
			"Non è medico? Uè. Quello mi ha curato la sciatica. Con le foglie di cavolo. Ora mi spiego tante cose. Apro il fascicolo.",
		],
		"denuncia_parole:specializzazione": [
			"Il diploma sta appeso, l'ho visto. In latino. Se è falso mi porti chi lo dice, e che lo dica per iscritto.",
		],
		"denuncia_presa:carte_segnate": [
			"Un mazzo segnato! E io che ogni venerdì vedo Gigi con la faccia da funerale. È truffa. Piccola, ma truffa.",
		],
		"denuncia_parole:carte_segnate": [
			"Il dottore vince sempre, è vero. Ma vincere non è reato. Mi serve il mazzo.",
		],
		"denuncia_presa:viale_monza": [
			"Un ragazzo in coma, e la macchina che scappa. Questo non è paese, questa è roba grossa. Lei torni a casa. Ci penso io, e non mi piace per niente.",
		],
		"denuncia_parole:viale_monza": [
			"È un'accusa pesante, contro una ragazza che piange se vede una bicicletta. Ecco. Adesso l'ho detto e ci penso. Mi porti una carta.",
		],
		"denuncia_presa:gia_sposata": [
			"Due mariti. Uno a Genova e uno qua con la barba. Mi tocca bussare a quella porta. Preferivo una rapina.",
		],
		"denuncia_parole:gia_sposata": [
			"Bigamia? A Pianvecchio? Qua la gente fatica a trovarne uno. Mi serve un documento.",
		],
		"denuncia_presa:lettere_di_toni": [
			"Un sacco di posta, nel fienile. Anni di posta. E Tóni che diceva che non gli scriveva nessuno. Questa è brutta, sa? Sembra piccola ed è brutta.",
		],
		"denuncia_parole:lettere_di_toni": [
			"Ottavio che non consegna? Si dice, si dice. Mi trovi il sacco, e io trovo il verbale.",
		],
		"denuncia_presa:quaderno_debiti": [
			"Due quaderni. Quindi io quei biscotti li ho pagati due volte il dieci per cento. Truffa. Procedo, e mi faccio ridare i biscotti.",
		],
		"denuncia_parole:quaderno_debiti": [
			"La Pina arrotonda, lo sanno tutti. Per dire truffa mi servono i due quaderni, uno accanto all'altro.",
		],
		"denuncia_presa:posta_aperta": [
			"La posta. Anche la mia? Pure le lettere a mammà? Violazione di corrispondenza. Scusi, mi devo sedere. Poi procedo.",
		],
		"denuncia_parole:posta_aperta": [
			"Che Rosa sa tutto è un fatto. Come lo sa, è un'altra pratica. Mi porti una busta incollata due volte.",
		],
		"denuncia_presa:canapaia": [
			"Uso personale, mi diceva. Una piantagione, personale? Quello si fuma la valle. Metto a verbale e mi metto gli scarponi.",
		],
		"denuncia_parole:canapaia": [
			"Tóni dice che è per le capre. Le capre, in effetti, sono molto calme. Mi serve qualcosa di più.",
		],
		"denuncia_presa:larice": [
			"Sotto il larice. Dal '79. …Mi dia un minuto. Prendo la pala. La prendo io, non voglio che ci vada nessun altro.",
		],
		"denuncia_parole:larice": [
			"Sta dicendo che non è mai arrivata in Francia. Sono parole che non si dicono così. O mi porta qualcosa, o Lei non le ha dette.",
		],
	}

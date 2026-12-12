extends RefCounted
## Le battute degli stati d'animo di Gigi: paura, fretta, scosso, giù di morale, rancore e
## giornate buone. Si aggiungono a tools/voci/gigi.gd (tools/build_voices.gd).
## Nel panico si nasconde in cantina, ma prima guarda verso il negozio della Pina.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Hanno sparato! Io... io vado a vedere in cantina! Giù, in cantina!", "Ohé, gli spari! Niente barzellette, campione, si corre!"],
		"tira_dritto_morti": ["C'è un morto. Un morto vero. Ai miei tempi... no, neanche ai miei tempi. Fammi passare!", "Non l'ho toccato, eh! Io vado dalla Rosa. Di corsa!"],
		"tira_dritto_zombie": ["Ce n'è uno in paese! Nino! Dov'è il... il bambino della Pina?", "Via, campione, via! Quello non ride neanche alle mie!"],
		"tira_dritto_terrore": ["Non adesso, campione! Non adesso!", "Ah ah... no. Non fa ridere. Lasciami andare!"],
		"tira_dritto_rivede": ["Stai lì! Fermo lì! Io non ho visto niente e non dico niente!", "Tu! No no no. Io sono solo l'oste! Aiuto!"],
		"rivede_colpevole": ["È tornato! Chiudete, chiudete, che io tengo la porta di dietro!", "Eccolo! Rosa! Rosa, è quello! Tutti dentro!"],
		"tira_dritto_fretta": ["Arrivo, arrivo: {motivo}! Se tardo la Rosa mi ammazza!", "Ti racconto dopo, campione: {motivo}. È una storia lunga. Una trota così!"],
		"tira_dritto_soccorso": ["C'è uno per terra! Largo, che stavolta servo a qualcosa!", "Fammi passare, campione! Un uomo a terra non è una barzelletta!"],
		"tira_dritto_denuncia": ["Devo dirlo all'appuntato! Subito, prima che mi passi il coraggio!", "Corro in caserma! Io! Di corsa! Pensa come siamo messi!"],
		"porta_terrore": ["Non c'è nessuno! Cioè, ci sono, ma non apro! Vai via!", "Chiuso! L'oste è in cantina e ci resta!"],
		"scappa_dal_dialogo": ["Scusa, campione, devo... devo scendere in cantina. Subito.", "Ah ah. No. Basta. Vado!"],

		# scosso: le ore dopo lo spavento
		"saluto@scosso": ["{saluto}, campione. Oggi niente barzellette. Non mi vengono.", "Ohé. {saluto}. Scusa, asciugo questo bicchiere da mezz'ora e non me ne sono accorto.", "Ah, sei tu. Meno male. Ogni volta che si apre la porta mi si ferma il fiato."],
		"come_va@scosso": ["Ho le mani che ballano. Ho versato più vino sul banco che nei bicchieri.", "Come uno che ha visto una brutta cosa e fa finta di no. Male la faccio, la finta."],
		"chiacchiera@scosso": ["Ai miei tempi queste cose non succedevano. O succedevano e non ce le dicevano.", "Stamattina sono passato tre volte davanti al negozio. Così. Per vedere se era tutto a posto."],
		"congedo@scosso": ["Ciao, campione. E occhi aperti, eh. Non è una battuta."],

		# giù di morale
		"saluto@bassa": ["{saluto}. Eh. Oggi la trota non la racconto.", "Ohé. {saluto}. Scusa la faccia, è quella che avanza.", "{saluto}, campione. [[Oggi non ridere di me, per piacere|Oggi il pagliaccio è in ferie]]."],
		"come_va@bassa": ["Asciugo sempre lo stesso bicchiere. Vedi tu come va.", "Male, campione. Ma non dirlo alla Rosa, che poi mi chiede perché.", "Va che oggi neanch'io rido alle mie. Brutto segno."],
		"congedo@bassa": ["Sì, ciao. Scusa se non ti ho fatto ridere.", "Vai, campione. Io resto qui col mio bicchiere.", "Ciao. Domani va meglio. Ai miei tempi andava sempre meglio, domani.", "Alla prossima. [[Chiudi piano|Tira la porta]], eh."],

		# con chi gli ha fatto un torto: non si arrabbia, si ritira
		"saluto@nemico": ["Ah. Tu. Guarda, io non voglio storie.", "Ohé. No, niente ohé. Cosa vuoi?", "{saluto}. Non ridere, che stavolta non scherzo. Di' e vai."],
		"come_va@nemico": ["Andava bene. Poi sei entrato.", "A te lo devo dire? No, campione. A te no.", "Va che per una volta non ho la battuta pronta. Pensa che effetto mi fai."],
		"congedo@nemico": ["Ciao. E non tornare troppo presto.", "Vai, vai. Che se ti vede la Rosa è peggio per tutti e due.", "Arrivederci. Si fa per dire.", "Ecco. [[La porta è quella|Fuori c'è posto]]."],

		# giornate buone
		"saluto@alta": ["Ohé, campione! {saluto}! Siediti, che ti racconto la trota. Sì, ancora!", "{saluto}, {saluto}! Oggi ne ho una nuova. Be', nuova. Riverniciata!", "Salve salve! Che giornata, eh? Ai miei tempi giornate così le imbottigliavamo!"],
		"chiacchiera@alta": ["Oggi la Rosa ha riso a una delle mie. Una! Segno sul calendario.", "Sai quella del prete, della capra e del sindaco? No? Bene, neanch'io la so finire, ma oggi mi viene!", "Stamattina ho fatto sparire una moneta davanti a Nino. Aveva due occhi così. Due occhi così, campione."],
		"come_va@alta": ["Benone! Quattro chili e due di buon umore, come la trota!", "Alla grande, campione! Oggi rido prima ancora di dirle.", "Bene bene! La cassa torna e la Rosa canta. Un miracolo doppio."],
		"congedo@alta": ["Ciao, campione! E torna, che la seconda parte è meglio della prima!", "Vai, vai! E se vedi una trota salutamela, ah ah!"],

		# compagne delle battute che avevano una sola variante per lo stato
		"accusa_basta@nemico": ["Basta. Per te la barzelletta è finita, e non faceva ridere neanche prima."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Ohé! Questa non era una barzelletta!", "Madonna! Giù, giù!"],
		"riflesso_rumore": ["Chi è? Rosa, sei tu?", "Ohé, cos'era?"],
		"riflesso_caduta": ["Non sono stato io! Stavolta no!", "Ohé, è cascato qualcosa."],
		"riflesso_a_terra": ["Campione! Tutto intero?!", "Ohé! È andato giù come una trota!"],
	}

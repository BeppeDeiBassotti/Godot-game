extends RefCounted
## Le battute in più di Ines (si aggiungono a tools/voci/ines.gd).
## Si rigenera con tools/build_voices.gd; sintassi delle chiavi in tools/voci/_base.gd.


static func lines() -> Dictionary:
	return {
		# minacce, accuse, calma (PressTalk)
		"accusa_basta": [
			"Adesso basta. Ho i panni da ritirare e un marito da sfamare: delinquente vallo a dire a qualcun altro.",
			"Madonna santa, ancora? Basta. Io in vita mia ho rubato solo il pane all'altare della prima comunione, e l'ho confessato.",
		],
		"accusa_nega": [
			"Io? Ma se non ho tempo neanche di pettinarmi! Chi te l'ha messa in testa, la Rosa?",
		],
		"accusa_offeso": [
			"Senti, bello: a me non si parla così. Nemmeno Ernesto ci prova, e lui ha settantaquattro anni di coraggio.",
		],
		"calma_bene": [
			"Va bene, va bene. Siediti, che parliamo da persone. Ma il tono lo abbassi tu per primo.",
		],
		"calma_male": [
			"Calma? Calma lo dico io a Ernesto quando bestemmia sul ceppo. A me no.",
		],
		"calma_niente": [
			"Agitata? Io? Ho un bambino che non parla e un marito che parla col legno. Sono la più calma del paese.",
		],
		# Chiedi di... (AskAbout)
		"chiedi_basta": [
			"Madonna santa, sembri la maestra all'interrogazione. Basta, che ho il sugo sul fuoco.",
			"Per oggi ho risposto abbastanza. Le altre domande portale domani, con un po' di pane fresco magari.",
		],
		"chiedi_dove_boh": [
			"{chi}? E chi lo sa. Io so dov'è mio marito, a fatica. Quasi sempre.",
			"{chi}? Non l'ho visto passare. E io dalla finestra vedo quasi tutto, sai.",
		],
		"chiedi_dove_casa": [
			"{chi}? A quest'ora è a casa, col piatto davanti. Non disturbare, che a tavola non si bussa.",
			"{chi}? Rintanato in casa, come tutti quelli con un po' di giudizio.",
		],
		"chiedi_dove_posto": [
			"{chi}? Lo trovi {luogo}, di solito. È uno abitudinario, come le galline.",
			"{chi}? Prova {luogo}. E se non c'è, aspetta: qui prima o poi passano tutti.",
		],
		"chiedi_dove_qui": [
			"{chi}? Ma è lì! Apri gli occhi, Madonna santa.",
			"{chi}? Girati. Ecco. Ti serviva una mamma, eh?",
		],
		"chiedi_dove_rancore": [
			"Dov'è? Spero lontano. Più lontano è, meglio dormo.",
			"Non lo so e non lo voglio sapere. Se lo vedi, non salutarlo da parte mia.",
		],
		"chiedi_dove_tace": [
			"Con quell'affare addosso? Così vai a cercarlo e succede un guaio? No, caro.",
			"Prima metti via quella roba, poi forse ti dico qualcosa. Forse.",
		],
		"chiedi_legame_amico": [
			"{chi}? Ci vogliamo bene. Quando ho avuto bisogno c'era, e queste cose non si dimenticano.",
			"Con {chi} si va d'accordo. Ci si presta lo zucchero e ci si raccontano le cose. Non tutte.",
		],
		"chiedi_legame_coppia": [
			"{chi}? È il mio uomo. Brontola, russa e si scorda il compleanno. Il mio uomo, appunto.",
			"Io e {chi} siamo sposati. Davanti al prete e a mezzo paese. Che altro c'è da dire?",
		],
		"chiedi_legame_cotta": [
			"{chi}? Oh, Madonna santa. Ma no. Cioè... sì, un pochino. Ma tu non dirlo, eh!",
			"{chi} mi fa arrossire, ecco. Alla mia età. Che vergogna. Zitto, eh.",
		],
		"chiedi_legame_ex": [
			"{chi}? Acqua passata. E l'acqua passata non macina, si dice. Lasciamola scorrere.",
			"Con {chi} è finita, punto. Non ho voglia di rivangare.",
		],
		"chiedi_legame_famiglia": [
			"{chi}? È {ruolo}. In famiglia ci si sgrida, ci si abbraccia e si mangia dallo stesso piatto.",
			"{chi} è {ruolo}. Lo difendo da tutti. Tranne che da me, quando lo sgrido.",
		],
		"chiedi_legame_niente": [
			"{chi}? Buongiorno e buonasera. Più di così non ci siamo detti.",
			"Con {chi}? Niente di che. Ci si incrocia alla fontana e si commenta il tempo.",
		],
		"chiedi_legame_rancore": [
			"Con {chi}? Non ci parliamo. {motivo}, e io non dimentico, te l'ho detto.",
			"{chi}... {motivo}. Da quel giorno per me è uno che passa per strada, niente di più.",
		],
		"chiedi_legame_rivale": [
			"{chi}? Mi pesta i piedi da quando sono arrivata. Ma io ho le scarpe buone.",
			"{chi} ce l'ha con me e io ce l'ho con lei. O con lui. Insomma, ci si guarda storto.",
		],
		"chiedi_legame_tace": [
			"Con {chi}? Sono affari miei. Anche una donna avrà il diritto di tenersi qualcosa, no?",
			"Di {chi} non parlo. Cambia domanda, su.",
		],
		"chiedi_nome": [
			"E tu? Un nome ce l'avrai. Dimmelo, che lo scrivo sulla lista della spesa e non lo perdo.",
		],
		"chiedi_nome_dopo": [
			"Ah, già, scusa: con tutte le cose che ho per la testa. Come ti chiami, allora?",
			"Giusto, il nome. Dimmelo adesso, prima che mi scappi via come il latte sul fuoco.",
		],
		"chiedi_nome_sentito": [
			"Ma tu sei il {sentito} di cui parlava mezza piazza? Ecco perché ti guardavano tutti.",
		],
		"chiedi_posto_chi": [
			"{luogo}? Adesso c'è {chi}. Se ci vai, salutalo da parte mia. O no, dipende.",
			"{luogo}? Ci trovi {chi}, l'ho visto io poco fa.",
		],
		"chiedi_posto_chiuso": [
			"{luogo}? A quest'ora è chiuso, caro. Apre alle {apre}, e non un minuto prima.",
			"{luogo}? Chiuso. Torna alle {apre}, e non bussare forte che ti sentono fino a valle.",
		],
		"chiedi_posto_cosa": [
			"{luogo}? {cosa} Te lo dico io, che qui ci sto da dodici anni.",
			"{luogo}? {cosa} Poi vedi tu.",
		],
		"chiedi_posto_cosa@su=bosco": [
			"{luogo}? {cosa} E io di notte non ci metto piede. Di giorno, per i funghi, sì.",
			"{luogo}? {cosa} Le castagne là sono le più dolci. Ma torna prima che faccia buio.",
		],
		"chiedi_posto_cosa@su=cascina": [
			"{luogo}? {cosa} E un odore che te lo porti a casa nei capelli per tre giorni.",
			"{luogo}? {cosa} Il latte buono viene da lì. Il resto lo sa Tóni.",
		],
		"chiedi_posto_cosa@su=chiesa": [
			"{luogo}? {cosa} D'inverno fa più freddo dentro che fuori. Portati la sciarpa.",
			"{luogo}? {cosa} Don Livio predica corto, per fortuna. A volte si perde, ma corto.",
		],
		"chiedi_posto_cosa@su=fermata": [
			"{luogo}? {cosa} Quando non c'è neve. E quando l'autista si ricorda di noi.",
			"{luogo}? {cosa} Io ci sono scesa una volta sola, e sono rimasta. Pensa te.",
		],
		"chiedi_posto_cosa@su=miniera": [
			"{luogo}? {cosa} Lasciala stare. È roba vecchia, e la roba vecchia crolla.",
			"{luogo}? {cosa} Ernesto ci ha lavorato una vita. Non gliene parlare, che gli viene il magone.",
		],
		"chiedi_posto_cosa@su=municipio": [
			"{luogo}? {cosa} Michele va a scuola lì. Quando ci va.",
			"{luogo}? {cosa} Il sindaco ha sempre le scarpe lucide. Non so come faccia, col fango che c'è.",
		],
		"chiedi_posto_cosa@su=negozio": [
			"{luogo}? {cosa} La Pina ti dà il resto contato tre volte. Bravissima donna, eh.",
			"{luogo}? {cosa} E le notizie, gratis. Quelle non le segna sul quaderno.",
		],
		"chiedi_posto_cosa@su=osteria": [
			"{luogo}? {cosa} La Rosa ti guarda in faccia e sa già cosa hai fatto ieri.",
			"{luogo}? {cosa} Il giovedì ci sono le carte, e gli uomini tornano a casa allegri. O al verde.",
		],
		"chiedi_posto_cosa@su=pascolo": [
			"{luogo}? {cosa} Bello, d'estate. Ci stendevo i panni sui sassi, quando ero appena arrivata.",
			"{luogo}? {cosa} Attento alle mucche, che ti guardano come la Rosa.",
		],
		"chiedi_posto_cosa@su=piazzetta": [
			"{luogo}? {cosa} Io ci rammendo, il pomeriggio. E ascolto. Soprattutto ascolto.",
			"{luogo}? {cosa} Se vuoi sapere qualcosa del paese, siediti sulla panchina e aspetta.",
		],
		"chiedi_posto_lavoro": [
			"{luogo}? È dove faccio {mestiere}. Non è un lavoro da giornale, ma senza non si mangia.",
			"{luogo}? Ci faccio {mestiere}, tutti i santi giorni. Domande?",
		],
		"chiedi_posto_mio": [
			"È casa mia. Tre stanze, una stufa, un marito e un bambino. Più di così non c'è da sapere.",
			"Casa mia! Pavimenti lucidi, tende lavate. Ernesto la chiude a chiave come se ci fosse il tesoro.",
		],
		"chiedi_posto_niente": [
			"{luogo}? Mah. Ci passo e basta. Non mi ha mai detto niente, quel posto.",
			"{luogo}? Né bello né brutto. Come la minestra del lunedì.",
		],
		"chiedi_posto_nonpiace": [
			"{luogo}? Non mi piace. Non chiedermi perché, è una cosa di pancia.",
			"{luogo}? Ci vado se devo. Se non devo, faccio il giro lungo.",
		],
		"chiedi_posto_paura": [
			"{luogo}? Lì no. Dopo quella volta mi tremano le gambe solo a nominarlo.",
			"{luogo}? Non ci torno. Madonna santa, mi viene la pelle d'oca.",
		],
		"chiedi_posto_piace": [
			"{luogo}? Oh, sì. Ci respiro. A casa c'è sempre qualcosa da fare, lì no.",
			"{luogo}? Il mio posto preferito. Non dirlo a Ernesto, che crede sia la cucina.",
		],
		"chiedi_posto_vado": [
			"{luogo}? Ci vado alle {ora}: {impegno}. Se vuoi, ci vediamo là.",
			"{luogo}? Alle {ora}: {impegno}. Sempre se Ernesto non mi trattiene con qualche storia.",
		],
		"chiedi_rifiuto": [
			"Degli altri, con te, non parlo. Non ti conosco abbastanza, e qui le parole viaggiano.",
			"No, caro. Prima ti fai conoscere, poi ti racconto gli affari degli altri.",
		],
		"chiedi_segreto_scappa": [
			"Io non ti ho detto niente, eh. Ma {voce}. Ecco. Adesso dimenticalo.",
			"Madonna santa, che lingua lunga che ho. Comunque {voce}. Tu non l'hai sentito da me.",
		],
		"chiedi_vero_altro": [
			"No, non è stato {chi}. È stato {altro}, l'ho visto io, con questi occhi qui.",
			"{chi}? Ma va'. Era {altro}. Io c'ero, e ci vedo benissimo, a differenza di qualcuno.",
		],
		"chiedi_vero_ammette": [
			"…Sì. È vero. Tanto in questo paese prima o poi viene fuori tutto.",
			"È vero, va bene? È vero. Adesso non farmi la predica, che me la faccio da sola.",
		],
		"chiedi_vero_boh": [
			"Mai sentita, questa. Chi te l'ha raccontata? Fammi il nome, che vado a chiedere.",
			"Nuova di zecca. Neanche la Rosa la sa, e questo vuol dire che forse è una balla.",
		],
		"chiedi_vero_bugia": [
			"Una bugia. Grossa come il campanile. E chi la racconta dovrebbe lavarsi la lingua col sapone.",
			"Falso. Dimmi chi l'ha detto, che gli vado a parlare col mestolo in mano.",
		],
		"chiedi_vero_da_te": [
			"Ma me l'hai detto tu, caro! Ne so quanto te. Anzi, meno.",
			"L'ho sentito da te, non ricordi? Io più di così non so.",
		],
		"chiedi_vero_difende": [
			"Di {chi}? No. Lo conosco, una cosa così non la farebbe. E tu non andarlo a dire in giro.",
			"{chi}? Ma figurati. Chi lo ripete fa del male, sai. Smettila.",
		],
		"chiedi_vero_nega": [
			"Io? Ma ti pare? Ho i calli sulle mani e la coscienza pulita.",
			"Io, una cosa così? Madonna santa. Qualcuno ha la fantasia lunga.",
		],
		"chiedi_vero_pulce": [
			"Mai sentito… però, adesso che me lo dici… No, niente. Niente.",
			"Non lo sapevo. Però mi hai messo un pensiero, e i pensieri io me li porto a letto.",
		],
		"chiedi_vero_sentito": [
			"Sì, me l'ha detto {fonte}. Se l'ha detto {fonte}, mezzo vero lo è di sicuro.",
			"L'ho sentito anch'io, da {fonte}. Ma tra quello che si dice e quello che è, c'è di mezzo un torrente.",
		],
		"chiedi_vero_tace": [
			"Io non so niente. Io lavo, cucino e rammendo. Il resto passa sopra la mia testa.",
			"Non chiedere a me. Io so solo quanto costa il burro.",
		],
		"chiedi_vero_visto": [
			"È vero, sì. L'ho visto io. Ero lì con la cesta dei panni.",
			"Verissimo. Me lo ricordo bene, ho anche fatto cadere un uovo dallo spavento.",
		],
		"chiedi_vero_visto_altrove": [
			"È vero, l'ho visto io. Ma era {luogo}, non dove raccontano. La gente sposta le cose come le sedie.",
			"Sì, ma {luogo}. Chi te l'ha detto ha sbagliato posto. Come al solito.",
		],
		# conversazione di base
		"come_va": [
			"Come va? Il bucato si asciuga, la minestra bolle, nessuno si è fatto male. Una giornata buona.",
			"Va che le gambe mi chiedono un giorno di ferie. Gliel'ho detto: le ferie in questa casa non esistono.",
		],
		"come_va@nemico": ["Bene, finché stai a tre passi da me."],
		"come_va@notte": ["Va che dovrei dormire. Ma in questa casa di notte c'è sempre qualcuno che si alza."],
		"come_va@casa": ["Come vuoi che vada, in mezzo ai fornelli? Calda e sudata. Ma contenta."],
		"congedo": [
			"Vai, vai, e copriti la gola. Qui il vento ti entra dentro e non esce più.",
		],
		"congedo@nemico": ["Ecco, brava gente: la porta è quella."],
		"congedo@bassa": ["Ciao. Scusa se oggi sono un muso lungo. Domani passa."],
		"congedo@notte": ["Buonanotte. E a casa dritto, senza fermarti a guardare il bosco."],
		"cosa_fai": [
			"{sto}. Se vuoi aiutarmi, c'è posto.",
			"{sto}, e intanto penso a cosa fare per cena. La testa di una donna lavora su due fuochi.",
		],
		"cosa_fai_privato": [
			"Niente che ti riguardi, caro. Ogni tanto anche io ho le mie cose.",
		],
		"insistenza": [
			"Ancora? Senti, ho detto di no. E quando dico di no, Ernesto lo sa, è no fino a Pasqua.",
		],
		"occupato": [
			"Adesso no, ho le mani in pasta. Letteralmente, guarda.",
			"Un attimo, caro, che se mi fermo mi si brucia tutto. Dopo, dopo.",
		],
		"ripetuto": [
			"Già detto. Hai la testa come un colabrodo, eh?",
			"Te l'ho appena detto, Madonna santa. Vuoi che te lo scriva sul muro?",
			"Sempre quello, la risposta non cambia. Neanche se me lo chiedi in dialetto.",
		],
		"saluto": [
			"Oh, {saluto}! Arrivi giusto: ho appena tolto la torta dal forno. No, non ce n'è per te. Scherzo.",
		],
		"saluto@bassa": ["{saluto}. Non guardarmi la faccia, oggi è una di quelle giornate."],
		"saluto@casa": ["{saluto}! Scusa il disordine. Cioè, non c'è disordine. Ma si dice."],
		"niente_voci": [
			"Niente. Se succede qualcosa, a Pianvecchio te lo dicono le galline prima delle persone.",
			"Tutto tranquillo. Fin troppo. Quando è così tranquillo, dopo succede sempre qualcosa.",
		],
		"voce": [
			"Senti questa, ma non dire che te l'ho detta io: {voce}.",
			"Stamattina alla fontana: {voce}. Io ho fatto finta di non sentire, ma ho sentito tutto.",
		],
		"voce_a_me": [
			"A me? {persona}? Madonna santa. Io non ne so niente, ma adesso tengo gli occhi aperti.",
			"{persona}, a me? Questa mi è nuova. Vado a chiedere, eh. Altroché se vado.",
		],
		"voce_da_te": [
			"Ma {persona} me l'hai raccontata tu, l'altro giorno! Te ne sei scordato?",
			"Questa su {persona} la so da te. Non ricicliamo le chiacchiere, che si sciupano.",
		],
		"voce_falsa_su_di_me": [
			"Su di me? Una bugia bella e buona. Chi la dice non mi conosce, o mi conosce troppo poco.",
		],
		"voce_gia_nota": [
			"Già saputo. Le notizie qui fanno il giro della piazza prima che il caffè si raffreddi.",
		],
		"voce_nuova": [
			"{persona}? Davvero? Madonna santa, e io che rammendavo tranquilla.",
		],
		"voce_piaccio": [
			"{persona}? Io? Ma dai... Sono una donna sposata. Però... davvero?",
			"{persona}, a me? Madonna santa, mi sono diventate rosse le orecchie. Non dirlo a Ernesto.",
		],
		"voce_vera_su_di_me": [
			"Chi... chi te l'ha detto? No, non voglio saperlo. Parliamo d'altro. Hai mangiato?",
		],
		"non_ci_credo": [
			"{persona}? Sì, e io sono la regina d'Inghilterra. Raccontala a un altro.",
		],
		# commenti a un fatto raccontato o sentito (niente segnaposto)
		"commento_bravata": [
			"Ragazzate. Michele per fortuna queste cose non le fa. Lui fa altro.",
			"Madonna santa, che teste calde. Una sculacciata e via, ai miei tempi.",
		],
		"commento_buona_azione": [
			"Ecco, così si fa. Ogni tanto qualcuno che si comporta da cristiano.",
			"Che bella cosa. Me la segno, e la racconto stasera a cena, che Ernesto di belle cose ne sente poche.",
		],
		"commento_furto": [
			"Rubare, qui? Dove ci conosciamo tutti? Ci vuole proprio una faccia di bronzo.",
			"Stanotte chiudo anche il pollaio a chiave. Non si sa mai.",
		],
		"commento_grave": [
			"Madonna santa. Madonna santa. Stasera Michele non esce, nemmeno sulla porta.",
			"Una cosa così, qui... Mi si è gelato il sangue. Non ho parole, e io le parole le ho sempre.",
		],
		"commento_stramberia": [
			"Mah. Qui ognuno ha la sua stranezza. C'è chi parla con la capra, figurati.",
			"Strano, sì. Ma in questo paese lo strano è di casa, come la nebbia.",
		],
		"commento_violenza": [
			"Le mani addosso? Che bestie. Le cose si dicono in faccia, non si danno sulla faccia.",
			"Botte. Sempre botte, quando finiscono le parole. Che tristezza.",
		],
		# commercio (TradeTalk): Ines fa i conti della serva, e li fa bene
		"commercio_baratto": [
			"{baratto} per {oggetto}? Mettici sopra {resto} e ci stringiamo la mano.",
			"Mh, {baratto} per {oggetto}. Mancano {resto}, caro. La mia spesa non si fa con le promesse.",
		],
		"commercio_basta": [
			"Lascia stare, va'. Ho perso più tempo qui che a stendere due lenzuola.",
			"Basta, non se ne fa niente. Torno ai miei fornelli.",
		],
		"commercio_controfferta": [
			"Facciamo {prezzo}. Ho una casa da mandare avanti, non un convento.",
			"{prezzo}, e ti regalo anche un sorriso. Il sorriso non si tratta.",
		],
		"commercio_cosa": [
			"Cosa vuoi, di preciso? Parla chiaro, che non ho tutto il giorno.",
			"Comprare, vendere? Dimmi cosa cerchi, che vedo se ce l'ho.",
		],
		"commercio_fatto": [
			"Fatto. Ernesto dirà che mi sono fatta fregare. Ernesto dice sempre così.",
			"Affare fatto. E non tornare a lamentarti, eh.",
		],
		"commercio_fatto_resto": [
			"Fatto. Ecco il resto: {resto}. Contali, che io li ho contati due volte.",
			"Affare fatto. Tieni {resto}, e non spenderli tutti all'osteria.",
		],
		"commercio_lascia": [
			"Come vuoi. Io non ti corro dietro.",
			"Va bene, ci ripensi. Le cose buone però non aspettano.",
		],
		"commercio_mio": [
			"Ma {oggetto} è ((mio|mia))! Me ((lo|la)) vuoi vendere a me? Che faccia tosta.",
			"Aspetta: {oggetto} viene da casa mia. Prima me lo spieghi, poi parliamo di soldi.",
		],
		"commercio_mostra": [
			"Fammi vedere cosa porti. Se è roba buona lo capisco subito.",
			"Su, apri la sacca. Sentiamo.",
		],
		"commercio_niente": [
			"Oggi non ho niente da darti. Le uova le ha già prese tutte la Pina.",
			"Niente, caro. In casa c'è giusto quello che serve a noi tre.",
		],
		"commercio_no_soldi": [
			"Non ti bastano, caro. Ripassa quando hai il portafoglio meno magro.",
			"Mancano soldi. Io a credito non do niente: quello lo fa la Pina, e poi segna.",
		],
		"commercio_non_compra": [
			"E cosa me ne faccio? In casa mia non c'è un buco libero neanche per un ago.",
			"No, grazie. Se porto a casa questa roba, Ernesto mi chiede quanto l'ho pagata.",
		],
		"commercio_non_vende": [
			"Quello no. Ci sono cose che non hanno prezzo, e in una casa ce ne sono più di quante credi.",
			"Non si vende. È di famiglia. Più o meno.",
		],
		"commercio_offesa": [
			"{offerta}? Ma mi hai preso per una che non sa contare? {prezzo}, e ringrazia.",
			"{offerta}? Madonna santa. Il prezzo è {prezzo}. Neanche un centesimo meno.",
		],
		"commercio_offre": [
			"Per {oggetto} ti do {prezzo}. Ed è già tanto, credimi.",
			"{oggetto}? Ti posso dare {prezzo}. Prendere o lasciare, come dice la Pina.",
		],
		"commercio_posto": [
			"E dove la metti? Sei già carico come il mulo del prete.",
			"Non ci sta più niente, nella tua roba. Fai spazio, poi torna.",
		],
		"commercio_prezzo": [
			"{oggetto}? A te lo lascio a {prezzo}. Perché mi sei simpatico, eh.",
			"{oggetto}: {prezzo}. L'ho calcolato con il prezzo della farina, non ridere.",
		],
		"commercio_rifiuta": [
			"Con te non faccio affari. Non mi fido, ecco.",
			"No. Io affari li faccio con chi mi guarda negli occhi.",
		],
		"commercio_rubato": [
			"Questa è roba di {padrone}. Riportagliela. Io la roba d'altri non la tocco neanche col mestolo.",
			"Di {padrone}, questa. La riconosco. Non la compro, e tu vergognati un po'.",
		],
		"commercio_senza_soldi": [
			"Mi piacerebbe, ma in tasca ho solo il conto della spesa.",
			"Soldi, adesso? Quelli li tiene Ernesto. Dove, non lo so neanche io.",
		],
		"commercio_vetrina": [
			"Guarda pure. È poca roba, ma è roba fatta bene.",
			"Ecco, questo è quello che ho. Le marmellate sono mie, il resto è di casa.",
		],
		# cortile, porta, intrusi
		"cortile_basta": [
			"Ancora lì? Adesso prendo la scopa. E con la scopa ci so fare, chiedilo alle galline.",
		],
		"cortile_chiede": [
			"Oh! Hai perso qualcosa tra i miei cavoli? Guarda che li conto.",
		],
		"cortile_saluto": [
			"Ciao! Vieni pure, ma attento alle galline, che beccano i forestieri.",
		],
		"cortile_via": [
			"Fuori dal cortile, su. Ernesto conta anche i ciocchi di legna, se ne accorge subito.",
		],
		"porta_chiede": [
			"Chi bussa? Un momento, che ho le mani bagnate! Ah, sei tu.",
		],
		"porta_entra": [
			"Entra, su, che esce il caldo. Ernesto dice che la stufa non la paghiamo per scaldare la valle.",
		],
		"porta_ostile": [
			"Non apro. E se insisti chiamo Ernesto, che ha il sonno leggero e la mano pesante.",
		],
		"porta_rancore": [
			"Aprirti? Dopo che {motivo}? Ti saluto dalla finestra, e basta.",
		],
		"porta_rifiuta": [
			"Adesso no, caro. Ho la casa sottosopra e un bambino da lavare.",
		],
		"intruso": [
			"Madonna santa, chi ti ha fatto entrare? Fuori da casa mia, prima che urli!",
		],
		"intruso_amico": [
			"Oh, sei tu! Mi hai fatto prendere un colpo. Entra, entra, siediti dove vuoi.",
			"Ah, eri tu che facevi rumore. Va bene, fai come a casa tua. Ma le scarpe sullo straccio.",
		],
		# denunce tra abitanti (Offense)
		"denuncia": [
			"{chi}! Senti a me: occhio a quello lì. È {etichetta}. {fatto}.",
			"{chi}, te lo dico perché ti voglio bene: è {etichetta}, quel forestiero. {fatto}.",
		],
		"denuncia_crede": [
			"Ma davvero? E io che gli avevo offerto il caffè. Madonna santa.",
			"Lo sapevo. Aveva gli occhi di uno che conta le galline degli altri.",
		],
		"denuncia_dubbio": [
			"Mah. A me sembrava a posto, uno che mangia. Ma starò attenta.",
			"Sarà. Io non giudico finché non vedo. Però guardo, eh.",
		],
		"denuncia_non_crede": [
			"Ma va', {chi}. Quello lì è uno a posto, l'ho visto aiutare la Pina con le casse.",
			"Ti sbagli, {chi}. Hai visto male, come l'altra volta con la volpe.",
		],
		# regista
		"evento_castagnata": [
			"Stasera castagne all'osteria! Io porto la torta, voi portate la fame.",
			"Castagnata, stasera! Venite tutti, che Ernesto quando ha bevuto il vino nuovo racconta le barzellette. Brutte.",
		],
		"evento_giro": [
			"Stasera offro io! Una volta all'anno. Non abituatevi.",
			"Un giro per tutti, ho detto! Ernesto, non guardarmi così, sono soldi miei.",
		],
		"evento_lite": [
			"{chi}! Basta parlare alle spalle! Adesso lo dici a me, davanti a tutti, se hai coraggio!",
		],
		"evento_pace": [
			"Su, {chi} ha sbagliato, ma chi non sbaglia? Dai, un bicchiere e si chiude.",
		],
		# favori e obiettivi (GoalTalk)
		"favore_fallito": [
			"Quella cosa che mi avevi chiesto... non ci sono riuscita. Scusami, davvero.",
			"Niente da fare, caro. Ci ho provato, ma tra la casa e il bambino non ce l'ho fatta.",
		],
		"favore_no": [
			"Favori? Prima ci si conosce. Io non faccio favori neanche al prete, se non mi ha mai salutata.",
			"Ma se ci siamo appena visti! Un favore si chiede a chi ti ha già mangiato a tavola.",
		],
		"favore_perso": [
			"L'avevo messo da parte, giuro. Ma è sparito. In questa casa le cose spariscono, ogni tanto.",
			"Non ce l'ho più. Non so dove sia finito, e mi dispiace tanto.",
		],
		"favore_pieno": [
			"È pronto, ma tu sei già carico come un mulo. Torna quando hai le mani libere.",
			"Eccolo, ma dove lo metti? Svuota un po' le tasche e ripassa.",
		],
		"favore_pronto": [
			"Ecco qua. Fatto con le mie mani, come promesso.",
			"Tieni. Io le promesse le mantengo, mica come certi uomini.",
		],
		"favore_rancore": [
			"Un favore, a te? Dopo che {motivo}? Hai una bella faccia, sai.",
			"No. Mi ricordo ancora che {motivo}. I favori si fanno agli amici.",
		],
		"favore_si": [
			"Va bene, te lo faccio. Dammi qualche giorno, che ho mille cose.",
			"Ci penso io. Ma non mettermi fretta, eh, che la fretta fa le cose storte.",
		],
		"favore_troppo": [
			"Adesso no, caro. Ho più cose in testa che piatti nel lavandino. Richiedimelo più avanti.",
			"Ho già le mani piene. Ripassa la settimana prossima, magari.",
		],
		"obiettivo": [
			"Sto dietro a una cosa: {obiettivo}. Adesso tocca a {passo}.",
			"Ho un progetto, sai? {obiettivo}. Il prossimo passo è {passo}, e poi vediamo.",
		],
		"obiettivo_aiuto": [
			"Ma è proprio quello che mi serviva! Grazie, sei un angelo. Un angelo con le scarpe sporche, ma un angelo.",
			"Oh, grazie! Me lo ricorderò, e chi si ricorda in questa casa cucina anche per te.",
		],
		"obiettivo_aiuto_pagato": [
			"Proprio quello che mi mancava. Tieni, {soldi}: il lavoro si paga, anche quando lo fa un forestiero.",
			"Grazie! Ecco {soldi}. Non dirlo a Ernesto, che per lui pagare è peggio del mal di denti.",
		],
		"obiettivo_aiuto_pieno": [
			"Che pensiero gentile! Ma adesso non saprei dove metterlo. Ho la casa piena come un uovo.",
			"Grazie, davvero. Ma adesso non posso prenderlo, non ho più un posto libero.",
		],
		"obiettivo_bloccato": [
			"Vorrei tanto {obiettivo}, ma sono ferma. Mi manca {oggetto}, e qui non si trova.",
			"{obiettivo}, ecco cosa vorrei. Ma senza {oggetto} non vado avanti.",
		],
		"obiettivo_fallito": [
			"Volevo {obiettivo}. Non ce l'ho fatta. Pazienza, la vita va avanti lo stesso.",
			"Ci tenevo, a {obiettivo}. È andata male. Non parliamone, va.",
		],
		"obiettivo_manca": [
			"Sto pensando a {obiettivo}. Ma prima devo trovare {oggetto}.",
			"{obiettivo}: ci arrivo, ci arrivo. Mi serve solo {oggetto}. Solo, si fa per dire.",
		],
		# fine della conversazione
		"fine_bisogno": [
			"Scappo, caro: {bisogno}. Mi capisci, no?",
		],
		"fine_impegno": [
			"Madonna santa, l'ora! Devo andare: {impegno}.",
		],
		"fine_stanco": [
			"Basta, che mi si secca la lingua. Ci vediamo, eh.",
		],
		# corteggiamento (FlirtTalk): è sposata e lo sa, ma è pur sempre lusingata
		"flirt_arrossisce": [
			"Ma cosa dici... Madonna santa, sono diventata rossa come un peperone. Smettila.",
			"Io... ma no. Ho un marito, una casa. E le orecchie che bruciano. Smettila, dai.",
		],
		"flirt_basta": [
			"Basta così. Torna a parlarmi quando ti è passata la luna storta.",
			"Ho detto basta. Io sono sposata, e il paese ha gli occhi anche nei muri.",
		],
		"flirt_gelo": [
			"Con me queste smancerie non funzionano. Ho già un uomo da sopportare.",
			"Lascia perdere, caro. Ho rammendato calzini più interessanti di questi complimenti.",
		],
		"flirt_gradito": [
			"Però... Era da un pezzo che nessuno me lo diceva. Ernesto mi dice che la minestra è salata.",
			"Ah sì? Dimmelo ancora. Ma piano, che non sento bene. Così, eh.",
		],
		"flirt_imbarazzo": [
			"Eh... grazie. Credo. Parliamo del tempo, va', che è più sicuro.",
			"Ehm. Che caldo, qui. Hai sentito che domani piove?",
		],
		"flirt_impegnato": [
			"Guarda che io sto con {chi}. Le moine portale a qualcun'altra.",
			"Ehi, io ho {chi}. Mi lusinghi, ma la risposta è no.",
		],
		"flirt_ricambia": [
			"Sai che ci pensavo anch'io? Ma zitto, eh. Fatti vedere una sera, in piazza.",
			"Anche a me... insomma. Madonna santa, cosa sto dicendo. Ci vediamo, va bene?",
		],
		"flirt_ride": [
			"Ah ah! Ma senti questo. Mi fai ridere, sai? E ridere in questa casa è raro.",
			"Ah, ma che ruffiano! Questa la devo raccontare alla Rosa.",
		],
		"flirt_troppo": [
			"Adesso esageri. Un complimento fa piacere, tre fanno venire il sospetto.",
			"Piano, piano. Io sono sposata, e tu stai correndo come la corriera in discesa.",
		],
		# furti visti
		"furto_altrui_avvertimento": [
			"Ehi! Ho visto tutto! Rimetti a posto la roba di {padrone}, o lo dico in piazza.",
		],
		"furto_altrui_ostile": [
			"Ladro! Al ladro! Ha preso la roba di {padrone}!",
			"Ti ho visto, sai! Rubare a {padrone}! Aiuto, gente, un ladro!",
		],
		"furto_altrui_sospetto": [
			"Ti ho visto. Quella non è roba tua, e lo sai benissimo.",
			"Mh. Io certe cose le noto. Ho gli occhi di una mamma.",
		],
		"grave_aggressivo": [
			"Assassino! Stai lontano da me e dal mio bambino, o ti cavo gli occhi!",
			"Hai il coraggio di farti vedere? Fuori! Fuori dal paese!",
		],
		"grave_fuga": [
			"Madonna santa! È lui! Michele! Michele, a casa!",
			"Aiuto! Scappate! È quello che ammazza!",
		],
		"grave_terrore": [
			"Ti prego... non farmi niente. Ho un bambino. Per favore.",
			"Io non ho visto niente. Giuro sulla testa di mio figlio. Lasciami andare...",
		],
		"ingombrante": [
			"Quello in tasca non ci sta, caro. Prendilo in braccio, con la E tenuta, come si fa coi bambini.",
			"Troppo grosso per la tasca. Tieni premuto E e portalo di peso, come Ernesto coi ciocchi.",
		],
		"troppo_pesante": [
			"Quello? Non lo tira su neanche Ernesto, e lui solleva i tronchi.",
			"Troppo pesante. Lascialo lì, che poi ti viene il colpo della strega.",
		],
		# insulti e parolacce (CrudeTalk)
		"insulto_pesante_caccia": [
			"Cosa hai detto? Ripetilo, se hai coraggio. Anzi, no: sparisci, prima che prenda il mestolo.",
			"Fuori dai piedi! Con quella bocca non ti voglio vicino a casa mia.",
		],
		"insulto_pesante_ferito": [
			"…Non serviva. Davvero, non serviva. Io ti avevo trattato bene.",
			"Ecco. Lo dicevano tutti, quando sono arrivata. Adesso lo dici anche tu.",
		],
		"insulto_pesante_gelo": [
			"Bene. Adesso so chi sei. Abbiamo finito di parlare.",
			"Grazie. Mi hai risparmiato la fatica di conoscerti. Ciao.",
		],
		"parolaccia_basta": [
			"Ho detto basta. Con chi parla così io non ci parlo. Vai a sciacquarti la bocca alla fontana.",
			"No, no. Ne ho abbastanza di parolacce: me le sento già da Ernesto quando si schiaccia un dito.",
		],
		"parolaccia_niente": [
			"Eh, ogni tanto ci vuole. Basta che non la senta il bambino.",
			"Ci sta, ci sta. L'ho detta anch'io stamattina, alla stufa che non partiva.",
		],
		"parolaccia_offeso": [
			"Ma che bocca! Davanti a una signora, poi. Vergognati un pochino.",
		],
		"parolaccia_ride": [
			"Ah! Dilla più forte, che la pensa così anche la Rosa, ma non lo ammette.",
		],
		# intenzioni (IntentTalk)
		"intento_chiama": [
			"Oh! Fermati un attimo, che ti devo dire una cosa!",
		],
		"intento_chiede": [
			"Senti, se ti capita tra le mani {oggetto}, a me servirebbe proprio. Te lo ripago in torta.",
			"Ascolta: sto cercando {oggetto}. Se lo trovi, pensa a me, va bene?",
		],
		"intento_corte": [
			"Senti... stasera verso le {ora} sono all'osteria. Se venissi, mi farebbe piacere. Ecco. Non dire niente.",
			"Stasera alle {ora} mi siedo all'osteria. Da sola, magari. Se passi... Madonna santa, cosa sto dicendo.",
		],
		"intento_gioca": [
			"Dopo una partita a carte in piazza? Ti avverto: barare non serve, io vedo tutto.",
			"Più tardi sono in piazza con la scopa da quaranta. Le carte, non quella da pavimenti.",
		],
		"intento_grazie": [
			"Aspetta, non scappare: grazie. Non mi scordo che {motivo}. Non lo scorderò mai.",
		],
		"intento_invito": [
			"Verso le {ora} faccio un salto all'osteria. Un bicchiere insieme? Ernesto tanto dorme.",
		],
		"intento_maldicenza": [
			"E un consiglio: stai attento a {chi}. Si dice che {voce}. Io non dico niente, eh.",
			"Occhio a {chi}. Pare che {voce}. Te lo dico per il tuo bene.",
		],
		"intento_pace": [
			"Senti, abbiamo litigato. Io non ho voglia di portarmi il muso a letto. Facciamo pace?",
		],
		"intento_ritrovo": [
			"Sai? Stasera verso le {ora} c'è la {cosa}. Vieni anche tu, che c'è tutto il paese.",
			"Non mancare stasera alle {ora}: la {cosa}! Io porto da mangiare, tu porti le gambe.",
		],
		"intento_sfuriata": [
			"Tu! Sì, proprio tu. Mi ricordo che {motivo}, e mi brucia ancora.",
		],
		"intento_sospetto": [
			"Te lo dico chiaro: da quando è sparita {cosa}, penso a te. Se c'entri, io lo scopro.",
			"Senti: {cosa} non c'è più. E tu giravi sempre lì intorno. Strano, no?",
		],
		"invito_no": [
			"Ah, peccato. Vorrà dire che bevo il bicchiere anche per te.",
		],
		"invito_si": [
			"Bene! Ti aspetto, ma non farmi aspettare troppo, che poi Ernesto si sveglia.",
		],
		# lamentele dei bisogni
		"lamentela:bagno": [
			"Scusa un attimo, devo correre. Alla mia età certe cose non aspettano.",
			"Madonna santa, mi scappa. Con permesso.",
		],
		"lamentela:divertimento": [
			"Non rido da una settimana. Mi sa che ho dimenticato come si fa.",
		],
		"lamentela:energia": [
			"Mi chiudono gli occhi. Stanotte qualcuno si è alzato di nuovo, e io non ho chiuso occhio.",
		],
		"lamentela:igiene": [
			"Ho le mani che sanno di cipolla e i capelli di fumo. Mi serve un bagno, e subito.",
		],
		"lamentela:scopo": [
			"Faccio, faccio, ma a cosa serve? A volte me lo chiedo, mentre stiro.",
		],
		"lamentela:sete": [
			"Ho sete. Un bicchiere d'acqua della fontana, quella fredda, me lo berrei tutto d'un fiato.",
		],
		"lamentela:socialita": [
			"Parlo coi muri, in casa. I muri almeno rispondono più di Ernesto.",
		],
		# minacce subite
		"minaccia_fredda": [
			"A me non si parla così. Vattene, e non tornare davanti alla mia porta.",
		],
		"minaccia_paura": [
			"Va bene! Va bene, non urlare. Me ne vado. Non ho sentito niente.",
		],
		"minaccia_sfida": [
			"Ah sì? Fatti avanti. Ho le braccia di chi stende lenzuola bagnate da dodici anni.",
		],
		# il mondo nelle battute (WorldTalk, sostanze)
		"mondo_agitato": [
			"Calmati, Madonna santa, mi fai venire l'ansia solo a guardarti. Siediti, respira.",
			"Ma cos'hai? Sembri una gallina col gatto vicino. Calmati un po'.",
		],
		"mondo_arma_addosso": [
			"Vedo che giri con {arma}. Qui non si usa, caro. Qui al massimo si gira col bastone.",
		],
		"mondo_arma_casa": [
			"In casa mia con {arma}? Fuori! E non rientri finché non l'hai lasciat((o|a)) fuori.",
			"{arma} in mano, sotto il mio tetto? Neanche per sogno. Fuori, subito.",
		],
		"mondo_arma_freddo": [
			"Prima cosa: {arma} tienil((o|a)) bass((o|a)). Qui ci sono bambini.",
			"Abbassa {arma}. Non siamo al fronte, siamo in piazza.",
		],
		"mondo_arma_paura": [
			"Metti via {arma}. Finché ce l'hai in mano io non ti parlo, mi tremano le mani.",
			"Per favore, {arma}... mettil((o|a)) via. Poi parliamo, te lo prometto.",
		],
		"mondo_attrezzo": [
			"Vai a lavorare, con {arma}? Era ora. Qui gli uomini si muovono solo per l'osteria.",
		],
		"mondo_brillo": [
			"Hai già fatto un giro dalla Rosa, mi sa. Hai gli occhi che brillano come le pentole lucidate.",
			"Ti puzza il fiato di vino. Mangia qualcosa, che ti tiene su.",
		],
		"mondo_complice": [
			"Ah, anche tu... Va bene, non dico niente. Ognuno ha i suoi rimedi.",
			"Vedo, vedo. Io zitta, eh. Ognuno ha le sue medicine.",
		],
		"mondo_evento": [
			"Hai saputo? Pare che {voce}. Me l'ha detto la fontana, cioè quelle che c'erano alla fontana.",
		],
		"mondo_fatto": [
			"Che odore... e quegli occhi rossi. Hai fumato qualcosa di strano. Madonna santa.",
			"Hai gli occhi come uno che ha visto la Madonna. O peggio. Cosa hai fumato?",
		],
		"mondo_ferito": [
			"Sei ferito! Siediti, fatti vedere. Dal dottore, eh, non da me, che a me viene da svenire.",
		],
		"mondo_impegno": [
			"Ho poco tempo, alle {ora} devo andare: {impegno}. Parla svelto.",
		],
		"mondo_impegno_ora": [
			"Mi prendi proprio nel mezzo: {impegno}. Due parole, e via.",
		],
		"mondo_impegno_ritardo": [
			"Madonna santa, dovevo essere altrove già da un pezzo: {impegno}. E sono ancora qui a chiacchierare.",
		],
		"mondo_legame_coppia": [
			"Lo sai che io e {chi} siamo una cosa sola? Ormai lo sa anche il campanile.",
			"Io e {chi}, eh. Non fare quella faccia, lo sa tutto il paese.",
		],
		"mondo_legame_cotta": [
			"Non dirlo a nessuno, ma {chi}... ecco. Mi fa un certo effetto. Un effetto da ragazzina.",
			"{chi}... Ah, lasciamo stare. Non ho più l'età per queste cose. O forse sì.",
		],
		"mondo_lungo_avviso": [
			"Nel bosco di notte non ci andare. C'è quello lungo, dicono. Chiama con la voce di quelli che ami, e tu ci vai.",
			"Ascoltami una volta: di notte, nel bosco, se senti chiamare il tuo nome non rispondere. Non rispondere mai.",
		],
		"mondo_lungo_visto": [
			"Hai una faccia bianca come il lenzuolo. Eri nel bosco, stanotte. L'hai visto anche tu, quello lungo. Non tornarci.",
			"Gli occhi di chi non ha dormito. Stanotte eri lassù, eh? Non dirmi cosa hai visto. Non voglio saperlo.",
		],
		"mondo_malato": [
			"Hai una faccia verde come l'erba di marzo. Cos'hai mangiato? Funghi raccolti da te?",
		],
		"mondo_nebbia": [
			"Che nebbia. Stendo i panni e me li ritrovo più bagnati di prima.",
		],
		"mondo_niente": [
			"Niente di nuovo. Le galline fanno le uova e il campanile segna l'ora. Più o meno.",
		],
		"mondo_notte": [
			"Ma cosa fai in giro a quest'ora? Di notte qui escono solo le volpi. E qualcun altro.",
		],
		"mondo_pipi": [
			"Ma che schifo! Proprio sotto le mie lenzuola stese!",
			"Ehi! C'è il gabinetto, sai? Madonna santa, che porcheria.",
		],
		"mondo_ricordo_bene": [
			"E non mi scordo che {motivo}. Le cose belle me le tengo strette.",
		],
		"mondo_ricordo_male": [
			"E non credere che mi sia scordata che {motivo}. Ho la memoria lunga come un rosario.",
		],
		"mondo_sereno": [
			"Che sole! Oggi anche Ernesto sorride. Quasi.",
		],
		"mondo_strafatto": [
			"No, no, in quello stato con te non ci parlo. Vai dal dottore, prima di farti male.",
			"Madonna santa, guardati. Vai a casa a dormire. Anzi, vai dal medico.",
		],
		"mondo_ubriaco": [
			"Stai in piedi per miracolo. Vai a dormire, che domattina mi ringrazi.",
			"Ubriaco come Ernesto alla festa di Santa Barbara. Va' a letto, su.",
		],
		"mondo_velato": [
			"Cielo grigio. I panni li stendo dentro, oggi.",
			"Il cielo si sta chiudendo. Le ossa di Ernesto dicono pioggia, e le ossa di Ernesto non sbagliano.",
		],
		# morti e soccorso
		"morto_corre": [
			"Oddio, oddio! {morto}! Correte, qualcuno! Correte!",
		],
		"morto_denuncia": [
			"{chi}! Corri, presto: {morto} è a terra, non respira! Madonna santa, non respira!",
			"{chi}! Bisogna fare qualcosa: {morto}... è morto. È morto, ti dico!",
		],
		"morto_denuncia_colpevole": [
			"{chi}! Corri! Hanno ammazzato {morto}! È stato {colpevole}, l'ho visto con i miei occhi!",
			"{chi}! Madonna santa, {morto}! È stato {colpevole}, l'ho visto io, le mani mi tremano ancora!",
		],
		"morto_saputo": [
			"Cosa? {morto}? Madonna santa. Vengo subito. Che nessuno lo tocchi.",
			"No... {morto}? Fammi vedere. Michele, tu resta a casa!",
		],
		"morto_trovato": [
			"No... no... Madonna santa, no...",
			"Oddio. Non respira. Non respira...",
		],
		# Mostra... (ShowItem)
		"mostra_curioso": [
			"Fammi vedere... {oggetto}. E dove l'hai trovata, una cosa così? Sembra roba antica.",
			"Ma guarda, {oggetto}! Dove l'hai preso? Racconta, che sono curiosa come una gatta.",
		],
		"mostra_di_altri": [
			"Quella è roba di {padrone}. Io non ho visto niente, e tu riportagliela.",
			"Di {padrone}, mi pare. Non mi tirare in mezzo, eh.",
		],
		"mostra_niente": [
			"E cosa vuoi che ti dica? Mai vista, io.",
			"Mai vista prima. Chiedi a qualcun altro, io so solo di pentole e calzini.",
		],
		"mostra_prova_cede": [
			"…Sì. È quello che pensi. Ma non qui. Non con la gente che passa.",
			"Va bene. È così. Ma abbassa la voce, ti prego. Ne parliamo un'altra volta.",
		],
		"mostra_prova_nega": [
			"Mai vista. Non so cos'è e non mi interessa. Hai mangiato?",
			"Non è mia. Non l'ho mai vista. E adesso lasciami stare.",
		],
		"mostra_prova_turbato": [
			"Dove l'hai presa? Mettila via. Mettila via, subito, prima che ti veda qualcuno.",
			"Madonna santa... Mettila via. Non farla vedere a nessuno, men che meno a Ernesto.",
		],
		"mostra_regalo": [
			"Te l'ho dato io, ti ricordi? Tienilo da conto, eh.",
			"Ah, quello! Te l'ho regalato io. Mi fa piacere che lo porti con te.",
		],
		# nomi (NameTalk)
		"nome_affari": [
			"Ah, così? Va bene. Ma i dubbi me li tengo, e me li porto in piazza.",
			"Come vuoi. Però mi ricordo tutto, eh. Anche le cose che non mi dici.",
		],
		"nome_ancora_altro": [
			"{tuo_nome}?! Un altro nome? Ma quanti ne hai, come i gatti le vite?",
			"{tuo_nome}, adesso? Madonna santa, mi sto perdendo il conto.",
		],
		"nome_cambiato": [
			"Ah, quindi a me hai detto una bugia. Bello. Io che ti avevo anche offerto il caffè.",
		],
		"nome_confermato": [
			"Mh. Allora qualcuno ha capito male. Sarà stata la Rosa, che sente quello che vuole.",
			"Va bene, ti credo. In piazza le cose si deformano come la pasta.",
		],
		"nome_confermato_no": [
			"Sì, sì. E io sono la Madonna della Neve.",
			"Ah, certo. E Ernesto è un ballerino.",
		],
		"nome_diverso_subito": [
			"{tuo_nome}? Strano, la Pina mi ha detto {sentito}. Uno dei due si sbaglia, e la Pina non si sbaglia mai sui conti.",
		],
		"nome_dubbio": [
			"Aspetta. A me hai detto {tuo_nome}, ma in giro dicono {sentito}. Allora, come ti chiami davvero?",
			"Un momento: {tuo_nome} o {sentito}? Decidi, che non ho tempo di imparare due nomi.",
		],
		"nome_gia_preso": [
			"{tuo_nome}? Qui di {tuo_nome} ce n'è già uno. Dimmi quello vero, su.",
			"{tuo_nome}? No, quello è già preso. Prova ancora, ma stavolta la verità.",
		],
		"nome_non_capito": [
			"Come? Non ho capito. Il nome, dico, quello che ti hanno dato al battesimo.",
			"Eh? Ripeti, che c'era la campana. Il nome, caro.",
		],
		"nome_ricevuto": [
			"{tuo_nome}. Piacere. Adesso sei uno di qui, quasi.",
		],
		"nome_ricevuto_sentito": [
			"Ah, allora sei proprio {tuo_nome}! Piacere. Già si parlava di te.",
		],
		"nome_rifiuto": [
			"Non vuoi dirmelo? Va bene. Ti chiamerò 'il forestiero', o peggio.",
		],
		"nome_soprannome_no": [
			"Un soprannome. Sì, come no. E io sono la principessa di Pianvecchio.",
			"Un soprannome? Mi sembra più una scusa.",
		],
		"nome_soprannome_si": [
			"Un soprannome. Va bene, ci credo. Qui tutti ne hanno uno, anche se non lo sanno.",
			"Ah, è un soprannome. Simpatico. Io ti chiamo così, allora.",
		],
		"nome_volgare": [
			"Spiritoso. Ernesto ne dice di più divertenti. Il nome vero, se ce l'hai.",
			"Ah, molto fine. Il nome vero, per piacere, che non ho tempo da perdere.",
		],
		"saluto_nome_dubbio": [
			"{saluto}, {tuo_nome}. O come ti chiami oggi.",
		],
		# offerte di sostanze
		"offerta_indignato": [
			"Ma per chi mi hai presa? Una madre di famiglia! Tieniti la tua roba e stammi lontano.",
			"Questa roba a me? Vergognati! Se ti vedo vicino a Michele ti spacco il mestolo in testa.",
		],
		"offerta_no": [
			"No, grazie. Io al massimo un bicchierino di vino alla castagnata.",
			"Meglio di no, caro. Domattina ho il bucato.",
		],
		"offerta_si": [
			"E va bene, ma solo un goccio. Non dirlo a Ernesto.",
			"Mh... una volta tanto. Ma solo una, eh. Madonna santa.",
		],
		# opinioni sugli altri
		"opinione@su=aldo": [
			"{persona}? Il sindaco. Sempre elegante, sempre di corsa. Ma la scuola di Michele sta aperta, e per me basta.",
			"{persona}. Uno che ti stringe la mano e intanto guarda l'orologio. Però saluta tutti.",
		],
		"opinione@su=bill": [
			"{persona}? Poveretto. Gli lascio un piatto sul davanzale, ogni tanto. Mangia e sparisce, come i gatti.",
			"{persona} chiede sempre un euro. Io gli do una pagnotta. L'euro poi lo beve.",
		],
		"opinione@su=chiara": [
			"{persona}? La maestra. Paziente come una santa, con Michele. Dio gliene renda merito.",
			"{persona} è giovane e brava. Troppo brava per stare quassù. Prima o poi se ne va, vedrai.",
		],
		"opinione@su=cuccurullo": [
			"{persona}? L'appuntato. Parla napoletano e si lamenta del freddo. Ma è educato, questo sì.",
			"{persona}. Ha sempre il naso rosso e gli occhi strani. Sarà l'aria di montagna, poverino.",
		],
		"opinione@su=ettore": [
			"{persona}? Il dottore. Mi ha curato Michele dalla febbre, e non ha voluto niente. Un signore.",
			"{persona} parla con le parole difficili. Io annuisco e poi chiedo alla Pina cosa voleva dire.",
		],
		"opinione@su=nino": [
			"{persona}? Una peste. Una peste simpatica. Corre, urla e fa il saluto all'appuntato.",
			"{persona} è l'unico che Michele lascia stare vicino. Per questo gli voglio bene.",
		],
		"opinione@su=pina": [
			"{persona}? Conta tutto, anche i chicchi di riso. Ma il pane fresco lo tiene per me. Brava donna.",
			"{persona} è una che lavora. Da sola, con quel bambino. La rispetto, ecco.",
		],
		"opinione@su=toni": [
			"{persona}? Sta lassù con le bestie e scende ogni tanto, con l'odore di stalla. Ma il suo formaggio è oro.",
			"{persona} racconta di luci di notte sui sentieri. Io non ci credo. Ma non ci vado a vedere.",
		],
		"opinione_rifiuto": [
			"Degli altri non parlo. Se mi metto a parlare io, in questo paese non resta in piedi nessuno.",
		],
		"opinione_se_stesso": [
			"Io? Una che è arrivata con una valigia e ci è rimasta. Il resto non conta.",
		],
		# battute al passaggio (PassingTalk)
		"passa_accovacciato": [
			"Ma che fai lì per terra? Ti sei perso un bottone?",
			"Ehi, laggiù! Cerchi i funghi in piazza?",
			"Su, alzati, che ti si sporcano i pantaloni. E chi li lava?",
		],
		"passa_amico": [
			"Oh, guarda chi c'è! Passa a cena, una sera!",
			"Eccoti! Hai mangiato oggi?",
			"Ciao, caro! Ti tengo da parte una fetta di torta.",
		],
		"passa_amico_nome": [
			"Oh, {tuo_nome}! Che bello vederti!",
			"{tuo_nome}! Vieni a trovarci, che Ernesto ti aspetta. Cioè, lui non lo dice, ma ti aspetta.",
			"Ciao {tuo_nome}! Mangi da noi stasera?",
		],
		"passa_corsa": [
			"Dove corri? Il paese non scappa!",
			"Piano, che inciampi nei sassi!",
			"Ehi, non c'è nessun incendio! Cammina!",
		],
		"passa_notte": [
			"A quest'ora in giro? Madonna santa.",
			"Torna a casa, che fa freddo!",
			"Di notte si dorme, non si gira!",
		],
		"passa_rancore": [
			"Ancora tu. Gira al largo.",
			"Cammina, cammina.",
		],
		"passa_saluto": [
			"Salve!",
			"Ciao, caro!",
		],
		"passa_saluto_nome": [
			"{saluto}, {tuo_nome}!",
			"Oh, {tuo_nome}!",
			"Ciao, {tuo_nome}, tutto bene?",
		],
		# presentazioni
		"presentazione": [
			"Non ci conosciamo. Io sono {nome}, la moglie di Ernesto. Quella che fa la torta di mele.",
		],
		"presentazione_no": [
			"Chi sono io non ti riguarda, almeno per adesso.",
			"Te lo dico quando mi fido di te. Non oggi.",
		],
		"promessa_no": [
			"Va bene, pazienza. Mi arrangio, come al solito.",
			"Non importa. Le donne di casa si arrangiano sempre.",
		],
		"promessa_si": [
			"Grazie! Ci conto, eh. Non farmi aspettare come Ernesto con le mensole.",
			"Ti ringrazio. Ci conto davvero.",
		],
		# rissa
		"rissa_a_terra": [
			"Ahi... Madonna santa...",
			"Ugh... Michele...",
		],
		"rissa_attacca": [
			"Ah sì? Adesso te le do io, come si danno ai tappeti!",
			"Vieni qui, bestia! Ti faccio vedere io!",
		],
		"rissa_avverte": [
			"Ehi! Giù le mani, o urlo così forte che mi sentono a valle!",
			"Fermo! Non toccarmi, che chiamo Ernesto!",
		],
		"rissa_difende": [
			"Lascialo! Ti tiro una pentola in testa!",
		],
		"rissa_fuga": [
			"Aiuto! Mi ammazza! Ernesto!",
		],
		"rissa_ostile": [
			"Fuori dai piedi, delinquente! Sparisci!",
			"Via! Vattene! E non tornare più!",
		],
		# roba spostata (Offense)
		"roba_posa": [
			"Ehi! {oggetto} è di {padrone}. Mettil((o|a)) giù, e subito.",
		],
		"roba_posa_mia": [
			"Ehi! {oggetto} è ((mio|mia)). Rimetti a posto, e non toccare più niente in casa mia.",
		],
		"roba_riporta": [
			"Ehi, tu! Dove porti {oggetto}? È di {padrone}! Riportal((o|a)) subito!",
		],
		"roba_riporta_mia": [
			"Ehi! Dove vai con {oggetto}? È ((mio|mia))! Torna qui, subito!",
			"Quell((o|a)) è roba mia! Torna indietro e rimetti {oggetto} dov'era!",
		],
		"roba_tornata": [
			"Ecco. Così va meglio. La roba sta dove deve stare.",
		],
		# sbronza, sproloqui
		"sbronza_canto": [
			"♪ Quel mazzolin di fiori... che vien dalla montagna... ♪ Ernesto, canta anche tu!",
			"♪ La montanara, ohé... ♪ Non ridete, che a Genova cantavo meglio. Cioè, in chiesa.",
		],
		"strafatto_sproloquio": [
			"La nebbia... la nebbia mi guarda. Mi conosce. Sa come mi chiamavo prima.",
			"Le galline hanno un piano. Le ho sentite stamattina. Ernesto non ci crede, ma io sì.",
		],
		# scopo di vita
		"scopo_vita": [
			"Se proprio vuoi saperlo: {scopo}. Ecco, l'ho detto.",
			"Lo scopo? {scopo}. Il resto viene da sé.",
		],
		"scopo_vita_no": [
			"Lo scopo? Fare la cena per domani. E dopodomani.",
			"Che domande. Campare, e far campare i miei.",
		],
		# frasi scritte (FreeTalk)
		"scritto_chi": [
			"Di chi parli? Dimmi un nome, che qui siamo in pochi ma tutti diversi.",
			"Chi? Qui siamo in quattro gatti, ma i gatti hanno un nome.",
		],
		"scritto_dove": [
			"Quale posto? Qui ce ne sono pochi, ma più d'uno.",
			"Dove, di preciso? La piazza, la chiesa, l'osteria? Aiutami un po'.",
		],
		"scritto_non_capisce": [
			"Eh? Non ti seguo. Parla come mangi.",
			"Non ho capito un'acca. Ripeti piano, come si fa coi vecchi.",
		],
		"scritto_non_conosci": [
			"E chi sarebbe? Tu qui conosci quattro persone, e nessuna si chiama così.",
			"Mai sentito nominare. Te lo sei sognato, o è uno della corriera?",
		],
		"scritto_non_ora": [
			"Di questo, adesso, no. Ho il pane che lievita e la testa altrove.",
			"Lascia stare, caro. Su questo la bocca la tengo cucita, come un orlo.",
		],
		"scritto_si_o_no": [
			"Allora? Sì o no? Che il sugo non aspetta.",
			"Sì, no, forse? Con Ernesto almeno basta un grugnito per capire.",
		],
		# scuse (GrudgeTalk)
		"scuse_accettate": [
			"Va bene. Acqua passata. Quasi tutta.",
		],
		"scuse_fredde": [
			"Le scuse, sì, va bene. Ma io mi ricordo, eh. Me lo segno come le ricette.",
		],
		# la sfida per la roba d'altri (Challenge)
		"sfida_al_padrone": [
			"Come vuoi. Vado da {padrone} e glielo chiedo io, con la cesta sotto il braccio e tutta la calma del mondo.",
			"Non me lo dici? Va bene. Stasera {padrone} lo sa. Io i fatti li porto come le uova: intatti.",
		],
		"sfida_chiede": [
			"Fermo un attimo: {oggetto} è di {padrone}. Lo riconosco a occhi chiusi. Come mai ce l'hai tu?",
			"Ehi, ma quell((o|a)) è {oggetto} di {padrone}! E tu dove l'hai pres((o|a)), di grazia?",
		],
		"sfida_chiede_mio": [
			"Aspetta, aspetta: {oggetto} è ((mio|mia)), l'ho lavat((o|a)) io cento volte. Cosa ci fa in mano tua?",
			"Madonna santa, {oggetto}! Viene da casa mia. Spiegami, e spiegami bene.",
		],
		"sfida_colto_casa": [
			"In casa di {padrone}, dici. E tu, in casa di {padrone}, cosa ci facevi? Il caffè?",
			"Da {padrone}? E la porta te l'ha aperta chi, lo Spirito Santo?",
		],
		"sfida_colto_cero": [
			"{luogo}? Ci sono passata anch'io, {luogo}, con la cesta. Per terra c'erano solo foglie e cacche di capra.",
			"{luogo}? Ero lì stamattina, e non c'era niente. Io guardo per terra, sai: cerco sempre i bottoni di Michele.",
		],
		"sfida_colto_contraddice": [
			"Un momento. Prima era un'altra storia. Mettiti d'accordo con te stesso, che io intanto aspetto.",
			"Ieri bianco, oggi nero. Madonna santa, sembri Ernesto quando gli chiedo dov'è stato.",
		],
		"sfida_colto_io": [
			"Io? Io non ti ho dato niente. Da casa mia non esce neanche uno spillo senza che me lo segni.",
			"Io te l'avrei dato? Ma se ti ho visto due volte! Non scherziamo.",
		],
		"sfida_colto_versione": [
			"Strano. A {chi} hai raccontato tutta un'altra storia. E con {chi} ci parlo, sai.",
			"Curioso. {chi} me l'ha raccontata diversa, la tua versione. Quale delle due è quella buona?",
		],
		"sfida_crede": [
			"Ah, ecco. Scusa, sai, è che ho l'occhio da mamma: vedo ladri dappertutto.",
			"Va bene, allora niente. Ho fatto la figura della ficcanaso. Capita.",
		],
		"sfida_crede_mio": [
			"Trovat((o|a)), dici. Può darsi, io perdo sempre tutto. Però è ((mio|mia)): me ((lo|la)) ridai?",
			"Va bene, ti credo, non hai la faccia del ladro. Ma è ((mio|mia)), e me ((lo|la)) riporto a casa.",
		],
		"sfida_dico_dato": [
			"Me l'ha dat((o|a)) {padrone}, in regalo. Vai pure a chiederglielo, se non mi credi.",
			"Regalo di {padrone}. Ogni tanto anche a me regalano qualcosa, che ti credi?",
		],
		"sfida_dico_mio": [
			"È ((mio|mia)), da quando sono arrivata quassù. Chiedilo a chi vuoi.",
			"Ma è ((mio|mia))! Ce l'ho da prima che tu sapessi dov'è Pianvecchio.",
		],
		"sfida_dico_rendo": [
			"Hai ragione, scusa. Tieni. Mi era rimast((o|a)) in mano senza accorgermene, come le mollette.",
			"Va bene, va bene. Eccol((o|a)). Non farne un caso da appuntato.",
		],
		"sfida_dico_rifiuto": [
			"Non sono affari tuoi. Io non ti chiedo cosa tieni in tasca, tu non chiederlo a me.",
			"Fatti gli affari tuoi, caro, che di affari ne hai già abbastanza.",
		],
		"sfida_dico_trovato": [
			"L'ho trovat((o|a)) per terra, vicino alla fontana. Stavo per riportarl((o|a)), giuro.",
			"Era lì abbandonat((o|a)), tutt((o|a)) bagnat((o|a)) di nebbia. L'ho raccolt((o|a)) io.",
		],
		"sfida_indaga": [
			"Ah sì? E dove, di preciso? E quando? Che ci vado a guardare con i miei occhi.",
			"Per terra, dici. Quale terra? Ce n'è tanta, a Pianvecchio.",
		],
		"sfida_insiste": [
			"Non ho capito la risposta. Te l'ho chiesto con le buone, come a Michele: dove l'hai pres((o|a))?",
			"Senti, io ho tempo. La cena può aspettare. Dove l'hai pres((o|a))?",
		],
		"sfida_lascia": [
			"Va bene, va bene. Non ho detto niente. Io lavo, cucino e sto zitta.",
			"Lasciamo stare. Ho già abbastanza guai in casa mia per cercarne fuori.",
		],
		"sfida_minaccia": [
			"Mi prendi in giro? Quella è roba mia. Sparisci, e stasera lo sa tutto il paese.",
			"Basta. Me la riprendo e tu fuori dai piedi. E non finisce qui, te lo dico io.",
		],
		"sfida_non_capisce": [
			"Eh? Parla chiaro, che non sono il dottore. Dove l'hai pres((o|a))?",
			"Non ho capito niente. Una parola sola: dove l'hai pres((o|a))?",
		],
		"sfida_non_ci_credo_su": [
			"{chi}? No. {chi} una cosa così non la fa, ci metto la mano sul fuoco. Quella buona.",
			"{chi}? Ma va'. Conosco {chi} da quando sono arrivata: non è il tipo.",
		],
		"sfida_non_crede": [
			"Mah. Sarà. Io intanto me lo segno.",
			"Sì, e io sono nata ieri. Ma va bene, lasciamo stare.",
		],
		"sfida_restituito": [
			"Ecco. Così va meglio. Vedi che quando vuoi sei una brava persona?",
			"Bene. Questo torna al suo posto, e noi due restiamo amici. Quasi.",
		],
		"sfida_riporti": [
			"Bravo. Riporta tutto a {padrone}, che l((o|a)) starà cercando per tutta la casa.",
			"Ecco, da bravo: vai da {padrone} e ridagliel((o|a)). Io controllo, eh.",
		],
		"sfida_vago": [
			"Non ricordi dove, non ricordi quando. Comodo. Anche Ernesto ha la memoria così, di sabato.",
			"Che memoria corta. Neanche le galline dimenticano così in fretta.",
		],
		# soccorso
		"soccorso_corre": [
			"Oddio! Tieni duro, arrivo! Non chiudere gli occhi!",
			"Madonna santa, resisti! Arrivo, arrivo!",
		],
		"soccorso_fatto": [
			"Respira... ecco, così, brava gente. Non muoverti, che il dottore arriva.",
			"Piano, piano. Stringi la mia mano. Ci sono io, non ti lascio.",
		],
		# spiegarsi (ExplainTalk)
		"spiega_accetta": [
			"E va bene. Per stavolta chiudo un occhio. L'altro però resta aperto.",
		],
		"spiega_bugia": [
			"Ti ho visto con questi occhi! E adesso mi racconti anche le favole? Ne racconto meglio io a Michele.",
			"Non sei stato tu? Ero lì con la cesta dei panni, caro. A due passi.",
		],
		"spiega_chiede": [
			"Ehi, fermo: {motivo}. Me lo spieghi, o devo indovinare come con Ernesto?",
		],
		"spiega_chiede_sentito": [
			"Senti un po': alla fontana dicono che {fatto}. È vero o è la solita chiacchiera?",
			"Un momento: mi è arrivato all'orecchio che {fatto}. Cos'hai da dire, tu?",
		],
		"spiega_crede": [
			"Mah. In effetti {chi} ha la lingua più lunga del sentiero della miniera. Va bene, niente.",
			"Sarà come dici. {chi} ci mette sempre il sale e il pepe, alle storie.",
		],
		"spiega_fredda": [
			"Sarà. Intanto ti guardo come guardo la pentola del latte.",
			"Belle parole. Le parole le so fare anch'io. Vediamo i fatti.",
		],
		"spiega_rifiuta": [
			"Non me la racconti giusta. Vai, vai, che ho da fare.",
		],
		"spiega_ripreso": [
			"E questo me lo riprendo, grazie tante.",
			"Ecco, questo torna a casa sua. Cioè mia.",
		],
		"spiega_sfida": [
			"Ah, è così che rispondi? Allora fuori dai piedi.",
			"Bella risposta. Me la scrivo nel quaderno della spesa, alla voce debiti.",
		],
		"spiega_fiero": ["E me lo dici pure in faccia, con quella faccia. Adesso so chi sei, caro.", "Lo rifaresti? Allora tienilo lontano da casa mia e da Michele. Sono stata chiara?"],
		# toni
		"tono_diretto_bene": [
			"Ecco, finalmente uno che parla chiaro. Qui gli uomini girano attorno alle cose come le mosche attorno al burro.",
		],
		"tono_diretto_male": [
			"Ehi, piano. Le cose si possono dire anche col garbo, sai?",
		],
		"tono_gentile_bene": [
			"Oh. Grazie. Mi hai fatto la giornata, e non era facile.",
		],
		"tono_gentile_male": [
			"Tutto questo miele... cosa vuoi, un piatto di minestra?",
		],
		"tono_scherzo_bene": [
			"Ah! Questa è buona. Stasera la racconto a cena, e vediamo se Michele sorride.",
		],
		"tono_scherzo_male": [
			"…Era una battuta? Ah. Allora rido domani, quando la capisco.",
		],
		# chiacchiere tra abitanti (Chatter)
		"tra_congedo": [
			"Ci vediamo, {chi}. Salutami i tuoi.",
			"Vado, {chi}, che la minestra non si gira da sola.",
			"Ciao, {chi}. Copriti la gola, che tira la tramontana.",
		],
		"tra_corte": [
			"{chi}... stasera un bicchiere all'osteria? Solo per chiacchierare, eh. Solo.",
			"Senti, {chi}... ti andrebbe di vederci stasera? Madonna santa, che vergogna.",
		],
		"tra_giu": [
			"Lascia stare, {chi}. Oggi mi è caduto tutto: il latte, le uova e il morale.",
		],
		"tra_grazie": [
			"{chi}, non te l'ho mai detto bene: grazie. {motivo}, e non lo dimentico.",
		],
		"tra_grazie_risposta": [
			"Ma va', {chi}. Tra di noi non si dice neanche.",
		],
		"tra_impegno": [
			"Scappo, {chi}: tra poco ho da fare, {impegno}, e sono già in ritardo.",
		],
		"tra_invito": [
			"{chi}, stasera offro io. Ho messo da parte qualche spicciolo della spesa.",
		],
		"tra_invito_no": [
			"Stasera no, {chi}. Ernesto ha la schiena a pezzi e devo fargli gli impacchi.",
		],
		"tra_invito_si": [
			"Volentieri, {chi}! Mi metto anche il vestito buono.",
		],
		"tra_nome_diverso": [
			"{sentito}? Ma a me ha detto che si chiama {nome}! Allora qualcuno mente.",
			"Come {sentito}? A me si è presentato come {nome}. Questa la racconto alla Rosa.",
		],
		"tra_notte": [
			"Ancora in piedi, {chi}? Anche tu non dormi?",
			"{chi}, cosa fai in giro con questo buio? Torna a casa, che il bosco sente.",
		],
		"tra_pace": [
			"{chi}, abbiamo esagerato tutte e due. Una pietra sopra, e domani ti porto la torta.",
		],
		"tra_pace_risposta": [
			"Va bene, {chi}. Pietra sopra. Ma la torta la voglio di mele.",
		],
		"tra_saluto": [
			"Oh, {chi}! Tutto a posto a casa?",
			"{chi}! Hai visto che tempo matto?",
			"Ciao, {chi}. Proprio te cercavo. No, niente, era per dire.",
		],
		"tra_saluto_amico": [
			"{chi}! Che piacere! Vieni qui, che ti do un bacio.",
		],
		"tra_saluto_coppia": [
			"Eccoti, {chi}. Il pranzo è in tavola da mezz'ora. Si fredda.",
		],
		"tra_saluto_cotta": [
			"Ah... ciao, {chi}. Non ti avevo visto. Cioè, sì.",
			"{chi}... ciao. Che... che bella giornata, eh? Madonna santa.",
		],
		"tra_segreto": [
			"{chi}, piano, che i muri hanno le orecchie: {voce}. Acqua in bocca, eh.",
			"{chi}, a proposito di quella cosa: {voce}. Acqua in bocca, che i muri qui hanno orecchie.",
		],
		"tra_segreto_zitto": [
			"Shh. Non qui. I muri hanno le orecchie, e le finestre la bocca.",
			"Shh, {chi}. Dopo, quando non c'è nessuno.",
		],
		"tra_sera": [
			"Si è fatto buio presto, stasera, {chi}. Il sole qui va a letto prima delle galline.",
			"Che sera fredda, {chi}. Io vado ad accendere la stufa prima che Ernesto ci provi.",
		],
		"tra_sfuriata": [
			"{chi}, te lo dico in faccia, davanti a tutti: {motivo}. E non mi è andata giù.",
		],
		"tra_sfuriata_risposta": [
			"Ma senti questa... Abbassa la cresta, {chi}.",
		],
		"tra_tempo_nebbia": [
			"Che nebbione, {chi}. Ho steso i panni e adesso sono più bagnati di prima.",
			"{chi}, con questa nebbia le lenzuola restano bagnate una settimana.",
			"Nebbia fitta, {chi}. Ernesto dice che aspetta qualcosa. Io dico che aspetta il vento.",
		],
		"tra_tempo_sereno": [
			"Bella giornata, {chi}. Almeno quella non costa niente.",
			"{chi}, che sole! Oggi lavo anche le tende.",
			"Che cielo, {chi}! Si vede fino a valle, quasi fino al mare.",
		],
		"tra_tempo_velato": [
			"Cielo coperto, {chi}. Cambia il tempo, lo sento nelle mani.",
			"{chi}, hai visto le nuvole sopra la miniera? Stasera piove.",
			"Grigio, grigio. Una giornata da minestrone, {chi}.",
			"Il cielo si chiude, {chi}. Corro a ritirare i panni.",
		],
		"tra_voce": [
			"{chi}, Madonna santa, l'hai saputa? Dicono che {voce}. Io non ci volevo credere.",
			"{chi}, hai sentito? Pare che {voce}. Io non ci credevo.",
			"Senti questa, {chi}: {voce}. Madonna santa, che paese.",
		],
		"tra_voce_crede": [
			"Ma va'? E io che non mi accorgo mai di niente, {chi}.",
		],
		"tra_voce_dubbio": [
			"Mah. Sono chiacchiere da fontana, {chi}.",
		],
		# leve sui segreti (S5–S6)
		"segreto_ammette": ["Madonna santa. Va bene. È vero. Ma Ernesto non lo deve sapere, va bene?", "Su, inutile girarci attorno. È così. E adesso cosa vuoi fare?"],
		"segreto_nega": ["Io? Madonna santa, ma chi ti mette in testa queste cose? Rosa?", "Ma va'. Ho una casa, un marito e un bambino. Il tempo per i segreti non ce l'ho."],
		"segreto_nega_basta": ["Basta così. Ho detto no, e quando dico no è no.", "Su, chiudiamola qui. Ho la minestra sul fuoco."],
		"segreto_grato": ["Grazie. Davvero, te lo dico io. Vieni a cena, una sera.", "Madonna, che sollievo. Ti voglio bene, sai? Non dirlo a Ernesto, che è geloso."],
		"segreto_gia_promesso": ["Lo so, me l'hai già promesso. Non c'è bisogno, su.", "Sì, sì. Promesso è promesso. Io mi fido. Fino a un certo punto."],
		"ricatto_paga": ["Ecco {soldi}. Sono i soldi della spesa. Adesso vattene, su.", "Tieni, {soldi}. E non farti più vedere sulla mia porta. Mai più."],
		"ricatto_niente": ["Soldi? I soldi in casa li tiene Ernesto, e li conta due volte.", "Non ho niente, per carità. Al massimo una torta. Vuoi una torta?"],
		"ricatto_rifiuta": ["Da me non prendi niente. Niente! Fuori, prima che chiami mio marito.", "Ricatti? A me? Ho visto di peggio, te lo dico io. Vattene."],
		"ricatto_sfida": ["Dillo pure. Io in paese conosco tutti. Tu chi conosci?", "Vai, racconta. Vediamo a chi credono, a una moglie o a un forestiero."],
		"ricatto_mani": ["Adesso basta! Ti do il mattarello, altro che ricatti!", "Fuori di qui! Madonna santa, ti prendo a schiaffi fino in piazza!"],
		"segreto_offre": ["Senti. Quella cosa lì. Ti do {soldi} e non ne parliamo più, va bene?", "Su, facciamola corta: {soldi}, e tu non sai niente. Niente."],
		"segreto_offerta_si": ["Ecco {soldi}. E da domani ci salutiamo e basta, va bene?", "{soldi}. Contali. E la bocca chiusa, te lo dico io."],
		"segreto_offerta_no": ["Non li vuoi? Allora cosa vuoi, Madonna santa? Parla.", "No? E allora dimmi tu cosa vuoi da me. Su."],
		# situazioni nuove (domande, regali, fretta, stanze, banco, debiti)
		"banco_altro": ["Altro? Dimmi, su, che ho la fila e il sugo sul fuoco.", "E poi? Non farmi indovinare, che non ho tempo."],
		"banco_altro_vendi": ["Hai altro da darmi? Tira fuori tutto, che non stiamo qui fino a sera.", "Altro da vendere? Su, svuota le tasche, te lo dico io."],
		"banco_chiacchiere": ["Madonna santa, adesso lavoro. Compri o no? Le chiacchiere stasera, in piazza.", "Due parole volentieri, ma dopo. Adesso le mani servono a me, non alla lingua."],
		"banco_prezzo_fisso": ["{prezzo}, e non guardarmi così. Neanche a Ernesto faccio lo sconto.", "Il prezzo è {prezzo}. Si tratta al mercato, qui no."],
		"curioso_bene": ["Oh, bravo! Lo dicevo io che eri a posto.", "Madonna santa, finalmente uno che risponde come si deve."],
		"curioso_dubbio": ["Senti un po'. A me hai detto {mio}, e la Rosa dice {sentito}. Chi ha ragione?", "Allora. {mio} a me, {sentito} in piazza. Qualcosa non torna, eh."],
		"curioso_dubbio_affari": ["Affari tuoi, va bene. Ma io non me lo dimentico, sai.", "Ah, non vuoi dire. Madonna, peggio di Ernesto quando nasconde il vino."],
		"curioso_dubbio_ammesso": ["Ah, quindi era una balla. Almeno lo dici. Ernesto neanche quello.", "Madonna santa. Va bene, adesso lo so. La prossima volta la verità subito, su."],
		"curioso_dubbio_creduto": ["Va bene, ti credo. La Rosa avrà sentito storto. Capita, a lei.", "Mh. Sarà la piazza che ingarbuglia. Come sempre."],
		"curioso_dubbio_no": ["Sì, sì. E io sono la Madonna pellegrina.", "Ma va'. Ne ho sentite di più credibili da Ernesto ubriaco."],
		"curioso_male": ["Mah. Contento tu. Io non l'avrei detto.", "Madonna santa. Va be', ognuno ha la testa che ha."],
		"curioso_non_capito": ["Come? Parla chiaro, che ho già un marito che borbotta.", "Eh? Ripeti, su, che non ho capito niente."],
		"curioso_ok": ["Ah, ecco. Adesso so una cosa in più. Mi serviva.", "Bene. Me lo segno qui, in testa, accanto alla spesa."],
		"curioso_opinione_diversa": ["{chi}? Io lo vedo in un altro modo, guarda.", "Mah. Su {chi} non siamo d'accordo, e va bene così."],
		"curioso_opinione_tace": ["Brava gente. Meglio stare zitti, qui le orecchie sono lunghe.", "Fai bene. Una parola detta oggi la senti domani dalla Rosa."],
		"curioso_opinione_uguale": ["Ecco! La penso proprio come te. Vedi che ci capiamo?", "Uguale. Madonna, finalmente qualcuno con un po' di giudizio."],
		"curioso_rifiuto": ["Va bene, non insisto. Ognuno ha i suoi cassetti.", "Come vuoi. Io non sono la Rosa, non frugo."],
		"curioso_rifiuto_riservato": ["Giusto, fai bene. Anch'io i fatti miei li tengo stretti.", "Brava gente. Le cose di casa restano in casa."],
		"curioso_rifiuto_sospetto": ["Non rispondi, eh? Me lo segno, sai.", "Ah, muto come mio figlio. Ma lui ha le sue ragioni. Tu?"],
		"curioso_sentito_no": ["Strano. Io avevo sentito {sentito}. Qualcuno racconta male.", "Ah sì? In piazza dicevano {sentito}. Madonna, che confusione."],
		"curioso_sentito_si": ["Allora è vero quello che dicono. Lo sapevo, io.", "Ecco, combacia. Per una volta la piazza ci ha preso."],
		"curioso_svicola": ["Svicoli, eh? Va bene, me la racconti un'altra volta. Ci conto.", "Ah, cambi discorso. Lo faccio anch'io, sai. Non ti dico quando."],
		"debito_basta": ["Basta, {chi}. Senza i {soldi} da me non prendi più niente.", "{chi}, ho finito la pazienza. Prima i {soldi}, poi parliamo."],
		"debito_basta_tu": ["Basta credito, su. Prima i {soldi}, poi vediamo.", "Madonna santa, no. Finché non vedo i {soldi}, niente."],
		"debito_grazie": ["Ah, finalmente! Segnato, grazie.", "Bene, a posto così. Era ora, te lo dico io."],
		"debito_mai": ["Domani, domani. Te lo giuro su Ernesto. Che è vecchio, ma regge.", "Lo sai che sono buona per pagare. Dammi un po' di tempo, su."],
		"debito_rata": ["Intanto prendi {soldi}. Il resto appena Ernesto molla la pensione.", "Ecco {soldi}. Non è tutto, ma è qualcosa, va bene?"],
		"debito_saldo": ["Ecco i {soldi}. Così siamo pari e io dormo tranquilla.", "Tieni, {soldi}. Non ti devo più niente, Madonna che sollievo."],
		"debito_scusa": ["Lo so, lo so. Arrivano, giuro. È un mese storto.", "Madonna santa, non me lo ricordare. La settimana prossima, parola."],
		"debito_sollecito": ["{chi}, ci sono ancora quei {soldi}, sai.", "Senti, {chi}: i {soldi}. Non per fare la Rosa, ma quando?"],
		"debito_sollecito_perso": ["{chi}, i miei {soldi} li aspetto ancora. Non sono mica scema.", "Sempre quei {soldi}, {chi}. Me li ricordo come le date dei compleanni."],
		"debito_sollecito_tu": ["Allora, quei {soldi}? Non per dire, eh.", "Mi devi {soldi}, te lo ricordo con affetto. Ma te lo ricordo."],
		"fretta_ancora": ["Ancora? Te l'ho detto: {motivo}. Su, svelto!"],
		"fretta_basta": ["Madonna santa, lasciami andare! {motivo}!"],
		"interesse_ama": ["Oh, {tema}! Siediti, che di questo ne parlo volentieri.", "{tema}? Madonna, finalmente un discorso come si deve."],
		"prestito_chiedi": ["{chi}, non è che mi presti {soldi}? Te li ridò presto, giuro.", "Senti, {chi}: sono a secco. Mi allunghi {soldi}? Non dirlo a Ernesto."],
		"prestito_no": ["No, guarda, non posso. Ernesto conta i soldi due volte.", "Mi spiace, stavolta no. Ho già i conti che piangono."],
		"prestito_si": ["Tieni, {soldi}. Ma me li ridai, eh, te lo dico io.", "Va bene, {soldi}. E non farmelo ricordare due volte."],
		"regalo_grazie": ["Oh, che pensiero! {oggetto} mi fa proprio comodo, grazie."],
		"regalo_no": ["No, grazie, tienilo tu {oggetto}. In casa non ho più posto."],
		"regalo_suo": ["Madonna santa, ma questo è mio! {oggetto}… L'ho cercato dappertutto!", "Ecco dov'era! {oggetto}. Grazie, che pensavo l'avesse preso Ernesto."],
		"regalo_tiepido": ["Ah. Grazie, eh. {oggetto}… lo metto da qualche parte.", "Oh. {oggetto}. Non so cosa farmene, ma il pensiero conta."],
		"soglia_chiede": ["Ehi, dove vai? Di sopra è casa mia, su.", "Alt! Dove credi di andare? Lì sopra ci abito io."],
		"soglia_chiede_dura": ["Giù da lì, subito! Cosa vai a fare in casa mia?", "Fermo! Madonna santa, non un passo di più!"],
		"soglia_occhiata": ["Un'occhiata la dai qui sotto. Di sopra ci sono i miei panni.", "Su non c'è niente da vedere, te lo dico io. Resta giù."],
		"soglia_permesso": ["Va bene, un momento solo. E non toccarmi niente, eh.", "Se proprio devi. Ma svelto, e le mani in tasca."],
		"soglia_rifiuta": ["No, di sopra non sale nessuno. Neanche la Rosa.", "Neanche per idea. Quello che ti serve è qui sotto."],
		"soglia_scusa": ["Ecco, bravo. Di sopra non c'è niente per te.", "Va bene, capita. Ma su non si sale, su."],
		"soglia_sfida": ["Non sono affari miei? È casa mia! Prova a salire e chiamo Ernesto.", "Bella questa! Un gradino ancora e vedi il mattarello."],
		"insulto_pesante_mena": ["Madonna santa! Vieni qui, che il mattarello ce l'ho in mano!", "A me? Adesso ti do una lezione che tua madre non ti ha dato!"],
		"soglia_scusa_creduta": ["Ah, il bagno! È di là, caro. In fondo.", "Ah, va bene. Capita, capita."],
		"soglia_scusa_smascherata": ["Sì, sì, raccontala a un altro. Giù.", "Credi che sia nata ieri? Scendi."],
		"soglia_ignorata": ["Ehi! Dico a te! Giù subito!", "Non fare il sordo! Ernesto!"],
		"rissa_trattenuta": ["Ringrazia che c'è l'appuntato.", "Non finisce qui. Te lo dico io."],
		"stanza_basta": ["Ti ho avvisato. Questa me la lego al dito.", "Fuori! E qui dentro non ti voglio vedere mai più!"],
		"fuoriposto_scusa": ["Va bene, su. Ma adesso vai, che ho da fare.", "Scuse prese. E fila, su."],
		"fuoriposto_creduta": ["Ah, ecco. Può capitare. Però qui non ci stare, su.", "Va bene, ti credo. Ma vai, che se ti vede Ernesto..."],
		"fuoriposto_smascherata": ["Madonna santa, che fantasia. Fuori, su.", "Mio figlio non parla, e mente meglio di te. Via!"],
		"fuoriposto_cercavi_me": ["Me? Potevi dare una voce, su. Che c'è?", "Eccomi. Ho le mani nella pasta, quindi fai presto."],
		"fuoriposto_resta": ["Va bene, resta un momento. Già che ci sei, non toccare niente.", "Su, un minuto. Ma stai fermo lì."],
		"fuoriposto_no": ["No, su. Non è momento. Vai.", "Eh no. Ho già abbastanza gente tra i piedi."],
		"fuoriposto_sfida": ["Dove ti pare? Ma senti che roba! Fuori, su!", "Io ho cresciuto maiali più educati. Via di qua!"],
		"fuoriposto_ignorata": ["Oh! Ti ho fatto una domanda, su!", "Madonna santa, neanche risponde! Ehi!"],
		"stanza_chiede": ["Cosa cerchi lì dentro?", "Si può sapere cosa ci fai in {stanza}? Madonna santa."],
		"stanza_di_la_no": ["Di là no, su. Resta qui.", "No no, di là è tutto in disordine. Torna di qua."],
		"stanza_fuori": ["Adesso basta. Fuori da casa mia, su.", "Esci. Subito, Madonna santa."],
		"stanza_proibita": ["Lì no! Lì non ci entra nessuno! Fuori!", "Chi ti ha detto di entrare lì? Via, via!"],
		# l'allarme di paese (scheda 26): grida, domande e risposte
		"allarme_fuga": ["Madonna santa! {colpevole} ha un'arma! Michele, in casa!", "È {colpevole}! Scappate! Dentro tutti!"],
		"allarme_fuga_boh": ["Sparano! Madonna santa! I bambini dentro!", "Hanno sparato! In casa, e chiudete a chiave!"],
		"allarme_avverto": ["È stato {colpevole}! Vado io da {autorita}!", "Corro a chiamare {autorita}! È stato {colpevole}!"],
		"allarme_affronto": ["{colpevole}! Fermo! Qui ci sono dei bambini!", "Basta, {colpevole}! Vergogna!"],
		"allarme_vado": ["Uno sparo. Vado a vedere, e guai a chi trovo.", "Hanno sparato! Vado io a vedere."],
		"allarme_guardo": ["Madonna santa, cos'è stato?", "Avete sentito? Dov'è Michele?"],
		"allarme_colto": ["<<È stato lei|Sei stato tu>>! Con l'arma in mano! Madonna santa!", "{colpevole}! Con l'arma ancora in mano! È stato {colpevole}!"],
		"allarme_chiede_teso": ["Fermo lì. Cos'era quello sparo? E quell'arma?", "<<Metta|Metti>> giù quella roba. <<Ha sparato lei|Hai sparato tu>>?"],
		"allarme_chiede_calmo": ["<<Ha|Hai>> sentito? Hanno sparato! <<Ha|Hai>> visto chi è stato?", "<<Era|Eri>> qui? Cos'è successo? <<Ha|Hai>> visto mio figlio?"],
		"allarme_chiama": ["Ehi! <<Lei|Tu>>! <<Si fermi|Fermati>>!", "<<Aspetti|Aspetta>>! Devo <<chiederle|chiederti>> una cosa!"],
		"allarme_perche": ["<<L'ho vista|Ti ho visto>>! Perché <<l'ha|l'hai>> fatto? <<Parli|Parla>>, che qui ci sono dei bambini!", "<<Fermo|Fermo>> lì! <<Mi dica|Dimmi>> perché, prima che mi metta a gridare."],
		"porta_aprite": ["Aprite! Chi c'è là dentro? Aprite subito!", "Aprite questa porta! Madonna santa, rispondete!"],
		"allarme_niente": ["Nessuno. Eppure hanno sparato, Madonna santa.", "Niente. Ma io le orecchie le ho."],
		"allarme_scagiona": ["Dice che non è stato lui! Cercate in giro!", "Lui non c'entra! Quello che spara è ancora in giro, state attenti!"],
		"allarme_denuncia": ["{autorita}! Presto: è stato {colpevole}! L'ho visto io!", "{autorita}, corra! {colpevole}! Ha un'arma!"],
		"allarme_denuncia_boh": ["{autorita}! Hanno sparato in paese! Non so chi!", "{autorita}, presto! Uno sparo, e ci sono i bambini in giro!"],
		"allarme_creduto": ["Va bene, <<le|ti>> credo. Ma <<stia|sta'>> attento.", "<<Le|Ti>> credo. Io vado a cercare Michele."],
		"allarme_non_creduto_teso": ["Con quell'arma in mano? Non sono nata ieri. <<È stato lei|Sei stato tu>>!", "A una madre non si mente. <<È stato lei|Sei stato tu>>!"],
		"allarme_non_creduto": ["Sarà. Ma non mi <<convince|convinci>>.", "Mh. Vedremo cosa dice l'appuntato."],
		"allarme_confessa": ["<<Lei|Tu>>...! Madonna santa! Aiuto!", "<<È stato lei|Sei stato tu>>! Aiuto! Gente!"],
		"allarme_zittito": ["Io non ho visto niente. Niente. Ho un figlio.", "Va bene. Sto zitta. Ma <<stia|sta'>> lontano da casa mia."],
		"allarme_minaccia_fallita": ["Non <<mi fa|mi fai>> paura. Lo saprà tutto il paese, Madonna santa!", "<<Minaccia|Minacci>> una madre? Adesso lo dico a tutti!"],
	}

extends RefCounted
## Le battute in più di Ernesto (si aggiungono a tools/voci/ernesto.gd).
## Si rigenera con tools/build_voices.gd; sintassi delle chiavi in tools/voci/_base.gd.


static func lines() -> Dictionary:
	return {
		# minacce, calma e accuse (PressTalk)
		"accusa_basta": ["Adesso chiudo la galleria. Da me non esce più una parola."],
		"accusa_nega": ["Io? Alla mia età ho altro da fare. <<Cerchi|Cerca>> da un'altra parte, neh."],
		"accusa_offeso": ["Cinquant'anni sotto terra senza prendere un chiodo che non fosse mio. E <<viene lei|vieni tu>> a dirmi certe cose?"],
		"accusa_offeso@nemico": ["Da <<lei|te>> non accetto lezioni. Neanche una, boja."],
		"calma_bene": ["Mh. Sbollito. Come il ferro nell'acqua del secchio."],
		"calma_male": ["Calmo? Ho ancora il sangue in testa. <<Giri|Gira>> al largo, che è meglio."],
		"calma_niente": ["Sono fermo come un sasso. È <<lei che si agita|tu che ti agiti>>."],
		"minaccia_fredda": ["A me certe cose non si dicono. Fuori, e che non <<la|ti>> riveda vicino a casa mia."],
		"minaccia_paura": ["Va bene... va bene. Non ho visto niente. Sono un vecchio, neh."],
		"minaccia_sfida": ["<<Venga|Vieni>> avanti. Sono vecchio, non morto."],
		# domande sugli altri e sui posti (AskAbout)
		"chiedi_rifiuto": ["Degli altri parlino gli altri. Io no."],
		"chiedi_dove_boh": ["{chi}? Mah. Il paese è piccolo, ma non lo giro col naso per terra."],
		"chiedi_dove_casa": ["{chi}? Chiuso in casa con la stufa accesa. Furbo, con questo freddo."],
		"chiedi_dove_posto": ["{chi}? {luogo}. Lo si trova sempre lì, come il muschio dalla parte del nord."],
		"chiedi_dove_qui": ["{chi}? Ce l'<<ha|hai>> davanti al naso."],
		"chiedi_dove_rancore": ["Dove sta quello lì non lo voglio sapere. Meno lo vedo, meglio dormo."],
		"chiedi_dove_tace": ["<<Metta|Metti>> via quella roba, e poi ne parliamo. Forse."],
		"chiedi_legame_amico": ["{chi}? Abbiamo diviso il pane quando il pane era poco. Basta questo."],
		"chiedi_legame_coppia": ["{chi} e io, sì. Ci teniamo su come due travi messe a capanna."],
		"chiedi_legame_cotta": ["{chi}? Mh. Quando passa, sbaglio il colpo di scalpello. Ma questo resta tra noi."],
		"chiedi_legame_ex": ["{chi}? Era una volta. La vena è finita, e la galleria si chiude."],
		"chiedi_legame_famiglia": [
			"{chi}? È {ruolo}. Il resto sono cose di casa, neh.",
			"{chi}? {ruolo}. Ci tengo, a modo mio. Che è un modo storto, ma regge.",
		],
		"chiedi_legame_niente": ["{chi}? Buongiorno e buonasera. Di più non serve."],
		"chiedi_legame_rancore": ["Con {chi} ho chiuso. {motivo}, e la roccia tiene il segno."],
		"chiedi_legame_rivale": ["{chi}? Due galli nello stesso pollaio. Uno è di troppo."],
		"chiedi_legame_tace": ["{chi}? Quella è una galleria chiusa. Non ci si scende."],
		"chiedi_posto_chi": ["{luogo}? C'è {chi}, adesso. Se <<le|ti>> basta."],
		"chiedi_posto_chiuso": ["{luogo}? Porta chiusa fino alle {apre}. <<Si metta|Mettiti>> il cuore in pace."],
		"chiedi_posto_cosa": [
			"{luogo}? {cosa} Io ci passo e tiro dritto.",
			"{luogo}? {cosa} Altro non so dire, neh.",
		],
		"chiedi_posto_cosa@su=bosco": [
			"Il bosco? Legna buona e funghi, per chi li conosce. Di notte... di notte no, neh.",
			"Castagni giù, larici su. Il faggio per la stufa lo prendo lì. Prima che faccia buio, sempre.",
		],
		"chiedi_posto_cosa@su=cascina": [
			"La cascina? Stalla e fieno. Le mucche non fanno domande: è il posto più tranquillo del paese.",
			"{luogo}? Odore di letame e di latte. Odore onesto.",
		],
		"chiedi_posto_cosa@su=chiesa": [
			"La chiesa? Il tetto adesso tiene. Ci vuole fede. E qualche tegola nuova, neh.",
			"{luogo}? Mi siedo in fondo, vicino alla porta. E la campana... quella suona quando vuole lei. Non <<chieda|chiedere>>.",
		],
		"chiedi_posto_cosa@su=fermata": [
			"La corriera passa quando passa. Io non la prendo da vent'anni: cosa ci vado a fare, giù?",
			"{luogo}? Un palo, una panca e il vento. Chi aspetta lì ha fretta di andarsene.",
		],
		"chiedi_posto_cosa@su=miniera": [
			"Ci ho lasciato trent'anni e le ginocchia. Adesso è chiusa. E chiusa resta, neh.",
			"{luogo}? Talco e gallerie che vengono giù. <<Non ci salga|Non salirci>>: non c'è niente da vedere.",
		],
		"chiedi_posto_cosa@su=municipio": [
			"Il municipio? Il sindaco ci fa le sue carte. Io le carte le lascio a chi ha tempo di guardarle.",
			"{luogo}? Di là c'è la scuola. Quando sento i bambini dalla finestra mi viene il buonumore. Poco, ma viene.",
		],
		"chiedi_posto_cosa@su=negozio": [
			"Dalla Pina? Pane, toma e il conto. Lei segna, io pago. Così si fa.",
			"{luogo}? Lì si compra e si viene contati. La Pina conta anche i passi, neh.",
		],
		"chiedi_posto_cosa@su=osteria": [
			"{luogo}? Il mio tavolo è quello vicino alla stufa. Che nessuno ci si sieda.",
			"Ci vado per il vino e resto per le carte. Le chiacchiere le sopporto, neh.",
		],
		"chiedi_posto_cosa@su=pascolo": [
			"Erba e campanacci. Le bestie lassù stanno meglio di noi quaggiù.",
			"{luogo}? Il vento lì non si ferma mai. Pulisce la testa, neh.",
		],
		"chiedi_posto_cosa@su=piazzetta": [
			"La fontana dà acqua buona da cent'anni. Più costante della gente.",
			"{luogo}? Panchina, fontana, e tutti che guardano chi passa. Io guardo il campanile.",
		],
		"chiedi_posto_lavoro": [
			"{luogo}? Lì faccio {mestiere}. Lavoro di mani, non di chiacchiere.",
			"{luogo}? È dove faccio {mestiere}. Ci vuole schiena, neh.",
		],
		"chiedi_posto_mio": ["Casa mia. Muri spessi e porta chiusa. Basta sapere questo."],
		"chiedi_posto_niente": ["{luogo}? Mah. Né caldo né freddo."],
		"chiedi_posto_nonpiace": ["{luogo}? Non mi ci trovo. Come un sasso nella scarpa."],
		"chiedi_posto_paura": ["{luogo}? Ci sono posti che ti guardano. Quello è uno, neh."],
		"chiedi_posto_piace": ["{luogo}? Lì le mani stanno bene e la testa tace. Cosa voglio di più."],
		"chiedi_posto_vado": ["{luogo}? Alle {ora} ci devo essere: {impegno}. Puntuale come la sirena del turno."],
		"chiedi_segreto_scappa": [
			"Io non <<le|ti>> ho detto niente, neh. Però {voce}. Ecco. Già dimenticato.",
			"Questa non l'<<ha|hai>> sentita da me: {voce}. Boja, oggi ho la lingua lunga come una donnola.",
		],
		"chiedi_vero_altro": [
			"{chi}? No. È stato {altro}. Ce l'avevo davanti come <<ho lei|ho te>> adesso.",
			"Non {chi}: {altro}. Ho gli occhi vecchi, ma buoni.",
		],
		"chiedi_vero_ammette": ["Sì. È così. Non mi piace, ma è così."],
		"chiedi_vero_boh": ["Prima volta che lo sento. E ne ho sentite, neh."],
		"chiedi_vero_bugia": ["Falsa come una moneta di latta. Chi la racconta?"],
		"chiedi_vero_da_te": [
			"L'ho sentito da <<lei|te>>, e basta. Non ne so di più.",
			"Me l'<<ha|hai>> raccontato <<lei|tu>>, neh. Non <<mi rivenda|rivendermi>> la legna che mi <<ha|hai>> già portato.",
		],
		"chiedi_vero_difende": ["Conosco {chi} da una vita. Non è vero, e basta."],
		"chiedi_vero_nega": ["Io? Ma se esco di casa solo per la legna. Chi le inventa, queste?"],
		"chiedi_vero_pulce": ["Mai sentita. Però adesso mi resta qui, come una scheggia."],
		"chiedi_vero_sentito": ["Me l'ha detto {fonte}. Io ci metto la mano, ma non sul fuoco."],
		"chiedi_vero_tace": ["Non ho visto, non ho sentito. Io intaglio, neh."],
		"chiedi_vero_visto": ["Vero. Ero lì. Ho visto con questi occhi, che vedono ancora bene anche al buio."],
		"chiedi_vero_visto_altrove": [
			"È vero, ma non dove dicono. Era {luogo}. L'ho visto io.",
			"Sì, sì. Però {luogo}, non lì. La gente sposta le cose come il torrente sposta i sassi.",
		],
		# il nome (NameTalk, Acquaintance)
		"chiedi_nome_dopo": ["Va bene, adesso che <<ha|hai>> trovato la lingua: il nome?"],
		"chiedi_nome_sentito": ["Mh. <<Lei|Tu>>, {sentito}. Ne parlano all'osteria. Ho indovinato?"],
		"presentazione": ["{nome}. Caposquadra a Santa Barbara, una volta. Adesso intaglio."],
		"presentazione_no": ["Chi sono io? Uno del paese. Basta e avanza."],
		"nome_affari": ["Va bene. Ma chi qui non dice il nome ha qualcosa da nascondere. Lo dico e basta."],
		"nome_ancora_altro": ["{tuo_nome}? Adesso? <<Lei cambia|Tu cambi>> nome come la nebbia cambia forma."],
		"nome_cambiato": ["Allora mi <<ha|hai>> mentito. Bene. Me lo metto qui, in testa, dove non si cancella."],
		"nome_confermato": ["Mh. Allora in giro hanno sentito storto. Capita, con questo vento."],
		"nome_confermato_no": ["Sì, sì. E la miniera è ancora aperta."],
		"nome_diverso_subito": ["{tuo_nome}? Strano. All'osteria <<la|ti>> chiamano {sentito}. Uno dei due racconta balle, neh."],
		"nome_dubbio": ["Un momento. Da <<lei|te>> ho sentito {tuo_nome}, dagli altri {sentito}. Un nome solo, per favore. Quale?"],
		"nome_gia_preso": ["{tuo_nome}? Qui {tuo_nome} c'è già, e non ha la <<sua|tua>> faccia. Il nome vero."],
		"nome_non_capito": ["Il nome. Una parola. Non la storia della <<sua|tua>> vita."],
		"nome_ricevuto_sentito": ["Ah, {tuo_nome}. Me l'avevano detto. Allora è vero."],
		"nome_rifiuto": ["Senza nome, come i sassi. Va bene: <<la chiamerò|ti chiamerò>> forestiero."],
		"nome_soprannome_no": ["Soprannome? Ne ho conosciuti, di soprannomi. Quello non lo è."],
		"nome_soprannome_si": ["Va bene. A me in galleria dicevano il Mulo. Ognuno ha il suo."],
		"nome_volgare": ["Mh. Spiritoso. Adesso il nome vero, che ho le ginocchia stanche."],
		"scritto_non_conosci": ["E chi è questo? <<Lei|Tu>> qui non <<conosce|conosci>> nessuno con quel nome."],
		# come va, cosa fai, congedo (scelte di base)
		"come_va": ["Le ginocchia scricchiolano, la testa no. Si va avanti."],
		"come_va@nemico": ["Meglio, prima che <<arrivasse lei|arrivassi tu>>."],
		"come_va@notte": ["Di notte? Le ossa fanno male e il sonno non viene. Come sempre."],
		"come_va@casa": ["In casa mia si sta bene. Stufa, legno e silenzio. Finché dura."],
		"cosa_fai": [
			"Lavoro. Le mani ferme fanno pensieri storti.",
			"{sto}. E <<lei|tu>>, invece, niente, mi pare.",
		],
		"congedo": ["Vado, che il legno non si intaglia da solo."],
		"congedo@nemico": ["E non <<torni|tornare>> presto, neh."],
		"congedo@bassa": ["Cerea. Oggi è meglio che resto solo."],
		"congedo@notte": ["A letto, neh. Di notte in giro ci sono i gufi. E peggio."],
		"congedo@fuori": ["Cerea. Io faccio il mio giro, <<lei|tu>> il <<suo|tuo>>."],
		"niente_voci": [
			"Io sto col legno, non con le chiacchiere. Non so niente.",
			"Voci? Il vento tra i larici. Altre non ne sento.",
		],
		"ripetuto": [
			"<<Me l'ha|Me l'hai>> già chiesto. Rispondo una volta sola, come la montagna.",
			"Sempre la stessa domanda. Come la goccia sulla roccia.",
		],
		"occupato": [
			"Adesso no. Ho le mani occupate, neh.",
			"Dopo. Sto facendo una cosa, e la faccio bene.",
		],
		"voce": [
			"Rosa dice che {voce}. Rosa dice tante cose, neh.",
			"All'osteria si racconta che {voce}. <<La prenda|Prendila>> con le pinze.",
		],
		"voce_a_me": [
			"A me? {persona}? Boja. E io non mi sono accorto di niente. Adesso ci sto attento.",
			"{persona}, eh? A me. Sto diventando vecchio davvero, se non me ne accorgo.",
		],
		"voce_da_te": [
			"Questa me l'<<ha|hai>> già raccontata <<lei|tu>>. Raccontarla due volte non la fa diventare più vera.",
			"Sempre la stessa storia su {persona}, e sempre da <<lei|te>>. Ne so quanto prima, neh.",
		],
		"voce_gia_nota": ["Vecchia. La sapevo da una settimana."],
		"opinione_rifiuto": ["Della gente non si parla alle spalle. Davanti, semmai."],
		"opinione_se_stesso": ["Io? Uno che ha visto più buio che sole. E sta bene così."],
		# opinioni sugli altri
		"opinione@su=aldo": [
			"Il sindaco? Uno che sa fare i conti. Con lui ci si capisce.",
			"{persona} parla come un timbro. Ma il paese sta in piedi, e un po' è merito suo.",
		],
		"opinione@su=aldo+": ["{persona} è uno di parola. Raro, per uno che fa il sindaco."],
		"opinione@su=aldo-": ["{persona}? Cavaliere di cosa, non si sa. Si dà troppe arie, neh."],
		"opinione@su=bill": [
			"{persona}? Gira il paese come un cane senza padrone. Mi fa pena, e un po' rabbia.",
			"Quello chiede sempre un euro. Io gli do una fetta di pane. Così sappiamo tutti e due cosa ci compra.",
		],
		"opinione@su=bill+": ["Sotto quella barba c'è uno che ha preso troppe botte. Lasciatelo in pace."],
		"opinione@su=bill-": ["{persona}? Mani in tasca e lingua lunga. Lavorare, mai."],
		"opinione@su=chiara": [
			"La maestra? Insegna ai bambini a leggere. È un lavoro importante. Importante, neh.",
			"{persona} ha pazienza. Con dieci bambini ce ne vuole più che con la dinamite.",
		],
		"opinione@su=chiara+": ["{persona} tiene in piedi la scuola. Senza scuola un paese muore."],
		"opinione@su=chiara-": ["{persona}? Sempre col telefono in mano, in piazza, anche di notte. Cosa ci guarda, boh."],
		"opinione@su=cuccurullo": [
			"L'appuntato? Parla come nei film. Qui non c'è niente da sorvegliare, ma lui sorveglia.",
			"{persona} fa il suo mestiere. Basta che lo faccia lontano da casa mia.",
		],
		"opinione@su=cuccurullo+": ["{persona} è un bravo figlio. Telefona alla mamma tutte le sere."],
		"opinione@su=cuccurullo-": ["{persona} ficca il naso dappertutto. Prima o poi se lo pizzica, il naso."],
		"opinione@su=ettore": [
			"Il dottore mi ha detto di non bere. Io gli ho detto di non giocare a carte. Siamo pari.",
			"{persona} parla latino per farsi capire meno. Ma le ossa le rimette a posto.",
		],
		"opinione@su=ettore+": ["Il dottore mi ha sistemato un ginocchio. Uno solo, ma è già qualcosa."],
		"opinione@su=ettore-": ["{persona} vince troppo spesso, il giovedì. Troppo, neh."],
		"opinione@su=gigi": [
			"{persona}? Mi capisce senza parlare. Uno sguardo e il bicchiere è già pieno.",
			"Le sue barzellette fanno piangere. Ma è uno che si fa voler bene.",
		],
		"opinione@su=gigi+": ["{persona} è una brava persona. Ride per non piangere, come tutti qui."],
		"opinione@su=gigi-": ["{persona} il giovedì perde a carte come un bocia. Prima o poi si gioca l'osteria."],
		"opinione@su=ines": [
			"{persona}? Mia moglie. La sera mi legge il giornale, che i miei occhiali sono rotti. Da anni, neh.",
			"{persona} ha paura del buio. Io no. Così ci dividiamo la notte.",
		],
		"opinione@su=ines+": ["{persona} è la cosa migliore che mi sia capitata. Dopo la miniera. No: prima."],
		"opinione@su=ines-": ["{persona} mi guarda storto, ultimamente. Fa domande. Mah."],
		"opinione@su=michele": [
			"Mio figlio. Parla poco. Ha preso da me.",
			"{persona} mi guarda come se sapesse qualcosa. Ha undici anni. Cosa vuole che sappia.",
		],
		"opinione@su=michele+": ["{persona} ha la testa buona. Andrà a scuola in città e imparerà tutto quello che io non ho imparato."],
		"opinione@su=michele-": ["{persona} non dice una parola. A volte mi fa paura, quel silenzio."],
		"opinione@su=nino": [
			"Il bocia della Pina? Marcia dietro l'appuntato come un soldatino. Fa ridere.",
			"{persona} corre dappertutto. Ha più energia di una mina.",
		],
		"opinione@su=nino+": ["{persona} è un bravo bocia. Una volta gli ho intagliato un cavallo."],
		"opinione@su=nino-": ["{persona} sta sempre attaccato alla finestra dell'osteria. Orecchie lunghe, per uno così piccolo."],
		"opinione@su=pina": [
			"La Pina segna tutto sul quaderno. Anche i centesimi. Anche i miei.",
			"{persona} non regala niente, ma non ruba niente. Si sa dove si sta.",
		],
		"opinione@su=pina+": ["{persona} tira avanti il negozio da sola. Testa dura, come la roccia buona."],
		"opinione@su=pina-": ["{persona} il conto lo fa sempre un po' più alto. Io conto sulle dita, ma conto giusto, neh."],
		"opinione@su=toni": [
			"Tóni? Un vecchio orso come me. Ci si capisce a grugniti.",
			"{persona} ha i suoi proverbi e le sue bestie. Lassù sta bene, lontano dalla gente.",
		],
		"opinione@su=toni+": ["Con {persona} si beve bene. E paga sempre, neh."],
		"opinione@su=toni-": ["{persona} vede il Lungo dappertutto. Anche dentro una lanterna."],
		# commenti ai fatti (scheda 19 P3)
		"commento_bravata": [
			"Ragazzate. Ai miei tempi si facevano di peggio, e si prendeva lo scappellotto.",
			"Mah. Testa calda. Passerà, come il vino nuovo.",
		],
		"commento_buona_azione": [
			"Bene. C'è ancora qualcuno per bene, allora.",
			"Questa è roba fatta come si deve. Mi piace, neh.",
		],
		"commento_furto": [
			"Chi ruba in un paese di quindici anime è stupido o disperato. Magari tutti e due.",
			"Boja. Una volta si lasciava la porta aperta. Adesso tocca il catenaccio.",
		],
		"commento_grave": [
			"Boja fauss. Queste cose non si aggiustano con la colla.",
			"...Ci sono cose che la montagna non perdona. E io neanche.",
		],
		"commento_stramberia": [
			"Mah. Ognuno ha le sue fisime. Io parlo col legno, cosa devo dire.",
			"Strano. Ma qui di strano ce n'è tanto. Uno in più non fa differenza.",
		],
		"commento_violenza": [
			"Le mani servono a lavorare, non a quello. Vergogna.",
			"In miniera chi alzava le mani finiva fuori dal turno. Qui niente, boja.",
		],
		# commercio (TradeTalk): Ernesto baratta
		"commercio_baratto": [
			"{baratto} per {oggetto}? Poco. <<Ci metta|Mettici>> anche {resto}, e ci diamo la mano.",
			"Mh. {baratto} va bene, ma non basta. Ancora {resto}, e affare fatto.",
		],
		"commercio_basta": [
			"Lasciamo stare. Contrattare con <<lei|te>> è come scavare il granito col cucchiaio.",
			"Basta così. Ho legno da finire, neh.",
		],
		"commercio_controfferta": [
			"{prezzo}. Né uno di più né uno di meno.",
			"Facciamo {prezzo}, e ci beviamo sopra. Ognuno il suo bicchiere, neh.",
		],
		"commercio_cosa": [
			"Cosa <<vuole|vuoi>>, di preciso? Io nel pensiero non ci leggo.",
			"Eh? <<Si spieghi|Spiegati>>. Cosa si compra, cosa si vende?",
		],
		"commercio_fatto": [
			"Fatto. Una stretta di mano vale più di una carta, neh.",
			"Affare fatto. Indietro non si torna.",
		],
		"commercio_fatto_resto": [
			"Fatto. Ecco il resto: {resto}. <<Li conti|Contali>> pure, io mi fido.",
			"Bene. {resto} di resto. Contati sulle dita, che non sbagliano mai.",
		],
		"commercio_lascia": [
			"Va bene. Il legno aspetta, e io anche.",
			"Come <<crede|credi>>. Non corro dietro a nessuno.",
		],
		"commercio_mio": [
			"{oggetto}? Ma è roba mia! E me ((lo|la)) <<vuole|vuoi>> vendere? Boja, che faccia.",
			"Vendermi {oggetto}? Quell((o|a)) è ((mio|mia)), neh. ((Lo|La)) riconosco a occhi chiusi.",
		],
		"commercio_mostra": [
			"Fuori la roba. Vediamo cosa <<ha|hai>> in tasca.",
			"Sentiamo. Se è roba buona, si baratta.",
		],
		"commercio_niente": [
			"Oggi niente. Le capre di legno non sono ancora finite.",
			"Non ho niente da dare via. <<Ripassi|Ripassa>> quando ho intagliato qualcosa.",
		],
		"commercio_no_soldi": [
			"Con quei soldi lì non ci <<compra|compri>> neanche un chiodo.",
			"Tasche leggere, neh. Si torna quando sono piene.",
		],
		"commercio_non_compra": [
			"E cosa me ne faccio, io? Ci accendo la stufa?",
			"No. Ho già tutto quello che mi serve, e anche un po' di più.",
		],
		"commercio_non_vende": [
			"Quello no. Certe cose non hanno prezzo.",
			"Non è in vendita. Fine del discorso, neh.",
		],
		"commercio_offesa": [
			"{offerta}? Boja. Il prezzo è {prezzo}, e <<ringrazi|ringrazia>>.",
			"{offerta}? Per quella cifra non <<le|ti>> do neanche la segatura. {prezzo}.",
		],
		"commercio_offre": [
			"Per {oggetto} <<le|ti>> do {prezzo}. È il prezzo giusto.",
			"{prezzo}, per {oggetto}. Non tiro sul prezzo: o così o niente, neh.",
		],
		"commercio_posto": [
			"E dove <<la mette|la metti>>? <<Ha|Hai>> addosso più roba di una gerla.",
			"Non <<le|ti>> sta più niente addosso. Prima <<faccia|fai>> spazio.",
		],
		"commercio_prezzo": [
			"{oggetto}? {prezzo}. E non si tratta.",
			"Per <<lei|te>>, {oggetto} costa {prezzo}. A un altro lo farei di più.",
		],
		"commercio_prezzo@amico": ["{oggetto}? A <<lei|te>> {prezzo}, e non lo dica a nessuno, neh."],
		"commercio_rifiuta": [
			"Con <<lei|te>> niente affari. Né oggi né domani.",
			"No. Io faccio affari con chi mi guarda negli occhi.",
		],
		"commercio_rubato": [
			"Quella è roba di {padrone}. Roba rubata non la compro. <<La riporti|Riportala>>.",
			"Di {padrone}, questa. La riconosco. <<Gliela renda|Rendigliela>>, prima che lo venga a sapere.",
		],
		"commercio_senza_soldi": [
			"Mi farebbe gola, ma ho le tasche vuote. Facciamo un baratto?",
			"Soldi adesso non ne ho. Legna sì, se <<vuole|vuoi>>.",
		],
		"commercio_vetrina": [
			"Ecco. Capre, gufi e un camoscio. Tutto legno di qui.",
			"<<Guardi|Guarda>>, ma con gli occhi. Le mani in tasca, neh.",
		],
		# cortile, porta, intrusi (YardRules, VisitRules)
		"cortile_basta": ["Fuori! O chiamo gente, e la gente qui ha i bastoni."],
		"cortile_chiede": ["Ehi! <<Ha|Hai>> perso qualcosa in mezzo alla mia legna?"],
		"cortile_saluto": ["Ah, <<è lei|sei tu>>. Mi <<trova|trovi>> con le mani sporche. <<Dica|Dimmi>>."],
		"cortile_via": ["Su, fuori dal cortile. Qui non è passaggio, neh."],
		"porta_chiede": ["Mh? Chi bussa? Se è per la legna, è finita."],
		"porta_entra": ["Avanti. E <<chiuda|chiudi>> la porta, che il freddo entra da solo."],
		"porta_ostile": ["<<Se ne vada|Vattene>>! Questa porta per <<lei|te>> resta chiusa!"],
		"porta_rancore": ["Con <<lei|te>>? Dopo che {motivo}? La porta resta chiusa."],
		"porta_rifiuta": ["Adesso no. Ho da fare. Un'altra volta."],
		"intruso_amico": ["Oh, <<lei|tu>>. Già dentro? <<Si accomodi, ma chiuda|Accomodati, ma chiudi>> la porta, che scappa il caldo."],
		# denunce e voci sul forestiero (Offense)
		"denuncia": [
			"{chi}! Quel forestiero lì è {etichetta}. {fatto}. Te lo dico io.",
			"{chi}, sta' attento a quello lì: è {etichetta}. {fatto}. Boja.",
		],
		"denuncia_crede": [
			"Lo sapevo, io. Al primo sguardo, neh.",
			"Boja. Allora stanotte la porta la chiudo col catenaccio.",
		],
		"denuncia_dubbio": [
			"Mah. Sarà. Il legno lo giudico quando è secco.",
			"Può darsi. La prossima volta lo guardo meglio.",
		],
		"denuncia_non_crede": [
			"Balle, {chi}. Ci ho parlato: è a posto.",
			"Ma va' là, {chi}. Tu vedi lupi dappertutto.",
		],
		# il regista (eventi)
		"evento_castagnata": ["Castagnata, stasera. Le castagne le ho raccolte io: chi non viene, non ne mangia più."],
		"evento_giro": ["Rosa, un giro per tutti. Paga il vecchio. Ma che non si dica in giro, neh."],
		"evento_lite": ["{chi}, vieni qui. Davanti a tutti, così nessuno dice che parlo alle spalle."],
		"evento_pace": ["Lascia andare, {chi} è fatto così. Legno storto, ma regge."],
		# favori e obiettivi (GoalTalk, GrudgeTalk)
		"favore_fallito": ["Ci ho provato. Non è venuta. Come un ceppo pieno di nodi."],
		"favore_no": ["Prima ci si conosce, poi si chiedono favori. In quest'ordine, neh."],
		"favore_perso": ["L'avevo tenuto da parte, e adesso non lo trovo più. Mi vergogno, neh."],
		"favore_pieno": ["Pronto è pronto. Ma <<lei non ha|tu non hai>> dove metterlo. <<Torni|Torna>> con le mani libere."],
		"favore_pronto": ["<<Tenga|Tieni>>. Fatto con calma, fatto bene."],
		"favore_rancore": ["Favori? Mi ricordo ancora che {motivo}. <<Chieda|Chiedi>> a un altro."],
		"favore_si": ["Mh. Si può fare. Non subito, ma si fa."],
		"favore_troppo": ["Ho più lavoro che ore, adesso. <<Ripassi|Ripassa>> tra qualche giorno."],
		"obiettivo_aiuto": ["Questo sì. È proprio quello che cercavo. Grazie. Me lo ricordo."],
		"obiettivo_aiuto_pagato": [
			"Ecco, proprio questo. <<Tenga|Tieni>>: {soldi}. Il lavoro si paga, sempre.",
			"Bene. {soldi}, e siamo pari. Io debiti non ne tengo, neh.",
		],
		"obiettivo_aiuto_pieno": ["Grazie, ma ho le braccia piene. <<Lo tenga|Tienilo>> ancora un po'."],
		"obiettivo_bloccato": ["Devo {obiettivo}, e sono fermo lì. Manca {oggetto}, e senza non si va avanti."],
		"obiettivo_fallito": ["Volevo {obiettivo}. Andata. Come una vena che finisce nel niente."],
		"obiettivo_manca": ["Ho una cosa in ballo: {obiettivo}. Ma prima mi tocca trovare {oggetto}. Un passo alla volta."],
		"scopo_vita": ["{scopo}. Ecco. Uno vive per una cosa, e la mia è questa."],
		"scopo_vita_no": ["Lo scopo? Svegliarmi domattina. Il resto viene."],
		# fine della conversazione (TalkEnd)
		"fine_bisogno": ["Mi tocca andare: {bisogno}. Alla mia età il corpo comanda."],
		"fine_impegno": ["Devo andare: {impegno}. Chi arrivava tardi trovava la gabbia già scesa, neh."],
		"fine_stanco": ["Per oggi ho parlato più che in un mese. Basta."],
		# corteggiamento (FlirtTalk)
		"flirt_arrossisce": ["Ma... ma <<senta|senti>>. Mi <<fa|fai>> diventare rosso come una brace."],
		"flirt_basta": ["Ho detto basta. Quando <<le|ti>> passa la febbre, si torna a parlare di legna."],
		"flirt_gelo": ["Le moine con me sono acqua sul granito: scivolano."],
		"flirt_gradito": ["Mh. Non dico di no. A settantaquattro anni non si butta via niente."],
		"flirt_imbarazzo": ["Ehm. Grazie. Che freddo che fa, oggi, neh?"],
		"flirt_impegnato": ["Per me c'è {chi}. Io non sono uno che cambia sentiero."],
		"flirt_ricambia": ["<<Lo sa|Lo sai>>? Anch'io. Una sera all'osteria, noi due. Ma zitti, neh."],
		"flirt_ride": ["Ah! Questa la racconto alle capre. Ridono anche loro."],
		"flirt_troppo": ["Piano, piano. Una scintilla va bene, l'incendio no."],
		# furti e roba d'altri (Offense)
		"furto_altrui_avvertimento": ["Ehi! Quella è di {padrone}. <<La rimetta|Rimettila>> dov'era, prima che mi arrabbi."],
		"furto_altrui_ostile": [
			"Ladro! Ho visto tutto: quella è roba di {padrone}!",
			"Al ladro! Ha preso la roba di {padrone}, boja!",
		],
		"furto_altrui_sospetto": [
			"Mh. Quella roba lì non è <<sua|tua>>. Io ho visto, neh.",
			"Ho gli occhi buoni, io. Anche da lontano.",
		],
		"roba_posa_mia": ["<<Rimetta|Rimetti>> giù {oggetto}, che è roba mia. Subito."],
		"roba_riporta": ["<<Torni|Torna>> indietro: {oggetto} non è roba <<sua|tua>>, è di {padrone}."],
		"roba_riporta_mia": [
			"Ehi! Dove <<va|vai>> con {oggetto}? È roba mia! Indietro!",
			"Boja! {oggetto} resta qui. <<Torni|Torna>> indietro, subito!",
		],
		"roba_tornata": ["Bene. E che non si ripeta, neh."],
		# fatti gravi (Offense)
		"grave_aggressivo": [
			"Assassino! Stammi lontano, che ho ancora la forza di spaccare un ceppo!",
			"Hai il coraggio di farti vedere? Dopo quello che hai fatto? Via, prima che ti metta le mani addosso!",
		],
		"grave_fuga": [
			"Aiuto! È lui! Scappate, boja!",
			"Via! Via di qui! Qualcuno chiami l'appuntato!",
		],
		"grave_terrore": [
			"N-non mi <<faccia|fare>> niente. Sono vecchio. Non ho visto niente, neh.",
			"Ho visto franare montagne e non ho mai tremato. Adesso tremo. Mi <<lasci|lascia>> andare.",
		],
		# oggetti pesanti o ingombranti (GrabRules)
		"ingombrante": [
			"In tasca? Boja. Quello si porta a braccia: <<tenga|tieni>> premuto E.",
			"Quella roba non sta in tasca, neh. Due mani, e tenere premuto E.",
		],
		"troppo_pesante": [
			"Boja, pesa come un vagone di talco. Non si alza.",
			"Questo non lo tira su neanche un mulo.",
		],
		# insulti e parolacce (CrudeTalk)
		"insulto_pesante_caccia": ["<<Ripeta|Ripeti>>, se <<ha|hai>> coraggio. No? Allora fuori dai piedi."],
		"insulto_pesante_ferito": ["Mh. Certe parole fanno più male di un sasso in testa. E io ne ho presi, di sassi."],
		"insulto_pesante_gelo": ["Bene. Da adesso per me <<lei è|sei>> aria. Cerea."],
		"parolaccia_basta": ["Basta parolacce. Me ne vado, che ho le orecchie stanche."],
		"parolaccia_niente": ["Mh. Detta bene, anche."],
		"parolaccia_offeso": ["Ehi. E con quella bocca ci <<mangia|mangi>>, anche?"],
		"parolaccia_ride": ["Ah! Così parlavano i miei uomini sotto terra. Mi sembra di tornare giovane."],
		# intenzioni (IntentTalk)
		"intento_chiede": ["Se <<trova|trovi>> {oggetto}, io ne avrei bisogno. Pago in legna, o in un bicchiere."],
		"intento_corte": ["Stasera alle {ora}, all'osteria, c'è un posto libero al mio tavolo. Per <<lei|te>>. Ecco."],
		"intento_gioca": [
			"Più tardi una briscola in piazza? Le carte le porto io.",
			"Dopo, in piazza, facciamo una partita. Chi perde offre, neh.",
		],
		"intento_grazie": ["Un momento. Grazie, che {motivo}. Non lo dico due volte, neh."],
		"intento_invito": ["Alle {ora} sono all'osteria. Se <<passa|passi>>, il primo bicchiere è mio."],
		"intento_maldicenza": ["<<Stia|Sta'>> attento a {chi}. Si dice che {voce}. Lo dico per <<lei|te>>."],
		"intento_pace": ["Tra noi è andata male. Ma la legna vecchia brucia meglio. Facciamo pace, neh."],
		"intento_ritrovo": ["Alle {ora} c'è la {cosa}. Ci va tutto il paese. <<Venga|Vieni>> anche <<lei|tu>>, che uno in più non guasta."],
		"intento_sfuriata": ["<<Lei|Tu>>. Non dimentico che {motivo}. Ce l'ho qui, come una scheggia sotto l'unghia."],
		"intento_sospetto": ["Da quando è sparita {cosa} ho un pensiero fisso. E il pensiero ha la <<sua|tua>> faccia."],
		"invito_no": ["Peccato. Berrò per due."],
		"invito_si": ["Bene. Il tavolo è quello vicino alla stufa."],
		"promessa_no": ["Va be'. Faccio da me, come sempre."],
		"promessa_si": ["Mh. Una promessa è una promessa. Me la segno qui, in testa."],
		"scuse_accettate": ["Va bene. Ma la prossima volta <<ci pensi|pensaci>> prima, neh."],
		"scuse_fredde": ["Scuse. Le parole sono leggere. Vediamo i fatti."],
		# bisogni
		"lamentela:bagno": [
			"Devo andare in un posto. Alla mia età certe cose non aspettano.",
			"Boja, la vescica. Un momento, che torno.",
		],
		"lamentela:divertimento": ["Le giornate sono lunghe come un inverno. Almeno una briscola, boja."],
		"lamentela:igiene": ["Ho addosso la polvere di una settimana. Ci vuole acqua calda e sapone di quello forte."],
		"lamentela:scopo": ["Un uomo senza lavoro è un piccone appeso al muro. Arrugginisce."],
		"lamentela:socialita": ["Sono giorni che parlo solo col maiale. E il maiale non risponde."],
		# sostanze (SubstanceSight, OfferTalk, abitudini)
		"mondo_agitato": [
			"<<Stia|Sta'>> fermo un momento. Mi <<sembra|sembri>> un mulo con le vespe.",
			"Cos'<<ha|hai>>, il fuoco sotto i piedi? <<Si sieda|Siediti>>, che mi gira la testa.",
		],
		"mondo_brillo": [
			"Mh. <<Ha|Hai>> le guance rosse, e non è il freddo.",
			"Si sente il vino da qui. Barbera, direi. O peggio, neh.",
		],
		"mondo_complice": [
			"Ah. Anche <<lei|tu>>. Un goccio aiuta a sopportare il freddo. E la gente.",
			"Vedo. Ognuno si scalda come può. Io non dico niente, e <<lei non dice|tu non dici>> niente.",
		],
		"mondo_fatto": [
			"Che puzza di erba bruciata. E gli occhi come un coniglio. Boja.",
			"<<Ha|Hai>> fumato roba strana, neh. Ai miei tempi bastava la grappa.",
		],
		"mondo_strafatto": [
			"No. Così non ci parlo. <<Vada|Va'>> dal dottore, o a dormire.",
			"<<Ha|Hai>> gli occhi che girano come una ruota di mulino. Domani. Se domani c'è.",
		],
		"mondo_ubriaco": [
			"<<Sta|Stai>> in piedi peggio di un palo marcio. A letto, neh.",
			"Quanto <<ha|hai>> bevuto? Boja. Anch'io, alla <<sua|tua>> età. Ma a casa mia.",
		],
		"offerta_indignato": [
			"Questa roba a me? <<Se la tenga|Tienitela>>, e <<stia|sta'>> lontano da casa mia.",
			"Per chi mi <<ha|hai>> preso? Io sono uomo di vino e di grappa, non di porcherie.",
		],
		"offerta_no": [
			"No. A me basta il vino, neh.",
			"<<Lasci|Lascia>> stare. Ho già i miei vizi, e mi bastano.",
		],
		"offerta_si": [
			"Un goccio. Solo uno. Per il freddo.",
			"Non dico di no. Alla salute della montagna.",
		],
		"sbronza_canto": [
			"♪ Lassù per le montagne... tra boschi e valli d'or... ♪",
			"Un brindisi! Alla miniera! Che ci ha dato il pane e ci ha preso le ginocchia!",
		],
		"strafatto_sproloquio": [
			"Il legno mi parla, ragazzi. Dice che vuole diventare una capra. Tutto il bosco vuole diventare capre.",
			"Sotto la montagna c'è una stella. Rosa. L'ho vista io... Cosa ho detto? Niente. Niente, neh.",
		],
		# il mondo nelle battute (WorldTalk)
		"mondo_impegno_ritardo": ["Sono in ritardo: {impegno}. A me non succede mai, neh."],
		"mondo_legame_cotta": ["{chi}... Boja. Alla mia età, il cuore che fa il matto. Non lo <<racconti|raccontare>> in giro."],
		"mondo_lungo_avviso": ["Di notte, nel bosco, se qualcuno <<la|ti>> chiama per nome, non <<si giri|girarti>>. Non è nessuno che <<conosce|conosci>>. Non più."],
		"mondo_lungo_visto": ["<<Ha|Hai>> gli occhi di chi ha guardato dentro un pozzo. Il bosco, stanotte, neh? Quello lungo. Non <<ci torni|tornarci>>."],
		"mondo_malato": ["<<È|Sei>> verde come un larice. <<Si sdrai|Sdraiati>> un po'. E niente funghi che non <<conosce|conosci>>."],
		"mondo_niente": ["Novità? La nebbia sale, la nebbia scende. Questa è la novità."],
		"mondo_pipi": [
			"Boja! C'è il gabinetto, e c'è anche il bosco! Non la piazza!",
			"Ma <<si vergogni|vergognati>>! Neanche il mio maiale fa così.",
		],
		"mondo_velato": ["Grigio. Né sole né pioggia. Il tempo dei pensieri."],
		# morti, soccorso (LawRules, Mortality)
		"morto_corre": ["Gente! {morto} è per terra! Correte, boja!"],
		"morto_denuncia": [
			"{chi}! Corri: {morto} è per terra. Non respira più, boja.",
			"{chi}, presto. {morto} non respira. Ne ho visti, di morti, in galleria: lo so riconoscere.",
		],
		"morto_denuncia_colpevole": [
			"{chi}! Hanno ammazzato {morto}! È stato {colpevole}, l'ho visto con questi occhi!",
			"{chi}, corri! {colpevole} ha ammazzato {morto}. Ero lì. Ho visto tutto.",
		],
		"morto_saputo": [
			"Boja fauss. Vengo. E nessuno tocchi niente.",
			"{morto}? No... Fatemi vedere. Tutti indietro.",
		],
		"morto_trovato": [
			"No... boja, no. Non così.",
			"...Come in galleria. Proprio come in galleria. Non ci si abitua mai.",
		],
		"soccorso_corre": [
			"Tieni duro! Arrivo, boja, arrivo!",
			"Fermo, non muoverti! Vengo io!",
		],
		"soccorso_fatto": [
			"Così. Respira piano. In galleria ne ho tirati fuori messi peggio.",
			"Ecco. Stringi qui. Non dormire, neh. Resta con me.",
		],
		# oggetti mostrati (ShowItem)
		"mostra_curioso": ["{oggetto}. Mh. <<Me lo faccia|Fammelo>> girare in mano. Dove l'<<ha|hai>> pres((o|a))?"],
		"mostra_di_altri": ["Questo è di {padrone}. Io non lo tocco e non ne parlo."],
		"mostra_niente": ["Mai visto in vita mia. E ne ho viste, di cose."],
		"mostra_prova_cede": ["...Va bene. <<Ha|Hai>> trovato la vena giusta. Ma qui i muri hanno orecchie."],
		"mostra_prova_nega": ["Mai visto. Roba di città, si vede. Non mi riguarda."],
		"mostra_prova_turbato": ["Boja... dove... <<La metta|Mettila>> via, ho detto. Qualcuno può vedere."],
		"mostra_regalo": ["Quello l'ho dato io a <<lei|te>>. Non <<lo venda|venderlo>>, neh."],
		# al passaggio (PassingTalk)
		"passa_accovacciato": [
			"<<Ha|Hai>> perso qualcosa? O <<si nasconde|ti nascondi>> da qualcuno?",
			"Piegato così le ginocchia <<se le gioca|te le giochi>> presto. Parola di uno che lo sa.",
		],
		"passa_amico": [
			"Ehi, <<lei|tu>>! Il bicchiere di quella volta è ancora in sospeso.",
			"Cerea! Bella faccia, oggi.",
		],
		"passa_amico_nome": [
			"{tuo_nome}! Cerea, cerea.",
			"Toh, {tuo_nome}. <<Si faccia|Fatti>> vedere, una sera.",
			"Ehi, {tuo_nome}! <<Venga|Vieni>> che <<le|ti>> faccio vedere la capra nuova.",
		],
		"passa_corsa": [
			"Chi corre in montagna arriva stanco, non prima.",
			"Ehi! Piano, che <<si sbuccia|ti sbucci>> le ginocchia.",
		],
		"passa_notte": [
			"Il buio non è di nessuno. Meglio stare a casa, neh.",
			"Cosa <<fa|fai>> in giro, a quest'ora? <<Torni|Torna>> a casa.",
		],
		"passa_rancore": [
			"Passo dall'altra parte, neh.",
			"Non <<mi guardi|guardarmi>> nemmeno.",
		],
		"passa_saluto": [
			"Mh. {saluto}.",
			"'Giorno.",
		],
		"passa_saluto_nome": [
			"Mh. {tuo_nome}.",
			"{saluto}, {tuo_nome}. Tutto a posto?",
		],
		# risse (Assault)
		"rissa_a_terra": ["Ah... le mie ossa... boja fauss..."],
		"rissa_attacca": ["Vieni avanti! Vecchio sì, ma le mani sono ancora di roccia!"],
		"rissa_avverte": ["Fermo. Un'altra volta e <<la|ti>> metto giù come un ceppo."],
		"rissa_difende": ["Ehi! Lascialo! Se ce l'hai con qualcuno, prenditela con me!"],
		"rissa_fuga": ["Aiuto! Gente! Questo mi ammazza!"],
		"rissa_ostile": ["Via! Via di qui, prima che prenda la scure!"],
		# frasi scritte (FreeTalk)
		"scritto_chi": ["Chi? Un nome, neh. Qui ci si conosce tutti per nome."],
		"scritto_dove": ["Quale posto? Qui di posti ce ne sono pochi, ma ce ne sono."],
		"scritto_non_capisce": ["Mh? Non ho capito una parola. <<Ripeta|Ripeti>> piano."],
		"scritto_non_ora": ["Adesso no. Di quello si parla un'altra volta. Forse."],
		"scritto_si_o_no": ["Sì o no? Una parola sola, che basta."],
		# sfida sugli oggetti degli altri (Challenge, ClaimJudge)
		"sfida_al_padrone": ["Va bene. Vado da {padrone} e sentiamo cosa ne dice."],
		"sfida_chiede": ["Ehi. {oggetto} è roba di {padrone}, lo so bene. Perché ce <<l'ha lei|l'hai tu>>?"],
		"sfida_colto_casa": ["E in casa di {padrone} cosa ci <<faceva|facevi>>, <<lei|tu>>? Mh?"],
		"sfida_colto_cero": ["{luogo}? Ci sono passato anch'io, e per terra c'erano solo sassi."],
		"sfida_colto_contraddice": ["Prima mi <<ha|hai>> detto diverso. Le balle hanno le gambe corte, anche in salita."],
		"sfida_colto_io": ["Io? Non <<le|ti>> ho dato neanche il buongiorno, figuriamoci quella roba."],
		"sfida_colto_versione": ["A {chi} <<ha|hai>> detto un'altra cosa. In paese si parla."],
		"sfida_crede": ["Va bene. Allora è a posto."],
		"sfida_crede_mio": ["Trovato per terra? Ci credo. Però quella è roba mia, e torna a casa con me."],
		"sfida_dico_dato": ["{padrone} me l'ha dat((o|a)). Va' a chiederglielo."],
		"sfida_dico_mio": ["È ((mio|mia)). L'ho pagat((o|a)) col sudore."],
		"sfida_dico_rendo": ["Hai ragione. Ecco qua. Mi sono sbagliato, neh."],
		"sfida_dico_rifiuto": ["Cose mie. Non ti riguardano."],
		"sfida_dico_trovato": ["Era per terra. L'ho raccolt((o|a)), come si fa con le cose buone."],
		"sfida_indaga": ["Ah sì? <<Mi dica|Dimmi>> il posto. E l'ora, neh."],
		"sfida_insiste": ["Aspetto ancora la risposta. Dove <<l'ha|l'hai>> pres((o|a))?"],
		"sfida_lascia": ["Mah. Va bene. Ma non me lo scordo."],
		"sfida_minaccia": ["Basta balle. Quella è roba mia, e <<lei|tu>> fuori dai piedi. Ne riparleremo."],
		"sfida_non_capisce": ["Cosa? Non capisco. Dove <<l'ha|l'hai>> pres((o|a)), in parole semplici?"],
		"sfida_non_ci_credo_su": ["{chi}? Ma va' là. Conosco {chi} da una vita."],
		"sfida_non_crede": ["Mah. Ci credo come credo alla neve d'agosto."],
		"sfida_restituito": ["Bene. Ognuno il suo, neh."],
		"sfida_riporti": ["<<Riporti|Riporta>> tutto a {padrone}, e <<chieda|chiedi>> scusa. Così si fa."],
		"sfida_vago": ["Né dove né quando. Come le favole."],
		# spiegarsi (ExplainTalk)
		"spiega_accetta": ["Va bene. Può capitare. Una volta."],
		"spiega_bugia": [
			"Ero lì! <<L'ho vista|Ti ho visto>>! E adesso mi <<racconta|racconti>> balle in faccia?",
			"Non <<è stato lei|sei stato tu>>? Ho gli occhi vecchi, non ciechi, neh.",
		],
		"spiega_chiede": ["Un momento: {motivo}. Me lo <<spiega|spieghi>>, o devo indovinare?"],
		"spiega_chiede_sentito": [
			"In paese dicono che {fatto}. È vero? Voglio sentirlo da <<lei|te>>.",
			"Mi è arrivato all'orecchio che {fatto}. Allora?",
		],
		"spiega_crede": [
			"Mh. {chi} parla tanto, è vero. Va bene, lasciamo stare.",
			"Sarà. Le voci in paese corrono più storte del torrente.",
		],
		"spiega_fredda": [
			"Vedremo. Io intanto <<la|ti>> guardo, neh.",
			"Belle parole. Ma le parole non spaccano legna.",
		],
		"spiega_rifiuta": ["No. Non me la <<racconta|racconti>> giusta. Fuori."],
		"spiega_ripreso": [
			"E questo torna a me, neh.",
			"Questo me lo riprendo. Era mio prima, è mio adesso.",
		],
		"spiega_sfida": [
			"Ah, così? Allora fuori dai piedi, e non <<torni|tornare>>.",
			"Bella risposta. Me la ricordo quando <<le|ti>> servirà un favore.",
		],
		# toni (ToneTalk)
		"tono_diretto_bene": ["Bene. Dritto come un palo. Così mi piace."],
		"tono_diretto_male": ["Piano con quel tono. Non sono il <<suo|tuo>> mulo."],
		"tono_gentile_bene": ["Mh. Gentile. Non ci sono abituato, ma va bene."],
		"tono_gentile_male": ["Tante moine. Cosa c'è sotto?"],
		"tono_scherzo_bene": ["Eh eh. Boja, mi <<ha|hai>> fatto ridere. Non succede spesso."],
		"tono_scherzo_male": ["Mh. Non ho riso. Ma non ridevo neanche in miniera."],
		# tra abitanti, ad alta voce (Chatter): {chi} = chi ascolta
		"tra_congedo": [
			"Vado, {chi}. Il legno mi aspetta.",
			"Ci vediamo. Copriti, che fa freddo.",
		],
		"tra_corte": ["{chi}... stasera ti tengo il posto vicino alla stufa. Se vieni."],
		"tra_grazie": ["{chi}, non sono bravo con le parole. Ma {motivo}, e io non lo scordo."],
		"tra_impegno": ["{chi}, scappo: {impegno}. Ne parliamo dopo."],
		"tra_invito": ["{chi}, un bicchiere stasera? Uno, neh. Poi a casa."],
		"tra_invito_no": ["Stasera no, {chi}. Le ossa vogliono il letto."],
		"tra_invito_si": ["Va bene. Ma il secondo lo paghi tu."],
		"tra_notte": [
			"{chi}? In giro a quest'ora? Anch'io, eh. Non dormo: le ossa.",
			"Di notte si fanno brutti incontri, {chi}. Torna a casa.",
		],
		"tra_pace": ["La vita è corta e l'inverno è lungo, {chi}. Facciamo pace."],
		"tra_saluto": [
			"Oh, {chi}. Tutto a posto?",
			"{chi}. Freddo, neh?",
		],
		"tra_saluto_cotta": ["Oh... {chi}. È... cioè, è una bella giornata. Boja."],
		"tra_segreto": [
			"Senti, {chi}, quella faccenda: {voce}. Occhi aperti, neh.",
			"{chi}. Ho sentito che {voce}. Bisogna stare più attenti, boja.",
		],
		"tra_segreto_zitto": [
			"Zitto. I muri hanno orecchie.",
			"Non qui, {chi}. Dopo.",
		],
		"tra_sera": [
			"Già buio, {chi}. D'inverno qui la giornata dura quanto un fiammifero.",
			"Si fa sera. Le capre rientrano, e anch'io.",
		],
		"tra_sfuriata": ["{chi}, ascoltami bene: {motivo}. E io queste cose non le lascio passare, boja!"],
		"tra_tempo_nebbia": [
			"Nebbia fitta, {chi}. Si sbaglia sentiero anche a casa propria.",
			"Con questa nebbia le voci arrivano prima della gente. Brutto segno.",
		],
		"tra_tempo_sereno": [
			"Che sole, {chi}. Domani piove, vedrai.",
			"Cielo pulito. Stanotte gela, neh.",
		],
		"tra_tempo_velato": [
			"Cielo grigio, {chi}. Il ginocchio dice neve.",
			"Coperto. Né carne né pesce, questo tempo.",
			"Mh. Le nuvole sono basse. Toccano il campanile.",
			"Grigio come la polvere di galleria, oggi. Non mi piace.",
		],
		"tra_voce": [
			"{chi}, hai sentito? {voce}. Mah.",
			"Dicono in giro che {voce}. Io riporto e basta, {chi}.",
		],
		# leve sui segreti (S5–S6)
		"segreto_ammette": ["Mh. È così, neh. Adesso <<lo sa|lo sai>> anche <<lei|tu>>. Cosa <<pensa|pensi>> di farne?", "Boja. Sessant'anni zitto e arriva un forestiero. Sì. È vero."],
		"segreto_nega": ["Io? Boja, <<si guardi|guardati>> allo specchio, prima di guardare me.", "Chiacchiere da fontana, neh. Non so di cosa <<parla|parli>>."],
		"segreto_nega_basta": ["Ho detto di no. Il discorso è chiuso, come una galleria franata.", "Basta, neh. Ancora una parola e <<la|ti>> metto alla porta."],
		"segreto_grato": ["Mh. <<Lei è uno|Tu sei uno>> a posto, neh. Non lo dico a tutti.", "Grazie. La parola si dà una volta sola. <<Lei|Tu>> la <<sua|tua>> l'<<ha|hai>> data."],
		"segreto_gia_promesso": ["Me l'<<ha|hai>> già promesso. Una volta basta, neh. Come per la roccia.", "Lo so, lo so. Non serve ripeterlo. Serve mantenerlo."],
		"ricatto_paga": ["Ecco {soldi}. E adesso fuori dai piedi, neh.", "Boja. {soldi}. <<Prenda|Prendi>> e <<sparisca|sparisci>>, e che nessuno sappia niente."],
		"ricatto_niente": ["Soldi? Ho le tasche vuote come una galleria esaurita.", "Non ho niente addosso, neh. <<Vuole|Vuoi>> il coltello da intaglio? No. Allora niente."],
		"ricatto_rifiuta": ["Da me non si cava niente. Neanche con la dinamite. Fuori.", "Ricatti a me? Boja. La porta è quella, neh."],
		"ricatto_sfida": ["<<Lo racconti|Raccontalo>> pure. In paese credono a me da settant'anni, a <<lei|te>> da una settimana.", "<<Vada|Vai>>, <<parli|parla>>. Vediamo chi resta in piedi, neh."],
		"ricatto_mani": ["Boja fauss. Le mani le ho fatte in miniera. Adesso <<gliele|te le>> faccio sentire.", "Ricattare me? <<Venga|Vieni>> qui, che <<le|ti>> insegno l'educazione, neh."],
		"segreto_offre": ["<<Senta|Senti>>, neh. Quella cosa che <<sa|sai>>. {soldi}, e non se ne parla più.", "Mh. Ci sono {soldi}. Per <<lei|te>>. Se la bocca resta chiusa."],
		"segreto_offerta_si": ["Ecco {soldi}. Stretta di mano, neh. Come si faceva una volta.", "{soldi}. Contati. E noi due non ci siamo mai parlati."],
		"segreto_offerta_no": ["Non li <<vuole|vuoi>>? Boja. Allora <<mi dica|dimmi>> cosa <<vuole|vuoi>>.", "Mh. I soldi no. Allora cosa, neh? <<Parli|Parla>> chiaro."],
	}

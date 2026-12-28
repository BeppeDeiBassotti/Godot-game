extends RefCounted
## Le battute in più di Gigi (si aggiungono a tools/voci/gigi.gd).
## Si rigenera con tools/build_voices.gd; sintassi delle chiavi in tools/voci/_base.gd.


static func lines() -> Dictionary:
	return {
		# minacce, accuse, calma
		"accusa_basta": [
			"Ohé, adesso basta. Io verso vino, non nascondo cadaveri. Al massimo qualche tappo.",
			"Basta, campione. Delinquente a me? Io ho la licenza appesa al muro dal '79. Guarda, c'è anche la cornice.",
			"No, no, no. Finita la ricreazione. Ai miei tempi uno così lo si metteva fuori con la sedia e tutto.",
		],
		"accusa_basta@nemico": ["Tu da me non bevi più. Neanche l'acqua del rubinetto, che è gratis."],
		"accusa_nega": [
			"Io? Io a quell'ora asciugavo il bicchiere. Chiedi al bicchiere. Eh eh. Non parla, ma sa.",
			"Ma chi ti ha raccontato questa? Al banco ne dicono tante, ma questa non l'avevo sentita neanche io.",
		],
		"accusa_offeso": [
			"Io?! Trent'anni dietro quel banco e nessuno me l'ha mai detta, una cosa così. Neanche la Rosa. Quasi.",
			"Ohé! Bada che io sono una persona per bene. Barzellette brutte, sì. Ma per bene.",
		],
		"calma_bene": [
			"Va bene, va bene. Siediti, ti verso un dito. Parliamo come cristiani.",
			"Eh, hai ragione tu. Mi scaldo come una stufa vecchia: tanto fumo e poco calore.",
		],
		"calma_male": [
			"Calmo lo dici alla tua nonna! Con te non ho mica finito.",
			"Non dirmi di stare calmo, che mi fai venire il nervoso doppio. Come la Rosa.",
		],
		"calma_niente": [
			"Calmo? Io sono la calma fatta oste. Guarda: asciugo. Asciugo e basta.",
			"Agitato io? È il caffè. Il quarto. No, il quinto. Eh eh.",
		],
		# domande sugli altri e sui posti (Chiedi di…)
		"chiedi_basta": [
			"Ohé, campione, sei peggio di un questionario del Comune. Basta domande, per oggi.",
			"Ancora? Ti rispondo domani. Adesso ho il bicchiere che si offende se non lo guardo.",
		],
		"chiedi_dove_boh": [
			"{chi}? Mah. Al banco oggi non è passato. E se non passa dal banco, per me non esiste.",
			"{chi}? Non lo so, campione. Io so dove sono le bottiglie. Le persone girano.",
		],
		"chiedi_dove_casa": [
			"{chi}? A quest'ora sarà a casa, con le pantofole. Beato.",
			"{chi}? A casa sua, di sicuro. Ai miei tempi a quest'ora si era ancora in giro, adesso tutti a nanna.",
		],
		"chiedi_dove_posto": [
			"{chi}? A quest'ora sta {luogo}. Lo so come so l'ora dal campanile.",
			"{chi}? Prova {luogo}. Se non c'è, torna qui che ti offro un bicchiere di consolazione.",
		],
		"chiedi_dove_qui": [
			"{chi}? Ma è lì! Ce l'hai sotto il naso, campione. Ti serve un bicchiere o un paio di occhiali?",
			"{chi}? Girati. Eh eh. Questa era facile.",
		],
		"chiedi_dove_rancore": [
			"Dove sta quello lì non lo so e non lo voglio sapere. Mi rovina il vino solo a pensarci.",
			"Chiedilo a qualcun altro. Io per quello lì non mi giro neanche.",
		],
		"chiedi_dove_tace": [
			"Con quell'affare in mano? Io non ti dico neanche che ore sono.",
			"Prima metti via quella roba, poi ne parliamo. Forse. Anzi no.",
		],
		"chiedi_legame_amico": [
			"{chi}? Amici da una vita. Ci siamo detti tutte le barzellette almeno tre volte, e ridiamo ancora.",
			"Con {chi} ci vogliamo bene. Una volta gli ho prestato l'ombrello e me l'ha anche ridato. Amicizia vera.",
		],
		"chiedi_legame_coppia": [
			"Io e {chi}? Stiamo insieme, sì. Il paese lo sa, la trota lo sa. Mancavi solo tu.",
			"{chi} e io facciamo coppia. Come il vino e la gazzosa: non tutti approvano, ma funziona.",
		],
		"chiedi_legame_cotta": [
			"{chi}? Eh... mi fa battere il cuore. O è la pressione. Comunque zitto, eh.",
			"Non dirlo in giro, ma quando passa {chi} mi cade il bicchiere. Quello che asciugo sempre.",
		],
		"chiedi_legame_ex": [
			"{chi}? Acqua passata. E di acqua io ne servo poca.",
			"Con {chi} è finita, campione. Non farmi parlare, che poi mi torna la sete di una volta. E quella costa.",
		],
		"chiedi_legame_famiglia": [
			"{chi}? È {ruolo}. In famiglia ci si vuole bene a turni, come al banco.",
			"{chi} è {ruolo}. Il sangue non è acqua. È più vino, nel mio caso. Eh eh.",
		],
		"chiedi_legame_niente": [
			"{chi}? Buongiorno, buonasera. Un bicchiere ogni tanto. Il resto è nebbia.",
			"Con {chi} niente di speciale. Paga, saluta, se ne va. Cliente modello.",
		],
		"chiedi_legame_rancore": [
			"Con {chi}? Non ci parliamo. {motivo}, e io me lo ricordo meglio delle barzellette.",
			"{chi} da me non beve più. {motivo}. Ecco, l'ho detto.",
		],
		"chiedi_legame_rivale": [
			"{chi}? Ci pestiamo i piedi, ecco. Lui lo sa, io lo so. La trota no.",
			"{chi} mi sta sullo stomaco come un fritto della domenica. E sa benissimo perché.",
		],
		"chiedi_legame_tace": [
			"Io e {chi}? Sono cose nostre. Anche un oste ha i suoi cassetti chiusi.",
			"Di me e {chi} non parlo. Parliamo di trote, che è meglio.",
		],
		"chiedi_posto_chi": [
			"{luogo}? Adesso ci trovi {chi}. L'ho visto passare, col passo di chi ha fretta. O fame.",
			"{luogo}? C'è {chi}, a quest'ora. Salutamelo, che mi deve ancora un caffè.",
		],
		"chiedi_posto_chiuso": [
			"{luogo}? Chiuso, campione. Riapre alle {apre}. Nel frattempo l'osteria è aperta, guarda caso.",
			"{luogo}? A quest'ora trovi la porta in faccia. Torna alle {apre}.",
		],
		"chiedi_posto_cosa": [
			"{luogo}? {cosa} Io ci passo poco: il banco non si asciuga da solo.",
			"{luogo}? {cosa} Ai miei tempi era diverso. Tutto era diverso, ai miei tempi.",
		],
		"chiedi_posto_cosa@su=bosco": [
			"{luogo}? Castagne e funghi, di giorno. Di notte ci va solo chi non ha l'osteria. E io ce l'ho.",
			"Il bosco? Una volta ci ho perso un fiasco. Pieno. Lo cerco ancora, ogni tanto.",
		],
		"chiedi_posto_cosa@su=cascina": [
			"{luogo}? Mucche, capre e il Tóni. Il latte buono viene da lì, il formaggio anche. L'odore pure.",
			"La cascina? Bestie e fieno. Se ci vai, passa sopravvento. Fidati.",
		],
		"chiedi_posto_cosa@su=chiesa": [
			"{luogo}? La messa la mattina, la campana la sera. A volte anche quando nessuno la tira. Non chiedermi.",
			"La chiesa? Ci vado la domenica, in fondo, vicino alla porta. Per uscire primo e aprire l'osteria.",
		],
		"chiedi_posto_cosa@su=fermata": [
			"{luogo}? Ci passa la corriera, quando si ricorda. E c'è il Bill, che si ricorda sempre di chiederti un euro.",
			"La fermata? Una panchina, un cartello e tanta pazienza. Ai miei tempi la corriera passava. Ogni tanto.",
		],
		"chiedi_posto_cosa@su=miniera": [
			"{luogo}? Chiusa dall'ottantasei. Un buco nella montagna e un cancello. Niente da vedere, niente da bere.",
			"La miniera? Lascia stare. Lassù c'è freddo e sassi. Qui c'è la stufa e il vino. Scegli tu.",
		],
		"chiedi_posto_cosa@su=municipio": [
			"{luogo}? L'ufficio del sindaco e la scuola. Timbri la mattina, tabelline pure.",
			"Il municipio? Carte, timbri e il Cavaliere. Una volta gli ho raccontato una barzelletta e mi ha fatto una multa. Scherzo. Forse.",
		],
		"chiedi_posto_cosa@su=negozio": [
			"{luogo}? Pane, latte e la Pina che conta. Paga in contanti e non chiedere sconti.",
			"Il negozio? C'è tutto quello che serve e il quaderno dei debiti. Lì dentro c'è mezzo paese, scritto a matita.",
		],
		"chiedi_posto_cosa@su=osteria": [
			"{luogo}? Casa mia! Cioè, della Rosa. Cioè, nostra. Si mangia, si beve, e si sentono le mie barzellette. Gratis.",
			"L'osteria Al Cervo! Il cuore del paese. La Rosa è la testa, io sono... il fegato. Lavoro tanto e nessuno mi ringrazia.",
		],
		"chiedi_posto_cosa@su=pascolo": [
			"{luogo}? Erba, vento e campanacci. Bello da vedere, faticoso da salire. Io lo guardo da qui.",
			"Il pascolo? Ci stanno le bestie del Tóni. Una volta una capra mi ha guardato storto. Da allora ci vado poco.",
		],
		"chiedi_posto_cosa@su=piazzetta": [
			"{luogo}? La fontana, le panchine e i vecchi che commentano. Io commento dal banco, che è più caldo.",
			"La piazzetta? Ci passano tutti, prima o poi. E poi, se hanno sete, entrano da me. Strategia.",
		],
		"chiedi_posto_lavoro": [
			"{luogo}? Ci lavoro, campione: faccio {mestiere}. E asciugo il bicchiere. Soprattutto asciugo il bicchiere.",
			"{luogo}? È il mio posto. Faccio {mestiere}, da trent'anni. Il bancone ha la forma della mia pancia.",
		],
		"chiedi_posto_mio": [
			"È casa mia. Muri, stufa, la Rosa. In quest'ordine non glielo dire.",
			"Casa mia, campione. Niente di speciale: una soffitta piena di cianfrusaglie che non devi toccare. Eh eh.",
		],
		"chiedi_posto_niente": [
			"{luogo}? Un posto come un altro. Non ci servono da bere, quindi non saprei.",
			"{luogo}? Mah. Ci sono passato una volta, nel '93. Non mi ha lasciato il segno.",
		],
		"chiedi_posto_nonpiace": [
			"{luogo}? Se posso ci giro attorno. Largo. Come la Rosa quando passa il Cuccurullo.",
			"{luogo}? Non mi piace, campione. Non so perché. Mi fa venire freddo ai gomiti.",
		],
		"chiedi_posto_paura": [
			"{luogo}? No, no. Dopo quello che è successo ci vado solo con un fiasco. E accompagnato.",
			"{luogo}? Non ci metto piede volentieri. Mi si gela il bicchiere in mano solo a nominarlo.",
		],
		"chiedi_posto_piace": [
			"{luogo}? Ah, ci starei tutto il giorno. Se la Rosa non mi venisse a prendere per l'orecchio.",
			"{luogo}? Bello! Ci vado a pensare. Cioè, a non pensare. Che è meglio.",
		],
		"chiedi_posto_vado": [
			"{luogo}? Ci vado alle {ora}: {impegno}. Puntuale come la corriera. Cioè, quasi.",
			"{luogo}? Alle {ora} ci sono anch'io. Ho da fare: {impegno}. Se arrivi prima, scaldami la sedia.",
		],
		"chiedi_rifiuto": [
			"Degli altri non parlo, campione. Un oste è come un prete, ma con il vino migliore.",
			"Con te dei clienti non parlo. Prima beviamo qualche litro insieme, poi vediamo.",
		],
		"chiedi_segreto_scappa": [
			"Io non ti ho detto niente, eh. Ma {voce}. Ecco, mi è scappata. Come la trota.",
			"Senti, a me non piace parlare. Però {voce}. Non l'hai sentito da me. Io ero di là, ad asciugare.",
		],
		"chiedi_vero_altro": [
			"No, no. Non è stato {chi}. È stato {altro}: l'ho visto io, e ci vedo ancora bene. Da lontano.",
			"{chi}? Macché. È stato {altro}, campione. Ero lì, avevo il bicchiere in mano e tutto.",
		],
		"chiedi_vero_ammette": [
			"...Eh. È vero. Tanto in questo paese prima o poi si sa tutto. Tranne le barzellette, quelle non le sa nessuno.",
			"Va bene, è vero. Ma versami una tonica, prima di guardarmi così.",
		],
		"chiedi_vero_boh": [
			"Mai sentita. E al banco le sento tutte. Chi te l'ha detta?",
			"Questa no, campione. Questa non mi è arrivata. Dev'essere passata dalla porta di dietro.",
		],
		"chiedi_vero_bugia": [
			"Balla. E una balla brutta, di quelle che non fanno ridere. Chi la racconta?",
			"Bugia, campione. Più storta della mia trota. Dimmi chi te l'ha detta, che gli taglio il vino.",
		],
		"chiedi_vero_da_te": [
			"L'ho sentita da te, campione. Prima di te non lo sapevo, dopo di te lo so uguale.",
			"Me l'hai raccontata tu! Io sono come il bicchiere: quello che ci versi, quello c'è.",
		],
		"chiedi_vero_difende": [
			"{chi}? Ma va'. Non è il tipo. E non ripeterla, che al banco certe cose attaccano come la colla.",
			"Di {chi}? Non ci credo neanche se me lo giura la Rosa. E lei non giura mai il falso. Quasi.",
		],
		"chiedi_vero_nega": [
			"Io? Figurati. Io a stento trovo le chiavi della cantina. Chi mette in giro queste cose?",
			"Io?! Eh eh. Questa è bella. Me la segno tra le barzellette, perché vera non è.",
		],
		"chiedi_vero_pulce": [
			"Mai sentita... Però, adesso che me lo dici, una certa faccia al banco me l'ero vista. Mh.",
			"No, non lo sapevo. Ma sai che la cosa torna? Torna come il resto giusto. Raramente.",
		],
		"chiedi_vero_sentito": [
			"Sì, me l'ha detta {fonte}. Al banco, tra un bicchiere e l'altro. Se lo dice {fonte}, qualcosa c'è.",
			"L'ho sentita anch'io, da {fonte}. Non dico che è vero. Dico che l'ho sentita.",
		],
		"chiedi_vero_tace": [
			"Io non so niente, campione. Asciugo bicchieri. I bicchieri non raccontano.",
			"Niente. Non so niente. E quello che non so, lo so male.",
		],
		"chiedi_vero_visto": [
			"Vero, campione. L'ho visto io, con questi occhi. Quelli che vedono anche il fondo del bicchiere.",
			"È vero, sì. Ero lì. Non ero contento di esserci, ma c'ero.",
		],
		"chiedi_vero_visto_altrove": [
			"È vero, l'ho visto. Ma era {luogo}, non dove dicono. Al banco ingrandiscono sempre tutto. Tranne le mance.",
			"Vero, ma storto: è successo {luogo}. Le voci camminano e si perdono per strada.",
		],
		# come va, cosa fai
		"come_va": [
			"Come va? Come il mio bicchiere: sempre lì, sempre quasi asciutto.",
			"Va che la schiena fa il suo e io faccio il mio. Ci siamo messi d'accordo.",
		],
		"come_va@nemico": ["Bene finché non arrivi tu. Adesso un po' meno."],
		"come_va@notte": ["A quest'ora? Va che ho sonno, e che domani le sedie sono sempre da tirare giù."],
		"come_va@casa": ["Bene, a casa si sta bene. Pantofole, stufa e nessuno che ordina un caffè corretto."],
		"cosa_fai": [
			"{sto}. Tu guarda e impara: questa è arte. Arte povera, ma arte.",
			"{sto}. Ai miei tempi lo facevo in metà tempo. Adesso in doppio, ma con più stile.",
		],
		"cosa_fai_privato": [
			"Ohé, un po' di riservatezza, campione! Neanche la Rosa mi guarda quando faccio queste cose.",
		],
		# commenti a fatti appena sentiti
		"commento_bravata": [
			"Eh eh! Ai miei tempi ne facevamo di peggio. Poi però le prendevamo.",
			"Una ragazzata. Al banco ne rideremo per un mese. Io per due.",
		],
		"commento_buona_azione": [
			"Ma guarda. C'è ancora gente per bene, in giro. Gli offro mezzo bicchiere. Mezzo.",
			"Bravo, bravo. Queste cose mi commuovono. Dev'essere la cipolla. Non ho cipolle, ma dev'essere la cipolla.",
		],
		"commento_furto": [
			"Rubare in un paese così piccolo? Ma dove la porti, la roba? Qui ci conosciamo tutti, anche le galline.",
			"Che brutta cosa. Adesso la Rosa chiude la cassa a doppia mandata. E anche me.",
		],
		"commento_grave": [
			"Madonna. Questa non fa ridere. Neanche a me, che rido di tutto.",
			"No, no... questa è roba brutta. Una volta ci avrei bevuto sopra. Adesso mi si gela il sangue e basta.",
		],
		"commento_stramberia": [
			"Ma che strano. Pianvecchio è sempre più strano. Sarà l'aria. O l'acqua. Io bevo tonica, per sicurezza.",
			"Eh eh. Questa la racconto giovedì alle carte. Non ci crederà nessuno, come al solito.",
		],
		"commento_violenza": [
			"Le mani addosso, no. Ai miei tempi ci si sfogava a briscola. E si perdeva il portafoglio, mica i denti.",
			"Botte? Qui? Ma siamo matti. Al Cervo non si mena, si beve.",
		],
		# commercio
		"commercio_baratto": [
			"{baratto} per {oggetto}? Aggiungi {resto} e ci stringiamo la mano. Poi però la lavi, la mano.",
			"Mh, {baratto}. Per {oggetto} ci vuole anche {resto}. Ai miei tempi si barattava meglio, ma va bene.",
		],
		"commercio_basta": [
			"Lasciamo stare, campione. Sto perdendo più tempo io che soldi tu.",
			"No, basta trattare. Mi fai venire il mal di testa come i conti della Rosa.",
		],
		"commercio_controfferta": [
			"Facciamo {prezzo}, e ti racconto una barzelletta in omaggio. No? Allora {prezzo} e basta.",
			"{prezzo}, campione. Non un centesimo di meno, che poi la Rosa mi conta le dita.",
		],
		"commercio_cosa": [
			"Cosa vuoi, di preciso? Spiegati, che io capisco solo vino, carte e trote.",
			"Di cosa parli? Dimmi chiaro cosa ti serve, che il bicchiere mi aspetta.",
		],
		"commercio_fatto": [
			"Affare fatto! Si brinda? No? Allora si asciuga.",
			"Fatto, campione. Stretta di mano, e non dirlo alla Rosa che ti ho fatto un prezzo.",
		],
		"commercio_fatto_resto": [
			"Affare fatto. Ecco il resto: {resto}. Contalo, che io con i resti sono famoso. Famoso per sbagliare.",
			"Fatto! E questo è il resto: {resto}. Tutto giusto, eh. Quasi sempre giusto.",
		],
		"commercio_lascia": [
			"Come vuoi, campione. Io non insisto. Insiste la Rosa, ma oggi non c'è.",
			"Va bene così. La porta è sempre aperta. Anche perché si è rotta la serratura.",
		],
		"commercio_mio": [
			"Ohé, ma {oggetto} è ((mio|mia))! E vorresti vendermel((o|a))? Questa è più bella delle mie barzellette.",
			"Ohé, {oggetto} è roba mia, l'ho comprat((o|a)) io! Bella faccia tosta, campione. Quasi quasi ti applaudo.",
		],
		"commercio_mostra": [
			"Sentiamo, cosa hai nelle tasche? Basta che non sia un'altra trota.",
			"Fammi vedere la merce, campione. Ai miei tempi al mercato ero un osso duro.",
		],
		"commercio_niente": [
			"Oggi niente da vendere. Il vino si beve qui, non si porta via. Regola della casa.",
			"Niente, campione. Ho solo barzellette, e quelle le regalo. Anche se nessuno le vuole.",
		],
		"commercio_no_soldi": [
			"Ti mancano i soldi, campione. Il conto non torna. E lo dico io, che i conti non me li tornano mai.",
			"Con quello che hai in tasca ci compri il tappo. La bottiglia no.",
		],
		"commercio_non_compra": [
			"E cosa me ne faccio? Ho già una soffitta piena di cose che non uso. Non chiedermi quali.",
			"No, grazie. In osteria non ci sta. E la Rosa mi butta fuori me, non la roba.",
		],
		"commercio_non_vende": [
			"Quello no, campione. È affezionato a me. Cioè, io a lui.",
			"Non si vende. Come il bicchiere che asciugo: è il mio, e basta.",
		],
		"commercio_offesa": [
			"{offerta}? Ma mi hai preso per uno di città? Il prezzo è {prezzo}, campione.",
			"{offerta}?! Eh eh. Questa sì che fa ridere. Il prezzo è {prezzo}.",
		],
		"commercio_offre": [
			"Per {oggetto} ti do {prezzo}. E ci metto anche una pacca sulla spalla, che è gratis.",
			"{oggetto}? Ti do {prezzo}. Di più non posso, la cassa ha un buco. Non chiedere quale.",
		],
		"commercio_posto": [
			"E dove la metti? Sei pieno come un otre a fine sagra.",
			"Non hai più posto, campione. Prima svuota le tasche, poi riempile.",
		],
		"commercio_prezzo": [
			"{oggetto}? Per te, {prezzo}. Prezzo da amico. Da amico nuovo, però.",
			"{oggetto}: {prezzo}. L'ha deciso la Rosa, io eseguo.",
		],
		"commercio_rifiuta": [
			"Con te non faccio affari, campione. Mi è rimasto qualcosa sullo stomaco, e non è la frittata.",
			"No. Con te non commercio. Vai dalla Pina, lei fa credito anche al diavolo. A interesse.",
		],
		"commercio_rubato": [
			"Questa è roba di {padrone}! Io non la tocco, e tu riportagliela. Prima che lo sappia mezzo paese.",
			"Ohé, ma questo è di {padrone}. Ricettatore io? Ai miei tempi per meno ti appendevano al campanile.",
		],
		"commercio_senza_soldi": [
			"Mi piacerebbe, campione. Ma la cassa è vuota. Il giovedì è passato da poco. Non chiedere.",
			"Adesso non ho un soldo. La Rosa tiene le chiavi della cassa, e me ne dà una alla volta. Di monete.",
		],
		"commercio_vetrina": [
			"Guarda pure, campione. Tutto quello che vedi è in vendita, tranne il bicchiere e la Rosa.",
			"Ecco qua la mercanzia. Non toccare con le dita unte, che poi tocca a me lucidare.",
		],
		# nomi e presentazioni
		"chiedi_nome": [
			"E tu? Come ti chiami? Dimmelo, che al banco già ti chiamano in tre modi diversi.",
		],
		"chiedi_nome_dopo": [
			"Ah, giusto, scusa. Come ti chiami, allora? Che la memoria ce l'ho, ma è in cantina.",
			"Eh eh, me l'ero scordato. Il nome, campione? Te lo scrivo sul bicchiere.",
		],
		"chiedi_nome_sentito": [
			"Ohé, ma tu non sarai mica quel {sentito}? Ne parlavano giovedì, tra una briscola e l'altra.",
		],
		"congedo": [
			"Vai, vai. E se trovi una barzelletta nuova, portamela. Le mie sono stanche.",
		],
		"cortile_basta": [
			"Ancora lì? Guarda che prendo la scopa! Ce l'ho, eh. È della Rosa, ma ce l'ho.",
		],
		"cortile_chiede": [
			"Ohé, campione! Cerchi l'ingresso dell'osteria? È dall'altra parte. Lì c'è solo la mia roba.",
		],
		"cortile_saluto": [
			"Oh, guarda chi passa! Vieni a vedere le mie bottiglie vuote? Sono una collezione.",
		],
		"cortile_via": [
			"Su, campione, levati di lì. Il cortile non è aperto al pubblico. Il banco sì.",
		],
		# denunce tra abitanti
		"denuncia": [
			"{chi}! Senti questa, e non è una barzelletta: quello lì è {etichetta}. {fatto}.",
			"{chi}, occhio al forestiero. È {etichetta}, altro che campione. {fatto}.",
		],
		"denuncia_crede": [
			"Ma va'? E io che gli versavo il vino buono. Da domani gli do quello della damigiana in fondo.",
			"Lo sapevo! Cioè, non lo sapevo. Ma adesso lo so, e mi sembra di averlo sempre saputo.",
		],
		"denuncia_dubbio": [
			"Mah. A me sembrava uno a posto. Comunque da stasera conto i bicchieri.",
			"Sarà. Però al banco ne ho visti di peggio. Ci faccio caso, va bene.",
		],
		"denuncia_non_crede": [
			"Ma va', {chi}. Quello lì ha riso a una mia barzelletta. Uno così non può essere cattivo.",
			"Secondo me prendi un granchio, {chi}. Grosso come la mia trota.",
		],
		# eventi del regista
		"evento_castagnata": [
			"Gente! Stasera castagnata! Vino nuovo, castagne calde e le mie barzellette. Due cose buone su tre!",
		],
		"evento_giro": [
			"Un giro per tutti, offro io! Con i soldi miei, eh. Quelli che mi restano dopo il giovedì.",
		],
		"evento_lite": [
			"{chi}! Ohé! Basta, adesso te lo dico in faccia, e senza barzellette!",
		],
		"evento_pace": [
			"Dai, {chi} ha un cuore grande così. Mettiamoci una pietra sopra, e sopra la pietra un bicchiere.",
		],
		# favori e obiettivi
		"favore_fallito": [
			"Quella cosa che mi hai chiesto... niente, campione. Non ce l'ho fatta. Ti offro un bicchiere di scuse.",
			"Ci ho provato, giuro. Ma è andata come la mia trota: è scappata all'ultimo.",
		],
		"favore_no": [
			"Un favore? Ci conosciamo da due bicchieri, campione. Ripassa tra una botte.",
			"Eh, piano. I favori li faccio a chi conosco. Tu per ora sei un cliente. Simpatico, ma cliente.",
		],
		"favore_perso": [
			"Te l'avevo messo da parte, davvero. Ma è sparito. Come i soldi della cassa, il venerdì.",
			"Non ce l'ho più, campione. Lo tenevo dietro al banco e qualcuno se l'è portato via. Mi dispiace.",
		],
		"favore_pieno": [
			"È pronto, ma non hai posto. Svuota le tasche e torna, che io te lo tengo al caldo.",
			"Ecco qua... ah, no, sei pieno. Torna quando puoi. Lo metto sotto il banco, vicino alla grappa.",
		],
		"favore_pronto": [
			"Ecco, come promesso. Gigi mantiene la parola. Le barzellette no, ma la parola sì.",
			"Tieni, campione. Te l'avevo detto che ci pensavo io. Eh eh.",
		],
		"favore_rancore": [
			"Un favore a te? Non mi sono scordato che {motivo}. Ho la memoria lunga, più lunga della trota.",
			"Ah, adesso i favori. E quando {motivo}, chi ci pensava a Gigi?",
		],
		"favore_si": [
			"Va bene, te lo faccio. Dammi qualche giorno, che tra il banco e la Rosa ho le giornate piene.",
			"Affare fatto, campione. Qualche giorno e ci penso io. Parola di oste.",
		],
		"favore_troppo": [
			"Adesso no, campione. Ho più cose in ballo che bicchieri da asciugare. Richiedimelo più avanti.",
			"Troppa roba per le mani, oggi. Ripassa, che magari si libera un buco.",
		],
		# fine conversazione
		"fine_bisogno": [
			"Aspetta, campione, devo scappare: {bisogno}. Ai miei tempi resistevo di più.",
		],
		"fine_impegno": [
			"Ohé, s'è fatto tardi: {impegno}. Il resto della barzelletta te lo racconto dopo.",
		],
		"fine_stanco": [
			"Basta, che ho la lingua più stanca delle gambe. E le gambe sono stanche parecchio.",
		],
		# corteggiamento
		"flirt_arrossisce": [
			"Io... ma cosa dici, campione. Guarda che mi diventano rosse le orecchie. E sono un uomo sposato.",
			"Eh... ohé. Non si dicono certe cose a un oste. Mi cade il bicchiere.",
		],
		"flirt_basta": [
			"Basta così, campione. Bevi un po' d'acqua, che ti passa.",
			"Va bene, abbiamo scherzato. Adesso scherziamo un po' meno, eh.",
		],
		"flirt_gelo": [
			"Lascia perdere, campione. Con me queste moine non attaccano. Sono vaccinato dalla Rosa.",
			"No, no. Io sono sposato, e sono anche vecchio. Due buoni motivi per lasciar perdere.",
		],
		"flirt_gradito": [
			"Però! Erano trent'anni che nessuno me lo diceva. Dillo ancora, piano, che la Rosa ha l'orecchio fino.",
			"Ai miei tempi ero un bell'uomo, sai? Si vede che qualcosa è rimasto. Eh eh.",
		],
		"flirt_imbarazzo": [
			"Ehm. Grazie, credo. Ti racconto una barzelletta, così ci passa a tutti e due.",
			"Eh eh... sì. Bella giornata, vero? Parliamo del tempo, che è più sicuro.",
		],
		"flirt_impegnato": [
			"Guarda che io sto con {chi}. Certe cose dille a qualcun altro, prima che qualcuno senta.",
			"Ohé, campione, io ho già {chi}. E mi basta e avanza. Soprattutto avanza.",
		],
		"flirt_ricambia": [
			"Sai che ci pensavo anch'io? Passa una sera tardi, quando il banco è vuoto. Ma zitto, eh.",
			"Eh eh... anche tu non mi dispiaci. Fatti vedere una di queste sere, ti tengo il posto buono.",
		],
		"flirt_ride": [
			"Ah ah! Questa è meglio delle mie barzellette. Dai, raccontane un'altra.",
			"Eh eh eh! Mi fai ridere, campione. Non succede spesso: di solito rido da solo.",
		],
		"flirt_troppo": [
			"Ohé, adesso esageri. Una volta fa piacere, tre volte fa scappare.",
			"Calma, campione. Sono un oste, non una canzone di Sanremo.",
		],
		# furti visti
		"furto_altrui_avvertimento": [
			"Ohé! Quella è roba di {padrone}. Rimettila a posto, e io faccio finta di aver guardato il bicchiere.",
		],
		"furto_altrui_ostile": [
			"Al ladro! Ha preso la roba di {padrone}! Fermatelo, che io ho la schiena!",
			"Ti ho visto, sai? Hai rubato a {padrone}! Ohé, gente! Al ladro!",
		],
		"furto_altrui_sospetto": [
			"Mh. Quella non è roba tua, campione. Io non ho detto niente. Per ora.",
			"Ho visto, eh. Ho visto. Dal banco si vede tutto, anche quando sembro distratto.",
		],
		"grave_aggressivo": [
			"Tu! Stammi lontano! Ho una bottiglia in mano e non ho paura di romperla!",
			"Assassino! Fuori dal mio paese, prima che ti spacchi una sedia in testa!",
		],
		"grave_fuga": [
			"Aiuto! È lui! Rosa! Chiudi la porta! Aiuto!",
			"Via, via, via! Scappate tutti! Io sono già scappato!",
		],
		"grave_terrore": [
			"N-no... non farmi niente. Ti do la cassa. Cioè, quello che resta. Ma non farmi niente.",
			"Io non ho visto niente. Niente. Sono un povero oste, ho solo un bicchiere...",
		],
		"ingombrante": [
			"Quello in tasca non ci sta, campione. Tieni premuto E e spostalo, come faccio io con le botti.",
			"Troppo grosso per la tasca. Tienilo con E premuto e portalo a spalla. Ai miei tempi lo portavo con un dito.",
		],
		"insistenza": [
			"Ohé, campione, me l'hai già chiesto. Sei come la goccia del rubinetto della cantina: tic, tic, tic.",
		],
		# insulti pesanti
		"insulto_pesante_caccia": [
			"Cosa hai detto? Fuori dalla porta, subito, prima che ti ci butti io. E ho ancora un buon braccio.",
			"Ripetilo e ti levo la sedia da sotto. Fuori, campione. Anzi, non campione: fuori e basta.",
		],
		"insulto_pesante_ferito": [
			"...Non c'era bisogno, sai. Io ti avevo anche offerto da bere.",
			"Eh. Fa male, questa. Più delle barzellette che non ridono.",
		],
		"insulto_pesante_gelo": [
			"Bene. Adesso so chi sei. Il bicchiere per te è chiuso.",
			"Ho capito. Abbiamo finito. Il conto te lo faccio pagare doppio, prima o poi.",
		],
		# intenzioni verso il giocatore
		"intento_chiama": [
			"Ehi, campione! Fermati un momento, che ti devo dire una cosa!",
		],
		"intento_chiede": [
			"Senti, se ti capita tra le mani {oggetto}, a me servirebbe proprio. Te lo pago in bicchieri.",
			"Campione, una cosa: se trovi {oggetto}, pensa a me. La Rosa mi ha chiesto di procurarlo e io non so dove sbattere la testa.",
		],
		"intento_corte": [
			"Senti... stasera alle {ora} sono all'osteria, al tavolo in fondo. Se passi mi fa piacere. Ecco, l'ho detto.",
			"Alle {ora}, stasera, ti offro un bicchiere io. Non come oste. Come Gigi. Capito?",
		],
		"intento_gioca": [
			"Dopo una partita a carte? Io sono in piazza. Ma non giochiamo i soldi, eh. Quelli no.",
			"Vieni a giocare con me, dopo? Ti insegno un giochino con le carte. Uno che sparisce. Eh eh.",
		],
		"intento_grazie": [
			"Ohé, campione! Ti devo un grazie: non mi scordo che {motivo}. Hai credito al banco. Poco, ma ce l'hai.",
		],
		"intento_invito": [
			"Stasera verso le {ora} vieni all'osteria. Ti racconto la storia della trota, quella completa.",
		],
		"intento_maldicenza": [
			"E stai attento a {chi}, eh. Si dice che {voce}. Io non l'ho detto, l'ha detto il banco.",
			"Senti un consiglio da amico: occhio a {chi}. Pare che {voce}. Ai miei tempi certa gente la si guardava di sbieco.",
		],
		"intento_pace": [
			"Senti, tra noi è andata male. Ma io non tengo il broncio, mi stanca le guance. Pace?",
		],
		"intento_ritrovo": [
			"Lo sai? Stasera alle {ora} c'è la {cosa}. Vieni, che c'è tutto il paese e io faccio il buttafuori.",
			"Stasera c'è la {cosa}, verso le {ora}. Non mancare, che senza pubblico le mie barzellette appassiscono.",
		],
		"intento_sfuriata": [
			"Te lo dico chiaro, una volta sola: {motivo}, e non mi è andata giù. Neanche col bicarbonato.",
		],
		"intento_sospetto": [
			"Te lo dico in faccia: da quando è sparita {cosa}, guardo te. Se c'entri, al banco lo vengo a sapere.",
			"Senti, campione: {cosa} non c'è più. E da allora mi viene in mente la tua faccia. Strano, eh?",
		],
		"intruso": [
			"Ohé! E tu da dove sei entrato? Questa non è l'osteria, è casa mia! Fuori, campione!",
		],
		"intruso_amico": [
			"Oh, sei tu! Entra, entra. Siediti dove vuoi, tranne sulla sedia della Rosa.",
			"Ah, campione! Fai come a casa tua. Ma le scarpe, eh. Le scarpe.",
		],
		"invito_no": [
			"Peccato, campione. Ti tengo il bicchiere, tanto lo asciugo comunque.",
		],
		"invito_si": [
			"Bene! Ti aspetto. Preparo la barzelletta nuova. Cioè, quella vecchia, raccontata meglio.",
		],
		# lamentele
		"lamentela:bagno": [
			"Scusa un momento, campione. La natura chiama, e io sono un uomo che risponde.",
			"Ohé, mi scappa. Ai miei tempi tenevo fino a sera. Adesso fino alla prossima barzelletta.",
		],
		"lamentela:divertimento": [
			"Mi annoio. Neanche le carte mi divertono più. Soprattutto quando perdo. Cioè sempre.",
		],
		"lamentela:energia": [
			"Ho sonno. Mi addormenterei in piedi dietro al banco, come i cavalli.",
		],
		"lamentela:fame": [
			"Mi brontola la pancia più della Rosa. Quasi.",
		],
		"lamentela:igiene": [
			"Dovrei lavarmi. Ho l'odore della cantina e della stufa insieme. Profumo d'osteria, dicono.",
		],
		"lamentela:scopo": [
			"A volte mi chiedo a cosa servo. Poi guardo il bicchiere e penso: ad asciugarlo. Mah.",
		],
		"lamentela:sete": [
			"Ho la gola secca come il fondo di una botte vuota.",
		],
		"lamentela:socialita": [
			"Nessuno al banco. Le barzellette me le racconto da solo, e rido pure. Ma non è uguale.",
		],
		# minacce
		"minaccia_fredda": [
			"Hai finito? Allora vai. E non tornare, che la porta per te è chiusa.",
		],
		"minaccia_paura": [
			"Va bene! Va bene! Non toccarmi, che ho le ossa di vetro. Me ne vado, non ho visto niente.",
		],
		"minaccia_sfida": [
			"Ah sì? Vieni avanti, che ai miei tempi ho buttato fuori gente più grossa di te. Con la scopa.",
		],
		# il mondo nelle battute
		"mondo_agitato": [
			"Ohé, calmati! Mi fai tremare il bicchiere solo a guardarti.",
			"Ma cos'hai, il ballo di San Vito? Siediti, che mi fai girare la testa.",
		],
		"mondo_arma_addosso": [
			"Bella, {arma}. Ma qui la cosa più pericolosa è il mio vino della damigiana. Mettil((o|a)) via.",
		],
		"mondo_arma_casa": [
			"Con {arma} in casa mia? No, campione. Fuori, e lascia((lo|la)) sullo zerbino.",
			"Ohé! In casa mia {arma} non entra. Neanche tu, se te l((o|a)) porti dietro.",
		],
		"mondo_arma_freddo": [
			"Prima cosa: {arma} tienil((o|a)) bass((o|a)). Ai miei tempi chi sventolava certa roba finiva in caserma.",
			"Abbassa {arma}, campione. Qui l'unica cosa che si punta è il dito sul conto.",
		],
		"mondo_arma_paura": [
			"Metti via {arma}, per favore. Finché ce l'hai in mano io parlo solo col bicchiere.",
			"N-no, prima metti giù {arma}. Poi parliamo. Poi, eh.",
		],
		"mondo_attrezzo": [
			"Ohé, con {arma} in giro! Bravo, il lavoro nobilita. Me l'hanno detto, non ho mai controllato.",
		],
		"mondo_brillo": [
			"Eh eh, hai già fatto un giro da qualche parte, eh? Spero da me, che almeno incassavo.",
			"Hai l'occhio lucido, campione. Te lo dice uno che di occhi lucidi se ne intende.",
		],
		"mondo_complice": [
			"Ah, anche tu ti curi così? Ognuno ha la sua medicina. La mia sta in cantina.",
			"Eh eh, vedo vedo. Non dico niente. Al banco non si giudica, si versa.",
		],
		"mondo_evento": [
			"Lo sai? Pare che {voce}. Me l'hanno detto in tre stamattina, quindi dev'essere vero. O tre volte falso.",
		],
		"mondo_fatto": [
			"Che puzza di erba bruciata. E quegli occhi... Non è roba mia, campione, eh. Io servo vino.",
			"Hai gli occhi rossi come la Barbera. Ma la Barbera, almeno, si beve.",
		],
		"mondo_ferito": [
			"Ma sei ferito! Siediti qui, che chiamo qualcuno. Il dottore, mica la Rosa. Anzi, anche la Rosa.",
		],
		"mondo_impegno": [
			"Ho poco tempo, campione: alle {ora} ho da fare: {impegno}. Il dovere chiama. Anche se io non rispondo mai al primo squillo.",
		],
		"mondo_impegno_ora": [
			"Mi prendi in mezzo, campione: {impegno}. Due minuti e sono tuo. Due minuti da oste, cioè venti.",
		],
		"mondo_impegno_ritardo": [
			"Madonna, sono in ritardo: {impegno}. Lo dico alla Rosa che è colpa tua. Non ti offendi, vero?",
		],
		"mondo_legame_coppia": [
			"Lo sai che io e {chi} stiamo insieme? Lo sa anche il gatto dell'osteria.",
			"Io e {chi}, eh. Coppia fissa. Come briscola e tressette: si litiga, ma si gioca insieme.",
		],
		"mondo_legame_cotta": [
			"Non dirlo in giro, ma {chi}... quando entra al Cervo il vino mi va di traverso.",
			"Zitto, eh: {chi} mi fa un certo effetto. Alla mia età. Ridicolo, lo so.",
		],
		"mondo_lungo_avviso": [
			"Nel bosco di notte non andarci, campione. C'è quello lungo. Ti chiama con la voce di chi ti vuole bene. Non rispondere.",
			"Senti uno che di barzellette ne racconta tante: questa non è una barzelletta. Di notte, nel bosco, c'è il lungo. Stai a casa.",
		],
		"mondo_lungo_visto": [
			"Hai la faccia bianca come il grembiule della Rosa. Eri nel bosco stanotte, vero? L'hai visto anche tu. Non tornarci.",
			"Non dire niente. Si vede negli occhi. Il lungo l'hai incontrato. Bevi questo, e non parlarne più.",
		],
		"mondo_malato": [
			"Hai una faccia color polenta andata a male. Cos'hai mangiato? Non dirmi gli agnolotti, eh.",
		],
		"mondo_nebbia": [
			"Che nebbia. Stamattina ho salutato la fontana. Mi ha risposto meglio di certi clienti.",
		],
		"mondo_niente": [
			"Niente di niente. L'ultima novità è stata la mia barzelletta nuova, e non ha riso nessuno.",
		],
		"mondo_notte": [
			"Ohé, a quest'ora? Gli onesti dormono e i furbi pure. Tu cosa sei?",
		],
		"mondo_pipi": [
			"Ohé! Lì no! C'è il gabinetto dietro l'osteria, è gratis! Quasi l'unica cosa gratis!",
			"Ma che schifo, campione! Ai miei tempi ti tiravano le orecchie fino a Torino.",
		],
		"mondo_ricordo_bene": [
			"E guarda che non me lo scordo, che {motivo}. Al banco hai il bicchiere prenotato.",
		],
		"mondo_ricordo_male": [
			"E non pensare che io mi sia scordato che {motivo}. Rido tanto, ma la memoria ce l'ho.",
		],
		"mondo_sereno": [
			"Che sole! Giornata da tavolino fuori. Peccato che la Rosa dica che fa freddo. La Rosa ha sempre freddo.",
		],
		"mondo_strafatto": [
			"No, no, in quello stato con te non ci parlo. Vai dal dottore, o almeno sotto la fontana.",
			"Campione, sei messo male. Peggio di me dopo la castagnata. Fatti vedere da qualcuno, davvero.",
		],
		"mondo_ubriaco": [
			"Stai in piedi per scommessa, campione. Vai a dormire, e non dire che ti ho servito io.",
			"Ohé, ondeggi come una barca. A casa, a nanna. E domani acqua e limone.",
		],
		"mondo_velato": [
			"Cielo grigio. Il tempo cambia. Me lo dicono le ginocchia, e le ginocchia non sbagliano.",
			"Coperto, eh. Giornata da stufa e da vino caldo. Cioè, giornata da osteria.",
		],
		# morti e soccorsi
		"morto_corre": [
			"Madonna... {morto}! Gente! Correte, c'è un morto! Rosa!",
		],
		"morto_denuncia": [
			"{chi}! Corra, per carità: {morto} è a terra e non respira più! Non è uno scherzo, glielo giuro!",
			"{chi}! Presto, venga: {morto}... è a terra, non si muove. Non ho mai visto una cosa così.",
		],
		"morto_denuncia_colpevole": [
			"{chi}! Hanno ammazzato {morto}! È stato {colpevole}, l'ho visto io, con questi occhi!",
			"{chi}, venga subito! {colpevole} ha ammazzato {morto}! Io ero lì, giuro su tutte le mie barzellette!",
		],
		"morto_saputo": [
			"Cosa? {morto}? Oh, Madonna. Vengo. Nessuno tocchi niente, eh.",
			"No... {morto}? Non può essere. Fatemi vedere. Rosa, chiudi l'osteria.",
		],
		"morto_trovato": [
			"No... no, no. Svegliati. Dai. È una barzelletta brutta, questa. Svegliati.",
			"Oh Signore... Non respira. Non respira più.",
		],
		# mostrare oggetti
		"mostra_curioso": [
			"Fammi vedere... {oggetto}. E dove l'hai pescat((o|a)), una cosa così? Più bell((o|a)) della mia trota.",
			"Ohé, {oggetto}! Ai miei tempi ne avevo un((o|a)) anch'io. O forse era un'altra cosa. Dove l'hai pres((o|a))?",
		],
		"mostra_di_altri": [
			"Quello è di {padrone}. Io non l'ho visto, non lo vedo e non lo vedrò.",
			"Roba di {padrone}, campione. Riportagliela, che se lo viene a sapere al banco ne parliamo per un mese.",
		],
		"mostra_niente": [
			"E cosa dovrei dirti? Mai visto prima. Sembra un soprammobile della Pina.",
			"Boh. Non so cosa sia. Lo appenderei sopra il banco, vicino alla trota.",
		],
		"mostra_prova_cede": [
			"...Va bene. Sì, è quello che pensi. Ma non qui, con le orecchie del bancone. Un'altra volta.",
			"Eh. Lo sapevo che prima o poi... Non adesso, campione. Ti prego. Non adesso.",
		],
		"mostra_prova_nega": [
			"Mai visto. Non so cos'è, non so di chi è, e ho un bicchiere da asciugare.",
			"Cos'è, un indovinello? Non lo so. Le barzellette le faccio io, gli indovinelli no.",
		],
		"mostra_prova_turbato": [
			"Dove l'hai preso? Mettilo via. Subito. Prima che entri qualcuno.",
			"Ohé... quello lì... mettilo in tasca, campione. E non farlo vedere alla Rosa. Per carità.",
		],
		"mostra_regalo": [
			"Quello te l'ho dato io! Tienilo da conto, eh. È una delle poche cose che regalo.",
			"Ah, il mio regalo! Lo porti ancora. Mi commuovo. Dev'essere la cipolla.",
		],
		"niente_voci": [
			"Voci? Oggi niente. Il paese è muto come il Tóni a messa.",
			"Niente da raccontare, campione. Il bancone oggi ha sentito solo me, e io mi conosco già.",
		],
		# nomi
		"nome_affari": [
			"Ah, sono affari tuoi? Va bene. Io intanto mi tengo i miei dubbi in fresco, come il bianco.",
			"Come vuoi. Ma un oste che non sa i nomi è come una trota senz'acqua.",
		],
		"nome_ancora_altro": [
			"{tuo_nome}?! Un altro nome? Ma quanti ne hai? Ti faccio una tessera, come al giovedì.",
			"Adesso {tuo_nome}? Campione, hai più nomi tu che io barzellette.",
		],
		"nome_cambiato": [
			"Ah, quindi mi hai detto una frottola. Bravo, campione. Me lo segno vicino al conto.",
		],
		"nome_confermato": [
			"Mh. Allora al banco hanno capito male. Succede, con il vino che gira.",
			"Ah, va bene. Qualcuno ha sentito storto. Non io, eh. Gli altri.",
		],
		"nome_confermato_no": [
			"Sì, sì. E io sono il Papa. Eh eh.",
			"Certo, certo. E la mia trota era lunga due metri.",
		],
		"nome_diverso_subito": [
			"{tuo_nome}? Strano. Giovedì, alle carte, ti chiamavano {sentito}.",
		],
		"nome_dubbio": [
			"Aspetta un momento. Con me sei {tuo_nome}, al banco sei {sentito}. Allora, come ti chiami davvero?",
			"Ohé, campione: io ho capito {tuo_nome}, ma in giro dicono {sentito}. Mettiamoci d'accordo, che mi confondo.",
		],
		"nome_gia_preso": [
			"{tuo_nome}? Qui {tuo_nome} è già un altro, e beve il bianco. Tu come ti chiami davvero?",
			"Eh eh, {tuo_nome}? Ne abbiamo già uno, di {tuo_nome}. Due sarebbero troppi. Il nome vero?",
		],
		"nome_non_capito": [
			"Come? Il nome, dico. Parla forte, che il vino mi tappa le orecchie.",
			"Eh? Non ho capito. Ripeti, campione, piano.",
		],
		"nome_ricevuto": [
			"{tuo_nome}. Bel nome. Più bello di Gigi, ma non dirlo a mia madre buonanima.",
		],
		"nome_ricevuto_sentito": [
			"Ah, allora sei proprio {tuo_nome}! Me l'avevano detto al banco. Una volta tanto ci hanno preso.",
		],
		"nome_rifiuto": [
			"Non me lo dici? Va bene, forestiero. Al banco si beve anche senza nome. Si paga uguale, però.",
		],
		"nome_soprannome_no": [
			"Un soprannome. Sì, come no. Io allora sono il Grande... niente. Lascia stare.",
			"Un soprannome, dice. Ai miei tempi si diceva un nome finto.",
		],
		"nome_soprannome_si": [
			"Un soprannome. Va bene, anch'io ne ho qualcuno. Non te li dico.",
			"Ah, un soprannome! Allora ci credo. Qui ne hanno tutti uno. Il mio è meglio non saperlo.",
		],
		"nome_volgare": [
			"Questa è più brutta delle mie barzellette, e ce ne vuole. Il nome vero, dai.",
		],
		"non_ci_credo": [
			"{persona}? Ma va'. Questa è da dopo la terza grappa.",
		],
		# obiettivi
		"obiettivo": [
			"Ho in ballo una cosa: {obiettivo}. Adesso tocca a questo: {passo}. Piano piano, come la lumaca e la trota.",
			"Sto lavorando a una cosa: {obiettivo}. Il prossimo passo è {passo}. Non dirlo alla Rosa, che vuole fare lei.",
		],
		"obiettivo_aiuto": [
			"Era proprio quello che mi mancava! Grazie, campione. Hai un bicchiere in sospeso.",
			"Ohé, grazie! Me lo segno. Non sul conto, sul cuore.",
		],
		"obiettivo_aiuto_pagato": [
			"Proprio quello che serviva! Tieni, {soldi}. Il lavoro si paga, anche quando la cassa piange.",
			"Grazie, campione. Ecco {soldi}. Non contarli davanti alla Rosa.",
		],
		"obiettivo_aiuto_pieno": [
			"Grazie, davvero, ma adesso non so dove metterlo. Ho la soffitta piena e le tasche pure.",
			"Bel pensiero, campione. Ma non ho posto. Tienilo tu per un po'.",
		],
		"obiettivo_bloccato": [
			"Vorrei {obiettivo}, ma sono fermo. Mi manca {oggetto}. Come la barzelletta senza il finale.",
			"Ci sto provando: {obiettivo}. Ma senza {oggetto} non vado avanti. Tu ne sai qualcosa?",
		],
		"obiettivo_fallito": [
			"Volevo {obiettivo}. Niente da fare, è andata storta. Come il giovedì a carte.",
			"Ci ho provato, a {obiettivo}. Non è andata. Ci dormo sopra e ci penso domani.",
		],
		"obiettivo_manca": [
			"Sto dietro a {obiettivo}. Ma prima mi serve {oggetto}. Se lo vedi in giro, fischia.",
			"Ho una cosa per le mani: {obiettivo}. Prima però devo trovare {oggetto}. Dove, non lo so.",
		],
		"occupato": [
			"Un attimo, campione, che ho le mani occupate. Finisco e sono tuo.",
			"Adesso no, che se mi distraggo sbaglio tutto. Come le barzellette.",
		],
		# offerte di roba
		"offerta_indignato": [
			"Per chi mi hai preso? Io vendo vino onesto, non quella roba. Tienila e girami al largo.",
			"Ohé! Quella roba lì nella mia osteria no. Vattene, prima che chiami il Cuccurullo.",
		],
		"offerta_no": [
			"No, grazie, campione. Io resto fedele al vino. È l'unico che non mi tradisce.",
			"Meglio di no. Ho già abbastanza problemi con la Rosa da sobrio.",
		],
		"offerta_si": [
			"E va bene, un goccio. Un goccio solo. Poi un altro, ma solo un goccio.",
			"Non dico mai di no a un cliente. Soprattutto quando offre lui. Eh eh.",
		],
		# opinioni
		"opinione@su=aldo": [
			"{persona}? Il Cavaliere. Quando entra al Cervo si toglie il cappello, ma non si toglie l'aria da sindaco.",
			"{persona}? Paga col timbro, se potesse. Brav'uomo, però. Ride alle barzellette solo in campagna elettorale.",
		],
		"opinione@su=bill": [
			"{persona}? Mi chiede un euro tutte le mattine. Io gli do mezzo bicchiere. Siamo pari da quando è tornato.",
			"{persona}? Uno strano. Gira attorno alla fermata come un gatto. Ma quando racconto la trota, lui ascolta.",
		],
		"opinione@su=chiara": [
			"{persona}? La maestra. Brava ragazza, troppo seria. Le ho raccontato tre barzellette e mi ha corretto la grammatica.",
			"{persona}? Una che legge tanto. Al banco ordina sempre la camomilla. In un'osteria! Coraggio, eh.",
		],
		"opinione@su=cuccurullo": [
			"{persona}? L'appuntato. Quando entra lui io asciugo il bicchiere più forte. Per fare vedere che lavoro.",
			"{persona}? Uno che sbadiglia in divisa. Simpatico, a modo suo. Non ride mai, ma sbadiglia con stile.",
		],
		"opinione@su=ettore": [
			"{persona}? Il dottore. Al giovedì ha una fortuna sfacciata. Lui dice statistica. Io dico che mi rovina.",
			"{persona}? Una gran testa. Ti cura la tosse e poi ti vince lo stipendio a briscola. Medico completo.",
		],
		"opinione@su=michele": [
			"{persona}? Un bravo bambino. Silenzioso. Troppo, per uno della sua età. Gli offro la gazzosa e mi guarda come un vecchio.",
			"{persona}? Gira tanto, quel ragazzino. Anche a ore strane. Ma non sono affari miei, eh.",
		],
		"opinione@su=nino": [
			"{persona}? Eh... un bambino sveglio. Sveglio. Ti ho mai raccontato della trota?",
			"{persona}? Bravo bambino, bravo. Gli do una caramella ogni tanto, come a tutti. A tutti, eh. Parliamo d'altro.",
		],
		"opinione@su=pina": [
			"{persona}? Conta i soldi anche nel sonno. Brava donna, brava donna. Basta, eh.",
			"{persona}? Il negozio, il quaderno... Lavora tanto. Le voglio bene come a tutti. Cosa ti verso?",
		],
		"opinione@su=toni": [
			"{persona}? Il Tóni scende dal pascolo e ordina un bianco senza dire una parola. Il mio cliente più riposante.",
			"{persona}? Uomo di montagna. Puzza di capra e ha il cuore d'oro. In quest'ordine.",
		],
		"opinione_rifiuto": [
			"Opinioni? Dietro al banco si sente tutto e non si dice niente. È la prima regola dell'oste.",
		],
		"opinione_se_stesso": [
			"Io? Un oste vecchio con tre barzellette e una trota. Ma le racconto con passione.",
		],
		# parolacce
		"parolaccia_basta": [
			"Adesso basta, campione. Con quella bocca vai a sciacquarti alla fontana. Buona giornata.",
			"No, no. Così non ci parlo. Torna quando hai finito il vocabolario.",
		],
		"parolaccia_niente": [
			"Eh. Ci sta. Certe giornate si commentano solo così.",
			"Ohé, quando ci vuole ci vuole. Anch'io, il venerdì, ne dico di belle.",
		],
		"parolaccia_offeso": [
			"Ohé! Le parole sporche lasciale fuori, che la Rosa ha appena lavato il pavimento.",
		],
		"parolaccia_ride": [
			"Eh eh eh! Dilla più forte, che la sentano anche al tavolo in fondo. La pensano tutti così.",
		],
		# battute al passaggio
		"passa_accovacciato": [
			"Ohé, cosa fai lì piegato? Hai perso una moneta? Se la trovi, è mia.",
			"Campione, tutto bene là sotto? Ai miei tempi così ci si metteva per allacciarsi le scarpe.",
			"Piegato così ti viene il mal di schiena. Te lo dico per esperienza: io ce l'ho da quando sono nato.",
		],
		"passa_amico": [
			"Oh, guarda chi c'è! Il mio cliente preferito!",
			"Ohé, eccoti! Ho una barzelletta nuova, passa che te la racconto.",
		],
		"passa_amico_nome": [
			"Oh, {tuo_nome}! Ti tengo il posto al banco!",
			"{tuo_nome}! Eccolo lì! Eh eh.",
			"Ciao {tuo_nome}! Ho asciugato il tuo bicchiere. Quello solito.",
		],
		"passa_corsa": [
			"Dove corri? La corriera è passata ieri!",
			"Ohé, rallenta! Che se cadi ti tocca la grappa, fuori e dentro.",
			"Piano, campione! Tanto il vino non scappa.",
		],
		"passa_notte": [
			"A quest'ora in giro? Ai miei tempi sì, adesso è ora di nanna.",
			"Ohé, nottambulo! Occhio al bosco.",
			"Buonanotte, campione. A casa, eh.",
		],
		"passa_rancore": [
			"Toh. Ancora tu. Che fortuna.",
			"Passa, passa. Che è meglio.",
		],
		"passa_saluto": [
			"Ciao, campione!",
			"Ohé, buongiorno!",
		],
		"passa_saluto_nome": [
			"Ciao, {tuo_nome}!",
			"Salve salve, {tuo_nome}!",
			"{saluto}, {tuo_nome}! Eh eh. Sempre in giro, eh?",
		],
		# porta di casa
		"porta_chiede": [
			"Sì? Chi è? Se è per un caffè, l'osteria è di là.",
		],
		"porta_entra": [
			"Prego, entra pure. Attento al gradino, che è storto da quando l'ho messo io.",
		],
		"porta_ostile": [
			"Vattene! Per te la porta resta chiusa. Come la cassa il venerdì.",
		],
		"porta_rancore": [
			"Non apro, campione. Non dopo che {motivo}. Neanche per un bicchiere.",
		],
		"porta_rifiuta": [
			"Adesso non è il momento, campione. Passa all'osteria, che lì ci sono sempre.",
		],
		"presentazione": [
			"Non ci conosciamo, mi pare. Io sono {nome}, l'oste. Quello simpatico. L'altra è la Rosa.",
		],
		"presentazione_no": [
			"Chi sono io? Uno che non si presenta a chi non si presenta. Eh eh.",
			"Non sono affari tuoi, campione. Prima bevi qualcosa, poi ci presentiamo.",
		],
		"promessa_no": [
			"Pazienza, campione. Mi arrangio, come sempre. Come la trota nell'acqua bassa.",
			"Va bene, niente. Chiederò alla Rosa. Così mi rimprovera anche.",
		],
		"promessa_si": [
			"Ti ringrazio, campione. Ci conto, eh. Più di quanto conto i soldi.",
			"Bravo! Allora ci conto. E se non lo fai, ti racconto la trota tre volte.",
		],
		"ripetuto": [
			"Te l'ho già detto, campione. Ripeterlo non lo rende più divertente. Lo so per esperienza.",
			"Sempre la stessa cosa? Sei peggio di me con la trota.",
			"Già detto, già fatto, già bevuto. Andiamo avanti.",
		],
		# risse
		"rissa_a_terra": [
			"Ohi... ohi ohi. Ai miei tempi... ohi.",
			"Ugh... la schiena... Rosa...",
		],
		"rissa_attacca": [
			"Ah sì? Adesso te le do io, campione! Ai miei tempi ero un toro!",
			"Basta! Adesso le prendi! Ho portato su botti più pesanti di te!",
		],
		"rissa_avverte": [
			"Ohé! Giù le mani, o chiamo mezzo paese!",
		],
		"rissa_difende": [
			"Lascialo stare, vigliacco! Prenditela con uno della tua taglia! Cioè, non con me.",
		],
		"rissa_fuga": [
			"Aiuto! Mi ammazza! Rosa, apri la porta!",
		],
		"rissa_ostile": [
			"Fuori di qui, delinquente! Fuori, e non farti più vedere al Cervo!",
			"Vattene, attaccabrighe! Da me si beve, non si mena!",
		],
		# roba d'altri
		"roba_posa": [
			"Ehi, campione! Rimetti {oggetto} dov'era, che è di {padrone}. Io conto fino a tre. Uno...",
		],
		"roba_posa_mia": [
			"Ohé, quell((o|a)) è ((mio|mia))! Rimetti {oggetto} dov'era, che conosco ogni graffio.",
		],
		"roba_riporta": [
			"Ehi! {oggetto} non è tuo, è di {padrone}. Torna indietro, campione, che ti ho visto.",
		],
		"roba_riporta_mia": [
			"Ohé! Dove te ne vai con {oggetto}? È roba mia! Torna qui subito!",
			"Ehi, campione! {oggetto} è roba mia! Rimetti tutto dov'era, che non è mica il banco dei regali!",
		],
		"roba_tornata": [
			"Ecco. Così mi piace. E che non succeda più, eh.",
		],
		# saluti
		"saluto": [
			"{saluto}! Siediti, campione. Il bicchiere è asciutto, la barzelletta è pronta.",
			"Ohé, {saluto}! Sai qual è il colmo per un oste? No? Neanche io. La sto ancora inventando.",
		],
		"saluto@bassa": ["{saluto}. Oggi le barzellette sono in cantina. Anche l'umore."],
		"saluto@casa": ["Oh, {saluto}! In casa mia? Qui non si serve, ma un caffè lo scaldo. Senza dirlo alla Rosa."],
		"saluto_nome_dubbio": [
			"{saluto}, {tuo_nome}. O come ti chiamano gli altri. Io mi tengo questo, per ora.",
		],
		"sbronza_canto": [
			"♪ Osteria numero mille... paraponziponzipò... ♪ Questa la Rosa non la vuole sentire!",
			"♪ La trota nel torrente... la guarda e se ne va... ♪ L'ho scritta io! Eh eh!",
			"Un brindisi! Al Grande... al grande Gigi! Che nessuno lo applaude mai!",
		],
		"scopo_vita": [
			"Se proprio vuoi saperlo: {scopo}. Ridi pure, io lo faccio sempre.",
			"Il mio sogno? {scopo}. E una barzelletta che faccia ridere almeno una persona. Una.",
		],
		"scopo_vita_no": [
			"Che domande, campione. Campare, asciugare il bicchiere e arrivare a giovedì.",
			"Lo scopo della vita? Ai miei tempi non se lo chiedeva nessuno. Si lavorava e la sera si beveva.",
		],
		# risposte scritte
		"scritto_chi": [
			"Di chi parli? Fammi un nome, campione, che qui ci chiamiamo tutti per soprannome.",
			"Chi? Dimmi il nome, che di facce ne vedo cento al giorno. Dieci. Va be', le solite cinque.",
		],
		"scritto_dove": [
			"Dove, di preciso? Qui di posti ce n'è più d'uno, anche se sembrano tutti uguali con la nebbia.",
			"Quale posto? Dammi un'indicazione, che io conosco solo la strada tra il banco e la cantina.",
		],
		"scritto_non_capisce": [
			"Eh? Non ti seguo, campione. Ripeti piano, come si fa con i vecchi.",
			"Non ho capito un'acca. E l'acca in osteria non si serve.",
		],
		"scritto_non_conosci": [
			"E chi sarebbe? Tu qui non conosci nessuno con quel nome. Me ne accorgerei, al banco.",
			"Quello lì? Non l'hai mai visto, campione. Non provare a farmi fesso, che ci riesco da solo.",
		],
		"scritto_non_ora": [
			"Di questo adesso non parlo. Ripassa più tardi, magari col bicchiere in mano mi torna la parola.",
			"Ohé, ora no. Di questo non ho niente da dirti. Ma sai quella della trota?",
		],
		"scritto_si_o_no": [
			"Allora? Sì o no? Come al giovedì: o vai o passi.",
			"Non ho capito, campione. È un sì o un no? Un forse non vale.",
		],
		"scuse_accettate": [
			"Va bene, campione. Pace fatta. Il primo bicchiere lo paghi tu, però.",
		],
		"scuse_fredde": [
			"Le scuse sono gratis, campione. I fatti si pagano. Vedremo.",
		],
		# chi chiede conto della roba d'altri
		"sfida_al_padrone": [
			"Come vuoi. Vorrà dire che lo chiedo a {padrone}. Al banco passa tutti i giorni.",
			"Va bene, non me lo dici. Ma {padrone} prima o poi entra al Cervo, e allora ne parliamo.",
		],
		"sfida_chiede": [
			"Ohé, un momento: {oggetto} è di {padrone}. Come mai ce l'hai tu?",
			"Campione, ma quello non è di {padrone}? Spiegami un po' come ce l'hai in mano.",
		],
		"sfida_chiede_mio": [
			"Fermo lì: {oggetto} è roba mia. Come mai ce l'hai tu? Non dirmi che te l'ha dato la Rosa.",
			"Ohé, ma {oggetto} è ((mio|mia))! Dove l'hai pres((o|a)), campione?",
		],
		"sfida_colto_casa": [
			"Da {padrone}? E cosa ci facevi lì, il cameriere? Che io lo so, il mestiere: non si entra senza grembiule.",
			"Ah, da {padrone}. E cosa ci facevi tu, da {padrone}? Spiegami questa, che è meglio delle mie.",
		],
		"sfida_colto_cero": [
			"{luogo}? Ci sono passato anch'io, {luogo}, e per terra c'erano solo foglie e un tappo.",
			"{luogo}, eh? Strano. Io {luogo} c'ero, e non ho visto niente. E io vedo tutto.",
		],
		"sfida_colto_contraddice": [
			"Aspetta. Prima mi hai raccontato un'altra storia. Mettiti d'accordo con te stesso, campione.",
			"Ohé, ma prima hai detto tutt'altro. Le bugie hanno le gambe corte. Come me.",
		],
		"sfida_colto_io": [
			"Io? Io non ti ho dato proprio niente. Al massimo un bicchiere, e te l'ho fatto pagare.",
			"Te l'avrei dato io? Campione, io non regalo neanche le barzellette. Cioè, quelle sì.",
		],
		"sfida_colto_versione": [
			"Strano. A {chi} hai raccontato un'altra storia. Al banco le storie si incrociano, sai?",
			"Ah sì? Perché {chi} mi ha detto che a lui l'hai raccontata diversa. Chi ha ragione?",
		],
		"sfida_crede": [
			"Ah, ecco. Allora niente, campione. Facciamo finta che non ho chiesto.",
			"Va bene, ti credo. Ho la faccia di uno che crede a tutto. È il mestiere.",
		],
		"sfida_crede_mio": [
			"Trovat((o|a)), dici. Sarà. Ma è ((mio|mia)), campione: me ((lo|la)) ridai?",
			"Va bene, l'hai trovat((o|a)). Però è ((mio|mia)). Dammel((o|a)), e ti offro un bicchiere per il disturbo.",
		],
		"sfida_dico_dato": [
			"Me l'ha dat((o|a)) {padrone}, giuro. Chiedi a lui, al banco ci viene tutte le sere.",
			"Regalo di {padrone}. Per il compleanno. Non il mio, ma regalo uguale.",
		],
		"sfida_dico_mio": [
			"È ((mio|mia)), da sempre. Ce l'ho da prima che tu nascessi. Più o meno.",
			"Ma è ((mio|mia))! Chiedi alla Rosa. Anzi no, non chiederle niente.",
		],
		"sfida_dico_rendo": [
			"Hai ragione, hai ragione. Tieni. Io non ho visto niente, neanche me stesso.",
			"Va bene, ecco. Tieni. Facciamo finta che era una barzelletta.",
		],
		"sfida_dico_rifiuto": [
			"Non sono affari tuoi. Io non chiedo a te cosa tieni nelle tasche.",
			"Ohé, e a te cosa importa? Bada al tuo bicchiere.",
		],
		"sfida_dico_trovato": [
			"L'ho trovat((o|a)) per terra, dietro l'osteria. Giuro.",
			"Era lì, abbandonat((o|a)). Io l'ho solo raccolt((o|a)). Gesto civico.",
		],
		"sfida_indaga": [
			"Ah sì? E dove, di preciso? Quando? Racconta, che le storie sono il mio mestiere.",
			"Interessante. E dove, esattamente? A che ora? Ai miei tempi si raccontava tutto, con calma.",
		],
		"sfida_insiste": [
			"Non ho capito la risposta, campione. Te l'ho chiesto con le buone: dove l'hai pres((o|a))?",
			"Allora? Dove l'hai pres((o|a))? Io ho pazienza, ma il bicchiere no.",
		],
		"sfida_lascia": [
			"Va bene, va bene. Non ho detto niente. Io non dico mai niente.",
			"Lasciamo stare, campione. Ho già abbastanza grane.",
		],
		"sfida_minaccia": [
			"Mi prendi in giro? Quella è roba mia. Fuori dai piedi, e la prossima volta non rido.",
			"Ohé, basta storie. Quella è mia, e tu da oggi al Cervo non entri. Non finisce qui.",
		],
		"sfida_non_capisce": [
			"Non ho capito, campione. Dimmelo chiaro: dove l'hai pres((o|a))?",
			"Eh? Parla chiaro. Dove l'hai pres((o|a))? Una parola, due al massimo.",
		],
		"sfida_non_ci_credo_su": [
			"{chi}? No, no. {chi} una cosa così non la fa. Neanche ubriaco. E l'ho visto ubriaco.",
			"{chi}? Ma figurati. Lo conosco da quando portava i calzoni corti.",
		],
		"sfida_non_crede": [
			"Mah. Sarà. Io intanto conto i bicchieri.",
			"Sarà, campione. Ma questa è più corta della mia trota.",
		],
		"sfida_restituito": [
			"Ecco, bravo. Così si fa. E adesso un bicchiere per chiudere la questione.",
			"Bene. Tutto a posto. Non è successo niente.",
		],
		"sfida_riporti": [
			"Bravo. Riporta tutto a {padrone}, che ((lo|la)) starà cercando come io cerco le chiavi.",
			"Ecco, riportal((o|a)) a {padrone}. E se ti chiede, io non c'entro.",
		],
		"sfida_vago": [
			"Non sai dove, non sai quando. Comodo, campione. Come le mie scuse alla Rosa.",
			"Nebbia, eh? Ricordi tutto confuso. Strano, perché non hai neanche bevuto.",
		],
		"soccorso_corre": [
			"Oddio! Tieni duro, arrivo! Non morirmi qui, che poi chi beve?",
			"Resisti! Arrivo! Rosa, porta la grappa e un lenzuolo!",
		],
		"soccorso_fatto": [
			"Respira... ecco, così. Piano. Non muoverti, che adesso arriva qualcuno.",
			"Così, bravo. Respira. Sei vivo. Ti offro da bere per tutta la vita. Cioè, per una settimana.",
		],
		# spiegarsi
		"spiega_accetta": [
			"Mh. Va bene, campione, per stavolta passi. Ma il bicchiere lo paghi tu.",
		],
		"spiega_bugia": [
			"Ti ho visto con questi occhi! E adesso mi prendi anche in giro? Al banco non attacca.",
			"Ah, non sei stato tu? Ero lì, campione. A due passi. Con il bicchiere in mano.",
		],
		"spiega_chiede": [
			"Ohé, un momento: {motivo}. Cos'hai da dire? Spiegati, che io ascolto.",
		],
		"spiega_chiede_sentito": [
			"Senti un po': al banco dicono che {fatto}. È vero?",
			"Un momento, campione: in paese dicono che {fatto}. Che mi racconti?",
		],
		"spiega_crede": [
			"Mah. In effetti al banco si gonfia tutto. Va bene, niente.",
			"Sarà come dici tu. Le voci sono come le trote: si allungano a ogni racconto.",
		],
		"spiega_fredda": [
			"Sarà. Io intanto ti tengo d'occhio. Gentilmente, ma d'occhio.",
			"Va bene. Ma il bicchiere per te lo asciugo un po' meno.",
		],
		"spiega_rifiuta": [
			"Troppo comodo, campione. Fuori dai piedi, e niente barzellette per un mese.",
		],
		"spiega_ripreso": [
			"E questo me lo riprendo. Grazie, eh.",
			"Ecco, questo torna a casa. Come me il sabato sera.",
		],
		"spiega_sfida": [
			"Ah sì? Allora fuori dai piedi. E il conto lo lascio aperto.",
			"Bella risposta. Me la segno, vicino alle barzellette che non fanno ridere.",
		],
		"spiega_fiero": ["E lo rifaresti pure? Bravo. Al bancone di gente così non ne servo.", "Almeno sei sincero. È l'unico pregio che ti trovo, e lo cerco ancora."],
		"strafatto_sproloquio": [
			"Zitti... sento i bicchieri che parlano tra loro. Dicono che li asciugo troppo.",
			"Guarda, campione: la trota! Era lunga così! Adesso vola! Vola sopra il campanile!",
			"Ho un trucco. Un trucco grosso. Prendi una carta, una qualsiasi. No, non quella.",
		],
		# tono
		"tono_diretto_bene": [
			"Così si parla, campione. Senza giri. Come una grappa liscia.",
		],
		"tono_diretto_male": [
			"Piano con le parole, campione. Le cose si possono dire anche con un sorriso.",
		],
		"tono_gentile_bene": [
			"Eh, grazie. Fa piacere. Di solito qui si parla solo di conti.",
		],
		"tono_gentile_male": [
			"Sì, sì, gentile. Ma cosa vuoi, alla fine?",
		],
		"tono_scherzo_bene": [
			"Ah! Questa è buona! Me la segno sul quaderno delle barzellette. Pagina una.",
		],
		"tono_scherzo_male": [
			"...Era una battuta? Allora sei peggio di me. E ce ne vuole.",
		],
		# chiacchiere tra abitanti
		"tra_congedo": [
			"Ci vediamo, {chi}. Al banco, al solito posto.",
			"Vado, vado. La Rosa mi aspetta. O mi cerca. Non so quale sia peggio.",
			"Ciao, {chi}! E pensa alla trota.",
		],
		"tra_corte": [
			"Senti, {chi}... stasera un bicchiere all'osteria? Al tavolo in fondo. Così, per chiacchierare.",
			"{chi}, ti va un bicchiere con me, stasera? Ti racconto una barzelletta bella. Una vera.",
		],
		"tra_giu": [
			"Lascia stare, {chi}. Oggi non è giornata. Neanche per le barzellette.",
		],
		"tra_grazie": [
			"{chi}, ti devo un grazie: {motivo}. Hai il bicchiere pagato per una settimana.",
		],
		"tra_grazie_risposta": [
			"Ma figurati, {chi}. Un bicchiere e siamo pari.",
		],
		"tra_impegno": [
			"Scappo, {chi}, che tra poco ho da fare: {impegno}. Il resto della trota te lo racconto dopo.",
		],
		"tra_invito": [
			"Stasera all'osteria, {chi}? Un bicchiere e quattro chiacchiere. Le chiacchiere le offro io.",
		],
		"tra_invito_no": [
			"Stasera no, {chi}. Ho la schiena che mi chiede il letto.",
		],
		"tra_invito_si": [
			"Volentieri, {chi}! A stasera. Ti tengo la sedia buona.",
		],
		"tra_nome_diverso": [
			"{sentito}? Ma a me ha detto che si chiama {nome}! Quel forestiero ha più nomi che camicie.",
			"Ma come {sentito}? Con me era {nome}. Qualcuno racconta balle, e stavolta non sono io.",
		],
		"tra_notte": [
			"Ohé, {chi}, ancora in piedi? Ai miei tempi a quest'ora si cominciava.",
			"{chi}! A quest'ora in giro? Torna a casa, che nel bosco si sentono cose.",
		],
		"tra_pace": [
			"{chi}, senti: tra noi è andata storta. Pietra sopra, e sopra la pietra un bicchiere.",
		],
		"tra_pace_risposta": [
			"Va bene, {chi}. Pietra sopra. E pace.",
		],
		"tra_saluto": [
			"Oh, {chi}! Come va?",
			"Ciao, {chi}. Passi dopo dall'osteria?",
			"{chi}! Hai una faccia da barzelletta. Te ne racconto una.",
		],
		"tra_saluto_amico": [
			"{chi}! Che piacere! Vieni qua, che ti offro qualcosa.",
		],
		"tra_saluto_coppia": [
			"Eccoti, {chi}. Ti aspettavo. Ho anche asciugato il bicchiere.",
		],
		"tra_saluto_cotta": [
			"Ah... ciao, {chi}. Bella giornata, eh? Eh eh.",
			"{chi}! Oh... ciao. Mi è caduto il bicchiere. Non guardare.",
		],
		"tra_segreto": [
			"Senti, {chi}, quella faccenda... {voce}. Bisogna stare più attenti, eh.",
			"{chi}, una parola sola, piano: {voce}. Se ne parla troppo. Teniamo le orecchie aperte.",
		],
		"tra_segreto_zitto": [
			"Zitto, {chi}. Non qui. I muri dell'osteria hanno orecchie. Soprattutto quelli della cucina.",
			"Shh. Dopo, {chi}. Adesso parliamo di trote.",
		],
		"tra_sera": [
			"S'è fatto buio presto, {chi}. Si accende la stufa e si apre il banco.",
			"Che sera, {chi}. Fredda come il bianco in cantina.",
		],
		"tra_sfuriata": [
			"{chi}, te lo dico in faccia: {motivo}. E non mi è andata giù, neanche con la grappa.",
		],
		"tra_sfuriata_risposta": [
			"Ma senti questo... vieni a fare la voce grossa con me?",
		],
		"tra_tempo_nebbia": [
			"{chi}, che nebbia. Ho perso la strada tra il banco e la cantina, e sono dieci passi.",
			"Nebbia fitta, {chi}. Stamattina ho salutato un lampione.",
			"Con questa nebbia le trote nuotano in piazza, {chi}.",
		],
		"tra_tempo_sereno": [
			"Che sole, {chi}. Quasi quasi metto fuori i tavolini. Poi la Rosa li rimette dentro.",
			"Che cielo, {chi}! Giornata da tavolino fuori.",
			"Sole, {chi}. Ai miei tempi con un sole così si andava al torrente.",
		],
		"tra_tempo_velato": [
			"Nuvole basse, {chi}. Il Tóni dice che porta neve. Il Tóni dice sempre neve.",
			"Grigio, eh, {chi}? Mi fanno male le ginocchia. Pioverà.",
			"{chi}, il cielo è del colore del mio grembiule. Sporco.",
			"Coperto. Giornata da vino caldo, {chi}.",
		],
		"tra_voce": [
			"{chi}, questa la sai? Non è una barzelletta, eh: dicono che {voce}. Eh eh. Però fa ridere lo stesso.",
			"{chi}, senti questa: {voce}. Non è una barzelletta. Credo.",
			"Al banco gira voce che {voce}, {chi}. Io riporto e basta.",
		],
		"tra_voce_crede": [
			"Ma pensa, {chi}! E io dietro al banco non me n'ero accorto. Sto invecchiando.",
		],
		"tra_voce_dubbio": [
			"Mah, {chi}. Io non ci credo. Ne ho sentite troppe.",
		],
		"troppo_pesante": [
			"Quello non si alza, campione. Neanche io ai miei tempi, e io ero un toro.",
			"Troppo pesante. Lascia stare, che ti viene l'ernia. Io ne ho due.",
		],
		# voci
		"voce": [
			"Senti questa: {voce}. Al banco l'ho sentita due volte, quindi vale.",
			"Pare che {voce}. Non lo dico io, lo dice il paese. Io asciugo.",
		],
		"voce_a_me": [
			"A me? {persona}? Non ne sapevo niente. Da stasera guardo meglio chi mi sta dietro al banco.",
			"{persona}? A me? Mah. Non mi risulta. Ma ci faccio caso, eh.",
		],
		"voce_da_te": [
			"Ma me l'hai detta tu, campione! Me la rivendi? Al banco non funziona così.",
			"Questa me l'hai raccontata tu. Io non aggiungo niente.",
		],
		"voce_falsa_su_di_me": [
			"Io? Ma chi le inventa queste? Io a stento invento le barzellette.",
		],
		"voce_gia_nota": [
			"La so già, campione. Al banco è passata tre volte, ormai ha il posto fisso.",
		],
		"voce_nuova": [
			"{persona}? Davvero? Questa non la sapevo. Me la segno.",
		],
		"voce_piaccio": [
			"A me? {persona}? Ma cosa dici. Io sono vecchio e sposato. Però, dimmi meglio.",
			"{persona}? Io piaccio a qualcuno? Eh eh. Ai miei tempi sì, ma adesso...",
		],
		"voce_vera_su_di_me": [
			"Chi te l'ha detto? Eh. Non è come sembra. Cioè, è come sembra, ma non dirlo.",
		],
		# leve sui segreti (S5–S6)
		"segreto_ammette": ["Eh eh. Ehm. Sì. È vero, campione. Stavolta non c'è niente da ridere.", "Va bene, mi hai preso. Come la trota all'amo. Cosa vuoi farne?"],
		"segreto_nega": ["Io? Campione, io racconto barzellette, mica ho segreti. Eh eh.", "Ma va'! Questa è più grossa della mia trota. Chi te l'ha detta?"],
		"segreto_nega_basta": ["Basta, campione. Asciugo il bicchiere e non ne parliamo più.", "Ho detto di no. Banco chiuso, per questa storia."],
		"segreto_grato": ["Grazie, campione. Ti devo un favore. Uno grosso. E un bicchiere.", "Eh... grazie. Sul serio. Per una volta non scherzo."],
		"segreto_gia_promesso": ["Sì sì, me l'hai detto. Me lo ricordo meglio della storia della trota.", "Promesso, lo so. Una volta basta, campione."],
		"ricatto_paga": ["Ecco {soldi}. Non dire a Rosa che ho aperto la cassa. E sparisci.", "Tieni {soldi}, campione. E stasera il bicchiere lo paghi come tutti."],
		"ricatto_niente": ["Soldi? Li tiene Rosa. Io tengo solo lo strofinaccio.", "Niente in tasca, campione. Vuoi una barzelletta? È gratis. Si vede."],
		"ricatto_rifiuta": ["Da me niente, campione. Neanche una barzelletta. Fuori.", "Ricatti all'oste? Ai miei tempi uno come te finiva nel torrente. Fuori!"],
		"ricatto_sfida": ["Dillo pure. Qui nessuno mi prende sul serio, figurati te.", "Vai, racconta. Rideranno. Ridono sempre, quando c'entro io. Eh eh."],
		"ricatto_mani": ["Adesso basta ridere, campione. Ti faccio uscire dalla porta senza aprirla!", "Ohé! Con l'oste no! Ti stendo sul banco come una trota!"],
		"segreto_offre": ["Senti, campione. Quella cosa. {soldi}, e non ne parliamo più. Eh?", "Facciamo così: {soldi}, e un mese di bicchieri offerti. Ma zitto, eh."],
		"segreto_offerta_si": ["Ecco {soldi}. Affare fatto. E non l'hai mai saputo, eh eh.", "{soldi}, campione. Mai successo niente. Come la mia trota: nessuno l'ha vista."],
		"segreto_offerta_no": ["Non li vuoi? Allora cosa vuoi, campione? Così mi fai paura.", "Niente soldi? Questa sì che è una barzelletta. Cosa vuoi, allora?"],
		# situazioni nuove (domande, regali, fretta, stanze, banco, debiti)
		"banco_altro_vendi": ["Hai altra roba, campione? Tira fuori, che la cassa la apro una volta sola. La Rosa conta."],
		"curioso_bene": ["Eh eh, bravo campione! Risposta da bancone, così mi piace.", "Ohé, questa sì! Ti offrirei da bere, ma la Rosa mi guarda."],
		"curioso_dubbio": ["Ohé, campione. A me hai detto {mio}, al banco dicono {sentito}. Chi la racconta più lunga, tu o loro?", "Allora: {mio} a me, {sentito} in osteria. Sembra la mia trota, cambia misura a ogni racconto."],
		"curioso_dubbio_affari": ["Affari tuoi, campione. Ma io i dubbi li tengo in fresco, come il bianco.", "Va bene, non dici. Ai miei tempi chi taceva pagava il giro."],
		"curioso_dubbio_ammesso": ["Eh eh, una balla! Benvenuto nel club, campione. Io con la trota ci campo da trent'anni.", "Ah, quindi me l'hai raccontata. Almeno la mia trota è divertente."],
		"curioso_dubbio_creduto": ["Va bene, campione. Al banco si sente storto, dopo il terzo bicchiere.", "Ti credo. Sarà stato qualcuno che aveva bevuto. Qui capita, eh eh."],
		"curioso_dubbio_no": ["Sì, sì. E io ho preso la trota col cucchiaino.", "Questa è più grossa della mia trota, campione. E la mia è grossa."],
		"curioso_male": ["Mah. Contento tu, campione. Io asciugo e non dico niente.", "Ohi. Non è la risposta che speravo. Come le mie barzellette, eh eh."],
		"curioso_non_capito": ["Come, campione? Parla più forte, che ai miei tempi ci sentivo meglio.", "Eh? Ripeti, che stavo asciugando il bicchiere."],
		"curioso_ok": ["Ah, ecco. Me lo segno sotto il banco, con i conti.", "Bene, campione. Una cosa nuova. Non capita spesso, qui."],
		"curioso_opinione_diversa": ["{chi}? Eh, io lo vedo in un altro modo. Ma io sono l'oste, che ne so.", "Su {chi} non ci siamo, campione. Facciamo pari con un bicchiere."],
		"curioso_opinione_tace": ["Fai bene. Al banco le orecchie sono più dei bicchieri.", "Bravo, zitto. Qui una parola fa il giro del paese prima del caffè."],
		"curioso_opinione_uguale": ["Eh eh, la pensiamo uguale! Brindiamo. Con l'acqua, che la Rosa guarda.", "Proprio come me, campione. Lo dico sempre anch'io. Quasi."],
		"curioso_rifiuto": ["Come vuoi, campione. Ognuno ha la sua trota nascosta.", "Va bene, non chiedo. Ai miei tempi neanche si chiedeva."],
		"curioso_rifiuto_riservato": ["Giusto, campione. Anche io certe cose non le dico. Neanche alla Rosa.", "Fai bene. I fatti tuoi tienili in cantina, al fresco."],
		"curioso_rifiuto_sospetto": ["Non rispondi, eh? Me lo scrivo sulla lavagna, accanto ai debiti.", "Ohé, campione, muto? Qui di solito si parla troppo, non troppo poco."],
		"curioso_sentito_no": ["Strano. Al banco dicevano {sentito}. Ma al banco dicono tante cose.", "Ah no? Io avevo sentito {sentito}. Sarà stato il vino a parlare."],
		"curioso_sentito_si": ["Eh eh, allora è vero quello che dicono! Per una volta il banco ci ha preso.", "Ecco, torna! Come la mia trota: tutti la conoscono."],
		"curioso_svicola": ["Svicoli, campione? Va bene, me la racconti col prossimo bicchiere.", "Eh eh, cambi discorso. Lo faccio anch'io quando la Rosa chiede dei conti."],
		"debito_basta": ["Basta, {chi}. La lavagna è piena. Finché non vedo i {soldi}, niente.", "{chi}, il credito è finito come la mia pazienza. E la mia pazienza era lunga così."],
		"debito_basta_tu": ["Ohé, campione, basta credito. Prima i {soldi}, poi il bicchiere.", "La lavagna non ha più posto. Finché non vedo i {soldi}, acqua del rubinetto."],
		"debito_grazie": ["Eh eh, bene! Cancello dalla lavagna. Che soddisfazione, campione."],
		"debito_mai": ["Domani, campione, domani. Ai miei tempi domani era sicuro.", "Pagare? Ti racconto la trota, vale come acconto?"],
		"debito_rata": ["Intanto {soldi}, campione. Il resto quando la Rosa mi dà la paghetta."],
		"debito_sollecito": ["{chi}, ohé, ci sono sempre quei {soldi} sulla lavagna.", "Non per fare l'oste, {chi}, ma i {soldi}? Eh eh. No, sul serio."],
		"debito_sollecito_perso": ["{chi}, i miei {soldi} li aspetto ancora. Più della trota.", "Sempre {soldi}, {chi}. Me li ricordo meglio delle barzellette."],
		"debito_sollecito_tu": ["Ohé, campione, quei {soldi}. La lavagna non dimentica.", "Mi devi {soldi}. Lo dico ridendo, ma lo dico. Eh eh."],
		"fretta_ancora": ["Ancora, campione? {motivo}! Se tardo la Rosa mi stacca la testa."],
		"fretta_basta": ["Basta, campione, lasciami andare: {motivo}! Eh eh, no, sul serio!"],
		"interesse_ama": ["Ohé, {tema}! Siediti, che ti verso un dito e ne parliamo.", "{tema}? Ai miei tempi ero un campione, in questo. Chiedilo alla Rosa. Anzi no."],
		"prestito_chiedi": ["{chi}, non dirlo alla Rosa: mi allunghi {soldi}?"],
		"prestito_no": ["No, campione. La cassa la tiene la Rosa, io ho solo lo strofinaccio.", "Mi spiace, stavolta no. Ai miei tempi prestavo, e guarda come sono finito."],
		"prestito_si": ["Tieni, {soldi}. Ma me li ridai, eh. Non sono la banca, sono l'oste.", "Va bene, campione. {soldi}, e la Rosa non deve saperlo."],
		"regalo_grazie": ["Ohé, grazie campione! {oggetto}, proprio quello che ci voleva. Eh eh."],
		"regalo_no": ["{oggetto}? No, campione, tienilo. Se lo vede la Rosa mi chiede dove l'ho preso."],
		"regalo_suo": ["Ma questo è mio! {oggetto}! Lo cercavo da giorni, la Rosa diceva che l'avevo perso al giovedì.", "Ohé, {oggetto}! È mio! Grazie, campione, ti offro un bicchiere. Mezzo."],
		"regalo_tiepido": ["Ah. {oggetto}. Grazie, campione. Lo metto dietro al banco, vicino alla trota.", "Eh eh. {oggetto}. Non so cosa farmene, ma grazie. Il pensiero è quello che conta."],
		"soglia_chiede": ["Ohé, campione, dove vai? Di sopra ci abito io. E la Rosa.", "Alt, campione! Le scale non sono il bagno. Di sopra è casa mia."],
		"soglia_chiede_dura": ["Giù da lì, campione! Di sopra è casa mia, cosa cerchi?", "Fermo! Se sale qualcuno la Rosa mi ammazza. A me, non a te."],
		"soglia_occhiata": ["Un'occhiata la dai qui al banco, campione. Di sopra ci sono le mie mutande.", "Su non c'è niente da vedere. Neanche la trota, quella è qui."],
		"soglia_permesso": ["Va bene, un momento solo. Ma non toccare niente, che la Rosa se ne accorge.", "Se proprio devi, campione. Svelto, e mani in tasca."],
		"soglia_rifiuta": ["No, campione. Di sopra non sale nessuno. Neanche io, senza permesso.", "Neanche per idea. Quello che ti serve è qui sotto, nel bicchiere."],
		"soglia_scusa": ["Ecco, bravo campione. Qui sotto si sta meglio, c'è il vino.", "Capita. Ai miei tempi sbagliavo porta anch'io. Ogni sera."],
		"soglia_sfida": ["Non sono affari miei? È casa mia, campione! Prova a salire e vedi.", "Bella questa. Un gradino ancora e chiamo la Rosa. E lei è peggio di me."],
		"insulto_pesante_mena": ["Verme a me, campione? Vieni qui che te lo faccio vedere io il verme!", "Adesso basta! Fuori le mani, che te le do!"],
		"soglia_scusa_creduta": ["Ah, il bagno! Di là, campione. In fondo.", "Ah, ok, ok. Capita a tutti. A me anche da sobrio."],
		"soglia_scusa_smascherata": ["Sì, sì, e io sono il papa. Giù, campione.", "Questa la racconti alla Rosa. Vedi se ci crede. Giù."],
		"soglia_ignorata": ["Ehi! Campione! Dico a te!", "Oh! Fai finta di niente? Torna giù!"],
		"rissa_trattenuta": ["Ringrazia l'appuntato, campione.", "Dopo. Dopo ne parliamo, io e te."],
		"stanza_basta": ["Ti avevo avvisato, campione. Questa non è una barzelletta.", "Fuori! E qui dentro non ti fai più vedere, neanche per la trota!"],
		"fuoriposto_scusa": ["Ma sì, campione, niente di che. Fila, però.", "Scuse accettate. Mi paghi un bianco e siamo pari. Vai, vai."],
		"fuoriposto_creduta": ["Ah, beh, allora. Può capitare, campione. Adesso però smamma.", "Ti credo, va'. Ne ho fatte di peggio. Ma vai."],
		"fuoriposto_smascherata": ["Ahah, bella! La uso stasera al banco. Adesso fuori.", "Campione, io vendo frottole da trent'anni. Questa è scaduta. Via."],
		"fuoriposto_cercavi_me": ["Me? E che è, ti manco? Dimmi, campione.", "Eccomi qua! Se è per il conto, non sono io."],
		"fuoriposto_resta": ["Ma sì, resta un attimo. Però se arriva la Rosa non ti ho visto.", "Va bene, campione. Un minuto. Il tempo di un bicchiere."],
		"fuoriposto_no": ["No, campione. Poi chi la sente, la Rosa? Vai.", "Eh no. Ti voglio bene, ma no."],
		"fuoriposto_sfida": ["Ohé, abbassa la cresta, campione! Fuori!", "Dove ti pare? Senti questo. Aria, prima che mi passi il buonumore!"],
		"fuoriposto_ignorata": ["Oh! Campione! Ti ho chiesto una roba!", "Ehi, non sono mica un soprammobile! Dico a te!"],
		"stanza_chiede": ["Ohé, cosa cerchi lì dentro, campione?", "Si può sapere cosa ci fai in {stanza}?"],
		"stanza_di_la_no": ["Di là no, campione. Resta qui, dove c'è il bancone.", "No no, di là non c'è niente. Torna di qua, eh eh."],
		"stanza_fuori": ["Adesso basta, campione. Fuori da casa mia.", "Esci. Subito. Senza barzellette."],
		"stanza_proibita": ["Lì no! Lì non ci entra nessuno, neanche la Rosa! Fuori!", "Chi ti ha detto di entrare lì? Via, campione, via!"],
		# l'allarme di paese (scheda 26): grida, domande e risposte
		"allarme_fuga": ["Madonna! {colpevole} ha un'arma! Rosa! Scappa!", "Aiuto! È {colpevole}! Via, via, via!"],
		"allarme_fuga_boh": ["Sparano! Madonna! Rosa, dentro!", "Hanno sparato! In casa, in casa!"],
		"allarme_avverto": ["È stato {colpevole}! Io... io vado da {autorita}!", "Corro da {autorita}! È stato {colpevole}! Madonna, che gambe molli!"],
		"allarme_affronto": ["{colpevole}! Fermo! Per... per favore!", "Basta, {colpevole}! Non farmi arrabbiare! Cioè, fermati!"],
		"allarme_vado": ["Uno sparo... Vado a vedere. Piano. Da lontano.", "Hanno sparato. Vado io. Madonna, perché io?"],
		"allarme_guardo": ["Cos'è stato? Rosa, hai sentito?", "Madonna... avete sentito anche voi?"],
		"allarme_colto": ["<<È stato lei|Sei stato tu>>! <<Ha|Hai>> l'arma in mano! Madonna!", "{colpevole}! Con l'arma! È stato {colpevole}!"],
		"allarme_chiede_teso": ["F-fermo lì. Cos'era quello sparo? E... e quell'arma?", "<<Ha sparato lei|Hai sparato tu>>? <<Metta|Metti>> giù, per piacere..."],
		"allarme_chiede_calmo": ["<<Ha|Hai>> sentito? Hanno sparato! <<Ha|Hai>> visto chi è stato?", "<<Scusi|Scusa>>... <<era|eri>> qui? Cos'è successo?"],
		"allarme_chiama": ["<<Scusi|Scusa>>! <<Aspetti|Aspetta>>!", "Ehi! Un momento... per favore!"],
		"allarme_perche": ["<<L'ho vista|Ti ho visto>>... <<Scusi|Scusa>>, ma... perché <<l'ha|l'hai>> fatto?", "Io... io ho visto tutto. <<Mi dica|Dimmi>> almeno perché. Per favore."],
		"porta_aprite": ["Aprite! Per favore! C'è qualcuno?", "Ehi! Aprite... aprite, su!"],
		"allarme_niente": ["Non c'è nessuno. Meno male. Cioè, hanno sparato lo stesso.", "Niente. Ma io l'ho sentito, non me lo sono sognato."],
		"allarme_scagiona": ["Dice che non è stato lui! Guardate in giro!", "Lui non c'entra! Quello che spara è ancora qui, Madonna!"],
		"allarme_denuncia": ["{autorita}! Presto! È stato {colpevole}! L'ho visto!", "{autorita}! Aiuto! {colpevole}! Ha un'arma!"],
		"allarme_denuncia_boh": ["{autorita}! Hanno sparato! Non so chi! Venga!", "{autorita}, presto! Uno sparo in paese!"],
		"allarme_creduto": ["Va bene, <<le|ti>> credo. <<Stia|Sta'>> attento, eh.", "Ah, meno male. Cioè: <<le|ti>> credo. Io torno da Rosa."],
		"allarme_non_creduto_teso": ["Con... con quell'arma? Non ci credo. <<È stato lei|Sei stato tu>>!", "No. No, no. <<È stato lei|Sei stato tu>>!"],
		"allarme_non_creduto": ["Sarà... Ma non mi <<convince|convinci>> tanto.", "Mh. Lo dico a Rosa. E all'appuntato."],
		"allarme_confessa": ["<<Lei|Tu>>...! Madonna! Rosa! Aiuto!", "<<È stato lei|Sei stato tu>>! Aiuto! Aiuto!"],
		"allarme_zittito": ["Non ho visto niente! Niente! Lo giuro su Rosa!", "Va bene, va bene, va bene! Sto zitto! Zittissimo!"],
		"allarme_minaccia_fallita": ["N-non <<mi fa|mi fai>> paura! Lo dico a tutti! Soprattutto a Rosa!", "<<Minaccia|Minacci>>? Adesso grido! Aiuto!"],

		# la ricaduta (Relapse): pulito dal 2017, il bicchiere offerto, la discesa, chi lo ferma
		"offerta_ex_no": ["No no no, campione. Io verso, non bevo. Dal duemiladiciassette.", "Per me la tonica col limone, che sembra un gin. A te cosa verso?", "La sai quella dell'oste che non beve? Sono io. Non fa ridere, lo so.", "Mettilo via, campione. Ne ho già bevuto abbastanza per tre vite."],
		"offerta_ex_si": ["Uno. Uno solo, per festeggiare. E alla Rosa non una parola, campione.", "Eh… a te non so dire di no. Uno, e poi basta.", "Ma sì. Cosa vuoi che faccia, un bicchiere. Uno. Ai miei tempi ne reggevo dodici."],
		"offerta_ex_ancora": ["Versa, versa, campione. Tanto ormai.", "Questo sì che è un amico. Riempi fino all'orlo.", "Ai miei tempi si diceva: il primo non conta. Neanche il decimo."],
		"offerta_ex_smette": ["Non farmi questo, campione, che sto provando a smettere.", "Mettilo via. Mettilo via, ti prego. Guarda come mi tremano le mani."],
		"offerta_ex_giurato": ["No. Stavolta no. L'ho promesso a uno alto così.", "Tienitelo, campione. Ho dato la mia parola, e una volta tanto la tengo."],
		"ricaduta_battuta": ["La sai quella dell'ostessa che conta i soldi due volte? Io sì. Ci dormo insieme.", "Ai miei tempi la gente rideva. Adesso guardate tutti il mio bicchiere, e me lo contate.", "La sai quella del paese dove nessuno ha niente da nascondere? Neanch'io. Non esiste.", "Ridete, ridete. Che se comincio a raccontare quelle vere non ride più nessuno."],
		"ricaduta_scappa": ["Uno solo. Per il bambino. Cioè… quale bambino, non c'è nessun bambino.", "Il Nino ha le mie orecchie. L'avete visto? Le mie. Fatevi due conti.", "Io un figlio ce l'ho, sapete? Sta a venti metri da qui e mi chiama «signor Gigi»."],
		"ricaduta_scappa_lavoro": ["Il Grande Luigini! Applausi! L'hanno buttato fuori da un matrimonio, il Grande Luigini.", "Non ho nessun fratello a Torino. Avevo un cilindro. Mi hanno tolto anche quello."],
		"ricaduta_bambino_smette": ["Nino… no. Non guardarmi così. Basta. Ho finito, guarda: lo butto via.", "Nino. Vieni qui. No, resta lì. Guarda: lo verso per terra. Tutto. Hai visto?"],
		"ricaduta_bambino_crolla": ["Vai a casa, Nino. Vai dalla mamma. Il signor Gigi è solo stanco. Solo stanco.", "Non è niente, Nino. È… è un gioco di magia. Il bicchiere sparisce. Vai, vai a casa."],
		"ricaduta_basta_si": ["Hai ragione, campione. Lo so che hai ragione. Da domani… no. Da adesso.", "Va bene. Va bene, basta. Tienimi d'occhio, però. Da solo non mi fido."],
		"ricaduta_basta_no": ["Fatti un giro, campione. Che la predica me la fa già la Rosa.", "La sai quella di quello che si faceva gli affari suoi? Campò cent'anni."],
		"ricaduta_basta_colpa": ["Tu? Proprio tu, campione, che me l'hai messo in mano?", "Bella questa. Prima versi e poi fai il prete. Ai miei tempi si sceglieva."],
		"ricaduta_bambino_si": ["…Chi te l'ha detto. No, non dirmelo. Se mi vede così… Basta. Basta, ho finito.", "Zitto. Zitto, per carità. …Hai ragione. Per lui sì. Per lui smetto."],
	}

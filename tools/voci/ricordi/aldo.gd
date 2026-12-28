extends RefCounted
## Le battute di Aldo sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/aldo.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"Primo: {chi} non c'è più. Secondo: la bandiera a mezz'asta l'ho messa io, {quando}. Terzo: sappiamo tutti per mano di chi.",
			"Il certificato di {chi} l'ho firmato {quando}. Mi tremava la mano. Alla voce «causa» ho pensato a Lei.",
		],
		"passato_spari": [
			"Da quando Lei ha sparato, {quando}, in municipio teniamo le persiane chiuse. È un'ordinanza. L'ho fatta per me.",
			"Lei {quando} ha sparato nel mio Comune. Io alle esercitazioni mi tappavo le orecchie. Non me lo scordo.",
		],
		"passato_botte": [
			"Quello che Lei mi ha fatto {quando} è agli atti. E anche qui, sulla mascella. Quando cambia il tempo si fa sentire.",
			"Il sindaco si è rialzato, l'uomo ancora no. È successo {quando}, e io mi volto a ogni passo.",
		],
		"passato_botte_altri": [
			"{quando} Lei ha ridotto {chi} in quello stato. Io la fascia la porto per tutti e due. Se ne ricordi.",
			"Per quello che è successo a {chi} non ho un modulo adatto. Se ce l'avessi, porterebbe il Suo nome.",
		],
		"passato_furto": [
			"Dopo i fatti di quella volta ho fatto l'inventario. Primo: manca roba. Secondo: indovini a chi penso.",
			"{quando} Lei si è servito di quello che era mio. Da allora il cassetto ha due serrature. La terza è in arrivo.",
		],
		"passato_minaccia": [
			"Le Sue parole di quella volta le ho protocollate. Numero uno di una lista molto corta.",
			"Lei {quando} mi ha minacciato. Io sorrido, perché è il mio mestiere. Non è perdono.",
		],
		"passato_tradito": [
			"{quando} Lei mi ha dato la Sua parola. Da allora accetto solo carta firmata.",
			"La Sua parola, dopo quel giorno, il Comune non la accetta più come garanzia. Neanche come acconto.",
		],
		"passato_insulto": [
			"Quella parola che mi ha detto {quando}, io sul vocabolario l'ho cercata. C'era. Con un esempio che mi somigliava.",
			"{quando} Lei mi ha offeso nell'esercizio delle funzioni. Le funzioni si sono riprese. Io ci sto lavorando.",
		],
		"passato_bestia": [
			"Quella bestia non votava, è vero. Ma era residente. Io non dimentico, il Comune nemmeno.",
			"Lei {quando} se l'è presa con una bestia. Non c'è un articolo che lo dica bene. C'è solo una parola, e non è da sindaco.",
		],
		"passato_salvato": [
			"Primo: respiro. Secondo: è merito Suo. Terzo: non c'è un terzo, mi viene da piangere ogni volta al secondo.",
			"Pensavo di intitolarLe una via. Ne abbiamo solo una, però. Gliela intitolo lo stesso, a voce.",
		],
		"passato_aiuto": [
			"Quello che ha fatto per me {quando} è a verbale. Il verbale lo tengo nel portafoglio, non in archivio.",
			"Ripensavo al Suo gesto di quella volta. Non era dovuto. Le cose non dovute sono le uniche che ricordo.",
		],
		"passato_compagnia": [
			"{quando} siamo stati bene, io e Lei. Non lo scriva da nessuna parte: per una volta non parlavo da sindaco.",
			"Ripensavo a quelle due parole che abbiamo fatto {quando}. Nessun ordine del giorno. Bellissimo.",
		],
		"passato_abitudine": [
			"Ormai Lei è un appuntamento fisso. L'unico della mia agenda che non rimando.",
			"Lo sa che quando non passa guardo l'orologio? Primo: è una vergogna. Secondo: passi.",
		],
		"passato_perdonato": [
			"Quella pratica tra noi è archiviata. Senza strascichi. Il timbro l'ho messo ieri sera, con un bicchiere.",
			"Per la faccenda di quella volta: visto, si perdona. Non se ne parli oltre.",
		],
		"chiedi_legame_detesta": [
			"{chi}? Primo: no. Secondo: no. Terzo: se deve invitarci alla stessa cerimonia, ne faccia due.",
			"Con {chi} i rapporti sono sospesi a tempo indeterminato. È pubblico, basta guardarci in piazza.",
		],
		"chiedi_legame_detesta_segreto": [
			"Fuori verbale: non sopporto {chi}. Mi inchino, sorrido, e poi a casa mi lavo la mano con cui ho salutato.",
			"In via riservatissima: tra me e {chi} c'è solo buona educazione. Sotto non c'è altro. C'è un burrone.",
		],
		"banco_fuori_turno": [
			"L'ufficio è chiuso. Torni in orario di apertura, con comodo e con un documento.",
			"Adesso non ricevo. Primo: riposo. Secondo: gli orari sono affissi, li ho affissi io.",
		],
		"segreto_ammette:comune_cancellato": [
			"Dieci e più anni di ordinanze. Timbrate, numerate. E valgono come la carta della Pina. Per la Provincia noi non esistiamo. Lei è il primo che lo sa.",
		],
		"segreto_nega:comune_cancellato": [
			"La Provincia è lenta, tutto qui. Le nostre lettere arrivano a Domodossola. Capita. Da anni, ma capita.",
		],
		"segreto_grato:comune_cancellato": [
			"Allora La nomino cittadino onorario. Di un posto che sulla carta non c'è, ma lei ci tenga. Io ci tengo tantissimo.",
		],
		"ricatto_rifiuta:comune_cancellato": [
			"Lo dica pure alla Provincia! Devono prima trovarci sulla carta. Primo: non pago. Secondo: non esisto.",
		],
		"ricatto_paga:comune_cancellato": [
			"{soldi}. Dalla cassa di un Comune che non c'è, per un silenzio che spero ci sia. La ricevuta, capirà, non gliela faccio.",
		],
		"segreto_ammette:cavaliere": [
			"Quarantanove euro. Spedizione compresa. L'Ordine di San Bernardo del Monferrato ha solo una casella postale. Però il diploma è bello, ammetta.",
		],
		"segreto_nega:cavaliere": [
			"Il titolo mi è stato conferito per meriti civili. I meriti sono riservati. Il sigillo è storto perché è antico.",
		],
		"segreto_grato:cavaliere": [
			"Grazie. Lei è un signore. Se vuole le giro l'indirizzo dell'Ordine: per Commendatore ne chiedono sessanta.",
		],
		"ricatto_rifiuta:cavaliere": [
			"Per il titolo ho già pagato una volta. Primo: non pago la seconda. Secondo: un Cavaliere non tratta.",
		],
		"ricatto_paga:cavaliere": [
			"{soldi}. Più quarantanove di diploma. Mi sta costando come un cavallo vero, questo cavalierato.",
		],
		"segreto_ammette:figlio_del_sindaco": [
			"Guglielmo. Si chiama Guglielmo. L'ho messo alla porta io, dieci anni fa, e ogni mattina passo davanti alla fermata guardando dall'altra parte.",
		],
		"segreto_nega:figlio_del_sindaco": [
			"Quel giovane della fermata? Mai visto prima. Primo: è di passaggio. Secondo… il secondo non me lo ricordo.",
		],
		"segreto_grato:figlio_del_sindaco": [
			"Grazie. Non per il sindaco. Per il padre. Se lo vede… non gli dica niente. O gli chieda se ha mangiato.",
		],
		"ricatto_rifiuta:figlio_del_sindaco": [
			"Su questo no. Su tutto il resto si può discutere, su mio… su quel ragazzo no. Fuori.",
		],
		"ricatto_paga:figlio_del_sindaco": [
			"{soldi}. Tenga. E pensi che a lui, l'ultima volta che me li ha chiesti, ho detto di no.",
		],
		"segreto_ammette:miniera": [
			"Io guido e basta. Una scatola, una Panda, un signore in città che non sorride mai. Con quei soldi la scuola ha il riscaldamento. Lei cosa avrebbe fatto?",
		],
		"segreto_nega:miniera": [
			"Il primo lunedì del mese ho riunione in Provincia. La montagna fuma perché è umida. Primo, secondo e terzo.",
		],
		"segreto_grato:miniera": [
			"Lei ha appena tenuto aperta una scuola, sa? E fuori da una cella un sindaco. Nell'ordine che preferisce.",
		],
		"ricatto_rifiuta:miniera": [
			"Attento. Lei non sta ricattando un ufficio. Quella gente in città non risponde alle raccomandate. Esca, finché glielo dico io.",
		],
		"ricatto_paga:miniera": [
			"{soldi}. Li conti in macchina, non qui. E da oggi, se vede passare la Panda, Lei guarda le montagne.",
		],
	}

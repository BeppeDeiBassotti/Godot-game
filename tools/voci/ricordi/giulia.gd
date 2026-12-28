extends RefCounted
## Le battute di Giulia sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/giulia.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"{quando} c'era {chi}, adesso no. E tu sei ancora in giro. Cioè, spiegami come funziona, perché io non dormo.",
			"Ho iniziato a scrivere di {chi} e ho cancellato tutto. Non so scrivere una cosa vera così. Tu invece l'hai fatta.",
		],
		"passato_spari": [
			"Da quando hai sparato, {quando}, lavoro con le cuffie. Spente. È solo per avere qualcosa sulle orecchie.",
			"A Milano sentivo le sirene e non alzavo la testa. Qui {quando} hai sparato tu, e la testa non l'ho più abbassata.",
		],
		"passato_botte": [
			"Il livido di quella volta è andato via. Praticamente è rimasto tutto il resto.",
			"Mi hai messo le mani addosso, {quando}. Ho lo spray in tasca, adesso. Te lo dico per trasparenza.",
		],
		"passato_botte_altri": [
			"Ho visto com'era {chi} dopo quel giorno. Non è, tipo, una cosa che chiudi in una cartella e archivi.",
			"Hai massacrato {chi} e vai in giro come uno che ha perso una partita a carte. Davvero, come fai?",
		],
		"passato_furto": [
			"Da quel giorno mi manca della roba. Coincidenza, eh? A Milano avevo tre lucchetti, qui zero. Ne ho ordinati due.",
			"{quando} ti sei preso una cosa mia. Cioè, non è l'oggetto. È che ti avevo anche offerto il caffè.",
		],
		"passato_minaccia": [
			"La minaccia di quella volta l'ho anche scritta, parola per parola. Data, ora, tono. Deformazione professionale.",
			"{quando} mi hai fatto paura. Complimenti. Ho avuto capi peggiori di te, ma pochi.",
		],
		"passato_tradito": [
			"{quando} mi avevi dato la tua parola. Ghosting di montagna, praticamente. Non lo sapevo che esisteva.",
			"Mi ero fidata, {quando}. Tipo raro, per me. Tranquillo, non ricapita.",
		],
		"passato_insulto": [
			"Quello che mi hai detto {quando}? Me lo ripeto sotto la doccia, con tutte le risposte giuste. Ne ho undici.",
			"{quando} mi hai insultata e io ho detto «ok». Ok! Ci penso ancora. Più al mio ok che a te.",
		],
		"passato_bestia": [
			"Ogni volta che ti vedo penso a quella bestia. Non è che lo decido. Parte da solo, come una notifica.",
			"Ma con che testa si fa male a un animale? No, davvero, lo chiedo. {quando} non te l'ho chiesto e me ne pento.",
		],
		"passato_salvato": [
			"Senza di te adesso sarei, cioè, non sarei. Ci penso quando faccio il caffè. Ogni mattina. Il caffè è più buono.",
			"Mi hai salvato la vita e io ti ho detto «grazie mille». Mille! Che cosa si dice, di solito? Non c'è un template.",
		],
		"passato_aiuto": [
			"Quella cosa che hai fatto per me {quando}? Me la sono segnata. Nella lista delle cose belle. È una lista corta.",
			"Non te l'ho detto bene, {quando}: mi hai aiutata tantissimo. Ecco. Adesso è ufficiale.",
		],
		"passato_compagnia": [
			"{quando} siamo stati benissimo. Non ho guardato il telefono neanche una volta. Vabbè, non prendeva. Però!",
			"Ripensavo a quella volta che siamo stati insieme. Ho riso. Io. Senza sarcasmo. È, tipo, un evento.",
		],
		"passato_abitudine": [
			"Sei praticamente l'unico meeting che non disdico.",
			"Quando non passi mi accorgo che è sera e non ho parlato con nessuno. Quindi passa, ok?",
		],
		"passato_perdonato": [
			"Quella vecchia cosa? Archiviata. Niente rancore, giuro. Ho pure svuotato il cestino.",
			"Per quella volta siamo a posto. Cioè, ci ho pensato, ci ho ripensato, e poi mi sono annoiata di essere arrabbiata.",
		],
		"chiedi_legame_detesta": [
			"{chi}? No. Zero. Bloccato. Cioè, in piazza non si può bloccare la gente, ma io ci provo.",
			"Io e {chi}? Incompatibili. Ed è di dominio pubblico, guarda pure nei commenti.",
		],
		"chiedi_legame_detesta_segreto": [
			"Off the record: non reggo {chi}. Sorrido con la faccia da riunione. Quella che non arriva agli occhi.",
			"Tra noi, ok? Con {chi} faccio la gentile, tipo customer care. Dentro ho già chiuso la chiamata.",
		],
		"banco_fuori_turno": [
			"Adesso sono offline. Cioè, sono qui, ma non lavoro.",
			"No, dai, fuori orario no. Ripassa quando è aperto.",
		],
		"segreto_ammette:promozione_finta": [
			"Licenziata. Una mail. Mi hanno chiamata per nome sbagliato, tipo «Giuliana». Il portatile è sempre aperto sulla stessa pagina perché non so quale aprire dopo.",
		],
		"segreto_nega:promozione_finta": [
			"Lavoro da remoto, mi hanno promossa. Il progetto è confidenziale. Così tanto che non lo so neanch'io.",
		],
		"segreto_grato:promozione_finta": [
			"Grazie. A tutti ho detto «promossa» e mi hanno fatto pure gli applausi. Capisci perché non posso?",
		],
		"ricatto_sfida:promozione_finta": [
			"Mi ricatti perché sono disoccupata? Con cosa ti pago, scusa? Con le slide?",
		],
		"ricatto_paga:promozione_finta": [
			"{soldi}. Era la liquidazione. Praticamente mi hai licenziata anche tu.",
		],
		"segreto_ammette:giallo": [
			"Ok, sto scrivendo un giallo. Con i nomi veri. L'assassino è Ernesto. Ma ha delle motivazioni bellissime, giuro!",
		],
		"segreto_nega:giallo": [
			"È una tesi sulla montagna. Con dei morti. Le tesi moderne sono così.",
		],
		"segreto_grato:giallo": [
			"Sei il mio primo lettore. Cioè, il primo che non mi denuncia. Ti metto dentro! Vuoi morire al capitolo tre o al sette?",
		],
		"ricatto_sfida:giallo": [
			"Vai, dillo. Si chiama marketing. Però ti avviso: nel prossimo capitolo c'è uno che ricatta la gente e non finisce bene.",
		],
		"ricatto_paga:giallo": [
			"{soldi}. Più di quanto mi darà mai un editore. Hai appena guadagnato col mio libro prima di me.",
		],
		"segreto_ammette:viale_monza": [
			"Era notte. Ho sentito il colpo e ho visto la bici nello specchietto. E ho accelerato. Io. Lui dorme ancora, in ospedale. Io no. Io non dormo più.",
		],
		"segreto_nega:viale_monza": [
			"Sono tornata perché avevo bisogno d'aria. Tutto qui. La bici? Quale bici? Non ho detto niente di una bici.",
		],
		"segreto_grato:viale_monza": [
			"Non mi devi coprire, non me lo merito. Però… resta un attimo? È la prima volta che lo dico a voce alta e mi gira tutto.",
		],
		"ricatto_mani:viale_monza": [
			"Tu vuoi dei soldi. Per lui. Che è in coma. Ma lo sai che cosa sei? Vieni qui.",
		],
		"ricatto_sfida:viale_monza": [
			"Chiamali. Dai. Ho fatto quel numero cento volte e ho sempre messo giù. Fallo tu, magari è un sollievo.",
		],
		"ricatto_paga:viale_monza": [
			"{soldi}. Ecco. Adesso siamo in due a esserci fermati a guardare e a tirare dritto.",
		],
	}

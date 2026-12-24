extends RefCounted
## Le battute di Gigi sui ricordi lunghi (`passato_*`, OldMemories), su ognuno dei suoi
## segreti (`segreto_*:<segreto>`, `ricatto_*:<segreto>`, SecretTalk) e su chi detesta. Si
## aggiungono a tools/voci/gigi.gd (tools/build_voices.gd). I segreti vengono da
## docs/storia/segreti.md: qui non si aggiunge storia nuova.


static func lines() -> Dictionary:
	return {
		"passato_morto": [
			"{chi} si sedeva sempre lì. {quando} ho tolto il bicchiere. L'ho rimesso. L'ho tolto. Non ridere, che neanch'io rido.",
			"Ai miei tempi si moriva di vecchiaia, campione. {chi} no. Quello che è successo {quando} non lo racconto al banco.",
		],
		"passato_spari": [
			"Da quando hai sparato, {quando}, se cade un vassoio metà osteria finisce sotto il tavolo. Anche io, che sono quello che l'ha fatto cadere.",
			"Sai quella dell'uomo che spara in paese? No? Neanch'io. Da quel giorno non fa più ridere.",
		],
		"passato_botte": [
			"Il dente mi balla da quel giorno, campione. Grazie. Quando fischio la trota adesso faccio due note.",
			"Rido, eh, rido. Però da quando mi hai menato rido con la mano sulle costole.",
		],
		"passato_botte_altri": [
			"{chi}, dopo quello che hai fatto {quando}, si siede con la schiena al muro. Al banco certe cose si notano.",
			"Io barzellette su quello che hai fatto a {chi} non ne trovo. E io le trovo su tutto.",
		],
		"passato_furto": [
			"Da quel giorno conto i bicchieri. Ne asciugo uno solo, è vero, ma li conto tutti.",
			"Sai la differenza tra te e la trota? La trota, {quando}, non mi aveva portato via niente.",
		],
		"passato_minaccia": [
			"{quando} mi hai minacciato. Io ci ho riso su. Poi ho chiuso l'osteria e non ridevo mica.",
			"Le parole che mi hai detto {quando} le ho raccontate alla trota. Quella vera non esiste, ma ascolta.",
		],
		"passato_tradito": [
			"{quando} mi avevi dato la parola, campione. L'ho messa sul conto. È ancora da pagare.",
			"Io ne racconto di balle. Ma quando prometto, prometto. Tu {quando} hai fatto il contrario.",
		],
		"passato_insulto": [
			"Quello che mi hai detto {quando} non era male, come battuta. Peccato che non era una battuta.",
			"Mi hanno chiamato in tanti modi, ai miei tempi. Il tuo me lo sono tenuto.",
		],
		"passato_bestia": [
			"Io con le trote parlo, figurati. E tu {quando}, con quella bestia… no, dai. Beviti qualcosa e non dirmi niente.",
			"Certe cose non si fanno alle bestie. Non c'è neanche la battuta. L'ho cercata.",
		],
		"passato_salvato": [
			"Campione, io sono qui che asciugo bicchieri grazie a te. Quando la racconto, la trota la faccio più piccola e te più grande.",
			"Sai chi mi ha salvato la pelle? Tu. Non è una barzelletta. È l'unica storia vera che ho.",
		],
		"passato_aiuto": [
			"Quel favore non me lo sono scordato, campione. Sul conto tuo c'è una riga che non torna. L'ho fatta io.",
			"Ohé, {quando} mi hai dato una mano grossa così. Come la trota. Ma questa è vera.",
		],
		"passato_compagnia": [
			"Che ridere, {quando}! Cioè, ridevo io. Tu mi guardavi. Ma mi guardavi bene.",
			"{quando} siamo stati proprio bene. Ti ho perfino raccontato quella della trota. Tutta. E sei rimasto!",
		],
		"passato_abitudine": [
			"Il tuo sgabello è quello. Se ci si siede un altro gli dico che è rotto.",
			"Tutti i giorni qui, tu. Ormai sei come il manico della porta. In senso buono!",
		],
		"passato_perdonato": [
			"Quella vecchia storia? L'ho asciugata. Col mio straccio, campione. Non c'è più.",
			"Pace fatta, dai. Se una cosa non fa ridere, meglio scordarla.",
		],
		"chiedi_legame_detesta": [
			"{chi}? Quando entra, la birra va giù di pressione. Lo sanno tutti, chiedi in giro.",
			"Con {chi} non rido neanch'io, campione. E ho detto tutto.",
		],
		"chiedi_legame_detesta_segreto": [
			"Te lo dico sottovoce: {chi} mi sta qui. Verso da bere, racconto la trota, e intanto spero che paghi e vada.",
			"Eh eh. {chi}. Rido, vedi? È la risata che uso apposta. Per gli altri ne ho una diversa.",
		],
		"banco_fuori_turno": [
			"Adesso no, campione. Fuori orario non servo neanche me stesso.",
			"Il banco è chiuso. Lo straccio riposa. Torna quando apriamo, dai.",
		],
		"segreto_ammette:padre_nino": [
			"Nove anni. Ha il mio naso, campione, l'hai visto? Gli do una caramella e gli dico «ciao, campione», come a tutti. Come a tutti. La Rosa non lo sa. La Rosa… no.",
		],
		"segreto_nega:padre_nino": [
			"A Nino voglio bene come a un nipote. Uno zio, ecco. Di quelli che non c'entrano niente. Parliamo della trota.",
		],
		"segreto_grato:padre_nino": [
			"Ti devo la vita, campione. No, la mia no. Quella che ho costruito attorno a una bugia. Però è l'unica che ho.",
		],
		"ricatto_rifiuta:padre_nino": [
			"Quei soldi vanno alla Pina ogni mese. Per lui. Se te li do, li tolgo a un bambino. Fuori. E non sto scherzando.",
		],
		"ricatto_paga:padre_nino": [
			"{soldi}. Questo mese la busta sarà più leggera. Spiegaglielo tu, a un bambino, il perché.",
		],
		"segreto_ammette:incasso_carte": [
			"Il giovedì. Comincio con un euro, tanto per stare in compagnia. Finisco con la cassa. Il dottore vince sempre, sempre! Una fortuna che non si spiega.",
		],
		"segreto_nega:incasso_carte": [
			"La cassa? Ho pagato il fornitore. In contanti. Di giovedì. Di notte. È un fornitore notturno.",
		],
		"segreto_grato:incasso_carte": [
			"Grazie, campione. Giovedì smetto. Lo dico ogni venerdì, ma stavolta l'ho detto a voce alta.",
		],
		"ricatto_rifiuta:incasso_carte": [
			"Vuoi dei soldi da uno che li ha già persi? Questa sì che fa ridere. Mettiti in fila, dietro il dottore.",
		],
		"ricatto_paga:incasso_carte": [
			"{soldi}. È quello che resta. Il resto ce l'ha il dottore, se vuoi provare con lui.",
		],
		"segreto_ammette:grande_luigini": [
			"Un mio fratello non esiste. Esiste il Grande Luigini! Matrimoni, comunioni, conigli su richiesta. Le barzellette brutte qui le dico apposta. Quelle buone le tengo per il palco.",
		],
		"segreto_nega:grande_luigini": [
			"Il sabato vado da mio fratello che sta male. Il cilindro? È suo. Ha la testa fredda, poveretto.",
		],
		"segreto_grato:grande_luigini": [
			"Scegli una carta. No, dopo. Grazie, campione. Il Grande Luigini non dimentica un pubblico così discreto.",
		],
		"ricatto_rifiuta:grande_luigini": [
			"Eh eh. Guarda bene, campione: niente in questa mano, niente in quest'altra. E niente per te.",
		],
		"ricatto_paga:grande_luigini": [
			"{soldi}. E adesso il trucco: li vedi? Spariti. Purtroppo dalla mia tasca.",
		],
	}

extends RefCounted
## Le battute in più di Aldo per gli incontri tra abitanti: saluti, congedi, il tempo, la
## sera, la notte, "ho da fare". Sono le battute dette più spesso in una giornata, e con
## poche varianti si sentivano sempre le stesse. Si aggiungono a tools/voci/aldo.gd
## (tools/build_voices.gd). File a parte perché gli altri file della voce li toccano
## anche altri lavori.


static func lines() -> Dictionary:
	return {
		"tra_saluto": [
			"{chi}. La trovo bene. Lo metto a verbale.",
			"Oh, {chi}. Dunque: {saluto}.",
			"{saluto}, {chi}. Il comune La saluta. Cioè, io.",
			"{chi}! Giusto Lei. No, niente di ufficiale. {saluto}.",
		],
		"tra_saluto_amico": [
			"{chi}! Che piacere, e lo dico fuori protocollo.",
			"Ah, {chi}! Dunque: oggi niente pratiche, solo due parole.",
			"{chi}! Per Lei il sindaco ha sempre cinque minuti. Anche sei.",
			"Oh, {chi}! Venga, venga. Ho una novità. Piccola, ma timbrata.",
		],
		"tra_saluto_coppia": [
			"{chi}. Dunque. Mi ero preparato un discorso. L'ho dimenticato.",
			"Eccola, {chi}. Ho rimandato una seduta per questo. Non lo dica in giro.",
		],
		"tra_congedo": [
			"Dunque, {chi}, La lascio. Ho una firma che aspetta.",
			"A presto, {chi}. Il municipio non si regge da solo.",
			"Vado, {chi}. Se mi cercano, sono in seduta. Anche se non c'è.",
			"Buon proseguimento, {chi}. Come da prassi.",
		],
		"tra_tempo_sereno": [
			"Bel sole, {chi}. Me ne prendo il merito, salvo diversa disposizione.",
			"Giornata limpida, {chi}. La piazza fa la sua figura.",
		],
		"tra_tempo_velato": [
			"Nuvoloso, {chi}. Ho chiesto spiegazioni in provincia. Non rispondono.",
			"Tempo incerto, {chi}. Come certe delibere.",
		],
		"tra_tempo_nebbia": [
			"Nebbia, {chi}. Non si vede il municipio. Io so che c'è.",
			"Che nebbia, {chi}. Oggi il paese è agli atti e basta.",
		],
		"tra_sera": [
			"Si fa sera, {chi}. Il sindaco chiude il registro.",
			"Buio, {chi}. Un lampione su tre funziona. È già una media.",
		],
		"tra_notte": [
			"{chi}? A quest'ora? Il sindaco fa un sopralluogo. Lei?",
			"Notte fonda, {chi}. Non ci siamo visti. Nemmeno agli atti.",
		],
		"tra_impegno": [
			"Mi perdoni, {chi}: {impegno}. È in agenda, e l'agenda è sacra.",
			"Un'altra volta, {chi}. Tra poco ho da fare: {impegno}, come da calendario.",
		],
		"tra_due_parole": [
			"Dunque, {chi}: ho contato i lampioni. Ne manca uno. O ho contato male.",
			"Stamattina ho firmato tre carte. Due erano la stessa.",
			"La provincia non risponde, {chi}. Insisto. È un metodo.",
			"Pensavo di mettere un cartello in piazza. Non so ancora cosa scriverci.",
			"Il timbro nuovo macchia, {chi}. Ne prendo atto.",
			"Ho riletto il regolamento, stanotte. Finisce bene.",
			"Un paese di quattro anime, {chi}, ha gli stessi moduli di una città.",
			"Mi si è scollata una suola. Salvo diversa disposizione, zoppico.",
			"Qualcuno ha spostato la sedia del municipio, {chi}. Indago con discrezione.",
			"Dunque. Avevo una cosa importante da dirLe. Era all'ordine del giorno.",
		],
	}

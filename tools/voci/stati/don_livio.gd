extends RefCounted
## Le battute degli stati d'animo di Don Livio: paura, fretta, scosso, giù di morale, rancore
## e giornate buone. Si aggiungono a tools/voci/don_livio.gd (tools/build_voices.gd).
## Nel panico prega e balbetta, apre la chiesa a chi bussa; da arrabbiato (raro) diventa
## gelido e preciso, da professore.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Hanno sparato! Dentro, in chiesa, presto, figlioli!", "Pater noster... cioè... gli spari! Non adesso, non adesso!"],
		"tira_dritto_morti": ["C'è un morto. Requiem aeternam... no, prima devo... mi lasci passare, figliolo!", "Un morto, Signore mio. E io che non so neanche... vado, vado!"],
		"tira_dritto_zombie": ["Vade retro! Cioè... scappi, figliolo! Quello non è un parrocchiano!", "Ce n'è uno in paese! In chiesa, tutti in chiesa! Libera nos a malo!"],
		"tira_dritto_terrore": ["Non ora, figliolo! Ora pro nobis, ma non ora!", "Signore, Signore... mi lasci andare, la prego!"],
		"tira_dritto_rivede": ["Stia lontano! Io... io La perdono, ma da lontano!", "Non... non faccia niente, per l'amor di... di tutti! Aiuto!"],
		"rivede_colpevole": ["È tornato! In chiesa, figlioli, presto! Il portone!", "Eccolo! Miserere nobis! Tutti dentro, tutti dentro!"],
		"tira_dritto_fretta": ["Mi scusi, figliolo: {motivo}. Più tardi, più tardi, in sacrestia.", "Ehm, non posso: {motivo}. Il Signore aspetta, cioè... no, non aspetta. Dopo!"],
		"tira_dritto_soccorso": ["C'è un'anima a terra! Mi faccia passare, figliolo!", "Presto, presto! Prima il corpo, poi l'anima. Largo!"],
		"tira_dritto_denuncia": ["Devo avvertire l'appuntato. Questo non è segreto di confessione: questo si dice!", "In caserma, subito! Mi scusi, figliolo, il dovere."],
		"porta_terrore": ["La canonica è chiusa! Vada... vada in pace, ma vada!", "Non apro! Se è un'anima in pena, preghi da lì!"],
		"scappa_dal_dialogo": ["Basta, figliolo, basta... devo chiudere il portone!", "Oh, Signore. No. Mi scusi. Devo andare!"],

		# scosso: le ore dopo lo spavento
		"saluto@scosso": ["{saluto}, figliolo. Mi perdoni, ho ancora il rosario che trema.", "Ah. È Lei. Deo gratias. Ogni passo fuori dalla porta mi pare... lasci stare.", "{saluto}. Parli piano, La prego. Oggi ho detto più preghiere vere che in ventotto anni."],
		"come_va@scosso": ["Ho sbagliato il Padre Nostro. Due volte. E quello lo so, figliolo.", "Come va... le mani non stanno ferme. Per uno che deve essere preciso, è un guaio. Cioè, per l'ostia."],
		"chiacchiera@scosso": ["Oggi la chiesa resta aperta. Chi ha paura entra. Io sono già dentro da stamattina.", "La paura, figliolo, è una reazione. Si innesca e non si ferma più. Cioè... è una prova. Una prova del Signore."],
		"congedo@scosso": ["Vada, figliolo. E si chiuda in casa. È un consiglio, non una benedizione."],

		# giù di morale
		"saluto@bassa": ["{saluto}. Mi scusi, oggi il pastore è più smarrito delle pecore.", "Ah, {saluto}, figliolo. Se cerca una parola di conforto, oggi ne ho poche.", "{saluto}. [[Dica pure, ma abbia pazienza con me|Mi dica, e perdoni la faccia]]."],
		"come_va@bassa": ["Che croce, figliolo. E non è un modo di dire.", "Male. Ho predicato la speranza a tre banchi vuoti.", "Mah. Ci sono giorni in cui la tonaca pesa il doppio. Oggi il triplo."],
		"congedo@bassa": ["Vada in pace. Almeno Lei.", "Sì, arrivederci. Preghi per me, se Le avanza.", "Arrivederci, figliolo. Scusi il poco."],

		# con chi gli ha fatto un torto: gelido e preciso
		"saluto@nemico": ["Lei. Che è un piacere non glielo dico: sarebbe una bugia, e ne dico già abbastanza.", "{saluto}. Mi dica con esattezza cosa vuole. Con esattezza.", "Ah. Il perdono è il mio mestiere, figliolo. Ma oggi il mestiere mi riesce male."],
		"come_va@nemico": ["Questo, figliolo, non La riguarda. È un errore di metodo anche chiederlo.", "Andrebbe meglio con qualche scusa da parte Sua. Sincera, possibilmente.", "Prego per Lei. A denti stretti, ma prego."],
		"congedo@nemico": ["Vada. E rifletta. Ha molto materiale.", "Arrivederci. La porta della chiesa è aperta a tutti. Quella della canonica, meno.", "Vada in pace. Lontano, se possibile."],

		# giornate buone
		"saluto@alta": ["{saluto}, figliolo! Oggi il Signore è di buon umore, e io pure. Cioè, di riflesso.", "Oh, {saluto}! Senta che campane. Cioè, non suonano. Ma me le sento dentro!", "{saluto}! Giornata di grazia. Gaudeamus! Cioè, rallegriamoci. L'ho detto giusto?"],
		"chiacchiera@alta": ["Oggi a messa erano in sette. Sette! Ho quasi fatto la predica lunga.", "Stamattina canticchiavo il Tantum Ergo. Le parole non me le ricordavo, ma l'aria c'era tutta."],
		"come_va@alta": ["Bene, figliolo, bene! La gioia è come un catalizzatore: cioè... come lo Spirito Santo.", "Deo gratias, benissimo. Oggi non ho dubbi. Cioè, ne ho meno."],
		"congedo@alta": ["Vada in pace, e stavolta lo dico volentieri!", "Arrivederci, figliolo! Dio La benedica. E anche me, già che c'è."],

		# compagne delle battute che avevano una sola variante per lo stato
		"accusa_basta@nemico": ["Basta. Lei accusa e io assolvo: è il mio mestiere. Ma oggi con Lei faccio sciopero."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Gesù, Giuseppe e Maria!", "Uno sparo! Cioè... Signore, pietà!"],
		"riflesso_rumore": ["Chi va là? Cioè, chi è?", "Santo cielo, cos'è stato?"],
		"riflesso_caduta": ["Oh! Non era il candelabro, vero?", "Cos'è caduto? Ehm."],
		"riflesso_a_terra": ["Figliolo! Tutto bene?!", "Madonna santa, è caduto! Aiutiamolo!"],
	}

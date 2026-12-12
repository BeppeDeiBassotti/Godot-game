extends RefCounted
## Le battute degli stati d'animo di Ottavio: paura, fretta, scosso, giù di morale, rancore e
## giornate buone. Si aggiungono a tools/voci/ottavio.gd (tools/build_voices.gd).
## È il portalettere: una capra sola, Ginevra, e il cane. Nel panico fa muro davanti alla
## stalla; da arrabbiato stringe il coltello in tasca e si allontana; da contento dice una
## frase intera.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Spari. Ginevra è sola. Vado.", "Hanno sparato. La posta aspetta. Ginevra no."],
		"tira_dritto_morti": ["Uno a terra. Fermo. Ginevra l'aveva detto. Non adesso.", "Un morto. Non parlo. Cammino."],
		"tira_dritto_zombie": ["Quello è sceso. Indietro. Indietro da Ginevra.", "Ce n'è uno. Otto l'ha sentito prima. Via."],
		"tira_dritto_terrore": ["No. Dopo.", "Ginevra. Vieni qui. Tu no: tu lasciami."],
		"tira_dritto_rivede": ["Indietro. Ho il coltello in tasca. Lì resta, se stai lontano.", "Tu. No. Un passo e Otto non lo tengo."],
		"rivede_colpevole": ["È tornato. Dentro. Tutti.", "Eccolo. Otto ringhia. Chiudete."],
		"tira_dritto_fretta": ["'Giorno. Posta. {motivo}.", "Dopo. Il giro. {motivo}."],
		"tira_dritto_soccorso": ["Uno a terra. Sposta.", "C'è da tirarlo su. Largo."],
		"tira_dritto_denuncia": ["Vado da quello in divisa. Non mi piace. Vado lo stesso.", "L'appuntato deve sapere. Dopo parlo. Forse."],
		"porta_terrore": ["Non apro. Ginevra è dentro con me.", "Via dalla porta. Otto è sveglio."],
		"scappa_dal_dialogo": ["Basta. Ginevra chiama.", "Sentito? Vado."],

		# scosso: le ore dopo lo spavento
		"saluto@scosso": ["'Giorno. Piano. Otto è ancora teso.", "Tu. Mh. Oggi guardo chi arriva.", "{saluto}. Ginevra non mangia da stamattina. Neanche io."],
		"come_va@scosso": ["Ho consegnato una lettera alla casa sbagliata. Mai successo.", "Le mani. Guarda. Non stanno ferme sul sacco."],
		"chiacchiera@scosso": ["Ginevra ha detto: stanotte in stalla. Dormo lì.", "Otto è sotto il letto. Di solito ci va per la campana. Oggi no."],
		"congedo@scosso": ["Vai. Dritto a casa."],

		# giù di morale
		"saluto@bassa": ["'Giorno. Basta così.", "Mh. Oggi nemmeno Ginevra mi parla.", "Tu. [[Poche parole|Corto]]. Oggi pesa il sacco."],
		"come_va@bassa": ["Male. Il sacco è vuoto e pesa lo stesso.", "Stanotte ho dormito in stalla. Capisci da te.", "Chiedilo a Ginevra. A me no."],
		"congedo@bassa": ["Mh. Vai.", "Sì. Il giro mi aspetta.", "'Sera. O quello che è."],

		# con chi gli ha fatto un torto
		"saluto@nemico": ["Tu. La mano resta in tasca. Meglio per tutti e due.", "Per te niente posta. E niente saluto.", "Mh. Otto ti ha riconosciuto. Anche io."],
		"come_va@nemico": ["Non a te.", "Ginevra dice di non risponderti. La ascolto.", "Andava. Poi sei arrivato."],
		"congedo@nemico": ["Vai. Lontano dalla stalla.", "Cammina. Io ti guardo andare.", "Mh. Non ripassare."],

		# giornate buone: dice una frase intera
		"saluto@alta": ["Oggi il saluto te lo dico tutto intero, perché è una bella giornata: buona giornata a te.", "{saluto}. Oggi ho posta per tutti e nessuna è una bolletta.", "Oh. Tu. Bene. Ginevra stamattina ha detto una cosa bella. Non te la dico, ma era bella."],
		"chiacchiera@alta": ["Oggi Otto ha rincorso la corriera e l'ha quasi presa. Era contento. Anche l'autista.", "Ho portato una cartolina. Dal mare. Non era per me, ma l'ho guardata tutta la strada.", "Ginevra ha fatto un salto sul muretto. Alla sua età. Che è un'età che non si dice."],
		"come_va@alta": ["Bene. Oggi lo dico senza che me lo chiedi due volte.", "Giornata buona. Gambe buone. Ginevra d'accordo.", "Bene, va. Segnalo sul calendario, che capita di rado."],
		"congedo@alta": ["Ciao. Domani ti porto qualcosa. Anche se non hai posta.", "Vai. E salutami chi incontri. Oggi saluto tutti."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Sparo. Ginevra!", "Mh! Vicino."],
		"riflesso_rumore": ["Chi è?", "Otto. Hai sentito?"],
		"riflesso_caduta": ["Caduto qualcosa.", "Mh?"],
		"riflesso_a_terra": ["Ehi. Su. Ti alzi?", "Giù. Male?"],
	}

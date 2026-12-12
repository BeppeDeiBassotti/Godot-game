extends RefCounted
## Le battute degli stati d'animo di Michele: quasi niente, come sempre. Nel panico non corre
## a casa: sparisce verso il bosco. Si aggiungono a tools/voci/michele.gd.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["...No.", "Rumore brutto. Vado."],
		"tira_dritto_morti": ["Non respira. Vado via.", "...Ho visto. Non parlo."],
		"tira_dritto_zombie": ["Quello non conta i passi. Scappa.", "È sceso. Io vado dove non scende."],
		"tira_dritto_terrore": ["No.", "...Non adesso."],
		"tira_dritto_rivede": ["Tu no.", "...Via."],
		"rivede_colpevole": ["È lui.", "È tornato. Mamma!"],
		"tira_dritto_fretta": ["Dopo. Mh.", "Devo andare. {motivo}."],
		"tira_dritto_soccorso": ["Uno è caduto. Sposta.", "C'è uno per terra. Corro."],
		"tira_dritto_denuncia": ["Lo dico a quello col cappello.", "Devo dirlo. Dopo."],
		"porta_terrore": ["...Non c'è nessuno.", "Vai via."],
		"scappa_dal_dialogo": ["...Devo andare.", "Senti? Io vado."],

		# scosso
		"saluto@scosso": ["...Mh.", "Sei tu. Va bene.", "Mh. Oggi il bosco è zitto. Non mi piace."],
		"come_va@scosso": ["Ho contato i passi. Erano sbagliati.", "...Mh. Non bene."],
		"chiacchiera@scosso": ["Quando ha fatto il rumore, gli uccelli sono andati via tutti. Non sono tornati.", "La mamma mi tiene la mano. Non ho più sei anni. La lascio fare."],
		"congedo@scosso": ["Mh. Stai dentro."],

		# giù di morale
		"saluto@bassa": ["...", "Mh. No.", "Oggi no. [[Mh|Dopo]]."],
		"come_va@bassa": ["Mh. Male.", "Vado sul larice. Lì passa.", "Non lo dico."],
		"congedo@bassa": ["Mh.", "...Ciao.", "Vado.", "Sì. [[Via|Ciao]]."],

		# con chi gli ha fatto un torto
		"saluto@nemico": ["Tu. No.", "...Ti ho visto, quella volta.", "Mh. Lontano."],
		"come_va@nemico": ["A te non lo dico.", "...No.", "Lo sai tu, come va."],
		"congedo@nemico": ["Vai.", "Mh. Non tornare.", "...", "Il bosco ti guarda. [[Io pure|Anche io]]."],

		# giornate buone
		"saluto@alta": ["Mh! ...Ciao.", "Sei tu. Oggi va bene. Siediti.", "Ciao. La gazza oggi ha portato un bottone d'oro."],
		"chiacchiera@alta": ["Oggi i passi erano giusti. Tutti.", "Il larice storto ha un nido nuovo. Non lo dico a Nino.", "Il papà ha fischiato. Lo fa quando è contento. L'ho contato: due volte."],
		"come_va@alta": ["Bene. Mh.", "Oggi bene. Non chiedere perché, si rompe."],
		"congedo@alta": ["Ciao. Torna.", "Mh. A domani."],

		# compagne delle battute che avevano una sola variante per lo stato
		"accusa_offeso@nemico": ["Tu lo dici a me. Mh. Io so cosa hai fatto tu."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["...!", "Rumore brutto."],
		"riflesso_rumore": ["...Chi cammina?", "Non era il bosco."],
		"riflesso_caduta": ["È caduto.", "...Cos'era?"],
		"riflesso_a_terra": ["...Ti alzi?", "È giù."],
	}

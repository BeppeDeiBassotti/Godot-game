extends RefCounted
## Gli argomenti di Michele, 11 anni. Quasi muto: "Mh."; se ti stima, una frase sola,
## strana e precisa. Perché vada nel bosco di notte non si sa e non si saprà (decisione
## dell'utente): nessuna risposta lo spiega. Segreti: la gazza che gli porta le cose che
## brillano, le poesie perfette, il disegno del papà nella montagna con la luce. Sa che la
## statua l'ha rotta Nino.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"m_scuola", "Che cosa studi?", {
			"answer_surface": "Le frazioni.",
			"answer_half": "Mi piacciono i numeri che non finiscono. Tre, uno, quattro, uno, cinque. Non finisce mai. Come il bosco.",
			"min_rapport_half": 15.0, "affection_delta": 1.0,
		}),
		T.topic(&"una_frase_intera", "Ti piace scrivere?", {
			"secret_id": &"poesie", "sensitivity": 3.0, "refusal": "...",
			"answer_surface": "Mh.",
			"answer_half": "Le parole sono come i sassi del torrente: se le metti nell'ordine giusto, l'acqua ci passa sopra e fa una musica. ...Mh.",
			"min_rapport_half": 30.0, "teaches_half": [&"michele_frase_intera"],
			"answer_truth": "Ne scrivo una per ognuno. Anche per te. Non è finita.",
			"min_rapport_truth": 65.0, "teaches_truth": [&"michele_poesie"],
		}),
		T.topic(&"chi_e_nel_disegno", "Chi c'è nel disegno appeso in classe?", {
			"clues": [&"disegno_in_classe", &"disegno_di_michele"], "secret_id": &"disegno_miniera", "sensitivity": 6.0,
			"refusal": "...",
			"answer_surface": "È inventato.",
			"answer_half": "Uno con la luce. Dentro la montagna. Di notte la montagna, ogni tanto, ha una luce.",
			"min_rapport_half": 35.0, "teaches_half": [&"luci_sentiero_miniera"],
			"answer_truth": "Il papà. Con la lanterna. Entra nel monte. Io c'ero per conto mio. Non dirlo.",
			"min_rapport_truth": 70.0, "teaches_truth": [&"michele_papa_nel_monte"],
		}),
		T.topic(&"m_gazza", "Hai un animale?", {
			"secret_id": &"gazza", "sensitivity": 3.0, "refusal": "...",
			"answer_surface": "Mh.",
			"answer_half": "Una gazza. Non è mia. Io sono suo. Porta le cose che brillano.",
			"min_rapport_half": 30.0, "teaches_half": [&"michele_gazza"],
			"answer_truth": "Sotto il ponte c'è una latta. Gli occhiali del dottore, il ditale della mamma, una chiave. Li ha presi lei. Puoi riportarli. Lei non si offende.",
			"min_rapport_truth": 60.0, "teaches_truth": [&"michele_latta_ponte"],
		}),
		T.topic(&"m_bosco", "Vai mai nel bosco?", {
			"about": &"bosco", "refusal": "...",
			"answer_surface": "Mh.",
			"answer_half": "Di giorno ci sono i funghi. Di notte ci sono altre cose.",
			"min_rapport_half": 25.0, "teaches_half": [&"michele_bosco_notte"],
			"answer_truth": "Conto i passi. Da casa al larice storto sono milleduecentoquattordici. Ogni notte uguale. Se un giorno sono di più, vuol dire che è cambiato qualcosa.",
			"min_rapport_truth": 60.0, "teaches_truth": [&"michele_conta_passi"],
		}),
		T.topic(&"m_bosco_perche", "Perché ci vai, di notte?", {
			"parent": &"m_bosco", "requires": [&"michele_bosco_notte"], "refusal": "...",
			"answer_surface": "Mh.",
			"answer_half": "Perché di giorno non c'è.",
			"min_rapport_half": 40.0,
		}),
		T.topic(&"m_papa", "Vai d'accordo col papà?", {
			"about": &"ernesto",
			"answer_surface": "Mh. Sì.",
			"answer_half": "Il papà di notte va verso la miniera. Io vado dall'altra parte.",
			"min_rapport_half": 20.0, "teaches_half": [&"ernesto_visto_notte"],
		}),
		T.topic(&"m_statua", "Cos'è successo alla statua della chiesa?", {
			"about": &"chiesa", "secret_id": &"statua_rotta", "refusal": "...",
			"answer_surface": "Mh.",
			"answer_half": "Non sono stato io. Ma va bene così.",
			"min_rapport_half": 40.0, "teaches_half": [&"michele_non_statua"],
		}),
		T.topic(&"m_animali", "Ti piacciono gli animali?", {
			"answer_surface": "La capra di Ottavio mi guarda. Le altre capre no.",
			"answer_half": "Ginevra sa dove vado. Non lo dice a nessuno.",
			"min_rapport_half": 20.0, "affection_delta": 1.0,
		}),
	]

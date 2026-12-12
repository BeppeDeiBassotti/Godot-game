extends RefCounted
## Le battute degli stati d'animo di Aldo: paura, fretta, scosso, giù di morale, rancore e
## giornate buone. Si aggiungono a tools/voci/aldo.gd (tools/build_voices.gd).
## Nel panico dà ordini a tutti e poi si chiude in municipio per primo; da arrabbiato
## diventa formale fino al ridicolo; da contento fa un discorso.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Colpi d'arma da fuoco! Si dispone l'immediato rientro nelle abitazioni! Cominciando dal sottoscritto!", "Primo: calma! Secondo: tutti dentro! Terzo... il terzo dopo! Mi faccia passare!"],
		"tira_dritto_morti": ["Un decesso sulla pubblica via! Non di mia competenza! Appuntato! Dov'è l'appuntato?", "C'è un morto. Non è a verbale, non l'ho visto, non c'ero. Mi lasci andare!"],
		"tira_dritto_zombie": ["Un soggetto non identificato in centro abitato! Si evacua! Io per primo, per dare l'esempio!", "Quello non è iscritto all'anagrafe! Via, via! In municipio!"],
		"tira_dritto_terrore": ["Non ora! Il sindaco non riceve! Il sindaco scappa!", "Si proceda... si proceda alla fuga! Mi lasci passare!"],
		"tira_dritto_rivede": ["Lei! Stia a distanza regolamentare! Dieci metri! Venti!", "Non mi tocchi! Sono un pubblico ufficiale! Più o meno! Aiuto!"],
		"rivede_colpevole": ["È tornato! Si dispone la chiusura di porte e finestre! Immediata!", "Eccolo! Cittadini, tutti dentro! È un'ordinanza! Urgente!"],
		"tira_dritto_fretta": ["Mi scusi: {motivo}. Si procederà, si procederà. Più tardi.", "Non ora: {motivo}. Presenti domanda scritta e Le rispondo."],
		"tira_dritto_soccorso": ["C'è un cittadino a terra! Largo all'amministrazione!", "Mi faccia passare! Un sindaco soccorre. Lo dice il buonsenso, se non il regolamento."],
		"tira_dritto_denuncia": ["Devo informare l'Arma. Immediatamente. Per le vie brevi.", "In caserma! Si tratta di comunicazione urgente tra autorità!"],
		"porta_terrore": ["Il municipio è chiuso! Per motivi di ordine pubblico! Si allontani!", "Non si apre! Orario di ricevimento sospeso a tempo indeterminato!"],
		"scappa_dal_dialogo": ["La seduta è sospesa! Sospesa! Mi rifugio... mi ritiro!", "Primo: basta. Secondo: scappo. Arrivederci!"],

		# scosso: le ore dopo lo spavento
		"saluto@scosso": ["{saluto}. Mi perdoni se non mi alzo: le ginocchia non hanno ancora ricevuto il cessato allarme.", "Ah. È Lei. Bene. Oggi verifico l'identità di chiunque si avvicini.", "{saluto}. Ho la fascia al contrario e non ho la forza di girarla."],
		"come_va@scosso": ["Ho timbrato sei fogli bianchi per calmarmi. Non ha funzionato.", "L'amministrazione è scossa. Lo metta pure a verbale: scossa."],
		"chiacchiera@scosso": ["Sto scrivendo un'ordinanza contro la paura. Sono fermo al primo articolo.", "Stanotte ho dormito in municipio, con la porta sbarrata. Per vigilare, si capisce."],
		"congedo@scosso": ["Vada. E rientri al domicilio senza soste intermedie. È un consiglio del sindaco."],

		# giù di morale
		"saluto@bassa": ["{saluto}. Lo sportello è aperto. Il sindaco, oggi, un po' meno.", "Sì. {saluto}. Dica, e non si aspetti un discorso.", "{saluto}. [[Oggi niente fascia: non è giornata|Oggi si riceve in forma ridotta]]."],
		"come_va@bassa": ["Male. Ma non lo metta agli atti.", "Stanotte ho timbrato fogli bianchi. Quando li timbro, non chieda.", "Primo: male. Secondo: non c'è un secondo."],
		"congedo@bassa": ["Sì. Arrivederci. La seduta è tolta, e anche la voglia.", "Vada pure. Io resto qui a non fare niente con dignità.", "Arrivederci. Chiuda la porta: fa corrente, e il Comune non ha fondi per i raffreddori."],

		# con chi gli ha fatto un torto: formale fino al ridicolo
		"saluto@nemico": ["La informo che la Sua presenza è annotata. Con dispiacere.", "{saluto}, si fa per dire. Il Suo comportamento sarà oggetto di apposita ordinanza.", "Lei. Prenda il numero. Non ci sono numeri. Attenda lo stesso."],
		"come_va@nemico": ["La domanda è respinta per carenza di titolo.", "Lo stato del sindaco non è informazione dovuta a Lei. Si è protocollato il diniego.", "Andava meglio prima del Suo arrivo. Risulta agli atti."],
		"congedo@nemico": ["Si allontani. È un invito. Il prossimo è un verbale.", "Arrivederci. La presente vale come congedo e come diffida.", "Vada. E non torni senza una lettera di scuse, in carta semplice."],

		# giornate buone: fa un discorso
		"saluto@alta": ["{saluto}! Cittadino! In questa lieta giornata, il sindaco La saluta. E ha preparato due parole. Tre.", "Oh, {saluto}, {saluto}! Oggi inaugurerei qualsiasi cosa. Ha qualcosa da inaugurare?", "{saluto}! Primo: che bella giornata. Secondo: che bel paese. Terzo: che bel sindaco, se permette."],
		"chiacchiera@alta": ["Oggi ho firmato quattro ordinanze e mi sono piaciute tutte. Una la incornicio.", "Stamattina la fascia mi cadeva a pennello. Sono cose che un amministratore sente.", "Ho fatto un discorso alla fontana. C'erano due persone e una capra. Hanno applaudito in due."],
		"come_va@alta": ["Ottimamente! Si dia atto del buon umore del sindaco.", "Primo: bene. Secondo: benissimo. Terzo: lo ripeto volentieri."],
		"congedo@alta": ["Arrivederci, e viva Pianvecchio! Lo dica anche Lei. Non è obbligatorio. Quasi.", "Vada, vada, con la benedizione del Comune!"],

		# compagne delle battute che avevano una sola variante per lo stato
		"accusa_basta@nemico": ["Si verbalizza che Lei ha esaurito la pazienza del Comune. E il Comune ne aveva poca."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Chi ha autorizzato?! Cioè... aiuto!", "Uno sparo nel mio comune! Al riparo, primo il sindaco!"],
		"riflesso_rumore": ["Chi va là? Si qualifichi!", "Cos'è stato? Lo metto all'ordine del giorno."],
		"riflesso_caduta": ["Cos'è caduto? Se è patrimonio comunale, qualcuno risponde.", "Oh! Che fracasso irregolare."],
		"riflesso_a_terra": ["Cittadino! Si è fatto male?!", "È caduto! Qualcuno provveda! Io coordino!"],
	}

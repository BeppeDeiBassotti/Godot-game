extends RefCounted
## Desideri, paure, regali e il grido del panico di Michele (Fears, Panic, WishTalk, GiftTalk):
## poche parole, spesso nessuna. Si aggiungono a tools/voci/michele.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Che torna. La gazza. ...Le piacciono le cose che brillano.", "...La gazza. Tutti i giorni. Non solo quando vuole lei."],
		"desiderio_medio": ["C'è un libro. Nella vetrina della Pina. Costa tanto. Lo leggo da fuori.", "Il libro in vetrina. Ha girato pagina una volta sola. Era il vento."],
		"desiderio_no": ["...Niente.", "Mh. Non lo so."],
		"confida_paura": ["Quando gridano. ...Anche quando ridono forte in tanti.", "La campana. Entra nella testa e non esce. Il buio no. Il buio sta zitto."],
		"confida_paura_no": ["No.", "...Perché?"],
		"regalo_sogno": ["...Brilla. Questa la vede da lontano.", "Mh. È per lei. Però grazie. ...Grazie a te."],
		"regalo_odia": ["Non la voglio.", "...Dallo a Nino. A me no."],
		"panico_inizio": ["...!", "No. No no no."],
		"paura_campana": ["Basta. Falla smettere.", "...Troppo forte. Troppo."],
	}

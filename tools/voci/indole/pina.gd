extends RefCounted
## Desideri, paure, regali e il grido del panico di Pina (Fears, Panic, WishTalk, GiftTalk):
## conta, e abbassa la voce sui soldi. Si aggiungono a tools/voci/pina.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Che paghino tutti entro sabato. Un sabato solo. E un quadernino nuovo, che il mio è finito di debiti altrui.", "Voltare pagina, proprio la pagina: un quaderno nuovo, tutto bianco, e nessun nome dentro."],
		"desiderio_medio": ["Nino alla scuola media in città. Ho fatto i conti sette volte. Non mi chieda come tornano.", "Mandare il mio Ninetto a studiare giù. Lui ha la testa. Io ci metto il resto. E non lo dica in giro, per carità."],
		"desiderio_no": ["Che non mi si chieda lo sconto. Le serve altro?", "A me? Tre etti di tranquillità. Ma non ne tengo."],
		"confida_paura": ["I ladri. Chiudo, torno, controllo. Chiudo, torno, controllo. Tre volte ogni sera. E quando Bill sta davanti alla vetrina conto anche le caramelline.", "Che mi entrino in casa di notte. Con Nino di là. Una cosa si ricompra. Il resto no."],
		"confida_paura_no": ["Dell'inventario, La ringrazio.", "Una bottegaia non ha paura. Ha la serratura."],
		"regalo_sogno": ["Bianco. Tutto bianco. E la copertina rigida! Guardi, questo non lo uso per i debiti. Questo lo tengo.", "Un quaderno nuovo! Ma Lei lo sa quanto costa? Io sì. Grazie. Davvero, grazie."],
		"regalo_odia": ["No. No no. Io le cose le vendo, non le prendo così. E poi quella roba finisce in pattumiera in due giorni. Se la riprenda.", "E perché me lo dà? Cosa ha sentito dire? Io non ho bisogno di niente. Niente. Lo rimetta via."],
		"panico_inizio": ["Nino! Nino, vieni qui! Chiudo! Chiudo tutto!", "Si chiude! Fuori tutti, si chiude! Ninooo!"],
	}

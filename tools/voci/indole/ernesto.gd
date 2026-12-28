extends RefCounted
## Desideri, paure, regali e il grido del panico di Ernesto (Fears, Panic, WishTalk, GiftTalk):
## fuma la rabbia e dice poco; le paure le dice guardando altrove. Si aggiungono a tools/voci/ernesto.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Vincere una mano al dottore, il giovedì. Con un mazzo nuovo, neh: quello del Gigi lui lo conosce carta per carta.", "Mh. Una partita vinta contro il dottore. Una. Poi sto zitto fino a Pasqua."],
		"desiderio_medio": ["La legna in casa prima della neve. Tutta. L'anno che non ce la faccio è l'anno che comincio a morire.", "Finire la catasta prima che scenda la neve. La schiena dice di no. Io alla schiena non do retta."],
		"desiderio_no": ["Mh. Che mi lascino lavorare in pace, neh.", "Cosa mi farebbe piacere. Boja, che domande. Niente."],
		"confida_paura": ["Il fuoco dove non c'è una porta. Chi è stato sotto terra lo sa. E la campana, quando suona da sola. Di quella non parlo.", "Il buio no. Il buio l'ho scavato. È il fuoco al chiuso, che ti mangia l'aria prima di te. <<Le basti|Ti basti>>."],
		"confida_paura_no": ["Paura? Ho fatto la miniera, io.", "Mh. Paura della gente che fa troppe domande, neh."],
		"regalo_sogno": ["Un mazzo nuovo. Boja. Giovedì il dottore ride meno. ...Grazie, neh.", "Carte che non ha ancora toccato nessuno. Questo è un regalo da cristiano."],
		"regalo_odia": ["Cosa me ne faccio? <<Lo sa|Lo sai>> bene cosa me ne faccio. Niente. <<Se lo riprenda|Riprenditelo>>.", "No. Quella roba qui non entra. E non me lo <<chieda|chiedere>> due volte, neh."],
		"panico_inizio": ["Dentro! L'Ines e il bambino dentro! Alla porta ci sto io!", "Boja! In casa, tutti! Di qui non passa nessuno!"],
		"paura_fuoco": ["Boja, <<spenga|spegni>> quell'affare. Subito, neh.", "Via quella fiamma. L'ho vista correre in una galleria, una volta. Una basta."],
		"paura_campana": ["La campana. No. Così non la suona nessuno, così.", "Ha suonato anche quella notte. ...Lasciamo stare."],
		# l'arma che tiene in casa (HomeGuns)
		"arma_prende": ["Boja, adesso basta. Vado giù a prenderlo, neh.", "Ines, dentro con il bambino. Io vado a prendere quello di mio padre."],
		"arma_avverte": ["<<Se ne vada|Vattene>>. Non lo dico due volte, neh.", "Fermo lì. Mio padre ci tirava alle volpi. Io non ho mai imparato la differenza."],
		"arma_zombie": ["Dentro, tutti! A questa bestia ci penso io, boja!", "Vieni, vieni. In miniera ho visto di peggio, neh."],
		"arma_ripone": ["Finita. Lo rimetto dov'era. Nessuno ha visto niente, neh.", "Mh. Torna a dormire anche lui."],
		"arma_sparita": ["Boja. Il fucile di mio padre. Non c'è più!", "Chi ha aperto il baule? Chi?! Il fucile, l'hanno portato via!"],
	}

extends RefCounted
## Desideri, paure, regali e il grido del panico di Ines (Fears, Panic, WishTalk, GiftTalk):
## parla in fretta, ride per coprire. Si aggiungono a tools/voci/ines.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Un vasetto profumato sul davanzale, guarda come sono messa! Che quando apro la finestra non sento solo la legna.", "Una cosa che profumi, da mettere in cucina. Al mare ne avevo una fila intera. Cioè... quando ero via, ecco."],
		"desiderio_medio": ["C'è una rivista di cucina che dà un premio. Un premio vero! Non dirlo a Ernesto, che poi mi guarda come se avessi la febbre.", "Vincere un premio con una ricetta mia. Mia, col mio nome sotto. Ti sembra una scemenza? A me no."],
		"desiderio_no": ["A me? Ma a me basta che siano tutti seduti a tavola. Su, su.", "Eh, se comincio con l'elenco facciamo notte. Un'altra volta."],
		"confida_paura": ["Il buio fuori. Dentro no, dentro accendo. Ma fuori, dopo il ponte, non ci vado neanche se mi pagano. E quando un uomo alza la voce. Lì mi si ferma tutto.", "Quando qualcuno grida. Anche se non grida con me. Mi viene freddo alle mani. È una cosa vecchia, lascia stare."],
		"confida_paura_no": ["Io? Che finisca il sale! Su, parliamo d'altro.", "Madonna santa, che domande. Niente, niente."],
		"regalo_sogno": ["Ma senti che profumo! Vieni, vieni qua: lo metto subito alla finestra. Madonna santa, mi fai piangere!", "Per il mio davanzale? Ma chi te l'ha detto? Ma grazie! Guarda come ci sta bene!"],
		"regalo_odia": ["No. No, quella roba in casa mia no. Portala via. Per favore.", "Mettila via. Non te lo chiedo due volte. ...Scusa. Mettila via."],
		"panico_inizio": ["Michele! Micheleee! A casa! Subito!", "Aiuto! Madonna santa, aiuto! Dentro, tutti dentro!"],
	}

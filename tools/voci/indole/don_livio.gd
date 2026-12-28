extends RefCounted
## Desideri, paure, regali e il grido del panico di Don Livio (Fears, Panic, WishTalk, GiftTalk):
## gentile e impacciato, il latino gli viene storto. Si aggiungono a tools/voci/don_livio.gd (tools/build_voices.gd).


static func lines() -> Dictionary:
	return {
		"desiderio_piccolo": ["Che Bill, stasera, mangi una minestra calda. Tutta. Lui dice sempre di sì e poi la dà ai corvi.", "Oh, poca cosa, figliolo. Un piatto caldo per quel ragazzo della fermata. Se lo porto io dice che è carità. È solo minestra."],
		"desiderio_medio": ["Il tetto della chiesa. Quando piove dico messa con l'ombrello. I fedeli pensano che sia liturgia.", "Rifare il tetto, entro l'anno. Ho fatto i calcoli: portata, pendenza, dilatazione... ehm. Cioè, ho pregato molto."],
		"desiderio_no": ["Ehm, la pace nel mondo. Si dice così, no?", "Oh, a me basta poco, figliolo. Deo... Deo volente, ecco."],
		"confida_paura": ["La campana quando suona e io ho la corda in canonica. Non c'è una spiegazione. Io le cerco sempre, le spiegazioni, e lì non c'è.", "Il fuoco. Un attimo di distrazione, una fiammella azzurra, e... per le candele, intendo. Le candele della chiesa."],
		"confida_paura_no": ["Un sacerdote confida nel Signore. Di solito. Ehm.", "Paura... no, no. È l'umidità, che mi fa tremare le mani."],
		"regalo_sogno": ["Ma è ancora calda! La porto subito a quel ragazzo. Figliolo, Lei non sa... no, forse lo sa. Grazie.", "Minestra! Per me? Ah, per lui! Dio La benedica. Lo dico raramente così convinto."],
		"regalo_odia": ["Dove... dove l'ha presa? No. No, la rimetta dov'era. Per favore. È una cosa di famiglia.", "Non posso guardarla. Mi scusi. Ognuno ha un'età a cui non vuole tornare."],
		"panico_inizio": ["Domine, Domine! In chiesa! Venite in chiesa, è aperta!", "Signore, pietà! Pietà e... e in fretta!"],
		"paura_campana": ["No... no, la corda è in canonica. La corda ce l'ho io!", "Chi suona? Non sono io. Vi giuro, stavolta non sono io."],
		"paura_fuoco": ["La fiamma! Lontano, La prego, la tenga lontano... dai paramenti, ecco.", "Spenga, spenga! Basta una scintilla, Lei non ha idea di che cosa brucia."],
		# l'arma che tiene in casa (HomeGuns)
		"arma_prende": ["No, no, no... Non doveva vedere. Signore, dove l'ho messa...", "Il cassetto. Sì. Cioè, no. Oh, Signore, sì, il cassetto."],
		"arma_avverte": ["<<Se ne vada, la prego... la prego!|Vattene, ti prego... ti prego!>> Miserere mei... Non so nemmeno se è carica!", "Fermo! Non... non <<mi costringa. Mi tremano le mani, lo vede? Lo vede?!|costringermi. Mi tremano le mani, lo vedi? Lo vedi?!>>"],
		"arma_ripone": ["Cosa stavo per fare. Cosa stavo per fare, Signore.", "Ecco. Nel cassetto. Sotto i paramenti. Non è mai successo."],
		"arma_sparita": ["Non c'è. Oh, Signore, non c'è più. Qualcuno sa.", "Il cassetto è vuoto... Allora l'hanno trovata. Allora sanno."],
	}

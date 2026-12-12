extends RefCounted
## Le battute degli stati d'animo di Rosa: paura, fretta, scossa, giù di morale, rancore e
## giornate buone. Si aggiungono a tools/voci/rosa.gd (tools/build_voices.gd).
## Nel panico urla e raduna tutti dentro; da arrabbiata diventa gentilissima e gelida.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Hanno sparato! Dentro, dentro tutti, Madonna santa!", "Gli spari! Gigi! Gigi, chiudi la porta! Non adesso, tesoro, non adesso!"],
		"tira_dritto_morti": ["Un morto, tesoro, un morto! Io non ho visto niente e ho visto tutto! Fammi passare!", "Madonna santa, è lì per terra! Vado a chiudermi dentro, e tu fai lo stesso!"],
		"tira_dritto_zombie": ["Ce n'è uno in piazza! In piazza! Che nessuno esca, avete capito?", "Via, via! Quello non paga e non parla! Dentro tutti!"],
		"tira_dritto_terrore": ["Non adesso, tesoro! Non adesso!", "Madonna santa, Madonna santa... lasciami andare a casa!"],
		"tira_dritto_rivede": ["Stammi lontano! Lontano! Aiuto, è qui!", "Tu! Non un passo! Guarda che urlo, e io quando urlo mi sentono a valle!"],
		"rivede_colpevole": ["È tornato! È tornato! Dentro tutti, e sprangate!", "Eccolo! Lo dicevo io! Gigi, la porta! La porta!"],
		"tira_dritto_fretta": ["Tesoro, non posso: {motivo}! Dopo me lo racconti, eh? Dopo!", "Di corsa, di corsa: {motivo}! Ma tienimela in caldo, la notizia."],
		"tira_dritto_soccorso": ["C'è uno per terra, tesoro! Largo, largo!", "Fatemi passare! C'è un cristiano a terra, Madonna santa!"],
		"tira_dritto_denuncia": ["Devo dirlo all'appuntato! Prima a lui, poi a tutti gli altri!", "Corro in caserma! Questa la deve sapere subito, subito!"],
		"porta_terrore": ["È chiuso! Chiuso e sprangato! Non apro neanche al vescovo!", "Chi è? No, non mi interessa! Via dalla mia porta!"],
		"scappa_dal_dialogo": ["Basta, basta, tesoro! Devo chiudere le imposte!", "Oddio... no, io vado. Gigi! Gigi!"],

		# scossa: le ore dopo lo spavento
		"saluto@scosso": ["{saluto}, tesoro. Scusa la faccia: ho ancora le gambe molli.", "Ah, sei tu. Sei tu. Oggi conto chi entra, non i soldi.", "{saluto}. Parla pure, ma io tengo un occhio alla porta. Alla porta."],
		"come_va@scosso": ["Come va? Ho rotto tre bicchieri. Tre! Io che non ne rompo uno da anni.", "Tremo ancora, tesoro. E quando tremo io, vuol dire che il paese ha ragione di tremare."],
		"chiacchiera@scosso": ["Oggi niente pettegolezzi. Hai capito quanto è grave? Niente pettegolezzi!", "Stanotte la spranga la metto due volte. E Gigi dorme vestito."],
		"congedo@scosso": ["Vai, tesoro, vai. E di corsa a casa, eh. Di corsa."],

		# giù di morale
		"saluto@bassa": ["{saluto}. Sì, sì, entra. Non chiedermi di sorridere.", "Ah, {saluto}. Oggi la Rosa è chiusa, anche se la porta è aperta.", "{saluto}, tesoro. [[Dimmi cosa vuoi e basta|Oggi poche parole, eh]]."],
		"come_va@bassa": ["Lucido i bicchieri. Quando li lucido così, non chiedere.", "Male, tesoro. Ma tu non l'hai sentito da me.", "Si va avanti. Si va avanti, dicono. Dicono."],
		"congedo@bassa": ["Sì, ciao, tesoro. Chiudi piano.", "Vai, vai. Io resto qui a guardare le cartoline del mare.", "Ciao. E scusa: oggi non sono io."],

		# con chi le ha fatto un torto: gentilissima e gelida
		"saluto@nemico": ["Ma {saluto}, caro. Che piacere. Davvero.", "Oh, guarda chi c'è. Accomodati pure. Tanto il paese sa già tutto di te.", "Prego, prego. Sono gentile con tutti, io. Anche con te."],
		"come_va@nemico": ["Benissimo, grazie. Soprattutto quando non ti vedo.", "Bene. E stasera andrà meglio, quando racconto in giro cos'hai combinato.", "Che premura. Tienila per chi ti crede ancora."],
		"congedo@nemico": ["Arrivederci, caro. Salutami chi ti saluta ancora.", "Vai pure. La porta la conosci. Non sbatterla, che costa.", "Ciao ciao. Di te parliamo dopo. Tutti quanti."],

		# giornate buone
		"saluto@alta": ["{saluto}, tesoro! Oggi offro io! Be', il primo. Il primo!", "Oh, {saluto}! Vieni, vieni, che oggi canto e nessuno mi ferma!", "{saluto}! Che giornata, tesoro! Che giornata! Siediti e ascolta questa."],
		"chiacchiera@alta": ["Oggi ho dato del tesoro perfino all'appuntato. È diventato rosso come un peperone!"],
		"come_va@alta": ["Una meraviglia, tesoro! Sala piena e cassa che canta. Che canta!", "Benone! Oggi quasi quasi mi sembra di sentire il mare."],
		"congedo@alta": ["Ciao, tesoro! E torna stasera, che c'è festa! Festa!", "Vai, vai! E di' in giro che oggi la Rosa è di buon umore!"],

		# compagne delle battute che avevano una sola variante per lo stato
		"chiedi_vero_difende@nemico": ["Su {chi} da te non voglio sentire niente. Niente! Pensa ai fatti tuoi, che ne hai."],
		"cosa_fai@nemico": ["{sto}. E lo faccio meglio quando non ho te davanti.", "{sto}. Come vedi. E adesso hai visto.", "{sto}. Lo racconto a chi mi pare, e tu non sei tra quelli."],
		"mondo_ferito@nemico": ["Perdi sangue, vedo. Il dottore è di là. Io ho solo strofinacci, e sono puliti."],
		"offeso@nemico": ["Ancora? Tesoro no, a te tesoro non lo dico. Fuori da qui, e la lingua lavatela."],
		"parolaccia_offeso@nemico": ["Bravo, bravo. Anche sboccato. Stasera lo sa tutto il paese, questo pure."],
		"tono_diretto_male@nemico": ["Abbassa la cresta. Qui dentro comando io, e tu sei appena tollerato."],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Gesù! Uno sparo, uno sparo!", "Oddio, tesoro, cos'è stato?!"],
		"riflesso_rumore": ["Chi c'è? Chi c'è?", "Cos'era, tesoro? L'hai sentito?"],
		"riflesso_caduta": ["Se è un bicchiere, lo paghi. Lo paghi.", "Cos'è caduto? Cos'è caduto?"],
		"riflesso_a_terra": ["Tesoro! Tesoro, tutto bene?!", "Oddio, è per terra! Aiutatelo!"],
	}

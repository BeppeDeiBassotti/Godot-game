extends RefCounted
## Le battute degli stati d'animo di Ettore: paura, fretta, scosso, giù di morale, rancore e
## giornate buone. Si aggiungono a tools/voci/ettore.gd (tools/build_voices.gd).
## Nel panico prima scappa, poi se c'è un ferito torna tremando con la borsa; ha paura del
## sangue e della morte (la sua); da arrabbiato diventa clinico.


static func lines() -> Dictionary:
	return {
		# chi non si ferma a parlare (TalkGate, Terror)
		"tira_dritto_spari": ["Hanno sparato! Oddio oddio, la pressione... Nessuno si muova! Cioè, sì, tutti via!", "Colpi d'arma da fuoco! Prognosi: pessima! Per tutti! Mi lasci passare!"],
		"tira_dritto_morti": ["Un cadavere! C'è sangue? Mi dica che non c'è sangue! Non guardo, non guardo!", "È morto. Lo dico da medico. E adesso, da uomo, scappo!"],
		"tira_dritto_zombie": ["Quel soggetto è clinicamente... non lo so cos'è! Via! Via!", "Ce n'è uno in paese! Non è contagioso? Lo è di sicuro! Si scosti!"],
		"tira_dritto_terrore": ["Non ora! Ho la tachicardia! Centoquaranta, almeno!", "Mi lasci andare! Sto per avere un mancamento, e non c'è un medico!"],
		"tira_dritto_rivede": ["Lei! Stia lontano! Sono cardiopatico! Probabilmente!", "Non mi faccia del male! Chi La cura, poi? Ci pensi! Aiuto!"],
		"rivede_colpevole": ["È tornato! Tutti dentro! Ordine del medico!", "Eccolo! È lui! In casa, in casa, e chiudete a chiave!"],
		"tira_dritto_fretta": ["Ho un'urgenza: {motivo}! Vedremo, vedremo. Dopo.", "Non posso: {motivo}. E ogni minuto perso, in medicina, è un minuto perso."],
		"tira_dritto_soccorso": ["C'è un ferito! Largo! Ho la borsa! Mi tremano le mani, ma ho la borsa!", "Mi faccia passare! Primum non nocere, secundum arrivare in tempo!"],
		"tira_dritto_denuncia": ["Devo avvertire l'appuntato. È un referto, in un certo senso. Urgente!", "In caserma! Certe cose vanno segnalate all'autorità. Sanitaria e non!"],
		"porta_terrore": ["L'ambulatorio è chiuso! Il medico è indisposto! Molto indisposto!", "Non apro! Se è un'emergenza... no, non apro lo stesso! Vada via!"],
		"scappa_dal_dialogo": ["Basta, basta! Il cuore! Devo andare!", "Oddio. Visita sospesa. Scappo!"],

		# scosso: le ore dopo lo spavento
		"saluto@scosso": ["{saluto}. Non si avvicini di scatto: ho i nervi in stato post-traumatico.", "Ah, è Lei. Mi sono misurato la pressione sei volte. Sei valori diversi, tutti brutti.", "{saluto}. Mi scusi il pallore. È un pallore clinico, giustificato."],
		"come_va@scosso": ["Tremor essentialis. Cioè: tremo. In latino sembra meno grave.", "Ho preso tre gocce di calmante. Erano per i pazienti. Sono un paziente."],
		"chiacchiera@scosso": ["Dopo uno spavento così il cuore può cedere anche a distanza di ore. Lo so, l'ho letto. Non dovevo leggerlo.", "Stanotte ho fatto testamento. Di nuovo. È il quarto, ma questo è il più sentito."],
		"congedo@scosso": ["Vada. E riposo assoluto, porta chiusa. Glielo prescrivo."],

		# giù di morale
		"saluto@bassa": ["{saluto}. Si accomodi. Se cerca ottimismo, ha sbagliato ambulatorio.", "Sì, {saluto}. Oggi ho tutti i sintomi di una brutta giornata.", "{saluto}. [[Dica, ma non mi chieda come sto|Mi dica. In breve, che ho l'umore in prognosi riservata]]."],
		"come_va@bassa": ["Male. E il peggio è che non c'è niente da curare.", "Mi sono misurato la febbre tre volte. Non ce l'ho. È questo che mi preoccupa.", "Vedremo, vedremo. Ma non mi aspetto niente di buono."],
		"congedo@bassa": ["Arrivederci. Si riguardi. Io non ci riesco.", "Vada pure. Resto qui a compilare la mia cartella.", "Sì. Stia bene. Almeno Lei."],

		# con chi gli ha fatto un torto: clinico
		"saluto@nemico": ["Lei, caro, presenta un'evidente insufficienza di educazione. Cronica.", "Ah. Il paziente che nessuno vuole in sala d'attesa.", "{saluto}. Lo dico per riflesso condizionato, non per stima."],
		"come_va@nemico": ["La mia salute non è affare Suo. La Sua coscienza, piuttosto: l'ha fatta vedere?", "Starei meglio a debita distanza da Lei. È una prescrizione.", "Diagnosi: irritazione acuta. Causa: ce l'ho davanti."],
		"congedo@nemico": ["Vada. E non torni neanche da malato. Cioè, da malato sì. Purtroppo ho giurato. Più o meno.", "Arrivederci. Prognosi dei nostri rapporti: infausta.", "Si allontani. Le fa bene camminare, e a me fa bene che cammini."],

		# giornate buone
		"saluto@alta": ["{saluto}! Oggi mi sento bene! È sospetto, ma me lo godo.", "Oh, {saluto}! Lei ha un'ottima cera. E anch'io! Due cere ottime in una stanza: mai visto.", "{saluto}, {saluto}! Giornata splendida. Il polso è regolare e il mondo pure."],
		"chiacchiera@alta": ["Stamattina niente dolori. Nessuno! Ho controllato due volte, per scrupolo."],
		"come_va@alta": ["Bene! Benissimo! Cioè: per ora. Non allarghiamoci.", "Parametri nella norma, umore sopra la norma. Lo annoto in cartella."],
		"congedo@alta": ["Arrivederci! E stia bene. Oggi lo dico convinto, non per formula.", "Vada, vada! Prognosi: lunga vita. A tutti e due, toh!"],

		# il primo riflesso (scheda 25): spari, rumori, cose che cadono, uno che va a terra
		"riflesso_sparo": ["Santo cielo! Arma da fuoco!", "Uno sparo! Il mio cuore, il mio cuore!"],
		"riflesso_rumore": ["Chi è? Ho i nervi fragili, io.", "Cos'è stato? Pressione alle stelle."],
		"riflesso_caduta": ["Oh! Cos'è caduto? Niente di fragile, spero.", "Che colpo. Un altro così e mi ricovero."],
		"riflesso_a_terra": ["Fermo! Non si muova! Dove Le fa male?", "È caduto! Lasciatemi passare, sono... sono il dottore!"],
	}

extends RefCounted
## Gli argomenti dell'appuntato Salvatore Cuccurullo. Parla come un verbale ("si dà atto
## che", "il sottoscritto"), poi gli scappa il napoletano ("mammà", "uè", "jamme"); ha
## sempre freddo; dà del Lei. Le regole della legge le dice lui. Segreti: la cocaina dei
## reperti, il trasferimento per punizione, e non è napoletano ma di Treviglio.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"di_dove_sei", "Di dove è, appuntato?", {
			"secret_id": &"bergamo", "sensitivity": 3.0,
			"answer_surface": "Napoli. Il mare, il sole, il caffè. Qua ho trovato la nebbia, le capre e la Rosa. La Rosa almeno il caffè lo fa.",
			"answer_half": "Napoli, sì. Il quartiere... quello col Vesuvio davanti. Quello famoso. Si dà atto che a Napoli i quartieri sono parecchi. Parecchi.",
			"min_rapport_half": 30.0, "teaches_half": [&"cuccurullo_napoli_vaga"],
			"answer_truth": "...Treviglio. Provincia di Bergamo. L'accento l'ho preso dai film: pensavo che un carabiniere napoletano fosse più simpatico. Lo è, no? Lo è. Mammà al telefono risponde in bergamasco. Non lo dica a nessuno, uè. Cioè: per cortesia.",
			"min_rapport_truth": 70.0, "teaches_truth": [&"cuccurullo_bergamo"],
			"lie": "Napoli nel cuore, sempre. Jamme, jamme.",
			"lie_teaches": [&"cuccurullo_dice_napoli"],
		}),
		T.topic(&"c_mamma", "Telefona spesso a casa?", {
			"answer_surface": "Ogni sera a mammà. Le dico che fa caldo. Non è vero niente: dormo con due maglioni e il berretto.",
			"teaches_surface": [&"cuccurullo_telefona"], "affection_delta": 2.0,
		}),
		T.topic(&"c_legge", "Cosa fa, se uno combina un guaio?", {
			"about": &"caserma",
			"answer_surface": "Dipende dal guaio. Bravate e furti: multa, e si paga subito. Chi mette le mani addosso alla gente va in cella. Con i bambini, il doppio.",
			"answer_half": "Dalla cella si esce scontando la pena o pagando la cauzione, quindici euro l'ora. Chi ha ammazzato, niente cauzione. Chi scappa, la paga doppia. È tutto scritto. L'ho scritto io.",
			"min_rapport_half": 5.0, "teaches_half": [&"cuccurullo_cauzione"],
		}),
		T.topic(&"c_cella", "La cella l'ha mai usata?", {
			"about": &"cella",
			"answer_surface": "La cella è in perfetta efficienza. Pulita, la branda rifatta, il secchio lucido.",
			"answer_half": "...No. Mai. In tre anni nessuno. La pulisco ogni sabato, nel caso. Certe sere mi siedo davanti e aspetto. Non lo dica in giro.",
			"min_rapport_half": 25.0, "teaches_half": [&"cuccurullo_cella_vuota"],
		}),
		T.topic(&"c_maresciallo", "Perché l'hanno mandata quassù?", {
			"secret_id": &"punizione", "sensitivity": 7.0,
			"answer_surface": "Esigenze di servizio. Si dà atto.",
			"answer_half": "Diciamo che a Napoli c'è stato un malinteso. Un arresto. Il nipote di una persona importante. Molto importante. Troppo importante.",
			"min_rapport_half": 30.0, "teaches_half": [&"cuccurullo_malinteso"],
			"answer_truth": "Mi hanno mandato qua per punizione. A mammà scrivo che sono maresciallo e che comando una stazione grande, con dieci uomini. Se viene a trovarmi muoio. Lei non lo dica a nessuno. Glielo chiedo da uomo.",
			"min_rapport_truth": 55.0, "teaches_truth": [&"cuccurullo_punizione"],
			"lie": "Ho chiesto io la montagna. Per l'aria. L'aria fa bene ai polmoni e alla carriera.",
			"lie_teaches": [&"cuccurullo_promozione"],
		}),
		T.topic(&"c_reperti", "Cosa tiene nell'armadio dei reperti?", {
			"about": &"caserma", "secret_id": &"reperti", "sensitivity": 8.0,
			"answer_surface": "Reperti. Materiale sequestrato. Non sono affari Suoi, con rispetto parlando.",
			"answer_half": "Un po' di roba sequestrata anni fa a un forestiero. Sta lì in attesa che la valle mandi a prenderla. Non la manda nessuno.",
			"min_rapport_half": 35.0, "teaches_half": [&"cuccurullo_reperti"],
			"answer_truth": "...La sto finendo io. Una riga ogni tanto, per il freddo, per non pensare. Lo so, lo so. Se lo dice in giro sono finito. E con me la legge, quassù.",
			"min_rapport_truth": 80.0, "teaches_truth": [&"cuccurullo_cocaina"],
			"lie": "Niente. Carte. Verbali vecchi. Polvere.",
			"lie_teaches": [&"cuccurullo_dice_carte"],
		}),
		T.topic(&"c_bustina_di_bill", "<<Ha|Hai>> sequestrato qualcosa a Bill?", {
			"about": &"bill", "secret_id": &"miniera", "sensitivity": 6.0,
			"answer_surface": "Una bustina. Sta nell'armadio, a verbale. Il soggetto dice che l'ha trovata per terra. Per terra! Come le castagne.",
			"answer_half": "Senta, glielo dico perché Lei mi pare uno a posto. Quella roba è troppo pulita. Io a Napoli ne ho viste, di bustine: questa non arriva da fuori. Qualcuno la fa qui vicino. Lo trovo io, e poi a Napoli ci torno da maresciallo.",
			"min_rapport_half": 30.0, "teaches_half": [&"appuntato_cerca_il_cuoco"],
		}),
		T.topic(&"c_naso", "Ha il naso che cola, appuntato.", {
			"clues": [&"tira_su", &"sacchetto_leggero", &"registro_corretto"], "secret_id": &"reperti", "sensitivity": 12.0,
			"answer_surface": "Il freddo. Qua si gela. Si dà atto che il sottoscritto è nato in un clima mediterraneo.",
			"min_rapport_surface": -100.0, "affection_delta": -1.0,
			"answer_half": "Lei è uno che osserva. Pure io. Facciamo che ognuno osserva le cose sue, eh? Jamme.",
			"min_rapport_half": 60.0, "teaches_half": [&"cuccurullo_avverte"],
		}),
		T.topic(&"c_nino", "Nino <<la|ti>> segue dappertutto, lo sa?", {
			"about": &"nino",
			"answer_surface": "Si dà atto che il minore Rinaldi Nino mi fa il saluto militare. Corretto, peraltro.",
			"answer_half": "Dice che sono il suo papà. Io non so cosa rispondere. Mammà mia, io non ho mai neanche... insomma. Gli faccio il saluto e basta.",
			"min_rapport_half": 25.0, "teaches_half": [&"nino_crede_appuntato"],
		}),
	]

extends RefCounted
## Gli argomenti di Rosa. Un fiume di parole: "tesoro", "Madonna santa", "detto tra noi",
## ripete le cose due volte, sogna il mare. Dà del tu. Rosa racconta: è da lei che passano
## le voci (i pacchi di vetreria per il sindaco, l'Ines che crede all'amante, la Provincia
## che non scrive, l'appuntato punito, le lettere della banca alla Pina). Segreti suoi: la
## posta aperta col vapore, la malattia, gli agnolotti in scatola. Tiene nel cassetto la
## lettera della maestra.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"r_paese", "Chi c'è in paese?", {
			"answer_surface": "Una quindicina di anime, tesoro, e due capre. Ernesto con la Ines e il bambino. Don Livio. Giulia, tornata da Milano. Ottavio, che porta la posta. La Pina del negozio, il sindaco, la maestra, il dottore, l'appuntato. Tóni lassù alla baita. Quello della fermata. E io e il mio Gigi, che li sfamiamo tutti. Tutti!",
			"teaches_surface": [&"conosce_paese"],
			"answer_half": "E ognuno ha le sue storie, detto tra noi. Ernesto per esempio di notte esce, il martedì e il sabato. Lui crede che nessuno lo sappia. Lo sa la Ines, lo so io, lo sa la capra.",
			"min_rapport_half": 10.0, "teaches_half": [&"ernesto_visto_notte"], "affection_delta": 1.0,
		}),
		T.topic(&"r_osteria", "Da quanto <<ha|hai>> l'osteria?", {
			"about": &"osteria", "secret_id": &"malattia_rosa", "sensitivity": 4.0,
			"answer_surface": "Trentadue anni. Prima era di mia madre, e prima ancora di sua madre. Tre generazioni di agnolotti, tesoro.",
			"answer_half": "Tra noi: non so quanto la terrò ancora. La sera faccio i conti. Li faccio due volte, e due volte non tornano.",
			"min_rapport_half": 20.0, "teaches_half": [&"rosa_conti"],
			"answer_truth": "Sto male, tesoro. Male sul serio. Lo sa solo il dottore. Faccio i conti per vendere e lasciare il mio Gigi sistemato, che da solo non sa neanche dov'è il sale. Non dirglielo. Non dirglielo.",
			"min_rapport_truth": 75.0, "teaches_truth": [&"rosa_malata"],
			"lie": "Me la terrò finché campo, l'osteria. E poi la lascio alla capra del margaro, che almeno paga.",
			"lie_teaches": [&"rosa_dice_non_vende"],
		}),
		T.topic(&"r_mercoledi", "Dove <<va|vai>>, il mercoledì?", {
			"requires": [&"rosa_gite_torino"], "secret_id": &"malattia_rosa", "sensitivity": 8.0,
			"answer_surface": "A Torino, dalla sarta. Una donna deve avere un vestito per quando va al mare.",
			"answer_half": "Dalla sarta, e poi in un posto dove ti fanno aspettare tanto, seduta, con un numerino in mano. Non ho voglia di parlarne, tesoro. Davvero.",
			"min_rapport_half": 40.0, "teaches_half": [&"rosa_aspetta_torino"],
		}),
		T.topic(&"r_vendere", "Ho visto delle carte per vendere l'osteria.", {
			"requires": [&"oggetto_offerta_societa"], "secret_id": &"malattia_rosa", "sensitivity": 15.0,
			"answer_surface": "Affari miei, tesoro. Affari miei. Un'osteria si vende come una mucca: quando è il momento.",
			"min_rapport_surface": -100.0, "teaches_surface": [&"rosa_vende"],
			"answer_half": "Non è per i soldi. È per il Gigi: quando non ci sono più deve avere qualcosa in mano. ...Quando, eh. Ho detto quando. Mica adesso.",
			"min_rapport_half": 30.0, "affection_delta": -3.0, "trust_delta": 3.0,
		}),
		T.topic(&"r_posta", "<<È lei che smista|Sei tu che smisti>> la posta?", {
			"about": &"posta", "secret_id": &"posta_aperta", "sensitivity": 10.0,
			"answer_surface": "Ottavio la porta su dalla fermata, la lascia qui e io la smisto. Servizio pubblico, tesoro! Servizio pubblico!",
			"answer_half": "Una lettera ogni tanto la guardo controluce. Chi non lo farebbe? Tu non lo faresti? Bugiardo.",
			"min_rapport_half": 40.0, "teaches_half": [&"rosa_legge_posta"],
			"answer_truth": "Le apro col vapore della moka e le richiudo. Così so sempre tutto prima di tutti. È il mio unico vizio. Be', uno dei due.",
			"min_rapport_truth": 75.0, "teaches_truth": [&"rosa_apre_posta"],
			"lie": "Ma per chi mi hai presa? La posta è sacra. Se arriva tardi è colpa della corriera, mica mia.",
			"lie_teaches": [&"rosa_dice_posta_sacra"],
		}),
		T.topic(&"r_moka", "<<Ha|Hai>> la moka sul fuoco, ma senza caffè dentro.", {
			"clues": [&"moka_senza_caffe", &"buste_incollate_due_volte"], "secret_id": &"posta_aperta", "sensitivity": 15.0,
			"answer_surface": "Si scalda, tesoro. Si scalda. La moka va tenuta in esercizio, come le gambe.",
			"answer_half": "Va bene, va bene: ogni tanto una busta si apre da sola, col vapore. Io la richiudo! La richiudo sempre. Sono una persona per bene.",
			"min_rapport_half": 35.0, "teaches_half": [&"rosa_legge_posta"], "affection_delta": -2.0,
		}),
		T.topic(&"r_lettere", "Ho trovato delle lettere non <<sue|tue>>, a casa <<sua|tua>>.", {
			"requires": [&"oggetto_lettere_altrui"], "secret_id": &"posta_aperta", "sensitivity": 25.0,
			"answer_truth": "...Va bene, mi hai presa. Le leggo. Tutte. Ma chi ti dice che non sia meglio così? Io so chi sta male prima ancora che lo sappia lui. Madonna santa, qualcuno dovrà pur saperle, le cose.",
			"min_rapport_truth": -100.0, "teaches_truth": [&"rosa_apre_posta"],
			"affection_delta": -6.0, "trust_delta": 2.0,
		}),
		T.topic(&"r_agnolotti", "Come li <<fa|fai>>, gli agnolotti?", {
			"secret_id": &"agnolotti", "sensitivity": 5.0,
			"answer_surface": "La pasta la tiro io la mattina presto, tesoro. Alle cinque! Alle cinque!",
			"answer_half": "Il ripieno è un segreto di famiglia. La famiglia è grande, diciamo. Industriale, quasi.",
			"min_rapport_half": 35.0,
			"answer_truth": "Te lo dico perché mi sei simpatico: arrivano in scatola. Agnolotti Bertoldi, a scatoloni. La Pina me li fa arrivare di notte. Se lo dici in giro ti avveleno. Con quelli veri.",
			"min_rapport_truth": 70.0, "teaches_truth": [&"rosa_agnolotti_scatola"],
			"lie": "Tutti a mano, uno per uno, con la rotella della nonna. Guarda che calli. Guarda!",
			"lie_teaches": [&"rosa_dice_fatti_a_mano"],
		}),
		T.topic(&"r_scatoloni", "In dispensa ci sono degli scatoloni di agnolotti Bertoldi.", {
			"clues": [&"scatoloni_bertoldi", &"ordine_nel_quaderno"], "hidden_by_knowledge": [&"rosa_agnolotti_scatola"],
			"secret_id": &"agnolotti", "sensitivity": 15.0,
			"answer_truth": "...Sono per le emergenze. Le emergenze sono tutti i giorni, va bene? Non dirlo a nessuno. Soprattutto non a quella Nonna Cesira della rivista, che mi copia già le ricette. Le ricette!",
			"min_rapport_truth": -100.0, "teaches_truth": [&"rosa_agnolotti_scatola"],
			"affection_delta": -3.0, "trust_delta": 3.0,
		}),
		T.topic(&"r_cesira", "<<Legge|Leggi>> la rivista con le ricette?", {
			"answer_surface": "Quella con la Nonna Cesira? La leggo per arrabbiarmi, tesoro. Copia! Copia le mie ricette e vince i premi! Un giorno la trovo, la Nonna Cesira. La trovo.",
			"teaches_surface": [&"rosa_odia_cesira"],
		}),
		T.topic(&"r_ines", "Come va tra Ernesto e l'Ines?", {
			"about": &"ines", "secret_id": &"amante_che_non_ce",
			"answer_surface": "Bene, bene. Lui vecchio, lei giovane: si sa come vanno queste cose.",
			"answer_half": "Detto tra noi, tesoro: l'Ines crede che lui la notte vada da un'altra. Me l'ha detto lei, piangendo, qui al banco. Un'altra! Ernesto! Con le ginocchia che ha!",
			"min_rapport_half": 15.0, "teaches_half": [&"ines_crede_amante"],
		}),
		T.topic(&"r_sindaco", "Al sindaco arriva tanta posta?", {
			"about": &"aldo", "secret_id": &"miniera",
			"answer_surface": "Carte, carte. Il Comune è fatto di carta.",
			"answer_half": "Lettere ufficiali dalla Provincia, niente. Pacchi, invece. Vetreria da laboratorio, 'per la scuola'. Per due bambini! Uno che va 'in Provincia' e si fa mandare le provette. Io dico solo questo. Solo questo.",
			"min_rapport_half": 20.0, "teaches_half": [&"aldo_pacchi_vetreria"],
		}),
		T.topic(&"r_provincia", "E dalla Provincia, proprio niente?", {
			"parent": &"r_sindaco", "about": &"aldo", "secret_id": &"comune_cancellato",
			"answer_surface": "Niente, tesoro.",
			"answer_half": "Niente da anni. Né una circolare, né gli auguri di Natale. Come se non ci fossimo. Come se non ci fossimo!",
			"min_rapport_half": 25.0, "teaches_half": [&"provincia_non_scrive"],
		}),
		T.topic(&"r_maestra", "La maestra aspetta una lettera?", {
			"about": &"chiara", "secret_id": &"trasferimento",
			"answer_surface": "La maestra aspetta sempre qualcosa. È giovane.",
			"answer_half": "Una lettera da Torino, sì. Ma se arriva, la scuola chiude e quassù non sale più nessuno a mangiare. Certe lettere, tesoro, è meglio che si perdano. Che si perdano.",
			"min_rapport_half": 45.0, "teaches_half": [&"rosa_tiene_lettera_chiara"],
		}),
		T.topic(&"r_appuntato", "Perché l'appuntato è finito quassù?", {
			"about": &"cuccurullo", "secret_id": &"punizione",
			"answer_surface": "Dice per l'aria buona. L'aria buona!",
			"answer_half": "Alla mamma scrive che è maresciallo. Maresciallo, quello lì! Non chiedermi come lo so. L'hanno mandato su per castigo, te lo dico io.",
			"min_rapport_half": 25.0, "teaches_half": [&"cuccurullo_punizione_voce"],
		}),
		T.topic(&"r_nino", "Nino viene spesso, qui?", {
			"about": &"nino", "secret_id": &"spia_di_rosa",
			"answer_surface": "Viene a prendersi le caramelle. È un bambino sveglio.",
			"answer_half": "Sveglio, sveglio. Mi racconta cosa si dice in negozio, e io gli do una caramella. Uno scambio onesto, tesoro. La Pina non deve saperlo.",
			"min_rapport_half": 40.0, "teaches_half": [&"rosa_paga_nino"],
		}),
		T.topic(&"r_pina", "E la Pina, come se la passa?", {
			"about": &"pina", "secret_id": &"vincita",
			"answer_surface": "Tira avanti, dice lei. Rincorre i debiti da due euro.",
			"answer_half": "Alla Pina arrivano lettere dalla banca, quelle col bollo blu. Una che arriva a fine mese per miracolo e riceve lettere dalla banca. Io non dico niente. Niente.",
			"min_rapport_half": 30.0, "teaches_half": [&"pina_lettere_banca"],
		}),
	]

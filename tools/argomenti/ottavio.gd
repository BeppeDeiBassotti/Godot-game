extends RefCounted
## Gli argomenti di Ottavio. Parla pochissimo, taglia le frasi, la capra Ginevra gli
## "dice delle cose"; dà del tu. È il portalettere (decisione dell'utente del 05/12/2026):
## porta la posta dalla fermata all'osteria. Tiene solo Ginevra e il cane. Segreti: la
## quarta Ginevra, le lettere di Tóni nel fienile, il fuoco di quand'era ragazzo.

const T := preload("res://tools/argomenti/_base.gd")


static func topics() -> Array[DialogueTopic]:
	return [
		T.topic(&"o_ginevra", "Chi è Ginevra?", {
			"answer_surface": "La mia capra. La più sveglia del paese. Me compreso.",
			"answer_half": "Mi dice delle cose. Tu ridi. Poi succedono.",
			"min_rapport_half": 10.0, "teaches_half": [&"ginevra_parla"], "affection_delta": 1.0,
		}),
		T.topic(&"o_ginevra_dice", "E cosa ti ha detto, ultimamente?", {
			"parent": &"o_ginevra", "secret_id": &"posta_aperta",
			"answer_surface": "Che il minatore cammina di notte. Martedì e sabato.",
			"teaches_surface": [&"ernesto_visto_notte"],
			"answer_half": "Che le buste che lascio all'osteria tornano indietro incollate due volte. Mh.",
			"min_rapport_half": 25.0, "teaches_half": [&"buste_incollate_voce"],
		}),
		T.topic(&"o_ginevra_eta", "Quanti anni ha, Ginevra?", {
			"parent": &"o_ginevra", "secret_id": &"quarta_ginevra", "sensitivity": 6.0,
			"answer_surface": "È sempre lei. Guardala.",
			"answer_half": "Gli anni di Ginevra non si contano. Si rinnovano. Mh.",
			"min_rapport_half": 35.0, "teaches_half": [&"ginevra_non_invecchia"],
			"answer_truth": "È la quarta. Quando una muore ne cerco una uguale, al mercato di Biella. Se no la voce se ne va. Le altre tre sono sotto il castagno. Non ridere.",
			"min_rapport_truth": 70.0, "teaches_truth": [&"ottavio_quarta_ginevra"],
			"lie": "Sempre lei, dal primo giorno. Le capre buone durano.",
			"lie_teaches": [&"ottavio_dice_sempre_lei"],
		}),
		T.topic(&"o_collari", "In stalla ci sono quattro collari, con quattro date.", {
			"clues": [&"quattro_collari", &"foto_ginevra@quarta_ginevra"], "hidden_by_knowledge": [&"ottavio_quarta_ginevra"],
			"secret_id": &"quarta_ginevra", "sensitivity": 10.0,
			"answer_surface": "Collari. Si rompono.",
			"min_rapport_surface": -100.0,
			"answer_half": "...Quattro Ginevre. Ma è sempre lei. Capisci? È sempre lei.",
			"min_rapport_half": 40.0, "teaches_half": [&"ottavio_quarta_ginevra"], "affection_delta": -2.0,
		}),
		T.topic(&"o_posta", "Fai il postino?", {
			"about": &"posta",
			"answer_surface": "Su alla fermata, giù all'osteria. Poi casa per casa. Le gambe ce le ho.",
			"teaches_surface": [&"ottavio_postino"],
			"answer_half": "Le lettere le lascio all'ostessa. Lei le smista. Ci mette un po'. Mh.",
			"min_rapport_half": 20.0, "teaches_half": [&"posta_lenta"],
		}),
		T.topic(&"posta_per_la_baita", "E alla baita di Tóni, la posta?", {
			"about": &"toni", "secret_id": &"lettere_di_toni", "sensitivity": 8.0,
			"answer_surface": "Per la baita non è arrivato niente.",
			"answer_half": "Per la baita non arriva mai niente. È lontana. È in salita. E Tóni è antipatico. Tre motivi.",
			"min_rapport_half": 35.0, "teaches_half": [&"ottavio_non_sale_baita"],
			"answer_truth": "Le tengo nel fienile, in un sacco. Tre anni. Non le ho aperte, eh. Solo non le ho portate. Lui dice che non gli scrive più nessuno. Gli scrivono. Ce le ho io.",
			"min_rapport_truth": 70.0, "teaches_truth": [&"ottavio_sacco_lettere"],
			"lie": "Niente, per la baita. A quello lì non scrive nessuno. Si capisce perché.",
			"lie_teaches": [&"ottavio_dice_niente_baita"],
		}),
		T.topic(&"o_sacco", "Nel fienile c'è un sacco di lettere per Tóni.", {
			"clues": [&"sacco_di_lettere"], "hidden_by_knowledge": [&"ottavio_sacco_lettere"],
			"secret_id": &"lettere_di_toni", "sensitivity": 12.0,
			"answer_truth": "Pesavano. La salita è lunga. ...Non dirglielo. Gliele porto io. Domani. Domani.",
			"min_rapport_truth": -100.0, "teaches_truth": [&"ottavio_sacco_lettere"],
			"affection_delta": -3.0, "trust_delta": 2.0,
		}),
		T.topic(&"o_passato", "Sei sempre stato qui?", {
			"secret_id": &"fuoco", "sensitivity": 6.0,
			"answer_surface": "No. Sono stato via. In Svizzera, a lavorare.",
			"answer_half": "Via. Otto anni. Non in Svizzera. Ernesto lo sa. Quando sono tornato è venuto a prendermi alla corriera. Gli altri no.",
			"min_rapport_half": 45.0, "teaches_half": [&"ottavio_otto_anni"],
			"answer_truth": "Mio padre mi picchiava. A diciott'anni ho dato fuoco alla cascina. Lui era dentro. Non lo sapevo. Otto anni di carcere. Ho pagato. Ginevra lo sa. Adesso anche tu.",
			"min_rapport_truth": 85.0, "teaches_truth": [&"ottavio_fuoco"],
			"lie": "In Svizzera, a mungere. Le mucche svizzere sono puntuali.",
			"lie_teaches": [&"ottavio_dice_svizzera"],
		}),
		T.topic(&"o_toni", "Vai d'accordo con Tóni?", {
			"about": &"toni",
			"answer_surface": "Mh. No.",
			"answer_half": "Diceva che le mie capre gli mangiavano il prato. Adesso le capre non le ho più, e lui non sa con chi prendersela. Tengo solo Ginevra. E il cane.",
			"min_rapport_half": 20.0, "teaches_half": [&"ottavio_solo_ginevra"],
		}),
		T.topic(&"o_cane", "E il cane?", {
			"answer_surface": "Mangia. Dorme. Abbaia.",
			"answer_half": "Abbaia alla campana, quando suona da sola. Poi va sotto il letto. Anch'io.",
			"min_rapport_half": 20.0, "teaches_half": [&"campana_nessuno_sa"], "affection_delta": 1.0,
		}),
	]

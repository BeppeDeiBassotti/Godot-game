extends RefCounted
## I segreti di ernesto, dalla storia approvata dall'utente il 05/12/2026 (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"miniera", &"ernesto", {
			"title": "La vena di Santa Barbara", "vague_title": "Luci alla miniera", "kind": Secret.Kind.DARK,
			"description": "Nel 1986, all'ultimo turno, Ernesto ha trovato una vena di cristallo di rocca e fluorite rosa e non l'ha messa a rapporto. Dal 1998 la scava di notte, il martedì e il sabato, dal cunicolo del vento. Don Livio pulisce i cristalli in sacrestia, il sindaco Aldo li porta a Lugano il primo lunedì del mese e li vende al signor Keller. I soldi tengono in piedi il Comune, la scuola e il tetto della chiesa.",
			"fact_verb": &"smuggles", "fact_object": &"miniera",
			"told_as": "{s}, Don Livio e il sindaco scavano cristalli di notte alla miniera e li vendono in Svizzera",
			"vague_as": ["Di notte alla miniera ci va qualcuno, cercano l'oro", "Il sindaco va in Svizzera a portare i soldi del Comune"],
			"involved": [&"don_livio", &"aldo"],
			"stake": 90.0, "cover": "Vado giù in cantina a farmi una grappa.",
			"aftermath": [&"giustizia", &"scena", &"perde_posto", &"nega_per_sempre"],
		}, [
			S.witnessed(&"visto_al_cunicolo", &"scavare_miniera", &"miniera", 50.0, "Ernesto entra di notte nel cunicolo del vento con la lanterna e il martello."),
			S.witnessed(&"visto_in_sacrestia", &"pulire_cristalli", &"chiesa", 45.0, "Don Livio di notte in sacrestia: sul tavolo, tra i teli dell'altare, dei cristalli."),
			S.evidence(&"ricevuta_keller", &"ricevuta_keller", &"municipio", 45.0, "Una ricevuta di Keller Mineralien, Lugano, tra le carte del sindaco."),
			S.place(&"registro_trasferte", &"registro_trasferte", &"municipio", 20.0, "Il registro del Comune: una trasferta \"in Provincia\" ogni primo lunedì del mese."),
			S.place(&"chiave_cancello_miniera", &"chiave_cancello_miniera", &"municipio", 15.0, "La chiave del cancello della miniera, nuova, nel cassetto del sindaco."),
			S.place(&"franchi_nella_busta", &"franchi_nella_busta", &"chiesa", 20.0, "Nella busta delle offerte ci sono dei franchi svizzeri."),
			S.place(&"scheggia_fluorite", &"scheggia_fluorite", &"casa_ernesto", 25.0, "Una scheggia di fluorite rosa sul pavimento della cantina di Ernesto."),
			S.place(&"polvere_sugli_scarponi", &"polvere_sugli_scarponi", &"casa_ernesto", 15.0, "All'alba gli scarponi di Ernesto sono bianchi di polvere di talco."),
			S.place(&"disegno_di_michele", &"disegno_di_michele", &"scuola", 25.0, "Un disegno di Michele appeso in classe: \"papà nella montagna con la luce\"."),
			S.place(&"quaderno_del_nonno", &"quaderno_del_nonno", &"casa_giulia", 25.0, "Il quaderno del nonno di Giulia: \"una vena che il caposquadra non ha messo a rapporto\"."),
			S.testimony(&"toni@miniera", &"toni", 15.0, "Tóni: di notte sul sentiero della miniera si vede una luce. Per lui è il Lungo."),
			S.testimony(&"rosa@miniera", &"rosa", 15.0, "Rosa: al sindaco arrivano cartoline da Lugano."),
			S.testimony(&"pina@miniera", &"pina", 15.0, "La Pina: una volta Don Livio ha pagato con venti franchi svizzeri, \"per sbaglio\"."),
			S.overheard(&"complici_miniera", &"complici_miniera", 35.0, "Due di loro, da soli, parlavano sottovoce della vena e di Lugano."),
		]),
		S.secret(&"grappa_ernesto", &"ernesto", {
			"title": "La grappa di Ernesto", "vague_title": "La cantina di Ernesto", "kind": Secret.Kind.SMALL,
			"description": "Distilla grappa con un alambicco in cantina e la vende sottobanco. Tóni la compra, Gigi la versa all'osteria in bottiglie senza etichetta.",
			"fact_verb": &"distills", "fact_object": &"grappa_ernesto",
			"told_as": "{s} distilla grappa in cantina e la vende sottobanco",
			"vague_as": ["Ernesto beve di nascosto in cantina"],
			"known_by": [&"toni", &"gigi"],
			"stake": 25.0, "cover": "È grappa di un amico di Biella.",
			"aftermath": [&"sollievo"],
		}, [
			S.evidence(&"alambicco", &"alambicco", &"casa_ernesto", 60.0, "Dietro la botte, in cantina, c'è un alambicco ancora tiepido."),
			S.place(&"odore_in_cantina", &"odore_in_cantina", &"casa_ernesto", 20.0, "La cantina di Ernesto sa di vinaccia e di fumo."),
			S.place(&"bottiglie_senza_etichetta", &"bottiglie_senza_etichetta", &"osteria", 25.0, "All'osteria, sotto il banco, bottiglie di grappa senza etichetta."),
			S.testimony(&"toni@grappa_ernesto", &"toni", 30.0, "Tóni: la grappa buona la fa Ernesto, e lui la compra."),
			S.testimony(&"gigi@grappa_ernesto", &"gigi", 30.0, "Gigi: la grappa dell'osteria non viene da Biella."),
		]),
		S.secret(&"non_sa_leggere", &"ernesto", {
			"title": "Ernesto non sa leggere", "vague_title": "Gli occhiali di Ernesto", "kind": Secret.Kind.SMALL,
			"description": "Da sessant'anni fa finta di saper leggere. Legge per lui l'Ines, \"perché ha gli occhiali rotti\".",
			"fact_verb": &"odd_habit", "fact_object": &"non_sa_leggere",
			"told_as": "{s} non sa leggere, e da sessant'anni fa finta",
			"vague_as": ["Ernesto ci vede poco", "Ernesto non è mai andato a scuola"],
			"known_by": [&"ines"],
			"stake": 55.0, "cover": "Ho lasciato gli occhiali a casa.",
			"aftermath": [&"vergogna"],
		}, [
			S.evidence(&"patentino_con_la_croce", &"patentino_con_la_croce", &"casa_ernesto", 50.0, "Il patentino dei funghi di Ernesto è firmato con una croce."),
			S.witnessed(&"giornale_al_contrario", &"leggere", &"osteria", 30.0, "Ernesto tiene il giornale al contrario."),
			S.told(&"leggimi_la_bacheca@non_sa_leggere", &"leggimi_la_bacheca", 25.0, "Ernesto ti ha chiesto di leggergli la bacheca: \"ho lasciato gli occhiali a casa\"."),
			S.testimony(&"ines@non_sa_leggere", &"ines", 35.0, "Ines: le carte, in casa, le legge lei."),
		]),
		# vecchie bozze (storia scartata): le nominano ancora gli argomenti dei dialoghi;
		# vanno via quando gli argomenti vengono riscritti sulla storia approvata
		S.draft(&"miniera_1974", &"ernesto", "Ernesto e l'incidente del '74", "Ernesto non parla della miniera",
			"Era il caposquadra il giorno dell'incidente in miniera e ha coperto la verità. Di notte porta qualcosa all'ingresso della miniera.", [
			S.place(&"fiori_ingresso_miniera", &"fiori_ingresso_miniera", &"miniera", 35.0, "Fiori freschi all'ingresso della miniera."),
			S.item(&"lettera_ines@miniera_1974", &"lettera_ines", 35.0, ""),
			S.item(&"foto_squadra_1974@miniera_1974", &"foto_squadra_1974", 35.0, ""),
		]),
	]

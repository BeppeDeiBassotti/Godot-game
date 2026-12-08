extends RefCounted
## I segreti di ernesto, dalla storia approvata dall'utente il 05/12/2026 (la miniera cambiata il 06/12: laboratorio, non cristalli) (docs/storia/segreti.md).
## Cambiare un segreto = cambiare prima quel documento. Poi: tools/build_secrets.gd.

const S := preload("res://tools/segreti/_base.gd")


static func secrets() -> Array[Secret]:
	return [
		S.secret(&"miniera", &"ernesto", {
			"title": "Il laboratorio di Santa Barbara", "vague_title": "Luci alla miniera", "kind": Secret.Kind.DARK,
			"description": "In fondo al ramo basso della miniera chiusa c'è una sala che sulle carte non esiste. Dal 1998 lì dentro c'è un laboratorio di metanfetamina: Ernesto, che sa distillare, ci sale di notte il martedì e il sabato dal cunicolo del vento e porta giù il pacco. Don Livio pesa e imbusta in sacrestia, il sindaco Aldo porta tutto in città il primo lunedì del mese. I soldi tengono in piedi il Comune, la scuola e il tetto della chiesa.",
			"fact_verb": &"cooks_drugs", "fact_object": &"miniera",
			"told_as": "{s}, Don Livio e il sindaco fanno la droga di notte dentro la miniera e la vendono in città",
			"vague_as": ["Di notte alla miniera ci va qualcuno, cercano l'oro", "Dalla miniera di notte esce un fumo che puzza"],
			"involved": [&"don_livio", &"aldo"],
			"stake": 90.0, "cover": "Vado giù in cantina a farmi una grappa.",
			"aftermath": [&"giustizia", &"scena", &"perde_posto", &"nega_per_sempre"],
		}, [
			S.witnessed(&"visto_al_cunicolo", &"cuocere_miniera", &"miniera", 50.0, "Ernesto entra di notte nel cunicolo del vento con la lanterna e una tanica."),
			S.witnessed(&"visto_in_sacrestia", &"pesare_bustine", &"chiesa", 45.0, "Don Livio di notte in sacrestia: sul tavolo, tra i teli dell'altare, una bilancina e delle bustine."),
			S.evidence(&"quaderno_delle_consegne", &"quaderno_delle_consegne", &"municipio", 45.0, "Tra le carte del sindaco un quaderno: date, grammi, cifre. Una riga ogni primo lunedì del mese."),
			S.place(&"registro_trasferte", &"registro_trasferte", &"municipio", 20.0, "Il registro del Comune: una trasferta \"in Provincia\" ogni primo lunedì del mese."),
			S.place(&"chiave_cancello_miniera", &"chiave_cancello_miniera", &"municipio", 15.0, "La chiave del cancello della miniera, nuova, nel cassetto del sindaco."),
			S.place(&"banconote_nella_busta", &"banconote_nella_busta", &"chiesa", 20.0, "Nella busta delle offerte ci sono banconote da cinquecento, arrotolate strette."),
			S.place(&"cristallo_azzurro", &"cristallo_azzurro", &"casa_ernesto", 25.0, "Un cristallino azzurro sul pavimento della cantina di Ernesto. Non è zucchero."),
			S.place(&"puzza_di_chimica", &"puzza_di_chimica", &"casa_ernesto", 15.0, "All'alba la giacca di Ernesto, appesa all'ingresso, puzza di ammoniaca."),
			S.place(&"disegno_di_michele", &"disegno_di_michele", &"scuola", 25.0, "Un disegno di Michele appeso in classe: \"papà nella montagna con la luce e la faccia da mosca\". Quella faccia è una maschera antigas."),
			S.place(&"quaderno_del_nonno", &"quaderno_del_nonno", &"casa_giulia", 25.0, "Il quaderno del nonno di Giulia: \"in fondo al ramo basso una sala grande, asciutta, che sulle carte non c'è\"."),
			S.testimony(&"toni@miniera", &"toni", 15.0, "Tóni: di notte sul sentiero della miniera si vede una luce. Per lui è il Lungo."),
			S.testimony(&"rosa@miniera", &"rosa", 15.0, "Rosa: al sindaco arrivano pacchi di vetreria da laboratorio, \"per la scuola\"."),
			S.testimony(&"pina@miniera", &"pina", 15.0, "La Pina: Ernesto compra sturalavandini e alcol a casse. \"Per la grappa\", dice."),
			S.testimony(&"ottavio@miniera", &"ottavio", 15.0, "Ottavio: dalla fermata porta su scatoloni del Comune, \"materiale per la scuola\", che tintinnano e puzzano di solvente."),
			S.testimony(&"cuccurullo@miniera", &"cuccurullo", 20.0, "L'appuntato: la bustina sequestrata a Bill è troppo pulita per venire da fuori. Qualcuno la fa qui vicino."),
			S.place(&"foto_dei_larici", &"foto_dei_larici", &"casa_giulia", 20.0, "Una foto notturna dei larici, di Giulia: dalla montagna, dove non ci sono case, sale un filo di fumo."),
			S.overheard(&"complici_miniera", &"complici_miniera", 35.0, "Due di loro, da soli, parlavano sottovoce della \"cotta\" e della consegna di lunedì."),
		]),
		S.secret(&"roba_a_bill", &"ernesto", {
			"title": "Ernesto vende a Bill", "vague_title": "Chi vende a Bill", "kind": Secret.Kind.DARK,
			"description": "Di solito Bill la roba la prende da quello della corriera, che la riporta su dalla città. La regola dei tre è una sola, l'ha messa il sindaco: in paese, mai. Ma quando il giro della città salta (l'inverno scorso, con Aldo a letto per due mesi) Ernesto la rompe: da ogni pacco toglie un pugno e lo vende a Bill, alla fermata, la domenica mattina, per la latta \"per l'Ines e il bambino\". Bill è il figlio del sindaco, e non sa da dove viene la roba. Don Livio si accorge che il peso non torna, e tace.",
			"fact_verb": &"deals", "fact_object": &"roba_a_bill",
			"told_as": "{s} vende la droga a Bill, di nascosto dal sindaco",
			"vague_as": ["Bill la roba la prende in paese", "Qualcuno del paese vende a Bill"],
			"involved": [&"bill"],
			"known_by": [&"don_livio"],
			"stake": 85.0, "cover": "Bill? Gli do due lire per spaccarmi la legna.",
			"aftermath": [&"scena", &"giustizia"],
		}, [
			S.evidence(&"latta_nel_pollaio", &"latta_nel_pollaio", &"casa_ernesto", 45.0, "Nella latta dei risparmi di Ernesto, sotto le banconote, un foglietto con delle croci e una B: venti, venti, venti. Una croce ogni domenica."),
			S.place(&"spago_alla_fermata", &"spago_alla_fermata", &"fermata", 25.0, "Sotto la panca della fermata una bustina vuota, chiusa con lo spago dell'orto: lo stesso nodo dei mazzi di Ernesto."),
			S.testimony(&"bill@roba_a_bill", &"bill", 40.0, "Bill: \"Quando quello della corriera non viene, capo, c'è il vecchio con la barba. La domenica, che il prete suona.\""),
			S.testimony(&"don_livio@roba_a_bill", &"don_livio", 20.0, "Don Livio: da quando quel ragazzo è tornato, certi conti non tornano. Al grammo."),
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
	]

class_name NotebookTitles
extends RefCounted
## I titoli leggibili dei fatti degli argomenti (data/dialogue/argomenti/), per il
## taccuino: Notebook.title() li riceve come `titles`. Dicono solo quello che il
## giocatore ha sentito, nelle parole di chi l'ha detto, senza aggiungere storia.
## I fatti che nascono dal gioco (oggetto_*, mostrato_*, prova_*) si intitolano da soli.
## Un fatto nuovo in un argomento vuole il suo titolo qui (lo controlla test_notebook_titles.gd).
## TODO(milestone 3): quando la storia della miniera è decisa, rivedere i titoli insieme agli argomenti.

const TITLES := {
	&"conosce_paese": "Chi abita a Pianvecchio",
	&"incidente_74": "L'incidente in miniera del '74",
	&"puntelli_74": "I puntelli della galleria, nel '74",
	&"qualcuno_colpa_74": "Qualcuno si porta dietro una colpa per il '74",
	&"settimo_moretti": "Il settimo della squadra, Pietro Moretti, non è risalito",
	&"lampada_moretti": "Una lampada da minatore con il nome di Moretti",
	&"miniera_turistica": "Una società di Torino vuole riaprire la miniera per i turisti",
	# Ernesto
	&"ernesto_minatore": "Ernesto lavorava in miniera",
	&"ernesto_visto_notte": "Ernesto esce di notte",
	&"ernesto_caposquadra_voce": "Si dice che nel '74 il caposquadra fosse Ernesto",
	&"ernesto_caposquadra": "Ernesto era il caposquadra, nel '74",
	&"ernesto_dice_di_riposo": "Ernesto dice che il giorno dell'incidente era di riposo",
	&"ernesto_sapeva_puntelli": "Ernesto aveva segnalato i puntelli tre giorni prima",
	&"ernesto_fiori_miniera": "Ernesto porta fiori alla galleria ogni giovedì",
	&"ernesto_dice_passeggiata": "Ernesto dice che la sera va a fare due passi",
	# Rosa
	&"rosa_conti": "I conti dell'osteria",
	&"rosa_vende": "Rosa vuole vendere l'osteria",
	&"rosa_dice_non_vende": "Rosa dice che l'osteria non la vende",
	&"rosa_legge_posta": "Rosa sbircia la posta del paese",
	&"rosa_apre_posta": "Rosa apre le lettere col vapore e le richiude",
	&"rosa_dice_posta_sacra": "Rosa dice che la posta è sacra",
	&"rosa_paura_posta": "Rosa ha paura di qualcosa che arriva per posta",
	# Don Livio
	&"campana_non_livio": "La campana di notte non la suona Don Livio",
	&"campana_non_miracolo": "La campana non suona per miracolo",
	&"qualcuno_sale_campanile": "Qualcuno sale sul campanile di notte",
	&"livio_senza_fede": "Don Livio non crede più",
	&"livio_dice_fede": "Don Livio dice di credere ogni giorno di più",
	# Giulia
	&"giulia_senza_lavoro": "Giulia ha perso il lavoro a Milano",
	&"giulia_dice_promossa": "Giulia dice che l'hanno promossa",
	&"giulia_nonno_miniera": "Il nonno di Giulia è morto in miniera nel '74",
	&"giulia_indaga": "Giulia vuole sapere com'è andata davvero",
	# Ottavio
	&"ginevra_parla": "Ottavio dice che Ginevra gli parla",
	&"ottavio_trovato_qualcosa": "Ottavio ha trovato qualcosa in miniera",
	&"ottavio_lampada": "Ottavio tiene una lampada nascosta nel fieno",
	&"ottavio_dice_niente": "Ottavio dice che in miniera ci sono solo sassi",
	# Ines
	&"ines_biella": "Ines faceva la sarta a Biella",
	&"ines_dice_dorme": "Ines dice che Michele dorme come un sasso",
	# Michele
	&"michele_dorme_poco": "Michele dorme poco",
	&"michele_bosco_notte": "Michele va nel bosco di notte",
	&"michele_conta_passi": "Michele conta i passi fino al larice storto",
	# Gigi
	&"gigi_gioca_incasso": "Gigi si gioca l'incasso a carte il giovedì",
	&"gigi_dice_caffe": "Gigi dice che a carte si gioca un caffè",
	&"gigi_caramelle_nino": "Gigi porta caramelle a Nino di nascosto",
	&"gigi_padre_nino": "Gigi è il padre di Nino",
	# La Pina
	&"pina_quaderno": "La Pina segna su un quaderno chi compra a credito",
	&"pina_debiti": "Il quaderno dei debiti della Pina",
	&"rosa_debito_pina": "La Rosa deve dei soldi alla Pina",
	&"pina_dice_ordini": "La Pina dice che sul quaderno ci sono gli ordini",
	&"livio_candele": "Don Livio compra una candela al giorno",
	# Nino
	&"nino_senza_padre": "Nino non sa chi è suo padre",
	# Il sindaco Aldo
	&"aldo_ordinanze": "Il sindaco si scrive e si timbra le ordinanze da solo",
	&"provincia_non_scrive": "La provincia non scrive al sindaco da parecchio",
	&"aldo_comune_cancellato": "Pianvecchio non c'è più sulle carte della provincia",
	&"aldo_dice_timbro": "Il sindaco dice che la provincia gli ha rinnovato il timbro",
	&"aldo_vedovo": "La fascia del sindaco l'ha cucita la moglie, morta",
	# Le ordinanze (scheda 17)
	&"ordinanza_patentino_funghi": "Ordinanza: funghi solo col patentino (30 € in municipio, multa 40 €)",
	&"ordinanza_divieto_orinare": "Ordinanza: vietato fare pipì per strada in paese (multa 20 €)",
	&"ordinanza_divieto_armi": "Ordinanza: niente armi in vista in paese (multa 50 €)",
	&"chiara_trasferimento": "La maestra aspetta il trasferimento in città",
	# La maestra Chiara
	&"michele_temi_bosco": "Nei temi Michele scrive sempre del bosco di notte",
	&"nino_disegno_grembiule": "Nino ha disegnato il papà col grembiule dell'osteria",
	&"chiara_dice_resta": "La maestra dice che resterà a Pianvecchio",
	# Il dottor Ettore
	&"ettore_lettino": "Il dottore cura sul lettino dell'ambulatorio, per 15 euro",
	&"ettore_ipocondriaco": "Il dottore si misura la pressione tre volte al giorno",
	&"ettore_diploma_confuso": "Il dottore non ricorda dove si è specializzato",
	&"ettore_diploma_cugino": "Il diploma del dottore è di suo cugino, con lo stesso nome",
	&"ettore_dice_professore": "Il dottore dice che lo chiamavano già professore",
	&"livio_segue_dottore": "Don Livio arriva sempre dopo il dottore dai malati",
	# Il margaro Tóni
	&"toni_bianchina_osteria": "La capra di Tóni ha il suo posto all'osteria",
	&"toni_toma_pina": "Tóni porta la toma alla Pina il martedì e il sabato",
	&"toni_rivale_ottavio": "Tóni e Ottavio si contendono il pascolo",
	&"toni_canapa": "Tóni coltiva certe erbe dietro il recinto della capra",
	&"toni_guarda_bosco": "Di notte Tóni guarda il bosco dalla baita e sta zitto",
	&"toni_vede_michele": "Tóni vede Michele passare di notte nel bosco",
	&"toni_dice_nessuno": "Tóni dice che di notte nel bosco non gira nessuno",
	&"cuccurullo_telefona": "L'appuntato telefona a sua madre ogni sera e le dice che fa caldo",
	&"cuccurullo_cauzione": "Dalla cella si esce pagando la cauzione, ma non chi ha ammazzato",
	&"cuccurullo_cella_vuota": "La cella della caserma non è mai stata usata",
	&"cuccurullo_malinteso": "L'appuntato a Napoli ha avuto un malinteso con un superiore e una macchina",
	&"cuccurullo_punizione": "L'appuntato è quassù per punizione e alla madre scrive che è maresciallo",
	&"cuccurullo_promozione": "L'appuntato dice di essere quassù per una promozione",
	&"cuccurullo_reperti": "Nell'armadio dei reperti c'è roba sequestrata anni fa",
	&"cuccurullo_cocaina": "L'appuntato si fa la cocaina dei reperti",
	&"cuccurullo_dice_carte": "L'appuntato dice che nell'armadio dei reperti ci sono solo carte",
	&"bill_casa_persa": "Bill una casa ce l'aveva, tanto tempo fa",
	&"bill_corriera": "Ogni giorno, tranne la domenica, uno della corriera porta a Bill le sue caramelle",
	&"bill_vende": "Bill vende certa roba, e il prezzo dipende da come si è svegliato",
	&"bill_multe": "Bill non paga le multe dell'appuntato: le sconta in cella, al caldo",
	&"bill_mette_via": "Bill mette da parte qualche moneta dell'elemosina",
	&"bill_lattina": "Bill tiene una lattina di monete sotto il sacco a pelo, per una persona lontana",
	&"bill_dice_niente_spiccioli": "Bill dice che gli spiccioli non glieli dà nessuno",
}

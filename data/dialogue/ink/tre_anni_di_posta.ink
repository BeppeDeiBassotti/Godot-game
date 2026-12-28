# scena: tre_anni_di_posta
# abitante: toni
# titolo: Tre anni di posta
# segreto: lettere_di_toni
# comincia: riga
# riga: (Posa il sacco.) C'è posta per te. Parecchia.
# quando: ha sacco_lettere

// Seguito della scena 17 (finale "Il postino sei tu"): il sacco arriva a Tóni.

-> apre

=== apre ===
Tóni guarda il sacco come si guarda una bestia che non si conosce. Infila una mano, tira fuori una busta, la gira. #prende sacco_lettere
Tóni: "Per me. Mh. C'è scritto Tóni."
Bianchina annusa la busta. Non la mangia.
Tóni: "Tre anni che non mi scrive nessuno, ho detto alla capra. Tre anni."
* [Erano rimaste ferme da qualche parte.] -> dove
* [C'è anche la pensione, credo.] -> pensione

=== pensione ===
Tóni ne trova una col timbro dello Stato. La soppesa.
Tóni: "La pensione. E io che vendevo la toma per comprare il sale."
-> dove

=== dove ===
Tóni: "Dov'erano?"
* [Nel fienile di Ottavio.] -> guerra
* [Non te lo dico. Però adesso sono qui.] -> non_te_lo_dico

=== guerra ===
Tóni: "Ottavio." #finale guerra #stima +25 #svela lettere_di_toni toni #legame toni ottavio -35 #stima -20 ottavio #dopo 1 fatto toni made_a_scene ottavio -25 toni ottavio rosa gigi
Lo dice piano, come si dice il nome di una malattia.
Tóni: "Trent'anni fa gli ho detto che le sue capre puzzano. Ho detto poco."
-> END

=== non_te_lo_dico ===
Tóni: "Mh. Chi porta e non parla porta due volte." #finale non_te_lo_dico #stima +25 #ricorda helped 12 #umore +25 #fiducia +15 ottavio
Si siede sul sasso con il sacco tra i piedi e comincia dalla prima, piano, col dito.
-> END

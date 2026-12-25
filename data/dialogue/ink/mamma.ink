# scena: mamma
# abitante: cuccurullo
# titolo: Mammà
# segreto: bergamo
# comincia: saluto
# quando: luogo caserma
# quando: ora 8-20
# quando: indizio telefonata_con_mamma o indizio carta_d_identita_appuntato

// Scena 21 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false

-> apre

=== apre ===
L'appuntato ha appena riattaccato. Prima che posasse la cornetta si è sentita una voce di donna. "...e mangia, pota, che sei magro come un chiodo!"
Cuccurullo: "Uè! Buongiorno. Si dà atto della Sua presenza. Era mammà. Da Napoli. Da Napoli Napoli. Il mare, il Vesuvio, tutto quanto."
* [Tutto bene, a casa?] -> casa
* [Sua madre dice 'pota'?] -> pota
* [Treviglio, provincia di Bergamo. C'è scritto sulla sua carta d'identità. #serve indizio carta_d_identita_appuntato #spenta Ti serve aver visto la carta d'identità dell'appuntato] -> treviglio

=== casa ===
Cuccurullo: "Benissimo. Mammà fa la pastiera tutti i giorni, anche d'estate. A Napoli si fa così."
Una pausa.
Cuccurullo: "Lei è mai stato a Napoli?"
* [No, mai.] -> napoli_nel_cuore
* [Sì, vengo dai Quartieri Spagnoli. Lei di che zona è? #prova inganna 40 #fattore +15 umore >= 60: È di buon umore #fattore -20 sospetto >= 30: Ti ha già controllato i documenti] -> dopo_quartieri

=== dopo_quartieri ===
{riuscita: -> panico | -> favorisca_i_documenti}

=== pota ===
Cuccurullo: "Pota? No. Ha detto 'potta'. È napoletano antico. Vuol dire... 'mamma mia'. Più o meno."
Suda. In caserma si gela, e lui suda.
-> panico

=== panico ===
Cuccurullo: "Io sto a... a via Toledo. Che è vicino al Vesuvio. Che è vicino al mare. Che è vicino a..."
Si ferma. Si siede. Si toglie il berretto.
-> treviglio

=== treviglio ===
La voce, adesso, è un'altra. Piatta, del nord.
Cuccurullo: "Va bene. Basta."
Sospira.
Cuccurullo: "Treviglio. Bassa bergamasca. Mio papà fa il geometra, mia mamma si chiama Mariarosa e fa la torta di mele."
Si gratta la nuca.
Cuccurullo: "Al corso mi hanno detto che ero 'poco caratterizzato'. Allora ho guardato tutti i film di Totò. Tutti. Da quel giorno sono napoletano. Mi volevano bene più persone."
* [Con me può parlare normale.] -> salvatore_da_treviglio
* [Il napoletano le viene benissimo, sa?] -> finale_ue
* [Un carabiniere che mente sulle generalità... al comando sarebbero curiosi. #prova intimidisci 50 #fattore +15 indizio carta_d_identita_appuntato: Hai visto la carta d'identità #fattore +10 sempre: Ha paura di finire ancora più in alto] -> dopo_minaccia

=== dopo_minaccia ===
{riuscita: -> un_occhio_chiuso | -> si_mette_a_verbale}

=== napoli_nel_cuore ===
Cuccurullo: "Un giorno ci vada. Il mare, il caffè... Me lo saluti, quando ci va." #finale napoli_nel_cuore #indizio telefonata_con_mamma #stima +3
-> END

=== favorisca_i_documenti ===
Cuccurullo: "Quartieri Spagnoli. Si dà atto." #finale favorisca_i_documenti #sospetto +15 #indizio di_dove_sei@bergamo
Ti guarda a lungo.
Cuccurullo: "Favorisca i documenti. Così, per l'abitudine."
-> END

=== salvatore_da_treviglio ===
Cuccurullo: "Grazie. Che fatica, sa? Tutto il giorno 'uè'. Mi fa male la mascella." #finale salvatore_da_treviglio #indizio confessato@bergamo #patto bergamo silenzio #fiducia +20 #segno appuntato_parla_normale
Ride, in bergamasco.
-> END

=== finale_ue ===
Cuccurullo: "Davvero? Uè! Jamme, allora! Che soddisfazione!" #finale ue #indizio confessato@bergamo #patto bergamo silenzio #fiducia +15 #stima +15 #umore +25
Gli brillano gli occhi.
-> END

=== un_occhio_chiuso ===
Cuccurullo: "Si dà atto che il sottoscritto, nei Suoi confronti, è un po' miope. Di un occhio. Quello delle multe." #finale un_occhio_chiuso #indizio confessato@bergamo #patto bergamo ricatto #ricorda blackmailed -50 #stima -40 #segno occhio_chiuso
-> END

=== si_mette_a_verbale ===
Cuccurullo: "Il sottoscritto ha già perso Napoli. Che non ha mai avuto. Faccia pure." #finale si_mette_a_verbale #indizio confessato@bergamo #ricorda intimidated -30 #stima -14 #sospetto +30
-> END

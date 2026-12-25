# scena: il_papa_carabiniere
# abitante: nino
# titolo: L'appuntato è il mio papà
# segreto: papa_carabiniere
# comincia: incontro
# quando: ora 8-20
# quando: luogo piazzetta

// Scena 12 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
// Quello che dici a un bambino ha il suo peso, doppio.
VAR riuscita = false

-> apre

=== apre ===
Nino: "Ehi! Ehi, tu! Tu sei grande, no? I grandi sanno le cose. L'appuntato è il mio papà?"
Fa il saluto militare, storto.
Nino: "La mamma dice che il mio papà è sempre in giro con la corriera. Ma la corriera non passa mai. Perché?"
* [Perché pensi che sia l'appuntato?] -> perche
* [Non lo so, Nino. Chiedilo alla mamma.] -> chiedi_alla_mamma
* [Il tuo papà non è l'appuntato. #serve segreto padre_nino >= 2 #spenta Ti serve sapere chi è il papà di Nino] -> verita

=== perche ===
Nino: "Perché ha la divisa. I papà hanno la divisa. Quello di Michele ha la barba, che è una divisa uguale. E l'appuntato è triste, e la mamma dice che il mio papà è triste perché non c'è."
Ti tira la manica.
Nino: "Me lo chiedi tu? Tu glielo chiedi e io sto dietro."
* [Un papà non è una divisa, Nino.] -> il_papa_che_ce
* [Va bene. Andiamo a chiederglielo.] -> il_saluto
* [Sì, è lui. Ma è un segreto di Stato. Acqua in bocca. #prova inganna 60 #fattore +20 sempre: È un bambino e ti crede #fattore -20 legame rosa >= 30: La Rosa gli ha detto che i segreti di Stato non esistono] -> dopo_segreto

=== dopo_segreto ===
{riuscita: -> segreto_di_stato | -> bugiardo}

=== verita ===
Nino: "Allora chi è?"
Ti guarda con due occhi enormi.
* [Non tocca a me dirtelo.] -> il_papa_che_ce
* [È Gigi, quello dell'osteria.] -> gigi_il_padre

=== chiedi_alla_mamma ===
Nino ci pensa, poi parte di corsa verso il negozio. Si ferma, torna indietro, fa il saluto, riparte. #finale chiedi_alla_mamma #indizio chi_e_tuo_papa@papa_carabiniere #stima +3 #stima -3 pina
-> END

=== il_papa_che_ce ===
Nino: "Allora cos'è un papà?" #finale il_papa_che_ce #indizio confessato@papa_carabiniere #segno nino_smette #stima +10 #ricorda helped 6 #dopo 1 stima +10 pina
Ci pensa.
Nino: "Uno che c'è. Come la mamma. Va bene."
Se ne va saltando su un piede solo.
-> END

=== il_saluto ===
Nino marcia fino alla caserma. Tu dietro. Cuccurullo apre, vede Nino che fa il saluto, guarda te. #finale il_saluto #indizio confessato@papa_carabiniere #svela papa_carabiniere cuccurullo pina rosa #stima +5 #stima -5 cuccurullo #stima -15 pina
-> END

=== segreto_di_stato ===
Nino mette un dito davanti alla bocca e lo dice piano, a tutta la piazza. #finale segreto_di_stato #indizio confessato@papa_carabiniere #svela papa_carabiniere paese #stima +5 #stima -12 pina #stima -8 cuccurullo #dopo 7 fatto giocatore lied_about nino -30 nino pina
Nino: "Acqua in bocca. Acqua in bocca!"
-> END

=== bugiardo ===
Nino: "Bugiardo! I segreti di Stato non esistono. Lo dice la Rosa. La Rosa dice che esistono solo i segreti di paese, e che durano un giorno." #finale bugiardo #indizio confessato@papa_carabiniere #stima -5 #fatto giocatore lied_about nino -12 nino rosa
-> END

=== gigi_il_padre ===
Nino resta fermo. Poi corre via verso l'osteria. #finale gigi #svela padre_nino paese #fatto giocatore told_child gigi -45 paese #stima -20 #stima -35 gigi #stima -35 pina #umore -30 #umore -35 pina #umore -30 gigi #legame rosa gigi -45 #umore -30 rosa #dopo 1 fatto rosa made_a_scene gigi -20 rosa gigi pina don_livio
-> END

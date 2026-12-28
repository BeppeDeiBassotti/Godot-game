# scena: il_ponte
# abitante: ines
# titolo: Il ponte
# segreto: amante_che_non_ce
# comincia: incontro
# quando: ora 8-20
# quando: non luogo casa_ernesto
# quando: stima >= 15

// Scena 10 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false

-> apre

=== apre ===
Ines: "Senta... cioè. Tu, dai. Tu giri. Anche di notte, dicono. Hai visto mio marito con qualcuno? Il martedì. Il sabato."
Si stringe il grembiule.
Ines: "Madonna santa, non guardarmi così."
* [Con qualcuno? No.] -> nessuno
* [Perché non lo segui tu?] -> ponte
* [Sì. Con una donna, giù alla fermata. #prova inganna 50 #fattore +15 sempre: È già gelosa #fattore -15 ricorda lied_about: Sa che a volte racconti frottole #fattore -20 legame ernesto >= 60: A Ernesto vuole bene, non vuole crederci] -> dopo_bugia
* [Non va da una donna. Va su alla miniera. #serve segreto miniera >= 1 #spenta Ti serve sapere dove va Ernesto di notte] -> verita

=== dopo_bugia ===
{riuscita: -> bugia | -> furba}

=== nessuno ===
Ines: "Nessuno. Nessuno nessuno?"
Dalla tasca del grembiule tira fuori un foglio. È una lista di nomi di donne, quasi tutti cancellati.
Ines: "La Rosa no, è sposata. La Pina ha già i suoi guai. La maestra è troppo giovane."
Sbuffa.
Ines: "Anch'io sono troppo giovane, per lui. Infatti."
-> ponte

=== ponte ===
Ines: "Ci ho provato. Esco dietro di lui col cappotto sopra la camicia da notte. Arrivo al ponte. E al ponte è buio. Buio come in bocca al lupo. E torno indietro."
Ride, arrabbiata.
Ines: "Trentatré anni e ho paura del buio. Ernesto non ha paura di niente. È questo il problema."
* [La prossima volta lo seguo io.] -> gli_occhi_di_ines
* [Fidati di lui. Uno che torna a casa ogni mattina non scappa. #prova convinci 45 #fattore +20 fiducia >= 30: Si fida di te #fattore -15 sempre: Stamattina gli ha trovato gli scarponi bianchi di polvere] -> dopo_fidati

=== dopo_fidati ===
{riuscita: -> fiducia_di_ines | -> la_lista}

=== bugia ===
Ines diventa bianca, poi rossa.
Ines: "Alla fermata. Una donna."
Strappa la lista in due, poi in quattro.
Ines: "Lo sapevo. Madonna santa, LO SAPEVO."
-> la_gelosia

=== furba ===
Ines: "Alla fermata? Alla fermata c'è Bill e c'è il vento. Tu mi prendi in giro." #sospetto +10
-> la_lista

=== verita ===
Ines: "Alla miniera. Di notte. A settantaquattro anni, con quelle ginocchia."
Ci pensa.
Ines: "A fare cosa? A cercare l'oro?"
Ti guarda negli occhi.
Ines: "Tu lo sai, a fare cosa."
* [Il resto chiedilo a lui.] -> dentro_la_storia
* [No. So solo che va lassù.] -> dentro_la_storia

=== gli_occhi_di_ines ===
Ines: "Davvero? Lo faresti?" #finale gli_occhi_di_ines #indizio hai_visto_mio_marito@amante_che_non_ce #fiducia +10 #segno occhi_di_ines
Ti stringe il braccio.
Ines: "E poi me lo dici. Tutto. Anche se è brutto. Soprattutto se è brutto."
-> END

=== fiducia_di_ines ===
Ines: "Torna ogni mattina. È vero. E porta la legna. E ha le mani fredde come un sasso." #finale fiducia #indizio confessato@amante_che_non_ce #stima +10 #umore +20 #legame ines ernesto +8
Piega la lista e la rimette in tasca.
Ines: "Va bene. Ci provo."
-> END

=== la_lista ===
Ines rimette in tasca il foglio con i nomi. Uno, quello della Pina, lo guarda ancora un momento. #finale la_lista #indizio confessato@amante_che_non_ce #fiducia +5
-> END

=== la_gelosia ===
I pezzi di carta volano verso la fontana. Lei è già sulla strada di casa. #finale la_gelosia #indizio confessato@amante_che_non_ce #legame ines ernesto -30 #umore -30 #fatto ines made_a_scene ernesto -15 ines ernesto michele rosa #dopo 1 fatto giocatore lied_about ernesto -40 ernesto ines #dopo 1 stima -15 ernesto
-> END

=== dentro_la_storia ===
Ines si toglie il grembiule, lo piega, e guarda in su, verso la montagna. #finale dentro_la_storia #stima +20 #legame ines ernesto -8 #umore -10 #stima -20 ernesto #sospetto +15 ernesto #segno ines_sa_della_miniera
Ines: "Stasera non dorme nessuno, a casa mia."
-> END

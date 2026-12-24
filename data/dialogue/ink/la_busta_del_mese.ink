# scena: la_busta_del_mese
# abitante: gigi
# titolo: La busta del mese
# segreto: padre_nino
# comincia: incontro
# con: pina rosa
# quando: luogo negozio
# quando: giornomese 1-7

// Scena 13 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false

-> apre

=== apre ===
Gigi: "Ehi, giovane! La sai quella della trota che entra in banca? No? Neanch'io, ho dimenticato il finale. Ah ah."
Lancia un'occhiata a Rosa, che sceglie i barattoli con molta attenzione.
Gigi: "Senti, fammi un piacere. Dalla alla Pina, questa. È il conto dei salami. Rosa ha... da fare."
Ti allunga una busta gonfia, chiusa con lo scotch.
* [Va bene, gliela do io.] -> banco
* [Il conto dei salami, chiuso con lo scotch?] -> salami
* [Dagliela tu. È lì.] -> niente_favore
* [È per Nino, vero? #serve segreto padre_nino >= 2 #spenta Ti serve sapere chi è il papà di Nino] -> padre

=== salami ===
Gigi: "I salami sono cari, giovane. Il salame è come la vita. Non sai mai quanto grasso c'è dentro finché non tagli. Ah ah."
Non ride nessuno, neanche lui.
Gigi: "Allora? Me lo fai, 'sto piacere?"
* [Va bene.] -> banco
* [(Sbircia nella busta, di spalle, verso lo scaffale.) #indizio busta_alla_pina] -> sbirciata

=== sbirciata ===
Dentro ci sono trecento euro e un biglietto. "Per le scarpe di N. Non dirgli niente. G."
* [(Richiudila.)] -> banco_sapendo
* [(Mettila in tasca ed esci.)] -> la_busta_sparita

=== banco ===
La Pina conta le uova. Vede la busta e smette di contare a sette. Rosa è a due metri.
* [(Posala sul banco, sotto il quaderno.)] -> dalla_pina
* [(Ad alta voce, per Rosa.) Pina, il conto dei salami dell'osteria! #prova inganna 70 #fattore -20 sempre: Rosa sente tutto, sempre] -> dopo_salami

=== banco_sapendo ===
La Pina conta le uova. Vede la busta e smette di contare a sette. Rosa è a due metri.
* [(Posala sul banco, sotto il quaderno.)] -> pina_sapendo
* [(Ad alta voce, per Rosa.) Pina, il conto dei salami dell'osteria! #prova inganna 70 #fattore -20 sempre: Rosa sente tutto, sempre] -> dopo_salami

=== dopo_salami ===
{riuscita: -> dalla_pina | -> dalla_rosa}

=== dalla_rosa ===
Rosa: "I salami? Tesoro, i salami li pago io, il martedì. Li pago io, li pago."
Guarda la busta. Guarda Gigi. Gigi guarda la trota che non c'è.
-> i_salami_del_martedi

=== dalla_pina ===
Pina: "Ah. Sì. Il conto. Certo."
La infila sotto il quaderno senza aprirla.
Pina: "Non ha visto niente, vero? Né la busta né il... salame."
* [Niente di niente.] -> il_postino
* [Una busta è una busta. Buona giornata.] -> il_postino

=== pina_sapendo ===
Pina: "Ah. Sì. Il conto. Certo."
La infila sotto il quaderno senza aprirla.
Pina: "Non ha visto niente, vero? Né la busta né il... salame."
* [Niente di niente.] -> il_postino
* [Trecento euro di salame, Pina?] -> padre

=== padre ===
Gigi ti tira dietro lo scaffale. Per la prima volta non fa una battuta.
Gigi: "Abbassa la voce."
Guarda Rosa.
Gigi: "Dieci anni fa. Una sera sola. La Pina era sola, io ero stupido. Bruno l'ha capito e se n'è andato. Rosa non lo sa. Non lo deve sapere. Mai."
Una pausa.
Gigi: "Ogni mese, per le scarpe e i quaderni. E lui crede che il papà sia l'appuntato, pensa te. Ah ah."
La risata gli si rompe a metà.
* [Non dico niente. A nessuno.] -> il_postino_che_sa
* [Rosa è a due metri. Mi sa che le interessa. #prova intimidisci 45 #fattore +15 sempre: Rosa è a portata di voce #fattore +20 indizio foto_gigi_bambino: Hai visto la foto di Gigi bambino #fattore -15 sempre: Ha più paura per Nino che per sé] -> dopo_minaccia
* [Dovresti passare più tempo con Nino. Anche senza dirgli niente. #prova convinci 45 #fattore +20 fiducia >= 30: Si fida di te #fattore -20 sempre: Rosa lo vedrebbe] -> dopo_zio

=== dopo_minaccia ===
{riuscita: -> consumazioni_gratis | -> la_trota}

=== dopo_zio ===
{riuscita: -> lo_zio_gigi | -> il_postino_che_sa}

=== il_postino ===
Gigi da lontano alza il pollice, poi fa finta di grattarsi. #finale il_postino #indizio busta_alla_pina #ricorda helped 8 #fiducia +10 #fiducia +10 pina #segno gigi_postino
-> END

=== il_postino_che_sa ===
Gigi: "Sei una persona a modo, giovane. Quella della trota un giorno te la finisco." #finale il_postino_che_sa #indizio confessato@padre_nino #patto padre_nino silenzio #patto padre_nino silenzio pina #ricorda helped 10 #fiducia +20 #fiducia +10 pina #segno gigi_postino
-> END

=== niente_favore ===
Gigi: "Ai miei tempi i favori si facevano senza domande. Va be', ai miei tempi c'era la guerra. No, quella era di mio padre. Ah ah." #finale niente_favore #stima -3 #indizio busta_alla_pina
-> END

=== la_busta_sparita ===
La porta del negozio suona il campanello. Fuori l'aria è fredda e la busta pesa. #finale la_busta_sparita #paga 300 #dopo 1 legame gigi pina -20 #dopo 2 fatto giocatore stole_from gigi -45 gigi pina #segno busta_rubata
-> END

=== i_salami_del_martedi ===
Rosa posa i barattoli uno per uno, molto piano. #finale i_salami_del_martedi #indizio busta_alla_pina #legame rosa gigi -20 #fatto gigi paid_secretly pina -12 rosa #stima -20 #umore -15 rosa
-> END

=== consumazioni_gratis ===
Gigi: "All'osteria non paghi più. Mai. Ma non venire quando c'è la Rosa a cassa, che si accorge." #finale consumazioni_gratis #indizio confessato@padre_nino #patto padre_nino ricatto #fatto giocatore blackmailed gigi -50 gigi pina #stima -50 #stima -30 pina #paga 50 #segno osteria_gratis
Ti infila in mano cinquanta euro, come acconto.
-> END

=== la_trota ===
Gigi: "Dillo. Dillo pure. Poi ti racconto la storia della trota tutte le sere per vent'anni. È la mia vendetta. Ah ah." #finale la_trota #indizio confessato@padre_nino #fatto giocatore intimidated gigi -30 gigi pina #stima -18
Non ride.
-> END

=== lo_zio_gigi ===
Gigi: "Pescare. Potrei portarlo a pescare. Uno zio porta a pescare, no?" #finale lo_zio_gigi #indizio confessato@padre_nino #patto padre_nino silenzio #fiducia +25 #umore +15 #legame gigi nino +15 #indizio caramelle_a_nino
Guarda le uova della Pina, poi la porta.
Gigi: "Le trote le conosco tutte."
-> END

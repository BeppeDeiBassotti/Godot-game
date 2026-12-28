# scena: il_mare
# abitante: rosa
# titolo: Il mare
# segreto: malattia_rosa
# comincia: incontro
# priorità: 2
# quando: luogo osteria
# quando: ora 21-24
# quando: non presente gigi
# quando: stima >= 40
# quando: stima >= 70 o indizio cartella_di_rosa o indizio pastiglie_nel_cassetto

// Scena 14 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false

-> apre

=== apre ===
L'osteria è vuota. Rosa conta le monete sul banco, in pile da dieci. Accanto alla cassa, una scatola di pastiglie aperta.
Rosa: "Tesoro, entra, entra. Chiudi la porta. Chiudi, chiudi. Siediti. Sai fare i conti? Io li so fare, ma stasera tornano sempre uguali e il numero non mi piace."
* [Che conti sono?] -> conti
* [Quelle pastiglie sono tue?] -> pastiglie
* [Ho visto la tua cartella, dal dottore. #serve indizio cartella_di_rosa #spenta Ti serve aver visto la cartella di Rosa] -> cartella

=== conti ===
Rosa: "Quanto vale un'osteria con sei tavoli, una stufa che tira male e un marito che racconta la storia della trota? Detto tra noi. Detto tra noi, eh."
Ti spinge un foglio. "Società Alpi Ristorazione. Offerta, 140.000." #indizio offerta_societa@malattia_rosa
Rosa: "Ne vogliono fare un agriturismo. Con la piscina. Una piscina a Pianvecchio, Madonna santa. Ci geleremmo dentro."
* [Vuoi vendere? Perché?] -> pastiglie
* [Gigi lo sa?] -> gigi

=== pastiglie ===
Rosa chiude la scatola, troppo tardi.
Rosa: "Vitamine. Per la memoria. Che con tutto quello che so, tesoro, una memoria buona ci vuole."
Silenzio. Una pila da dieci cade.
Rosa: "No. Non sono vitamine."
-> cartella

=== cartella ===
Rosa: "Il dottore dice sei mesi, un anno. Il dottore dice anche di avere un tumore al mignolo da vent'anni, quindi."
Ride, e la risata le fa male.
Rosa: "Il mercoledì vado a Torino. Dico dalla sarta. Ho più vestiti dalla sarta io che la regina d'Inghilterra, e non ne ho mai visto uno."
Raccoglie le monete.
Rosa: "Vendo l'osteria, metto i soldi in banca, e Gigi resta sistemato. Lui non sa fare niente, tesoro. Sa fare le barzellette. Con le barzellette non si mangia."
* [Non lo dirò a nessuno.] -> finale_mare
* [Devi dirlo a Gigi.] -> gigi
* [Il paese sarebbe curioso di sapere dove vai il mercoledì. #prova intimidisci 50 #fattore +15 indizio cartella_di_rosa: Hai visto la cartella #fattore -20 sempre: Non si fa mettere i piedi in testa] -> dopo_minaccia

=== dopo_minaccia ===
{riuscita: -> il_prezzo | -> fuori_dalla_mia_osteria}

=== gigi ===
Rosa: "Gigi."
Guarda la porta di là, quella di casa. Dietro, Gigi russa.
Rosa: "Se glielo dico, che sto male, smette di ridere. È l'unica cosa che fa bene, ridere. Male, ma la fa."
* [Ha il diritto di saperlo. E tu hai il diritto di non essere sola. #prova convinci 35 #fattore +20 fiducia >= 30: Si fida di te #fattore +10 sempre: Stasera è stanca #fattore -15 sempre: È orgogliosa] -> dopo_gigi
* [Allora lo sappiamo in due.] -> finale_mare

=== dopo_gigi ===
{riuscita: -> glielo_dico_domani | -> finale_mare}

=== finale_mare ===
Rosa: "In due. Detto tra noi. Detto tra noi." #finale il_mare #indizio confessato@malattia_rosa #patto malattia_rosa silenzio #fiducia +30
Ti versa un bicchiere che non ti fa pagare.
Rosa: "Sai cosa vorrei? Vedere il mare. Una volta. Gigi dice che il mare è come il lago, ma più salato. Gigi non l'ha mai visto neanche lui."
-> END

=== glielo_dico_domani ===
Rosa rimette le pile di monete nella cassa, tutte insieme, senza contarle. È la prima volta che la vedi farlo. #finale glielo_dico_domani #indizio confessato@malattia_rosa #ricorda helped 10 #fiducia +25 #segno rosa_lo_dice #dopo 1 svela malattia_rosa gigi #dopo 1 umore -35 gigi #dopo 1 fiducia +25 gigi #dopo 1 legame rosa gigi +15 #dopo 4 svela malattia_rosa paese #dopo 4 umore +20
Rosa: "Domani. Glielo dico domani. Prima del caffè, se no non dorme."
-> END

=== il_prezzo ===
Rosa: "Quanto? Dimmi quanto, tesoro, che io i conti li so fare." #finale il_prezzo #indizio confessato@malattia_rosa #paga 150 #patto malattia_rosa ricatto #ricorda preyed_on_sick -65 #stima -40 #umore -30
Ti conta i soldi davanti, uno per uno, guardandoti.
-> END

=== fuori_dalla_mia_osteria ===
Rosa: "Fuori. Fuori dalla mia osteria. E domani lo racconto io, al paese, prima di te. Così almeno lo racconto bene." #finale fuori_dalla_mia_osteria #indizio confessato@malattia_rosa #ricorda preyed_on_sick -50 #stima -25 #dopo 1 svela malattia_rosa paese #dopo 1 fatto giocatore preyed_on_sick rosa -45 paese
-> END

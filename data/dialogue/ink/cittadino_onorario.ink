# scena: cittadino_onorario
# abitante: aldo
# titolo: Cittadino onorario
# segreto: comune_cancellato
# comincia: riga
# riga: Ho letto una lettera della Provincia, signor sindaco.
# quando: luogo municipio
# quando: ora 8-19
# quando: indizio lettera_della_provincia o indizio timbro_fatto_a_mano

// Scena 8 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false

-> apre

=== apre ===
Aldo: "Una lettera. Della Provincia. Primo, le lettere della Provincia sono riservate. Secondo, la Provincia non scrive. Terzo..."
Cerca il terzo punto sul soffitto.
Aldo: "Terzo, si accomodi."
* [Dice che Pianvecchio non esiste più. Da anni.] -> cancellato
* [Dice che le danno una medaglia. Congratulazioni. #prova inganna 40 #fattore +20 sempre: È vanitoso #fattore -15 sospetto >= 30: Non si fida di te] -> dopo_medaglia
* [Il timbro del Comune l'ha fatto lei. Con una patata. #serve indizio timbro_fatto_a_mano #spenta Ti serve aver visto il timbro da vicino] -> timbro

=== dopo_medaglia ===
{riuscita: -> medaglia}
Aldo ti guarda da sopra gli occhiali che non porta. #sospetto +10
Aldo: "Le medaglie le conferisce il Prefetto. Non la Provincia. Lei l'ha letta, quella lettera."
-> cancellato

=== medaglia ===
Aldo: "Una medaglia! Finalmente. Dopo che ci hanno cancellati, almeno una..."
Si ferma con la bocca aperta.
Aldo: "...almeno una medaglia. Cancellati dalla... dalla lista delle medaglie. Dell'anno scorso."
-> cancellato

=== timbro ===
Aldo: "Con una patata. Una patata di montagna, prego. Di quelle di Ernesto, che tengono il segno."
Una pausa offesa.
Aldo: "Il Comune non ha più il timbro perché per la Provincia il Comune non ha più un sindaco. Ma il sindaco c'è. E il timbro pure."
-> cancellato

=== cancellato ===
Aldo si alza, chiude la porta, si mette la fascia tricolore.
Aldo: "In qualità di sindaco dichiaro che è un errore. Di battitura. A Torino hanno unito due comuni sulla carta e il nostro è finito nella piega del foglio."
Aldo: "Ho scritto. Undici volte. Primo, nessuna risposta. Secondo, nessuna risposta. Dalla quinta ho smesso di numerare."
* [Quindi le ordinanze non valgono niente.] -> ordinanze
* [Perché non l'ha detto a nessuno?] -> perche

=== ordinanze ===
Aldo: "Le ordinanze valgono quanto il paese ci crede. Come le messe. Come i soldi. Il divieto di galline in piazza tiene le galline fuori dalla piazza. Le galline non leggono la Gazzetta Ufficiale."
Abbassa la voce.
Aldo: "E l'appuntato ci crede. Se smette lui, chi rimane?"
-> perche

=== perche ===
Aldo: "Perché un paese che non esiste chiude. Primo, la scuola. Secondo, la corriera. Terzo, il cimitero, e ci si fa seppellire a valle, in mezzo a gente che non si conosce."
Si aggiusta la fascia.
Aldo: "Allora sono andato avanti. Gli stipendi, il gasolio, la maestra. I soldi si trovano. Non mi chieda dove."
* [Resta tra noi.] -> la_nomina
* [Allora le mie multe le cancella. Tutte, anche quelle che verranno. #prova intimidisci 45 #fattore +20 indizio lettera_della_provincia: Hai letto la lettera #fattore -20 sempre: È un uomo di carte, sa difendersi] -> dopo_minaccia
* [Il paese ha il diritto di saperlo.] -> smentiro

=== dopo_minaccia ===
{riuscita: -> condonato | -> agli_atti}

=== la_nomina ===
Aldo: "Primo, grazie. Secondo, con i poteri che non ho, Le conferisco la cittadinanza onoraria di Pianvecchio. Terzo, il diploma glielo timbro subito." #finale cittadino_onorario #indizio confessato@comune_cancellato #patto comune_cancellato silenzio #fiducia +20 #dà diploma_onorario #segno cittadinanza_onoraria
Prende una patata dal cassetto.
-> END

=== condonato ===
Aldo: "Si procederà al condono. Tombale. Come le tombe del cimitero che non abbiamo più." #finale condonato #indizio confessato@comune_cancellato #patto comune_cancellato ricatto #ricorda blackmailed -45 #stima -35 #paga 60 #segno multe_condonate
Non ti guarda. Ti mette davanti qualche banconota.
Aldo: "Rimborso anticipato. Per le multe che verranno."
-> END

=== agli_atti ===
Aldo: "Si mette agli atti che Lei ha cercato di intimidire un pubblico ufficiale. Di un comune che non esiste, ma questo è un dettaglio." #finale agli_atti #ricorda intimidated -30 #stima -14 #sospetto +20 #nega comune_cancellato
Apre la porta.
Aldo: "Buona giornata."
-> END

=== smentiro ===
Aldo: "Lo dica pure. Io smentirò. Primo, con un comunicato. Secondo, con una cerimonia. Terzo, con la fascia." #finale smentiro #indizio confessato@comune_cancellato #nega comune_cancellato #stima -15 #sospetto +10 cuccurullo #stima -8 cuccurullo
Si alza.
Aldo: "Vedremo a chi crede il paese."
-> END

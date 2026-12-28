# scena: la_posta_di_oggi
# abitante: chiara
# titolo: La posta di oggi
# segreto: trasferimento
# comincia: saluto
# quando: ora 7-21
# quando: stima >= 30 o indizio lettera_del_provveditorato

// Scena 18 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
// Se Chiara parte, parte per sempre: la scuola chiude.
VAR riuscita = false

-> apre

=== apre ===
Chiara: "Ciao! Hai visto se è passato Ottavio? Cioè, 'hai visto se Ottavio è passato', suona meglio. C'è posta per me? Lo chiedo a tutti, lo so. Sono come Penelope, ma con meno pretendenti."
Ride. Guarda le tue mani.
* [Aspetti una lettera importante?] -> aspetta
* [No, niente posta.] -> aspetta
* [(Dille della lettera.) Ce n'è una del Provveditorato. Era all'osteria, in un cassetto. #serve indizio lettera_del_provveditorato #spenta Ti serve aver trovato la lettera] -> lettera

=== aspetta ===
Chiara: "Ho chiesto il trasferimento. A Torino."
Abbassa la voce.
Chiara: "Non dirlo al sindaco. Se la maestra se ne va, la scuola chiude. Ma qui la sera non c'è niente. Solo il campo del telefono, in piazza, e io ci sto fino a tardi."
Sospira.
Chiara: "Il naufragar m'è dolce... no. Non m'è dolce per niente."
* [(Dille della lettera.) Forse è arrivata. L'ho vista. #serve indizio lettera_del_provveditorato #spenta Ti serve aver trovato la lettera] -> lettera
* [Spero che arrivi presto.] -> penelope

=== lettera ===
Chiara te la strappa quasi di mano, legge, rilegge.
Chiara: "'Accolta. Presa di servizio dal primo del mese.'"
Guarda la data.
Chiara: "Il primo del mese scorso."
Alza la testa.
Chiara: "In un cassetto. All'osteria. Di chi è il cassetto?"
* [Della Rosa.] -> dalla_rosa
* [Non lo so. L'ho trovata per terra. #prova inganna 50 #fattore +15 sempre: È troppo felice per pensarci #fattore -15 sempre: Ha già dei dubbi sulla posta] -> dopo_cassetto

=== dopo_cassetto ===
{riuscita: -> decidi | -> dalla_rosa}

=== dalla_rosa ===
Chiara: "La Rosa. La Rosa! Ogni mattina le dico 'buongiorno, c'è posta?' e lei, 'niente, tesoro'. E me la teneva nel cassetto."
È tutta rossa.
Chiara: "Lo sai perché? Perché se chiude la scuola, l'osteria perde i pranzi dei bambini. I pranzi!" #segno chiara_contro_rosa #svela posta_aperta chiara #legame chiara rosa -30
-> decidi

=== decidi ===
Chiara: "E adesso? Devo partire. Cioè, posso partire. Il verbo giusto è 'posso'."
Guarda verso la scuola, piccola, con le finestre basse.
Chiara: "Là dentro c'è Michele, che scrive meglio di me. E Nino, che chiede perché."
* [Vai. È la tua vita.] -> finale_torino
* [Resta. Quei bambini hanno bisogno di te. E qualcuno qui ti vuole bene. #prova convinci 45 #fattore +20 stima >= 60: Ti stima molto #fattore +15 legame michele >= 30: A Michele è affezionata #fattore -20 segno chiara_contro_rosa: È arrabbiata con la Rosa] -> dopo_resta
* [Pensaci qualche giorno.] -> il_primo_del_mese

=== dopo_resta ===
{riuscita: -> resto_per_ora | -> finale_torino}

=== penelope ===
Chiara: "Se la vedi, corri. Cioè, 'se tu la vedessi, corri'. No. Corri e basta." #finale penelope #indizio confessato@trasferimento #fiducia +5 #segno chiara_aspetta
-> END

=== finale_torino ===
Chiara: "Torino. 'E quindi uscimmo a riveder le stelle.' Lì non si vedono, ma va be'." #finale torino #indizio confessato@trasferimento #stima +20 #umore +25 #segno chiara_parte #dopo 1 svela trasferimento paese #dopo 3 fatto chiara made_a_scene rosa -12 chiara rosa gigi #dopo 4 parte Torino
Ti abbraccia di colpo, poi si scusa, poi ti riabbraccia.
-> END

=== resto_per_ora ===
Chiara: "Per ora. 'Per ora' è una locuzione bellissima. Non promette niente." #finale resto_per_ora #indizio confessato@trasferimento #patto trasferimento silenzio #fiducia +20 #ricorda comforted 10 #segno chiara_resta
Piega la lettera e la mette in tasca. Non la butta.
-> END

=== il_primo_del_mese ===
Chiara: "Qualche giorno. Sì. Il condizionale è il modo di chi non ha ancora fatto la valigia." #finale il_primo_del_mese #indizio confessato@trasferimento #fiducia +10 #segno chiara_ci_pensa #dopo 5 umore +10
-> END

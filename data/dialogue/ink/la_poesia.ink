# scena: la_poesia
# abitante: michele
# titolo: La poesia
# segreto: poesie
# comincia: incontro
# quando: ora 7-20
# quando: luogo piazzetta o luogo bosco o luogo fontana o luogo torrente
# quando: stima >= 50 o indizio quaderno_nel_banco

// Scena 11 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
// Perché Michele giri di notte non si sa e non si saprà.

-> apre

=== apre ===
Michele si ferma davanti a te. Non dice niente. Ti dà un foglio piegato in quattro. Poi guarda per terra, come se il foglio non l'avesse dato lui.
* [(Leggi.)] -> poesia
* [Cos'è?] -> cose
* [(Mettilo in tasca senza leggerlo.)] -> in_tasca

=== cose ===
Michele: "Mh."
-> poesia

=== poesia ===
Sul foglio, a matita, una calligrafia piccola e diritta.
"Sei arrivato con la corriera delle sei / che non porta mai nessuno. / Guardi le case come si guardano le carte / quando non sai ancora il gioco."
"La zia aveva le tende gialle. / Le hai lasciate. / Hai fatto bene."
* [È bellissima. L'hai scritta tu?] -> tu
* [(Leggila ad alta voce.)] -> ad_alta_voce
* [Cosa fai tu, di notte, nel bosco?] -> no
* [Hai scritto anche di tuo padre? Di quando va in montagna di notte? #serve indizio disegno_in_classe #spenta Ti serve aver visto il disegno in classe] -> inventato

=== tu ===
Michele: "Sì."
È la parola più corta che gli hai sentito dire. Ma è diversa dalle altre.
* [Ne hai scritte altre?] -> quindici
* [Grazie, Michele.] -> le_tende_gialle

=== quindici ===
Michele alza le spalle.
Michele: "Quindici."
Una pausa.
Michele: "Una per uno."
Tira fuori un altro foglio. Te lo fa leggere, ma non te lo dà.
"Il dottore conta i battiti degli altri / per non sentire i suoi. / Nel ripostiglio ha un letto / che non si rifà."
-> quindici_poesie

=== inventato ===
Michele: "È inventato."
Ti riprende il foglio dalle mani, lo piega, te lo ridà.
Michele: "Questa no. Questa è vera."
-> le_tende_gialle

=== in_tasca ===
Michele ti guarda la tasca, poi te. Fa di sì con la testa, una volta sola. #finale in_tasca #dà poesia_michele #indizio una_frase_intera@poesie #stima +5
-> END

=== le_tende_gialle ===
Michele se ne va piano. Dopo dieci passi si gira a controllare che il foglio ce l'hai ancora tu. #finale le_tende_gialle #dà poesia_michele #indizio confessato@poesie #stima +15
-> END

=== quindici_poesie ===
Michele piega il foglio del dottore e lo mette nella tasca di dentro, quella con il bottone. #finale quindici_poesie #dà poesia_michele #indizio confessato@poesie #indizio dorme_nella_bara #stima +15 #segno michele_quindici
-> END

=== ad_alta_voce ===
Michele ti strappa il foglio di mano e scappa. Chi era lì ha sentito. #finale ad_alta_voce #indizio confessato@poesie #svela poesie presenti chiara rosa #stima -20 #umore -20
-> END

=== no ===
Michele: "No." #finale no #dà poesia_michele #indizio una_frase_intera@poesie #stima -5
Se ne va. Il foglio te lo lascia.
-> END

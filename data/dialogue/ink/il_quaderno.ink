# scena: il_quaderno
# abitante: pina
# titolo: Il quaderno
# segreto: quaderno_debiti
# comincia: saluto
# quando: luogo negozio
# quando: debito pina >= 1

// Scena 15 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
// Il conto è quello vero: quanto devi alla Pina lo dice il quaderno dei debiti del gioco.
VAR riuscita = false
VAR debito_pina = 14
VAR segno_livio_dichiarato = false
VAR lei = true

-> apre

=== apre ===
Pina: "Eccoci! Proprio {lei:Lei|te} cercavo. Uno, due, tre..."
Apre un quaderno a righe sul banco e ci batte sopra la matita.
Pina: "Il conto. Pane, salamino, due mele, la candela. In tutto {debito_pina} euro. E poi? Cos'altro? Niente. {debito_pina}, più i centesimi."
* [(Paga.) Ecco qua. #serve soldi >= 1 #spenta Non hai neanche un euro] -> pagato
* [Così tanto? A me tornava di meno.] -> conto
* [Mi fa vedere l'altro quaderno? Quello sotto il banco. #serve indizio due_quaderni #spenta Ti serve aver visto i due quaderni] -> due

=== conto ===
Pina: "Di meno? No, no. Uno, due..."
Conta sulle dita, ricomincia.
Pina: "C'è la candela. La candela {lei:l'ha|l'hai} presa? {lei:L'ha|L'hai} presa, {lei:l'ha|l'hai} presa."
* [Mi fa vedere il quaderno?] -> quaderno
* [La candela me l'ha regalata lei, Pina. Ha detto, per la casa della zia. #prova convinci 45 #fattore +20 stima >= 50: Ti vuole bene #fattore +10 umore >= 60: È di buon umore #fattore -15 debito pina >= 30: Le devi già tanti soldi] -> dopo_candela

=== dopo_candela ===
{riuscita: -> uno_sconto | -> niente_sconto}

=== niente_sconto ===
Pina: "Regalata? Io? Io non regalo neanche il resto, tesoro. La candela resta nel conto."
* [(Paga.) Va bene, ecco. #serve soldi >= 1 #spenta Non hai neanche un euro] -> pagato
* [Allora me lo segni ancora.] -> segnato

=== quaderno ===
Una riga per ogni cosa, coi prezzi giusti, e il totale. Accanto, in piccolo, a matita, c'è scritto "+10%".
Pina: "Sono gli interessi, tesoro. Li fanno tutti. In città li chiamano... spread."
* [Gli interessi su un debito di due giorni?] -> due
* [(Paga.) Ecco qua. #serve soldi >= 1 #spenta Non hai neanche un euro] -> pagato
* [Me lo segni ancora.] -> segnato

=== due ===
Sotto il banco ci sono due quaderni uguali. In uno i conti di tutto il paese. Nell'altro gli stessi conti, un dieci per cento più bassi.
Pina chiude il cassetto con l'anca.
Pina: "Quello è il quaderno della brutta. Come a scuola. La brutta e la bella."
Una pausa.
Pina: "Va be'. Il dieci per cento. Non è per i soldi. I soldi... lasciamo stare i soldi."
Si morde il labbro, come se avesse detto troppo.
* [Nel mio conto lo toglie e non dico niente.] -> la_bella_copia
* [Ridia il dieci per cento a tutti. Da domani. #prova intimidisci 55 #fattore +20 indizio due_quaderni: Hai visto i due quaderni con i tuoi occhi #fattore -15 sempre: Ha un figlio da crescere da sola] -> dopo_minaccia

=== dopo_minaccia ===
{riuscita: -> il_dieci_per_cento | -> il_quaderno_chiuso}

=== pagato ===
Pina: "Grazie, grazie! Uno, due... tutto giusto. E poi? Cos'altro?" #finale pagato #salda 10 #indizio somme_a_matita #stima +3
{segno_livio_dichiarato: -> calligrafia}
-> END

=== calligrafia ===
Pina abbassa la voce e fa finta di mettere in ordine le caramelle.
Pina: "Senta... il prete. Ha una calligrafia bella, vero? Niente. Non ho detto niente."
-> END

=== segnato ===
Pina: "Segnato. Uno, due... Il quaderno ha buona memoria, eh. Migliore della mia." #finale segnato #stima -3 #indizio quanto_ti_devo@quaderno_debiti
-> END

=== uno_sconto ===
Pina: "Ah. L'ho detto io? Va be'. Senza la candela, allora. Ma la prossima la {lei:paga|paghi}, eh." #finale uno_sconto #salda 0 #stima +5 #indizio somme_a_matita
-> END

=== la_bella_copia ===
Pina strappa la pagina col tuo nome, la riscrive, e questa volta la matita non la usa. #finale la_bella_copia #indizio confessato@quaderno_debiti #patto quaderno_debiti silenzio #salda 0 #fiducia +15 #segno conti_onesti
Pina: "Ecco. La bella. Solo per {lei:Lei|te}. E io so tenere la bocca chiusa, su chi la tiene chiusa."
-> END

=== il_dieci_per_cento ===
Pina: "A tutti. Il dieci per cento a tutti. Uno, due, tre... quattordici famiglie." #finale il_dieci_per_cento #indizio confessato@quaderno_debiti #patto quaderno_debiti ricatto #stima -20 #ricorda blackmailed -25 #umore -20 #dopo 3 svela quaderno_debiti paese #dopo 3 fatto pina padded_bills quaderno_debiti -10 paese
Si siede sullo sgabello con il quaderno in grembo, e comincia a rifare le somme.
-> END

=== il_quaderno_chiuso ===
Pina: "No." #finale il_quaderno_chiuso #indizio confessato@quaderno_debiti #ricorda intimidated -20 #stima -12 #salda 20
Chiude il quaderno. Lo riapre. Scrive qualcosa accanto al tuo nome, poi apre la mano sul banco.
Pina: "Più venti per cento. Spread. E si paga adesso."
-> END

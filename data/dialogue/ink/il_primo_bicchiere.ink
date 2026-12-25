# scena: il_primo_bicchiere
# abitante: ernesto
# titolo: Il primo bicchiere
# segreto: grappa_ernesto
# comincia: saluto
# priorità: 2
# quando: luogo casa_ernesto
# quando: ora 18-22
# quando: stima >= 35

// Scena 1 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false
VAR lei = true

-> apre

=== apre ===
Ernesto: "Mh. {lei:Lei|Tu} che {lei:gira|giri} tanto. {lei:Venga|Vieni} giù in cantina un momento. C'è una cosa che si beve e non si compra."
* [Volentieri.] -> cantina
* [Un'altra volta, grazie.] -> un_altra_volta
* [Quella del suo amico di Biella? #serve segreto grappa_ernesto >= 1 #spenta Ti serve aver sentito parlare della grappa #sospetto +5] -> biella

=== biella ===
Ernesto: "Biella. Sì. Un amico. Ha un nome, l'amico, ma non glielo dico."
Si gratta la barba.
Ernesto: "{lei:Venga|Vieni} giù, va'."
-> cantina

=== cantina ===
La cantina sa di vinaccia e di fumo. Dietro la botte, sotto un telo, qualcosa di rame è ancora tiepido.
Ernesto: "Questa è grappa. Quella vera. Non quella della valle, che sa di farmacia. {lei:Beva|Bevi}. Piano, neh."
* [(Bevi.) Boja, che roba.] -> assaggio
* [Cosa c'è sotto quel telo?] -> telo
* [Non bevo, grazie.] -> astemio

=== astemio ===
Ernesto: "Non beve. Mh. Uno che non beve o è malato o fa il carabiniere."
Ti guarda dalla testa ai piedi.
Ernesto: "Malato non sembra."
* [Non sono un carabiniere. Bevo l'acqua, tutto qui. #prova convinci 50 #fattore +20 fiducia >= 30: Si fida di te #fattore -15 sospetto >= 30: Non si fida del tutto] -> dopo_acqua
* [Va bene, un goccio.] -> assaggio

=== dopo_acqua ===
{riuscita: -> ammette | -> acqua_della_fontana}

=== assaggio ===
Ernesto: "Eh. Lo dicono tutti, la prima volta. La seconda stanno zitti, che parla lei."
Riempie di nuovo.
Ernesto: "All'osteria la versa il Gigi, senza etichetta. Chi la beve sa. Chi non sa, beve lo stesso."
* [La fa lei, vero?] -> ammette
* [Me ne venderebbe due bottiglie? #serve soldi >= 30 #spenta Ti servono 30 euro #prova convinci 55 #fattore +20 stima >= 60: Ti stima molto #fattore -20 presente ines: C'è l'Ines che sente] -> dopo_vendita
* [Grazie del bicchiere. Vado.] -> un_bicchiere_e_basta

=== dopo_vendita ===
{riuscita: -> sottobanco | -> un_bicchiere_e_basta}

=== telo ===
Ernesto: "Sotto il telo c'è il telo. E sotto ancora, quello che non {lei:la|ti} riguarda."
Silenzio lungo.
Ernesto: "...Va bene. È un alambicco. Tanto lo sapeva già, me lo dice la faccia."
-> ammette

=== ammette ===
Ernesto: "La faccio io. Dal Settanta. Mio padre la faceva prima di me, e suo padre prima ancora. Non c'è legge che tenga contro il nonno."
Abbassa la voce.
Ernesto: "La Provincia dice che ci vuole il permesso. Io dico che ci vuole l'uva."
* [Con me è al sicuro.] -> primo_bicchiere
* [Il Gigi la vende a quanto?] -> prezzo
* [E se lo venisse a sapere l'appuntato? #prova intimidisci 35 #fattore +20 indizio alambicco: Hai visto l'alambicco #fattore -15 sempre: È orgoglioso #fattore -15 stima >= 60: Ti stima, e si offende] -> dopo_minaccia

=== dopo_minaccia ===
{riuscita: -> il_conto | -> fuori_di_casa_mia}

=== prezzo ===
Ernesto: "Dodici euro la bottiglia, al Gigi. Ma il Gigi è di famiglia. Ai forestieri quindici."
Una specie di sorriso.
Ernesto: "Ai carabinieri, gratis. Così stanno zitti."
* [Ne prendo due. #serve soldi >= 30 #spenta Ti servono 30 euro] -> sottobanco
* [Con me è al sicuro. Non serve vendermela.] -> primo_bicchiere

=== primo_bicchiere ===
Ernesto: "Bene. {lei:Lei è|Tu sei} uno a posto, neh. Il primo bicchiere lo offro io. Anche gli altri, se {lei:tiene|tieni} la bocca chiusa." #finale primo_bicchiere #indizio confessato@grappa_ernesto #patto grappa_ernesto silenzio #fiducia +15 #segno ernesto_primo_bicchiere
-> END

=== sottobanco ===
Ernesto: "Trenta. Le bottiglie le porti sotto la giacca, che la Pina vede tutto." #finale sottobanco #paga -30 #dà grappa #dà grappa #indizio confessato@grappa_ernesto #ricorda traded_with 6 #stima +5
-> END

=== un_bicchiere_e_basta ===
Ernesto: "Mh. Certe cose non si vendono al primo che passa. Ci vuole tempo, come per il legno stagionato." #finale un_bicchiere_e_basta #indizio odore_in_cantina #stima +5
-> END

=== acqua_della_fontana ===
Ernesto: "Allora {lei:beva|bevi} l'acqua della fontana. È gratis e non parla." #finale acqua_della_fontana #indizio odore_in_cantina #sospetto +10
Ti accompagna su per le scale. Il telo resta dov'è.
-> END

=== un_altra_volta ===
Ernesto: "Mh. Come {lei:vuole|vuoi}. Il bicchiere non scappa. Io sì, alla mia età." #finale un_altra_volta #stima -3
-> END

=== il_conto ===
Ernesto: "...Cosa vuole. Una bottiglia al mese? Gliela porto. Ma da oggi per me Lei è un forestiero. Per sempre, neh." #finale il_conto #dà grappa #indizio confessato@grappa_ernesto #patto grappa_ernesto ricatto #fatto giocatore blackmailed ernesto -50 ernesto toni gigi #stima -40
-> END

=== fuori_di_casa_mia ===
Ernesto: "Fuori. Fuori di casa mia. Il ricatto si fa in città. Qui si fa la legna." #finale fuori_di_casa_mia #indizio confessato@grappa_ernesto #fatto giocatore intimidated ernesto -30 ernesto ines toni #stima -15 #sospetto +20
-> END

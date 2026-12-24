# scena: il_quarto_uomo
# abitante: aldo
# titolo: Il quarto uomo
# segreto: miniera
# comincia: incontro
# priorità: 3
# quando: luogo municipio
# quando: ora 8-13
# quando: segreto miniera >= 2 o segno aldo_avvisato

// Scena 7 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false

-> apre

=== apre ===
Aldo chiude la porta a chiave e abbassa le tapparelle. Si mette la fascia tricolore, poi ci ripensa e se la toglie.
Aldo: "Si accomodi. Primo, so che Lei sa. Secondo, so che Lei sa che io so. Terzo, questa conversazione non è agli atti. Non c'è nessun atto. Non c'è neanche la sedia, se serve."
* [Della miniera. E della Panda del Comune.] -> affare
* [Non so di cosa parla, signor sindaco. #prova inganna 35 #fattore +15 non segno aldo_avvisato: Nessuno l'ha avvisato di persona #fattore -25 segno aldo_avvisato: Gli hanno detto che sai] -> dopo_finta
* [Mi manda Ernesto. Sono il quarto. #serve segno quarto_del_giro #spenta Ti serve essere entrato nel giro] -> quarto
* [Lo sa che Ernesto la vende a suo figlio? A Bill? #serve segreto roba_a_bill >= 1 #spenta Ti serve sapere cosa vende Ernesto a Bill] -> figlio

=== dopo_finta ===
{riuscita: -> mai_stato_qui | -> affare}

=== affare ===
Aldo: "Bene. Parliamo da amministratori."
Apre un cassetto. Dentro, mazzette con l'elastico, ordinate come pratiche.
Aldo: "Il paese ha un bilancio. Entrate dalla Provincia, zero. Uscite, la maestra, la caldaia della scuola, la corriera della domenica, il sottoscritto. Il saldo lo fa la miniera."
Mette una mazzetta sul tavolo.
Aldo: "Primo, questa è sua. Secondo, Lei non ha visto niente. Terzo, pratica chiusa."
* [(Prendi i soldi.) Pratica chiusa.] -> la_pratica_chiusa
* [Non voglio soldi. Voglio entrare.] -> entrare
* [Una busta così, ogni mese. O l'appuntato sa tutto. #prova intimidisci 30 #fattore +20 segreto miniera >= 3: Hai una prova #fattore -20 sempre: È un uomo di carte, si è preparato #fattore -15 segno ricatti_ai_tre: Sa che hai già minacciato gli altri] -> dopo_ricatto
* [No. Lo dirò all'appuntato.] -> minaccia

=== dopo_ricatto ===
{riuscita: -> rata_mensile | -> minaccia}

=== minaccia ===
Aldo: "L'appuntato."
Sorride, per la prima volta.
Aldo: "L'appuntato Cuccurullo? Quello dell'armadio dei reperti sempre più leggero? Quell'appuntato?"
Chiude il cassetto.
Aldo: "Primo, Lei è un forestiero senza residenza. Secondo, la signora Sua zia aveva tre anni di tasse arretrate. Terzo, a chi crederà il paese? Al forestiero, o al sindaco, al prete e al vecchio Ernesto?"
-> contro_tre

=== figlio ===
Per un momento Aldo non numera niente.
Aldo: "Qui in paese mai. Era la regola. La prima. L'unica."
Si alza, si risiede, si rialza.
Aldo: "A Guglielmo."
Tira fuori la fascia dalla tasca e la stringe in un pugno.
Aldo: "Primo, grazie. Secondo, esca. Terzo, non c'è un terzo."
-> qui_in_paese_mai

=== entrare ===
Aldo: "Entrare."
Ti guarda come si guarda una domanda di contributo.
Aldo: "Abbiamo già chi lavora in galleria, chi pesa e chi porta. Lei cosa sa fare?"
* [Portare pesi. Stare in silenzio.] -> ne_parlero_con_gli_altri
* [So guidare. La Panda del Comune la conoscono tutti. Me, a Torino, non mi conosce nessuno. #prova convinci 40 #fattore +20 stima >= 50: Ti stima #fattore +15 sempre: Le ginocchia di Ernesto non reggono più #fattore -20 sempre: Non si fida dei forestieri] -> dopo_autista

=== dopo_autista ===
{riuscita: -> l_autista | -> ne_parlero_con_gli_altri}

=== quarto ===
Aldo: "Lo so. Me l'ha detto. Non ero d'accordo. Primo, quattro sono troppi. Secondo..."
Sospira.
Aldo: "Secondo, Ernesto ha settantaquattro anni. Terzo, benvenuto tra noi. Non lo dica a nessuno. Neanche a se stesso."
-> il_quarto

=== mai_stato_qui ===
Aldo: "Ah. Allora mi sono sbagliato. Capita, nell'amministrazione. Si pulisca le scarpe uscendo." #finale mai_stato_qui #stima -3 #sospetto +15 #segno aldo_dubita
-> END

=== la_pratica_chiusa ===
Aldo: "Ottimo. Agli atti risulterà un rimborso spese. Per cosa, lo decido io." #finale la_pratica_chiusa #indizio confessato@miniera #paga 500 #patto miniera silenzio #segno silenzio_pagato #stima +10
-> END

=== rata_mensile ===
Aldo: "Il primo lunedì del mese. In una busta del Comune. Con la ricevuta, no. Senza ricevuta." #finale rata_mensile #indizio confessato@miniera #paga 300 #dopo 28 paga 300 #dopo 56 paga 300 #patto miniera ricatto #ricorda blackmailed -50 #stima -50 #segno ricatti_ai_tre
Ti accompagna alla porta.
Aldo: "Si ricordi che anche i ricatti hanno una scadenza."
-> END

=== contro_tre ===
Ti apre la porta con un piccolo inchino, come a fine cerimonia. #finale contro_tre #indizio confessato@miniera #fatto giocatore intimidated aldo -25 aldo cuccurullo don_livio #stima -30 #sospetto +30 #sospetto +15 cuccurullo #indizio sacchetto_leggero #segno ricatti_ai_tre
-> END

=== qui_in_paese_mai ===
La porta si chiude. Dietro, qualcosa di pesante cade dal tavolo, o viene fatto cadere. #finale qui_in_paese_mai #indizio confessato@miniera #indizio confessato@figlio_del_sindaco #svela roba_a_bill aldo #legame aldo ernesto -35 #dopo 1 fatto aldo made_a_scene ernesto -20 aldo ernesto ines don_livio #fiducia +20 #umore -20 #segno aldo_contro_ernesto
-> END

=== ne_parlero_con_gli_altri ===
Aldo: "Si procederà a una valutazione collegiale. Le faremo sapere. Non ci chiami Lei." #finale ne_parlero_con_gli_altri #indizio confessato@miniera #segno candidato_giro #segno sai_dei_tre #patto miniera silenzio #fiducia +5
-> END

=== l_autista ===
Aldo: "Il primo lunedì del mese. Scatole dell'archivio, tre. Lei le porta a Torino, dal Geometra. Io la seguo con la Panda. Se la fermano, non mi conosce. Se non la fermano, ci conosciamo pochissimo." #finale l_autista #indizio confessato@miniera #segno quarto_del_giro #segno sai_dei_tre #patto miniera silenzio #paga 150 #dopo 28 paga 150 #fiducia +30
-> END

=== il_quarto ===
Aldo ti mette in mano una busta sottile e poi una stretta di mano, tutte e due molto ufficiali. #finale il_quarto_uomo #indizio confessato@miniera #segno quarto_del_giro #patto miniera silenzio #paga 150 #dopo 28 paga 150 #fiducia +30
-> END

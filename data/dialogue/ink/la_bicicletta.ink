# scena: la_bicicletta
# abitante: giulia
# titolo: La bicicletta
# segreto: viale_monza
# comincia: saluto
# priorità: 3
# quando: luogo piazzetta
# quando: ora 21-2
# quando: indizio ritaglio_viale_monza o indizio paura_della_bicicletta

// Scena 16 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
// Se Giulia scrive all'avvocato, dopo qualche giorno parte per Milano e non torna.
VAR riuscita = false

-> apre

=== apre ===
Giulia ha il portatile chiuso sotto il braccio. Contro la fontana c'è la bicicletta di Nino, rossa, con il campanello storto. Giulia non la guarda. La guarda tantissimo.
Giulia: "Ehi. Cioè, ciao. Non riesco a dormire, tipo da tre anni. Praticamente sono in modalità notturna. Tu? Insonnia o vita sociale? Qui la vita sociale è Bill."
* [Va tutto bene?] -> bene
* [Perché guardi quella bicicletta?] -> bici
* [Viale Monza, Giulia. #serve indizio ritaglio_viale_monza #spenta Ti serve aver letto il ritaglio di giornale] -> monza

=== bene ===
Giulia: "Benissimo. Top. Cioè, lavoro da remoto, mi hanno promossa, il paese è super instagrammabile..."
Il vento fa tintinnare il campanello della bici. Lei sobbalza.
Giulia: "Cristo. Scusa. È il vento. Lo so che è il vento."
-> bici

=== bici ===
Giulia: "Non la guardo. Cioè, la guardo perché è vintage, il rosso è un colore molto..."
Si ferma.
Giulia: "Sai qual è il rumore che non ti togli più dalla testa? Un campanello che suona mentre cade. Fa tipo dlin. E poi basta."
* [Puoi dirmelo. Resta qui. #prova convinci 40 #fattore +25 fiducia >= 30: Si fida di te #fattore +10 sempre: È notte ed è stanca #fattore -15 sospetto >= 30: Non si fida del tutto] -> dopo_dimmelo
* [Ti lascio in pace.] -> modalita_notturna

=== dopo_dimmelo ===
{riuscita: -> monza | -> modalita_notturna}

=== monza ===
Un silenzio lunghissimo. Poi tutto d'un fiato.
Giulia: "Viale Monza, Milano, tre anni fa. Avevo bevuto due spritz, tre, non lo so. Lui era in bici senza luci. Cioè, non è una scusa. Ho sentito il colpo, ho visto la bici per terra nello specchietto e ho schiacciato. Ho schiacciato e basta."
Stringe il portatile.
Giulia: "È ancora in coma. Si chiama Davide, ha trentun anni come me. Ogni mattina guardo il sito dell'ospedale. Ogni mattina c'è ancora."
* [Non lo dirò a nessuno.] -> finale_davide
* [Vai dai carabinieri. Non da Cuccurullo, a Milano. Prima che ti trovino loro. #prova convinci 30 #fattore +20 fiducia >= 30: Si fida di te #fattore +15 sempre: Ti ha appena detto il suo nome #fattore -20 sempre: Ha paura] -> dopo_carabinieri
* [Il mio silenzio costa. #prova intimidisci 60 #fattore +20 indizio ritaglio_viale_monza: Hai letto il ritaglio #fattore -10 sempre: Non ha più niente da perdere] -> dopo_ricatto

=== dopo_carabinieri ===
{riuscita: -> la_lettera_all_avvocato | -> finale_davide}

=== dopo_ricatto ===
{riuscita: -> il_portatile | -> almeno_finisce}

=== modalita_notturna ===
Giulia: "Okay. Cioè, grazie. Buonanotte. Io resto qui ancora un po', tipo per sempre." #finale modalita_notturna #stima +5 #indizio paura_della_bicicletta
-> END

=== finale_davide ===
Giulia: "Grazie. Sei la prima persona a cui lo dico. Cioè, la seconda. La prima è stata la bici di Nino, ma non conta." #finale davide #indizio confessato@viale_monza #indizio confessato@promozione_finta #patto viale_monza silenzio #fiducia +30
Apre il portatile. La pagina è sempre la stessa, ferma.
Giulia: "E comunque non mi hanno promossa. Mi hanno licenziata. Già che ci siamo."
-> END

=== la_lettera_all_avvocato ===
Giulia: "Okay. Okay. Scrivo all'avvocato. Domani. Cioè, stanotte, che se aspetto domani non lo faccio." #finale la_lettera_all_avvocato #indizio confessato@viale_monza #patto viale_monza silenzio #fiducia +35 #umore +25 #segno giulia_scrive #dopo 5 svela viale_monza paese #dopo 6 parte Milano
Si siede sul bordo della fontana, apre il portatile, e per la prima volta la pagina che guarda è bianca.
-> END

=== il_portatile ===
Giulia: "Costa? Con cosa ti pago, genio? Mi hanno licenziata. Il lavoro da remoto è una pagina che non si aggiorna da quattro mesi." #finale il_portatile #indizio confessato@viale_monza #indizio confessato@promozione_finta #indizio confessato@giallo #dà portatile #patto viale_monza ricatto #ricorda blackmailed -60 #stima -60 #umore -30
Ti mette il portatile in mano.
Giulia: "Tieni. È l'unica cosa che ho che vale qualcosa. Dentro c'è un romanzo dove muore Ernesto. Non leggerlo."
-> END

=== almeno_finisce ===
Giulia: "Fallo. Dillo. Davvero. Almeno finisce." #finale almeno_finisce #indizio confessato@viale_monza #ricorda intimidated -35 #stima -35 #umore -40
Si gira verso la bicicletta e questa volta la guarda e basta.
-> END

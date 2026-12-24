# scena: la_bacheca
# abitante: ernesto
# titolo: La bacheca
# segreto: non_sa_leggere
# comincia: incontro
# quando: luogo piazzetta
# quando: ora 6-20
# quando: indizio leggimi_la_bacheca@non_sa_leggere o indizio giornale_al_contrario

// Scena 2 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false
VAR lei = true

-> apre

=== apre ===
Ernesto è davanti alla bacheca con gli occhi stretti. C'è un foglio nuovo appeso, col timbro del Comune.
Ernesto: "{lei:Lei. Venga|Tu. Vieni} qui. Ho lasciato gli occhiali a casa. Di nuovo. Cosa c'è scritto, su quel foglio lì? Che il sindaco ne inventa una al giorno."
* [(Leggi davvero.) Ordinanza: vietato tenere galline in piazza dopo le venti.] -> vero
* [(Inventa.) Dice che da domani la grappa fatta in casa è obbligatoria. #prova inganna 55 #fattore +15 umore >= 60: È di buon umore #fattore -25 ricorda lied_about: Sa che a volte racconti frottole #fattore -10 non stato solo: C'è qualcun altro alla bacheca] -> dopo_scherzo
* [Gli occhiali li ha lasciati a casa anche ieri?] -> occhiali

=== dopo_scherzo ===
{riuscita: -> scherzo | -> scoperto}

=== vero ===
Ernesto: "Le galline. Boja. Io galline in piazza non ne ho mai portate."
Una pausa.
Ernesto: "Una volta. Ma era per farla vedere al dottore."
Ti guarda di sbieco.
Ernesto: "Grazie, neh. {lei:Lei ha|Tu hai} gli occhi buoni."
* [Quando vuole, le leggo io quello che serve.] -> offerta
* [Prego. Buona giornata.] -> gli_occhi_buoni

=== scherzo ===
Ernesto annuisce piano. Poi più forte.
Ernesto: "Obbligatoria. Eh. Finalmente uno che ragiona, in municipio."
Si gira verso la piazza.
Ernesto: "TÓNI! La grappa è obbligatoria!"
* [Era uno scherzo. Dice delle galline.] -> confessa_scherzo
* [(Taci e guarda cosa succede.)] -> la_grappa_obbligatoria

=== scoperto ===
Ernesto: "Mh. Il sindaco non scrive cose belle. Mai."
Si fa rosso sotto la barba.
Ernesto: "Lei mi prende in giro perché non... perché non ho gli occhiali."
-> occhiali

=== confessa_scherzo ===
Ernesto: "Le galline."
Lungo silenzio. Poi una risata secca, come un ramo che si spezza.
Ernesto: "Boja. Mi ha fregato. A settantaquattro anni, mi ha fregato."
Smette di ridere.
Ernesto: "Lei ha capito, neh. Che gli occhiali non c'entrano."
-> occhiali

=== occhiali ===
Ernesto resta zitto a lungo.
Ernesto: "Le lettere sono come le formiche. Le guardo e si muovono. Da bambino c'era la miniera, non la scuola. Poi ero caposquadra, e il caposquadra non chiede."
Guarda la bacheca.
Ernesto: "Legge l'Ines. Sessant'anni di occhiali rotti, neh. Gli occhiali più rotti della valle."
* [Non lo dico a nessuno.] -> gli_occhiali_rotti
* [Le insegno io. Una lettera al giorno.] -> offerta
* [Sarebbe un peccato se all'osteria lo sapessero. #prova intimidisci 60 #fattore +15 indizio patentino_con_la_croce: Hai visto il patentino firmato con la croce #fattore -20 fiducia >= 30: Si fida di te, lo prende come un tradimento] -> dopo_minaccia

=== dopo_minaccia ===
{riuscita: -> la_vergogna | -> il_sasso}

=== offerta ===
Ernesto: "Insegnarmi. A me."
Ti guarda come si guarda un larice storto.
Ernesto: "Alla mia età. Mi ridono dietro anche le capre."
* [Le capre non sanno leggere neanche loro. Una lettera al giorno, in cantina, dove non vede nessuno. #prova convinci 40 #fattore +20 segno ernesto_primo_bicchiere: Sa che sai tenere la bocca chiusa #fattore +15 stima >= 60: Ti stima molto #fattore -15 umore <= 40: È di cattivo umore] -> dopo_offerta
* [Ci pensi. L'offerta resta.] -> gli_occhiali_rotti

=== dopo_offerta ===
{riuscita: -> la_a_di_ernesto | -> gli_occhiali_rotti}

=== gli_occhi_buoni ===
Ernesto resta davanti alla bacheca ancora un po', come se il foglio potesse cambiare idea. #finale gli_occhi_buoni #stima +8 #indizio leggimi_la_bacheca@non_sa_leggere
-> END

=== la_grappa_obbligatoria ===
Tóni arriva, legge la bacheca piano, col dito, e guarda Ernesto. Ernesto guarda te. #finale la_grappa_obbligatoria #fatto giocatore mocked ernesto -22 ernesto toni #stima -8 #umore -10 #indizio giornale_al_contrario
-> END

=== gli_occhiali_rotti ===
Ernesto: "Mh. Allora siamo in due, a saperlo. Tre con l'Ines. Basta così, neh." #finale gli_occhiali_rotti #indizio confessato@non_sa_leggere #patto non_sa_leggere silenzio #fiducia +20
-> END

=== la_a_di_ernesto ===
Ernesto: "Una al giorno. In cantina. Se lo dice a qualcuno la butto nella botte, neh." #finale la_a_di_ernesto #indizio confessato@non_sa_leggere #patto non_sa_leggere silenzio #fiducia +20 #ricorda helped 10 #segno ernesto_impara #obiettivo imparare_a_leggere #dopo 10 umore +15
Ti dà la mano, una mano come un ceppo.
Ernesto: "Cominciamo dalla E. È la mia."
-> END

=== la_vergogna ===
Ernesto: "...Cosa vuole." #finale la_vergogna #indizio confessato@non_sa_leggere #patto non_sa_leggere ricatto #ricorda blackmailed -50 #paga 40 #stima -50 #umore -25
Non ti guarda. Conta le banconote dal portafoglio, una per una.
Ernesto: "Tenga. E lo dica pure, se vuole. Tanto."
-> END

=== il_sasso ===
Ernesto: "Lo dica pure. All'osteria. Che Ernesto non sa leggere. E poi guardi chi le apre ancora la porta, in questo paese." #finale il_sasso #indizio confessato@non_sa_leggere #fatto giocatore intimidated ernesto -30 ernesto ines #stima -18 #sospetto +10
Se ne va. Cammina più dritto del solito.
-> END

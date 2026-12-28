# scena: l_ultimo_esame
# abitante: ettore
# titolo: L'ultimo esame
# segreto: specializzazione
# comincia: riga
# riga: Dottore, una domanda sul suo diploma.
# quando: luogo ambulatorio
# quando: ora 7-20
# quando: indizio diploma_anno_sbagliato o indizio lettera_del_cugino

// Scena 19 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false

-> apre

=== apre ===
Ettore: "Il diploma. Doctor in Medicina et Chirurgia. Bello, vero? La cornice è di noce. Mi è costata più di..."
Si tocca il polso.
Ettore: "Ha sentito? Un'extrasistole. Vedremo. Vedremo."
* [Dove si è laureato?] -> dove
* [Sul diploma c'è scritto nato nel 1962. Lei ha cinquantasei anni. #serve indizio diploma_anno_sbagliato #spenta Ti serve aver guardato bene il diploma] -> confessa
* [Suo cugino rivuole indietro la laurea. #serve indizio lettera_del_cugino #spenta Ti serve aver letto la lettera del cugino] -> confessa

=== dove ===
Ettore: "A Pavia. Alma mater. Una città nebbiosa. Ci ho preso una bronchite cronica che ho ancora. Senta."
Tossisce, con competenza.
Ettore: "Perché me lo chiede?"
* [La zia diceva che lei era il miglior medico della valle. Volevo sapere dove si diventa così. #prova inganna 45 #fattore +20 sempre: È vanitoso #fattore -10 sospetto >= 30: Gli hai già fatto domande strane] -> dopo_vanita
* [Curiosità. Buona giornata, dottore.] -> finale_vedremo

=== dopo_vanita ===
{riuscita: -> vanita | -> finale_vedremo}

=== vanita ===
Ettore: "Il migliore della valle. Ah, Sua zia. Una donna con un fegato splendido."
Si gonfia.
Ettore: "Pavia, sì. Tutta. Tutta tranne... un esamino. Una formalità."
Si sgonfia.
Ettore: "Ho detto esamino?"
-> confessa

=== confessa ===
Ettore si siede e si misura la pressione da solo, per abitudine.
Ettore: "Centosessanta su cento. Lo sapevo."
Toglie il bracciale.
Ettore: "Anatomia patologica. L'ultimo esame. Mi sono presentato tre volte. La terza sono svenuto davanti al cadavere. Il cadavere stava meglio di me."
Guarda il diploma.
Ettore: "Mio cugino si chiama come me, Ettore Benvenuti, del Sessantadue. Fa il dermatologo a Novara. Io ho fatto questo. Trent'anni di visite. Nessuno è morto per colpa mia. Quasi nessuno."
Alle sue spalle la porta del ripostiglio è socchiusa. Dentro, nel buio, qualcosa di lungo e lucido.
* [Nessuno lo saprà.] -> cartella_chiusa
* [Dia l'ultimo esame. A Pavia si può ancora. #prova convinci 40 #fattore +20 fiducia >= 30: Si fida di te #fattore -20 sempre: Ha il terrore dei cadaveri] -> dopo_esame
* [Visite gratis. Per sempre. #prova intimidisci 55 #fattore +20 indizio lettera_del_cugino: Hai letto la lettera del cugino #fattore +10 sempre: È ipocondriaco e si spaventa facilmente] -> dopo_gratis
* [E quella cassa nel ripostiglio, dottore? #serve segreto bara >= 1 #spenta Ti serve aver visto cosa c'è nel ripostiglio] -> bara

=== dopo_esame ===
{riuscita: -> anatomia_patologica | -> cartella_chiusa}

=== dopo_gratis ===
{riuscita: -> visite_gratis | -> mors_tua}

=== bara ===
Ettore: "Quella? È un armadio per le lenzuola. Orizzontale."
Una pausa.
Ettore: "Va bene. È una bara. Di noce, come la cornice. Ci dormo, ogni tanto, per abituarmi. A una certa età bisogna prendere le misure."
Ride, sollevato, per la prima volta.
Ettore: "Almeno quella è mia."
-> le_misure

=== finale_vedremo ===
Ettore: "Vedremo. Vedremo." #finale vedremo #indizio dove_ti_sei_laureato@specializzazione #sospetto +10
Ti accompagna alla porta tenendosi il fegato.
-> END

=== cartella_chiusa ===
Ettore stacca il diploma dal muro, soffia via la polvere, e lo riappende un dito più in alto. #finale cartella_chiusa #indizio confessato@specializzazione #patto specializzazione silenzio #fiducia +25
Ettore: "Così non si legge la data. Grazie."
-> END

=== anatomia_patologica ===
Ettore: "L'ultimo esame. A cinquantasei anni. Con le extrasistoli." #finale anatomia_patologica #indizio confessato@specializzazione #patto specializzazione silenzio #fiducia +30 #umore +15 #segno ettore_studia #obiettivo studiare_esame
Si alza, guarda lo scheletro di plastica nell'angolo.
Ettore: "Mario, da stasera si studia."
-> END

=== visite_gratis ===
Ettore: "Gratis. Gratis et amore Dei. Senza l'amore, nel Suo caso." #finale visite_gratis #indizio confessato@specializzazione #patto specializzazione ricatto #ricorda blackmailed -50 #stima -40 #dà bende #dà arnica #segno visite_gratis
Apre l'armadietto e ti mette in mano le prime due cose che trova.
-> END

=== mors_tua ===
Ettore: "Lo dica. Così chiudono l'ambulatorio e io finalmente mi riposo. Mors tua, vita mea. O il contrario, non ricordo." #finale mors_tua #indizio confessato@specializzazione #ricorda intimidated -30 #stima -18 #umore -25
-> END

=== le_misure ===
Ettore: "Lei vivrà cent'anni. Salvo complicazioni. Le complicazioni sono sempre tante, ma cent'anni." #finale le_misure #indizio confessato@specializzazione #indizio confessato@bara #patto specializzazione silenzio #patto bara silenzio #fiducia +30
-> END

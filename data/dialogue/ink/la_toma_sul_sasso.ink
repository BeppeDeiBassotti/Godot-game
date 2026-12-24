# scena: la_toma_sul_sasso
# abitante: toni
# titolo: La toma sul sasso
# segreto: toma_per_il_lungo
# comincia: saluto
# quando: ora 17-21
# quando: luogo alpeggio o luogo baita_margaro o luogo bosco
# quando: stima >= 40 o indizio toma_sul_sasso

// Scena 20 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false

-> apre

=== apre ===
Tóni appoggia una fetta di toma su un sasso piatto, dove comincia il bosco. La sistema, la gira, la risistema. Bianchina guarda la toma con odio.
Tóni: "Mh. Tu. Zitto, che adesso viene il buio. Eh, Bianchina?"
* [Per chi è la toma?] -> chi
* [(Siediti accanto a lui, in silenzio.) #stima +5] -> zitto
* [La toma se la mangia Bill, Tóni. #serve indizio prende_la_toma o segreto toma_di_bill >= 2 #spenta Ti serve sapere chi si mangia la toma] -> da_bill

=== zitto ===
Resti lì, in silenzio. Il sole scende dietro le punte. Tóni non dice niente per molto tempo.
Tóni: "Bravo. Chi sa stare zitto sa ascoltare. Pochi, in paese."
-> luci

=== chi ===
Tóni: "Per le volpi."
Un grugnito.
Tóni: "Le volpi non mangiano la toma. Lo so."
Guarda il bosco.
Tóni: "È per quello lungo. Quello che cammina tra gli alberi, alto come una porta. Chi dà da mangiare al lupo non perde le pecore, diceva mio padre."
* [Il Lungo? L'hai visto?] -> luci
* [Sono storie, Tóni.] -> finale_storie

=== luci ===
Tóni: "Visto no. Le luci sì. Su per il sentiero della miniera, di notte. Una luce che sale piano piano, come uno che ha le ginocchia cattive."
Accarezza Bianchina.
Tóni: "Allora lascio la toma. La mattina non c'è più. Vuol dire che gradisce. E se gradisce, le capre stanno tranquille."
* [Stasera guardo con te.] -> una_sera_con_toni
* [Non dirò a nessuno della toma.] -> il_sasso
* [Quella luce non è il Lungo. È qualcuno del paese. #serve segreto miniera >= 1 #spenta Ti serve sapere chi sale di notte alla miniera] -> qualcuno

=== qualcuno ===
Tóni: "Qualcuno."
Ci pensa a lungo.
Tóni: "Mh. Allora anche la toma la mangia qualcuno."
Guarda la fetta sul sasso.
Tóni: "Chi?"
* [Non lo so.] -> finale_qualcuno
* [Bill. #serve indizio prende_la_toma o segreto toma_di_bill >= 2 #spenta Ti serve sapere chi si mangia la toma] -> da_bill

=== da_bill ===
Tóni: "Bill."
Silenzio lunghissimo. Bianchina bela.
Tóni: "Quel Bill. Quello che dorme sotto la tettoia."
Un grugnito.
Tóni: "Tre anni di toma. Stagionata. Al ladro."
* [Ha fame, Tóni. Non ha niente. #prova convinci 45 #fattore +20 fiducia >= 30: Si fida di te #fattore +15 sempre: Da giovane la fame l'ha fatta anche lui #fattore -15 legame bill <= -10: Bill non gli va giù] -> dopo_fame
* [Diglielo in faccia.] -> al_ladro

=== dopo_fame ===
{riuscita: -> mezza_fetta | -> al_ladro}

=== finale_storie ===
Tóni: "Storie. Mh. Anche il Natale è una storia, e intanto si mangia." #finale storie #indizio toma_sul_sasso #stima -5
Non ti guarda più.
-> END

=== una_sera_con_toni ===
Aspettate. Le stelle escono una alla volta. Del Lungo, niente. #finale una_sera_con_toni #indizio confessato@toma_per_il_lungo #indizio prende_la_toma #fiducia +20 #ricorda kept_company 8 #segno sera_con_toni
Molto dopo, dal sentiero della fermata, sale piano una figura storta con una giacca troppo grande. Prende la toma, dice "eh eh", e se ne va.
Tóni si è addormentato con la schiena contro Bianchina. In alto, sul sentiero della miniera, sale una luce.
-> END

=== il_sasso ===
Tóni: "Mh. Bravo. Neanche alle capre." #finale il_sasso #indizio confessato@toma_per_il_lungo #patto toma_per_il_lungo silenzio #fiducia +15
-> END

=== finale_qualcuno ===
Tóni riprende la toma dal sasso, le toglie un ago di pino, e se la mangia lui. #finale qualcuno #indizio confessato@toma_per_il_lungo #segno toni_guarda_il_sentiero #umore -10 #dopo 1 umore -15 bill #sospetto +10 ernesto
Tóni: "Il Lungo digiuna. Vediamo chi si lamenta."
-> END

=== mezza_fetta ===
Tóni: "Mh. Allora la lascio lo stesso. Ma più grossa." #finale mezza_fetta #indizio confessato@toma_per_il_lungo #fiducia +15 #legame toni bill +15 #dopo 1 fatto giocatore helped bill 10 bill #dopo 1 fatto toni gave bill 10 bill
Taglia un'altra fetta e la mette accanto alla prima.
Tóni: "Bianchina, da oggi diamo da mangiare a un cristiano. È peggio di un lupo, ma va be'."
-> END

=== al_ladro ===
Tóni si rimette in tasca il coltello e la toma, e guarda giù, verso la fermata. #finale al_ladro #indizio confessato@toma_per_il_lungo #stima +10 #stima -20 bill #dopo 1 svela toma_di_bill toni #dopo 1 legame toni bill -20 #dopo 1 fatto toni made_a_scene bill -15 toni bill don_livio rosa
Tóni: "Almeno tu dici le cose."
-> END

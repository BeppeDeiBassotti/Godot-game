# scena: teli_dell_altare
# abitante: don_livio
# titolo: I teli dell'altare
# segreto: miniera
# comincia: saluto
# priorità: 5
# quando: luogo chiesa
# quando: ora 22-4
# quando: segreto miniera >= 1 o indizio visto_in_sacrestia

// Scena 4 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false

-> apre

=== apre ===
In sacrestia la luce è bassa. Sul tavolo, tra i teli dell'altare, la bilancina per le ostie e un rotolo di bustine trasparenti. Don Livio ci si mette davanti a braccia larghe, come un portiere.
Don Livio: "Figliolo! Cioè... buonasera. Buonanotte. Che ore sono? Io stavo... pregando. Sì. Sui teli. Si prega anche sui teli."
* [Pregava sui teli?] -> teli
* [Scusi, ho visto la luce accesa. Vado.] -> pax_tecum
* [Quella è la roba di Ernesto, Don Livio. Quella della miniera. #serve segreto miniera >= 2 o indizio visto_in_sacrestia #spenta Ti serve aver visto la roba o sapere della miniera] -> la_roba

=== teli ===
Don Livio: "Sì. Cioè, no. Li piego. Li stiro. Con le mani. Deus in adiutorium meum intende..."
Un telo scivola. Sotto c'è un mucchietto di schegge bianche e lucide, e un cucchiaino da caffè.
Don Livio: "...Domine ad adiuvandum me festina. Soprattutto festina."
* [È zucchero?] -> zucchero
* [Cos'è?] -> la_roba
* [Non ho visto niente. Sono miope come una talpa. #prova inganna 45 #fattore +20 sempre: È in ansia e vuole crederci #fattore -20 sospetto >= 30: Ti tiene d'occhio] -> dopo_talpa

=== dopo_talpa ===
{riuscita: -> la_talpa | -> la_roba}

=== zucchero ===
Don Livio: "Zucchero. Sì. Zucchero filato. Per la sagra."
Una pausa.
Don Livio: "Non c'è nessuna sagra. Oh Dio. Mi scusi. Mea culpa, mea culpa, mea maxima culpa. Soprattutto maxima."
-> la_roba

=== la_roba ===
Don Livio: "Si sieda, figliolo. No, stia in piedi. No, si sieda."
Si siede lui.
Don Livio: "Il tetto pioveva dentro. Sull'altare, sull'ostia, sulla Santa Barbara. Ho scritto alla diocesi. Mi hanno mandato un santino. Un santino, per un tetto."
Guarda le bustine come si guarda un parente cattivo.
Don Livio: "Queste pagano le tegole. E la corda della campana. E la busta delle offerte, che è sempre piena, e tutti dicono, che miracolo. Il miracolo lo peso io, un grammo alla volta."
* [E non è peccato?] -> peccato
* [Chi altro c'è dentro? #indizio complici_miniera] -> chi
* [Lo devo dire all'appuntato.] -> appuntato

=== chi ===
Don Livio: "Chi? Nessuno. Io. Io e il Signore."
Una pausa.
Don Livio: "E il Signore ha le ginocchia cattive e una fascia tricolore. Oh Dio. Non ho detto niente. Mea culpa."
Poi, piano.
Don Livio: "La ricetta, però, l'ho scritta io. Insegnavo chimica, prima. Prima di tutto."
-> peccato

=== peccato ===
Don Livio: "È peccato? Sì. Tanto. Lo so che giù in pianura qualcuno ci muore. Lo so, figliolo, lo so tutte le notti. L'ho chiesto al Signore. Non ha risposto. Di solito vuol dire, fai tu."
Si stropiccia le mani.
Don Livio: "Lei cosa dice, figliolo? Lei che viene da fuori. Fuori, queste cose, come le chiamano?"
* [Le chiamano spaccio. Però il tetto è asciutto.] -> il_tetto_asciutto
* [Le chiamano 'fare un passo indietro'. Smetta, finché è in tempo. #prova convinci 35 #fattore +20 fiducia >= 30: Si fida di te #fattore +15 sempre: Di notte ha paura della campana #fattore -25 sempre: Non vuole lasciare soli gli altri due] -> dopo_smetta
* [Il silenzio costa, padre. Quanto c'è nella busta? #prova intimidisci 50 #fattore +20 indizio banconote_nella_busta: Hai visto quanti soldi ci sono nella busta #fattore +10 stato armato: Sei armato #fattore -15 non stato solo: C'è qualcuno in chiesa] -> dopo_minaccia

=== dopo_smetta ===
{riuscita: -> smetto | -> il_tetto_asciutto}

=== dopo_minaccia ===
{riuscita: -> la_busta_delle_offerte | -> vade_retro}

=== appuntato ===
Don Livio: "L'appuntato."
Sbianca.
Don Livio: "È un brav'uomo, l'appuntato. Tira su col naso. Lo sa che tira su col naso?"
Si riprende.
Don Livio: "Figliolo, se lo fa chiudono la scuola. La maestra se ne va. La busta resta vuota. E Bill... Bill resta senza di me."
Ti prende le mani.
Don Livio: "Mi lasci almeno una settimana. Per avvertire. Per sistemare le cose."
* [Una settimana.] -> una_settimana
* [Va bene. Non dirò niente.] -> il_tetto_asciutto
* [No. Domani mattina.] -> domani_mattina

=== pax_tecum ===
Don Livio: "Grazie, figliolo. Cioè, buonanotte. Pax tecum. Chiuda piano, che il portone cigola." #finale pax_tecum #segno luce_in_sacrestia #fiducia +3 #sospende miniera 3
-> END

=== la_talpa ===
Don Livio: "Miope! Che fortuna. Cioè, che sfortuna. Si faccia vedere da Ettore. No, da Ettore no." #finale la_talpa #indizio visto_in_sacrestia
Ti accompagna alla porta tenendoti il gomito, come si guida un cieco.
-> END

=== il_tetto_asciutto ===
Don Livio: "Asciutto. Sì. Asciutto è una bella parola. Quasi un sacramento." #finale il_tetto_asciutto #indizio confessato@miniera #patto miniera silenzio #fiducia +25 #segno sai_dei_tre
Ricopre la bilancina.
Don Livio: "Che resti tra noi, figliolo. Tra noi e i teli."
-> END

=== smetto ===
Don Livio: "Smettere." #finale smetto #indizio confessato@miniera #patto miniera silenzio #fiducia +30 #segno livio_smette #segno sai_dei_tre #sospende miniera 7 #dopo 1 legame don_livio ernesto -10 #dopo 2 legame don_livio aldo -20 #dopo 2 fatto don_livio made_a_scene aldo -10 aldo ernesto rosa
Guarda a lungo i teli.
Don Livio: "Sì. Domani lo dico a Ernesto. Al sindaco... al sindaco lo dico dopodomani. Ci vuole coraggio per il sindaco."
Sorride, sollevato e terrorizzato.
-> END

=== la_busta_delle_offerte ===
Don Livio: "Quanto... Ecco. Ecco qua. Cento. Duecento." #finale la_busta_delle_offerte #indizio confessato@miniera #paga 200 #patto miniera ricatto #ricorda blackmailed -50 #stima -50 #segno aldo_avvisato #segno ricatti_ai_tre #segno sai_dei_tre #sospetto +30 aldo #stima -20 aldo
Le mani gli tremano sulle banconote, tutte da venti, tutte nuove.
Don Livio: "Il Signore la perdoni. Io ci provo. Ci provo."
-> END

=== vade_retro ===
Don Livio: "No. No, figliolo. Vade retro. Cioè, vada via. Per favore." #finale vade_retro #indizio confessato@miniera #ricorda intimidated -30 #stima -18 #sospetto +25 #segno aldo_avvisato #segno ricatti_ai_tre #sospende miniera 5 #sospetto +20 aldo #sospetto +15 ernesto
Si mette davanti ai teli. Questa volta non trema.
-> END

=== una_settimana ===
Don Livio: "Grazie. Una settimana. Sette giorni. Anche il Signore ce ne ha messi sei, e il settimo ha riposato. Io non riposerò." #finale una_settimana #indizio confessato@miniera #segno livio_settimana #segno aldo_avvisato #segno sai_dei_tre #fiducia +5 #sospetto +15 #sospende miniera 7 #sospetto +15 aldo #sospetto +10 ernesto
Ti benedice di fretta, storto.
-> END

=== domani_mattina ===
Don Livio: "Domani." #finale domani_mattina #indizio confessato@miniera #stima -20 #segno aldo_avvisato #segno sai_dei_tre #sospende miniera 5 #sospetto +25 aldo #stima -20 aldo #sospetto +20 cuccurullo
Si inginocchia davanti ai teli, questa volta per davvero.
Don Livio: "Allora stanotte prego. Per tutti e tre. Anche per Lei."
-> END

# scena: il_laboratorio
# abitante: ernesto
# titolo: Il laboratorio
# segreto: miniera
# comincia: saluto
# priorità: 5
# quando: luogo miniera
# quando: ora 0-5
# quando: segreto miniera >= 2 o segno ernesto_primo_bicchiere o segno ernesto_impara o segno candidato_giro o segno livio_smette

// Scena 3 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
// Il laboratorio si vede solo da queste righe: il gioco non spiega mai come si fa.
VAR riuscita = false
VAR segno_candidato_giro = false
VAR lei = true

-> apre

=== apre ===
In fondo alla galleria bassa i teli di plastica fanno una stanza dentro la montagna. Bidoni, tubi, due fornelli da campo, un ventilatore che gira piano.
Ernesto ha una maschera antigas tirata sulla fronte, come un paio d'occhiali da sole. Su un vassoio di latta, qualcosa di bianco e lucido, a schegge, come ghiaccio sporco.
Ernesto: "Boja."
Non si gira subito.
Ernesto: "Lo sapevo che prima o poi. Lo sapevo. Cosa ci {lei:fa Lei|fai tu}, qui? A quest'ora la montagna è mia."
* [La seguivo. Volevo sapere dove va di notte.] -> seguito
* [Cos'è questa roba?] -> roba
* [So di Don Livio e del sindaco. So dove va a finire. #serve indizio complici_miniera o indizio visto_in_sacrestia o segno candidato_giro o segno sai_dei_tre #spenta Ti serve sapere chi altro c'è dentro] -> tutti_e_tre

=== seguito ===
Ernesto: "Seguiva. Me. Settantaquattro anni, e mi segue uno da dietro come un cane da tartufi."
Sputa per terra.
Ernesto: "E l'Ines crede che vada da un'altra. L'Ines."
Ride, ma senza allegria.
Ernesto: "Magari. Un'altra costa meno di questo."
-> roba

=== roba ===
Ernesto: "Non è talco, neh."
Batte un bidone con le nocche.
Ernesto: "Chi sa fare la grappa sa far bollire anche altro. La ricetta l'ha scritta uno che ha studiato. Io le carte non le leggo. Io la so dai colori e dagli odori."
Ernesto: "Come la grappa, neh. Solo che questa non si beve."
* [È droga. Fa morire la gente.] -> morire
* [Da solo?] -> da_solo

=== morire ===
Ernesto: "Giù in pianura. Gente che non conosco."
Si toglie la maschera e la guarda.
Ernesto: "La miniera ha fatto morire due amici miei, quassù. Gente che conoscevo. Nessuno è mai venuto a chiedere scusa."
Silenzio.
Ernesto: "Non dico che è giusto. Dico che la montagna me lo doveva."
-> perche

=== da_solo ===
Ernesto: "Da solo non si porta niente fino a Torino, neh."
Silenzio.
Ernesto: "Non le dico chi. Se lo sa, lo sa. Se non lo sa, non lo saprà da me."
* [So di Don Livio e del sindaco. #serve indizio complici_miniera o indizio visto_in_sacrestia o segno candidato_giro o segno sai_dei_tre #spenta Ti serve sapere chi altro c'è dentro] -> tutti_e_tre
* [Va bene. Non glielo chiedo più.] -> perche

=== tutti_e_tre ===
Ernesto: "Allora sa tutto. Io cucino, il prete pesa e insacchetta, il sindaco porta a Torino. Un trio da osteria."
Si siede su una cassa. Le ginocchia scrocchiano.
Ernesto: "Lo sa anche che con quei soldi c'è la scuola? Il tetto della chiesa? Lo stipendio della maestra? Lo sa che senza questa galleria il paese è una fermata della corriera e basta?"
-> perche

=== perche ===
Ernesto: "E le dico un'altra cosa. Sono vecchio, le ginocchia non tengono, e questa roba nei polmoni non fa bene neanche con la maschera. La galleria si muove, la sento la notte. Cric cric, come una casa vecchia."
Ti guarda dritto.
Ernesto: "Allora. Cosa fa, adesso?"
* [Niente. Non ho visto niente. Vado a casa.] -> la_montagna_e_sua
* [La aiuto. Mi dica cosa devo fare.] -> aiuto
* [Voglio una parte. O domani l'appuntato sa tutto. #prova intimidisci 30 #fattore +20 segreto miniera >= 3: Hai una prova #fattore +10 stato armato: Sei armato #fattore -20 segno ernesto_primo_bicchiere o segno ernesto_impara: Ti aveva già dato la sua fiducia #fattore -15 sempre: È stanco e non ha più paura] -> dopo_minaccia
* [È un reato. Lo dirò all'appuntato.] -> denuncia

=== dopo_minaccia ===
{riuscita: -> una_latta_di_soldi | -> sfida}

=== aiuto ===
{segno_candidato_giro: -> aiuto_accettato}
Ernesto: "Aiutare."
Ti misura con gli occhi, come un tronco da spaccare.
Ernesto: "Si mette la maschera. Non tocca niente che non le dico io. Il sacco giù fino in cantina lo porta lei. Pesa. E se la beccano, non mi conosce."
* [(Metti la maschera.) Va bene. Andiamo.] -> il_quarto
* [No. Questo no.] -> la_montagna_e_sua

=== aiuto_accettato ===
Ernesto: "Il sindaco me l'aveva detto. Che c'era uno che voleva portare pesi e stare zitto."
Ti lancia una maschera.
Ernesto: "Eccoli, i pesi."
-> il_quarto

=== sfida ===
Ernesto: "Una parte. Boja. Sente la montagna? Cric. Cric."
Si alza, si rimette la maschera.
Ernesto: "Vada pure dall'appuntato. Gli dica che un vecchio fa bollire le pentole in miniera. Poi gli dica chi paga lo stipendio alla maestra. Vediamo chi sta peggio, domani."
-> cric_cric

=== denuncia ===
Ernesto: "Dall'appuntato."
Annuisce piano.
Ernesto: "Va bene. Le leggi sono le leggi."
Spegne i fornelli, uno, due.
Ernesto: "Solo una cosa. Nel pollaio, sotto la terza cassetta, c'è una latta. È per l'Ines e il bambino. Quella, dopo, la lasci a loro."
* [Ci penserò.] -> la_latta_nel_pollaio
* [...No. Non dirò niente.] -> la_montagna_e_sua

=== la_montagna_e_sua ===
Ernesto: "Mh. Allora ci siamo capiti. Di notte qui non c'è nessuno. Neanche {lei:Lei|tu}." #finale la_montagna_e_sua #indizio confessato@miniera #patto miniera silenzio #fiducia +30
Ti giri per uscire.
Ernesto: "Grazie, neh. Non lo dico mai."
-> END

=== il_quarto ===
Il sacco è pesante. Fuori la notte è blu e l'aria sa di pino, dopo la puzza della galleria. Ernesto cammina davanti, la lanterna bassa. #finale il_quarto #indizio confessato@miniera #patto miniera silenzio #fiducia +40 #segno quarto_del_giro #segno sai_dei_tre #segno aldo_avvisato #dà sacco_miniera #stima +10 don_livio #sospetto +10 aldo
Ernesto: "Il pacco va giù in cantina, poi al prete. Da oggi lo porti giù tu. Gli altri due li avverto io. Il prete sarà contento. Il sindaco no."
-> END

=== una_latta_di_soldi ===
Ernesto: "Una parte." #finale una_latta_di_soldi #indizio confessato@miniera #paga 300 #patto miniera ricatto #ricorda blackmailed -60 #stima -60 #segno aldo_avvisato #segno ricatti_ai_tre #sospetto +30 aldo #stima -25 aldo #sospetto +20 don_livio
Lunghissimo silenzio.
Ernesto: "La latta nel pollaio. Ne prenda metà. Il resto è dell'Ines."
Non ti guarda più.
Ernesto: "E non torni qui. Mai più."
-> END

=== cric_cric ===
Ernesto passa accanto senza toccarti. All'uscita della galleria si ferma un attimo, come se ascoltasse la montagna. #finale cric_cric #indizio confessato@miniera #ricorda intimidated -35 #stima -28 #segno aldo_avvisato #segno ricatti_ai_tre #sospende miniera 4 #sospetto +20 aldo #sospetto +20 don_livio
-> END

=== la_latta_nel_pollaio ===
Ernesto riaccende la lanterna e scende piano, un gradino di roccia alla volta. Dietro di lui la galleria è buia. #finale la_latta_nel_pollaio #indizio confessato@miniera #indizio latta_nel_pollaio #stima -10 #umore -25 #segno aldo_avvisato #sospende miniera 3 #sospetto +25 aldo #sospetto +15 don_livio
-> END

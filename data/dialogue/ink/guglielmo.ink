# scena: guglielmo
# abitante: aldo
# titolo: Guglielmo
# segreto: figlio_del_sindaco
# comincia: incontro
# con: bill
# quando: luogo piazzetta
# quando: ora 7-20

// Scena 9 di docs/storia/scene.md, approvata dall'utente il 06/12/2026 e di nuovo il 24/12/2026.
VAR riuscita = false

-> apre

=== apre ===
Aldo: "Lei. Sì, Lei. In qualità di sindaco Le affido un incarico. Primo, quel signore là. Secondo, lo accompagni fuori dalla piazza. Terzo, venti euro, da parte del Comune."
Non guarda Bill. Guarda dappertutto tranne Bill.
* [Perché non lo manda via lei?] -> perche
* [Venti euro? Va bene. #paga 20] -> panchina
* [Perché non lo chiama per nome? Guglielmo. #serve segreto figlio_del_sindaco >= 1 #spenta Ti serve sapere chi è Bill] -> nome

=== perche ===
Aldo: "Perché il sindaco non tratta con... i vagabondi. È una questione di decoro. Di protocollo."
Bill alza una lattina.
Bill: "Ehi, capo! Ciao papà! Eh eh. Ciao papà!"
Aldo: "Vede? Delira. Chiama papà tutti."
* [Va bene, ci parlo io. #paga 20] -> panchina
* [Mi pare che chiami papà solo lei. #indizio papa_da_ubriaco@figlio_del_sindaco] -> nome

=== panchina ===
Bill ti guarda arrivare. Ha gli occhi lucidi e una lattina in mano.
Bill: "Capo. Capo, capo. Ti manda lui, eh? Venti euro? Eh eh. A me non ne dà neanche uno. Neanche uno, capo."
* [(Dagli i venti euro di Aldo.) Tieni. Spostati un po', dai.] -> venti_euro
* [Alzati e sparisci. Ordine del sindaco. #prova intimidisci 50 #fattore +15 stato armato: Sei armato #fattore -20 sempre: È ubriaco e non ha paura di niente #fattore -15 presente don_livio: C'è Don Livio in piazza] -> dopo_ordine
* [Chi è lui, per te?] -> scenata

=== dopo_ordine ===
{riuscita: -> via_dalla_piazza | -> scenata}

=== scenata ===
Bill barcolla, poi grida verso il municipio.
Bill: "Chi è? Chi è, capo? È quello che mi ha messo la valigia sul pianerottolo! Dieci anni fa! E adesso manda uno a darmi venti euro! Venti euro, papà!" #indizio papa_da_ubriaco@figlio_del_sindaco
Da qualche parte una tenda si chiude. Aldo è rimasto in piazza, fermo, con la fascia in mano.
* [Andiamo a parlarci. Insieme.] -> nome
* [Lascia stare. Ti offro un panino da Rosa. #serve soldi >= 5 #spenta Ti servono 5 euro] -> un_panino

=== nome ===
Aldo impallidisce sotto l'abbronzatura da cerimonia.
Aldo: "Non c'è nessun Guglielmo agli atti."
Una pausa.
Aldo: "Agli atti, no."
Si toglie la fascia, la piega in quattro.
Aldo: "Dieci anni fa. Primo, ha preso i soldi del Comune dal cassetto. Secondo, li ha spesi in quella roba. Terzo, io l'ho messo fuori. Un padre fa quello che deve. Un sindaco, anche di più."
* [Vada lì. Due minuti. Senza fascia. #prova convinci 35 #fattore +20 stima >= 60: Ti stima molto #fattore +15 segno aldo_sa_della_nipote: Sa di avere una nipote #fattore -25 presente rosa o presente pina o presente gigi o presente ernesto o presente toni: C'è gente in piazza che guarda] -> dopo_vada
* [Non dirò niente a nessuno. #patto figlio_del_sindaco silenzio #fiducia +20] -> agli_atti_no

=== dopo_vada ===
{riuscita: -> incontro}
Aldo guarda i tre passi di piazza come si guarda un fiume in piena. #sospetto +15
-> agli_atti_no

=== incontro ===
Aldo attraversa la piazza. Si ferma a tre passi da Bill, come davanti a una bandiera.
Aldo: "Guglielmo."
Bill: "...Papà."
Silenzio lungo. Bill nasconde la lattina dietro la schiena, come un bambino.
Aldo: "Hai mangiato?"
Bill: "No."
Aldo: "Mh. Da Rosa. Mettilo sul conto del Comune."
Si gira per andare, poi si ferma.
Aldo: "Il conto del Comune non esiste. Lo pago io."
-> il_conto_del_comune

=== venti_euro ===
Bill prende i soldi, ride, e si sposta di tre metri. Aldo annuisce lo stesso, senza guardare. #finale venti_euro #paga -20 #stima +10 bill #stima +5
-> END

=== via_dalla_piazza ===
Bill se ne va verso la fermata, a testa bassa. Aldo rientra in municipio senza dire grazie. #finale via_dalla_piazza #fatto giocatore in_the_way bill -25 bill presenti #stima -10 bill #stima +5
-> END

=== un_panino ===
Bill: "Un panino. Eh eh. Un panino, capo. Sei il primo, quest'anno." #finale un_panino #paga -5 #stima +15 bill #stima -10 #svela figlio_del_sindaco presenti
-> END

=== agli_atti_no ===
Aldo: "Le chiedo di dimenticare questa conversazione. Come si dimentica una pratica in un cassetto." #finale agli_atti_no #indizio confessato@figlio_del_sindaco
-> END

=== il_conto_del_comune ===
Bill resta seduto a guardare la schiena di suo padre che attraversa la piazza. Poi guarda te. #finale il_conto_del_comune #indizio confessato@figlio_del_sindaco #legame aldo bill +25 #fatto aldo talked_after_years bill 15 presenti rosa #stima +15 #stima +15 bill #segno bill_ti_chiama_per_nome
Bill: "Capo. Ha detto Guglielmo. L'hai sentito? Eh. L'ha detto."
-> END

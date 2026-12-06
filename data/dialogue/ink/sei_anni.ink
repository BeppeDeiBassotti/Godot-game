# scena: sei_anni
# abitante: bill
# titolo: Sei anni
# segreto: lattina
# comincia: saluto
# quando: luogo riparo_bill o luogo fermata
# quando: ora 7-23
# quando: indizio lattina_alla_fermata o indizio disegni_di_bill o stima >= 30

// Scena 22 di docs/storia/scene.md ("Sei anni"), approvata dall'utente il 06/12/2026.
// Come si scrive una scena in Ink per Pianvecchio: docs/sistemi/dialoghi.md, "Scene in Ink".
//
// Le variabili qui sotto nel gioco le riempie la simulazione (quanto Bill ti stima,
// quanti soldi hai, quali indizi hai trovato...). In Inky valgono i numeri scritti qui:
// cambiali per provare le altre strade.
VAR stima = 30
VAR soldi = 20
VAR indizio_disegni_di_bill = false
VAR indizio_lattina_alla_fermata = false
VAR segreto_figlio_del_sindaco = 0

-> apre

=== apre ===
Sotto la tettoia Bill conta monetine su un cartone e le divide in mucchietti: cinquanta centesimi, venti, dieci. Accanto c'è una lattina di pelati senza etichetta, aperta.
Bill: "Capo! Capo, capo. Hai un euro? Un euro. Non per la roba, eh. Eh eh. Stavolta no. Stavolta no."
* [(Dagli un euro.) Tieni. Per cosa è? #paga -1 #stima +5] -> bambola
* [Per cosa, allora?] -> bambola
* [È per tua figlia, vero? Ho visto i disegni. #serve indizio disegni_di_bill o indizio lattina_alla_fermata #spenta Ti serve aver visto i disegni o la lattina] -> sofia

=== bambola ===
Bill: "Per una cosa. Un compleanno. Non il mio. Il mio è passato, nessuno l'ha visto passare. Eh eh."
Mette le monete nella lattina e la scuote: suona piena.
Bill: "Trentasette euro e venti. Ne servono cinquanta. Per una bambola. Quella che parla. Dice 'mamma'. Non dice 'papà', capo, ma va bene uguale."
* [Per chi è la bambola?] -> sofia
* [Te ne mancano tredici? Eccoli. #serve soldi >= 13 #spenta Ti servono 13 euro] -> la_bambola_che_parla
* [Buona fortuna, Bill.] -> trentotto_e_venti

=== sofia ===
Le mani si fermano.
Bill: "Sofia. Sei anni. Sei anni il dodici. A Torino, in affido, da una signora brava. Brava, brava."
Dal giubbotto tira fuori un foglio piegato: un sole, una casa, una bambina con le trecce.
Bill: "Questo l'ha fatto lei. Io gliene mando uno a settimana, dei miei. Disegno male, capo. Lei disegna meglio. Ha preso dalla mamma."
Ripiega il foglio.
Bill: "Il Don lo sa. Il Don mi dà i francobolli."
// Qui un domani potrebbe parlare la voce libera (LLM locale): una battuta col tag
// "#libero sofia" lascia a Bill la parola su Sofia, poi la scena riprende da sola.
// Finché la voce libera non c'è, il tag non fa niente e valgono le righe scritte.
* [Ti do una mano con la bambola. #serve soldi >= 13 #spenta Ti servono 13 euro] -> la_bambola_che_parla
* [Non lo dico a nessuno.] -> finale_sofia
* [E tuo padre lo sa, di Sofia? #serve segreto figlio_del_sindaco >= 2 #spenta Ti serve sapere chi è il padre di Bill] -> nonno

=== nonno ===
Bill: "Mio padre."
Guarda il municipio, in fondo alla piazza.
Bill: "Mio padre ha una nipote e non lo sa. Ha una fascia tricolore, e non lo sa. Eh eh."
La risatina non viene.
Bill: "Diglielo tu, capo. No. Non dirglielo. Sì. No."
* [Glielo dico io.] -> finale_nonno
* [Non tocca a me.] -> finale_sofia

=== la_bambola_che_parla ===
Bill: "Cinquanta. Cinquanta, capo!" #finale la_bambola_che_parla #paga -13 #stima +30 #segno bill_ti_chiama_per_nome #indizio confessato@lattina #ricorda helped 6
Ti abbraccia. Puzza di fermata e di formaggio.
Bill: "Il dodici. Arriva il dodici. Grazie, grazie."
-> END

=== trentotto_e_venti ===
Bill torna a contare le monetine, un mucchietto alla volta. #finale trentotto_e_venti #indizio lattina_alla_fermata
-> END

=== finale_sofia ===
Bill rimette il foglio nel giubbotto, vicino al cuore. #finale sofia #indizio confessato@lattina #patto lattina silenzio #fiducia +25 #segno bill_ti_chiama_per_nome
-> END

=== finale_nonno ===
Bill annuisce tre volte, poi guarda di nuovo il municipio. #finale nonno #indizio confessato@lattina #fiducia +20 #umore -10 #segno sai_della_nipote_di_aldo
-> END

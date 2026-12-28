# Le scene scritte a mano (0.9 "Parole")

> **Stato: APPROVATA dall'utente il 06/12/2026** ("ok tutto"), scritta lo stesso giorno (scheda 19, passo P6). Regola del piano: *scrittura prima, dati dopo*: da qui le scene si possono portare nei dati (`tools/scene/<abitante>.gd`) appena le scene sono collegate al gioco (passo P4). Cambiare una scena = cambiare prima questo file.

Cosa c'è: **22 scene**, tre per **Don Livio**, **Aldo** ed **Ernesto** (i tre della miniera) e una per ognuno degli altri tredici abitanti. Ognuna parte da un segreto della storia (`docs/storia/segreti.md`) o da un momento della vita del paese, ha almeno due momenti di scelta e almeno due finali, e ogni finale lascia qualcosa che resta nel paese.

> ⚠️ **Le scene della miniera (3, 4, 7) seguono la storia nuova** chiesta dall'utente il 06/12: niente cristalli di contrabbando, nella miniera c'è un **laboratorio di metanfetamina**. Ernesto cucina di notte (la ricetta la sa dai colori e dagli odori, perché non sa leggere), Don Livio, cioè Lino, ex professore di chimica, ha scritto la ricetta e pesa e insacchetta in sacrestia, Aldo porta le bustine a Torino con la Panda del Comune. È la proposta della PR #202 (thread "Riscrivere la storia della miniera"), **in attesa del sì dell'utente**: se cambia, queste tre scene si riallineano. Toccano la miniera anche, con una riga sola, le scene 10 (Ines), 11 (Michele), 20 (Tóni) e 22 (Bill). Il laboratorio vero nel gioco si fa più avanti: qui lo si vede solo nelle righe di scena, e non si spiega mai come si fa la droga.

Le domande della scheda 19 sono rimaste senza risposta, quindi valgono le proposte:

- **22 scene** (3 + 3 + 3 + 13).
- **Le righe che non puoi ancora scegliere si vedono spente con il motivo**, come in Baldur's Gate 3: capisci che c'era un'altra strada e cosa ti serviva.
- **Scene con due abitanti già nella 0.9**: due scene (Aldo e Bill in piazza, Gigi e la Pina al negozio) hanno un secondo abitante che parla e tu ti metti in mezzo.

## Come si legge

| Segno | Vuol dire |
| --- | --- |
| **ERNESTO:** "…" | Una battuta dell'abitante. `<<Lei\|tu>>` = la prima se ti dà del Lei, la seconda se ti dà del tu |
| *Corsivo* | Una riga di scena (il narratore): cosa si vede, non cosa si dice |
| ▸ "…" | Una riga del giocatore, sempre disponibile |
| 🎲 **Convinci 45%** "…" | Una riga con la prova: la percentuale di partenza, poi i fattori che la alzano o la abbassano (sono quelli che il giocatore legge sotto la riga). Decide la soglia del giorno, niente dadi |
| 🔒 "…" *(spenta: "motivo")* | Una riga che si vede ma non si può scegliere finché non hai la cosa che serve. Il motivo tra virgolette è quello scritto a schermo |
| → **nome** | Dove porta la riga |
| 🏁 **Finale "nome"** | Una fine della scena, con **Cosa resta** nel paese |

Quando una scena **comincia**:
- **al saluto**: quando gli parli e le condizioni ci sono, al posto del saluto parte la scena;
- **con una riga**: compare una riga in più nel menu, e la scena parte solo se la scegli;
- **incontro**: è lui che ti viene incontro, come quando ha qualcosa da dirti.

Ogni scena si vive **una volta sola** per partita. Se te ne vai a metà (chiudi la finestra), conta come il finale "te ne vai", che ogni scena ha.

Le parole tecniche tra `apici` (nomi dei segreti, degli indizi, dei segni tra una scena e l'altra) servono a chi poi scrive i dati: si possono saltare.

## Le scene in breve

| # | Abitante | Titolo | Segreto | Quando | Finali |
| ---: | --- | --- | --- | --- | ---: |
| 1 | Ernesto | Il primo bicchiere | La grappa (E2) | Ti stima, di sera, a casa sua | 7 |
| 2 | Ernesto | La bacheca | Non sa leggere (E3) | Ti ha già chiesto di leggergli la bacheca | 6 |
| 3 | Ernesto | Il laboratorio | La miniera (E1) | Di notte nella miniera, quando sai abbastanza | 5 |
| 4 | Don Livio | I teli dell'altare | La miniera, in sacrestia (L1) | Di notte in chiesa, quando sospetti | 8 |
| 5 | Don Livio | Lino | Il gemello (L2) | Hai trovato la lettera da Buenos Aires | 5 |
| 6 | Don Livio | Una lettera da consegnare | Le lettere alla Pina (L3) | Ti stima e hai visto le lettere o il rossore | 4 |
| 7 | Aldo | Il quarto uomo | La miniera, il giro (A1) | Sai della miniera, in municipio | 8 |
| 8 | Aldo | Cittadino onorario | Il comune cancellato (A2) | Hai la lettera della Provincia | 4 |
| 9 | Aldo (e Bill) | Guglielmo | Il figlio del sindaco (B1) | Bill sulla panchina davanti al municipio | 5 |
| 10 | Ines | Il ponte | L'amante che non c'è (I1) | Ti conosce e ti chiede di suo marito | 5 |
| 11 | Michele | La poesia | Le poesie (Mi2) | Ti stima molto | 5 |
| 12 | Nino | L'appuntato è il mio papà | Il papà carabiniere (N1) | Ti conosce, in piazza | 6 |
| 13 | Gigi (e la Pina) | La busta del mese | Il padre di Nino (G1) | Il primo del mese, Rosa nei paraggi | 7 |
| 14 | Rosa | Il mare | La malattia (R2) | Osteria chiusa, sa che sai | 4 |
| 15 | La Pina | Il quaderno | Il quaderno doppio (P1) | Le devi dei soldi | 5 |
| 16 | Giulia | La bicicletta | Viale Monza (Gi3) | Di notte in piazza, dopo il ritaglio | 5 |
| 17 | Ottavio | Ginevra dice di no | Le lettere di Tóni (O2) | Hai trovato il sacco nel fienile | 4 |
| 18 | Chiara | La posta di oggi | Il trasferimento (Ch1) | Hai la lettera del Provveditorato | 4 |
| 19 | Ettore | L'ultimo esame | Il diploma (Et1) | Hai visto il diploma o la lettera del cugino | 6 |
| 20 | Tóni | La toma sul sasso | La toma per il Lungo (T2) | Al tramonto, ti stima | 6 |
| 21 | Cuccurullo | Mammà | Bergamo (C3) | Hai sentito la telefonata | 6 |
| 22 | Bill | Sei anni | La lattina (B2) | Hai visto la lattina o i disegni | 4 |

---

# Ernesto

Frasi corte, "neh", "boja", "cerea", il legno e la roccia per dire tutto. Dà del Lei e lo pretende; passa al tu solo con chi si è guadagnato la sua fiducia. Le tre scene vanno in ordine di peso: la grappa (piccola), la lettura (umana), il laboratorio nella miniera (tutto).

## 1. Il primo bicchiere

`primo_bicchiere` · segreto `grappa_ernesto` (E2)

**Quando:** a casa di Ernesto, di sera (18–22), se ti stima almeno un po' (stima 35). **Come comincia:** al saluto.

**apre**
ERNESTO: "Mh. <<Lei|Tu>> che giri tanto. <<Venga|Vieni>> giù in cantina un momento. C'è una cosa che si beve e non si compra."
- ▸ "Volentieri." → **cantina**
- ▸ "Un'altra volta, grazie." → 🏁 **Un'altra volta**
- 🔒 "Quella del suo amico di Biella?" *(spenta: "Ti serve aver sentito parlare della grappa")* → **biella**

**biella**
ERNESTO: "Biella. Sì. Un amico. Ha un nome, l'amico, ma non glielo dico." *Si gratta la barba.* "<<Venga|Vieni>> giù, va'."
→ **cantina** (il sospetto di Ernesto sale di poco: sa che ne hai sentito parlare)

**cantina**
*La cantina sa di vinaccia e di fumo. Dietro la botte, sotto un telo, qualcosa di rame è ancora tiepido.*
ERNESTO: "Questa è grappa. Quella vera. Non quella della valle, che sa di farmacia. <<Beva|Bevi>>. Piano, neh."
- ▸ *(Bevi.)* "Boja, che roba." → **assaggio**
- ▸ "Cosa c'è sotto quel telo?" → **telo**
- ▸ "Non bevo, grazie." → **astemio**

**astemio**
ERNESTO: "Non beve. Mh. Uno che non beve o è malato o fa il carabiniere." *Ti guarda dalla testa ai piedi.* "Malato non sembra."
- 🎲 **Convinci 50%** "Non sono un carabiniere. Bevo l'acqua, tutto qui." · +20 *Si fida di te* · −15 *Ti ha visto parlare con l'appuntato* → **ammette** / se non riesce → 🏁 **L'acqua della fontana**
- ▸ "Va bene, un goccio." → **assaggio**

**assaggio**
ERNESTO: "Eh. Lo dicono tutti, la prima volta. La seconda stanno zitti, che parla lei." *Riempie di nuovo.* "All'osteria la versa il Gigi, senza etichetta. Chi la beve sa. Chi non sa, beve lo stesso."
- ▸ "La fa lei, vero?" → **ammette**
- 🎲 **Convinci 45%** "Me ne venderebbe qualche bottiglia?" · +20 *Ti stima molto* · +10 *Hai almeno trenta euro* · −20 *C'è l'Ines che sente* → 🏁 **Sottobanco** / se non riesce → 🏁 **Un bicchiere e basta**
- ▸ "Grazie del bicchiere. Vado." → 🏁 **Un bicchiere e basta**

**telo**
ERNESTO: "Sotto il telo c'è il telo. E sotto ancora, quello che non <<la|ti>> riguarda." *Silenzio lungo.* "...Va bene. È un alambicco. Tanto lo sapeva già, me lo dice la faccia."
→ **ammette**

**ammette**
ERNESTO: "La faccio io. Dal Settanta. Mio padre la faceva prima di me, e suo padre prima ancora. Non c'è legge che tenga contro il nonno." *Abbassa la voce.* "La Provincia dice che ci vuole il permesso. Io dico che ci vuole l'uva."
- ▸ "Con me è al sicuro." → 🏁 **Il primo bicchiere**
- ▸ "Il Gigi la vende a quanto?" → **prezzo**
- 🎲 **Intimidisci 35%** "E se lo venisse a sapere l'appuntato?" · +20 *Hai visto l'alambicco* · −15 *È orgoglioso* (sempre) · −15 *Ti stima: non se lo aspetta e si offende* → 🏁 **Il conto** / se non riesce → 🏁 **Fuori di casa mia**

**prezzo**
ERNESTO: "Dodici euro la bottiglia, al Gigi. Ma il Gigi è di famiglia. Ai forestieri quindici." *Una specie di sorriso.* "Ai carabinieri, gratis. Così stanno zitti."
- ▸ "Ne prendo due." *(serve: trenta euro)* → 🏁 **Sottobanco**
- ▸ "Con me è al sicuro. Non serve vendermela." → 🏁 **Il primo bicchiere**

🏁 **Il primo bicchiere**
ERNESTO: "Bene. <<Lei|Tu>> è uno a posto, neh. Il primo bicchiere lo offro io. Anche gli altri, se tiene la bocca chiusa."
*Cosa resta:* sai il segreto (`grappa_ernesto`, grado "lo so"); patto di silenzio; fiducia +15; segno `ernesto_primo_bicchiere` (rende più vicina la scena 3).

🏁 **Sottobanco**
ERNESTO: "Trenta. Le bottiglie le porti sotto la giacca, che la Pina vede tutto."
*Cosa resta:* −30 euro, due bottiglie di grappa senza etichetta (oggetto nuovo, se non c'è); sai il segreto; Ernesto ricorda un affare fatto bene (stima +5).

🏁 **Un bicchiere e basta**
ERNESTO: "Mh. Certe cose non si vendono al primo che passa. Ci vuole tempo, come per il legno stagionato."
*Cosa resta:* l'indizio "la cantina sa di vinaccia" (sospetto sulla grappa); stima +5.

🏁 **L'acqua della fontana**
ERNESTO: "Allora <<beva|bevi>> l'acqua della fontana. È gratis e non parla." *Ti accompagna su per le scale. Il telo resta dov'è.*
*Cosa resta:* sospetto di Ernesto +10; l'indizio della cantina.

🏁 **Un'altra volta**
ERNESTO: "Mh. Come vuole. Il bicchiere non scappa. Io sì, alla mia età."
*Cosa resta:* stima −3 (piccolo dispiacere). La scena è vissuta: non tornerà.

🏁 **Il conto**
ERNESTO: "...Cosa vuole. Una bottiglia al mese? Gliela porto. Ma da oggi per me <<Lei|tu>> è un forestiero. Per sempre, neh."
*Cosa resta:* patto di ricatto (una bottiglia al mese); ricordo "mi ha ricattato" (pesantissimo); stima −40; Ernesto ne parla con Tóni e Gigi (voce su di te).

🏁 **Fuori di casa mia**
ERNESTO: "Fuori. Fuori di casa mia. Il ricatto si fa in città. Qui si fa la legna."
*Cosa resta:* ricordo "mi ha minacciato" (forte); stima −25; sospetto +20; Ernesto mette in guardia Ines e Tóni (intenzione: sparlare di te).

## 2. La bacheca

`la_bacheca` · segreto `non_sa_leggere` (E3)

**Quando:** in piazza, di giorno, se Ernesto ti ha già chiesto almeno una volta di leggergli la bacheca (indizio `leggimi_la_bacheca`) o se l'hai visto col giornale al contrario. **Come comincia:** incontro: ti viene incontro davanti alla bacheca delle ordinanze.

**apre**
*Ernesto è davanti alla bacheca con gli occhi stretti. Ha un foglio nuovo appeso, col timbro del Comune.*
ERNESTO: "<<Lei|Tu>>. <<Venga|Vieni>> qui. Ho lasciato gli occhiali a casa. Di nuovo. Cosa c'è scritto, su quel foglio lì? Che il sindaco ne inventa una al giorno."
- ▸ *(Leggi davvero.)* "Ordinanza: vietato tenere galline in piazza dopo le venti." → **vero**
- 🎲 **Inganna 55%** *(Inventa.)* "Dice che da domani la grappa fatta in casa è obbligatoria." · +15 *È di buon umore* · −25 *Sa che a volte racconti frottole* · −10 *C'è qualcun altro alla bacheca* → **scherzo** / se non riesce → **scoperto**
- ▸ "Gli occhiali li ha anche ieri, a casa?" → **occhiali**

**vero**
ERNESTO: "Le galline. Boja. Io galline in piazza non ne ho mai portate." *Pausa.* "Una volta. Ma era per farla vedere al dottore." *Ti guarda di sbieco.* "Grazie, neh. <<Lei|Tu>> ha gli occhi buoni."
- ▸ "Quando vuole, le leggo io quello che serve." → **offerta**
- ▸ "Prego. Buona giornata." → 🏁 **Gli occhi buoni**

**scherzo**
*Ernesto annuisce piano. Poi più forte.*
ERNESTO: "Obbligatoria. Eh. Finalmente uno che ragiona, in municipio." *Si gira verso la piazza.* "TÓNI! La grappa è obbligatoria!"
- ▸ "Era uno scherzo. Dice delle galline." → **confessa_scherzo**
- ▸ *(Taci e guarda cosa succede.)* → 🏁 **La grappa obbligatoria**

**scoperto**
ERNESTO: "Mh. Il sindaco non scrive cose belle. Mai." *Si fa rosso sotto la barba.* "Lei mi prende in giro perché non... perché non ho gli occhiali."
→ **occhiali**

**confessa_scherzo**
ERNESTO: "Le galline." *Lungo silenzio. Poi una risata secca, come un ramo che si spezza.* "Boja. Mi ha fregato. A settantaquattro anni, mi ha fregato." *Smette di ridere.* "Lei ha capito, neh. Che gli occhiali non c'entrano."
→ **occhiali**

**occhiali**
ERNESTO: *(a lungo zitto)* "Le lettere sono come le formiche. Le guardo e si muovono. Da bambino c'era la miniera, non la scuola. Poi ero caposquadra, e il caposquadra non chiede." *Guarda la bacheca.* "Legge l'Ines. Sessant'anni di occhiali rotti, neh. Gli occhiali più rotti della valle."
- ▸ "Non lo dico a nessuno." → 🏁 **Gli occhiali rotti**
- ▸ "Le insegno io. Una lettera al giorno." → **offerta**
- 🎲 **Intimidisci 60%** "Sarebbe un peccato se all'osteria lo sapessero." · +15 *Hai visto il patentino firmato con la croce* · −20 *Si fida di te: lo prende come un tradimento* → 🏁 **La vergogna** / se non riesce → 🏁 **Il sasso**

**offerta**
ERNESTO: "Insegnarmi. A me." *Ti guarda come si guarda un larice storto.* "Alla mia età. Mi ridono dietro anche le capre."
- 🎲 **Convinci 40%** "Le capre non sanno leggere neanche loro. Una lettera al giorno, in cantina, dove non vede nessuno." · +20 *Hai promesso il silenzio (scena 1)* · +15 *Ti stima molto* · −15 *È di cattivo umore* → 🏁 **La A di Ernesto** / se non riesce → 🏁 **Gli occhiali rotti**
- ▸ "Ci pensi. L'offerta resta." → 🏁 **Gli occhiali rotti**

🏁 **Gli occhi buoni**
*Cosa resta:* stima +8; l'indizio "mi ha chiesto di leggergli la bacheca" un'altra volta (il sospetto sul segreto sale).

🏁 **La grappa obbligatoria**
*Tóni arriva, legge la bacheca (Tóni legge, piano, col dito) e guarda Ernesto. Ernesto guarda te.*
*Cosa resta:* ricordo "mi ha preso in giro davanti a tutti" (medio); voce in paese: "Ernesto ci vede poco" (la voce annacquata del segreto parte da Tóni); Ernesto diventa freddo con te per qualche giorno.

🏁 **Gli occhiali rotti**
ERNESTO: "Mh. Allora siamo in due, a saperlo. Tre con l'Ines. Basta così, neh."
*Cosa resta:* sai il segreto (`non_sa_leggere`, "lo so" per confidenza); patto di silenzio; fiducia +20 (alta: lo pesa la posta in gioco); Ernesto da qui ti dà del tu prima (la soglia della confidenza scende).

🏁 **La A di Ernesto**
ERNESTO: "Una al giorno. In cantina. Se lo dice a qualcuno la butto nella botte, neh." *Ti dà la mano, una mano come un ceppo.* "Cominciamo dalla E. È la mia."
*Cosa resta:* come "Gli occhiali rotti", più un obiettivo di Ernesto: `imparare_a_leggere` (passa in cantina con te, a sera, qualche volta; alla fine legge da solo la bacheca, e in paese qualcuno se ne accorge). Segno `ernesto_impara`.

🏁 **La vergogna**
ERNESTO: "...Cosa vuole." *Non ti guarda.* "Lo dica. Glielo do."
*Cosa resta:* patto di ricatto; ricordo "mi ha ricattato" (pesantissimo); stima −50; Ernesto non va all'osteria per qualche giorno (umore giù) come se lo sapessero già.

🏁 **Il sasso**
ERNESTO: "Lo dica pure. All'osteria. Che Ernesto non sa leggere. E poi <<guardi|guarda>> chi le apre ancora la porta, in questo paese." *Se ne va. Cammina più dritto del solito.*
*Cosa resta:* ricordo "mi ha minacciato" (forte); stima −30; Ernesto avverte l'Ines di non parlarti (intenzione); il segreto resta tuo da usare, ma lui ora se lo aspetta.

## 3. Il laboratorio

`il_laboratorio` · segreto `miniera` (E1, con Don Livio e Aldo)

**Quando:** di notte (1–4), nelle notti in cui Ernesto sale, dentro la miniera, se sai abbastanza della miniera (grado "lo so") **oppure** se lo hai seguito fin lì senza farti vedere e poi ti sei fatto avanti. Prima, se c'è il segno `ernesto_primo_bicchiere` o `ernesto_impara` (scene 1 e 2): basta il sospetto. **Come comincia:** al saluto (gli parli lì dentro).

> Il laboratorio vero (la galleria attrezzata, gli oggetti, i giri di notte) lo fa più avanti il thread della mappa e dei dati. Qui lo si vede solo dalle righe di scena: teli di plastica, bidoni, pentoloni, maschere. Niente di come si fa: il gioco non lo spiega.

**apre**
*In fondo alla galleria bassa i teli di plastica fanno una stanza dentro la montagna. Bidoni, tubi, due fornelli da campo, un ventilatore che gira piano. Ernesto ha una maschera antigas tirata sulla fronte, come un paio d'occhiali da sole. Su un vassoio di latta, qualcosa di bianco e lucido, a schegge, come ghiaccio sporco.*
ERNESTO: "Boja." *Non si gira subito.* "Lo sapevo che prima o poi. Lo sapevo." *Si gira.* "Cosa ci fa <<Lei|tu>>, qui? A quest'ora la montagna è mia."
- ▸ "La seguivo. Volevo sapere dove va di notte." → **seguito**
- ▸ "Cos'è questa roba?" → **roba**
- 🔒 "So di Don Livio e del sindaco. So dove va a finire." *(spenta: "Ti serve sapere chi altro c'è dentro")* → **tutti_e_tre**

**seguito**
ERNESTO: "Seguiva. Me. Settantaquattro anni, e mi segue uno da dietro come un cane da tartufi." *Sputa per terra.* "E l'Ines crede che vada da un'altra. L'Ines." *Ride, ma senza allegria.* "Magari. Un'altra costa meno di questo."
→ **roba**

**roba**
ERNESTO: "Non è talco, neh." *Batte un bidone con le nocche.* "Chi sa fare la grappa sa far bollire anche altro. La ricetta l'ha scritta uno che ha studiato. Io le carte non le leggo, lo sa. Io la so dai colori e dagli odori: quando diventa giallo paglia, quando sa di pera marcia. Come la grappa, neh. Solo che questa non si beve."
- ▸ "È droga. Fa morire la gente." → **morire**
- ▸ "Da solo?" → **da_solo**

**morire**
ERNESTO: "Giù in pianura. Gente che non conosco." *Si toglie la maschera e la guarda.* "La miniera ha fatto morire due amici miei, quassù. Gente che conoscevo. Nessuno è mai venuto a chiedere scusa." *Silenzio.* "Non dico che è giusto. Dico che la montagna me lo doveva."
→ **perche**

**da_solo**
ERNESTO: "Da solo non si porta niente fino a Torino, neh." *Silenzio.* "Non le dico chi. Se lo sa, lo sa. Se non lo sa, non lo saprà da me."
→ **perche** (se sai già degli altri due, la riga 🔒 di **apre** compare anche qui)

**tutti_e_tre**
ERNESTO: "Allora sa tutto. Io cucino, il prete pesa e insacchetta, il sindaco porta a Torino. Un trio da osteria." *Si siede su una cassa. Le ginocchia scrocchiano.* "Lo sa anche che con quei soldi c'è la scuola? Il tetto della chiesa? Lo stipendio della maestra? Lo sa che senza questa galleria il paese è una fermata della corriera e basta?"
→ **perche**

**perche**
ERNESTO: "E le dico un'altra cosa. Sono vecchio, le ginocchia non tengono, e questa roba nei polmoni non fa bene neanche con la maschera. La galleria si muove, la sento la notte: cric cric, come una casa vecchia." *Ti guarda dritto.* "Allora. Cosa fa, adesso?"
- ▸ "Niente. Non ho visto niente. Vado a casa." → 🏁 **La montagna è sua**
- ▸ "La aiuto. Mi dica cosa devo fare." → **aiuto**
- 🎲 **Intimidisci 30%** "Voglio una parte. O domani l'appuntato sa tutto." · +20 *Hai una prova (una bustina, una ricevuta, una foto del laboratorio)* · +10 *Sei armato* · −20 *Ti ha già dato la sua fiducia (scene 1 o 2)* · −15 *È stanco e non ha più paura* (sempre) → 🏁 **Una latta di soldi** / se non riesce → **sfida**
- ▸ "È un reato. Lo dirò all'appuntato." → **denuncia**

**aiuto**
ERNESTO: "Aiutare." *Ti misura con gli occhi, come un tronco da spaccare.* "Si mette la maschera. Non tocca niente che non le dico io. Il sacco giù fino in cantina lo porta lei: pesa. E se la beccano, non mi conosce."
- ▸ *(Metti la maschera.)* "Va bene. Andiamo." → 🏁 **Il quarto**
- ▸ "No. Questo no." → 🏁 **La montagna è sua**

**sfida**
ERNESTO: "Una parte. Boja. Sente la montagna? Cric. Cric." *Si alza, si rimette la maschera.* "Vada pure dall'appuntato. Gli dica che un vecchio fa bollire le pentole in miniera. Poi gli dica chi paga lo stipendio alla maestra. Vediamo chi sta peggio, domani."
→ 🏁 **Cric cric**

**denuncia**
ERNESTO: "Dall'appuntato." *Annuisce piano.* "Va bene. Le leggi sono le leggi." *Spegne i fornelli, uno, due.* "Solo una cosa. Nel pollaio, sotto la terza cassetta, c'è una latta. È per l'Ines e il bambino. Quella, dopo, la lasci a loro."
- ▸ "Ci penserò." → 🏁 **La latta nel pollaio**
- ▸ "...No. Non dirò niente." → 🏁 **La montagna è sua**

🏁 **La montagna è sua**
ERNESTO: "Mh. Allora ci siamo capiti. Di notte qui non c'è nessuno. Neanche <<Lei|tu>>." *Prima che tu esca:* "Grazie, neh. Non lo dico mai."
*Cosa resta:* sai il segreto della miniera ("lo so", confessione); patto di silenzio sulla `miniera`; fiducia +30; Ernesto ti dà del tu da qui. Più avanti (aggancio del regista "le ginocchia"), quando la galleria cede o le gambe non reggono, è lui a chiederti di salire al posto suo.

🏁 **Il quarto**
*Il sacco è pesante. Fuori la notte è blu e l'aria sa di pino, dopo la puzza della galleria. Ernesto cammina davanti, la lanterna bassa.*
ERNESTO: "Il pacco va giù in cantina, poi al prete. Da oggi lo porti giù tu. Gli altri due li avverto io. Il prete sarà contento. Il sindaco no."
*Cosa resta:* entri nel giro (patto "giro" sulla `miniera`, segno `quarto_del_giro`); fiducia +40; Ernesto avvisa Don Livio e Aldo (la scena 7 di Aldo parte diversa); oggetto: il sacco da portare in cantina (vero, pesa, si può rubare, e se te lo trovano addosso è un reato); da qui, nelle notti di Ernesto, hai un impegno.

🏁 **Una latta di soldi**
ERNESTO: "Una parte." *Lunghissimo silenzio.* "La latta nel pollaio. Ne prenda metà. Il resto è dell'Ines." *Non ti guarda più.* "E non torni qui. Mai più."
*Cosa resta:* soldi (metà della latta); patto di ricatto sulla `miniera`; ricordo "mi ha ricattato" (pesantissimo, grado "violenza" per la legge se si sa); stima −60; Ernesto avvisa gli altri due: Aldo da qui cerca un modo per liberarsi di te (intenzione della scheda 18).

🏁 **Cric cric**
*Ernesto passa accanto senza toccarti. All'uscita della galleria si ferma un attimo, come se ascoltasse la montagna.*
*Cosa resta:* ricordo "mi ha minacciato" (forte); stima −40; Ernesto avvisa Don Livio e Aldo che sai (le loro scene partono guardinghe; per qualche notte il laboratorio resta spento, poi riparte con più prudenza).

🏁 **La latta nel pollaio**
*Cosa resta:* sai il segreto ("lo so", confessione); sai della latta nel pollaio (si può trovare); Ernesto ricorda che l'hai minacciato di denuncia ma non ti odia: stima −10, umore giù per giorni; avvisa gli altri due. La denuncia vera la fai poi dall'appuntato, come per ogni segreto.
---

# Don Livio

Gentile e in ansia: si corregge da solo ("cioè... no, sì"), infila il latino quando ha paura, chiama tutti "figliolo". Dà sempre del Lei al giocatore. Tre scene: la miniera vista dalla sacrestia, chi è davvero, chi ama.

## 4. I teli dell'altare

`teli_dell_altare` · segreto `miniera` (L1)

**Quando:** in chiesa, di notte (23–4), se sospetti qualcosa della miniera **oppure** se hai visto Don Livio in sacrestia con le bustine (indizio `visto_in_sacrestia`). **Come comincia:** al saluto.

**apre**
*In sacrestia la luce è bassa. Sul tavolo, tra i teli dell'altare, la bilancina per le ostie e un rotolo di bustine trasparenti. Don Livio ci si mette davanti a braccia larghe, come un portiere.*
DON LIVIO: "Figliolo! Cioè... buonasera. Buonanotte. Che ore sono? Io stavo... pregando. Sì. Sui teli. Si prega anche sui teli."
- ▸ "Pregava sui teli?" → **teli**
- ▸ "Scusi, ho visto la luce accesa. Vado." → 🏁 **Pax tecum**
- 🔒 "Quella è la roba di Ernesto, Don Livio. Quella della miniera." *(spenta: "Ti serve aver visto la roba o sapere della miniera")* → **la_roba**

**teli**
DON LIVIO: "Sì. Cioè, no. Li piego. Li stiro. Con le mani. *Deus in adiutorium meum intende...*" *Un telo scivola. Sotto c'è un mucchietto di schegge bianche e lucide, e un cucchiaino da caffè.* "...*Domine ad adiuvandum me festina.* Soprattutto *festina*."
- ▸ "È zucchero?" → **zucchero**
- ▸ "Cos'è?" → **la_roba**
- 🎲 **Inganna 45%** "Non ho visto niente. Sono miope come una talpa." · +20 *È in ansia e vuole crederci* (sempre) · −20 *Ti ha visto leggere la bacheca da lontano* → 🏁 **La talpa** / se non riesce → **la_roba**

**zucchero**
DON LIVIO: "Zucchero. Sì. Zucchero filato. Per la sagra." *Pausa.* "Non c'è nessuna sagra. Oh Dio. Mi scusi. *Mea culpa, mea culpa, mea maxima culpa.* Soprattutto maxima."
→ **la_roba**

**la_roba**
DON LIVIO: "Si sieda, figliolo. No, stia in piedi. No, si sieda." *Si siede lui.* "Il tetto pioveva dentro. Sull'altare, sull'ostia, sulla Santa Barbara. Ho scritto alla diocesi. Mi hanno mandato un santino. Un santino, per un tetto." *Guarda le bustine come si guarda un parente cattivo.* "Queste pagano le tegole. E la corda della campana. E la busta delle offerte, che è sempre piena, e tutti dicono: che miracolo. Il miracolo lo peso io, un grammo alla volta."
- ▸ "E non è peccato?" → **peccato**
- ▸ "Chi altro c'è dentro?" → **chi**
- ▸ "Lo devo dire all'appuntato." → **appuntato**

**chi**
DON LIVIO: "Chi? Nessuno. Io. Io e il Signore." *Pausa.* "E il Signore ha le ginocchia cattive e una fascia tricolore. Oh Dio. Non ho detto niente. *Mea culpa.*" *Poi, piano:* "La ricetta, però, l'ho scritta io. Insegnavo chimica, prima. Prima di tutto."
→ **peccato** (prendi a metà l'indizio dei complici: Ernesto e il sindaco)

**peccato**
DON LIVIO: "È peccato? Sì. Tanto. Lo so che giù in pianura qualcuno ci muore. Lo so, figliolo, lo so tutte le notti. L'ho chiesto al Signore. Non ha risposto. Di solito vuol dire: fai tu." *Si stropiccia le mani.* "Lei cosa dice, figliolo? Lei che viene da fuori. Fuori, queste cose, come le chiamano?"
- ▸ "Le chiamano spaccio. Però il tetto è asciutto." → 🏁 **Il tetto asciutto**
- 🎲 **Convinci 35%** "Le chiamano 'fare un passo indietro'. Smetta, finché è in tempo." · +20 *Si fida di te* · +15 *Ha paura della campana* (sempre, di notte) · −25 *Non vuole lasciare soli gli altri due* (sempre) → 🏁 **Smetto** / se non riesce → 🏁 **Il tetto asciutto**
- 🎲 **Intimidisci 50%** "Il silenzio costa, padre. Quanto c'è nella busta?" · +20 *Hai visto quanti soldi ci sono nella busta* · +10 *Sei armato* · −15 *C'è qualcuno in chiesa* → 🏁 **La busta delle offerte** / se non riesce → 🏁 **Vade retro**

**appuntato**
DON LIVIO: "L'appuntato." *Sbianca.* "È un brav'uomo, l'appuntato. Tira su col naso. Lo sa che tira su col naso?" *Si riprende.* "Figliolo, se lo fa chiudono la scuola. La maestra se ne va. La busta resta vuota. E Bill... Bill resta senza di me." *Ti prende le mani.* "Mi lasci almeno una settimana. Per avvertire. Per sistemare le cose."
- ▸ "Una settimana." → 🏁 **Una settimana**
- ▸ "Va bene. Non dirò niente." → 🏁 **Il tetto asciutto**
- ▸ "No. Domani mattina." → 🏁 **Domani mattina**

🏁 **Pax tecum**
DON LIVIO: "Grazie, figliolo. Cioè, buonanotte. *Pax tecum.* Chiuda piano, che il portone cigola."
*Cosa resta:* l'indizio "luce in sacrestia di notte" (debole); fiducia +3. Don Livio da stanotte chiude a chiave la sacrestia (segno `sacrestia_chiusa`: le prossime notti serve la chiave o lo scasso).

🏁 **La talpa**
DON LIVIO: "Miope! Che fortuna. Cioè, che sfortuna. Si faccia vedere da Ettore. No, da Ettore no." *Ti accompagna alla porta tenendoti il gomito, come si guida un cieco.*
*Cosa resta:* l'indizio forte `visto_in_sacrestia` (hai visto la roba e la bilancina); Don Livio **non sa** che sai: niente sospetto, nessuno degli altri due viene avvisato.

🏁 **Il tetto asciutto**
DON LIVIO: "Asciutto. Sì. Asciutto è una bella parola. Quasi un sacramento." *Ricopre la bilancina.* "Che resti tra noi, figliolo. Tra noi e i teli."
*Cosa resta:* sai il segreto della miniera ("lo so", confessione); patto di silenzio; fiducia +25; Don Livio ti confida un segreto altrui che conosce, quando gli chiederai di Bill (la scheda 18: chi si fida ti apre i segreti degli altri).

🏁 **Smetto**
DON LIVIO: "Smettere." *Guarda a lungo i teli.* "Sì. Domani lo dico a Ernesto. Al sindaco... al sindaco lo dico dopodomani. Ci vuole coraggio per il sindaco." *Sorride, sollevato e terrorizzato.*
*Cosa resta:* sai il segreto; fiducia +30; Don Livio si dà l'obiettivo `lasciare_il_giro` (parla con Ernesto e con Aldo: litigano, il polso del paese va in tensione per qualche giorno, la roba resta in cantina da Ernesto più a lungo e si trova più facilmente). Segno `livio_smette`.

🏁 **La busta delle offerte**
DON LIVIO: "Quanto... Ecco. Ecco qua. Cento. Duecento." *Le mani gli tremano sulle banconote, tutte da venti, tutte nuove.* "Il Signore la perdoni. Io ci provo. Ci provo."
*Cosa resta:* soldi (200); patto di ricatto sulla `miniera`; ricordo "mi ha ricattato" (pesantissimo); stima −50; Don Livio avvisa subito Aldo (Aldo da qui cerca di liberarsi di te).

🏁 **Vade retro**
DON LIVIO: "No. No, figliolo. *Vade retro.* Cioè, vada via. Per favore." *Si mette davanti ai teli. Questa volta non trema.*
*Cosa resta:* ricordo "mi ha minacciato" (forte); stima −30; sospetto +25; Don Livio avvisa Ernesto e Aldo: per qualche notte niente roba in sacrestia.

🏁 **Una settimana**
DON LIVIO: "Grazie. Una settimana. Sette giorni. Anche il Signore ce ne ha messi sei, e il settimo ha riposato. Io non riposerò." *Ti benedice di fretta, storto.*
*Cosa resta:* sai il segreto; Don Livio avvisa Ernesto e Aldo; segno `livio_settimana`: per sette giorni l'appuntato non crede a una tua denuncia sulla miniera senza una prova (gli altri due hanno nascosto tutto); fiducia +5, sospetto +15.

🏁 **Domani mattina**
DON LIVIO: "Domani." *Si inginocchia davanti ai teli, questa volta per davvero.* "Allora stanotte prego. Per tutti e tre. Anche per Lei."
*Cosa resta:* sai il segreto; stima −20; Don Livio avvisa gli altri due subito; Aldo da qui cerca di screditarti prima che tu arrivi in caserma (intenzione: sparlare di te con l'appuntato).

## 5. Lino

`lino` · segreto `gemello` (L2)

**Quando:** hai trovato la lettera da Buenos Aires (indizio `lettera_da_buenos_aires`) o sai del gemello (grado "lo so"); in chiesa o in canonica, di giorno, senza nessun altro presente. **Come comincia:** con una riga: *"Ho trovato una lettera. Da Buenos Aires."*

**apre**
DON LIVIO: "Buenos... Aires. Bella città. Mai stato. Cioè, nessuno di noi c'è mai stato. Cioè, io." *Si siede sul primo banco come se le gambe avessero deciso da sole.* "Me la dà? No. La tenga. Sì. No. Me la legga."
- ▸ *(Leggi.)* "'Caro Lino, la mamma come sta? Qui fa caldo. Carmen ti saluta. Tuo Livio.'" → **lettera**
- ▸ "Chi è Lino?" → **lino**
- ▸ *(Ridagliela.)* "È sua. La tenga." → **ridata**

**ridata**
*Don Livio prende la lettera con due dita, come una cosa calda. La piega, la ripiega, la mette nel breviario.*
DON LIVIO: "Grazie, figliolo. Lei è... cioè. Grazie." *Un sospiro lungo.* "Allora glielo dico io. Così almeno lo dico una volta."
→ **lino** (fiducia +10 prima di cominciare)

**lettera**
DON LIVIO: "Carmen. Si chiama Carmen. Balla il tango, pensi. Mio fratello, che a messa si addormentava, balla il tango." *Una risata piccola e bagnata.* "La mamma è morta nel Duemilaquattro. Non gliel'ho mai scritto. Non sapevo come si scrive a uno che è scappato."
→ **lino**

**lino**
DON LIVIO: "Lino sono io. Livio è mio fratello. Gemelli, uguali, anche la voce. Io insegnavo chimica in un liceo di Biella, lui faceva il seminario. Nel Novantotto toccava a lui venire qui, prete nuovo. Invece è partito con Carmen. Due righe su un foglio. La mamma aveva già comprato il vestito per la prima messa." *Guarda l'altare.* "Allora l'ho messo io, il vestito. Per una domenica. Poi un'altra. Sono ventotto anni di domeniche, figliolo."
- ▸ "E Dio?" → **dio**
- ▸ "Non lo saprà nessuno." → 🏁 **La mamma**
- 🎲 **Intimidisci 55%** "Sostituzione di persona. È un reato, lo sa?" · +20 *Hai la lettera in tasca* · +10 *Hai visto le foto del seminario* · −20 *Ha già perso tutto una volta* (sempre) → 🏁 **Tutto quello che vuole** / se non riesce → 🏁 **Dal pulpito**

**dio**
DON LIVIO: "Dio." *Ci pensa davvero.* "Non ci ho mai creduto, figliolo. Neanche da piccolo. Livio sì, ed è scappato. Io no, e sono rimasto. Il latino l'ho imparato dai libri. Lo sbaglio ancora." *Si stringe nelle spalle.* "Però la gente viene. Si siede. Parla. Io ascolto. Forse è questo il mestiere: ascoltare in un posto dove nessuno ha fretta."
- ▸ "È un buon prete, Lino. Anche così." → 🏁 **Lino**
- ▸ "Allora è un bugiardo. Da ventotto anni." → 🏁 **Il bugiardo**
- ▸ "Non lo saprà nessuno." → 🏁 **La mamma**

🏁 **La mamma**
DON LIVIO: "Grazie. Le racconto della mamma, un giorno. Faceva le tagliatelle col mattarello del nonno. Diceva che io ero quello buono. Si sbagliava di gemello, ma lo diceva con tanto amore."
*Cosa resta:* sai il segreto (`gemello`, confessione); patto di silenzio; fiducia +30; Don Livio, se gli chiedi di qualcuno, ti dice quello che sa (anche i segreti altrui che conosce: Bill, Ines).

🏁 **Lino**
DON LIVIO: "Lino." *Lo ripete piano, come una parola straniera.* "Quando siamo soli, mi chiami così. Solo quando siamo soli. Mi fa... mi fa bene sentirlo."
*Cosa resta:* come "La mamma", più fiducia +15 e il segno `chiamalo_lino` (nelle chiacchiere da soli con te una riga in più: lo puoi chiamare Lino, e lui sorride); il suo umore sale per giorni.

🏁 **Il bugiardo**
DON LIVIO: "Sì. Un bugiardo." *Annuisce, piano.* "Però un bugiardo che ha seppellito diciannove persone, sposato sei coppie e battezzato Nino. Le bugie, a volte, tengono su i tetti." *Si alza.* "Vada con Dio, figliolo. Lui almeno c'è, per Lei."
*Cosa resta:* sai il segreto; ricordo "mi ha dato del bugiardo" (medio); stima −15; umore di Don Livio giù per giorni (la messa della domenica dopo è più corta).

🏁 **Tutto quello che vuole**
DON LIVIO: "Cosa vuole? Soldi? Ho la busta. Una benedizione? Gliela do gratis. Il silenzio dell'appuntato? Quello no, quello non è mio." *Non piange. Ha la faccia di chi se lo aspettava da ventotto anni.*
*Cosa resta:* patto di ricatto su `gemello`; ricordo "mi ha ricattato" (pesantissimo); stima −50; Don Livio ti fa un favore a richiesta (diventa un suo obiettivo).

🏁 **Dal pulpito**
DON LIVIO: "Lo dica pure. Anzi no: lo dico io. Domenica. Dal pulpito. Sono ventotto anni che preparo la predica." *Si alza, più alto di com'era.*
*Cosa resta:* Don Livio si dà l'obiettivo `confessare_dal_pulpito`: la domenica dopo, a messa, lo dice a tutti. Il segreto esce come "confessato da lui": il paese non sa se ridere o piangere, le messe si svuotano per un po', ma chi c'era lo stima di più. Tu resti "quello che l'ha minacciato" (ricordo forte, stima −30), e la leva non vale più.

## 6. Una lettera da consegnare

`lettera_da_consegnare` · segreto `lettere_alla_pina` (L3)

**Quando:** Don Livio ti stima (stima 50) e hai visto le lettere nel breviario o l'hai visto arrossire quando passa la Pina (indizi `lettere_nel_breviario`, `arrossisce`). Di giorno, fuori dalla chiesa. **Come comincia:** incontro.

**apre**
DON LIVIO: "Figliolo. Ehm. Ha un minuto? Mezzo. Un quarto." *Stringe il breviario al petto. Da una pagina spunta un foglio piegato in quattro.* "Lei va al negozio, vero? Tutti vanno al negozio. Anch'io ci vado. Ma oggi no. Oggi non posso. Ho... la gotta."
- ▸ "Cosa le serve dal negozio?" → **favore**
- ▸ "Quel foglio che spunta dal breviario è per la Pina?" → **beccato**
- 🔒 "Le ho viste, le lettere. Sono ventinove." *(spenta: "Ti serve aver letto le lettere nel breviario")* → **tutte**

**favore**
DON LIVIO: "Niente. Cioè, un santino. Per la Pina. Per Nino, cioè. Per la cresima. Che non è adesso, è fra tre anni. Ma è meglio prepararsi." *Ti porge il foglio. La mano trema.* "Non lo apra. È benedetto. Si sciupa la benedizione."
- ▸ *(Prendilo.)* "Glielo porto io." → 🏁 **Il santino**
- ▸ *(Aprilo davanti a lui.)* → **aperto**
- ▸ "Perché non glielo porta lei?" → **beccato**

**aperto**
*Non è un santino. "Cara Giuseppina, oggi ha pesato le mele con una cura che io non metto neanche nell'Eucaristia..."*
DON LIVIO: "No! Oh Signore. *Miserere mei, Deus.* Miserere proprio."
→ **beccato** (sospetto +10, stima −5)

**tutte**
DON LIVIO: "Ventinove. Le ha contate." *Si siede sul muretto.* "Trenta, con questa."
→ **beccato**

**beccato**
DON LIVIO: *(rosso fino alle orecchie)* "Sì. È per la Pina. È una lettera. Ne ho scritte... qualcuna. Non le spedisco. Le tengo nel breviario, tra i salmi. Stanno bene, tra i salmi: sono lettere tristi anche loro." *Respira.* "Un prete non dovrebbe. Lo so. Ma il cuore non ha letto il catechismo, figliolo."
- ▸ "Gliela porto io. Senza dire da chi." → 🏁 **Il santino**
- 🎲 **Convinci 40%** "Gliela dia lei. Adesso. La accompagno io." · +20 *Ti stima molto* · +15 *È di buon umore* · −20 *Sa che la Pina si dice ancora sposata* (sempre) → 🏁 **Al banco** / se non riesce → 🏁 **Fra tre anni**
- ▸ "Le bruci. Non sono cose da prete." → 🏁 **La stufa**

🏁 **Il santino**
DON LIVIO: "Grazie. Grazie. Non le dica niente. Se le chiede, è un santino. Se insiste, è di Ernesto." *Ci pensa.* "No, di Ernesto no."
*Cosa resta:* hai in tasca la lettera (oggetto unico, di Don Livio: si può leggere, mostrare, dare alla Pina o a chiunque altro); sai il segreto; Don Livio ricorda il favore (fiducia +10). Se la dai alla Pina: lei arrossisce, la tiene, e quando le parli dopo ha una riga sua; se la dai a qualcun altro, è "dirlo in giro".

🏁 **Al banco**
*Al negozio la Pina conta le uova. Don Livio le porge la lettera senza dire niente e scappa così in fretta che la porta resta aperta.*
*Cosa resta:* la Pina ha la lettera (non risponde, ma da quel giorno a Don Livio pesa le mele con più cura: la stima tra i due sale); Don Livio ti è grato (fiducia +20, umore alle stelle); se nel negozio c'era qualcuno (Nino, Rosa) parte la voce "il prete scrive lettere a una donna". Segno `livio_dichiarato` (la scena della Pina ha una riga in più).

🏁 **Fra tre anni**
DON LIVIO: "Oggi no. Oggi ho la gotta. Ce l'ho davvero, adesso: me la sento salire." *Rimette il foglio nel breviario.*
*Cosa resta:* sai il segreto; patto di silenzio implicito (fiducia +10); il foglio resta nel breviario.

🏁 **La stufa**
DON LIVIO: "Ha ragione. Ha ragione lei." *In canonica la stufa è accesa. Le lettere bruciano bene: la carta buona brucia bene.* "Trenta. Sono andate. Sto meglio. Credo."
*Cosa resta:* le lettere non esistono più (l'indizio `lettere_nel_breviario` non si trova più); ricordo "mi ha fatto bruciare le lettere" (né buono né cattivo); umore di Don Livio giù per giorni. Il segreto resta, ma senza prove.
---

# Aldo

Il Cav. Aldo Ferraris, sindaco. Burocratese ("in qualità di", "si procederà", "agli atti"), numera tutto ("primo, secondo, terzo"), tira fuori la fascia tricolore per niente. Dà del Lei a tutti, sempre.

## 7. Il quarto uomo

`il_quarto_uomo` · segreto `miniera` (A1)

**Quando:** in municipio, di giorno, se sai della miniera (grado "lo so") **oppure** se Ernesto o Don Livio lo hanno avvisato che sai (segni lasciati dalle scene 3 e 4). **Come comincia:** incontro: ti ferma in piazza e ti porta dentro.

**apre**
*In municipio Aldo chiude la porta a chiave e abbassa le tapparelle. Si mette la fascia tricolore, poi ci ripensa e se la toglie.*
ALDO: "Si accomodi. Primo: so che Lei sa. Secondo: so che Lei sa che io so. Terzo: questa conversazione non è agli atti. Non c'è nessun atto. Non c'è neanche la sedia, se serve."
- ▸ "Della miniera. E della Panda del Comune." → **affare**
- 🎲 **Inganna 35%** "Non so di cosa parla, signor sindaco." · +15 *Nessuno l'ha avvisato di persona* · −25 *Ernesto o Don Livio gli hanno detto che sai* → 🏁 **Mai stato qui** / se non riesce → **affare**
- 🔒 "Mi manda Ernesto. Sono il quarto." *(spenta: "Ti serve essere entrato nel giro")* → **quarto**
- 🔒 "Lo sa che Ernesto la vende a suo figlio? A Bill?" *(spenta: "Ti serve aver visto Ernesto con Bill di notte")* → **figlio**

**affare**
ALDO: "Bene. Parliamo da amministratori." *Apre un cassetto. Dentro, mazzette con l'elastico, ordinate come pratiche.* "Il paese ha un bilancio. Entrate dalla Provincia: zero. Uscite: la maestra, la caldaia della scuola, la corriera della domenica, il sottoscritto. Il saldo lo fa la miniera." *Mette una mazzetta sul tavolo.* "Primo: questa è sua. Secondo: Lei non ha visto niente. Terzo: pratica chiusa."
- ▸ *(Prendi i soldi.)* → 🏁 **La pratica chiusa**
- ▸ "Non voglio soldi. Voglio entrare." → **entrare**
- 🎲 **Intimidisci 30%** "Una busta così, ogni mese. O l'appuntato sa tutto." · +20 *Hai una prova* · −20 *È un uomo di carte: si è preparato* (sempre) · −15 *Sa che hai già minacciato gli altri due* → 🏁 **Rata mensile** / se non riesce → **minaccia**
- ▸ "No. Lo dirò all'appuntato." → **minaccia**

**minaccia**
ALDO: "L'appuntato." *Sorride, per la prima volta.* "L'appuntato Cuccurullo? Quello dell'armadio dei reperti sempre più leggero? Quell'appuntato?" *Chiude il cassetto.* "Primo: Lei è un forestiero senza residenza. Secondo: è il nipote di una signora che aveva tre anni di tasse arretrate. Terzo: a chi crederà il paese? Al forestiero, o al sindaco, al prete e al vecchio Ernesto?"
→ 🏁 **Contro tre**

**figlio**
ALDO: *(per un momento non numera niente)* "Qui in paese mai. Era la regola. La prima. L'unica." *Si alza, si risiede, si rialza.* "A Guglielmo." *Si toglie la fascia e la stringe in un pugno.* "Primo: grazie. Secondo: esca. Terzo: non c'è un terzo."
→ 🏁 **Qui in paese mai**

**entrare**
ALDO: "Entrare." *Ti guarda come si guarda una domanda di contributo.* "Abbiamo già chi lavora in galleria, chi pesa e chi porta. Lei cosa sa fare?"
- ▸ "Portare pesi. Stare zitto." → 🏁 **Ne parlerò con gli altri**
- 🎲 **Convinci 40%** "So guidare. La Panda del Comune la conoscono tutti. Me, a Torino, non mi conosce nessuno." · +20 *Ti stima* · +15 *Le ginocchia di Ernesto non reggono più* (sempre) · −20 *Non si fida dei forestieri* (sempre) → 🏁 **L'autista** / se non riesce → 🏁 **Ne parlerò con gli altri**

**quarto**
ALDO: "Lo so. Me l'ha detto. Non ero d'accordo. Primo: quattro sono troppi. Secondo..." *Sospira.* "Secondo: Ernesto ha settantaquattro anni. Terzo: benvenuto. Non lo dica a nessuno. Neanche a se stesso."
→ 🏁 **Il quarto uomo**

🏁 **Mai stato qui**
ALDO: "Ah. Allora mi sono sbagliato. Capita, nell'amministrazione. Si pulisca le scarpe uscendo."
*Cosa resta:* Aldo non è sicuro che tu sappia (sospetto +15, guardingo); niente patto; ti tiene d'occhio.

🏁 **La pratica chiusa**
ALDO: "Ottimo. Agli atti risulterà un rimborso spese. Per cosa, lo decido io."
*Cosa resta:* soldi (500); patto "silenzio pagato" sulla `miniera` (Aldo ti considera comprato: se poi parli, il tradimento pesa il doppio); hai preso soldi sporchi (se si sa, per la legge sei complice); stima +10.

🏁 **Rata mensile**
ALDO: "Il primo lunedì del mese. In una busta del Comune. Con la ricevuta, no: senza ricevuta." *Ti accompagna alla porta.* "Si ricordi che anche i ricatti hanno una scadenza."
*Cosa resta:* patto di ricatto (soldi ogni mese); ricordo "mi ha ricattato" (pesantissimo); stima −50; Aldo cerca un modo per liberarsi di te (screditarti, riprendersi le prove, l'intenzione più forte della scheda 18).

🏁 **Contro tre**
*Cosa resta:* stima −40; sospetto +30; Aldo sparla di te con l'appuntato, Don Livio e chi lo stima (intenzione: screditarti), così una tua denuncia parte con la percentuale più bassa; prendi a metà un indizio sull'appuntato (`reperti`).

🏁 **Qui in paese mai**
*Cosa resta:* sai il segreto; Aldo sa che Ernesto vende a Bill: la sua stima per Ernesto crolla e nasce un'intenzione contro di lui (lite tra i due, il giro scricchiola, il polso del paese va in tensione); Aldo ti è grato (fiducia +20) ma da qui è un uomo arrabbiato, e gli arrabbiati sbagliano.

🏁 **Ne parlerò con gli altri**
ALDO: "Si procederà a una valutazione collegiale. Le faremo sapere. Non ci chiami Lei."
*Cosa resta:* segno `candidato_giro` (nella scena 3 la riga "La aiuto" di Ernesto parte già accettata); patto di silenzio; fiducia +5.

🏁 **L'autista**
ALDO: "Il primo lunedì del mese. Scatole dell'archivio, tre. Lei le porta a Torino, dal Geometra; io la seguo con la Panda. Se la fermano, non mi conosce. Se non la fermano, ci conosciamo pochissimo."
*Cosa resta:* entri nel giro come corriere (segno `quarto_del_giro`, patto "giro"); un impegno in agenda il primo lunedì del mese; una parte dei soldi; fiducia +30.

🏁 **Il quarto uomo**
*Cosa resta:* come "L'autista", ma Aldo ti dà anche la chiave nuova del cancello della miniera (oggetto unico, di Aldo).

## 8. Cittadino onorario

`cittadino_onorario` · segreto `comune_cancellato` (A2)

**Quando:** hai letto la lettera della Provincia (indizio `lettera_della_provincia`) o visto da vicino il timbro fatto a mano (`timbro_fatto_a_mano`); in municipio, in orario d'ufficio. **Come comincia:** con una riga: *"Ho letto una lettera della Provincia, signor sindaco."*

**apre**
ALDO: "Una lettera. Della Provincia. Primo: le lettere della Provincia sono riservate. Secondo: la Provincia non scrive. Terzo..." *Cerca il terzo punto sul soffitto.* "Terzo: si accomodi."
- ▸ "Dice che Pianvecchio non esiste più. Da anni." → **cancellato**
- 🎲 **Inganna 40%** "Dice che le danno una medaglia. Congratulazioni." · +20 *È vanitoso* (sempre) · −15 *Ti ha visto entrare nel suo ufficio quando non c'era* → **medaglia** / se non riesce → **cancellato** (sospetto +10)
- 🔒 "Il timbro del Comune l'ha fatto lei. Con una patata." *(spenta: "Ti serve aver visto il timbro da vicino")* → **timbro**

**medaglia**
ALDO: "Una medaglia! Finalmente. Dopo che ci hanno cancellati, almeno una..." *Si ferma con la bocca aperta.* "...almeno una medaglia. Cancellati dalla... dalla lista delle medaglie. Dell'anno scorso."
→ **cancellato**

**timbro**
ALDO: "Con una patata. Una patata di montagna, prego. Di quelle di Ernesto, che tengono il segno." *Pausa offesa.* "Il Comune non ha più il timbro perché per la Provincia il Comune non ha più un sindaco. Ma il sindaco c'è. E il timbro pure."
→ **cancellato**

**cancellato**
*Aldo si alza, chiude la porta, si mette la fascia tricolore.*
ALDO: "In qualità di sindaco dichiaro che è un errore. Di battitura. A Torino hanno unito due comuni sulla carta e il nostro è finito nella piega del foglio. Ho scritto. Undici volte. Primo: nessuna risposta. Secondo: nessuna risposta. Dalla quinta ho smesso di numerare."
- ▸ "Quindi le ordinanze non valgono niente." → **ordinanze**
- ▸ "Perché non l'ha detto a nessuno?" → **perche**

**ordinanze**
ALDO: "Le ordinanze valgono quanto il paese ci crede. Come le messe. Come i soldi. Il divieto di galline in piazza tiene le galline fuori dalla piazza: le galline non leggono la Gazzetta Ufficiale." *Abbassa la voce.* "E l'appuntato ci crede. Se smette lui, chi rimane?"
→ **perche**

**perche**
ALDO: "Perché un paese che non esiste chiude. Primo: la scuola. Secondo: la corriera. Terzo: il cimitero, e ci si fa seppellire a valle, in mezzo a gente che non si conosce." *Si aggiusta la fascia.* "Allora sono andato avanti. Gli stipendi, il gasolio, la maestra. I soldi si trovano. Non mi chieda dove."
- ▸ "Resta tra noi." → 🏁 **Cittadino onorario**
- 🎲 **Intimidisci 45%** "Allora le mie multe le cancella. Tutte, anche quelle che verranno." · +20 *Hai la lettera in tasca* · −20 *È un uomo di carte: sa difendersi* (sempre) → 🏁 **Condonato** / se non riesce → 🏁 **Agli atti**
- ▸ "Il paese ha il diritto di saperlo." → 🏁 **Smentirò**

🏁 **Cittadino onorario**
ALDO: "Primo: grazie. Secondo: con i poteri che non ho, La nomino cittadino onorario di Pianvecchio. Terzo: il diploma glielo timbro subito." *Prende una patata dal cassetto.*
*Cosa resta:* sai il segreto ("lo so", confessione); patto di silenzio; fiducia +20; oggetto: il diploma di cittadino onorario col timbro della patata (unico); da qui Aldo ti chiama "concittadino" e ti saluta per primo.

🏁 **Condonato**
ALDO: "Si procederà al condono. Tombale. Come le tombe del cimitero che non abbiamo più." *Non ti guarda.*
*Cosa resta:* patto di ricatto; le multe del Comune per te non valgono più (l'appuntato le scrive, Aldo le strappa); ricordo "mi ha ricattato"; stima −35.

🏁 **Agli atti**
ALDO: "Si mette agli atti che Lei ha cercato di intimidire un pubblico ufficiale. Di un comune che non esiste, ma questo è un dettaglio." *Apre la porta.* "Buona giornata."
*Cosa resta:* ricordo "mi ha minacciato" (forte); stima −25; sospetto +20; Aldo nega per sempre (anche con le prove in mano lo chiama "un falso").

🏁 **Smentirò**
ALDO: "Lo dica pure. Io smentirò. Primo: con un comunicato. Secondo: con una cerimonia. Terzo: con la fascia." *Si alza.* "Vedremo a chi crede il paese."
*Cosa resta:* sai il segreto; Aldo nega per sempre; sparla di te (intenzione: screditarti prima che tu lo dica in giro); stima −15.

## 9. Guglielmo

`guglielmo` · segreto `figlio_del_sindaco` (B1) · **con Bill**

**Quando:** di giorno, in piazza, mentre Bill è sulla panchina davanti al municipio e Aldo è lì (tutti e due presenti); non serve sapere niente. **Come comincia:** incontro: Aldo ti chiama da parte.

**apre**
ALDO: "Lei. Sì, Lei. In qualità di sindaco Le affido un incarico. Primo: quel signore sulla panchina. Secondo: lo accompagni fuori dalla piazza. Terzo: venti euro, da parte del Comune." *Non guarda la panchina. Guarda dappertutto tranne la panchina.*
- ▸ "Perché non lo manda via lei?" → **perche**
- ▸ "Venti euro? Va bene." → **panchina**
- 🔒 "Perché non lo chiama per nome? Guglielmo." *(spenta: "Ti serve sapere chi è Bill")* → **nome**

**perche**
ALDO: "Perché il sindaco non tratta con... i vagabondi. È una questione di decoro. Di protocollo."
BILL: *(dalla panchina, alzando una lattina)* "Ehi, capo! Ciao papà! Eh eh. Ciao papà!"
ALDO: "Vede? Delira. Chiama papà tutti."
- ▸ "Va bene, ci parlo io." → **panchina**
- ▸ "Mi pare che chiami papà solo lei." → **nome** (prendi l'indizio `papa_da_ubriaco`)

**panchina**
*Bill ti guarda arrivare. Ha gli occhi lucidi e una lattina in mano.*
BILL: "Capo. Capo, capo. Ti manda lui, eh? Venti euro? Eh eh. A me non ne dà neanche uno. Neanche uno, capo."
- ▸ *(Dagli i venti euro di Aldo.)* "Tieni. Spostati un po', dai." → 🏁 **Venti euro**
- 🎲 **Intimidisci 50%** "Alzati e sparisci. Ordine del sindaco." · +15 *Sei armato* · −20 *È ubriaco e non ha paura di niente* · −15 *C'è Don Livio in piazza* → 🏁 **Via dalla piazza** / se non riesce → **scenata**
- ▸ "Chi è lui, per te?" → **scenata**

**scenata**
BILL: *(si alza, barcolla, grida verso il municipio)* "Chi è? Chi è, capo? È quello che mi ha messo la valigia sul pianerottolo! Dieci anni fa! E adesso manda uno a darmi venti euro! Venti euro, papà!"
*Alla finestra del municipio una tenda si chiude. Aldo è rimasto in piazza, fermo, con la fascia in mano.*
- ▸ "Andiamo a parlarci. Insieme." → **nome**
- ▸ "Lascia stare. Ti offro un panino da Rosa." → 🏁 **Un panino**

**nome**
ALDO: *(impallidisce sotto l'abbronzatura da cerimonia)* "Non c'è nessun Guglielmo agli atti." *Pausa.* "Agli atti, no." *Si toglie la fascia, la piega in quattro.* "Dieci anni fa. Primo: ha preso i soldi del Comune dal cassetto. Secondo: li ha spesi in quella roba. Terzo: io l'ho messo fuori. Un padre fa quello che deve. Un sindaco, anche di più."
- 🎲 **Convinci 35%** "Vada lì. Due minuti. Senza fascia." · +20 *Ti stima molto* · +15 *Sa di avere una nipote (scena 22)* · −25 *C'è gente in piazza che guarda* → **incontro** / se non riesce → 🏁 **Agli atti, no**
- ▸ "Non dirò niente a nessuno." → 🏁 **Agli atti, no**

**incontro**
*Aldo attraversa la piazza. Si ferma a tre passi dalla panchina, come davanti a una bandiera.*
ALDO: "Guglielmo."
BILL: "...Papà."
*Silenzio lungo. Bill nasconde la lattina dietro la schiena, come un bambino.*
ALDO: "Hai mangiato?"
BILL: "No."
ALDO: "Mh. Da Rosa. Mettilo sul conto del Comune." *Si gira per andare, poi si ferma.* "Il conto del Comune non esiste. Lo pago io."
→ 🏁 **Il conto del Comune**

🏁 **Venti euro**
*Bill prende i soldi, ride, e si sposta di tre metri, sulla panchina accanto. Aldo ti paga lo stesso, senza guardare.*
*Cosa resta:* soldi (Aldo +20, che passano a Bill); Bill ricorda che gli hai dato qualcosa (stima +10); Aldo ricorda un incarico fatto (stima +5).

🏁 **Via dalla piazza**
*Bill se ne va verso la fermata, a testa bassa. Aldo rientra in municipio senza dire grazie.*
*Cosa resta:* ricordo di Bill "mi ha cacciato per conto suo" (stima −25); Aldo ti paga (+20) e ti stima un po' (+5); se Don Livio lo viene a sapere, ti stima meno (voce).

🏁 **Un panino**
BILL: "Un panino. Eh eh. Un panino, capo. Sei il primo, quest'anno."
*Cosa resta:* −5 euro; Bill ti stima (+15); sai il segreto a metà (Bill ti ha urlato chi è: grado "sospetto" forte); Aldo ti stima meno (−10: incarico fallito e scenata in piazza); chi era in piazza ha sentito: parte la voce "il sindaco conosce Bill".

🏁 **Agli atti, no**
ALDO: "Le chiedo di dimenticare questa conversazione. Come si dimentica una pratica in un cassetto."
*Cosa resta:* sai il segreto ("lo so", confessione); se hai promesso, patto di silenzio e fiducia +20; altrimenti Aldo resta sospettoso (+15).

🏁 **Il conto del Comune**
*Cosa resta:* sai il segreto; Aldo e Bill si rivolgono la parola per la prima volta da dieci anni (la stima tra loro sale; Bill pranza ogni tanto all'osteria a spese di Aldo: un'intenzione nuova di Aldo); chi era in piazza l'ha visto (la voce gira, l'autorità del sindaco scricchiola ma il paese lo guarda con altri occhi); Aldo ti stima (+15) e non lo dirà mai; Bill da qui ti chiama per nome (segno `bill_ti_chiama_per_nome`).
---

# Gli altri abitanti (una scena ciascuno)

## 10. Il ponte

`il_ponte` · Ines · segreto `amante_che_non_ce` (I1)

Svelta, affettuosa, decisa; "Madonna santa". Dà del Lei per due battute, poi del tu.

**Quando:** l'Ines ti conosce e ti stima un poco (stima 15), di giorno, fuori casa. **Come comincia:** incontro.

**apre**
INES: "<<Senta|Senti>>... cioè. Tu, dai. Tu giri. Anche di notte, dicono. Hai visto mio marito con qualcuno? Il martedì. Il sabato." *Si stringe il grembiule.* "Madonna santa, non guardarmi così."
- ▸ "Con qualcuno? No." → **nessuno**
- ▸ "Perché non lo segui tu?" → **ponte**
- 🎲 **Inganna 50%** "Sì. Con una donna, giù alla fermata." · +15 *È già gelosa* (sempre) · −15 *Sa che a volte racconti frottole* · −20 *Ernesto ti stima: lei lo sa* → **bugia** / se non riesce → **furba**
- 🔒 "Non va da una donna. Va su alla miniera." *(spenta: "Ti serve sapere dove va Ernesto di notte")* → **verita**

**nessuno**
INES: "Nessuno. Nessuno nessuno?" *Dalla tasca del grembiule tira fuori un foglio: una lista di nomi di donne. Quasi tutti cancellati.* "La Rosa no, è sposata. La Pina ha già i suoi guai. La maestra è troppo giovane." *Sbuffa.* "Anch'io sono troppo giovane, per lui. Infatti."
→ **ponte**

**ponte**
INES: "Ci ho provato. Esco dietro di lui col cappotto sopra la camicia da notte. Arrivo al ponte. E al ponte è buio. Buio come in bocca al lupo. E torno indietro." *Ride, arrabbiata.* "Trentatré anni e ho paura del buio. Ernesto non ha paura di niente. È questo il problema."
- ▸ "La prossima volta lo seguo io." → 🏁 **Gli occhi di Ines**
- 🎲 **Convinci 45%** "Fidati di lui. Uno che torna a casa ogni mattina non scappa." · +20 *Si fida di te* · −15 *Stamattina gli ha trovato gli scarponi bianchi di polvere* (sempre) → 🏁 **Fiducia** / se non riesce → 🏁 **La lista**

**bugia**
INES: *(diventa bianca, poi rossa)* "Alla fermata. Una donna." *Strappa la lista in due, poi in quattro.* "Lo sapevo. Madonna santa, LO SAPEVO."
→ 🏁 **La gelosia**

**furba**
INES: "Alla fermata? Alla fermata c'è Bill e c'è il vento. Tu mi prendi in giro."
→ 🏁 **La lista** (sospetto +10)

**verita**
INES: "Alla miniera. Di notte. A settantaquattro anni, con quelle ginocchia." *Ci pensa.* "A fare cosa? A cercare l'oro?" *Ti guarda negli occhi.* "Tu lo sai, a fare cosa."
- ▸ "Il resto chiedilo a lui." → 🏁 **Dentro la storia**
- ▸ "No. So solo che va lassù." → 🏁 **Dentro la storia**

🏁 **Gli occhi di Ines**
INES: "Davvero? Lo faresti?" *Ti stringe il braccio.* "E poi me lo dici. Tutto. Anche se è brutto. Soprattutto se è brutto."
*Cosa resta:* l'Ines ti chiede di seguire Ernesto (un favore, cioè un suo obiettivo con te: quando torni da lei ha una riga per chiederti "allora?"); fiducia +10.

🏁 **Fiducia**
INES: "Torna ogni mattina. È vero. E porta la legna. E ha le mani fredde come un sasso." *Piega la lista e la rimette in tasca.* "Va bene. Ci provo."
*Cosa resta:* l'Ines smette per un po' di cercare l'amante (umore su); ti stima (+10); la lista resta nella scatola del cucito.

🏁 **La lista**
*Cosa resta:* l'Ines continua a cercare; sai che crede all'amante (grado "lo so" del segreto, confidenza); fiducia +5.

🏁 **La gelosia**
*Cosa resta:* in casa di Ernesto scoppia la gelosia (la stima tra Ines ed Ernesto scende, litigano: lo sentono i vicini); la voce "Ernesto ha l'amante" parte con te come origine; quando Ernesto lo scopre, ricorda che hai mentito su di lui (torto forte).

🏁 **Dentro la storia**
*Cosa resta:* l'Ines sa che Ernesto va alla miniera (entra tra chi sa qualcosa, senza sapere cosa); va a chiederlo a lui (lite in casa, ma senza gelosia); Ernesto sa che gliel'hai detto tu (stima −20); l'Ines ti stima molto (+20).

## 11. La poesia

`la_poesia` · Michele · segreto `poesie` (Mi2)

Quasi muto: "Mh.", "No.", alza le spalle. Perché giri di notte non si sa e non si saprà. Nessuna leva che faccia male: è un bambino.

**Quando:** Michele ti stima molto (stima 50) **oppure** hai trovato il quaderno nel banco (indizio `quaderno_nel_banco`); di giorno, fuori. **Come comincia:** incontro.

**apre**
*Michele si ferma davanti a te. Non dice niente. Ti dà un foglio piegato in quattro. Poi guarda per terra, come se il foglio non l'avesse dato lui.*
- ▸ *(Leggi.)* → **poesia**
- ▸ "Cos'è?" → **cose**
- ▸ *(Mettilo in tasca senza leggerlo.)* → 🏁 **In tasca**

**cose**
MICHELE: "Mh."
→ **poesia**

**poesia**
*Sul foglio, a matita, una calligrafia piccola e diritta:*
> *Sei arrivato con la corriera delle sei*
> *che non porta mai nessuno.*
> *Guardi le case come si guardano le carte*
> *quando non sai ancora il gioco.*
> *La zia aveva le tende gialle.*
> *Le hai lasciate.*
> *Hai fatto bene.*
- ▸ "È bellissima. L'hai scritta tu?" → **tu**
- ▸ *(Leggila ad alta voce.)* → 🏁 **Ad alta voce**
- ▸ "Cosa fai tu, di notte, nel bosco?" → 🏁 **No.**
- 🔒 "Hai scritto anche di tuo padre? Di quando va in montagna di notte?" *(spenta: "Ti serve aver visto il disegno in classe")* → **inventato**

**tu**
MICHELE: "Sì."
*È la parola più corta che gli hai sentito dire. Ma è diversa dalle altre.*
- ▸ "Ne hai scritte altre?" → **quindici**
- ▸ "Grazie, Michele." → 🏁 **Le tende gialle**

**quindici**
MICHELE: *(alza le spalle)* "Quindici." *Pausa.* "Una per uno."
*Tira fuori un altro foglio. Te lo fa leggere, ma non te lo dà.*
> *Il dottore conta i battiti degli altri*
> *per non sentire i suoi.*
> *Nel ripostiglio ha un letto*
> *che non si rifà.*
→ 🏁 **Quindici poesie**

**inventato**
MICHELE: "È inventato." *Ti riprende il foglio dalle mani, lo piega, te lo ridà.* "Questa no. Questa è vera."
→ 🏁 **Le tende gialle**

🏁 **In tasca**
*Cosa resta:* hai la poesia in tasca (oggetto unico, si può leggere quando vuoi); Michele ti stima di più (+5) perché non l'hai letta davanti a lui.

🏁 **Le tende gialle**
*Cosa resta:* la poesia è tua (oggetto unico); sai del quaderno (segreto `poesie`, grado "lo so"); Michele ti stima (+15) e da qui, se ti saluta, ogni tanto ti dice una frase intera.

🏁 **Quindici poesie**
*Cosa resta:* come "Le tende gialle", più mezzo indizio sul segreto del dottore (`bara`): le poesie di Michele sono una strada verso i segreti degli altri. Segno `michele_quindici` (la prossima volta ne fa leggere un'altra).

🏁 **Ad alta voce**
*Michele ti strappa il foglio di mano e scappa. Chi era lì ha sentito.*
*Cosa resta:* parte la voce "Michele sa scrivere più della maestra"; Michele ti stima meno (−20) e per un po' non ti guarda; la poesia non l'hai più.

🏁 **No.**
MICHELE: "No."
*Se ne va. Il foglio te lo lascia.*
*Cosa resta:* la poesia è tua; Michele ricorda la domanda (stima −5). Delle sue notti non si saprà niente, mai.

## 12. L'appuntato è il mio papà

`il_papa_carabiniere` · Nino · segreto `papa_carabiniere` (N1)

Allegro, chiede sempre "perché?", ripete parola per parola quello che dicono i grandi. Dà del tu.

**Quando:** Nino ti conosce, di giorno, in piazza. **Come comincia:** incontro.

**apre**
NINO: "Ehi! Ehi, tu! Tu sei grande, no? I grandi sanno le cose. L'appuntato è il mio papà?" *Fa il saluto militare, storto.* "La mamma dice che il mio papà è sempre in giro con la corriera. Ma la corriera non passa mai. Perché?"
- ▸ "Perché pensi che sia l'appuntato?" → **perche**
- ▸ "Non lo so, Nino. Chiedilo alla mamma." → 🏁 **Chiedi alla mamma**
- 🔒 "Il tuo papà non è l'appuntato." *(spenta: "Ti serve sapere chi è il papà di Nino")* → **verita**

**perche**
NINO: "Perché ha la divisa. I papà hanno la divisa. Quello di Michele ha la barba, che è una divisa uguale. E l'appuntato è triste, e la mamma dice che il mio papà è triste perché non c'è." *Ti tira la manica.* "Me lo chiedi tu? Tu glielo chiedi e io sto dietro."
- ▸ "Un papà non è una divisa, Nino." → 🏁 **Il papà che c'è**
- ▸ "Va bene. Andiamo a chiederglielo." → 🏁 **Il saluto**
- 🎲 **Inganna 60%** "Sì, è lui. Ma è un segreto di Stato. Acqua in bocca." · +20 *È un bambino e ti crede* (sempre) · −20 *La Rosa gli ha detto che i segreti di Stato non esistono* (se Nino ha parlato con Rosa oggi) → 🏁 **Segreto di Stato** / se non riesce → 🏁 **Bugiardo**

**verita**
NINO: "Allora chi è?" *Ti guarda con due occhi enormi.*
- ▸ "Non tocca a me dirtelo." → 🏁 **Il papà che c'è**
- ▸ "È Gigi, quello dell'osteria." → 🏁 **Gigi**

🏁 **Chiedi alla mamma**
*Cosa resta:* Nino va a chiederlo alla Pina (lei, quando ti vede, ha una riga per te: "Chi gli mette in testa queste cose?"); stima di Nino +3.

🏁 **Il papà che c'è**
NINO: "Allora cos'è un papà?" *Ci pensa.* "Uno che c'è. Come la mamma. Va bene." *Se ne va saltando su un piede solo.*
*Cosa resta:* Nino smette per un po' di marciare dietro l'appuntato (segno `nino_smette`); ti stima (+10); la Pina, se lo viene a sapere, ti è grata (+10).

🏁 **Il saluto**
*Nino marcia fino alla caserma. Tu dietro. Cuccurullo apre, vede Nino che fa il saluto, guarda te.*
*Cosa resta:* parte la voce "Nino dice che il papà è un carabiniere", con te dentro; l'appuntato è imbarazzato (stima −5 per te); la Pina è furiosa con te (stima −15).

🏁 **Segreto di Stato**
NINO: *(sottovoce, a tutta la piazza)* "Acqua in bocca. Acqua in bocca!"
*Cosa resta:* Nino lo racconta a tutti "in segreto" (voce, con te come origine); quando un giorno saprà la verità, ricorderà la tua bugia (torto, raddoppiato perché è un bambino); la Pina e l'appuntato ti stimano meno.

🏁 **Bugiardo**
NINO: "Bugiardo! I segreti di Stato non esistono. Lo dice la Rosa. La Rosa dice che esistono solo i segreti di paese, e che durano un giorno."
*Cosa resta:* Nino ti stima meno (−5) e lo ripete in giro ("quello dice le bugie").

🏁 **Gigi**
*Nino resta fermo. Poi corre via verso l'osteria.*
*Cosa resta:* il segreto di Gigi esce (`padre_nino`): Nino lo dice a tutti, a cominciare da Rosa; Rosa butta fuori Gigi per qualche giorno, la Pina non parla con nessuno. Il paese ricorda che sei stato tu a dirlo a un bambino (fatto grave per il paese, peso doppio); Gigi e la Pina ti odiano (stima −60).

## 13. La busta del mese

`la_busta_del_mese` · Gigi · segreto `padre_nino` (G1) · **con la Pina**

Gigi: barzellette che non fanno ridere, "ai miei tempi", la storia della trota, ride da solo. Dà del tu.

**Quando:** i primi giorni del mese, al negozio, se ci sono la Pina dietro il banco e Rosa a fare la spesa (tutte e due presenti) e Gigi entra. **Come comincia:** incontro: Gigi ti prende da parte, accanto agli scaffali.

**apre**
GIGI: "Ehi, giovane! La sai quella della trota che entra in banca? No? Neanch'io, ho dimenticato il finale. Ah ah." *Lancia un'occhiata a Rosa, che sceglie i barattoli con molta attenzione.* "Senti, fammi un piacere. Dalla alla Pina, questa. È il conto dei salami. Rosa ha... da fare." *Una busta gonfia, chiusa con lo scotch.*
- ▸ "Va bene, gliela do io." → **banco**
- ▸ "Il conto dei salami, chiuso con lo scotch?" → **salami**
- ▸ "Dagliela tu. È lì." → 🏁 **Niente favore**
- 🔒 "È per Nino, vero?" *(spenta: "Ti serve sapere chi è il papà di Nino")* → **padre**

**salami**
GIGI: "I salami sono cari, giovane. Il salame è come la vita: non sai mai quanto grasso c'è dentro finché non tagli. Ah ah." *Non ride nessuno, neanche lui.* "Allora? Me lo fai, 'sto piacere?"
- ▸ "Va bene." → **banco**
- ▸ *(Sbircia nella busta, voltato verso lo scaffale.)* → **sbirciata**

**sbirciata**
*Dentro ci sono trecento euro e un biglietto: "Per le scarpe di N. Non dirgli niente. G."*
- ▸ *(Richiudila.)* → **banco**
- ▸ *(Mettila in tasca ed esci.)* → 🏁 **La busta sparita**

**banco**
*La Pina conta le uova. Vede la busta e smette di contare a sette. Rosa è a due metri.*
- ▸ *(Posala sul banco, sotto il quaderno.)* → **pina**
- 🎲 **Inganna 55%** *(Ad alta voce, per Rosa.)* "Pina, il conto dei salami dell'osteria!" · +15 *Rosa è distratta dai barattoli* · −20 *Rosa sente tutto, sempre* (sempre) → **pina** / se non riesce → **rosa**

**rosa**
ROSA: "I salami? Tesoro, i salami li pago io, il martedì. Li pago io, li pago." *Guarda la busta. Guarda Gigi. Gigi guarda la trota che non c'è.*
→ 🏁 **I salami del martedì**

**pina**
PINA: "Ah. Sì. Il conto. Certo." *La infila sotto il quaderno senza aprirla.* "<<Lei|tu>> non ha visto niente, vero? Né la busta né il... salame."
- ▸ "Niente di niente." → 🏁 **Il postino**
- 🔒 "Trecento euro di salame, Pina?" *(spenta: "Ti serve sapere cosa c'è nella busta")* → **padre**

**padre**
GIGI: *(a voce bassissima; per la prima volta non fa una battuta)* "Abbassa la voce." *Guarda Rosa.* "Dieci anni fa. Una sera sola. La Pina era sola, io ero stupido. Bruno l'ha capito e se n'è andato. Rosa non lo sa. Non lo deve sapere. Mai." *Pausa.* "Ogni mese, per le scarpe e i quaderni. E lui crede che il papà sia l'appuntato, pensa te. Ah ah." *La risata gli si rompe a metà.*
- ▸ "Non dico niente. A nessuno." → 🏁 **Il postino**
- 🎲 **Intimidisci 45%** "Rosa è a due metri. Mi sa che le interessa." · +15 *Rosa è a portata di voce* (sempre, qui) · +20 *Hai visto la foto di Gigi bambino* · −15 *Ha paura, ma ha più paura per Nino* (sempre) → 🏁 **Consumazioni gratis** / se non riesce → 🏁 **La trota**
- 🎲 **Convinci 25%** "Dovresti passare più tempo con Nino. Anche senza dirgli niente." · +20 *Si fida di te* · −20 *Rosa lo vedrebbe* (sempre) → 🏁 **Lo zio Gigi** / se non riesce → 🏁 **Il postino**

🏁 **Il postino**
*Cosa resta:* Gigi e la Pina ti sono grati (fiducia +10 tutti e due, +20 Gigi se sai il segreto); se sai, patto di silenzio su `padre_nino`; segno `gigi_postino`: il mese dopo Gigi te lo richiede.

🏁 **Niente favore**
GIGI: "Ai miei tempi i favori si facevano senza domande. Va be', ai miei tempi c'era la guerra. No, quella era di mio padre. Ah ah."
*Cosa resta:* stima di Gigi −3; hai visto la busta (indizio `busta_alla_pina`, debole).

🏁 **La busta sparita**
*Cosa resta:* hai trecento euro rubati (furto di soldi con padrone: se si scopre, è un furto come gli altri); Gigi crede che la Pina l'abbia avuta, la Pina aspetta una busta che non arriva: tra i due cala la stima; sai il segreto a metà (il biglietto, grado "sospetto" forte).

🏁 **I salami del martedì**
*Cosa resta:* Rosa ha un sospetto (la stima di Rosa per Gigi cala; parte da lei la voce "Gigi passa soldi alla Pina"); Gigi ce l'ha con te (−20) perché l'hai detto forte; il segreto è più vicino a uscire.

🏁 **Consumazioni gratis**
GIGI: "All'osteria non paghi più. Mai. Ma non venire quando c'è la Rosa a cassa, che si accorge."
*Cosa resta:* patto di ricatto; all'osteria mangi e bevi gratis (quando c'è Gigi); ricordo "mi ha ricattato" (pesantissimo); stima di Gigi −50; la Pina lo viene a sapere da Gigi (stima −30).

🏁 **La trota**
GIGI: "Dillo. Dillo pure. Poi ti racconto la storia della trota tutte le sere per vent'anni. È la mia vendetta. Ah ah." *Non ride.*
*Cosa resta:* ricordo "mi ha minacciato" (forte); stima −30; Gigi avvisa la Pina di non fidarsi di te (intenzione).

🏁 **Lo zio Gigi**
*Cosa resta:* patto di silenzio; Gigi si dà un'intenzione verso Nino (lo porta a pescare, gli regala caramelle: il paese lo nota, ed è un indizio in più per chi guarda); fiducia +25.

## 14. Il mare

`il_mare` · Rosa · segreto `malattia_rosa` (R2)

Un fiume di parole: "tesoro", "Madonna santa", "detto tra noi", ripete le cose due volte, conta sempre i soldi, sogna il mare. Dà del tu.

**Quando:** a osteria chiusa (23–1), se Rosa ti stima (stima 40) e hai visto la sua cartella in ambulatorio o le pastiglie nel cassetto (indizi `cartella_di_rosa`, `pastiglie_nel_cassetto`), **oppure** se ti stima molto (stima 70). **Come comincia:** incontro: dalla finestra illuminata ti fa segno di entrare.

**apre**
*L'osteria è chiusa. Rosa conta le monete sul banco, in pile da dieci. Accanto alla cassa, una scatola di pastiglie aperta.*
ROSA: "Tesoro, entra, entra. Chiudi la porta. Chiudi, chiudi. Siediti. Sai fare i conti? Io li so fare, ma stasera tornano sempre uguali e il numero non mi piace."
- ▸ "Che conti sono?" → **conti**
- ▸ "Quelle pastiglie sono tue?" → **pastiglie**
- 🔒 "Ho visto la tua cartella, dal dottore." *(spenta: "Ti serve sapere della malattia di Rosa")* → **cartella**

**conti**
ROSA: "Quanto vale un'osteria con sei tavoli, una stufa che tira male e un marito che racconta la storia della trota? Detto tra noi. Detto tra noi, eh." *Ti spinge un foglio: "Società Alpi Ristorazione. Offerta: 140.000."* "Ne vogliono fare un agriturismo. Con la piscina. Una piscina a Pianvecchio, Madonna santa. Ci geleremmo dentro."
- ▸ "Vuoi vendere? Perché?" → **pastiglie**
- ▸ "Gigi lo sa?" → **gigi**

**pastiglie**
ROSA: *(chiude la scatola, troppo tardi)* "Vitamine. Per la memoria. Che con tutto quello che so, tesoro, una memoria buona ci vuole." *Silenzio. Una pila da dieci cade.* "No. Non sono vitamine."
→ **cartella**

**cartella**
ROSA: "Il dottore dice sei mesi, un anno. Il dottore dice anche di avere un tumore al mignolo da vent'anni, quindi." *Ride, e la risata le fa male.* "Il mercoledì vado a Torino. Dico dalla sarta. Ho più vestiti dalla sarta io che la regina d'Inghilterra, e non ne ho mai visto uno." *Raccoglie le monete.* "Vendo l'osteria, metto i soldi in banca, e Gigi resta sistemato. Lui non sa fare niente, tesoro. Sa fare le barzellette. Con le barzellette non si mangia."
- ▸ "Non lo dirò a nessuno." → 🏁 **Il mare**
- ▸ "Devi dirlo a Gigi." → **gigi**
- 🎲 **Intimidisci 50%** "Il paese sarebbe curioso di sapere dove vai il mercoledì." · +15 *Hai visto la cartella* · −20 *È una donna che non si fa mettere i piedi in testa* (sempre) → 🏁 **Il prezzo** / se non riesce → 🏁 **Fuori dalla mia osteria**

**gigi**
ROSA: "Gigi." *Guarda le scale: di sopra, Gigi russa.* "Se glielo dico, smette di ridere. È l'unica cosa che fa bene, ridere. Male, ma la fa."
- 🎲 **Convinci 35%** "Ha il diritto di saperlo. E tu hai il diritto di non essere sola." · +20 *Si fida di te* · +10 *Stasera è stanca* (sempre) · −15 *È orgogliosa* (sempre) → 🏁 **Glielo dico domani** / se non riesce → 🏁 **Il mare**
- ▸ "Allora lo sappiamo in due." → 🏁 **Il mare**

🏁 **Il mare**
ROSA: "In due. Detto tra noi. Detto tra noi." *Ti versa un bicchiere che non ti fa pagare.* "Sai cosa vorrei? Vedere il mare. Una volta. Gigi dice che il mare è come il lago, ma più salato. Gigi non l'ha mai visto neanche lui."
*Cosa resta:* sai il segreto (confessione); patto di silenzio; fiducia profonda (+30); Rosa da qui ti racconta quello che sa degli altri ("detto tra noi"), anche quello che legge nella posta.

🏁 **Glielo dico domani**
*Cosa resta:* Rosa si dà l'obiettivo di dirlo a Gigi: Gigi lo sa, per qualche giorno non fa barzellette (il paese se ne accorge), poi la voce gira e il paese si stringe attorno a lei (il polso: coesione su); Rosa e Gigi ti sono grati (fiducia +25 tutti e due).

🏁 **Il prezzo**
ROSA: "Quanto? Dimmi quanto, tesoro, che io i conti li so fare." *Ti conta i soldi davanti, uno per uno, guardandoti.*
*Cosa resta:* patto di ricatto (soldi); ricordo "mi ha ricattato" (pesantissimo). Ricattare una malata è una vigliaccata: se si sa, il paese ti volta le spalle (il fatto pesa come un fatto grave nelle voci).

🏁 **Fuori dalla mia osteria**
ROSA: "Fuori. Fuori dalla mia osteria. E domani lo racconto io, al paese, prima di te. Così almeno lo racconto bene."
*Cosa resta:* Rosa dice lei stessa della malattia (il segreto esce come confessione sua, la leva non vale più); il paese si stringe attorno a lei e sa che l'hai minacciata (stima del paese per te giù); Rosa non ti serve più.

## 15. Il quaderno

`il_quaderno` · la Pina · segreto `quaderno_debiti` (P1)

Conta a voce alta, diminutivi, "e poi? cos'altro?", sa cosa ha comprato ognuno. Dà del Lei ai clienti, del tu a chi conosce.

**Quando:** al negozio, se le devi dei soldi (il quaderno dei debiti arriva con la 0.11; fino ad allora, se le hai chiesto di segnare). **Come comincia:** al saluto.

**apre**
PINA: "Eccola! Proprio <<lei|te>> cercavo. Uno, due, tre..." *Apre un quaderno a righe sul banco e ci batte sopra la matita.* "Il conto. Pane, salamino, due mele, la candela. Quattordici euro e quaranta. E poi? Cos'altro? Niente. Quattordici e quaranta."
- ▸ *(Paga.)* → 🏁 **Pagato**
- ▸ "Quattordici? A me tornava tredici." → **conto**
- 🔒 "Mi fa vedere l'altro quaderno? Quello sotto il banco." *(spenta: "Ti serve aver visto i due quaderni")* → **due**

**conto**
PINA: "Tredici? Tredici e quaranta? No, no. Uno, due..." *Conta sulle dita, ricomincia.* "C'è la candela. La candela l'ha presa? L'ha presa, l'ha presa."
- ▸ "Mi fa vedere il quaderno?" → **quaderno**
- 🎲 **Convinci 45%** "La candela me l'ha regalata lei, Pina. Ha detto: per la casa della zia." · +20 *Ti vuole bene* · +10 *È di buon umore* · −15 *Le devi già altri soldi* → 🏁 **Uno sconto** / se non riesce → 🏁 **Pagato**

**quaderno**
*Pane 2,10. Salamino 4,20. Mele 1,80. Candela 5,00. Totale: 13,10. E accanto, in piccolo, a matita: "+10%".*
PINA: "Sono gli interessi, tesoro. Li fanno tutti. In città li chiamano... spread."
- ▸ "Gli interessi su un debito di due giorni?" → **due**
- ▸ *(Paga.)* → 🏁 **Pagato**

**due**
*Sotto il banco ci sono due quaderni uguali. In uno i conti di tutto il paese. Nell'altro gli stessi conti, un dieci per cento più bassi.*
PINA: *(chiude il cassetto con l'anca)* "Quello è il quaderno della brutta. Come a scuola: la brutta e la bella." *Pausa.* "Va be'. Il dieci per cento. Non è per i soldi. I soldi... lasciamo stare i soldi." *Si morde il labbro, come se avesse detto troppo.*
- ▸ "Nel mio conto lo togli e non dico niente." → 🏁 **La bella copia**
- 🎲 **Intimidisci 55%** "Ridai il dieci per cento a tutti. Da domani." · +20 *Hai visto i due quaderni con i tuoi occhi* · −15 *Ha un figlio da crescere da sola* (sempre) → 🏁 **Il dieci per cento** / se non riesce → 🏁 **Il quaderno chiuso**

🏁 **Pagato**
PINA: "Grazie, grazie! Uno, due... tutto giusto. E poi? Cos'altro?"
*Cosa resta:* −14,40 euro; stima +3. Se c'è il segno `livio_dichiarato` (scena 6), aggiunge: "Senta... il prete. Ha una calligrafia bella, vero? Niente. Non ho detto niente."

🏁 **Uno sconto**
PINA: "Ah. L'ho detto io? Va be'. Tredici e quaranta. Ma la prossima candela la paga, eh."
*Cosa resta:* −13,40 euro; la Pina ti stima (+5); un indizio debole sui conti (`somme_a_matita`).

🏁 **La bella copia**
*Cosa resta:* sai il segreto (`quaderno_debiti`, "lo so"); patto di silenzio; i tuoi conti da qui sono quelli veri; la Pina si fida di te (+15) e, siccome tiene e non sparge, tiene anche per te.

🏁 **Il dieci per cento**
*Cosa resta:* la Pina ridà a tutti il dieci per cento (un obiettivo suo, su più giorni): il paese se ne accorge e parte la voce "la Pina sbagliava i conti a suo favore"; patto di ricatto; stima −20; il negozio per qualche giorno è più vuoto.

🏁 **Il quaderno chiuso**
PINA: "No." *Chiude il quaderno. Lo riapre. Scrive qualcosa accanto al tuo nome.* "Più venti per cento. Spread."
*Cosa resta:* ricordo "mi ha minacciato" (medio); stima −20; i tuoi conti costano di più (finché non fai pace).
## 16. La bicicletta

`la_bicicletta` · Giulia · segreto `viale_monza` (Gi3)

Parla veloce: "cioè", "tipo", "praticamente", inglese del lavoro, ironia sul paese. Dà del tu a tutti.

**Quando:** di notte (22–2), in piazza, se hai letto il ritaglio di giornale (indizio `ritaglio_viale_monza`) o l'hai vista spaventarsi per una bicicletta (`paura_della_bicicletta`). **Come comincia:** al saluto.

**apre**
*Giulia è sulla panchina col portatile chiuso sulle ginocchia. Contro la fontana c'è la bicicletta di Nino, rossa, con il campanello storto. Giulia non la guarda. La guarda tantissimo.*
GIULIA: "Ehi. Cioè, ciao. Non riesco a dormire, tipo da tre anni. Praticamente sono in modalità notturna. Tu? Insonnia o vita sociale? Qui la vita sociale è Bill."
- ▸ "Va tutto bene?" → **bene**
- ▸ "Perché guardi quella bicicletta?" → **bici**
- 🔒 "Viale Monza, Giulia." *(spenta: "Ti serve aver letto il ritaglio di giornale")* → **monza**

**bene**
GIULIA: "Benissimo. Top. Cioè, lavoro da remoto, mi hanno promossa, il paese è super instagrammabile..." *Il vento fa tintinnare il campanello della bici. Lei sobbalza.* "Cristo. Scusa. È il vento. Lo so che è il vento."
→ **bici**

**bici**
GIULIA: "Non la guardo. Cioè, la guardo perché è vintage, il rosso è un colore molto..." *Si ferma.* "Sai qual è il rumore che non ti togli più dalla testa? Un campanello che suona mentre cade. Fa tipo dlin. E poi basta."
- 🎲 **Convinci 40%** "Puoi dirmelo. Resta qui." · +25 *Si fida di te* · +10 *È notte ed è stanca* (sempre) · −15 *Ti ha visto parlare con l'appuntato* → **monza** / se non riesce → 🏁 **Modalità notturna**
- ▸ "Ti lascio in pace." → 🏁 **Modalità notturna**

**monza**
GIULIA: *(un silenzio lunghissimo; poi tutto d'un fiato)* "Viale Monza, Milano, tre anni fa. Avevo bevuto due spritz, tre, non lo so. Lui era in bici senza luci. Cioè, non è una scusa. Ho sentito il colpo, ho visto la bici per terra nello specchietto e ho schiacciato. Ho schiacciato e basta." *Stringe il portatile.* "È ancora in coma. Si chiama Davide, ha trentun anni come me. Ogni mattina guardo il sito dell'ospedale. Ogni mattina c'è ancora."
- ▸ "Non lo dirò a nessuno." → 🏁 **Davide**
- 🎲 **Convinci 30%** "Vai dai carabinieri. Non da Cuccurullo: a Milano. Prima che ti trovino loro." · +20 *Si fida di te* · +15 *Ti ha appena detto il suo nome* (sempre, qui) · −20 *Ha paura* (sempre) → 🏁 **La lettera all'avvocato** / se non riesce → 🏁 **Davide**
- 🎲 **Intimidisci 60%** "Il mio silenzio costa." · +20 *Hai il ritaglio in tasca* · −10 *Non ha più niente da perdere* (sempre) → 🏁 **Il portatile** / se non riesce → 🏁 **Almeno finisce**

🏁 **Modalità notturna**
GIULIA: "Okay. Cioè, grazie. Buonanotte. Io resto qui ancora un po', tipo per sempre."
*Cosa resta:* stima +5; il sospetto sul segreto cresce (rivedi la scena della bici: indizio `paura_della_bicicletta`).

🏁 **Davide**
GIULIA: "Grazie. Sei la prima persona a cui lo dico. Cioè, la seconda: la prima è stata la bici di Nino, ma non conta."
*Cosa resta:* sai il segreto (confessione); patto di silenzio; fiducia +30; Giulia da qui ti dice anche la verità sul lavoro (il segreto `promozione_finta` passa a "lo so").

🏁 **La lettera all'avvocato**
GIULIA: "Okay. Okay. Scrivo all'avvocato. Domani. Cioè, stanotte, che se aspetto domani non lo faccio."
*Cosa resta:* Giulia si dà l'obiettivo di costituirsi: scrive all'avvocato, aspetta la risposta, è più tranquilla (umore su, meno paura delle biciclette); sai il segreto; fiducia +35. Dopo qualche giorno prende la corriera per Milano e non torna (decisione dell'utente: ogni cosa ha le sue conseguenze).

🏁 **Il portatile**
GIULIA: "Costa? Con cosa ti pago, genio? Mi hanno licenziata. Il lavoro da remoto è una pagina che non si aggiorna da quattro mesi." *Ti mette il portatile in mano.* "Tieni. È l'unica cosa che ho che vale qualcosa. Dentro c'è un romanzo dove muore Ernesto. Non leggerlo."
*Cosa resta:* il portatile di Giulia (oggetto unico: dentro, il giallo con i nomi veri, segreto `giallo`); patto di ricatto; ricordo "mi ha ricattato" (pesantissimo); stima −60; sai anche del licenziamento.

🏁 **Almeno finisce**
GIULIA: "Fallo. Dillo. Davvero. Almeno finisce."
*Cosa resta:* ricordo "mi ha minacciato" (forte); stima −50; Giulia smette di dormire del tutto e si chiude in casa per giorni (umore a terra). La leva resta, ma lei non ha più paura di te.

## 17. Ginevra dice di no

`ginevra_dice_di_no` · Ottavio · segreto `lettere_di_toni` (O2)

Parla pochissimo, taglia le frasi, saluta a metà; mette in mezzo le bestie e la capra Ginevra; dice cose storte che poi hanno senso. Dà del tu. È il portalettere.

**Quando:** hai trovato il sacco di lettere nel fienile (indizio `sacco_di_lettere`); alla stalla, con Ginevra. **Come comincia:** con una riga: *"Ho trovato un sacco di lettere nel tuo fienile."*

**apre**
OTTAVIO: "Il sacco." *Guarda Ginevra. Ginevra mastica.* "Mh. Non è un sacco. È posta. Ferma."
- ▸ "Posta ferma?" → **ferma**
- ▸ "Sono lettere per Tóni. Alcune di tre anni fa." → **toni**
- 🔒 "C'è anche la pensione di Tóni, lì dentro." *(spenta: "Ti serve aver guardato le buste")* → **pensione**

**ferma**
OTTAVIO: "La posta va. La posta sta. Questa sta." *Gratta Ginevra tra le corna.* "Ginevra dice: la baita è lontana. Due ore su. Due giù. Per uno che non saluta."
→ **toni**

**pensione**
OTTAVIO: *(si fa scuro)* "La pensione." *Silenzio.* "Non lo sapevo. Non le apro. Io non apro. Io tengo." *Guarda il sacco come se l'avesse appena visto.* "Tre anni. Boia."
→ **toni** (le righe che seguono partono più facili: Ottavio si sente in colpa)

**toni**
OTTAVIO: "Tóni. Mh." *Sputa una pagliuzza.* "Trent'anni fa ha detto che le mie capre puzzano. Davanti all'osteria. Le mie capre." *Ginevra bela.* "Lei se lo ricorda. Non questa. Quella di prima. Ma se lo ricorda lo stesso."
- 🎲 **Convinci 40%** "Chiedi a Ginevra. Secondo me dice di portarle." · +20 *Si fida di te* · +20 *Ha saputo della pensione* · −15 *Odia la salita* (sempre) → 🏁 **Ginevra dice di sì** / se non riesce → **no**
- ▸ "Allora gliele porto io." → 🏁 **Il postino sei tu**
- 🎲 **Intimidisci 50%** "Tenere la posta degli altri è un reato. Lo sai?" · +15 *Evita l'appuntato da sempre* (sempre) · −10 *Ginevra ti guarda male* (sempre, è una capra) → 🏁 **Posta a domicilio** / se non riesce → 🏁 **Ginevra ti guarda storto**

**no**
OTTAVIO: *(si china verso Ginevra, ascolta)* "Ginevra dice di no."
- ▸ "Allora gliele porto io." → 🏁 **Il postino sei tu**
- ▸ "Ginevra è una capra, Ottavio." → 🏁 **Ginevra ti guarda storto**

🏁 **Ginevra dice di sì**
OTTAVIO: "Mh. Dice di sì." *Si carica il sacco in spalla.* "Domani. Su. Due ore. Se mi saluta, lo saluto."
*Cosa resta:* Ottavio si dà l'obiettivo di portare il sacco alla baita: lui e Tóni si parlano dopo trent'anni (la lite c'è, ma finisce davanti a un bicchiere: la stima tra i due sale); Tóni scopre che qualcuno gli scriveva ancora; fiducia di Ottavio +15.

🏁 **Il postino sei tu**
OTTAVIO: "Tu. Su. Due ore." *Ti dà il sacco.* "Non dirgli da dove viene. O diglielo. Ginevra dice che è uguale."
*Cosa resta:* il sacco è tuo (oggetto, pesante). Quando lo dai a Tóni, Tóni ti stima molto (+25) e chiede da dove viene: se glielo dici è guerra tra Tóni e Ottavio (stima tra i due giù, voce in paese); se no, Ottavio ti è in debito.

🏁 **Posta a domicilio**
OTTAVIO: "Mh. La tua posta te la porto in casa. Anche quella degli altri, se vuoi leggerla." *Pausa.* "No. Quella no."
*Cosa resta:* patto di ricatto; Ottavio ti fa favori quando glieli chiedi (un suo obiettivo a richiesta); ricordo "mi ha minacciato" (medio); stima −25.

🏁 **Ginevra ti guarda storto**
*Ginevra smette di masticare e ti fissa. Ottavio pure.*
*Cosa resta:* stima −15; Ottavio ti saluta solo a metà, da qui, anche peggio di prima; il sacco resta nel fienile (puoi sempre prenderlo da solo).

## 18. La posta di oggi

`la_posta_di_oggi` · Chiara · segreto `trasferimento` (Ch1)

Entusiasta, corregge l'italiano di tutti, cita i poeti a metà. Passa al tu presto.

**Quando:** porti addosso la lettera del Provveditorato (oggetto preso dal cassetto dell'osteria, indizio `lettera_del_provveditorato`) **oppure** Chiara ti stima (stima 30) e ti chiede della posta; di giorno. **Come comincia:** al saluto.

**apre**
CHIARA: "Ciao! Hai visto se è passato Ottavio? Cioè: 'hai visto se Ottavio è passato', suona meglio. C'è posta per me? Lo chiedo a tutti, lo so. Sono come Penelope, ma con meno pretendenti." *Ride. Guarda le tue mani.*
- ▸ "Aspetti una lettera importante?" → **aspetta**
- ▸ "No, niente posta." → **aspetta**
- 🔒 *(Dalle la lettera.)* "C'è questa. Era all'osteria, in un cassetto." *(spenta: "Ti serve avere la lettera")* → **lettera**

**aspetta**
CHIARA: "Ho chiesto il trasferimento. A Torino." *Abbassa la voce.* "Non dirlo al sindaco. Se la maestra se ne va, la scuola chiude. Ma qui la sera non c'è niente. Solo il campo del telefono, in piazza, e io ci sto fino a tardi." *Sospira.* "Il naufragar m'è dolce... no. Non m'è dolce per niente."
- 🔒 *(Dalle la lettera.)* "Forse è questa." *(spenta: "Ti serve avere la lettera")* → **lettera**
- ▸ "Spero che arrivi presto." → 🏁 **Penelope**

**lettera**
CHIARA: *(apre, legge, rilegge)* "'Accolta. Presa di servizio dal primo del mese.'" *Guarda la data.* "Il primo del mese scorso." *Alza la testa.* "In un cassetto. All'osteria. Di chi è il cassetto?"
- ▸ "Della Rosa." → **rosa**
- 🎲 **Inganna 50%** "Non lo so. L'ho trovata per terra." · +15 *È troppo felice per pensarci* (sempre) · −15 *Sa che Rosa tiene la posta* → **decidi** / se non riesce → **rosa**

**rosa**
CHIARA: "La Rosa. La Rosa! Ogni mattina le dico 'buongiorno, c'è posta?' e lei: 'niente, tesoro'. E me la teneva nel cassetto." *È tutta rossa.* "Lo sai perché? Perché se chiude la scuola, l'osteria perde i pranzi dei bambini. I pranzi!"
→ **decidi** (segno `chiara_contro_rosa`)

**decidi**
CHIARA: "E adesso? Devo partire. Cioè: posso partire. Il verbo giusto è 'posso'." *Guarda la scuola, piccola, con le finestre basse.* "Là dentro ci sono sette bambini. Michele, che scrive meglio di me. Nino, che chiede perché."
- ▸ "Vai. È la tua vita." → 🏁 **Torino**
- 🎲 **Convinci 45%** "Resta. Quei bambini hanno bisogno di te. E qualcuno qui ti vuole bene." · +20 *Ti stima molto* · +15 *Ha un legame forte con qualcuno del paese* · −20 *È arrabbiata con la Rosa* → 🏁 **Resto, per ora** / se non riesce → 🏁 **Torino**
- ▸ "Pensaci qualche giorno." → 🏁 **Il primo del mese**

🏁 **Penelope**
*Cosa resta:* sai del trasferimento (grado "lo so", confidenza); fiducia +5; Chiara da qui ti chiede ogni giorno se c'è posta, e ha una riga in più quando gliela porti.

🏁 **Torino**
CHIARA: "Torino. 'E quindi uscimmo a riveder le stelle.' Lì non si vedono, ma va be'."
*Cosa resta:* Chiara si dà l'obiettivo di partire (fra qualche giorno, con la corriera); senza maestra la scuola chiude (Aldo e il paese ne parlano, il polso va giù); se c'è il segno `chiara_contro_rosa`, prima di partire litiga con Rosa in piazza. Ti è grata (+20). (La partenza vale per sempre: decisione dell'utente.)

🏁 **Resto, per ora**
CHIARA: "Per ora. 'Per ora' è un avverbio bellissimo. Non promette niente."
*Cosa resta:* Chiara resta; tiene la lettera nel cassetto suo (segno `chiara_resta`); fiducia +20; se c'è il segno `chiara_contro_rosa`, con Rosa non si parla per giorni.

🏁 **Il primo del mese**
*Cosa resta:* la lettera ce l'ha lei; decide da sola nei giorni dopo (resta se ha legato con qualcuno, se no parte: la regola della storia approvata); fiducia +10.

## 19. L'ultimo esame

`l_ultimo_esame` · Ettore · segreto `specializzazione` (Et1)

Latinorum, prognosi cupe ("vedremo, vedremo"), ipocondriaco: parla dei suoi sintomi più che di quelli degli altri. Dà del Lei.

**Quando:** in ambulatorio, in orario di visita, se hai guardato bene il diploma (indizio `diploma_anno_sbagliato`) o hai letto la lettera del cugino (`lettera_del_cugino`). **Come comincia:** con una riga: *"Dottore, una domanda sul suo diploma."*

**apre**
ETTORE: "Il diploma. *Doctor in Medicina et Chirurgia.* Bello, vero? La cornice è di noce. Mi è costata più di..." *Si tocca il polso.* "Ha sentito? Un'extrasistole. Vedremo. Vedremo."
- ▸ "Dove si è laureato?" → **dove**
- 🔒 "Sul diploma c'è scritto nato nel 1962. Lei ha cinquantasei anni." *(spenta: "Ti serve aver guardato bene il diploma")* → **confessa**
- 🔒 "Suo cugino rivuole indietro la laurea." *(spenta: "Ti serve aver letto la lettera del cugino")* → **confessa**

**dove**
ETTORE: "A Pavia. *Alma mater.* Una città nebbiosa: ci ho preso una bronchite cronica che ho ancora. Senta." *Tossisce, con competenza.* "Perché me lo chiede?"
- 🎲 **Inganna 45%** "La zia diceva che lei era il miglior medico della valle. Volevo sapere dove si diventa così." · +20 *È vanitoso* (sempre) · −10 *Hai già fatto domande strane in ambulatorio* → **vanita** / se non riesce → 🏁 **Vedremo**
- ▸ "Curiosità. Buona giornata, dottore." → 🏁 **Vedremo**

**vanita**
ETTORE: "Il migliore della valle. Ah, sua zia. Una donna con un fegato splendido." *Si gonfia.* "Pavia, sì. Tutta. Tutta tranne... un esamino. Una formalità." *Si sgonfia.* "Ho detto esamino?"
→ **confessa**

**confessa**
ETTORE: *(si siede; si misura la pressione da solo, per abitudine)* "Centosessanta su cento. Lo sapevo." *Toglie il bracciale.* "Anatomia patologica. L'ultimo esame. Mi sono presentato tre volte. La terza sono svenuto davanti al cadavere. Il cadavere stava meglio di me." *Guarda il diploma.* "Mio cugino si chiama come me, Ettore Benvenuti, del Sessantadue. Fa il dermatologo a Novara. Io ho fatto questo. Trent'anni di visite. Nessuno è morto per colpa mia. Quasi nessuno."
*Alle sue spalle la porta del ripostiglio è socchiusa. Dentro, nel buio, qualcosa di lungo e lucido.*
- ▸ "Nessuno lo saprà." → 🏁 **Cartella chiusa**
- 🎲 **Convinci 30%** "Dia l'ultimo esame. A Pavia si può ancora." · +20 *Si fida di te* · −20 *Ha il terrore dei cadaveri* (sempre) → 🏁 **Anatomia patologica** / se non riesce → 🏁 **Cartella chiusa**
- 🎲 **Intimidisci 55%** "Visite gratis. Per sempre." · +20 *Hai la lettera del cugino* · +10 *È ipocondriaco e si spaventa facilmente* (sempre) → 🏁 **Visite gratis** / se non riesce → 🏁 **Mors tua**
- 🔒 "E quella cassa nel ripostiglio, dottore?" *(spenta: "Ti serve aver visto cosa c'è nel ripostiglio")* → **bara**

**bara**
ETTORE: "Quella? È un armadio per le lenzuola. Orizzontale." *Pausa.* "Va bene. È una bara. Di noce, come la cornice. Ci dormo, ogni tanto, per abituarmi. A una certa età bisogna prendere le misure." *Ride, sollevato, per la prima volta.* "Almeno quella è mia."
→ 🏁 **Le misure**

🏁 **Vedremo**
ETTORE: "Vedremo. Vedremo." *Ti accompagna alla porta tenendosi il fegato.*
*Cosa resta:* sospetto di Ettore +10; il segreto resta da scoprire.

🏁 **Cartella chiusa**
*Cosa resta:* sai il segreto (confessione); patto di silenzio; fiducia +25; Ettore ti cura con più attenzione di tutti (e ti racconta i suoi sintomi più di tutti).

🏁 **Anatomia patologica**
ETTORE: "L'ultimo esame. A cinquantasei anni. Con le extrasistoli." *Si alza, guarda lo scheletro di plastica nell'angolo.* "Mario, da stasera si studia."
*Cosa resta:* Ettore si dà l'obiettivo di studiare (la sera, in ambulatorio, col libro e lo scheletro; un giorno, forse, prende la corriera per Pavia); sai il segreto; fiducia +30.

🏁 **Visite gratis**
ETTORE: "Gratis. *Gratis et amore Dei.* Senza l'amore, nel suo caso."
*Cosa resta:* patto di ricatto (visite e cure gratis); ricordo "mi ha ricattato" (pesantissimo); stima −40.

🏁 **Mors tua**
ETTORE: "Lo dica. Così chiudono l'ambulatorio e io finalmente mi riposo. *Mors tua, vita mea.* O il contrario, non ricordo."
*Cosa resta:* ricordo "mi ha minacciato" (forte); stima −30; Ettore si mette in malattia per qualche giorno (ambulatorio chiuso: chi sta male se ne accorge).

🏁 **Le misure**
*Cosa resta:* sai tutti e due i segreti (`specializzazione` e `bara`, confessioni); patto di silenzio su tutti e due; fiducia +30; Ettore ti dà "una prognosi lunghissima" (una riga sua: vivrai cent'anni, salvo complicazioni).

## 20. La toma sul sasso

`la_toma_sul_sasso` · Tóni · segreto `toma_per_il_lungo` (T2)

Proverbi e parole di dialetto, grugniti al posto delle frasi, parla con la capra Bianchina più che con le persone. Dà del tu.

**Quando:** al tramonto (18–20), al limite del bosco sopra il pascolo, se Tóni ti stima (stima 40) **oppure** se l'hai visto lasciare la toma (indizio `toma_sul_sasso`). **Come comincia:** al saluto.

**apre**
*Al limite del bosco Tóni appoggia una fetta di toma su un sasso piatto. La sistema, la gira, la risistema. Bianchina guarda la toma con odio.*
TÓNI: "Mh. Tu. Zitto, che adesso viene il buio. Eh, Bianchina?"
- ▸ "Per chi è la toma?" → **chi**
- ▸ *(Siediti accanto a lui, zitto.)* → **zitto**
- 🔒 "La toma se la mangia Bill, Tóni." *(spenta: "Ti serve sapere chi si mangia la toma")* → **bill**

**zitto**
*Stai seduto. Il sole scende dietro le punte. Tóni non dice niente per molto tempo. Poi:*
TÓNI: "Bravo. Chi sa stare zitto sa ascoltare. Pochi, in paese."
→ **luci** (stima +5)

**chi**
TÓNI: "Per le volpi." *Grugnito.* "Le volpi non mangiano la toma. Lo so." *Guarda il bosco.* "È per quello lungo. Quello che cammina tra gli alberi, alto come una porta. Chi dà da mangiare al lupo non perde le pecore, diceva mio padre."
- ▸ "Il Lungo? L'hai visto?" → **luci**
- ▸ "Sono storie, Tóni." → 🏁 **Storie**

**luci**
TÓNI: "Visto no. Le luci sì. Su per il sentiero della miniera, di notte. Una luce che sale piano piano, come uno che ha le ginocchia cattive." *Accarezza Bianchina.* "Allora lascio la toma. La mattina non c'è più. Vuol dire che gradisce. E se gradisce, le capre stanno tranquille."
- ▸ "Stasera guardo con te." → 🏁 **Una sera con Tóni**
- ▸ "Non dirò a nessuno della toma." → 🏁 **Il sasso**
- 🔒 "Quella luce non è il Lungo. È qualcuno del paese." *(spenta: "Ti serve sapere chi sale di notte alla miniera")* → **qualcuno**

**qualcuno**
TÓNI: "Qualcuno." *Ci pensa a lungo.* "Mh. Allora anche la toma la mangia qualcuno." *Guarda la fetta sul sasso.* "Chi?"
- ▸ "Non lo so." → 🏁 **Qualcuno**
- 🔒 "Bill." *(spenta: "Ti serve sapere chi si mangia la toma")* → **bill**

**bill**
TÓNI: "Bill." *Silenzio lunghissimo. Bianchina bela.* "Quel Bill. Quello che dorme sotto la tettoia." *Grugnito.* "Tre anni di toma. Stagionata. Al ladro."
- 🎲 **Convinci 45%** "Ha fame, Tóni. Non ha niente." · +20 *Si fida di te* · +15 *Da giovane la fame l'ha fatta anche lui* (sempre) · −15 *Bill gli deve già dei soldi* → 🏁 **Mezza fetta** / se non riesce → 🏁 **Al ladro**
- ▸ "Diglielo in faccia." → 🏁 **Al ladro**

🏁 **Storie**
TÓNI: "Storie. Mh. Anche il Natale è una storia, e intanto si mangia." *Non ti guarda più.*
*Cosa resta:* stima −5; Tóni non ne parla più con te.

🏁 **Una sera con Tóni**
*Cosa resta:* Tóni ti invita a restare (un impegno di stasera con lui, al sasso, fino a notte). Se resti, del Lungo non vedi niente, ma verso mezzanotte qualcuno scende dalla fermata a prendere la toma: se non ti fai vedere, è l'indizio `prende_la_toma` (Bill). E sul sentiero della miniera, lontano, sale una luce. Fiducia di Tóni +20.

🏁 **Il sasso**
*Cosa resta:* sai il segreto (`toma_per_il_lungo`, confidenza); patto di silenzio; fiducia +15.

🏁 **Qualcuno**
*Cosa resta:* Tóni smette di lasciare la toma (Bill resta senza cena e se ne accorge: la sua fame sale); Tóni diventa curioso e di notte guarda il sentiero (un rischio in più per chi ci sale); sai il segreto.

🏁 **Mezza fetta**
TÓNI: "Mh. Allora la lascio lo stesso. Ma più grossa." *Taglia la toma in due.* "Bianchina, da oggi diamo da mangiare a un cristiano. È peggio di un lupo, ma va be'."
*Cosa resta:* Tóni continua a lasciare la toma, ora per Bill (la stima tra i due sale; Bill, se lo scopre, ti è grato); del Lungo non si sa niente lo stesso; fiducia di Tóni +15.

🏁 **Al ladro**
*Cosa resta:* Tóni va a dirne quattro a Bill (intenzione: lite alla fermata, il paese la sente); Bill ce l'ha con te (stima −20); Tóni ti ringrazia a modo suo (+10): "Almeno tu dici le cose".

## 21. Mammà

`mamma` · Cuccurullo · segreto `bergamo` (C3)

Parla come un verbale ("si dà atto che", "favorisca", "il sottoscritto"), poi gli scappa il napoletano quando si emoziona ("mammà", "uè", "jamme"). Dà del Lei. Quando smette di recitare parla un italiano piatto del nord.

**Quando:** in caserma, di giorno, se hai sentito la telefonata con la madre (indizio `telefonata_con_mamma`) o visto la sua carta d'identità (`carta_d_identita_appuntato`). **Come comincia:** al saluto (ha appena riattaccato).

**apre**
*L'appuntato ha appena riattaccato. Prima che posasse la cornetta si è sentita una voce di donna: "...e mangia, pota, che sei magro come un chiodo!"*
CUCCURULLO: "Uè! Buongiorno. Si dà atto della Sua presenza. Era mammà. Da Napoli. Da Napoli Napoli. Il mare, il Vesuvio, tutto quanto."
- ▸ "Tutto bene, a casa?" → **casa**
- ▸ "Sua madre dice 'pota'?" → **pota**
- 🔒 "Treviglio, provincia di Bergamo. C'è scritto sulla sua carta d'identità." *(spenta: "Ti serve aver visto la carta d'identità dell'appuntato")* → **treviglio**

**casa**
CUCCURULLO: "Benissimo. Mammà fa la pastiera tutti i giorni, anche d'estate. A Napoli si fa così." *Pausa.* "Lei è mai stato a Napoli?"
- ▸ "No, mai." → 🏁 **Napoli nel cuore**
- 🎲 **Inganna 40%** "Sì, sono cresciuto ai Quartieri Spagnoli. Lei di che zona è?" · +15 *È di buon umore* · −20 *Ti ha già controllato i documenti* → **panico** / se non riesce → 🏁 **Favorisca i documenti**

**pota**
CUCCURULLO: "Pota? No. Ha detto 'potta'. È napoletano antico. Vuol dire... 'mamma mia'. Più o meno." *Suda. In caserma si gela, e lui suda.*
→ **panico**

**panico**
CUCCURULLO: "Io sto a... a via Toledo. Che è vicino al Vesuvio. Che è vicino al mare. Che è vicino a..." *Si ferma. Si siede. Si toglie il berretto.*
→ **treviglio**

**treviglio**
CUCCURULLO: *(con un'altra voce, piatta, del nord)* "Va bene. Basta." *Sospira.* "Treviglio. Bassa bergamasca. Mio papà fa il geometra, mia mamma si chiama Mariarosa e fa la torta di mele." *Si gratta la nuca.* "Al corso mi hanno detto che ero 'poco caratterizzato'. Allora ho guardato tutti i film di Totò. Tutti. Da quel giorno sono napoletano. Mi volevano bene più persone."
- ▸ "Con me può parlare normale." → 🏁 **Salvatore da Treviglio**
- ▸ "Il napoletano le viene benissimo, sa?" → 🏁 **Uè!**
- 🎲 **Intimidisci 50%** "Un carabiniere che mente sulle generalità... al comando sarebbero curiosi." · +15 *Hai visto la carta d'identità* · +10 *Ha paura di finire ancora più in alto* (sempre) → 🏁 **Un occhio chiuso** / se non riesce → 🏁 **Si mette a verbale**

🏁 **Napoli nel cuore**
CUCCURULLO: "Un giorno ci vada. Il mare, il caffè... Me lo saluti, quando ci va."
*Cosa resta:* stima +3; l'indizio della telefonata resta (il sospetto sul segreto sale).

🏁 **Favorisca i documenti**
CUCCURULLO: "Quartieri Spagnoli. Si dà atto." *Ti guarda a lungo.* "Favorisca i documenti. Così, per l'abitudine."
*Cosa resta:* sospetto +15; l'appuntato ti controlla i documenti ogni volta che ti incontra per qualche giorno (scocciatura, niente di più).

🏁 **Salvatore da Treviglio**
CUCCURULLO: "Grazie. Che fatica, sa? Tutto il giorno 'uè'. Mi fa male la mascella." *Ride, in bergamasco.*
*Cosa resta:* sai il segreto (confessione); patto di silenzio; fiducia +20; quando siete soli ti parla normale (segno `appuntato_parla_normale`: le sue battute con te perdono i tic napoletani).

🏁 **Uè!**
CUCCURULLO: "Davvero? Uè! Jamme, allora! Che soddisfazione!" *Gli brillano gli occhi.*
*Cosa resta:* sai il segreto; patto di silenzio; fiducia +15, stima +15; il suo umore sale per giorni.

🏁 **Un occhio chiuso**
CUCCURULLO: "Si dà atto che il sottoscritto, nei Suoi confronti, è un po' miope. Di un occhio. Quello delle multe."
*Cosa resta:* patto di ricatto (per le cose piccole che fai, multe e verbali, l'appuntato chiude un occhio; per i fatti gravi no); ricordo "mi ha ricattato" (pesantissimo); stima −40.

🏁 **Si mette a verbale**
CUCCURULLO: "Il sottoscritto ha già perso Napoli. Che non ha mai avuto. Faccia pure."
*Cosa resta:* ricordo "mi ha minacciato" (forte); stima −25; sospetto +30: ti tiene d'occhio, e se combini qualcosa è il primo a saperlo.

## 22. Sei anni

`sei_anni` · Bill · segreto `lattina` (B2)

Parla a scatti, ripete le parole due volte, una risatina da solo ("eh eh"), chiama tutti "capo", dà del tu a chiunque, chiede sempre un euro. Non è cattivo: è storto.

**Quando:** alla fermata, di giorno o di sera, se hai visto la lattina nascosta o i disegni (indizi `lattina_alla_fermata`, `disegni_di_bill`) **oppure** se Bill ti stima (stima 30). **Come comincia:** al saluto.

**apre**
*Sotto la tettoia Bill conta monetine su un cartone e le divide in mucchietti: cinquanta centesimi, venti, dieci. Accanto c'è una lattina di pelati senza etichetta, aperta.*
BILL: "Capo! Capo, capo. Hai un euro? Un euro. Non per la roba, eh. Eh eh. Stavolta no. Stavolta no."
- ▸ *(Dagli un euro.)* "Tieni. Per cosa è?" → **bambola**
- ▸ "Per cosa, allora?" → **bambola**
- 🔒 "È per tua figlia, vero? Ho visto i disegni." *(spenta: "Ti serve aver visto i disegni o la lattina")* → **sofia**

**bambola**
BILL: "Per una cosa. Un compleanno. Non il mio. Il mio è passato, nessuno l'ha visto passare. Eh eh." *Mette le monete nella lattina e la scuote: suona piena.* "Trentasette euro e venti. Ne servono cinquanta. Per una bambola. Quella che parla. Dice 'mamma'. Non dice 'papà', capo, ma va bene uguale."
- ▸ "Per chi è la bambola?" → **sofia**
- ▸ "Te ne mancano tredici? Eccoli." *(serve: 13 euro)* → 🏁 **La bambola che parla**
- ▸ "Buona fortuna, Bill." → 🏁 **Trentotto e venti**

**sofia**
BILL: *(le mani si fermano)* "Sofia. Sei anni. Sei anni il dodici. A Torino, in affido, da una signora brava. Brava, brava." *Dal giubbotto tira fuori un foglio piegato: un sole, una casa, una bambina con le trecce.* "Questo l'ha fatto lei. Io gliene mando uno a settimana, dei miei. Disegno male, capo. Lei disegna meglio. Ha preso dalla mamma." *Ripiega il foglio.* "Il Don lo sa. Il Don mi dà i francobolli."
- ▸ "Ti do una mano con la bambola." *(serve: 13 euro)* → 🏁 **La bambola che parla**
- ▸ "Non lo dico a nessuno." → 🏁 **Sofia**
- 🔒 "E tuo padre lo sa, di Sofia?" *(spenta: "Ti serve sapere chi è il padre di Bill")* → **nonno**

**nonno**
BILL: "Mio padre." *Guarda il municipio, in fondo alla piazza.* "Mio padre ha una nipote e non lo sa. Ha una fascia tricolore, e non lo sa. Eh eh." *La risatina non viene.* "Diglielo tu, capo. No. Non dirglielo. Sì. No."
- ▸ "Glielo dico io." → 🏁 **Nonno**
- ▸ "Non tocca a me." → 🏁 **Sofia**

🏁 **La bambola che parla**
BILL: "Cinquanta. Cinquanta, capo!" *Ti abbraccia. Puzza di fermata e di formaggio.* "Il dodici. Arriva il dodici. Grazie, grazie."
*Cosa resta:* −13 euro; Bill ti stima molto (+30) e da qui ti chiama per nome invece di "capo" (segno `bill_ti_chiama_per_nome`); Don Livio lo viene a sapere da Bill (stima +15 per te); sai il segreto.

🏁 **Trentotto e venti**
*Cosa resta:* se gli hai dato l'euro, Bill ti stima un poco (+5); la lattina resta alla fermata (si può rubare: e rubarla è un fatto che il paese non perdona, come dice la storia approvata).

🏁 **Sofia**
*Cosa resta:* sai il segreto (confessione); patto di silenzio; fiducia +25; Bill ti chiama per nome; Don Livio, se sa che sai, ti chiede di aiutarlo con Bill (un favore che diventa un obiettivo).

🏁 **Nonno**
*Cosa resta:* sai tutto; hai una cosa da dire ad Aldo (una riga nuova con lui: "Suo figlio ha una figlia"): se gliela dici, Aldo resta senza parole, la sua stima per Bill sale un poco e nella scena 9 la prova "Vada lì" parte più facile; Bill ti è grato (fiducia +20) e ha paura.
---

# Fili tra le scene

Le scene si parlano con i **segni** che lasciano (`SceneBook`). Una scena non sposta nessuno: i segni cambiano solo quando una scena è pronta, quali righe si accendono, e cosa ricordano gli abitanti.

| Segno | Lo lascia | Lo legge |
| --- | --- | --- |
| `ernesto_primo_bicchiere` | 1 (silenzio sulla grappa) | 3: basta il sospetto per aprirla |
| `ernesto_impara` | 2 (lezioni di lettura) | 3: basta il sospetto; Ernesto con te più aperto |
| `quarto_del_giro` | 3 (aiuti Ernesto), 7 (autista) | 7: riga "Sono il quarto"; agenda notturna |
| `candidato_giro` | 7 | 3: "La aiuto" già accettata |
| `sacrestia_chiusa` | 4 | il mondo: la sacrestia di notte è chiusa a chiave |
| `livio_smette`, `livio_settimana` | 4 | 3 e 7 partono diverse; l'appuntato e la denuncia |
| `chiamalo_lino` | 5 | chiacchiere con Don Livio da soli |
| `livio_dichiarato` | 6 | 15: una riga della Pina sulla calligrafia del prete |
| `bill_ti_chiama_per_nome` | 9, 22 | le battute di Bill con te |
| `michele_quindici` | 11 | la volta dopo Michele fa leggere un'altra poesia |
| `nino_smette` | 12 | Nino non marcia più dietro l'appuntato, per un po' |
| `gigi_postino` | 13 | il mese dopo Gigi ti richiede il favore |
| `chiara_contro_rosa`, `chiara_resta` | 18 | lite in piazza; la scuola resta aperta |
| `appuntato_parla_normale` | 21 | le battute di Cuccurullo con te senza tic |
| Aldo sa della nipote | 22 | 9: "Vada lì" più facile |
| Aldo sa di Bill e della roba | 7 | lite tra Aldo ed Ernesto (regista) |

# Cosa serve perché le scene entrino nel gioco

Non è lavoro di questo documento, ma chi scrive i dati lo trova qui in un posto solo:

- **Oggetti nuovi**: bottiglia di grappa senza etichetta, la lettera di Don Livio (unica), la poesia di Michele (unica), il diploma di cittadino onorario (unico), il sacco di lettere, il portatile di Giulia (unico), il sacco del laboratorio. Alcuni sono già indizi nella storia: vanno resi oggetti veri.
- **Fatti nuovi da ricordare** (verbi): "mi ha ricattato", "mi ha minacciato", "mi ha preso in giro davanti a tutti", "mi ha fatto bruciare le lettere", "ha detto al bambino chi è suo padre". I primi due ci sono già nella scheda 18 (`blackmailed`, minacce di `PressTalk`); per gli altri si sceglie il grado in `Offense.GRADES`.
- **Obiettivi nuovi** degli abitanti: imparare a leggere (Ernesto), lasciare il giro e confessare dal pulpito (Don Livio), ridare il dieci per cento (la Pina), costituirsi (Giulia), studiare per l'esame (Ettore), portare il sacco a Tóni (Ottavio), dirlo a Gigi (Rosa), partire (Chiara).
- **Righe con un costo** ("Ne prendo due", "Eccoli"): la riga si accende solo se hai i soldi (`money` nelle condizioni).
- **Battute lunghe**: nove battute superano le 60 parole che il controllo delle scene accetta (Don Livio in "Lino", Rosa nella cartella, Giulia su viale Monza, Gigi, Ettore, Bill, Cuccurullo, Ernesto). Nei dati si spezzano in due momenti con il seguito (`next`), senza cambiare le parole.
- **Condizioni nuove** che oggi `SceneGate` non ha: "è il primo del mese", "ha parlato oggi con Rosa", "ti ha visto parlare con l'appuntato", "le devi dei soldi" (dopo la 0.11). Dove non si possono fare, si tolgono i fattori: le percentuali restano sensate anche senza.

# Nel gioco (dal 24/12/2026)

Tutte e 22 le scene sono scritte in Ink in `data/dialogue/ink/`. Dopo il 6 dicembre case, stanze e orari sono cambiati, quindi qualche "quando" è stato spostato dove l'abitante si trova davvero. Le battute sono quelle approvate, con piccoli ritocchi dove il posto o l'ora non tornavano.

| # | File | Quando può succedere |
| ---: | --- | --- |
| 1 | `il_primo_bicchiere` | A casa di Ernesto, 18–22, stima 35 |
| 2 | `la_bacheca` | In piazza di giorno (Ernesto ci passa verso le 7), dopo che ti ha chiesto della bacheca o col giornale al contrario |
| 3 | `il_laboratorio` | Alla miniera, tra mezzanotte e le 5, nelle notti di Ernesto |
| 4 | `teli_dell_altare` | In chiesa di notte (Don Livio ci va il lunedì verso le 22:30) |
| 5 | `lino` | In chiesa o in canonica di giorno, da soli |
| 6 | `lettera_da_consegnare` | In piazza di giorno, stima 50 |
| 7 | `il_quarto_uomo` | In municipio, 8–13 |
| 8 | `cittadino_onorario` | In municipio |
| 9 | `guglielmo` | In piazza, con Aldo e Bill tutti e due lì (verso mezzogiorno) |
| 10 | `il_ponte` | Fuori casa, di giorno (Ines è in piazza dalle 15) |
| 11 | `la_poesia` | In piazza o nel bosco, di giorno |
| 12 | `il_papa_carabiniere` | In piazza (Nino ci gioca dalle 14:30) |
| 13 | `la_busta_del_mese` | Al negozio il primo martedì del mese, verso le 16:30, con Pina, Rosa e Gigi |
| 14 | `il_mare` | All'osteria dopo le 21, quando Gigi non c'è. Gigi russa "di là", non "di sopra" |
| 15 | `il_quaderno` | Al negozio quando devi davvero dei soldi alla Pina: la cifra è quella del tuo debito. In più c'è "me lo segni ancora" |
| 16 | `la_bicicletta` | In piazza dalle 21 alle 2 (Giulia ci va il martedì e il venerdì alle 22:30) |
| 17 | `ginevra_dice_di_no` | Alla stalla o a casa di Ottavio |
| 18 | `la_posta_di_oggi` | Di giorno. Basta aver trovato la lettera, non serve averla in tasca |
| 19 | `l_ultimo_esame` | In ambulatorio |
| 20 | `la_toma_sul_sasso` | 17–21, all'alpeggio, alla baita o nel bosco |
| 21 | `mamma` | In caserma, di giorno |
| 22 | `sei_anni` | Sotto la tettoia di Bill o alla fermata |

Tre brevi seguiti, scritti dopo per le conseguenze già previste qui: `carta_buona` (dai alla Pina la lettera di Don Livio), `tre_anni_di_posta` (porti il sacco a Tóni), `la_nipote` (dici ad Aldo di Sofia).

# Decisioni dell'utente (06/12/2026)

Regola: **si può fare qualunque cosa, ma ogni cosa ha le sue conseguenze.** Da qui:

1. **Chi se ne va dal paese se ne va davvero.** Chiara parte per Torino se la scena finisce così (scena 18). Giulia, se decide di costituirsi (scena 16), dopo la lettera all'avvocato prende la corriera per Milano e non torna. Serve un modo per far partire un abitante per sempre (come la morte, ma senza lutto: il paese ne parla, la sua casa resta vuota).
2. **I ricatti restano tutti**, anche con Rosa malata e con Bill e sua figlia: il ricatto c'è, e il paese giudica chi lo fa (per Rosa pesa come un fatto grave nelle voci). Con i bambini (Michele, Nino) non c'è ricatto nelle scene, ma quello che dici a un bambino ha il suo peso doppio, come nel resto del gioco.
3. **Il testo delle scene va bene così**, tutte e 22. Le scene della miniera seguono la storia del laboratorio della PR #202, approvata insieme.


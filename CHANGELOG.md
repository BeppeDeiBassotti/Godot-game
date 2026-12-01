# Registro aggiornamenti — Pianvecchio

Cosa è entrato in `main`, una riga per novità, dal più recente.
Registro completo per sistema (anche PR aperte e cose da fare): [documento online](https://claude.ai/artifact/GVw2NydtohzizCYVFdWNHw).

Come si aggiorna: ogni PR aggiunge le sue righe in cima, sotto **In arrivo**, raggruppate per sistema
(Mondo, IA NPC, Interazione, Modelli e asset, Strumenti). Quando si prepara una versione, **In arrivo** diventa una data.

## In arrivo

### Dialoghi
- Gli abitanti si sentono parlare: quando due chiacchierano le battute si leggono sopra le teste, e sono quello che si dicono davvero. Il saluto cambia se sono amici, in rotta, in coppia o se uno ha una cotta; poi il grazie, la sfuriata, la pace o l'invito che uno aveva in mente, le voci che si passano con la reazione di chi ascolta, e due parole sul tempo se non c'è altro. Se sei a pochi passi origli: la voce la impari anche tu ("Hai sentito: …") (PR #NN).

### IA NPC
- Legami tra abitanti: amicizie, cotte, coppie, gelosie e rotture nascono da sole, da quanto due si parlano e si vedono e da un'intesa tirata a sorte (in ogni partita si piacciono persone diverse). Chi ha una cotta invita l'altro all'osteria; se sono innamorati tutti e due si mettono insieme e la voce gira, altrimenti chi si dichiara incassa un no; chi vede la persona che gli piace con un altro lo prende come rivale; chi non stima più il compagno lo lascia. Puoi fare da sensale inventando la voce "… ha un debole per lei". Te ne parlano dopo il saluto, e in F3 c'è "legami: …" (PR #91).
- Gli abitanti rubano per dispetto: chi ce l'ha con qualcuno e non glielo dice in faccia può, con un po' di caso e pochi scrupoli, passare da casa sua quando non c'è e portargli via qualcosa. Il padrone se ne accorge tornando, sospetta di chi ha visto in casa (anche di te, a torto), chiude a chiave, e quando vede la sua roba addosso al ladro gliene chiede conto ad alta voce. In F3: "vuole: fare un dispetto a…" (PR #91).

### Coerenza
- Frugare nelle tasche di uno steso a terra non passa inosservato: chi ti vede (sveglio e in piedi) ti prende per ladro come quando prendi roba d'altri, e il fatto gira in paese (PR #90).
- Saluti, chiacchiere, opinioni, voglia di raccontare, chi un testimone difende e chi va a consolare seguono la **stima** (affetto + ricordi freschi) come il resto delle scelte sui rapporti: dopo un torto fresco un abitante non ti saluta più da amico anche se l'affetto di fondo è alto. In F3 la coesione è una sola, quella del regista (PR #89).
### Correzioni 0.1 (fix 0.1)
- Niente più cespugli sospesi a mezz'aria: un arbusto ai piedi di un albero si appoggiava in cima al tronco invisibile (alto 4 m) invece che sul terreno; erano 37 su 7000 (PR #85).
- Stare fuori dalla finestra di una casa, sotto la gronda, non conta più come "entrato in casa" (Giulia ti scopriva in casa sua): al chiuso ora vuol dire tetto sopra e muri attorno, non solo tetto sopra (PR #85).
- E parla con l'NPC che hai davanti anche se è seduto (gli NPC seduti non avevano collisione), dietro un tavolo o un bancone o se il mirino lo sfiora appena (PR #85).
- Il banco da intaglio di Ernesto non è più glitchato: il piano stava 2 cm sopra i suoi bordi (si vedevano fessure e le gambe attraverso) e il coltellino ci finiva sotto. Il difetto era nel generatore dei modelli (`fix_coplanar` in `tools/modelli/lowpoly.py`): per togliere lo sfarfallio tra due facce sovrapposte doveva alzare la più piccola, ma le credeva tutte grandi uguali e a volte alzava la più grande. Rigenerati tutti i modelli, così il ritocco vale ovunque (PR #85).
- Un NPC a terra dopo una rissa non si può più "parlare": il mirino dice "E: deruba" e si frugano le sue tasche anche in piedi, senza farsi scoprire; quando si riprende e vede che gli manca qualcosa pensa a chi l'ha steso (PR #85).

### Dialoghi
- Finestra di dialogo più larga e più bassa: il nome e i tasti stanno sulla stessa riga, le risposte hanno il testo un po' più piccolo. La finestra prende subito la sua altezza finale: la battuta compare già al suo posto e non salta più verso l'alto quando arrivano le risposte, che si accendono in dissolvenza (PR #87).
- Roba d'altri in mano: ogni oggetto con un padrone conta. Il padrone, o un abitante che si impiccia, ti viene incontro e ti chiede come mai ce l'hai; puoi rispondere che non sono affari suoi, che l'hai trovato, che te l'ha dato il padrone, che è tuo, oppure renderlo. Come la prende dipende dal carattere e da quello che sa: il remissivo lascia perdere, gli altri insistono, fanno un'altra domanda, minacciano o vanno a dirlo al padrone; una scusa che non regge costa stima e fiducia, e chi ti ha visto rubare non crede a niente. Vale anche tra abitanti: se uno ha addosso roba di un altro se lo dicono ad alta voce, e chi è retto la rende (PR #88).
- Ti vedono armato anche da lontano: chi ti vede con un'arma in mano o alla cintura reagisce senza che gli parli (nuvoletta, battuta ad alta voce, al massimo ogni tre ore di gioco), e davanti a una pistola o a un fucile in mano chi ha paura scappa. Chi non ce l'ha con te si accorge se sei ferito o se hai mangiato qualcosa di sbagliato, e te lo dice dopo il saluto (PR #86).
- Il mondo entra nelle battute: dopo il saluto ogni abitante dice la cosa più importante che sta succedendo davvero (un fatto di paese di oggi, il suo impegno tra poco, quello che gli hai fatto ieri, la nebbia, l'ora tarda), una volta al giorno, e chi è riservato parla solo se è importante. Reagiscono alle armi che hai addosso: in mano o alla cintura, secondo il fegato e la stima; chi ha paura non ti parla finché non la metti via, in casa loro ti mandano fuori, e resta la voce "gira armato". In F3: "direbbe: …". Piano completo in `docs/schede/11_dialoghi.md` (PR #84).

### Mondo
- Sentieri che si salgono a piedi: i tornanti arrivavano al 100% di pendenza e si passava solo saltando; ora nessun tratto supera il 30% (la quota si spalma sui tratti vicini). Il bordo rialzato di strade e sentieri ha una rampetta invisibile e non fa più da gradino, il secondo sentiero del versante ovest si innesta nel primo invece di corrergli accanto a un'altra quota, e lo steccato del pascolo ha un varco dove passa il sentiero. Provato camminando dall'inizio alla cima di ogni sentiero senza saltare (PR #82).

### Interazione
- Le porte spalancate si richiudono: aperte del tutto non bloccano più chi passa ma il mirino le trova ancora (prima con E si aprivano e basta) (PR #82).
- Nella cantina di Ernesto si entra: il vano della porta era largo 70 cm, quanto il giocatore; ora è di 78 cm e il giocatore è un po' più snello (raggio 0,30 m invece di 0,35) (PR #82).

### Modelli e asset
- Valle più ricca: 7000 arbusti di sette tipi riempiono il bosco in basso (noccioli, rovi con le more, felci arrugginite, sambuchi lungo il torrente; ginepri e rododendri in alto; ciuffi d'erba secca dappertutto), più fitti sotto gli alberi e a macchie, mai su strade e sentieri; ci si passa attraverso. La strada sterrata ora è ghiaia scura con i solchi delle ruote e l'erba in mezzo, i bordi di strade e sentieri hanno l'erba calpestata e i prati chiazze d'erba secca e muschio. Le montagne lontane sono su tre file di massicci larghi con spalle e canaloni di neve, non più punte tutte uguali (PR #80).
- Gli abitanti hanno in mano quello che usano: Giulia lavora in piazza seduta sulla panchina con il portatile sulle ginocchia (prima batteva sui tasti nell'aria), fotografa con la macchina fotografica, don Livio legge il breviario, Ernesto zappa con la zappa, spacca la legna con l'accetta e intaglia con coltello e pezzo di legno, Rosa cucina col mestolo e serve con bottiglia e bicchiere, a carte si tengono le carte, a tavola la forchetta e il bicchiere, Ottavio munge col secchio e al pascolo mangia un panino. L'oggetto si vede solo mentre fanno l'attività; dove il mobile ce l'ha già (il portatile sul tavolo di Giulia, la macchina sul treppiede) non se ne aggiunge un secondo (PR #77).

### Interazione
- HUD e inventario nuovi, in stile survival. In gioco: barra rapida in basso con 6 caselle (tasti 1–6, rotellina e Q scorrono la barra) con l'icona di ogni oggetto, i colpi rimasti, la quantità e l'usura; accanto mano sinistra e zaino; sopra, la salute (solo quando sei ferito) e per un attimo il nome dell'oggetto preso in mano con i tasti per usarlo; avvisi brevi a sinistra ("+ Porcino"); data, ora e tempo in alto a destra; sotto il mirino il suggerimento con il tasto disegnato e, se l'oggetto è di qualcuno, di chi è. Inventario (Tab) con la visuale sfocata dietro: addosso (mani, schiena, salute, peso), zaino a griglia, barra rapida e contenitore; gli oggetti si trascinano col mouse ovunque (fuori dalla finestra = posarli a terra), Maiusc+clic li sposta al volo, doppio clic li prende in mano, clic destro apre il menu (in mano, mangia, barra, esamina, copia, posa), passando sopra si vede la scheda. Le icone sono fotografate dai modelli 3D, così ogni oggetto nuovo ha la sua da solo. "Esamina" apre la vista 3D a tutto schermo: si gira trascinando, si sposta col tasto destro, zoom con la rotellina. In F10 c'è la pagina "Comandi" con tutti i tasti del gioco (la pagina delle regolazioni ora si chiama "Movimento") (PR #81).
- Rissa, primo passo: a mani vuote il clic sinistro tira un pugno (si vede il pugno in prima persona). Testa, busto e gambe fanno male in modo diverso; a salute zero si finisce a terra svenuti (nessuno muore per un pugno) e ci si rialza più tardi con poca salute. Chi viene colpito reagisce secondo il carattere: Ernesto, Giulia e Ottavio rispondono ai pugni, Rosa ti caccia via urlando, Don Livio scappa chiamando aiuto; chi è ferito o vede una pistola scappa. Chi guarda difende un amico se ha il coraggio, altrimenti scappa o ti avverte. Il fatto ("ha messo le mani addosso a", "l'ha lasciato a terra") fa crollare la stima, gira in paese come ogni voce e scuote il regista. Se ti mettono a terra loro, lo schermo si fa nero per qualche secondo e smettono di menare. Anche le armi bianche e da fuoco del giocatore ora fanno male agli abitanti, con le stesse regole (PR #76).
- Le impostazioni dei comandi (sensibilità mouse, velocità, scatto e frenata, salto, camera, campo visivo, velocità delle azioni e del testo) si regolano in gioco con F10, nella pagina "Comandi" accanto a quella "Audio". "Salva come predefiniti" le tiene per le prossime partite (`user://impostazioni_comandi.cfg`), "Ripristina originali" torna ai valori di fabbrica. Anche i volumi si salvano ora solo con quel pulsante (PR #50).

### IA NPC
- Hobby scelti dal carattere: nel tempo libero del pomeriggio ognuno fa il passatempo che gli somiglia, scelto da un catalogo (`data/hobbies/catalogo.tres`, generato da `tools/build_hobbies.gd`) secondo assi, tratti, valori e gusti. Ernesto intaglia e legge, Rosa va a fare due chiacchiere in piazza, don Livio prega in chiesa e scrive lettere, Giulia fotografa e passeggia nel bosco, Ottavio passeggia nel bosco. In F3: "hobby" (PR #79).
- Facce e reazioni. Gli abitanti hanno un viso (occhi, sopracciglia, bocca) che segue umore e carattere: Ernesto ha sempre la fronte aggrottata, Rosa sorride, chi è giù di morale ha la bocca in giù e guarda in basso, chi è ostile ti guarda storto. Gli occhi seguono il carattere: Giulia e Rosa, curiose, ti seguono con lo sguardo; Ernesto, che non si fida, guarda di sbieco e ti lancia occhiate; Ottavio fa vagare gli occhi. Dopo ogni battuta del dialogo (e quando ti vedono rubare o sentono un rumore) sopra la testa compare per tre secondi la reazione: cuore, fulmine, punto esclamativo, punto di domanda, freccia della fiducia. La nuvoletta mostra quello che vogliono farti vedere: Rosa e don Livio, quando mentono o si allarmano, mostrano un cuore, ed Ernesto, orgoglioso, se offeso non mostra niente; per un terzo di secondo però la faccia fa l'espressione vera. La vecchia faccina dell'umore non c'è più: l'umore si legge dal viso. In F3: "faccia" e "ultima reazione" (PR #78).
- Carattere più ricco: oltre ai cinque assi ogni abitante ha dei tratti (Ernesto burbero, leale, orgoglioso e riservato; Rosa calorosa, pettegola e calcolatrice; don Livio gentile, ansioso e ambiguo; Giulia brillante, inquieta e idealista; Ottavio taciturno, stralunato e generoso), dei valori (famiglia, fede, soldi, verità, lavoro, comunità) e dei gusti. Ogni tratto conta: l'orgoglioso si lega al dito più a lungo, il gentile perdona prima, il generoso fa favori con meno confidenza, il caloroso si scalda in fretta con le chiacchiere, il leale prende sul personale i torti agli amici, il riservato non racconta i suoi guai. Un furto pesa di più a chi tiene ai soldi, una bugia a chi tiene alla verità; un'attività che piace attira di più. Il carattere cambia piano: chi viene tradito si fida un po' meno, chi riceve gentilezze si apre (al massimo un punto al giorno). In F3: "carattere" e "cambiato". Piano di facce, reazioni e hobby in `docs/schede/10_facce_e_carattere.md` (PR #75).
- Favori da chiedere a tutti e cinque: oltre ai cavoli di Ernesto e alle patate di Rosa, adesso Don Livio ti tiene due cipolle dell'orto della canonica, Giulia ti prende qualche castagna nel bosco e Ottavio ti porta una genziana dal pascolo (lui solo se vi conoscete un po' di più). Si chiedono tra le chiacchiere e si ritirano quando sono pronti (PR #74).
- Il regista si accorge di quello che fai tu: un furto, uno scasso o un'intrusione visti da qualcuno contano come un fatto del paese, la calma riparte e per mezza giornata il regista non aggiunge niente di suo. Il polso non conta più tre volte lo stesso torto (rancore, ostilità e fatto fresco): un furto solo agita il paese ma non lo blocca su "teso". In più: se Ottavio sospetta di te per Ginevra te lo dice in faccia quando gli parli, e quando la capra torna il sospetto (anche quello arrivato agli altri come voce) pesa solo un quarto. Con questo la scheda 9 è finita (PR #73).
- Ginevra sparisce: una mattina la capra di Ottavio non è più in stalla (adesso c'è davvero, vicino al prato delle capre). Ottavio lo grida, è giù di morale, va a cercarla nel bosco e sospetta di chi stima meno, anche di te; la notizia e il sospetto girano come voci. Dopo un giorno e mezzo la capra torna da sola e lui si rasserena, ma il sospetto resta. Finché un evento così è in corso il regista non ne fa partire altri. In più: chi va alla castagnata te lo dice quando gli parli, e chi la organizza c'è sempre (PR #72).
- La castagnata: un sabato d'autunno Rosa invita tutto il paese all'osteria per la sera. Chi non è in rotta con lei e ha la serata libera se lo mette in agenda (in F3 lo vedi tra gli impegni); chi ci va torna a casa con un bel ricordo di quelli che ha trovato lì, te compreso se ci passi. La notizia gira come una voce (PR #71).
- Eventi tra persone. Lite in piazza: due che non si sopportano si trovano davanti in un posto pubblico con gente, e uno gliene dice quattro davanti a tutti; chi c'era se lo ricorda e dà torto o ragione secondo chi stima. Un giro offerto: la sera all'osteria chi è di compagnia paga da bere a tutti. Una buona parola: quando il paese è teso, una persona retta parla con chi ce l'ha con un altro e il rancore si sgonfia. Chi è protagonista dice una battuta ad alta voce, e in F3 l'ultimo evento ha i nomi (PR #70).
- Primo evento del regista: la campana di notte. Quando in paese non succede niente da un paio di giorni, in una notte velata o di nebbia la campana suona da sola (tre rintocchi, tra l'una e le quattro). Ognuno la prende secondo il carattere: chi si fida ci vede un buon segno, chi non si fida una minaccia, e il giorno dopo se ne parla come di ogni voce. Gli eventi ora sono dati (`data/storylets/`, generati da `tools/build_storylets.gd`) e in F3 completo si legge perché ognuno non scatta (PR #69).
- Il regista sente il polso del paese: ogni ora misura tensione (rancori, dispetti, ostilità, case in guardia, fatti brutti appena successi), coesione e umore, e decide se il paese è piatto, vivo o teso. Per ora non fa succedere niente: lo si legge in F3, riga "paese: …" (PR #68).
- Scheda 9, solo progetto: il regista che misura il paese (tensione, coesione, calma) e fa scattare gli eventi al momento giusto (la campana di notte, la lite in piazza, la castagnata, Ginevra che sparisce), in `docs/schede/09_regista.md` (PR #67).
- Gli abitanti ti cercano. Se uno ha qualcosa da dirti (un grazie, una sfuriata, una pace, un invito) e vi trovate nello stesso posto, ti viene incontro e ti chiama: se ti fermi apre lui il dialogo, se te ne vai lascia perdere e ci riprova dopo qualche ora. Non ti insegue per il paese e non si alza da un impegno importante (PR #66).
- Ti invitano a bere un bicchiere: chi si sente solo e ti stima ti dà appuntamento all'osteria per la sera. Puoi dire di no senza danno. Se dici di sì e ti fai vedere è una bella serata che avvicina; se dici di sì e non vai, ti ha aspettato per niente e se lo ricorda (PR #66).
- La prova di due settimane di paese ha un secondo caso: si parte da un insulto vero tra due abitanti e si controlla che in tre settimane la cosa si spenga, senza diventare una faida (PR #65).
- Intenzioni sociali con te, primo pezzo: quando parli con un abitante, quello che aveva in mente per te lo dice lui per primo, dopo il saluto: un grazie se gli hai portato qualcosa, una sfuriata se è impulsivo e ce l'ha con te (e dopo gli brucia meno), una pace se è retto e ci teneva (PR #65).
- Chi ce l'ha con qualcuno e ha un po' di confidenza con te te ne parla male: "occhio a Ottavio…", e quella voce entra tra le cose che sai (PR #65).
- Gli abitanti ti chiedono una mano: se a uno manca un oggetto per un suo obiettivo e ti stima, te lo chiede. Puoi dire "Ci penso io" o "Non posso". Un no non costa niente; un sì è una promessa: se entro due giorni glielo porti vale più di un regalo, se non ti fai vedere se lo ricorda (PR #65).
- Intenzioni sociali, quarto pezzo: le parole hanno uno scopo. Chi ce l'ha con qualcuno e non è tipo da sfuriate (Rosa) ne parla male con chi capita: la stima degli altri per quella persona cala un po', e se la maldicenza arriva all'interessato se la prende con chi l'ha messa in giro (PR #64).
- Gli amici si difendono: nessuno racconta in giro il male di chi stima, e chi sente una cattiveria su un amico ci crede meno e guarda storto chi la porta. A un amico, invece, si dice per prima cosa il torto che gli hanno fatto (PR #64).
- Una mano a chi è fermo: chi viene a sapere che una persona che stima è bloccata con un obiettivo perché le manca qualcosa va a portarglielo, e l'altro poi vorrà ringraziare. Oggi capita di rado, perché quasi tutti gli obiettivi hanno un ripiego (PR #64).
- Nuova prova automatica: due settimane di paese senza giocatore con i rapporti in funzione. La stima media tra abitanti non scende da sola e nessuno litiga dal nulla (PR #64).
- Intenzioni sociali, terzo pezzo: gli inviti. Chi si sente solo e incontra qualcuno che stima lo invita a bere un bicchiere all'osteria la sera stessa: l'impegno entra nell'agenda di tutti e due (si vede in F3) e ci vanno davvero. Una bella serata avvicina, una buca brucia, e chi non stima l'altro dice di no (PR #63).
- Intenzioni sociali, secondo pezzo: gli abitanti fanno pace da soli. Chi è retto e posato va a chiarirsi con un amico che l'ha ferito; chi ha fatto una sfuriata, a mente fredda, torna a scusarsi, e l'altro accetta più o meno volentieri secondo il carattere (PR #62).
- Se due abitanti si incontrano e uno aveva qualcosa da dire all'altro (un grazie, una scusa, una sfuriata), glielo dice lì, senza aspettare la visita; e tra i presenti cerca per primo proprio lui (PR #62).
- Intenzioni sociali, primo pezzo: ogni abitante ora ha in testa cosa vuole da chi (ringraziare, stare insieme, fare pace, dirne quattro, parlarne male, stare alla larga), secondo la stima, il carattere e quanto si sente solo. Si legge in F3 alla riga "vuole", con il perché. Le visite ricambiate e le sfuriate nascono da qui; il resto arriva con le prossime PR (PR #61).
- Scheda 8, solo progetto: le intenzioni sociali degli abitanti (ringraziare, fare pace, inviti, sparlare, aiutare, venirti incontro), in `docs/schede/08_intenzioni_sociali.md` (PR #60).
- Ricordi, quarto pezzo: puoi rimediare. Se un abitante ricorda un tuo torto, nel dialogo compare "Le devo delle scuse": per una scortesia funziona bene, per un furto poco, e vale una volta sola per torto (`sim/dialogue/grudge_talk.gd`) (PR #59).
- Quando un abitante ti nega un favore o non ti apre la porta per via di quello che ricorda, te lo dice in faccia ("Non mi sono scordato che mi ha insultato"). Confidenze, favori e porta ora dipendono dalla stima, cioè anche da quello che ricorda di te, nel bene e nel male (PR #59).
- Ricordi, terzo pezzo: dai ricordi nascono obiettivi. Chi ha ricevuto una visita in un brutto momento nei giorni dopo va a ricambiarla (Ottavio e Rosa passano da don Livio) (PR #58).
- Chi è impulsivo e ce l'ha con qualcuno va a casa sua a dirgliene quattro: si sfoga e il rancore si dimezza, ma all'altro non fa piacere e se lo ricorda (PR #58).
- Dopo un furto, uno scasso o un intruso un abitante tiene la casa chiusa a chiave per giorni, finché il ricordo è vivo, non più solo per qualche ora. E per un po' evita il posto dove gli è successo qualcosa di brutto, se può andare altrove (PR #58).
- Ricordi, secondo pezzo: la stima cambia quello che gli abitanti fanno. Chi ce l'ha con qualcuno non gli attacca discorso, e parla più volentieri con chi stima (PR #57).
- Se alla fontana c'è qualcuno con cui ce l'ha (anche tu), un abitante va a bere da un'altra parte, se ce n'è una non troppo lontana (PR #57).
- Una tavolata con una persona sgradita gli piace meno. I più impulsivi saltano un impegno pur di non trovarsela davanti, e poi ci restano male; gli altri ci vanno e tengono il muso (PR #57).
- Ricordi, primo pezzo: quello che un abitante ricorda di qualcuno diventa un giudizio che dura giorni. La sua stima di una persona è l'affetto di sempre più questo giudizio fresco: un insulto brucia per qualche giorno, un furto per un paio di settimane, un regalo compensa (`sim/mind_memory.gd`) (PR #56).
- Una cosa sentita dire pesa meno di una vista, e ancora meno se chi la racconta non è creduto. Un torto fatto a lui pesa più di uno fatto a un altro. I guai degli altri (un obiettivo fallito) non gli fanno antipatia (PR #56).
- Il carattere decide quanto dura un rancore: chi è retto, fiducioso e socievole perdona prima, gli altri rimuginano. Un ricordo forte, quando viene dimenticato, lascia il segno: non ricorda più il perché, ma quella persona gli piace meno (PR #56).
- In F3 la scheda dell'abitante mostra la stima che ha di te e degli altri, con il ricordo che pesa di più (PR #56).
- Un favore finito che non sei ancora passato a ritirare non sparisce più dopo due settimane: l'abitante te lo tiene da parte finché non glielo chiedi (PR #55).
- Scheda 7, solo progetto: come i ricordi cambieranno le scelte degli abitanti (stima, rancore, perdono, rimedi), in `docs/schede/07_ricordi_e_scelte.md` (PR #55).
- Obiettivi, quarto pezzo: il giocatore entra nella settimana degli abitanti. Chiedendo "cosa fa?" un abitante racconta l'obiettivo che ha in ballo e a che passo è (`sim/dialogue/goal_talk.gd`) (PR #54).
- Se a qualcuno manca un oggetto per il suo obiettivo e ce l'hai in tasca, nel dialogo compare "Le ho portato questo": lui smette di andarselo a cercare, ti vuole più bene e si fida di più (PR #54).
- Favori: tra le chiacchiere puoi chiedere a Ernesto un po' di verdura dell'orto e a Rosa due patate con la corriera. Se si fidano abbastanza dicono di sì, ci lavorano nei giorni dopo e poi te lo consegnano; se non ce la fanno, lo ammettono (PR #54).
- Scopo di vita: lo puoi chiedere, ma te lo dice solo chi ha abbastanza confidenza con te (PR #54).
- Carattere riservato: chi è poco socievole (Ernesto, Ottavio) i suoi guai se li tiene. Non ti dice che un obiettivo è fermo o fallito, a meno che si fidi molto, e non lo racconta in giro agli altri (PR #54).
- All'ora di un impegno un abitante lascia l'azione lunga che sta facendo anche se ha un po' di fame o di sete: prima restava lì e saltava l'impegno (Giulia e le foto alla miniera, Ottavio e la mungitura) (PR #54).
- Obiettivi, terzo pezzo: adesso nascono da soli. Un abitante si dà un obiettivo quando valgono le sue condizioni: la stagione, il carattere, un ricordo fresco, qualcuno giù di morale lì accanto, e un po' di caso (`sim/goals/goal_triggers.gd`) (PR #52).
- Don Livio, se vede qualcuno col morale a terra, nei giorni dopo passa a trovarlo a casa: all'altro fa bene, gli vuole un po' più bene e se lo ricorda. Se trova la porta chiusa a chiave non insiste (PR #52).
- Giulia, curiosa com'è, d'autunno ogni tanto decide di fotografare i larici e poi sceglie le foto migliori. Ottavio, quando salta la mungitura della sera, il giorno dopo vuole rimettersi in pari con le bestie; non sempre ci riesce, e allora ci resta male (PR #52).
- La legna per l'inverno a Ernesto viene in mente da sola all'inizio dell'autunno, una volta sola (PR #52).
- Obiettivi, secondo pezzo: un passo può dare oggetti e averne bisogno. Ernesto fa legna nel bosco tre giorni di fila, si ritrova i ciocchi in tasca e poi li spacca; se gliene manca uno (per esempio perché glielo hai preso) torna prima nel bosco. Senza un ripiego l'obiettivo resta fermo, lui ci resta male e se lo ricorda (PR #51).
- Rosa prepara la cena speciale del sabato: il venerdì pomeriggio ritira le provviste alla corriera, il sabato cucina lo spezzatino. L'obiettivo rinasce da solo ogni settimana (PR #51).
- Don Livio non salta più le visite quando in casa non trova nessuno: va a fare due parole con chi passa in piazza (PR #51).
- Obiettivi a più passi, primo pezzo: un abitante può avere uno scopo che dura giorni, fatto di passi in ordine che entrano da soli nei buchi liberi della sua agenda. Il primo è di Ernesto: la legna per l'inverno (prima nel bosco, poi al ceppo). Riuscirci o lasciar perdere tocca l'umore e resta come ricordo (`sim/goals/`) (PR #49).
- Ogni abitante ha uno scopo di vita, per ora solo raccontato. In F3 si leggono obiettivo in corso, passo e scadenza, e lo scopo di vita (PR #49).
- Chi lavora in piedi a una postazione (fornelli, bancone, altare, orto) resta un corpo solido e non viene più spostato di peso sul punto: non lo si attraversa (PR #49).
- Agenda: ogni abitante ha impegni con un orario (mungitura alle 5, messa alle 7, orto alle 8, servizio all'osteria, a letto alle 22...). All'ora giusta lascia quello che sta facendo e ci va, anche se non ne ha voglia; un bisogno urgente passa davanti e poi l'impegno riprende. Non sono orari rigidi: i più impulsivi arrivano un po' dopo (PR #46).
- Ogni impegno si chiude con un esito: rispettato, in ritardo o saltato. Saltarlo abbassa l'umore per qualche ora e la voglia di rendersi utili, e diventa un ricordo ("oggi ha saltato la messa"); rispettarlo fa bene (PR #46).
- Giornate tipo dei cinque e partita a carte del giovedì alle 21 all'osteria (Ernesto, don Livio e Ottavio al tavolo, Rosa al banco, Giulia a far domande). Azioni nuove: spaccare la legna, cucinare per l'osteria, l'orto della canonica, la mungitura della sera, il pranzo al sacco al pascolo (PR #46).
- Le attività si fanno al posto giusto con il gesto giusto: Rosa serve dietro il banco e cucina ai fornelli, don Livio celebra all'altare e tira la corda della campana, Ottavio munge sullo sgabello, Ernesto zappa nell'orto e spacca la legna al ceppo, Giulia scrive al portatile, a tavola si mangia seduti (`NpcAction.station`, `actors/npc/npc_spot.gd`) (PR #46).
- Il tempo scorre più piano: un'ora di gioco dura 2 minuti e mezzo reali (prima 1 minuto), una giornata un'ora. Le attività si fanno in tempo a guardare (PR #46).
- Chi è in visita non resta più chiuso dentro se il padrone esce e chiude a chiave: da dentro la porta si apre sempre (PR #46).
- Pannello F3: l'agenda del giorno dell'abitante più vicino, con cosa ha fatto (✓), cosa sta facendo (%), chi è in ritardo (!) e cosa ha saltato (✗); per gli altri il prossimo impegno (PR #46).
- Gli NPC non restano più incastrati: seguono il percorso senza tagliare le curve contro gli stipiti, si girano attorno a vicenda (e attorno a te), non si fermano più davanti a un oggetto per terra, non saltano più sui mobili e in un luogo affollato ognuno si mette nel suo angolo (PR #45).
- Se uno resta comunque fermo prova da solo, in ordine: ricalcolare la strada, tornare indietro e riprovare di lato, chiedere permesso passando tra gli altri, rimettersi sul sentiero; alla fine chiede aiuto ad alta voce e per un'ora lascia perdere quel posto. Nel pannello F3 si vede a che punto è ("cammino: ...") (PR #45).
- Prova lunga automatica: la CI fa vivere il paese vero per una giornata di gioco e fallisce se qualcuno resta bloccato (`tests/soak/`) (PR #45).
- `docs/schede/05_vita_npc.md`: panoramica della vita degli NPC (agenda, esiti e umore, postazioni, scala del tempo), cosa c'è e cosa manca, ordine dei lavori (PR #45).
### Mondo
- Cielo e nebbia si aggiornano una volta per minuto di gioco invece che a ogni fotogramma: meno lavoro per la scheda video, nessuna differenza visibile (PR #43).
- Ingressi alternativi: ogni casa abitata ha una finestra del piano terra (sul retro o sul fianco) che si apre con E e, aperta, si scavalca con E. Aprirla cigola e scavalcarla fa rumore: chi è vicino se lo ricorda ("qualcuno è passato dalla finestra") e chi guarda ti vede (`world/finestra.gd`). La regola "ogni casa ha più di un ingresso" è nella guida di stile (PR #42).
- Meteo e atmosfera: ogni giorno è sereno (cielo azzurro limpido, sole caldo), velato o nebbioso, sempre lo stesso a parità di giorno (il primo giorno è sereno). Di notte cielo e nebbia diventano blu scuro insieme al sole, con crepuscolo caldo all'alba e al tramonto (`world/day_night.gd`, vedi `docs/STILE.md`) (PR #39).

### Audio
- Impostazioni audio: F10 apre un pannello con volume generale, ambiente, effetti e campane, salvato tra una sessione e l'altra. Le campane partono a metà volume (PR #33).

### Interazione
- Feeling dei comandi: tutti i valori (velocità, scatto e frenata, salto, mouse, camera, velocità del testo nei dialoghi, velocità delle azioni) in un unico file, `data/feeling/giocatore.tres`, da ritoccare dall'editor. Nuovi: frenata più decisa, controllo in aria, salto con tolleranza sul bordo e prima di atterrare, oscillazione della camera camminando, abbassamento all'atterraggio, campo visivo più largo correndo, accovacciarsi più rapido (PR #32).

### Dialoghi
- Il borbottio ha 12 sillabe diverse per voce invece di 6: si ripete meno (PR #83).
- Borbottio alla Animal Crossing mentre compaiono le battute: sillabe senza parole generate al volo, con un timbro diverso per ogni abitante (più basso per i più alti) che sale e accelera quando è di buon umore. Volume "Voci" nel pannello F10 (PR #41).
- Dialoghi per argomenti con tutti e cinque gli abitanti: botta e risposta con domande che seguono la risposta, tre livelli di sincerità (superficie, mezza verità, verità) secondo fiducia e affetto, argomenti in `data/dialogue/argomenti/<npc>.tres` (PR #26).
- Gli NPC ricordano cosa ti hanno già detto ("Gliel'ho già detto"), si spazientiscono se insisti e alla fine chiudono; rifiutano, cambiano discorso o mentono vicino ai loro segreti; le domande sospette alzano il sospetto e diventano voci ("il forestiero fa domande sulla miniera") (PR #26).
- Il giocatore impara cose parlando e trovando oggetti (foto del '74, lettere, diario): si sbloccano domande nuove anche con altri NPC, e si possono smascherare le bugie (PR #26).
- "Cosa pensa di…": opinioni sugli altri abitanti tratte da affetto e fiducia veri, con frasi su misura per ogni coppia (PR #26).
- Voci: racconta quelle che hai sentito o inventane di nuove; l'NPC decide se crederci, e una bugia che arriva alla persona interessata si ritorce contro chi l'ha messa in giro (PR #26).
- "E: usa" al posto di "E: parla" su porte, frigoriferi e contenitori (PR #26).

### Strumenti
- I test ora falliscono anche quando si interrompono a metà per un errore di script (per esempio un valore nullo) o scrivono un errore nel log: prima il runner li contava come passati. `tests/error_log.gd` raccoglie gli errori di Godot durante ogni test (PR #54).
- `docs/schede/06_obiettivi.md`: progetto degli obiettivi a più passi degli NPC (ricette di passi che entrano in agenda, quattro PR piccole). Solo documento (PR #47).
- Pannello del Debugger pulito: corretti tutti i 66 avvisi gialli di GDScript (variabili senza tipo nei cicli, divisioni tra interi, nomi che coprivano proprietà di Godot). Il controllo di avvio, e quindi la CI, ora fallisce se uno script ha un avviso nuovo, indicando file e riga (`tools/ci/controlla_avvio.sh`, `tools/ci/elenca_avvisi.gd`) (PR #43).
- `docs/STILE.md`: guida di stile breve (palette, forme e scala low-poly, regole contro z-fighting e oggetti sospesi, luce e nebbia di giorno e di notte, interfaccia, cosa allegare a una PR visiva). Solo documento, nessun asset toccato (PR #31).
- `docs/ARCHITETTURA.md`: nuovi debiti tecnici da chiudere prima del salvataggio (stufa, stato dei dialoghi, oggetti per terra, porte, enum) e regola "ogni classe nuova nasce salvabile" (PR #29).
- Riordino, senza novità nel gioco: i tre file più grossi sono stati spezzati. Dal personaggio escono serrature e furti (`character_locks.gd`, `character_theft.gd`), dalle mani il testo a schermo e gli effetti (`hands_hud.gd`, `hands_effects.gd`), dall'inventario la costruzione della finestra e l'aspetto delle caselle (`inventory_layout.gd`, `inventory_item_view.gd`). Nessuna funzione pubblica cambia nome, tranne `Character.game_hour()` e `start_long_action()` (prima con il trattino basso) (PR #28).
- Schede tecniche dei prossimi sistemi, scritte prima del codice: proprietà di case, stanze e contenitori con allerta e fiducia; ostilità a gradi e combattimento (un tasto para, l'altro attacca; armi da fuoco mortali a testa e cuore); oggetti ingombranti e lancio; salvataggio. Con ordine di lavoro e dipendenze (`docs/schede/`) (PR #24).
- Scheda del combattimento: deciso che la morte degli NPC è permanente, con soccorso (chi cade resta moribondo qualche ora e si salva se soccorso; testa e cuore uccidono subito) (PR #27).

### Percezione e furti
- Bussare alle porte (tasto **B** davanti alla porta d'ingresso di una casa): se il padrone è in casa e sveglio dice "Sì? Chi è?", viene alla porta, la apre e parte il dialogo sulla soglia con la domanda "Posso entrare?". Decide secondo fiducia, affetto, carattere e ora: Rosa apre volentieri anche agli sconosciuti, Ernesto no; di notte quasi nessuno; chi ti crede un ladro o è arrabbiato con te ti chiude la porta in faccia. Se ti fa entrare sei suo ospite per tre ore. Se non c'è nessuno, "Nessuno risponde." (`sim/property/visit_rules.gd`, `actors/npc/npc_door_visit.gd`) (PR #48).
- Entrare in casa d'altri senza bussare: se il padrone ti vede dentro e non sei suo ospite né di casa (fiducia alta), si allarma: "Chi ti ha fatto entrare?", si fida meno, ti tiene d'occhio e per un giorno chiude la porta a chiave. Entrare dopo che ti ha detto di no, o farlo di nuovo, è peggio, fino all'ostilità per i caratteri più impulsivi (PR #48).
- Rubare in casa degli NPC: prendere roba che ha un padrone (dai contenitori di casa sua o da terra) è un furto. Se il padrone ti vede reagisce secondo il carattere, più arrabbiato che per il borseggio; chi altro ti vede se lo ricorda, si fida meno di te e, se è amico del padrone, ti avverte. Il ricordo "ha rubato a..." gira come voce (`sim/perception/home_theft.gd`, `WorldState.report_item_taken()`) (PR #35).
- Se nessuno ti vede, il padrone se ne accorge quando torna a casa e lo dice ad alta voce. Sospetta di chi ha visto in casa sua nelle ore prima (quello di cui si fida meno): gli toglie fiducia, diventa sospettoso e lo racconta in giro. Per tre giorni tiene la porta chiusa a chiave anche se di solito la lascia aperta. Se rimetti l'oggetto al suo posto prima che se ne accorga, non succede niente (PR #35).
- Gli NPC vedono e sentono: cono visivo con la coda dell'occhio, muri che nascondono, luce del giorno e delle lampade di casa (di notte al buio si passa inosservati), passi che si sentono (correre fa rumore, accovacciati quasi niente); chi dorme non vede e sente poco. Ogni NPC ha un misuratore di quanto si è accorto di te: sente qualcosa → si gira a guardare ("Chi c'è?"), poi ti vede (`sim/perception/`, `actors/npc/perception.gd`) (PR #23).
- Se un NPC ti vede in casa sua lo sa finché non esci: non lo puoi sorprendere (PR #23).
- Indicatore in alto "NASCOSTO / TI SENTONO... / VISTO" con barra, "buio" e "casa d'altri"; compare quando sei accovacciato o qualcuno ti nota (`ui/stealth_indicator.gd`) (PR #23).
- Rubare dalle tasche degli NPC: accovacciato e non visto, E su un NPC apre le sue tasche; ogni oggetto preso è un rischio (più è sospettoso e più l'oggetto pesa, più è facile che si giri; chi dorme si accorge poco). Gli oggetti in mano non si prendono. Se si allontana le tasche si chiudono (PR #23).
- Scoperto a rubare, l'NPC reagisce secondo il carattere: sospetto, avvertimento, ostile (ti insegue e ti minaccia, non ti parla più) o fuga (scappa gridando). Il ricordo "ha rubato" passa a chi ti vedeva e gira come voce; l'ostilità cala di un grado alla volta col tempo. Se non ti scopre, si accorge del furto ore dopo e, se sospettava di te, diventa sospettoso (PR #23).
- Pannello F3 completo: quanto ogni NPC ti percepisce, ostilità, se sa che sei in casa, furti da notare (PR #23).

### Natura
- Funghi del Piemonte: 26 specie con nome "Nome scientifico - nome comune" (porcini edulis, pinophilus, aestivalis e il rarissimo aereus, ovolo buono e malefico, tignose, psilocibe, steccherino, gallinaccio, boleto baio, tre porcinelli, grifola, laricino, mazza di tamburo, porcino malefico, chiodino e falso chiodino, trombetta dei morti, cortinario orellano, porcino amaro, colombina rossa, falso tartufo). Nascono per mese, quota, alberi ospiti, vicinanza al torrente e pascoli concimati, e marciscono dopo tre giorni (`data/natura/`, `sim/nature/`) (PR #16).
- Mangiare funghi ha conseguenze: tossici e allucinogeni deformano la vista, i mortali (Amanita phalloides, Cortinarius orellanus) colpiscono dopo ore o giorni e uccidono; ci si risveglia malconci (PR #16).
- Castagne sotto i castagni, mirtilli sotto le conifere, fragoline, genziana, stella alpina, arnica e rododendro in quota (PR #16).
- Animali: cinghiali (caricano se feriti), lepri, il gatto della piazza, il cane di Ottavio, mucche e capre nel recinto della cascina; scappano, gironzolano, dormono, fanno il loro verso e lasciano bottino (carne, zanne, pelle, collare) (PR #16).
- Il maiale di Ernesto lo segue e raspa la terra dove c'è il tartufo bianco (Tuber magnatum): l'unico modo di trovarlo (PR #16).
- Pannello F3 completo: mese, com'è il posto dove sei, cosa ci può nascere adesso, la tua salute (PR #16).

### Audio
- Il gatto della piazza per ora sta zitto: il suo verso verrà rifatto (PR #20).
- Passi più morbidi e più bassi: un tonfo sordo con un filo della superficie, senza fruscii acuti (PR #20).
- Il gorgoglio della fontana si ferma e si libera all'uscita dal gioco: niente più avvisi di memoria nel log (PR #15).
- Primo audio, tutto generato da codice: vento, uccelli di giorno e grilli di notte, campana che batte le ore (7–21), passi di giocatore e NPC su erba, pietra, legno e ghiaia, salto, raccolta, spari, fendenti, gorgoglio della fontana; suoni pronti per porte, serrature e animali (`autoload/audio.gd`, `docs/AUDIO.md`) (PR #14).

### Mondo
- Postazioni delle attività per la routine degli NPC (`world/postazione.gd`, classe `Workstation`, gruppo `postazioni`): punti con tipo, luogo e orientamento davanti ai fornelli di ogni casa (pentola sulla stufa), dietro il banco e in cucina all'osteria, ai quattro posti del tavolo delle carte (con carte, bicchieri e bottiglia), sullo sgabello da mungitura della stalla di Ottavio (con il secchio), dietro l'altare e alla corda della campana (PR #38).
- Strade e sentieri rifatti: hanno uno spessore con i fianchi di pietra, il terreno sotto è spianato e non li buca più, i tornanti sono curve rotonde; dove un sentiero passa sopra un altro c'è un muretto. Un test controlla che il terreno non spunti mai sopra una strada (`tests/unit/test_roads_on_terrain.gd`) (PR #36).
- Fontana: tolto il vecchio getto a colonnina, restano solo i cubetti d'acqua (PR #36).
- Attorno al paese la valle sale a pianori, gradini di 5 m con scarpate ripide, collegati da sentieri di terra a tornanti; uno porta dritto alla cascina. Torrente, zone di quota e funghi restano dove erano (`tools/modelli/terreno.py`) (PR #30).
- La cascina e il suo recinto non sono più sospesi nel vuoto: poggiano su un pianoro, e un test controlla che nessun edificio galleggi sopra il terreno (`tests/unit/test_buildings_grounded.gd`) (PR #30).
- Dalle cannelle della fontana cadono cubetti d'acqua (`world/getti_fontana.gd`) (PR #30).
- Niente più cubetti verdi che galleggiano vicino ai castagni (erano i ricci, appesi nel vuoto) (PR #20).
- Scritte sopra i personaggi più piccole (PR #20).
- Le stufe delle case e dell'osteria si accendono con E se hai della legna (la consuma): ogni pezzo scalda per 3 ore, con la luce del fuoco e lo sportello che brilla (`world/stufa.gd`) (PR #20).
- Porte e contenitori dicono cosa fanno sotto il mirino ("E: apri frigorifero"), non più "E: parla" (PR #20).
- Porte vere in tutte le case: E le apre e le chiude, quelle chiuse a chiave non si aprono ("Chiusa a chiave."); gli NPC con la chiave le aprono passando e se le richiudono dietro. Osteria e chiesa restano aperte (`world/porta.gd`) (PR #19).
- Contenitori nelle case: comodino, baule, credenza e frigorifero, già pieni di cose che raccontano chi ci abita: la chiave di scorta, lettere, fotografie, diari, soldi nascosti, la spesa (`world/contenitore.gd`, `CONTENUTI` in `genera_paese.py`) (PR #19).
- La cantina di Ernesto nel sottoscala, chiusa a chiave: sacchi, attrezzi, macchie scure, un'impronta di mano e una botola incatenata che non si apre (PR #19).
- Di notte i vetri delle case brillano quando dentro c'è la luce accesa (PR #19).
- All'imbocco della miniera c'è il banco del fabbro (tag `fabbro`): lì si copiano le chiavi (PR #19).
- Valle a zone: un torrente scende lungo il fondovalle; sotto boschi di castagni, faggi, betulle e querce, più in alto abeti rossi, abeti bianchi e larici, pioppi lungo l'acqua. Le zone e gli alberi sono dati (`data/terreno/valle.json`) che il gioco legge con `TerrainZones` per sapere dove nascono funghi e animali (PR #13).
- Cascina a ovest del paese con stalla, fienile, letamaio, pascoli concimati, recinto, mucche e capre; nuovi luoghi `cascina` e `pascolo` (PR #13).
- Il paese vero nella scena di gioco al posto dei blocchi grigi (`world/paese.tscn`, generata da `tools/modelli/genera_paese.py`): valle, piazza, strade, otto edifici attorno alla fontana, luoghi degli NPC dentro le case e davanti a stalla, bosco, miniera e fermata (PR #11).

### Modelli e asset
- Postazioni della routine, seconda parte: orto con aiuole rialzate, vialetti, cancelletto, zappa e annaffiatoio (Ernesto e, nuovo, dietro la canonica), ceppo con l'accetta davanti alla catasta, statuine e trucioli sul banco da intaglio, portatile e macchina fotografica sul tavolo di Giulia e il suo treppiede dietro casa, breviario sulla panchina di don Livio e libri sul suo tavolo, un catino con specchio al piano di sopra di ogni casa, cassetta della posta alla fermata. Ognuno ha il suo punto per l'NPC (`zappare`, `spaccare_legna`, `intagliare`, `scrivere`, `fotografare`, `leggere`, `lavarsi`, `posta`). Ora si arriva anche dietro il banco dell'osteria e dietro l'altare (PR #44).
- Meno sfarfallii: le facce sovrapposte dei modelli (panchine, cartelli, case, fioriere) vengono separate da sole quando si generano (`lowpoly.fix_coplanar`); capelli e fronte degli NPC non si compenetrano più (PR #30).
- Ante delle porte, botola, comodino, baule, credenza, frigorifero d'epoca; 15 ricordi raccoglibili (lettere, fotografie, diari, banconote, barattolo di monete) con una storia per ogni casa (PR #19).
- Nuovi alberi (betulla, faggio, castagno con i ricci, quercia, pioppo), cascina, recinto del pascolo, mucca e capra (PR #13).
- Osteria "Al Cervo" con bancone e tavolate, chiesetta con campanile e banchi, ingresso della miniera, fermata della corriera; mobili dentro le case (tavolo, panche, stufa, lavello, letto, cassapanca) (PR #11).
- Valle vera attorno al paese: terreno con versanti, strada che arriva da sud e una che riparte a nord, cime innevate, migliaia di abeti e larici, arredo della piazza (panchine, lampioni, tigli, bacheca, carretto, botti) (PR #3).
- 28 oggetti raccoglibili generati da codice: frutta e verdura, attrezzi, armi bianche, pistola, fucile da caccia, munizioni; un tipo in `data/items/` per ognuno, la mela segnaposto sostituita (PR #8).

### IA NPC
- 16 animazioni nuove per la vita del paese: giocare a carte, mungere, cucinare, servire al banco, pregare, celebrare la messa, zappare, spaccare la legna, leggere, scrivere al portatile, fotografare, suonare la campana, mangiare e bere seduti a tavola, salutare, chiamare aiuto (PR #37).
- Gli NPC si siedono davvero sui banchi della chiesa, sulle panche delle tavolate (case e osteria) e sulle panchine della piazza, invece che per terra: vanno al posto libero più vicino con una nuova animazione "seduto sulla panca" (PR #34).
- Nessuno resta più incastrato tra l'anta aperta e lo stipite uscendo di casa (Giulia restava bloccata dietro la sua porta) (PR #34).
- Sopra la testa di ogni NPC una piccola nuvoletta con una faccina mostra il suo umore (contento, così così, scontento, arrabbiato); sparisce mentre ci parli (PR #40).
- Modalità debug completa (F3 due volte): scheda dell'NPC più vicino con i bisogni a barre, cosa sta facendo e perché, a cosa pensa, il ricordo più forte e cosa pensa di te; una riga per gli altri NPC (PR #40).
- Niente più NPC bloccati davanti alle porte chiuse: Don Livio fa visita solo a chi è in casa e ha la porta aperta, chi trova una porta chiusa a chiave rinuncia per qualche ora e fa altro, e chi spinge contro un'anta chiusa la apre anche se è fermo (PR #22).
- Quattro nuovi abitanti con la loro giornata: Rosa (posta alla corriera, osteria a pranzo e la sera), Don Livio (messa del mattino, visite alle case, canonica, campana, briscola), Giulia (lavora in piazza dove c'è segnale, foto al bosco e alla miniera, domande all'osteria), Ottavio (stalla all'alba, capre al prato, la sera parla con Ginevra). La domenica quasi tutti a messa (PR #18).
- Calendario: giorni della settimana, mesi e stagioni (si parte lunedì 1 ottobre); le azioni possono valere solo certi giorni (PR #18).
- Ogni casa ha una dispensa che si svuota mangiando e si riempie facendo la spesa all'osteria; se è vuota si mangia all'osteria (PR #18).
- Dormono nel proprio letto al piano di sopra, la luce di casa si accende la sera e si spegne quando dormono o escono (PR #18).
- Abitudini con le chiavi: porta aperta di giorno (Rosa, Don Livio), sempre chiusa (Ernesto, Giulia), chiave sotto lo zerbino (Ottavio); chiave di scorta nascosta in casa (PR #18).
- Chiacchiere tra NPC al massimo una volta all'ora con la stessa persona (debito D4) (PR #18).
- Un NPC a casa si accorge se una sua chiave non è più né addosso né nei suoi cassetti, e chi sente forzare o scassinare una serratura se lo ricorda: diventano ricordi e voci (PR #17).
- Gli NPC non si incastrano più negli angoli delle case: all'avvio aspettano che la navmesh sia pronta, se restano bloccati ricalcolano il percorso e il loro corpo è un po' più snello della distanza che la navmesh tiene dai muri (PR #12).
- Gli NPC camminano sulla navmesh del paese, cotta all'avvio: girano attorno alle case ed entrano dalle porte (PR #11).
- Nuovi bisogni (sete, igiene, divertimento, scopo), soddisfazione generale come umore, scelta della fonte d'acqua più vicina (casa, fontana, osteria aperta), interruzione per bisogni urgenti (PR #2).
- Frasi di base comuni a tutti gli NPC più frasario per NPC, scelte per situazione, umore, ora e affetto (PR #2).
- Un'animazione per ogni azione degli NPC (dormire, bere, lavarsi, orto, intagliare, mangiare, osteria, giro in piazza, stare seduto), colori e statura nella scheda `.tres` (PR #5).
- Le chiacchiere col giocatore fanno salire l'affetto al massimo una volta all'ora di gioco: aprire il dialogo di continuo non serve più (PR #9).
- Ernesto va nel bosco a prendere la legna solo se ne ha poca e la consuma intagliando; la catasta nel bosco si riforma (PR #7).
- Gli NPC hanno le stesse due mani e lo stesso zaino del giocatore: tengono in mano quello che raccolgono e si vede addosso (PR #10).

### Interazione
- Serrature e chiavi: ogni casa ha la sua chiave in due copie (una la porta addosso il proprietario, l'altra è nascosta in casa); F guardando una porta la chiude o la apre a chiave, la scassina con un grimaldello in mano o la forza con un attrezzo (piccone, accetta, martello...), che rompe la serratura e si sente da lontano. Il fabbro fa le copie. Parti con la chiave di casa e un grimaldello (PR #17).
- Contenitori: aprendo un comodino, un baule o un frigo l'inventario mostra anche le sue caselle, per prendere o mettere dentro (PR #17).
- Vista 3D di ogni oggetto dall'inventario (Esamina): gira da solo, si ruota trascinando col mouse, zoom con la rotellina (PR #17).
- Inventario con Tab: caselle disponibili, peso, dettagli dell'oggetto; si sceglie cosa tenere nella mano principale e in quella secondaria (anche col clic destro), si posa a terra. Uno zaino trovato nel mondo, indossato sulla schiena, aggiunge 12 caselle e 15 kg (PR #10).
- Dialogo a scelta multipla in stile gioco di ruolo: premendo E su un NPC il giocatore si ferma e lo guarda, in basso compare la finestra con la battuta dell'NPC e le risposte numerate (1–9 o clic, Esc chiude). Risposte in `data/dialogue/scelte_base.tres`: come va, cosa fa, novità (racconta le voci che conosce), domanda personale (serve affetto), insulto (ricordato e rinfacciato), arrivederci (PR #9).
- Pannello di debug (F3) compatto all'avvio: orologio e una riga per NPC; F3 passa a dettagli completi e poi lo nasconde. Testo delle mani più piccolo che non esce dallo schermo (PR #9).
- Base comune `Character` per giocatore e NPC: stesso corpo low-poly animato, stesse azioni fisiche, inventario a peso e posti; raccogliere (E) e posare (G) oggetti (PR #5).
- Mani in prima persona: l'oggetto equipaggiato si vede e si usa; Q/rotellina per cambiarlo, clic per sparare, colpire o mangiare, R per ricaricare (anche aprendo una scatola di munizioni dall'inventario). Pistola e fucile funzionanti, con caricatore, ricarica, pallini e rinculo (PR #8).
- Inventario spostato nella simulazione (`AgentState`, visibile alla mente degli NPC e al salvataggio); tipi di oggetto in `data/items/*.tres`; id degli oggetti stabili dati da un registro salvabile (PR #7).

### Strumenti
- Riordino del codice, senza novità visibili nel gioco: bisogni e soddisfazione stanno ora nella parte comune a giocatore e NPC (`AgentState`), pronti per quando il giocatore avrà fame e sete (debito D1) (PR #25).
- Il luogo di un NPC si ricava da dove si trova davvero e non da dove vuole andare (`PlaceLocator`): chi fa qualcosa in piazza risulta in piazza, e un NPC che si allontana per prendere un oggetto non torna più indietro a metà strada (debito D6) (PR #25).
- Leggere la fiducia di un NPC verso qualcuno non crea più una relazione vuota (`NpcMind.trust_for()`, debito D8). Tabella dei debiti tecnici vuota (PR #25).
- Il progetto passa ufficialmente a Godot 4.7.2: la CI usa la stessa versione del giocatore e si committano i file `.uid` (PR #21).
- Controllo di avvio `tools/ci/controlla_avvio.sh`, anche nella CI: carica ogni script e scena come l'editor e fa partire il paese; fallisce se c'è un errore di script (PR #21).
- Guida di architettura `docs/ARCHITETTURA.md`: regole R1–R13 e debiti tecnici noti (PR #6).
- Generatore dell'omino e delle animazioni (`tools/build_character_model.gd`) e galleria delle animazioni (`tools/animation_gallery.tscn`, F6) (PR #5).
- Registro aggiornamenti (`CHANGELOG.md`) e regola in `CLAUDE.md` per tenerlo aggiornato (PR #4).

## 2026-11-29

### Modelli e asset
- Modelli low-poly generati da codice (`tools/modelli/`, guida in `docs/MODELLI.md`): sei case visitabili dentro (5 NPC + giocatore) e la fontana, con anteprima in `world/anteprima_modelli.tscn` (PR #3).

### Mondo
- Piazza di Pianvecchio in greybox (CSG), ciclo giorno/notte, orologio di gioco (1 min reale = 1 ora) (PR #1).
- Luoghi registrati con `Marker3D` + `place_marker.gd` (PR #1).

### IA NPC
- Ernesto, primo NPC, definito come dati (`data/npcs/ernesto.tres`) (PR #1).
- Bisogni, scelta delle azioni con Utility AI, routine come "spinta" (PR #1).
- Memoria, relazioni e voci che passano tra NPC (`RumorExchange`) (PR #1).

### Interazione
- Controller in prima persona (PR #1).

### Strumenti
- Simulazione separata dalle scene (`sim/`), schermata di debug (F3) (PR #1).
- 15 test automatici e CI che li esegue su ogni PR (PR #1).

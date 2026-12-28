# La bibbia dei personaggi di Pianvecchio

> **Stato: APPROVATA** dall'utente il 28/12/2026 (bozza del 09/12, thread "Rivedere a fondo i personaggi").
> **Già nel gioco** (PR #242): tratti corretti, paure, modo di andare nel panico, desideri, regali graditi e odiati. Ogni scheda finisce con "Nel gioco di oggi".
> **Per ora no** (decisione dell'utente del 22/12): i ricordi di partenza degli abitanti.
> Richiesta dell'utente: *"Per migliorare i dialoghi bisogna migliorare i personaggi. Partiremo da una revisione dei personaggi, del loro carattere e della loro personalità, che va dettagliata molto tra preferenze, hobby, desideri, ecc."*

Questa cartella è la **fonte unica di chi sono gli abitanti**: passato, carattere, gusti, abitudini, desideri, paure, come ricordano, come stanno con gli altri. È la base del grande lavoro sui dialoghi (che dipenderà molto dalla memoria) e delle regole sullo **stato emotivo unico** (un abitante terrorizzato o di fretta non apre nemmeno il dialogo: tira dritto e dice qualcosa al volo).

I segreti restano in `docs/storia/segreti.md` (fonte unica della storia, già approvata): qui si rimanda a loro per sigla (E1, R2…) e si spiega **come il carattere li porta e li difende**.

## Come si legge

- Testo normale = **già deciso** (dall'utente, o già nel gioco).
- 💡 = **proposta** nata in questa revisione e approvata in blocco il 28/12/2026. Non vuol dire che sia già nel gioco: quello che c'è davvero sta in "Nel gioco di oggi", in fondo a ogni scheda.
- ⚠️ = **nota** su un dato vecchio che si è deciso di tenere. ✅ = deciso o corretto.
- **"Per la simulazione"** è il progetto completo dei valori; **"Nel gioco di oggi"** sono quelli veri.

## Gli abitanti

| Abitante | Età | In una riga | Scheda |
| --- | --- | --- | --- |
| Ernesto Bonfanti | 74 | Il vecchio di pietra che cucina il veleno per lasciare qualcosa alla famiglia | [ernesto.md](ernesto.md) |
| Ines Bertola | 33 | Scappata da una vita, ne tiene in piedi un'altra a forza di braccia | [ines.md](ines.md) |
| Michele | 11 | Il bambino che non parla e vede tutto | [michele.md](michele.md) |
| Rosa Pedrazzini | 58 | La regina delle voci che non racconta la sua | [rosa.md](rosa.md) |
| Gigi Pedrazzini | 63 | Il pagliaccio del banco che ha un figlio a cui non può dirlo | [gigi.md](gigi.md) |
| Giuseppina "Pina" Rinaldi | 44 | Conta tutto, tace tutto, non spende niente | [pina.md](pina.md) |
| Nino Rinaldi | 9 | Il megafono del paese, che non sa cosa dice | [nino.md](nino.md) |
| Don Livio Ferrari (Lino) | 66 | Il prete che non crede, il chimico che vuole salvare un tossico | [don_livio.md](don_livio.md) |
| Giulia Moretti | 31 | Tornata per ricominciare, scappata da una notte che non passa | [giulia.md](giulia.md) |
| Ottavio Zanetti | 45 | Il portalettere che parla con una capra e sa aspettare | [ottavio.md](ottavio.md) |
| Cav. Aldo Ferraris | 64 | Il sindaco di un paese che non esiste | [aldo.md](aldo.md) |
| Chiara Rovere | 33 | La maestra perfetta con tre vite di nascosto | [chiara.md](chiara.md) |
| Dott. Ettore Benvenuti | 56 | Il medico senza laurea che ha paura di morire | [ettore.md](ettore.md) |
| Tóni Gallo | 70 | Il margaro dei proverbi, con una moglie sotto un larice | [toni.md](toni.md) |
| App. Salvatore Cuccurullo | 31 | Il napoletano di Treviglio che vuole il caso della vita | [cuccurullo.md](cuccurullo.md) |
| Bill (Guglielmo Ferraris) | 29 | Il figlio cacciato che dorme sotto il naso del padre | [bill.md](bill.md) |

Le relazioni tra tutti, in una tabella sola, sono in [rapporti.md](rapporti.md).

## La forma di ogni scheda

1. **In breve**: età, mestiere, casa, famiglia, aspetto.
2. **Il nodo**: cosa vuole, cosa gli serve davvero, la contraddizione che lo rende vivo.
3. **Il passato**: le tappe della sua vita, con gli anni.
4. **Carattere**: tratti, valori, come cambia (oggi nel gioco e cosa si propone).
5. **Gusti**: cibo e bere, posti, oggetti, argomenti, persone; il regalo giusto e quello sbagliato.
6. **Hobby e abitudini**: i passatempi, i rituali di ogni giorno, i tic.
7. **Desideri**: piccolo (oggi), medio (quest'anno), grande (la vita).
8. **Paure**: concrete (cosa lo spaventa nel mondo) e profonde (cosa teme di perdere).
9. **Emozioni**: come si vede quando è contento, arrabbiato, triste, **terrorizzato**, **di fretta**, ubriaco; cosa dice al volo quando non si ferma a parlare.
10. **Memoria**: cosa non dimentica mai, cosa dimentica subito, i rancori, i ricordi che ha già all'inizio del gioco.
11. **Come parla**: la voce che c'è già, più le aggiunte.
12. **Segreti**: rimando a `docs/storia/segreti.md` e come li difende.
13. **Spunti per i dialoghi**: cosa lo apre, cosa lo chiude, cosa chiede al giocatore.
14. **Proposte**, **Per la simulazione** e **Nel gioco di oggi**.

## Lo stato emotivo unico (dalla conversazione con l'utente del 09/12)

L'utente ha confermato due principi che queste schede preparano:

1. **Uno stato emotivo solo comanda tutto.** Se un abitante è terrorizzato, il dialogo, l'andatura, le animazioni e le scelte leggono quel valore. **Un abitante terrorizzato, o di fretta, non apre il dialogo**: tira dritto e dice qualcosa fuori dalla finestra di dialogo (una battuta sopra la testa). Oggi esistono già `Terror` (spari, morti, zombie: corre a casa e si chiude dentro) e `Hurry` (chi ha fretta si scoccia), ma ognuno nel suo angolo. Per questo ogni scheda dice **come quel personaggio vive ogni stato** (chi urla, chi scappa, chi prega, chi balbetta, chi si paralizza, chi diventa cattivo) e **cosa gli fa paura in particolare** (le cause del terrore non sono uguali per tutti: Giulia va nel panico per una bicicletta, Ettore per il sangue, Tóni per le luci del Lungo).
2. **Tanta memoria, con peso e decadimento.** Pochi ricordi grandi che durano (un morto, uno sparo, un furto) e cambiano davvero il comportamento: evita il posto, evita te, ne parla. Ogni scheda dice **cosa quel personaggio ricorda per sempre e cosa lascia andare**, e i **ricordi di partenza**: cose successe prima che il giocatore arrivi, che l'abitante sa già e di cui parla (la frana del '79, il matrimonio di Ernesto, l'inverno in cui Aldo è stato a letto…). Sono la materia prima dei dialoghi che dipendono dalla memoria.

## Cosa la simulazione legge, e cosa manca

Oggi il carattere nel gioco è: cinque assi (socievolezza, fiducia, curiosità, impulsività, moralità), tratti, valori, gusti (`likes` / `dislikes`), argomenti preferiti, hobby scelti dal carattere, scopo di vita. Le schede usano già questi, e hanno proposto di aggiungere i campi qui sotto.

**A che punto siamo (28/12/2026).** Nel gioco: paure (`Fears`), modo di andare nel panico (`Panic`), desideri piccolo e medio (`WishTalk`; il grande è lo scopo di vita), regali (`GiftTalk`), rancore e gratitudine (`MindMemory`, PR #256), battute al volo per terrore, fretta, rabbia (PR #258). Rimandati dall'utente: ricordi di partenza. Da fare: `non_dimentica`, cibo e bere preferiti, argomenti che aprono e chiudono, tic, valori nuovi, armi di Ernesto, Tóni e Don Livio. La ricaduta di Gigi la fa il thread "Far ricadere Gigi nell'alcol".

| Campo nuovo | Cosa contiene | Chi lo usa |
| --- | --- | --- |
| **Paure** (`fears`) | id di cose che lo spaventano: `armi`, `sangue`, `buio`, `bosco_di_notte`, `divise`, `malattia`, `biciclette`, `fuoco`, `altezza`, `cani`, `luci_del_lungo`, `zombie`, `morti`, `spari`… | `Terror`: le cause del terrore pesano di più per chi ne ha paura (più ore, soglia più bassa); un'arma puntata spaventa di più chi teme le armi |
| **Come vive il panico** (`panic_style`) | uno stile per persona (`scappa`, `si_chiude`, `si_nasconde`, `sparisce`, `urla`, `prega`, `protegge`, `fa_muro`, `si_paralizza`, `affronta_tremando`…): elenco completo in [rapporti.md](rapporti.md), sezione 4 | corpo (andatura, animazione) e battute dette al volo: è la regola dell'utente "terrorizzato = non ti fa due chiacchiere" |
| **Battute al volo** | per ogni stato forte (terrore, fretta, rabbia, ubriaco, astinenza) 3–5 battute dette senza aprire il dialogo | `PassingTalk` / `NpcVoice`, situazioni nuove nelle voci |
| **Profilo della memoria** (`memory`) | `rancore` (0–100: quanto a lungo tiene i torti), `gratitudine` (quanto a lungo tiene i favori), `non_dimentica` (verbi che per lui non sbiadiscono mai: per Ernesto `lied_about`, per Pina `left_unpaid`) | `MindMemory`: decadimento dei ricordi per persona e per tipo |
| **Ricordi di partenza** | 3–6 fatti del passato, con chi c'era e con il peso: diventano `Memory` già presenti all'inizio | dialoghi ("Chiedi di…", vecchi tempi), stima di partenza spiegata invece che numerica |
| **Desideri** (`desires`) | piccolo / medio / grande, con un id | obiettivi che nascono da soli (`GoalTriggers`), favori che chiede al giocatore, regali che gli fanno piacere |
| **Regali** (`gifts`) | oggetti amati, graditi, odiati | `GiftTalk` (oggi i regali leggono solo gli argomenti) |
| **Cibo e bere** (`food`) | piatto e bevanda preferiti, cosa non mangia | ordini all'osteria, regali, battute |
| **Argomenti che aprono / che chiudono** | temi su cui si scioglie e temi su cui si irrigidisce (oltre ai segreti) | `TopicBook`, `Interests`, reazioni nel dialogo |
| **Tic** (`quirks`) | gesti e abitudini visibili (Gigi asciuga sempre lo stesso bicchiere, Ettore si misura la febbre) | animazioni e attività brevi (dopo, con la grafica) |
| **Valori nuovi** | `onore` (la faccia davanti al paese), `liberta` (che nessuno gli dica cosa fare), `sicurezza` (non rischiare) | `CharacterTraits.VALUES`: pesano su ricatti, ordinanze, rischi |

I tratti che si propongono sono quasi tutti tra quelli che esistono già (`CharacterTraits.TRAITS`). Tratti nuovi, nel gioco dal 28/12: `superstizioso`, `vanitoso`, `ipocondriaco`, `ingenuo`, `codardo`, `testardo`. `rancoroso` non serve più: c'è il valore `rancore`, uno per persona. Ognuno ha l'effetto scritto in [rapporti.md](rapporti.md), sezione 3. Lì ci sono anche **i ricordi del paese** (sezione 2): i fatti del passato che più persone ricordano ognuna a modo suo, la materia prima dei dialoghi sulla memoria.

## Doppioni: come si distinguono

Regola dell'utente (05/12): fermi a quindici abitanti più Bill, e niente doppioni. Le coppie a rischio e cosa le separa:

| Coppia | Cosa hanno in comune | Cosa li separa (da tenere forte in ogni battuta) |
| --- | --- | --- |
| Rosa e la Pina | sanno tutto | Rosa **racconta** per sentirsi al centro; la Pina **conta e tace** per avere potere. Rosa regala, la Pina presta a interesse |
| Ernesto e Tóni | vecchi burberi | Ernesto è **orgoglio e lavoro** e vuole rispetto; Tóni è **proverbi, canapa e colpa** e vuole essere lasciato in pace |
| Ettore, Aldo e Cuccurullo | parlano in gergo | Ettore ha **paura** (della morte), Aldo ha **vanità** (del titolo), Cuccurullo ha **voglia di riscatto** (del caso grosso) |
| Chiara e Giulia | trentenni istruite di città | Chiara **piace a tutti e mente con calma**; Giulia **non piace a nessuno e dice la verità con rabbia** (tranne quella su di sé) |
| Nino e Michele | i due bambini | Nino **è tutto fuori** (parla, chiede, ripete); Michele **è tutto dentro** (tace, guarda, scrive) |
| Ottavio e Tóni | uomini delle bestie | dal 05/12 Ottavio è il **portalettere** con una capra sola che "gli parla"; Tóni è il **pastore vero** con il gregge |
| Gigi e Bill | ridono da soli | Gigi ride **per coprire**; Bill ride **perché è fatto e ha paura** |

## L'ex alcolizzato (deciso il 12/12/2026)

**Gigi** ha smesso di bere nel 2017, quando è nato Nino; il giocatore può farlo ricadere nel vino e nella grappa offrendogli da bere, fino a rovinargli la vita (o tirarlo fuori). Dettagli nella sezione "Il vizio di prima" di [gigi.md](gigi.md). 💡 Per la simulazione serve un campo nuovo `vizio` (sostanza, anni puliti, resistenza che cala con l'umore, ricaduta veloce perché il corpo ricorda, gradini della discesa); si appoggia alla dipendenza che c'è già (`Dependence`, `OfferTalk`).

## Le armi in casa (deciso il 12/12/2026)

Oltre all'appuntato, tre abitanti hanno un'arma da fuoco e la vanno a prendere se serve. **Ernesto** ha la doppietta nel baule per difendere la famiglia. **Tóni** ha il fucile in baita per difendere le bestie e il larice. **Don Livio** ha una pistola in sacrestia, avuta dal Biondo, per difendere la miniera. Ognuno ha motivi e modi diversi; i dettagli sono nelle schede. Sono nel gioco (`HomeGuns`, `docs/sistemi/combattimento.md`, "Le armi in casa").

## Domande per l'utente

Le domande vere sono poche; il resto delle proposte si approva o si scarta in blocco, scheda per scheda.

1. ✅ **Rosa e Gigi senza figli** (approvato il 12/12/2026): li hanno cercati per anni e non sono arrivati. Rende molto più forte il segreto di Gigi (G1).
2. ✅ **Il cassetto di Bill** (approvato il 12/12/2026): i soldi che Bill a diciannove anni ha preso "da un cassetto che non era il suo" erano la cassa del Comune. È per questo che Aldo l'ha cacciato.
3. ✅ **La moglie di Aldo** (approvato il 12/12/2026): Marisa, la maestra, madre di Bill, morta nel 2012 quando Bill aveva quindici anni; da lì padre e figlio smettono di parlarsi e il ragazzo si perde.
4. ✅ **Il passato di Ines** (deciso il 12/12/2026): Ines è **nata in paese**, figlia di gente di lì. A diciotto anni scende a Genova a lavorare, a vent'anni si sposa (I2 passa da "a ventidue anni" a "a vent'anni") e nel 2014 torna a casa scappando. Rosa la prende in cucina, Ernesto la sposa in pochi mesi e Michele nasce l'estate dopo. 💡 Da approvare solo i dettagli nuovi della sua scheda: i genitori e la casa dei Bertola.
5. ✅ **I nomi delle bestie senza nome** (decisi il 12/12/2026): il cane di Ottavio si chiama **Otto**; il maiale da tartufi di Ernesto è **la Contessa**.
6. ✅ **Il tono** (approvato il 12/12/2026): caricatura nelle abitudini e nelle voci, serietà nelle paure e nei ricordi.

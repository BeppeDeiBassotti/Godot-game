# Scheda 14: nuovi abitanti (release 0.7)

Richiesta dell'utente (01/12/2026): "Serve sicuramente un sindaco, il negozio con una signora che lo gestisce, metterei un uomo alla locanda, poi un carabiniere con la caserma e la prigione, un margaro che abita fuori dal paese, con una capra che lo segue sempre. La moglie di Ernesto!". Poi, alla domanda "chi manca?": "medico, maestra carina single e 2 bambini. Uno è figlio di Ernesto, molto silenzioso e schivo. Lo si trova in giro per il bosco di notte. L'altro è figlio di non so chi ed è un bambino allegro e normale." "Locanda" = un uomo all'osteria di Rosa, niente locale nuovo.

Regola di fondo: **un nuovo abitante è un `.tres`, non una classe** (`CLAUDE.md`). Ognuno ha la vita piena dei cinque che ci sono già: bisogni, agenda, obiettivi, scopo di vita, carattere con tratti e gusti, hobby, voce con i suoi tic, argomenti, segreto, rapporti di partenza. Tutto si scrive in `tools/build_npcs.gd` e `tools/build_voices.gd`; il codice nuovo serve solo per le cose che il paese ancora non sa fare (bambini, capra che segue, carabiniere e cella, negozio, medico).

Nomi, età e segreti sono **bozze da confermare**: la storia della miniera è ancora aperta (vedi `docs/GDD.md`), quindi nessun segreto nuovo dipende da lei.

## 1. Il cast

Nove abitanti nuovi: il paese passa da 5 a 14.

| Chi | Età | Dove vive | Mestiere e giornata | Come parla (tic per `VoiceProfile`) | Segreto (bozza) |
| --- | --- | --- | --- | --- | --- |
| **Ines**, moglie di Ernesto | 33 | casa di Ernesto | Casa, orto, la spesa, la messa; il pomeriggio rammenda in piazza con chi passa | Finisce le frasi del marito ("…e poi è caduto." "Scivolato, Ernesto. Scivolato."), lo sgrida con affetto, "Madonna santa", dà del tu a tutti dopo due battute | Sa che il figlio esce di notte e lo copre con Ernesto |
| **Michele** ("Michelino"), figlio di Ernesto e Ines | 11 | casa di Ernesto | Scuola la mattina, poi sparisce: il bosco, il torrente. **Di notte gira per il bosco** | Quasi niente: "Mh.", "No.", alza le spalle. Se ti stima, una frase sola, strana e precisa ("Il larice grande conta le capre.") | **Perché va nel bosco di notte non si sa, e non si saprà** (decisione dell'utente): nessun argomento lo spiega, nessun indizio lo chiude. Chi lo vede lassù se lo ricorda e ne parla, e le voci se lo inventano |
| **Gigi**, marito di Rosa, all'osteria | 63 | casa di Rosa | Dietro il banco con Rosa, asciuga sempre lo stesso bicchiere, cantina, la partita del giovedì | Barzellette che non fanno ridere, "ai miei tempi", ripete la stessa storia della trota, ride da solo | **È il padre di Nino**, e Rosa non lo sa. Si gioca anche a carte, di nascosto, l'incasso della settimana |
| **Il sindaco**, cav. Aldo Ferraris | 64 | appartamento sopra il municipio | Municipio la mattina (timbri, ordinanze), giro della piazza a mezzogiorno, osteria la sera | Burocratese: "in qualità di", "si procederà", numera le cose ("primo, secondo…"), la fascia tricolore sempre in tasca e tirata fuori per niente | Pianvecchio è stato cancellato dalle carte della provincia anni fa per un errore, e lui non l'ha mai detto a nessuno: le ordinanze non valgono niente |
| **La Pina**, Giuseppina Rinaldi, del negozio | 44 | sopra il negozio | Apre il negozio (mattina e tardo pomeriggio), conti, ordini, chiacchiere al banco | Conta a voce alta, diminutivi ("un etto di salamino?"), "e poi? cos'altro?", sa cosa ha comprato ognuno e lo dice | Il quaderno dei debiti: chi le deve soldi e quanto. Sa che il padre di Nino è Gigi, il marito di Rosa, e lo tace |
| **Nino**, figlio della Pina | 9 | sopra il negozio | Scuola la mattina, poi gioca in piazza, aiuta al negozio, corre dietro al cane di Ottavio | Allegro, chiede "perché?", ripete le cose dei grandi parola per parola (fa girare le voci senza capirle) | Nessuno: è un bambino normale (ma non sa chi è suo padre, e lo chiede) |
| **L'appuntato** Salvatore Cuccurullo, carabiniere | 31 | caserma | Ufficio, giro di pattuglia, verbali, la sera telefona a casa | Formale e verbalizzante: "si dà atto che", "favorisca i documenti", nostalgia del mare, ha sempre freddo | La cella non è mai stata usata; l'hanno mandato quassù per punizione e alla madre scrive che è maresciallo |
| **Il margaro**, Tóni Gallo, con la capra **Bianchina** | 70 | baita fuori paese, verso l'alpeggio | Bestie al pascolo alto, formaggio, scende in paese due volte la settimana (negozio, osteria) | Proverbi e parole di dialetto, risponde a grugniti, parla alla capra più che alle persone | Di notte vede chi gira per il bosco (Michele) e non lo dice |
| **Il medico**, dott. Ettore Benvenuti | 56 | casa con ambulatorio | Ambulatorio martedì e venerdì, visite a casa, passeggiate col bastone | Latinorum e prognosi cupe ("vedremo, vedremo"), ipocondriaco: si misura la febbre da solo | Non ha mai finito la specializzazione che ha appesa al muro |
| **La maestra**, Chiara Rovere | 33 | casetta in fondo alla piazza | Scuola la mattina (i due bambini), correzione dei quaderni, passeggiate col libro | Corregge l'italiano di tutti ("si dice *a me piace*… no, *mi piace*"), entusiasta, cita i poeti | Ha chiesto il trasferimento in città e aspetta la lettera (che Rosa potrebbe aprire) |

Il margaro e Ottavio fanno lo stesso mestiere: si contendono i pascoli e si stimano poco, ma un rispetto di fondo c'è. È una rivalità pronta per `Bonds`.

## 2. Edifici

Stile come il resto (`docs/MODELLI.md`, `docs/STILE.md`): low-poly a facce piatte, generati da `tools/modelli/`, visitabili dentro, **uno o due ingressi alternativi** e **il bagno** (la 0.4 porta i bisogni del bagno: va seguita la stessa forma che userà lei per le case dei cinque).

| Edificio | Dove | Dentro | Postazioni nuove |
| --- | --- | --- | --- |
| **Municipio** + scuoletta | sulla piazza | piano terra: ufficio del sindaco e aula con tre banchi; sopra: l'appartamento del sindaco | `timbrare` (scrivania), `insegnare` (lavagna), banchi = posti a sedere |
| **Negozio** della Pina | sulla piazza | banco, scaffali (contenitori con padrone `negozio`), retro; sopra: casa della Pina e di Nino | `dietro_banco` (c'è già) |
| **Caserma** | all'ingresso del paese, sulla strada | ufficio, **cella** con porta chiusa a chiave (`LockDefinition` `cella`), stanza dell'appuntato | `scrivere` (c'è già) |
| **Baita del margaro** + recinto | fuori paese, in alto verso l'alpeggio, sul sentiero | stanza unica con letto, stufa, caldaia del formaggio; latrina fuori | `caseificare` (nuova) |
| **Casa del medico** + ambulatorio | vicino alla chiesa | ambulatorio con lettino e armadietto dei farmaci (contenitore chiuso), casa sopra | `visitare` (nuova) |
| **Casa della maestra** | in fondo alla piazza | piccola, piena di libri | `leggere`, `scrivere` (ci sono già) |
| Casa di Ernesto | c'è già | due letti in più (Ines in camera, Michele nel sottotetto) | — |
| Casa di Rosa | c'è già | letto matrimoniale per lei e Gigi | — |

**Direzione artistica** (dal thread dello stile, 01/12/2026, vedi `docs/STILE.md`): stessa famiglia di materiali del paese (pietra e piode grigio-azzurre, legni bruni, intonaci smorzati), tetto più scuro dei muri, colori caldi saturi solo sui piccoli dettagli; ogni edificio con una sagoma riconoscibile a 10 m e un dettaglio personale. Gli abitanti usano lo stesso modello low-poly con facce piane, ma silhouette e colori dei vestiti distinti dai cinque che ci sono già (al massimo un caldo saturo a testa). Prima di aprire una PR di modelli: foto in gioco dalla piazza e un primo piano di ogni abitante e di ogni edificio nuovo.

## 3. Cose nuove che il paese deve saper fare

Ognuna segue le regole di `docs/ARCHITETTURA.md`: regole pure in `sim/`, il corpo esegue soltanto.

1. **Bambini** (`NpcDefinition.age` sotto 14 = bambino, regole in `sim/character/childhood.gd`, nome da decidere col revisore). Corpo più piccolo (scala del `CharacterModel`, nessun modello nuovo). Non bevono vino, vanno a letto presto, la mattina hanno l'impegno della scuola. **Non si possono ferire**: un colpo su un bambino non fa danno, il bambino scappa dal genitore e il paese lo viene a sapere come un'aggressione grave (`Assault`). Niente oggetti rubati a un bambino che finiscono con un'arma. Parlano con frasi brevi e ripetono le voci senza giudicarle (pesano poco ma girano molto).
2. **La capra che segue** (`AnimalDefinition.follows_owner`, regola pura in `AnimalBrain`): Bianchina resta a pochi metri da Tóni ovunque vada, entra anche all'osteria, aspetta fuori dalle case private. Se Tóni dorme, dorme davanti alla baita. Se la capra sparisce (effetto `vanish` del regista, come Ginevra), Tóni la cerca.
3. **Il carabiniere e la cella** (`sim/law/`, nuova scheda prima del codice): l'appuntato riceve i fatti gravi dal paese (furti, aggressioni, spari: arrivano già da `RumorBus.report()`), raccoglie le testimonianze parlando con gli abitanti, poi viene a cercare il colpevole. Gradi: chiede spiegazioni, multa, porta in cella per qualche ora di gioco. Anche gli abitanti possono finire dentro (un ladro per dispetto). Dalla cella si può uscire pagando, aspettando o con uno scasso, che è un altro reato. La porta della cella usa le serrature che ci sono già (`LockRegistry`).
4. **Il negozio** dipende dall'economia (0.5, parte E2): scaffali come contenitori con prezzi, la Pina compra e vende con le regole di `sim/economy/`. La spesa degli abitanti (`PantryConsideration`) si sposta dal bancone dell'osteria al negozio; l'osteria resta per bere e mangiare.
5. **Il medico** cura: avvelenamenti da funghi (`AgentCondition`), ferite e moribondi (passa per primo da `Mortality.rescuer_for()`), vende medicine. Il giocatore lo può chiamare.
6. **La scuola** è un impegno in agenda per la maestra e i due bambini (lun–sab mattina): nessun sistema nuovo, solo dati e l'aula con i posti a sedere.
7. **Il sindaco e le ordinanze**: effetti nuovi del regista (`Storylet`), per esempio "divieto di raccogliere funghi la domenica" o "festa del paese", che gli abitanti rispettano secondo il carattere. Nessun sistema nuovo oltre a un tipo di effetto.
8. **Famiglie**: oggi ogni casa ha un abitante solo. Con Ines, Michele, Gigi e Nino una `Household` ha più membri (dispensa comune, chiavi in più, chi chiude la porta). Da controllare: `KeyHabit`, letti `OWN`, `Bonds` (Ernesto e Ines, Rosa e Gigi partono già in coppia; genitore e figlio sono un legame nuovo, `Bonds.kind()` = famiglia).

## 4. Rapporti di partenza (bozza)

- Ernesto e Ines: lei ha 41 anni meno di lui e in paese se ne parla ancora; lei lo protegge, lui si lascia comandare. Con Michele: Ernesto non lo capisce, Ines sì.
- Rosa e Gigi: coppia; lei comanda, lui fa finta di niente.
- La Pina sa tutto di tutti e lo dice a Rosa, tranne una cosa: le due si alleano e si fanno concorrenza (la spesa passa da Rosa a lei). Gigi con Nino è affettuoso più del normale, e chi è attento se ne accorge. Se il segreto esce (voce, indizio mostrato), `Bonds` e `MindMemory` fanno il resto: niente scritto in anticipo.
- Il sindaco e l'appuntato: si danno del Lei e si sopportano.
- La maestra: piace (intesa alta tirata a favore) all'appuntato e al medico; lei per ora non si accorge di niente. È un triangolo pronto per `Bonds`, non scritto.
- Nino e Michele: Nino lo segue, Michele lo scansa.
- Tóni e Ottavio: rivali di pascolo; Tóni e Ernesto: vecchi amici di poche parole.
- Il medico e Don Livio: discutono di anima e di corpo alle carte del giovedì.

## 5. Decisioni dell'utente (01/12/2026)

1. **Michele nel bosco di notte**: perché ci va non si sa. Resta un mistero anche nel design: si vede, si racconta, non si spiega.
2. **Età**: Michele è figlio di Ernesto (74 anni) e di Ines, che ha 33 anni.
3. **Il padre di Nino**: scelto da Claude, è Gigi, il marito di Rosa. Lo sa la Pina, Rosa no.

## 6. Ordine di lavoro e PR

Il codice comincia **dopo** che sono unite la 0.4 (bisogni e bagni), la 0.5 (economia) e la 0.6 (salvataggi e menu): toccano gli stessi file (`tools/build_npcs.gd`, `tools/modelli/genera_paese.py`, le case).

| Passo | PR | Cosa si vede giocando alla fine del passo |
| --- | --- | --- |
| 0 | **N0** questa scheda | Niente: il piano scritto |
| 1 | **N1** edifici | Municipio con scuoletta, negozio, caserma con cella, baita con recinto, ambulatorio e casa della maestra, tutti visitabili con bagno e doppio ingresso; vuoti |
| 2 | **N2** famiglie e bambini | Case con più abitanti; corpo dei bambini, che non si possono ferire; la capra che segue il padrone |
| 3 | **N3** la famiglia di Ernesto e Gigi | Ines, Michele (di notte nel bosco) e Gigi all'osteria, con giornate, voci e argomenti |
| 4 | **N4** la Pina, Nino e il negozio | La spesa si fa al negozio; Nino in piazza che ripete le voci |
| 5 | **N5** sindaco, maestra e scuola | La scuola la mattina; le ordinanze come eventi del regista |
| 6 | **N6** il medico | Ambulatorio, cure degli avvelenamenti, soccorso |
| 7 | **N7** il margaro e Bianchina | La baita, il pascolo alto, la rivalità con Ottavio |
| 8 | **N8** il carabiniere e la cella | Prima una scheda `15_legge.md`; poi indagini, multe e cella |

Dipendenze (dalla roadmap, `docs/ROADMAP.md`): il codice della 0.7 parte dopo la revisione completa che segue la 0.6; il negozio della Pina (N4) aspetta l'economia E1; l'appuntato e la cella (N8) hanno bisogno di offese e allerta (scheda 1); il medico (N6) delle cure (bende, attività `curare`).

Ogni passo aggiunge i suoi test (`test_village_day.gd` e `test_village_social.gd` con 14 abitanti: agenda rispettata, niente sfuriate dal nulla) e lancia la prova lunga del movimento, perché più persone nelle stesse porte vuol dire più ingorghi.

# Roadmap di Pianvecchio

Aggiornata il **02/12/2026, notte**, alla chiusura della 0.4. La tiene il thread "Pianificare i sistemi principali". Dice a che punto siamo, cosa viene dopo, in che ordine unire le PR e dove i lavori paralleli si pestano i piedi.

Le schede in `docs/schede/` dicono *come* fare un sistema. Questa pagina dice *quando* e *in che ordine*.

## 1. Le versioni

| Versione | Nome | Stato | Cosa porta |
| --- | --- | --- | --- |
| 0.1 | Il paese vive | uscita | Cinque abitanti con routine, obiettivi, ricordi, intenzioni, regista |
| 0.2 | Parole | uscita | Dialoghi col mondo vivo, voci, taccuino, frasi scritte |
| 0.3 | Ferro e polvere | uscita | Armi, armeria, parata, morte con soccorso, zombie |
| fix 0.3 | | uscita | #106 (mirini, lame, menu di pausa), #109 (zombie in paese), #114 (scrivere solo alle domande), #115 (suoni cartoon), #118 (voci). La miniera in cima ai tornanti (#113) è rimasta fuori e si unisce da sola |
| 0.4 | Bisogni | **in `main`** dal 02/12 (#116); restano i passi di chiusura, vedi sotto | Fame, sete, sonno, igiene e bagno per il giocatore; gabinetti per tutti |
| **0.5** | Economia | E1 = PR #108 aperta; E2 dopo la 0.6 | Soldi (euro, un numero), prezzi, comprare, vendere, contrattare; poi mestieri che rendono |
| **0.6** | Salvataggi semplici | PR #110 aperta, riallineata a `main` | F5/F9, salvataggio automatico, menu iniziale |
| **Revisione completa** | | da aprire quando la 0.6 è in `main` | Ricontrollo di tutto il codice e dei buchi evidenti (animazioni, oggetti, suoni, dialoghi, impostazioni) |
| **0.7** | Nuovi abitanti | piano = PR #112 (solo documento) | Nove abitanti e i loro edifici; il codice parte **dopo** la revisione |

Perché la revisione sta prima del codice della 0.7: passare da 5 a 14 menti moltiplica ogni difetto e ogni lentezza. Conviene farlo su una base pulita e salvabile.

### Cosa manca per chiudere la 0.4

Il codice è in `main`. Della lista "versione chiusa" (punto 4) restano:

| Passo | Chi |
| --- | --- |
| Sezione "0.4" con la data in `CHANGELOG.md` e registro online | Registro |
| Sguardo alle schermate nuove: barre dei bisogni, menu di pausa, mirini | Stile |
| Link allo ZIP della versione per l'utente (etichetta `v0.4` su `main`) | Coordinatore con l'utente |

## 2. Ordine di unione delle PR aperte

Restano quattro PR. Economia e salvataggi sono già riallineate a `main`; miniera e scheda dei nuovi abitanti ancora no.

| # | PR | Stato | Perché in questo punto |
| --- | --- | --- | --- |
| 1 | #113 miniera | in conflitto | `paese.tscn` e `valle.json` sono generati: si prende `main`, si unisce `genera_paese.py` e si **rigenera** (R12). Per prima, così chi viene dopo trova il paese fermo |
| 2 | #108 economia E1 (0.5) | pulita, già riallineata a `main` | Tocca `sim/agent_state.gd` e i file dei dialoghi cambiati dalla 0.4 e dal fix 0.3 |
| 3 | #110 salvataggi (0.6) | pulita, già riallineata; si riallinea ancora dopo #113 e #108 | **Per ultima**: così salva già bisogni e soldi, e si prova una volta sola su tutto |
| 4 | #112 scheda dei nuovi abitanti | in conflitto (solo `CHANGELOG.md` e `README.md` delle schede) | Solo documento, in qualsiasi momento |

## 3. Conflitti e dipendenze tra i thread

### Da sistemare adesso

| Cosa | Chi | Cosa fare |
| --- | --- | --- |
| **Comprare dai menu** (#108) | economia | Dalla #114 il campo T compare solo quando l'abitante fa una domanda. Confermato dal thread il 02/12: comprare, vendere, contrattare, barattare e rifiutare hanno ognuno la sua **riga nei menu**; il campo T compare solo a trattativa aperta, quando l'abitante ha appena fatto un prezzo. La revisione controlla che passi da `is_asked()` |
| **`sim/agent_state.gd`** toccato da #108 (soldi) e #110 (salvataggio), dopo la #116 (bisogni) | economia, salvataggi | Unire nell'ordine del punto 2. La #110, presa per ultima, aggiunge al suo test di andata e ritorno i bisogni del giocatore (`sim/needs/need_rules.gd`) e i soldi |
| **`ui/pause_menu.gd`** nato con la #106, toccato dalla #110 | salvataggi | La #110 mette "Salva" e "Carica" nel menu di pausa che ora è in `main`: si riallinea a quel file, non lo riscrive |
| **`ui/hud.gd`** toccato dalla #110; in `main` ci sono ora segni vitali (#106) e `ui/needs_hud.gd` (#116) | salvataggi, stile | La #110 si riallinea. La direzione artistica controlla che segni vitali, bisogni e avvisi di salvataggio non si sovrappongano |
| **`world/paese.tscn` e `genera_paese.py`** | miniera | Mai risolvere a mano il file generato: si unisce il generatore e si rigenera. Dopo, prova lunga |
| **Formato dei salvataggi** | salvataggi | La 0.6 esce con `format` 1 che contiene già bisogni e soldi. Da lì ogni stato nuovo fa salire il numero |

### Dipendenze dei prossimi lavori

| Lavoro | Aspetta |
| --- | --- |
| Economia E2 (mestieri che rendono, lavoretti pagati) | 0.6 unita (i soldi guadagnati vanno salvati). La 0.4 c'è già |
| Revisione completa | 0.6 unita |
| Codice della 0.7 | Revisione completa finita; 0.5 e 0.6 unite (stessi file: `build_npcs.gd`, `genera_paese.py`) |
| Negozio di Pina (0.7) | Economia E1: oggi la spesa si fa al banco di Rosa, il negozio la sostituisce |
| Appuntato e cella (0.7) | Le offese e l'allerta della scheda 1 (vedi punto 5): senza, il carabiniere non ha niente a cui reagire |
| Dottore (0.7) | Morte con soccorso (c'è) e cure (mancano: bende, attività `curare`) |

### Rischi da tenere d'occhio

- **Salvataggi vecchi.** Dalla 0.6 in poi ogni versione che aggiunge stato deve far salire il numero di formato e saper leggere il file precedente (scheda 4, "Versioni"). Con nove abitanti nuovi un salvataggio della 0.6 deve caricarsi lo stesso.
- **Prestazioni con 14 menti.** Misurato dalla revisione (02/12/2026, `tests/soak/costo_dei_tick.gd`): 0,24 ms a tick con 14 menti, meno di 3 ms di pensiero al secondo. Regge; da rimisurare quando i nove abitanti nuovi ci sono davvero. Il tick più lungo (6,7 ms) è vicino alla soglia dello scatto: se cresce, sfalsare i controlli della mezz'ora.
- **Il mini-modello delle frasi.** Le mosse del commercio oggi le riconoscono solo le parole chiave: il modello va riaddestrato quando la 0.5 è unita, non prima.
- **`CLAUDE.md` troppo lungo.** Fatto dalla revisione (02/12/2026): le descrizioni dei sistemi stanno in `docs/sistemi/` (nove pagine), in `CLAUDE.md` restano regole e rimandi. Una PR che cambia un sistema aggiorna la sua pagina, così due thread toccano `CLAUDE.md` molto meno spesso.
- **`CHANGELOG.md` senza versioni.** Tutto sta ancora sotto "In arrivo". Il thread del registro lo taglia in 0.1, 0.2, 0.3 e da qui in poi chiude una sezione a ogni versione.

## 4. Il metodo

### Chi coordina

| Ruolo | Thread | Cosa controlla |
| --- | --- | --- |
| Roadmap | Pianificare i sistemi principali | Questa pagina: ordine, dipendenze, conflitti |
| Revisione | Revisionare codice e architettura | Regole R1–R13, test, ordine di unione, debiti tecnici |
| Stile | Definire la direzione artistica | `docs/STILE.md`: che modelli, interfaccia e suoni stiano insieme |
| Registro | Tenere il registro degli aggiornamenti | `CHANGELOG.md` e registro online |

### Quando si fa il punto

- **A ogni versione chiusa** (tutte le sue PR in `main`): i quattro ruoli fanno un giro.
- **Ogni volta che partono tre o più thread in parallelo**: prima di partire, la roadmap dice quali file sono contesi e in che ordine si unisce.

### Cosa vuol dire "versione chiusa"

1. Tutte le PR della versione sono in `main`, con test, controllo di avvio e prova lunga verdi.
2. Un salvataggio della versione prima si carica ancora (dalla 0.6).
3. `CHANGELOG.md` ha la sezione della versione con la data; il registro online è aggiornato.
4. Questa pagina è aggiornata: stato, PR, conflitti risolti tolti.
5. La direzione artistica ha guardato le schermate nuove.
6. L'utente ha il link allo ZIP della versione.

### Regole per i thread paralleli

- Un thread, una versione, un ramo. Il titolo della PR dice la versione tra parentesi.
- Prima di aprire una PR si prende `main`. Chi arriva dopo si adatta.
- I file generati (`paese.tscn`, i `.tres` degli abitanti, `character_model.tscn`, `valle.json`) non si uniscono a mano: si unisce il generatore e si rigenera.
- Una scheda nuova prende il **primo numero libero in `main` più le PR aperte**; lo si controlla qui sotto.
- Uno stato nuovo in `sim/` nasce salvabile e con il suo test di andata e ritorno.
- All'utente arrivano solo le scelte vere. Il resto si decide, si scrive e si va avanti.

### Numeri delle schede

1–12 in `main`. **13** economia (#108). **14** nuovi abitanti (#112). **15** prenotata per la legge (carabiniere e cella, 0.7). **16** sostanze (alcol, tabacco, droghe). Prossimo libero: **17**.

## 5. Cosa resta delle prime schede

| Scheda | Fatto | Manca |
| --- | --- | --- |
| 1 Proprietà, allerta, fiducia | Visite e bussare, intrusi, furti da casa, tre tipi di oggetti, sfida per le cose d'altri | Stanze con livelli di accesso, stato di allerta (`Alertness`), percepire altri abitanti e corpi, prestiti, incastrare qualcuno |
| 2 Combattimento | Tutto: danni a zone, parata e fiato, abitanti che combattono, morte con soccorso | Assenza notata, cure e bende, abitanti con armi da fuoco |
| 3 Ingombranti e lancio | Solo le granate | Lancio degli oggetti, portare a due mani, trascinare |
| 4 Salvataggio | Versione semplice in arrivo (0.6) | Porte aperte, colpi nei caricatori, natura, oggetti per terra, più caselle |

Proposta per dopo la 0.7, da confermare quando ci arriviamo: una **0.8** con ciò che manca delle schede 1 e 3 (allerta, stanze, lancio, ingombranti). Serve al carabiniere, ai materiali per la casa della zia e a nascondere i corpi.

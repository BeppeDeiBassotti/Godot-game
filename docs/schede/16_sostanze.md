# Scheda 16 — Sostanze: alcol, tabacco e droghe

Richiesta dell'utente (02/12/2026, thread "Progettare le droghe nel gioco"): "A e C", cioè roba di paese più droghe moderne vere, niente sostanza inventata legata alla miniera. Poi:

> - Grappa clandestina di Ernesto, oltre una certa soglia inverte i comandi della visuale
> - Il carabiniere usa la cocaina, ti velocizza x2
> - Tóni fuma un sacco di marijuana e ne ha diverse piante, ci sono anche canne prerollate a casa sua. Ti rallenta x0,5 e mette un filtro verde
> - il tossico si fa di meth (ma anche tutte le altre), non riesci più a dialogare correttamente, ti velocizza x3 e ti toglie salute
> - Aggiungiamo il tabacco sia trinciato che sigarette (no cartine e filtri) (vedi tu chi lo fuma)
>
> E un abitante nuovo: "un drogato che si fa di metanfetamine, tutto tossico, che parla male, tutto strambo, che vive per strada".

Tono: assurdo e un po' grottesco, come il resto del paese. Nel gioco non c'è niente su come si producono o si procurano queste sostanze nella vita vera: esistono come oggetti, con effetti di gioco esagerati.

## 1. Le regole (fatto in questa PR, S1)

Tutto in `sim/substances/`, logica pura (R1). Una sostanza presa è un **malessere a tempo** di `AgentCondition` (lo stesso dei funghi): si salva già con l'agente, scade da sola e, se ha un danno, toglie salute piano. Vale per il giocatore e per gli abitanti.

| Oggetto | Effetto | Durata (ore di gioco) | Cosa fa | Salute |
| --- | --- | --- | --- | --- |
| `vino` | alcol, 1 dose | 2 | conta per l'ubriachezza | — |
| `grappa` | alcol, 2 dosi | 2,5 | da **3 dosi** (due grappe, o una grappa e un vino) la **visuale si rovescia**; la vista ondeggia e si sdoppia | −2 |
| `sigaretta` | nicotina | 0,5 | una boccata, niente di più | −0,5 |
| `trinciato` | nicotina | 1 | come la sigaretta; **serve la pipa** in inventario | −0,8 |
| `canna` | canapa | 2 | **velocità ×0,5**, **filtro verde**, fame che sale in fretta | — |
| `cime_canapa` | canapa | 2 | come la canna; **serve la pipa** | — |
| `cocaina` | cocaina | 1,5 | **velocità ×2**, colori duri, non si ha sonno | −5 |
| `metanfetamina` | metanfetamina | 3 | **velocità ×3**, tremolio e bordi rossi, **parole storpiate** nel dialogo, non si dorme, ci si lava meno | −30 |

Le velocità si moltiplicano (canna + cocaina = ×1) e restano tra ×0,35 e ×3,5. Quattro dosi di metanfetamina insieme uccidono: "Troppa roba", e ci si risveglia come dopo i funghi.

Dove sta cosa:
- `SubstanceRules` (`substance_rules.gd`): la tabella `BY_ITEM` (un oggetto nuovo che si prende = una riga), gli effetti in `EFFECTS` (velocità e bisogni per ora), `take()`, `speed_factor()`, `inverts_look()`, `garbles_talk()`, `signs()` (cosa si vede da fuori: brillo, fatto, agitato, ubriaco, strafatto), `step()` per i bisogni, `missing_tool()` per la pipa.
- `SubstanceSight` (`substance_sight.gd`): come un abitante prende chi gli sta davanti conciato, sullo stampo di `ArmedRules`. Il ricordo `seen_high` nasce una volta al giorno, gira come voce (`RumorBus.report()`), e pesa secondo la **moralità** (da ×0,3 a ×1,7): Don Livio la prende male, Rosa meno. Chi ha l'effetto tra i suoi gusti (`Personality.likes` contiene `&"canapa"`, `&"alcol"`, `&"cocaina"`, `&"metanfetamina"`) è **complice**: non giudica e lo dice ("Ognuno ha le sue medicine"). Davanti a uno strafatto chi ha moralità da 55 in su **chiude il discorso**. Brillo si commenta e basta. Situazioni di frasario facoltative, con ripiego in `SubstanceSight.LINES`: `mondo_brillo`, `mondo_ubriaco`, `mondo_fatto`, `mondo_agitato`, `mondo_strafatto`, `mondo_complice`.
- `SubstanceTalk` (`substance_talk.gd`): sotto metanfetamina le righe dei menu escono storpiate, una scelta su tre (`MISFIRE`) fa partire un'altra riga e la frase scritta si ingarbuglia prima che l'abitante la legga.

Nel corpo e nell'interfaccia:
- `Character.current_speed()` × `substance_speed()`: vale per giocatore e abitanti.
- `player.gd`: mouse al contrario quando `inverts_look()`.
- `hands.gd`: le sostanze si usano col clic come il cibo (categoria `sostanza`); senza pipa avvisa "Serve la pipa.". L'HUD dice "clic: fuma / bevi / tira".
- `ui/condition_overlay.gd`: filtro verde, ondeggiare e sdoppiarsi, contrasto, tremolio e bordo rosso.
- `ui/dialogue_box.gd`: righe storpiate e scelte che partono storte.
- `WorldState._check_high()`: chi vede passare il giocatore conciato se lo ricorda e lo dice ad alta voce (`NpcVoice`, stesso segnale delle armi).
- `NpcAction.start()`: un'azione con `consumes_item` che è una sostanza dà l'effetto anche all'abitante.

Oggetti (generati da `tools/modelli/genera_oggetti.py`): `grappa`, `sigaretta`, `trinciato`, `pipa`, `canna`, `cime_canapa`, `cocaina`, `metanfetamina`, con prezzi nel listino. Tag: `alcolico`, `tabacco`, `droga` (per il carabiniere), `da_fumare`, `da_bere`, `da_tirare`. La pianta è `world/nature/pianta_canapa.tscn`: un vaso che fa ricrescere due cime al giorno. Animazione `fumare` con l'oggetto di scena `sigaretta` (o `pipa` / `canna` con `NpcAction.prop`).

Dove si trovano oggi: tre grappe nel baule di Ernesto, pipa e trinciato nel comodino di Ottavio, tre sigarette nel comodino di Giulia.

## 2. Chi fuma, chi beve, chi si fa (S2, nel thread dei nuovi abitanti)

Le abitudini stanno in `tools/build_npcs.gd`, che è del thread "Popolare il paese con nuovi abitanti" durante la 0.7. Accordo del 02/12: lui le scrive quando arriva a quegli abitanti, con gli id qui sopra.

| Chi | Cosa | Come |
| --- | --- | --- |
| **Ernesto** | grappa clandestina | la sera, `bere_seduto`, `consumes_item = grappa`; la grappa nel baule. **Fatto** nella revisione 0.7: martedì e sabato, `evening_grappa()`, quattro bottiglie addosso (non c'è ancora un modo per un abitante di prendere roba dai suoi mobili o di farne altra: finite quelle, l'effetto non c'è più). |
| **Ottavio** | pipa col trinciato | dopo cena davanti alla stalla, `fumare` con `prop = pipa` |
| **Giulia** | qualche sigaretta | quando è nervosa, `fumare` (sigaretta); viene da Milano |
| **Tóni** (N7) | canne, tante | `fumare` con `prop = canna` più volte al giorno; piante di canapa davanti alla baita e canne già rollate in casa; `likes` con `&"canapa"` (non giudica chi fuma) |
| **Appuntato** (N8) | cocaina, di nascosto; sigarette | sigarette in pubblico; la cocaina nell'armadio dei reperti della caserma. È il segreto che si somma al suo (lo hanno mandato quassù per punizione) |
| **Il tossico** | metanfetamina e tutto il resto | vedi sotto |

## 3. Il tossico (S3, ultimo abitante della 0.7)

> **Fatto il 05/12/2026 (PR #168).** Si chiama **Bill** (nome scelto dall'utente). Com'è venuto: casa = la tettoia `riparo_bill` (luogo con i tag `casa`, `riparo`, `strada`) con il sacco a pelo `letto_bill`, messi da `genera_paese.py`; gira di notte e dorme dalle 3 (la metanfetamina gli tiene alta l'energia, quindi il suo "dormire" non guarda la stanchezza ma l'ora); azioni `roba` (tre volte al giorno, mai una dose sopra l'altra: `SubstanceHabits.still_on`), `corriera` (tutti i giorni tranne la domenica gli arriva la roba: `NpcAction.gains`), `elemosina`, `pipi_fuori`; tratto `lunatico` (`CharacterTraits.moody_price`, letto da `Appraisal.ask`); Don Livio ha l'obiettivo settimanale `salvare_bill`. Le dosi prese per abitudine non tolgono salute (`HABIT_DAMAGE`), altrimenti un abitante con un vizio muore in una settimana. Non fatto: l'appuntato che compra da lui.

Un abitante nuovo, `.tres` come gli altri (scheda 14), dopo l'appuntato.

- **Chi è**: sui trent'anni, magro, sempre in movimento, vestiti sporchi. Nome: **Bill** (scelto dall'utente il 04/12; "Dario detto Scheggia" scartato).
- **Dove vive**: per strada. Dorme sulla panchina della fermata o sotto la tettoia della chiesa; niente casa, niente chiave, un sacco a pelo. Serve che "dormire" accetti un luogo pubblico con un tag (`riparo`).
- **Voce**: parla male e strambo, frasi spezzate, salta di palo in frasca, ripete le parole, ride da solo, chiama tutti "capo". Si scrive in `tools/build_voices.gd` come gli altri.
- **Carattere**: impulsività alta, moralità bassa, fiducia bassa; `likes` con tutte le sostanze (complice di chiunque).
- **Cosa fa**: si fa di metanfetamina (e di quello che trova), chiede spiccioli, vende roba al giocatore (cocaina, metanfetamina, canne) a prezzi che cambiano col suo umore, ruba per dispetto (`NpcTheft` c'è già).
- **Come lo vede il paese**: stima di partenza bassa da quasi tutti; Don Livio prova a salvarlo (un obiettivo che nasce da solo, come "andare a trovare chi sta male"); l'appuntato lo tiene d'occhio (e forse ci compra).

## 4. Dipendenza, offrire, esagerare (S4, fatto)

L'utente ha detto sì a tutte e tre (02/12/2026).

**Dipendenza** (`sim/substances/dependence.gd`, `Dependence`). Ogni sostanza ha il suo contatore 0..100 in `AgentCondition.dependence` (con l'ora dell'ultima dose in `last_dose`, tutto salvato). Ogni dose lo alza (`PER_DOSE`: metanfetamina 25, cocaina 14, tabacco 10, alcol 6, canapa 4); senza la sostanza in corpo scende di `DECAY_PER_HOUR` (6 al giorno). Da `HOOKED` (30) in su, dopo `CRAVE_AFTER` ore dall'ultima dose (tabacco 3, metanfetamina 6, cocaina 8, alcol e canapa 12) cresce la **voglia** (0..1, in `CRAVE_RAMP_HOURS`); da `WITHDRAWAL_AT` c'è l'**astinenza** (`WITHDRAWAL`): cocaina ×0,85, metanfetamina ×0,75, alcol ×0,92; sonno che cala; salute che scende per alcol e metanfetamina ma mai sotto `FLOOR_HEALTH` (20). Il giocatore vede "Ti serve una sigaretta." e i bordi scuri che tremano; gli abitanti perdono umore e scelgono più volentieri l'azione che dà la sostanza (`Dependence.pull()` in `NpcAction.score()`). In F3: "sostanze: … dipendenza: alcol 42 (voglia 0,6)".

**Offrire** (`sim/substances/offer_talk.gd`, `OfferTalk`, riga `DialogueOption.Kind.OFFER` "Offri: …", al massimo due sostanze, una volta al giorno per abitante). Accetta se `appeal()` (quanto attira la sostanza + gusti + dipendenza + impulsività − moralità + stima per il giocatore) ± un po' di caso supera `ACCEPT_AT`: l'oggetto passa a lui (`Inventory.transfer`), lo prende davanti a te, ricordo `shared_substance` (buono) e un po' d'affetto. Chi rifiuta la droga (canapa, cocaina, metanfetamina) con moralità da 55 in su si offende: ricordo `offered_drugs`. A un bambino è sempre no, chiude il discorso, sospetto alto e ricordo `offered_drugs` pesantissimo che gira. Chi ha bevuto o fumato **si apre di più**: `SubstanceRules.loose_tongue()` entra in `LineGrammar.rapport()` (6 punti a dose d'alcol, 8 con la canapa, al massimo 25). Situazioni `offerta_si`, `offerta_no`, `offerta_indignato`, `offerta_bambino`.

**Esagerare** (`sim/substances/substance_habits.gd`, `SubstanceHabits`). Un abitante che prende una sostanza con un'azione (`NpcAction.start()` → `consume()`) ne prende una seconda, se ce l'ha, con probabilità da impulsività e dipendenza meno moralità. Da ubriaco o strafatto, una volta al giorno al massimo (`act_up()`, da `WorldState._check_act_up()`): se lì c'è qualcuno che stima sotto `MindMemory.GRUDGE` gli fa una **scenata** (`SocialIntentions.outburst()`), altrimenti **canta** (`sbronza_canto`) o **sproloquia** (`strafatto_sproloquio`); chi c'era se lo ricorda (`seen_high` sull'abitante) e lo racconta.

Ancora da fare: la mira che trema in astinenza da alcol; il medico che aiuta a smettere (con le cure della 0.7); il tossico che parte con la dipendenza alta (nel suo `.tres`, campo da aggiungere a `NpcDefinition` o un dono iniziale).

**La ricaduta di chi aveva smesso** (28/12/2026, `Relapse`): Gigi, pulito dal 2017, che il giocatore può far ricadere nel vino e nella grappa. Regole e gradini in `docs/sistemi/vita_quotidiana.md`, "La ricaduta".

## 5. Pezzi

| Sigla | Cosa | Chi | Stato |
| --- | --- | --- | --- |
| S1 | Regole, effetti, oggetti, sguardo degli abitanti, dialogo storpiato, animazione | thread delle droghe | questa PR |
| S2 | Abitudini di Ernesto, Ottavio, Giulia; Tóni e appuntato | thread dei nuovi abitanti | dopo S1, dentro N3–N8 |
| S3 | Il tossico | thread dei nuovi abitanti | ultimo della 0.7 |
| S4 | Dipendenza, offrire, abitanti che esagerano | thread delle droghe | in PR #139 |
| S5 | Sequestro, verbale e cella | con la scheda 15 | dopo la 0.7 |

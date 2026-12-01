# Scheda 12: legami tra abitanti

Richiesta dell'utente (01/12/2026): gli abitanti non solo rubano e si accusano, ma "sono amici, dialogano, o si amano. Dipende dalle loro interazioni, che dovranno essere gestite in parte anche dal caos, o dalle voci messe in giro dal giocatore o da altri".

Regola di fondo: **niente è scritto in anticipo**. Un legame nasce da quello che due abitanti si fanno e si dicono, con dentro il caso, e non comanda mai il corpo: fa nascere un'intenzione, un ricordo, una voce. Regole pure in `sim/social/bonds.gd` (`Bonds`).

## 1. I legami

| Legame | Da dove viene | Cosa fa |
| --- | --- | --- |
| Amico | stima da 40 e fiducia da 20 (derivato, niente stato) | quello che c'era già: lo difende dalle maldicenze, gli dà una mano, lo invita |
| Cotta | attrazione da 45 | vuole farsi avanti (`Intention.COURT`): lo invita la sera; un no brucia |
| Coppia | tutti e due innamorati (attrazione da 70) dopo una serata insieme, e liberi | stima e umore su, voglia di vedersi spesso, la voce gira |
| Ex | la coppia è finita | il ricordo di essere stati lasciati pesa molto |
| Rivale | chi sta con la persona che ti piace | stima giù di colpo: da lì maldicenze, dispetti, scenate |

## 2. L'attrazione e l'intesa

- `Relationship.attraction` (0..100) è a senso unico: Rosa può avere una cotta per Ottavio senza che lui se ne accorga.
- `Relationship.chemistry` (0..1) è **l'intesa**, tirata a sorte la prima volta che serve (`Bonds.chemistry()`): di solito bassa, ogni tanto alta, più rara con una grande differenza d'età. Sotto `SPARK` non scatta niente. Così in ogni partita si piacciono persone diverse.
- Cresce con le chiacchiere tra i due (`after_chat()`, da `RumorBus.conversation()`) e molto di più con una serata insieme (`after_evening()`, da `SocialIntentions.after_date()`); cala con una buca, un no, un rancore, e piano ogni giorno senza vedersi.
- Il carattere decide quanto uno si lascia andare (`CharacterTraits.love_factor()`): calorosi e idealisti di più, riservati e orgogliosi di meno, chi mette la fede sopra tutto la combatte. Chi è già in coppia si lascia tentare molto meno.

## 3. Le voci

- "Ha un debole per te" (`fancies`), vera o falsa: chi la sente su di sé e ci crede, se l'altro non gli dispiace, si accende un poco (`on_heard()`); se non lo sopporta gli dà fastidio.
- Il giocatore la può inventare ("Sa cosa si dice in giro?" → "… ha un debole per lei"): fa da sensale, o da guastafeste. La voce gira anche tra abitanti come tutte le altre, deformandosi.
- Mettersi insieme (`together_with`), un no a chi si dichiara (`let_down`) e una rottura (`broke_up_with`) sono fatti: li sa chi c'era, e da lì viaggiano.

## 4. Cosa succede

1. Due chiacchierano spesso e hanno intesa: nasce la cotta.
2. Chi ha la cotta invita l'altro all'osteria la sera (`COURT` usa lo stesso invito di `BE_WITH`).
3. Dopo la serata `Bonds.settle()`: se sono innamorati tutti e due si mettono insieme; se uno lo è da almeno tre serate e l'altro no, si dichiara e incassa un no.
4. Una volta al giorno `Bonds.daily()`: chi sa che la persona che gli piace sta con un altro ci resta male e quell'altro diventa un rivale; chi non stima più il compagno lo lascia (`NpcMind.broke_up` → `WorldState` chiude la storia anche per l'altro).

## 5. Nel dialogo e in F3

- F3: "legami: sta con Rosa (82), amico di Ernesto".
- Dopo il saluto (`WorldTalk._bonds()`): chi sta con qualcuno lo dice (`mondo_legame_coppia`), una cotta la confida solo a chi stima e se non è riservato né uno che maschera (`mondo_legame_cotta`). Mettersi insieme e lasciarsi sono notizie di paese che gli altri commentano (`mondo_evento`).
- Chi si sente dire che piace a qualcuno risponde con `voce_piaccio`.

## 6. Da salvare (scheda 4)

`Relationship.attraction`, `chemistry`, `evenings` e le etichette `coppia`, `ex`, `rivale`; `NpcMind.bonds_day`.

## 7. Dopo

- Il giocatore dentro i legami (amicizia dichiarata, corteggiare ed essere corteggiato).
- Regali tra abitanti, gesti visibili (camminare insieme, sedersi vicini).
- Il regista che usa i legami: un evento "dichiarazione in piazza", una scenata di gelosia.

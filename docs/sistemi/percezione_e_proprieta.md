# Percezione e proprietà

Regole di design già decise e dove sta il codice: vista e udito, furti, visite e bussare, intrusi.
Spostato qui da `CLAUDE.md` (revisione dopo la 0.6). Chi cambia uno di questi sistemi aggiorna questo file nella stessa PR.

## Percezione e furti

Dove: `sim/perception/`, vedi la sezione 6 di `docs/ARCHITETTURA.md`.

Il corpo (`actors/npc/perception.gd`) misura angolo, distanza, muri e luce e passa i numeri a `PerceptionRules`; il risultato è un `Awareness` nella mente (`mind.awareness_of(id)`: misuratore 0..1, `detected`, `known_in_house`). Il luogo/casa di un personaggio viene dalla posizione (`Character.current_house`, `is_indoor`). `PerceptionRules.house_owner_at()` guarda prima i luoghi del proprio piano (entro `FLOOR_GAP` di quota) e una bottega pubblica aperta vale come luogo di nessuno: al banco del negozio non si è in casa della Pina e di Nino, che abitano di sopra; a negozio chiuso sì. Rubare passa da `Character.steal_from()` → `TheftRules.attempt()` → `Inventory.transfer()`; le reazioni sono `Hostility.Level` in `Relationship.hostility` e calano da sole nel `tick`. Nuove situazioni di frasario (facoltative, c'è una battuta di ripiego): `insospettito`, `furto_sospetto`, `furto_avvertimento`, `furto_ostile`, `furto_fuga`. Prendere roba di un NPC da terra o da un contenitore passa da `Character.took_item()` → `WorldState.report_item_taken()` (regole in `HomeTheft`: testimoni, furto notato al ritorno a casa, sospetto su chi era in casa, `Household.become_cautious()`). Altre situazioni facoltative: `oggetto_sparito`, `oggetto_sparito_sospetto`.

## Visite e bussare

Dove: `sim/property/visit_rules.gd`.

B su una porta d'ingresso → `Door.knock()` → `WorldState.knock_on_door()`; il padrone in casa va alla porta (`NpcDoorVisit`) e apre il dialogo sulla soglia (`DialogueBox.open_for(npc, player, true)`, opzione `DialogueOption.Kind.ASK_ENTER` → `VisitRules.decide()`). Chi viene visto in casa per la prima volta in una visita passa da `WorldState.report_intrusion()` (`VisitRules.on_intruder()`: ospite, di casa o allarme). Situazioni facoltative: `porta_chiede`, `porta_entra`, `porta_rifiuta`, `porta_ostile`, `intruso`, `intruso_amico`. Nuovi sistemi che dipendono dall'essere visti (allerta, proprietà, fiducia) leggono `Awareness`, non rifanno i raggi.

## Botteghe

Dove: `sim/world/shop_rules.gd` (`ShopRules`), stato vivo in `WorldState.shops`.

Una bottega è un luogo con il tag `bottega` (l'osteria di Rosa e Gigi; il negozio della Pina, 7:30–19:30, con la serratura `negozio`: una chiave ce l'ha lei, l'altra Nino, che così rientra anche a bottega chiusa). È **aperta solo se è l'orario del luogo e dentro c'è, sveglio e in piedi, qualcuno che ci lavora** (`NpcDefinition.workplaces`, ruolo `lavoro` di `RoleRules`). `WorldState._update_shops()` la ricalcola dopo ogni tick; quando cambia, la serratura con lo stesso id del luogo (`data/locks/osteria.tres`, chiave `chiave_osteria`: una addosso a Rosa, una a Gigi, una nella credenza; chi lavora in una bottega con la serratura ne ha sempre la chiave, lo controlla `test_role_and_shops.gd`) si chiude o si apre, e il segnale `shop_changed` fa spalancare o chiudere la porta (`Door.shop_id`, scritto da `BOTTEGHE` in `genera_paese.py`). Chiusa, la porta dice "Chiuso: Rosa non c'è" (o "Apre alle 7"); ci entra solo chi ci lavora (con la chiave) oppure chi la scassina o la forza, come una casa. Una bottega chiusa senza serratura è comunque tra i `ctx.locked_places`: gli abitanti non ci vanno a mangiare, a bere o a fare la spesa. Lo stato si salva con il mondo (`shops` nella sezione `mondo`) e al caricamento `WorldState.restore_shops()` lo rimette senza toccare le serrature, che hanno il loro stato: una serratura scassinata a bottega chiusa resta aperta dopo F9, e così la porta di una casa (in F3, "Botteghe"). Da dentro una porta si apre sempre, anche chiusa a chiave, per gli abitanti e per il giocatore: nessuno resta chiuso dentro. L'armeria vicino alla fermata non è una bottega: per scelta dell'utente (02/12/2026) resta un capanno abbandonato con le armi libere, sempre aperto.

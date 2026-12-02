# Percezione e proprietà

Regole di design già decise e dove sta il codice: vista e udito, furti, visite e bussare, intrusi.
Spostato qui da `CLAUDE.md` (revisione dopo la 0.6). Chi cambia uno di questi sistemi aggiorna questo file nella stessa PR.

## Percezione e furti

Dove: `sim/perception/`, vedi la sezione 6 di `docs/ARCHITETTURA.md`.

Il corpo (`actors/npc/perception.gd`) misura angolo, distanza, muri e luce e passa i numeri a `PerceptionRules`; il risultato è un `Awareness` nella mente (`mind.awareness_of(id)`: misuratore 0..1, `detected`, `known_in_house`). Il luogo/casa di un personaggio viene dalla posizione (`Character.current_house`, `is_indoor`). Rubare passa da `Character.steal_from()` → `TheftRules.attempt()` → `Inventory.transfer()`; le reazioni sono `Hostility.Level` in `Relationship.hostility` e calano da sole nel `tick`. Nuove situazioni di frasario (facoltative, c'è una battuta di ripiego): `insospettito`, `furto_sospetto`, `furto_avvertimento`, `furto_ostile`, `furto_fuga`. Prendere roba di un NPC da terra o da un contenitore passa da `Character.took_item()` → `WorldState.report_item_taken()` (regole in `HomeTheft`: testimoni, furto notato al ritorno a casa, sospetto su chi era in casa, `Household.become_cautious()`). Altre situazioni facoltative: `oggetto_sparito`, `oggetto_sparito_sospetto`.

## Visite e bussare

Dove: `sim/property/visit_rules.gd`.

B su una porta d'ingresso → `Door.knock()` → `WorldState.knock_on_door()`; il padrone in casa va alla porta (`NpcDoorVisit`) e apre il dialogo sulla soglia (`DialogueBox.open_for(npc, player, true)`, opzione `DialogueOption.Kind.ASK_ENTER` → `VisitRules.decide()`). Chi viene visto in casa per la prima volta in una visita passa da `WorldState.report_intrusion()` (`VisitRules.on_intruder()`: ospite, di casa o allarme). Situazioni facoltative: `porta_chiede`, `porta_entra`, `porta_rifiuta`, `porta_ostile`, `intruso`, `intruso_amico`. Nuovi sistemi che dipendono dall'essere visti (allerta, proprietà, fiducia) leggono `Awareness`, non rifanno i raggi.

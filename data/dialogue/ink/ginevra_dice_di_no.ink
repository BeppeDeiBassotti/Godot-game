# scena: ginevra_dice_di_no
# abitante: ottavio
# titolo: Ginevra dice di no
# segreto: lettere_di_toni
# comincia: riga
# riga: Ho trovato un sacco di lettere nel tuo fienile.
# quando: luogo stalla o luogo casa_ottavio o luogo pascolo o luogo prato
# quando: indizio sacco_di_lettere

// Scena 17 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false

-> apre

=== apre ===
Ottavio: "Il sacco."
Guarda Ginevra. Ginevra mastica.
Ottavio: "Mh. Non è un sacco. È posta. Ferma."
* [Posta ferma?] -> ferma
* [Sono lettere per Tóni. Alcune di tre anni fa.] -> da_toni
* [C'è anche la pensione di Tóni, lì dentro. #serve segreto lettere_di_toni >= 2 #spenta Ti serve sapere di più su quelle buste] -> pensione

=== ferma ===
Ottavio: "La posta va. La posta sta. Questa sta."
Gratta Ginevra tra le corna.
Ottavio: "Ginevra dice, la baita è lontana. Due ore su. Due giù. Per uno che non saluta."
-> da_toni

=== pensione ===
Ottavio si fa scuro.
Ottavio: "La pensione."
Silenzio.
Ottavio: "Non lo sapevo. Non le apro. Io non apro. Io tengo."
Guarda il sacco come se l'avesse appena visto.
Ottavio: "Tre anni. Boia."
Ottavio: "Trent'anni fa ha detto che le mie capre puzzano. Però la pensione. Mh. La pensione no."
* [Chiedi a Ginevra. Secondo me dice di portarle. #prova convinci 60 #fattore +20 fiducia >= 30: Si fida di te #fattore -15 sempre: Odia la salita] -> dopo_ginevra
* [Allora gliele porto io.] -> il_postino_sei_tu

=== da_toni ===
Ottavio: "Tóni. Mh."
Sputa una pagliuzza.
Ottavio: "Trent'anni fa ha detto che le mie capre puzzano. Davanti all'osteria. Le mie capre."
Ginevra bela.
Ottavio: "Lei se lo ricorda. Non questa. Quella di prima. Ma se lo ricorda lo stesso."
* [Chiedi a Ginevra. Secondo me dice di portarle. #prova convinci 40 #fattore +20 fiducia >= 30: Si fida di te #fattore -15 sempre: Odia la salita] -> dopo_ginevra
* [Allora gliele porto io.] -> il_postino_sei_tu
* [Tenere la posta degli altri è un reato. Lo sai? #prova intimidisci 50 #fattore +15 sempre: Evita l'appuntato da sempre #fattore -10 sempre: Ginevra ti guarda male] -> dopo_reato

=== dopo_ginevra ===
{riuscita: -> ginevra_dice_di_si | -> no}

=== dopo_reato ===
{riuscita: -> posta_a_domicilio | -> ginevra_ti_guarda_storto}

=== no ===
Si china verso Ginevra, ascolta.
Ottavio: "Ginevra dice di no."
* [Allora gliele porto io.] -> il_postino_sei_tu
* [Ginevra è una capra, Ottavio.] -> ginevra_ti_guarda_storto

=== ginevra_dice_di_si ===
Ottavio: "Mh. Dice di sì." #finale ginevra_dice_di_si #indizio confessato@lettere_di_toni #fiducia +15 #segno ottavio_porta_il_sacco #obiettivo portare_sacco #dopo 2 fatto ottavio talked_after_years toni 15 ottavio toni rosa #dopo 2 legame ottavio toni +25 #dopo 2 umore +20 toni
Si carica il sacco in spalla.
Ottavio: "Domani. Su. Due ore. Se mi saluta, lo saluto."
-> END

=== il_postino_sei_tu ===
Ottavio: "Tu. Su. Due ore." #finale il_postino_sei_tu #indizio confessato@lettere_di_toni #dà sacco_lettere #fiducia +8
Ti dà il sacco.
Ottavio: "Non dirgli da dove viene. O diglielo. Ginevra dice che è uguale."
-> END

=== posta_a_domicilio ===
Ottavio: "Mh. La tua posta te la porto in casa. Anche quella degli altri, se vuoi leggerla." #finale posta_a_domicilio #indizio confessato@lettere_di_toni #patto lettere_di_toni ricatto #ricorda blackmailed -25 #stima -25
Una pausa.
Ottavio: "No. Quella no."
-> END

=== ginevra_ti_guarda_storto ===
Ginevra smette di masticare e ti fissa. Ottavio pure. #finale ginevra_ti_guarda_storto #indizio confessato@lettere_di_toni #stima -15
-> END

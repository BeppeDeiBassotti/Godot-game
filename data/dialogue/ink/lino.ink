# scena: lino
# abitante: don_livio
# titolo: Lino
# segreto: gemello
# comincia: riga
# riga: Ho trovato una lettera. Da Buenos Aires.
# quando: luogo chiesa o luogo casa_don_livio
# quando: ora 7-21
# quando: stato solo
# quando: indizio lettera_da_buenos_aires o segreto gemello >= 2

// Scena 5 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false

-> apre

=== apre ===
Don Livio: "Buenos... Aires. Bella città. Mai stato. Cioè, nessuno di noi c'è mai stato. Cioè, io."
Si siede come se le gambe avessero deciso da sole.
Don Livio: "Me la dà? No. La tenga. Sì. No. Me la legga."
* [(Leggi.) 'Caro Lino, la mamma come sta? Qui fa caldo. Carmen ti saluta. Tuo Livio.'] -> lettera
* [Chi è Lino?] -> chi_e_lino
* [(Ridagliela.) È sua. La tenga. #fiducia +10] -> ridata

=== ridata ===
Don Livio prende la lettera con due dita, come una cosa calda. La piega, la ripiega, la mette nel breviario.
Don Livio: "Grazie, figliolo. Lei è... cioè. Grazie."
Un sospiro lungo.
Don Livio: "Allora glielo dico io. Così almeno lo dico una volta."
-> chi_e_lino

=== lettera ===
Don Livio: "Carmen. Si chiama Carmen. Balla il tango, pensi. Mio fratello, che a messa si addormentava, balla il tango."
Una risata piccola e bagnata.
Don Livio: "La mamma è morta nel Duemilaquattro. Non gliel'ho mai scritto. Non sapevo come si scrive a uno che è scappato."
-> chi_e_lino

=== chi_e_lino ===
Don Livio: "Lino sono io. Livio è mio fratello. Gemelli, uguali, anche la voce. Io insegnavo chimica in un liceo di Biella, lui faceva il seminario."
Don Livio: "Nel Novantotto toccava a lui venire qui, prete nuovo. Invece è partito con Carmen. Due righe su un foglio. La mamma aveva già comprato il vestito per la prima messa."
Guarda l'altare.
Don Livio: "Allora l'ho messo io, il vestito. Per una domenica. Poi un'altra. Sono ventotto anni di domeniche, figliolo."
* [E Dio?] -> dio
* [Non lo saprà nessuno.] -> la_mamma
* [Sostituzione di persona. È un reato, lo sa? #prova intimidisci 55 #fattore +20 indizio lettera_da_buenos_aires: Hai la lettera #fattore +10 indizio foto_seminario@gemello: Hai visto le foto del seminario #fattore -20 sempre: Ha già perso tutto una volta] -> dopo_minaccia

=== dopo_minaccia ===
{riuscita: -> tutto_quello_che_vuole | -> dal_pulpito}

=== dio ===
Don Livio: "Dio."
Ci pensa davvero.
Don Livio: "Non ci ho mai creduto, figliolo. Neanche da piccolo. Livio sì, ed è scappato. Io no, e sono rimasto. Il latino l'ho imparato dai libri. Lo sbaglio ancora."
Si stringe nelle spalle.
Don Livio: "Però la gente viene. Si siede. Parla. Io ascolto. Forse è questo il mestiere. Ascoltare in un posto dove nessuno ha fretta."
* [È un buon prete, Lino. Anche così.] -> chiamami_lino
* [Allora è un bugiardo. Da ventotto anni.] -> il_bugiardo
* [Non lo saprà nessuno.] -> la_mamma

=== la_mamma ===
Don Livio: "Grazie. Le racconto della mamma, un giorno. Faceva le tagliatelle col mattarello del nonno. Diceva che io ero quello buono. Si sbagliava di gemello, ma lo diceva con tanto amore." #finale la_mamma #indizio confessato@gemello #patto gemello silenzio #fiducia +30
-> END

=== chiamami_lino ===
Don Livio: "Lino." #finale lino #indizio confessato@gemello #patto gemello silenzio #fiducia +45 #segno chiamalo_lino #umore +20
Lo ripete piano, come una parola straniera.
Don Livio: "Quando siamo soli, mi chiami così. Solo quando siamo soli. Mi fa... mi fa bene sentirlo."
-> END

=== il_bugiardo ===
Don Livio: "Sì. Un bugiardo." #finale il_bugiardo #indizio confessato@gemello #ricorda insulted -14 #stima -7 #umore -20
Annuisce, piano.
Don Livio: "Però un bugiardo che ha seppellito diciannove persone, sposato sei coppie e battezzato Nino. Le bugie, a volte, tengono su i tetti."
Si alza.
Don Livio: "Vada con Dio, figliolo. Lui almeno c'è, per Lei."
-> END

=== tutto_quello_che_vuole ===
Don Livio: "Cosa vuole? Soldi? Ho la busta. Una benedizione? Gliela do gratis. Il silenzio dell'appuntato? Quello no, quello non è mio." #finale tutto_quello_che_vuole #indizio confessato@gemello #paga 100 #patto gemello ricatto #ricorda blackmailed -50 #stima -50
Non piange. Ha la faccia di chi se lo aspettava da ventotto anni.
-> END

=== dal_pulpito ===
Don Livio: "Lo dica pure. Anzi no, lo dico io. Domenica. Dal pulpito. Sono ventotto anni che preparo la predica." #finale dal_pulpito #indizio confessato@gemello #ricorda intimidated -30 #stima -18 #segno livio_dal_pulpito #dopo domenica svela gemello paese #dopo domenica umore +20
Si alza, più alto di com'era.
-> END

# scena: lettera_da_consegnare
# abitante: don_livio
# titolo: Una lettera da consegnare
# segreto: lettere_alla_pina
# comincia: incontro
# quando: luogo piazzetta o luogo municipio o luogo fontana
# quando: ora 8-20
# quando: stima >= 50
# quando: indizio lettere_nel_breviario o indizio arrossisce

// Scena 6 di docs/storia/scene.md, approvata dall'utente il 06/12/2026.
VAR riuscita = false

-> apre

=== apre ===
Don Livio: "Figliolo. Ehm. Ha un minuto? Mezzo. Un quarto."
Stringe il breviario al petto. Da una pagina spunta un foglio piegato in quattro.
Don Livio: "Lei va al negozio, vero? Tutti vanno al negozio. Anch'io ci vado. Ma oggi no. Oggi non posso. Ho... la gotta."
* [Cosa le serve dal negozio?] -> favore
* [Quel foglio che spunta dal breviario è per la Pina?] -> beccato
* [Le ho viste, le lettere. Sono ventinove. #serve indizio lettere_nel_breviario #spenta Ti serve aver letto le lettere nel breviario] -> tutte

=== favore ===
Don Livio: "Niente. Cioè, un santino. Per la Pina. Per Nino, cioè. Per la cresima. Che non è adesso, è fra tre anni. Ma è meglio prepararsi."
Ti porge il foglio. La mano trema.
Don Livio: "Non lo apra. È benedetto. Si sciupa la benedizione."
* [(Prendilo.) Glielo porto io.] -> il_santino
* [(Aprilo davanti a lui.) #sospetto +10 #stima -5] -> aperto
* [Perché non glielo porta lei?] -> beccato

=== aperto ===
Non è un santino. "Cara Giuseppina, oggi ha pesato le mele con una cura che io non metto neanche nell'Eucaristia..."
Don Livio: "No! Oh Signore. Miserere mei, Deus. Miserere proprio."
-> beccato

=== tutte ===
Don Livio: "Ventinove. Le ha contate."
Si appoggia al muretto.
Don Livio: "Trenta, con questa."
-> beccato

=== beccato ===
Don Livio diventa rosso fino alle orecchie.
Don Livio: "Sì. È per la Pina. È una lettera. Ne ho scritte... qualcuna. Non le spedisco. Le tengo nel breviario, tra i salmi. Stanno bene, tra i salmi. Sono lettere tristi anche loro."
Respira.
Don Livio: "Un prete non dovrebbe. Lo so. Ma il cuore non ha letto il catechismo, figliolo."
* [Gliela porto io. Senza dire da chi.] -> il_santino
* [Gliela dia lei. Adesso. La accompagno io. #prova convinci 40 #fattore +20 stima >= 65: Ti stima molto #fattore +15 umore >= 60: È di buon umore #fattore -20 sempre: Sa che la Pina si dice ancora sposata] -> dopo_banco
* [Le bruci. Non sono cose da prete.] -> la_stufa

=== dopo_banco ===
{riuscita: -> al_banco | -> fra_tre_anni}

=== il_santino ===
Don Livio: "Grazie. Grazie. Non le dica niente. Se le chiede, è un santino. Se insiste, è di Ernesto." #finale il_santino #indizio confessato@lettere_alla_pina #dà lettera_don_livio #ricorda helped 8 #fiducia +10
Ci pensa.
Don Livio: "No, di Ernesto no."
-> END

=== al_banco ===
Al negozio la Pina conta le uova. Don Livio le porge la lettera senza dire niente e scappa così in fretta che la porta resta aperta. #finale al_banco #indizio confessato@lettere_alla_pina #fiducia +20 #umore +25 #legame don_livio pina +15 #svela lettere_alla_pina pina #segno livio_dichiarato
-> END

=== fra_tre_anni ===
Don Livio: "Oggi no. Oggi ho la gotta. Ce l'ho davvero, adesso. Me la sento salire." #finale fra_tre_anni #indizio confessato@lettere_alla_pina #patto lettere_alla_pina silenzio #fiducia +10
Rimette il foglio nel breviario.
-> END

=== la_stufa ===
Don Livio: "Ha ragione. Ha ragione lei." #finale la_stufa #indizio confessato@lettere_alla_pina #ricorda burned_letters -4 #umore -25 #stima -3 #segno lettere_bruciate
In canonica la stufa è accesa. Le lettere bruciano bene. La carta buona brucia bene.
Don Livio: "Trenta. Sono andate. Sto meglio. Credo."
-> END

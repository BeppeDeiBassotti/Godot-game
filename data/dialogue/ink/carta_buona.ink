# scena: carta_buona
# abitante: pina
# titolo: Carta buona
# segreto: lettere_alla_pina
# comincia: riga
# riga: (Dalle la lettera di Don Livio.)
# quando: ha lettera_don_livio

// Seguito della scena 6 (finale "Il santino"): la lettera arriva alla Pina.

-> apre

=== apre ===
La Pina prende il foglio con due dita, lo apre, legge la prima riga e lo richiude subito. #prende lettera_don_livio
Pina: "Uno, due... È un santino? Non è un santino. I santini non pesano così."
* [Dice che è un santino.] -> santino
* [È di Don Livio.] -> chi
* [L'ho trovata per terra.] -> santino

=== santino ===
Pina: "Un santino con scritto Giuseppina. Nessuno mi chiama Giuseppina. Solo la banca e..."
Si ferma. Guarda la calligrafia.
* [E chi?] -> chi
* [Buona giornata, Pina.] -> nel_cassetto

=== chi ===
Pina: "Il Don. Sul biglietto della cresima ha la stessa 'G'. Con la coda."
Arrossisce fino al grembiule.
Pina: "Ha scritto che peso le mele con cura. Nessuno me l'ha mai detto, delle mele."
* [Non lo dico a nessuno.] -> le_mele
* [Che cosa gli rispondo?] -> niente_risposta

=== nel_cassetto ===
La lettera finisce nel cassetto, sotto il quaderno. Il cassetto resta aperto di un dito. #finale nel_cassetto #legame pina don_livio +8 #segno livio_dichiarato #stima +4
-> END

=== le_mele ===
Pina: "Ecco. Zitti tutti. Tre mele le offro io, oggi." #finale le_mele #svela lettere_alla_pina pina #legame pina don_livio +15 #segno livio_dichiarato #fiducia +10 #dà mela #dopo 1 umore +20 don_livio
Le pesa lo stesso. Con cura.
-> END

=== niente_risposta ===
Pina: "Niente. Io ho un marito. In viaggio. Lungo." #finale niente_risposta #svela lettere_alla_pina pina #legame pina don_livio +10 #segno livio_dichiarato #indizio quando_torna_bruno@bruno_non_torna #dopo 1 umore -10 don_livio
Piega il foglio in quattro, poi in otto. Non lo butta.
-> END

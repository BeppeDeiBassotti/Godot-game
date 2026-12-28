# scena: la_nipote
# abitante: aldo
# titolo: La nipote
# segreto: lattina
# comincia: riga
# riga: Suo figlio ha una figlia, signor sindaco.
# quando: segno sai_della_nipote_di_aldo
# quando: stato solo

// Seguito della scena 22 (finale "Nonno"): Aldo viene a sapere di Sofia.

-> apre

=== apre ===
Aldo: "Io non ho nessun fi..."
Si ferma. Per un momento non numera niente.
Aldo: "Una figlia."
* [Sofia. Sei anni. È in affido a Torino.] -> sofia
* [Lasci stare. Non toccava a me.] -> tocca_a_lei

=== tocca_a_lei ===
Aldo: "Lei non può entrare nell'ufficio di un sindaco, dire una cosa così e chiedere di lasciar stare. Come si chiama?"
* [Sofia. Ha sei anni.] -> sofia
* [Lo chieda a Guglielmo.] -> chieda_a_lui

=== sofia ===
Aldo: "Sofia."
Prende un foglio, scrive il nome, lo cancella, lo riscrive meglio.
Aldo: "Primo... primo, va a scuola? Secondo, mangia? Terzo..."
Il terzo punto non arriva.
* [Le piace disegnare. Come a suo padre.] -> disegni
* [Lui le sta comprando una bambola. Con gli spiccioli.] -> la_bambola

=== disegni ===
Aldo: "Disegnava anche lui. Sui verbali. Ho ancora i verbali." #finale i_verbali #svela lattina aldo #legame aldo bill +18 #segno aldo_sa_della_nipote #stima +12 #fiducia +10 #umore +5
Apre l'ultimo cassetto, quello che si inceppa. Dentro c'è un sole a biro sul bilancio di vent'anni fa.
-> END

=== la_bambola ===
Aldo: "Con gli spiccioli." #finale con_gli_spiccioli #svela lattina aldo #legame aldo bill +18 #segno aldo_sa_della_nipote #stima +12 #dopo 1 fatto aldo gave bill 12 bill #dopo 1 umore +20 bill
Tira fuori il portafoglio, conta, si vergogna di contare, e lo rimette via.
Aldo: "Non dica che sono stato io. Dica che è un contributo."
-> END

=== chieda_a_lui ===
Aldo: "A Guglielmo." #finale lo_chieda_a_lui #legame aldo bill +6 #segno aldo_sa_della_nipote #stima -4 #umore -10
Guarda dalla finestra verso la fermata. Ci guarda a lungo.
-> END

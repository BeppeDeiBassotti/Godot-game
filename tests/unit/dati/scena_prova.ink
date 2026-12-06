# scena: prova_ink
# abitante: bill
# titolo: Prova
# comincia: saluto
// Scena di prova per tests/unit/test_ink_scene.gd: una prova con fattori e l'aggancio #libero.
VAR riuscita = true
Bill: "Una cosa." #libero bambola
* [Fidati di me. #prova convinci 45 #fattore +20 fiducia >= 40: Si fida di te #fattore -10: È orgoglioso #sospetto +5]
  {riuscita: -> si | -> no}
* [Niente.] -> no

=== si ===
Bill: "Va bene." #finale si #stima +5
-> END

=== no ===
Bill: "No." #finale no #stima -5
-> END

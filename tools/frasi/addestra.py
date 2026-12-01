#!/usr/bin/env python3
"""Addestra il mini-modello che capisce le frasi scritte dal giocatore.

È un classificatore lineare su pezzi di parola: niente rete profonda, niente
librerie oltre a numpy. Per ogni frase conta parole, coppie di parole e gruppi di
3-4 lettere, li riduce a DIM caselle con una funzione di hash (FNV-1a, la stessa che
usa il gioco in sim/dialogue/phrase_model.gd) e impara due cose: l'ATTO (cosa vuoi
fare con la frase) e il TONO. I pesi finiscono, compressi a 8 bit, in
data/dialogue/modello_frasi.tres: il gioco li legge e non ha bisogno d'altro.

Uso (dalla cartella del progetto):
  python3 tools/frasi/genera_frasi.py > /tmp/frasi.tsv
  python3 tools/frasi/addestra.py /tmp/frasi.tsv

Stampa quante ne azzecca sulle frasi generate tenute da parte e, soprattutto, su
tools/frasi/prova_a_mano.tsv: frasi scritte a mano che il modello non ha mai visto.
"""
import base64
import os
import sys

import numpy as np

DIM = 8192
EPOCHE = 14
SEME = 1974
QUI = os.path.dirname(os.path.abspath(__file__))
USCITA = os.path.join(QUI, "..", "..", "data", "dialogue", "modello_frasi.tres")
# I nomi che nel gioco diventano "xnome" (quelli degli abitanti: li dà il lessico).
NOMI = ["don livio", "ernesto", "rosa", "giulia", "ottavio", "livio"]
ACCENTI = {"à": "a", "è": "e", "é": "e", "ì": "i", "ò": "o", "ù": "u", "'": " ", "’": " "}


def normalizza(testo):
    """Uguale a KeywordReader.normalise(): minuscole, niente accenti né punteggiatura."""
    t = testo.lower()
    for a, b in ACCENTI.items():
        t = t.replace(a, b)
    t = "".join(c if ("a" <= c <= "z") or ("0" <= c <= "9") or c == " " else " " for c in t)
    return " ".join(t.split())


def senza_nomi(t):
    t = " %s " % t
    for n in NOMI:
        t = t.replace(" %s " % n, " xnome ")
    return t.strip()


def fnv1a(s):
    h = 2166136261
    for b in s.encode("ascii", "ignore"):
        h ^= b
        h = (h * 16777619) & 0xFFFFFFFF
    return h


def caselle(testo):
    """Le caselle accese da una frase (uguale a PhraseModel.features())."""
    parole = senza_nomi(normalizza(testo)).split()
    out = set()
    for i, p in enumerate(parole):
        out.add(fnv1a("w:" + p) % DIM)
        if i + 1 < len(parole):
            out.add(fnv1a("b:" + p + " " + parole[i + 1]) % DIM)
        chiusa = "^" + p + "$"
        for n in (3, 4):
            for k in range(len(chiusa) - n + 1):
                out.add(fnv1a("c:" + chiusa[k:k + n]) % DIM)
    return sorted(out)


def leggi(percorso):
    righe = []
    with open(percorso, encoding="utf-8") as f:
        for riga in f:
            parti = riga.rstrip("\n").split("\t")
            if len(parti) == 3:
                righe.append(parti)
    return righe


def matrice(frasi, righe):
    x = np.zeros((len(righe), DIM), dtype=np.float32)
    for i, r in enumerate(righe):
        x[i, frasi[r]] = 1.0
    return x


def allena(feats, y, classi, rng):
    """Regressione softmax con Adam, a pezzi di 256 frasi."""
    n = len(feats)
    w = np.zeros((DIM, classi), dtype=np.float32)
    b = np.zeros(classi, dtype=np.float32)
    mw, vw, mb, vb = np.zeros_like(w), np.zeros_like(w), np.zeros_like(b), np.zeros_like(b)
    passo, t = 0.02, 0
    for epoca in range(EPOCHE):
        ordine = rng.permutation(n)
        for k in range(0, n, 256):
            idx = ordine[k:k + 256]
            x = matrice(feats, idx)
            x *= (rng.random(x.shape) > 0.15)      # spegne caselle a caso: regge meglio gli errori
            z = x @ w + b
            z -= z.max(axis=1, keepdims=True)
            p = np.exp(z)
            p /= p.sum(axis=1, keepdims=True)
            p[np.arange(len(idx)), y[idx]] -= 1.0
            gw = x.T @ p / len(idx) + 1e-5 * w
            gb = p.mean(axis=0)
            t += 1
            for par, g, m, v in ((w, gw, mw, vw), (b, gb, mb, vb)):
                m *= 0.9
                m += 0.1 * g
                v *= 0.999
                v += 0.001 * g * g
                par -= passo * (m / (1 - 0.9 ** t)) / (np.sqrt(v / (1 - 0.999 ** t)) + 1e-8)
    return w, b


def a_otto_bit(w):
    scala = float(np.abs(w).max()) / 127.0
    return np.clip(np.round(w / scala), -127, 127).astype(np.int8), scala


def indovina(feats, w8, scala, b):
    out = []
    for f in feats:
        out.append(int(np.argmax(w8[f].astype(np.float32).sum(axis=0) * scala + b)))
    return np.array(out)


def gd_lista(nomi):
    return "PackedStringArray(%s)" % ", ".join('"%s"' % n for n in nomi)


def gd_float(v):
    return "PackedFloat32Array(%s)" % ", ".join("%.5f" % x for x in v)


def gd_byte(w8):
    return 'PackedByteArray("%s")' % base64.b64encode(w8.astype(np.int8).tobytes()).decode("ascii")


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    rng = np.random.default_rng(SEME)
    dati = leggi(sys.argv[1])
    mano = leggi(os.path.join(QUI, "prova_a_mano.tsv"))
    atti = sorted({r[0] for r in dati})
    toni = sorted({r[1] for r in dati})
    feats = [caselle(r[2]) for r in dati]
    ya = np.array([atti.index(r[0]) for r in dati])
    yt = np.array([toni.index(r[1]) for r in dati])
    ordine = rng.permutation(len(dati))
    taglio = len(dati) // 10
    prova, scuola = ordine[:taglio], ordine[taglio:]
    fs = [feats[i] for i in scuola]
    wa, ba = allena(fs, ya[scuola], len(atti), rng)
    wt, bt = allena(fs, yt[scuola], len(toni), rng)
    wa8, sa = a_otto_bit(wa)
    wt8, st = a_otto_bit(wt)
    fp = [feats[i] for i in prova]
    print("frasi generate tenute da parte: atto %.1f%%, tono %.1f%%" % (
        100 * (indovina(fp, wa8, sa, ba) == ya[prova]).mean(), 100 * (indovina(fp, wt8, st, bt) == yt[prova]).mean()))
    fm = [caselle(r[2]) for r in mano]
    pa = indovina(fm, wa8, sa, ba)
    pt = indovina(fm, wt8, st, bt)
    giuste = sum(atti[p] == r[0] for p, r in zip(pa, mano))
    toni_giusti = sum(toni[p] == r[1] for p, r in zip(pt, mano))
    print("frasi scritte a mano (%d): atto %.1f%%, tono %.1f%%" % (len(mano), 100 * giuste / len(mano), 100 * toni_giusti / len(mano)))
    for p, r in zip(pa, mano):
        if atti[p] != r[0]:
            print("  sbagliata: «%s» = %s, capito %s" % (r[2], r[0], atti[p]))
    with open(USCITA, "w", encoding="utf-8") as f:
        f.write('[gd_resource type="Resource" script_class="PhraseModel" load_steps=2 format=3]\n\n')
        f.write('[ext_resource type="Script" path="res://sim/dialogue/phrase_model.gd" id="1_model"]\n\n[resource]\n')
        f.write('script = ExtResource("1_model")\n')
        f.write("dim = %d\n" % DIM)
        f.write("acts = %s\n" % gd_lista(atti))
        f.write("act_weights = %s\n" % gd_byte(wa8))
        f.write("act_scale = %.8f\n" % sa)
        f.write("act_bias = %s\n" % gd_float(ba))
        f.write("tones = %s\n" % gd_lista(toni))
        f.write("tone_weights = %s\n" % gd_byte(wt8))
        f.write("tone_scale = %.8f\n" % st)
        f.write("tone_bias = %s\n" % gd_float(bt))
    print("scritto %s (%.0f KB)" % (os.path.normpath(USCITA), os.path.getsize(USCITA) / 1024))


if __name__ == "__main__":
    main()

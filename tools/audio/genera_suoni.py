#!/usr/bin/env python3
"""Genera da codice tutti i suoni di Pianvecchio in assets/audio/*.wav.

Niente registrazioni né download: ogni suono è sintetizzato (rumore filtrato,
sinusoidi, inviluppi). Il risultato è volutamente semplice e "low-poly" come la
grafica. Rigenerare sovrascrive i .wav (regola R12: non ritoccarli a mano).

Uso (dalla cartella del progetto):
    python3 tools/audio/genera_suoni.py

Serve solo numpy. Formato: WAV mono 16 bit, 22050 Hz (file piccoli).
Varianti dello stesso suono: nome_1.wav, nome_2.wav, ... (il gioco ne sceglie una a caso).
I suoni elencati in tools/audio/sorgenti_cc0.py sono registrazioni CC0 in OGG
(importa_cc0.py): qui si saltano.
"""
from __future__ import annotations

import os
import wave

import numpy as np

from sorgenti_cc0 import ids_coperti

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio")
rng = np.random.default_rng(1974)


# --- Mattoncini ---------------------------------------------------------------

def t_axis(dur: float) -> np.ndarray:
	return np.arange(int(dur * SR)) / SR


def noise(dur: float) -> np.ndarray:
	return rng.uniform(-1.0, 1.0, int(dur * SR))


def lowpass(x: np.ndarray, cutoff: float) -> np.ndarray:
	"""Passa-basso a un polo (cutoff in Hz, può essere un array per sweep)."""
	cut = np.broadcast_to(np.asarray(cutoff, dtype=float), x.shape)
	a = 1.0 - np.exp(-2.0 * np.pi * cut / SR)
	y = np.empty_like(x)
	acc = 0.0
	for i in range(len(x)):
		acc += a[i] * (x[i] - acc)
		y[i] = acc
	return y


def highpass(x: np.ndarray, cutoff: float) -> np.ndarray:
	return x - lowpass(x, cutoff)


def bandpass(x: np.ndarray, low: float, high: float) -> np.ndarray:
	return lowpass(highpass(x, low), high)


def env_ad(dur: float, attack: float, decay_rate: float) -> np.ndarray:
	"""Attacco lineare e decadimento esponenziale."""
	t = t_axis(dur)
	e = np.exp(-t * decay_rate)
	att = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
	return e * att


def fade(x: np.ndarray, fin: float = 0.005, fout: float = 0.02) -> np.ndarray:
	n_in = max(1, int(fin * SR))
	n_out = max(1, int(fout * SR))
	x = x.copy()
	x[:n_in] *= np.linspace(0, 1, n_in)
	x[-n_out:] *= np.linspace(1, 0, n_out)
	return x


def make_loop(x: np.ndarray, cross: float = 0.5) -> np.ndarray:
	"""Rende un suono ripetibile senza "click": dissolve la coda nell'inizio."""
	n = int(cross * SR)
	body = x[:-n].copy()
	tail = x[-n:]
	ramp = np.linspace(0, 1, n)
	body[:n] = body[:n] * ramp + tail * (1 - ramp)
	return body


def normalize(x: np.ndarray, peak: float = 0.9) -> np.ndarray:
	m = np.max(np.abs(x))
	return x if m < 1e-9 else x / m * peak


## Id che arrivano da registrazioni CC0 (tools/audio/sorgenti_cc0.py): non si riscrivono.
## Il suono si calcola lo stesso, così il caso degli altri resta identico.
REGISTRATI = ids_coperti()


def save(name: str, x: np.ndarray, peak: float = 0.9) -> None:
	parts = name.rsplit("_", 1)
	if (parts[0] if len(parts) == 2 and parts[1].isdigit() else name) in REGISTRATI:
		print("  ", name, "(registrato CC0, saltato)")
		return
	x = normalize(x, peak)
	data = (np.clip(x, -1, 1) * 32767).astype("<i2")
	path = os.path.join(OUT, name + ".wav")
	with wave.open(path, "wb") as w:
		w.setnchannels(1)
		w.setsampwidth(2)
		w.setframerate(SR)
		w.writeframes(data.tobytes())
	print("  ", name, f"{len(x) / SR:.2f}s")


def place(buf: np.ndarray, snd: np.ndarray, at: float) -> None:
	i = int(at * SR)
	j = min(len(buf), i + len(snd))
	buf[i:j] += snd[: j - i]


# --- Ambiente (in loop) -------------------------------------------------------

def vento() -> np.ndarray:
	dur = 8.5
	t = t_axis(dur)
	gust = 0.55 + 0.45 * np.sin(2 * np.pi * t / 8.0) * np.sin(2 * np.pi * t / 3.1 + 1.0)
	cut = 250 + 500 * gust
	x = lowpass(lowpass(noise(dur), cut), cut) * gust
	return make_loop(x, 0.5)


def fiume() -> np.ndarray:
	dur = 6.5
	x = bandpass(noise(dur), 300, 2500) * 0.6
	# gorgoglii: piccole bolle a frequenza che sale
	for _ in range(70):
		d = rng.uniform(0.02, 0.06)
		tt = t_axis(d)
		f0 = rng.uniform(500, 1400)
		blub = np.sin(2 * np.pi * (f0 * tt + 4000 * tt * tt)) * env_ad(d, 0.003, 60)
		place(x, blub * rng.uniform(0.1, 0.3), rng.uniform(0, dur - d))
	return make_loop(x, 0.5)


def chirp(f_start: float, f_end: float, dur: float) -> np.ndarray:
	t = t_axis(dur)
	f = np.linspace(f_start, f_end, len(t))
	phase = 2 * np.pi * np.cumsum(f) / SR
	vib = 1 + 0.03 * np.sin(2 * np.pi * 30 * t)
	return np.sin(phase * vib) * np.sin(np.pi * t / dur) ** 2


def uccelli() -> np.ndarray:
	dur = 10.5
	x = lowpass(noise(dur), 300) * 0.03  # aria di fondo
	at = 0.3
	while at < dur - 1.5:
		kind = rng.integers(0, 3)
		base = rng.uniform(2500, 4200)
		if kind == 0:  # cinguettio in serie
			for k in range(rng.integers(3, 6)):
				place(x, chirp(base, base * 1.3, 0.06) * 0.5, at + k * 0.09)
		elif kind == 1:  # fischio discendente
			place(x, chirp(base * 1.2, base * 0.8, 0.25) * 0.4, at)
		else:  # due note (cuculo lontano, più grave)
			place(x, chirp(700, 690, 0.18) * 0.25, at)
			place(x, chirp(580, 570, 0.25) * 0.25, at + 0.25)
		at += rng.uniform(0.6, 1.8)
	return make_loop(x, 0.5)


def grilli() -> np.ndarray:
	dur = 5.5
	x = np.zeros(int(dur * SR))
	for voice in range(3):
		f = rng.uniform(4200, 5200)
		at = rng.uniform(0, 0.3)
		while at < dur - 0.3:
			for k in range(3):  # tre "cri"
				d = 0.035
				tt = t_axis(d)
				place(x, np.sin(2 * np.pi * f * tt) * np.sin(np.pi * tt / d) * (0.5 - 0.12 * voice), at + k * 0.05)
			at += rng.uniform(0.45, 0.75)
	x += lowpass(noise(dur), 200) * 0.02
	return make_loop(x, 0.4)


# --- Passi --------------------------------------------------------------------

def passo(surface: str) -> np.ndarray:
	"""Passo morbido: un tonfo sordo del tallone più un filo della superficie, tutto
	filtrato verso il basso (niente fruscii acuti che stancano l'orecchio)."""
	d = 0.2
	tt = t_axis(d)
	thump = np.sin(2 * np.pi * rng.uniform(70, 95) * tt) * env_ad(d, 0.006, 35)
	thump += lowpass(noise(d), 250) * env_ad(d, 0.006, 40) * 0.8
	if surface == "erba":
		tex = lowpass(bandpass(noise(d), 300, 1400), 1200) * env_ad(d, 0.02, 30) * 0.25
	elif surface == "pietra":
		tex = lowpass(noise(d), 900) * env_ad(d, 0.003, 60) * 0.3
	elif surface == "legno":
		tex = np.sin(2 * np.pi * rng.uniform(150, 190) * tt) * env_ad(d, 0.004, 45) * 0.35
	else:  # ghiaia
		tex = np.zeros(int(d * SR))
		for _ in range(10):
			g = 0.012
			place(tex, lowpass(noise(g), 1600) * env_ad(g, 0.001, 250) * rng.uniform(0.1, 0.25), rng.uniform(0, d * 0.5))
	return fade(thump + tex)


# --- Corpo e oggetti ---------------------------------------------------------

def salto() -> np.ndarray:
	d = 0.15
	return fade(bandpass(noise(d), 300, 2000) * env_ad(d, 0.03, 25) * 0.6)


def atterraggio() -> np.ndarray:
	d = 0.25
	x = lowpass(noise(d), 400) * env_ad(d, 0.002, 25)
	x += np.sin(2 * np.pi * 70 * t_axis(d)) * env_ad(d, 0.002, 20)
	return fade(x)


def raccogli() -> np.ndarray:
	d = 0.22
	x = bandpass(noise(d), 1000, 5000) * env_ad(d, 0.05, 20) * 0.5
	tone = np.zeros_like(x)
	place(tone, chirp(500, 900, 0.12) * 0.4, 0.04)
	return fade(x + tone)


def posa() -> np.ndarray:
	d = 0.2
	x = lowpass(noise(d), 900) * env_ad(d, 0.001, 35)
	x += np.sin(2 * np.pi * 120 * t_axis(d)) * env_ad(d, 0.001, 30) * 0.5
	return fade(x)


def porta_apri() -> np.ndarray:
	d = 0.9
	t = t_axis(d)
	# cigolio: tono che sale con vibrato "a scatti"
	f = 400 + 250 * t / d
	jitter = 1 + 0.08 * np.sign(np.sin(2 * np.pi * 23 * t))
	creak = np.sin(2 * np.pi * np.cumsum(f * jitter) / SR)
	creak = bandpass(creak + 0.3 * noise(d), 300, 2500) * np.sin(np.pi * t / d) * 0.5
	click = np.zeros_like(t)
	place(click, highpass(noise(0.02), 2000) * env_ad(0.02, 0.0005, 200), 0.0)
	return fade(creak + click)


def porta_chiudi() -> np.ndarray:
	d = 0.5
	x = lowpass(noise(d), 500) * env_ad(d, 0.001, 18)
	x += np.sin(2 * np.pi * 85 * t_axis(d)) * env_ad(d, 0.001, 14) * 0.9
	place(x, highpass(noise(0.03), 2500) * env_ad(0.03, 0.0005, 150) * 0.5, 0.06)
	return fade(x)


def porta_bloccata() -> np.ndarray:
	d = 0.45
	x = np.zeros(int(d * SR))
	for k, at in enumerate([0.0, 0.1, 0.19]):
		dd = 0.06
		tt = t_axis(dd)
		hit = (lowpass(noise(dd), 2000) + 0.6 * np.sin(2 * np.pi * (900 + 80 * k) * tt)) * env_ad(dd, 0.0005, 70)
		place(x, hit, at)
	return fade(x)


def chiave() -> np.ndarray:
	d = 0.35
	x = np.zeros(int(d * SR))
	for at in [0.0, 0.05, 0.18]:
		dd = 0.05
		tt = t_axis(dd)
		place(x, (np.sin(2 * np.pi * 3200 * tt) + np.sin(2 * np.pi * 4700 * tt)) * env_ad(dd, 0.0005, 90) * 0.5, at)
	place(x, lowpass(noise(0.05), 1500) * env_ad(0.05, 0.0005, 80), 0.22)
	return fade(x)


def scasso() -> np.ndarray:
	"""Grimaldello che gratta nella serratura."""
	d = 0.6
	x = highpass(noise(d), 2500) * (0.3 + 0.7 * (np.sin(2 * np.pi * 9 * t_axis(d)) > 0.3)) * 0.4
	return fade(x)


def sparo_doppietta() -> np.ndarray:
	"""La doppietta: un BOOM profondo, un tonfo basso che scende, poco schiocco e l'eco lunga nella valle."""
	d = 2.2
	t = t_axis(d)
	# il tonfo: un seno che scende da 95 a 32 Hz
	freq = 32 + 63 * np.exp(-t * 9)
	fase = 2 * np.pi * np.cumsum(freq) / SR
	x = np.sin(fase) * env_ad(d, 0.002, 4.2) * 1.6
	# il corpo: rumore scuro che gonfia l'inizio
	x += lowpass(noise(d), 700) * env_ad(d, 0.002, 7) * 1.3
	# un filo di schiocco, cortissimo
	x += lowpass(noise(d), 2600) * env_ad(d, 0.0004, 55) * 0.35
	echo = np.zeros_like(x)
	place(echo, lowpass(x, 420) * 0.35, 0.38)
	place(echo, lowpass(x, 300) * 0.2, 0.85)
	place(echo, lowpass(x, 240) * 0.1, 1.4)
	return fade(x + echo, 0.0006, 0.25)


def sparo(fucile: bool) -> np.ndarray:
	d = 1.4 if fucile else 0.9
	x = lowpass(noise(d), 3000 if fucile else 4500) * env_ad(d, 0.0005, 9 if fucile else 14)
	x += np.sin(2 * np.pi * (55 if fucile else 80) * t_axis(d)) * env_ad(d, 0.0005, 7) * 1.2
	# eco della valle
	echo = np.zeros_like(x)
	place(echo, lowpass(x, 900) * 0.25, 0.32)
	place(echo, lowpass(x, 600) * 0.12, 0.7)
	return fade(x + echo, 0.0005, 0.1)


def fendente() -> np.ndarray:
	d = 0.3
	t = t_axis(d)
	return fade(bandpass(noise(d), 500, 400 + 3000 * np.sin(np.pi * t / d)) * np.sin(np.pi * t / d) ** 2)


def sparo_raffica() -> np.ndarray:
	"""Un colpo dell'AK-47: secco e corto, perché in raffica si sovrappongono."""
	d = 0.55
	x = lowpass(noise(d), 5000) * env_ad(d, 0.0003, 22)
	x += np.sin(2 * np.pi * 95 * t_axis(d)) * env_ad(d, 0.0003, 16) * 1.0
	echo = np.zeros_like(x)
	place(echo, lowpass(x, 800) * 0.2, 0.22)
	return fade(x + echo, 0.0003, 0.05)


def sparo_cecchino() -> np.ndarray:
	"""Il fucile da cecchino: uno schiocco forte e l'eco lunga della valle."""
	d = 2.4
	x = lowpass(noise(d), 3800) * env_ad(d, 0.0003, 11)
	x += np.sin(2 * np.pi * 48 * t_axis(d)) * env_ad(d, 0.0003, 5) * 1.4
	echo = np.zeros_like(x)
	place(echo, lowpass(x, 700) * 0.35, 0.45)
	place(echo, lowpass(x, 500) * 0.2, 1.0)
	place(echo, lowpass(x, 400) * 0.1, 1.6)
	return fade(x + echo, 0.0003, 0.2)


def sparo_razzo() -> np.ndarray:
	"""Partenza del razzo: tonfo e soffio che si allontana."""
	d = 1.3
	t = t_axis(d)
	x = lowpass(noise(d), 600) * env_ad(d, 0.001, 18) * 1.4
	x += bandpass(noise(d), 300, 2500) * np.exp(-t * 2.2) * (0.6 + 0.4 * np.sin(2 * np.pi * 7 * t))
	return fade(x, 0.001, 0.2)


def esplosione() -> np.ndarray:
	"""Un botto profondo con il rimbombo che rotola tra le montagne."""
	d = 3.2
	t = t_axis(d)
	x = lowpass(noise(d), 1800) * env_ad(d, 0.002, 6) * 1.2
	x += lowpass(noise(d), 160) * np.exp(-t * 1.3) * 2.5
	x += np.sin(2 * np.pi * (38 - 10 * t / d) * t) * env_ad(d, 0.002, 3) * 1.2
	echo = np.zeros_like(x)
	place(echo, lowpass(x, 300) * 0.3, 0.6)
	place(echo, lowpass(x, 250) * 0.15, 1.4)
	return fade(x + echo, 0.002, 0.4)


def tintinnio(freq: float, d: float = 0.25) -> np.ndarray:
	t = t_axis(d)
	x = (np.sin(2 * np.pi * freq * t) + 0.5 * np.sin(2 * np.pi * freq * 2.7 * t)) * np.exp(-t * 22)
	return fade(x + highpass(noise(d), 4000) * np.exp(-t * 60) * 0.5)


def granata_lancio() -> np.ndarray:
	"""La sicura che salta (tintinnio) e il soffio del lancio."""
	d = 0.7
	x = np.zeros(int(d * SR))
	place(x, tintinnio(2400, 0.2) * 0.7, 0.0)
	place(x, fendente() * 0.8, 0.3)
	return fade(x)


def a_vuoto() -> np.ndarray:
	d = 0.08
	t = t_axis(d)
	return fade(highpass(noise(d), 2000) * np.exp(-t * 120) + np.sin(2 * np.pi * 1800 * t) * np.exp(-t * 90) * 0.4)


def ricarica() -> np.ndarray:
	"""Caricatore fuori, caricatore dentro, carrello."""
	d = 1.1
	x = np.zeros(int(d * SR))
	for at, f in ((0.0, 900), (0.45, 700), (0.8, 1300), (0.88, 1100)):
		place(x, a_vuoto() * 0.9, at)
		place(x, tintinnio(f, 0.12) * 0.4, at)
	return fade(x)


def ricarica_fuori() -> np.ndarray:
	"""Il "cik": lo sgancio secco e il caricatore che scivola via, metallico e acuto."""
	d = 0.32
	x = np.zeros(int(d * SR))
	t = t_axis(0.05)
	click = highpass(noise(0.05), 3000) * np.exp(-t * 160) + np.sin(2 * np.pi * 2600 * t) * np.exp(-t * 120) * 0.6
	place(x, click, 0.0)
	ts = t_axis(0.18)
	slide = bandpass(noise(0.18), 1500, 4000) * np.exp(-ts * 14) * 0.25
	place(x, slide, 0.03)
	place(x, tintinnio(1900, 0.1) * 0.25, 0.02)
	return fade(x)


def ricarica_dentro() -> np.ndarray:
	"""Il "ciak": il caricatore pieno che si incastra, più grave e pieno, poi il carrello."""
	d = 0.45
	x = np.zeros(int(d * SR))
	t = t_axis(0.09)
	thunk = lowpass(noise(0.09), 1400) * np.exp(-t * 55) + np.sin(2 * np.pi * 420 * t) * np.exp(-t * 60) * 0.8
	place(x, thunk, 0.0)
	tc = t_axis(0.05)
	place(x, highpass(noise(0.05), 2200) * np.exp(-tc * 140) * 0.8, 0.005)
	# il carrello tirato e lasciato
	place(x, highpass(noise(0.05), 1800) * np.exp(-tc * 110) * 0.6, 0.22)
	place(x, (highpass(noise(0.05), 2500) * np.exp(-tc * 150) + np.sin(2 * np.pi * 1500 * tc) * np.exp(-tc * 90) * 0.5) * 0.9, 0.3)
	return fade(x)


def fendente_lama(ring: float) -> np.ndarray:
	"""Un fendente di lama lunga: il fischio e un filo di metallo che vibra."""
	d = 0.4
	t = t_axis(d)
	x = bandpass(noise(d), 800, 900 + 4000 * np.sin(np.pi * t / d)) * np.sin(np.pi * t / d) ** 2
	x += np.sin(2 * np.pi * ring * t) * np.sin(np.pi * t / d) ** 3 * 0.15
	return fade(x)


def parata(ring: float, d: float) -> np.ndarray:
	"""Ferro contro ferro (o legno): il colpo sordo e il metallo che vibra."""
	t = t_axis(d)
	x = lowpass(noise(d), 1800) * env_ad(d, 0.0005, 45) * 0.8
	x += (np.sin(2 * np.pi * ring * t) + 0.6 * np.sin(2 * np.pi * ring * 1.53 * t) + 0.3 * np.sin(2 * np.pi * ring * 2.41 * t)) * np.exp(-t * 9) * 0.45
	x += highpass(noise(d), 5000) * np.exp(-t * 80) * 0.4
	return fade(x, 0.001, 0.08)


def fischio_proiettile(grave: bool) -> np.ndarray:
	"""Il proiettile che ti passa vicino: un fruscio acuto che scende (effetto Doppler)."""
	d = 0.28
	t = t_axis(d)
	f = np.linspace(2600.0 if not grave else 1800.0, 900.0 if not grave else 600.0, len(t))
	tono = np.sin(2 * np.pi * np.cumsum(f) / SR)
	x = (tono * 0.35 + bandpass(noise(d), 1500, 6000)) * np.sin(np.pi * np.clip(t / d, 0, 1)) ** 1.5
	return fade(x)


def colpo_subito() -> np.ndarray:
	"""Il colpo che ti prende: un botto sordo e un fischio nelle orecchie."""
	d = 0.35
	t = t_axis(d)
	x = lowpass(noise(d), 700) * env_ad(d, 0.0005, 22)
	x += np.sin(2 * np.pi * 70 * t) * env_ad(d, 0.0005, 14)
	x += np.sin(2 * np.pi * 3200 * t) * 0.08 * env_ad(d, 0.01, 6)
	return fade(x)


def colpo() -> np.ndarray:
	d = 0.2
	x = lowpass(noise(d), 1200) * env_ad(d, 0.0005, 40)
	x += np.sin(2 * np.pi * 110 * t_axis(d)) * env_ad(d, 0.0005, 35)
	return fade(x)


def mangia() -> np.ndarray:
	d = 0.5
	x = np.zeros(int(d * SR))
	for at in [0.0, 0.17, 0.33]:
		place(x, bandpass(noise(0.07), 800, 4000) * env_ad(0.07, 0.002, 60), at)
	return fade(x)


def campana() -> np.ndarray:
	d = 4.5
	t = t_axis(d)
	f = 330.0
	# parziali di una campana (hum, prime, terza minore, quinta, ottava)
	partials = [(0.5, 1.0, 0.6), (1.0, 0.8, 1.0), (1.2, 0.5, 1.4), (1.5, 0.4, 1.8), (2.0, 0.35, 2.2), (2.6, 0.2, 3.0), (3.0, 0.15, 3.5)]
	x = sum(a * np.sin(2 * np.pi * f * m * t + m) * np.exp(-t * dec) for m, a, dec in partials)
	x += highpass(noise(d), 2000) * env_ad(d, 0.0005, 80) * 0.3  # colpo del battaglio
	return fade(x, 0.0005, 0.3)


# --- Animali (molto stilizzati) ----------------------------------------------

def voce(f0: float, dur: float, formant: tuple[float, float], bend: float = 0.0, rough: float = 0.0) -> np.ndarray:
	t = t_axis(dur)
	f = f0 * (1 + bend * np.sin(np.pi * t / dur))
	phase = 2 * np.pi * np.cumsum(f) / SR
	saw = 2 * ((phase / (2 * np.pi)) % 1.0) - 1
	x = saw + rough * noise(dur)
	x = bandpass(x, formant[0], formant[1])
	return x * np.sin(np.pi * t / dur) ** 0.5


def cane() -> np.ndarray:
	x = np.zeros(int(0.7 * SR))
	for at in [0.0, 0.3]:
		d = 0.16
		place(x, voce(420, d, (400, 1800), 0.3, 0.6) * env_ad(d, 0.005, 18), at)
	return fade(x)


def mucca() -> np.ndarray:
	d = 1.6
	return fade(voce(110, d, (150, 700), -0.2, 0.1))


def capra() -> np.ndarray:
	d = 0.8
	t = t_axis(d)
	x = voce(380, d, (500, 2500), 0.05, 0.2) * (1 + 0.6 * np.sin(2 * np.pi * 9 * t))
	return fade(x)


def maiale() -> np.ndarray:
	x = np.zeros(int(0.6 * SR))
	for at in [0.0, 0.22]:
		d = 0.18
		place(x, voce(150, d, (200, 1200), 0.1, 1.2) * (1 + 0.8 * np.sign(np.sin(2 * np.pi * 35 * t_axis(d)))), at)
	return fade(x)


def gatto() -> np.ndarray:
	d = 0.7
	return fade(voce(500, d, (600, 3000), 0.35, 0.05))


def cinghiale() -> np.ndarray:
	d = 0.5
	t = t_axis(d)
	return fade(voce(90, d, (100, 900), 0.1, 1.5) * (1 + 0.7 * np.sign(np.sin(2 * np.pi * 25 * t))))


def zombie_verso(f0: float, d: float) -> np.ndarray:
	"""Un lamento roco e lungo, che sale e scende: gli zombie della zona lontana."""
	t = t_axis(d)
	x = voce(f0, d, (120, 900), -0.25, 1.8) * (1 + 0.5 * np.sin(2 * np.pi * 6 * t))
	return fade(lowpass(x, 1400))


def zombie_morso() -> np.ndarray:
	d = 0.35
	x = voce(140, d, (150, 1100), 0.4, 2.5) * env_ad(d, 0.01, 9)
	return fade(x)


def zombie_morte() -> np.ndarray:
	d = 1.1
	return fade(voce(95, d, (100, 700), -0.6, 1.4) * env_ad(d, 0.02, 3))


# --- Il Lungo (la creatura del bosco di notte) --------------------------------

def lungo_ramo() -> np.ndarray:
	"""Un ramo secco che si spezza, lontano: due schiocchi secchi e un fruscio."""
	d = 0.6
	x = np.zeros(int(d * SR))
	for at, amp in [(0.0, 1.0), (0.07, 0.6)]:
		c = 0.04
		place(x, bandpass(noise(c), 900, 5000) * env_ad(c, 0.0005, 90) * amp, at)
	place(x, lowpass(noise(0.4), 1800) * env_ad(0.4, 0.02, 9) * 0.25, 0.1)
	return fade(x)


def lungo_respiro() -> np.ndarray:
	"""Un respiro lungo e basso, troppo vicino: dentro e fuori, rauco."""
	d = 2.2
	t = t_axis(d)
	breath = lowpass(noise(d), 700) * (0.6 + 0.4 * np.sin(2 * np.pi * 31 * t))
	shape = np.sin(np.pi * np.clip(t / 0.9, 0, 1)) * 0.6 + np.sin(np.pi * np.clip((t - 1.0) / 1.2, 0, 1)) * (t > 1.0)
	growl = voce(55, d, (60, 400), -0.1, 2.0) * 0.25
	return fade((breath + growl) * shape, 0.05, 0.3)


def lungo_stridio() -> np.ndarray:
	"""Lo strillo quando te lo trovi davanti: un verso di cervo che si rompe in un urlo."""
	d = 1.3
	t = t_axis(d)
	f = 380 + 900 * np.clip(t / 0.25, 0, 1) - 500 * np.clip((t - 0.4) / 0.9, 0, 1)
	phase = 2 * np.pi * np.cumsum(f) / SR
	saw = 2 * ((phase / (2 * np.pi)) % 1.0) - 1
	x = bandpass(saw + 1.2 * noise(d), 500, 4200)
	x += bandpass(np.sin(phase * 1.5), 600, 3000) * 0.4  # una seconda voce stonata
	return fade(x * env_ad(d, 0.01, 2.2), 0.005, 0.25)


def lungo_sussurro() -> np.ndarray:
	"""Parole che non si capiscono: sillabe di fruscio filtrate come una voce lontana."""
	d = 2.4
	x = np.zeros(int(d * SR))
	at = 0.05
	k = 0
	while at < d - 0.3:
		syl = 0.12 + 0.08 * (k % 3)
		lo = 600 + 250 * (k % 4)
		place(x, bandpass(noise(syl), lo, lo + 1600) * np.sin(np.pi * t_axis(syl) / syl) ** 2, at)
		at += syl + 0.05 + 0.12 * (k % 2)
		k += 1
	return fade(lowpass(x, 3500), 0.05, 0.3)


# --- Elenco -----------------------------------------------------------------
# --- Vita di tutti i giorni (revisione dopo la 0.6) ---------------------------

def goccia(f0: float, d: float = 0.09) -> np.ndarray:
	"""Un "glu": tono che sale in fretta, come una bolla."""
	return chirp(f0, f0 * 1.9, d) * env_ad(d, 0.004, 28)


def bevi() -> np.ndarray:
	d = 0.75
	x = np.zeros(int(d * SR))
	for at, f in [(0.0, 260), (0.2, 300), (0.4, 250)]:
		place(x, goccia(f, 0.12), at)
	place(x, bandpass(noise(0.14), 1500, 5000) * env_ad(0.14, 0.03, 22) * 0.25, 0.58)  # "ah"
	return fade(x)


def acqua() -> np.ndarray:
	d = 1.1
	t = t_axis(d)
	x = bandpass(noise(d), 900, 6000) * (0.55 + 0.45 * np.sin(2 * np.pi * 7 * t)) * np.sin(np.pi * t / d) * 0.6
	for at in rng.uniform(0.05, 0.9, 7):
		place(x, goccia(float(rng.uniform(500, 1100)), 0.05) * 0.5, float(at))
	return fade(x, 0.02, 0.1)


def pipi() -> np.ndarray:
	"""Pipì all'aperto (scheda 17): uno scroscio sottile che tentenna, con due gocce in coda.
	Ha il suo generatore casuale: aggiungerlo non cambia gli altri suoni."""
	r = np.random.default_rng(17)
	d = 2.4
	t = t_axis(d)
	x = bandpass(r.uniform(-1.0, 1.0, int(d * SR)), 1800, 7000)
	x *= (0.7 + 0.3 * np.sin(2 * np.pi * 5.5 * t + 0.6 * np.sin(2 * np.pi * 0.9 * t))) * np.clip(np.minimum(t / 0.15, (d - t) / 0.5), 0.0, 1.0) * 0.5
	for at, f in [(1.95, 900.0), (2.15, 760.0)]:
		place(x, goccia(f, 0.05) * 0.5, at)
	return fade(x, 0.02, 0.1)


def sciacquone() -> np.ndarray:
	d = 2.2
	t = t_axis(d)
	env = np.clip(t / 0.15, 0, 1) * np.exp(-np.clip(t - 0.9, 0, None) * 2.6)
	x = lowpass(noise(d), 2600) * env
	x += bandpass(noise(d), 300, 900) * env * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * t))
	for at in [1.55, 1.75, 1.9]:
		place(x, goccia(220, 0.11) * 0.5, at)  # il gorgoglio in fondo
	return fade(x, 0.01, 0.15)


def monete() -> np.ndarray:
	d = 0.5
	x = np.zeros(int(d * SR))
	for at, f in [(0.0, 3100), (0.07, 3900), (0.16, 2800), (0.24, 3500)]:
		place(x, tintinnio(f, 0.2) * 0.8, at)
	return fade(x)


def bussa() -> np.ndarray:
	d = 0.75
	x = np.zeros(int(d * SR))
	for k, at in enumerate([0.0, 0.2, 0.4]):
		dd = 0.12
		tt = t_axis(dd)
		hit = (lowpass(noise(dd), 900) + 0.9 * np.sin(2 * np.pi * (170 + 12 * k) * tt)) * env_ad(dd, 0.0005, 45)
		place(x, hit, at)
	return fade(x)


def ui_apri() -> np.ndarray:
	d = 0.16
	x = bandpass(noise(d), 1500, 6000) * env_ad(d, 0.03, 30) * 0.35  # fruscio di carta
	place(x, chirp(520, 780, 0.08) * env_ad(0.08, 0.004, 30) * 0.5, 0.02)
	return fade(x)


def ui_chiudi() -> np.ndarray:
	d = 0.14
	x = bandpass(noise(d), 1200, 5000) * env_ad(d, 0.02, 34) * 0.35
	place(x, chirp(700, 460, 0.08) * env_ad(0.08, 0.004, 30) * 0.5, 0.01)
	return fade(x)


def ui_clic() -> np.ndarray:
	d = 0.06
	tt = t_axis(d)
	return fade(np.sin(2 * np.pi * 880 * tt) * env_ad(d, 0.001, 70) + highpass(noise(d), 3000) * env_ad(d, 0.0005, 160) * 0.4, 0.001, 0.01)


def pagina() -> np.ndarray:
	d = 0.3
	t = t_axis(d)
	sweep = bandpass(noise(d), 2000, 8000) * np.sin(np.pi * t / d) ** 2
	return fade(sweep * (0.6 + 0.4 * np.sin(2 * np.pi * 30 * t)))


def spacca_legna() -> np.ndarray:
	d = 0.4
	x = lowpass(noise(d), 1800) * env_ad(d, 0.0005, 30)
	x += np.sin(2 * np.pi * 140 * t_axis(d)) * env_ad(d, 0.0005, 22) * 0.8
	place(x, bandpass(noise(0.1), 1500, 5000) * env_ad(0.1, 0.001, 45) * 0.7, 0.03)  # il ciocco che si apre
	return fade(x)


def zappa() -> np.ndarray:
	d = 0.3
	x = lowpass(noise(d), 700) * env_ad(d, 0.002, 26)
	place(x, bandpass(noise(0.12), 2000, 6000) * env_ad(0.12, 0.01, 30) * 0.3, 0.05)  # terra che si sbriciola
	return fade(x)


def intaglio() -> np.ndarray:
	d = 0.28
	t = t_axis(d)
	return fade(bandpass(noise(d), 1800, 5500) * np.sin(np.pi * t / d) * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * 45 * t))))


def pentola() -> np.ndarray:
	d = 0.5
	x = np.zeros(int(d * SR))
	place(x, tintinnio(900, 0.3) * 0.6, 0.0)  # il mestolo sul bordo
	place(x, tintinnio(1150, 0.2) * 0.4, 0.16)
	x += bandpass(noise(d), 3000, 8000) * 0.08  # qualcosa che frigge
	return fade(x)


def mungi() -> np.ndarray:
	d = 0.25
	t = t_axis(d)
	x = bandpass(noise(d), 2500, 7000) * np.sin(np.pi * t / d) * 0.6  # lo schizzo
	x += np.sin(2 * np.pi * 420 * t) * env_ad(d, 0.05, 25) * 0.25      # il secchio di latta
	return fade(x)


def russa() -> np.ndarray:
	d = 2.4
	t = t_axis(d)
	x = np.zeros_like(t)
	inn = lowpass(noise(1.0), 500) * (0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 28 * t_axis(1.0)))) * np.sin(np.pi * t_axis(1.0) / 1.0)
	place(x, inn, 0.0)
	place(x, chirp(900, 500, 0.7) * np.sin(np.pi * t_axis(0.7) / 0.7) * 0.18, 1.3)  # il fischio, da fumetto
	return fade(x, 0.05, 0.1)


def carta() -> np.ndarray:
	d = 0.12
	x = bandpass(noise(d), 1500, 6000) * env_ad(d, 0.001, 50)
	x += np.sin(2 * np.pi * 200 * t_axis(d)) * env_ad(d, 0.001, 60) * 0.5
	return fade(x)


def fuoco() -> np.ndarray:
	d = 4.0
	x = lowpass(noise(d), 500) * 0.35
	for at in rng.uniform(0.0, d - 0.1, 38):
		dd = float(rng.uniform(0.01, 0.04))
		place(x, highpass(noise(dd), 1500) * env_ad(dd, 0.0005, 150) * float(rng.uniform(0.3, 1.0)), float(at))
	return make_loop(x, 0.5)


def cinguettio() -> np.ndarray:
	"""Un uccello solo su un albero: una frase breve (gli uccelli stanno sugli alberi, vedi sim/audio/bird_song.gd)."""
	d = 1.6
	x = np.zeros(int(d * SR))
	base = float(rng.uniform(2600, 4300))
	kind = int(rng.integers(0, 3))
	at = 0.02
	if kind == 0:  # serie di cip
		for k in range(int(rng.integers(3, 7))):
			place(x, chirp(base, base * 1.25, 0.06) * 0.5, at + k * 0.1)
	elif kind == 1:  # fischio che scende e risale
		place(x, chirp(base * 1.2, base * 0.8, 0.22) * 0.45, at)
		place(x, chirp(base * 0.85, base * 1.15, 0.18) * 0.4, at + 0.3)
	else:  # trillo
		for k in range(10):
			place(x, chirp(base * 1.1, base * 0.95, 0.035) * 0.4, at + k * 0.045)
	return fade(x)


def frullo() -> np.ndarray:
	"""Uno stormo che si alza da un albero: battiti d'ali fitti che si allontanano, e due cip d'allarme."""
	d = 1.4
	x = np.zeros(int(d * SR))
	for k in range(26):
		at = k * 0.045 + float(rng.uniform(0.0, 0.02))
		dd = 0.05
		gain = (1.0 - at / d) ** 1.5
		place(x, bandpass(noise(dd), 500, 3500) * env_ad(dd, 0.004, 60) * gain, at)
	place(x, chirp(4200, 3600, 0.05) * 0.35, 0.05)
	place(x, chirp(4400, 3800, 0.05) * 0.3, 0.18)
	return fade(x)


def fusa() -> np.ndarray:
	"""Il gatto che fa le fusa: un ronzio basso che va e viene col respiro."""
	d = 1.8
	t = t_axis(d)
	puls = 0.5 + 0.5 * np.sign(np.sin(2 * np.pi * 26 * t))
	breath = 0.6 + 0.4 * np.sin(np.pi * t / (d / 2.0)) ** 2
	x = lowpass(noise(d), 350) * puls * breath
	return fade(x, 0.08, 0.2)


def main() -> None:
	os.makedirs(OUT, exist_ok=True)
	print("Ambiente:")
	save("amb_vento", vento(), 0.7)
	save("amb_fiume", fiume(), 0.7)
	save("amb_uccelli", uccelli(), 0.6)
	save("amb_grilli", grilli(), 0.5)
	print("Passi:")
	for surface in ["erba", "pietra", "legno", "ghiaia"]:
		for k in range(1, 4):
			save(f"passo_{surface}_{k}", passo(surface), 0.35)
	print("Corpo e oggetti:")
	save("salto", salto(), 0.5)
	save("atterraggio", atterraggio(), 0.7)
	save("raccogli", raccogli(), 0.6)
	save("posa", posa(), 0.6)
	save("mangia", mangia(), 0.6)
	save("fendente", fendente(), 0.6)
	save("colpo", colpo(), 0.8)
	save("fischio_proiettile_1", fischio_proiettile(False), 0.7)
	save("fischio_proiettile_2", fischio_proiettile(True), 0.7)
	save("colpo_subito", colpo_subito(), 0.95)
	save("sparo_pistola", sparo(False), 0.95)
	save("sparo_fucile", sparo_doppietta(), 0.97)
	print("Porte:")
	save("porta_apri", porta_apri(), 0.6)
	save("porta_chiudi", porta_chiudi(), 0.8)
	save("porta_bloccata", porta_bloccata(), 0.7)
	save("chiave", chiave(), 0.6)
	save("scasso", scasso(), 0.5)
	print("Paese:")
	save("campana", campana(), 0.9)
	print("Animali:")
	save("cane", cane(), 0.8)
	save("mucca", mucca(), 0.8)
	save("capra", capra(), 0.7)
	save("maiale", maiale(), 0.7)
	save("gatto", gatto(), 0.7)
	save("cinghiale", cinghiale(), 0.8)
	print("Armi:")
	save("sparo_ak47", sparo_raffica(), 0.9)
	save("sparo_fucile_cecchino", sparo_cecchino(), 0.95)
	save("sparo_lanciamissili", sparo_razzo(), 0.9)
	save("esplosione", esplosione(), 0.98)
	save("granata_lancio", granata_lancio(), 0.6)
	save("granata_rimbalzo", tintinnio(1500, 0.18), 0.5)
	save("a_vuoto", a_vuoto(), 0.5)
	save("ricarica", ricarica(), 0.55)
	save("fendente_machete", fendente_lama(2200), 0.6)
	save("fendente_katana", fendente_lama(3100), 0.6)
	save("fendente_spada", fendente_lama(1700), 0.65)
	save("parata", parata(900, 0.45), 0.7)
	save("parata_perfetta", parata(1650, 0.8), 0.8)
	print("Zombie:")
	save("zombie_verso_1", zombie_verso(85, 1.6), 0.75)
	save("zombie_verso_2", zombie_verso(70, 2.0), 0.75)
	save("zombie_morso", zombie_morso(), 0.8)
	save("zombie_morte", zombie_morte(), 0.8)
	print("Ricarica in due tempi:")
	# in fondo: i suoni nuovi usano il generatore casuale dopo tutti gli altri, che restano uguali
	save("ricarica_fuori", ricarica_fuori(), 0.6)
	save("ricarica_dentro", ricarica_dentro(), 0.7)
	print("Vita di tutti i giorni:")
	save("bevi", bevi(), 0.6)
	save("acqua", acqua(), 0.55)
	save("sciacquone", sciacquone(), 0.7)
	save("monete", monete(), 0.5)
	save("bussa", bussa(), 0.85)
	save("ui_apri", ui_apri(), 0.4)
	save("ui_chiudi", ui_chiudi(), 0.4)
	save("ui_clic", ui_clic(), 0.35)
	save("pagina", pagina(), 0.4)
	save("spacca_legna_1", spacca_legna(), 0.85)
	save("spacca_legna_2", spacca_legna(), 0.8)
	save("zappa_1", zappa(), 0.6)
	save("zappa_2", zappa(), 0.6)
	save("intaglio_1", intaglio(), 0.4)
	save("intaglio_2", intaglio(), 0.4)
	save("pentola", pentola(), 0.45)
	save("mungi", mungi(), 0.45)
	save("russa", russa(), 0.5)
	save("carta", carta(), 0.4)
	save("fuoco", fuoco(), 0.5)
	print("Il Lungo:")
	save("lungo_ramo", lungo_ramo(), 0.7)
	save("lungo_respiro", lungo_respiro(), 0.6)
	save("lungo_stridio", lungo_stridio(), 0.9)
	save("lungo_sussurro", lungo_sussurro(), 0.5)
	print("Uccelli sugli alberi e bestie da accarezzare:")
	for k in range(1, 5):
		save(f"cinguettio_{k}", cinguettio(), 0.55)
	save("frullo", frullo(), 0.6)
	save("fusa", fusa(), 0.5)
	print("Ordinanze:")
	save("pipi", pipi(), 0.4)


if __name__ == "__main__":
	main()

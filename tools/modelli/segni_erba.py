"""Disegna world/nature/segni_erba.png: gruppetti di tre o quattro fili d'erba dipinti, visti
dall'alto, da stendere sul terreno dei prati (world/nature/terreno_cartoon.gdshader).

Rosso = tono (sotto 128 più scuro del prato, sopra più chiaro), alfa = dove c'è il segno.
L'immagine si ripete senza bordi. Uso: python3 tools/modelli/segni_erba.py (serve Pillow)
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / "world/nature/segni_erba.png"
SIZE = 1024
BIG = SIZE * 2  # si disegna al doppio e si rimpicciolisce: bordi morbidi
TUFTS = 230


def blade(draw, x, y, angle, length, width, color):
    """Un filo curvo a fuso, ripetuto oltre i bordi così l'immagine si affianca a se stessa."""
    for ox in (-BIG, 0, BIG):
        for oy in (-BIG, 0, BIG):
            if not (-length < x + ox < BIG + length and -length < y + oy < BIG + length):
                continue
            left, right = [], []
            for i in range(9):
                t = i / 8
                px = x + ox + math.cos(angle + t * 0.35) * length * t
                py = y + oy + math.sin(angle + t * 0.35) * length * t
                w = width * math.sin(math.pi * (t * 0.86 + 0.1))
                left.append((px - math.sin(angle) * w, py + math.cos(angle) * w))
                right.append((px + math.sin(angle) * w, py - math.cos(angle) * w))
            draw.polygon(left + right[::-1], fill=color)


def main():
    rng = random.Random(3)
    img = Image.new("RGBA", (BIG, BIG), (128, 128, 128, 0))
    draw = ImageDraw.Draw(img)
    for _ in range(TUFTS):
        x, y = rng.random() * BIG, rng.random() * BIG
        turn = rng.random() * math.tau
        dark = rng.random() < 0.5
        for k in range(rng.choice([3, 3, 4])):
            tone = rng.randint(20, 90) if dark else rng.randint(165, 250)
            blade(draw, x, y, turn + (k - 1.5) * 0.42, rng.uniform(80, 135), rng.uniform(7, 11), (tone, tone, tone, 255))
    img.resize((SIZE, SIZE), Image.LANCZOS).save(OUT, optimize=True)


if __name__ == "__main__":
    main()

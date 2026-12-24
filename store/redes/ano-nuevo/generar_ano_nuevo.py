"""Felicitación de Año Nuevo para Facebook e Instagram.

Uso: python3 store/redes/ano-nuevo/generar_ano_nuevo.py
Deja en store/redes/ano-nuevo/ felicitacion.png (1080x1350, 4:5).
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parent
sys.path.insert(0, str(RAIZ.parent / "navidad"))
import generar_navidad as n  # noqa: E402

ANO = "2027"
E, W, H = n.E, n.W, n.H
ORO, ROSA, CELESTE, VERDE = (255, 206, 84), (255, 122, 134), (130, 208, 255), (120, 226, 170)


def fuego(capa, azar, x, y, radio, color, rayos=22):
    """Un fuego artificial: rayos que se abren y caen un poco, con chispas."""
    d = ImageDraw.Draw(capa)
    x, y, radio = x * E, y * E, radio * E
    for i in range(rayos):
        ang = 2 * math.pi * i / rayos + azar.uniform(-0.05, 0.05)
        largo = radio * azar.uniform(0.82, 1.0)
        pasos = 26
        for k in range(6, pasos + 1):
            t = k / pasos
            px = x + math.cos(ang) * largo * t
            py = y + math.sin(ang) * largo * t + radio * 0.16 * t * t
            r = (1.0 + 2.2 * t) * E
            d.ellipse((px - r, py - r, px + r, py + r), fill=color + (round(40 + 215 * t),))
        r = 4.6 * E
        d.ellipse((px - r, py - r, px + r, py + r), fill=(255, 255, 255, 255))
        if i % 2 == 0:
            q = radio * 0.42
            px, py, r = x + math.cos(ang + 0.14) * q, y + math.sin(ang + 0.14) * q, 2.6 * E
            d.ellipse((px - r, py - r, px + r, py + r), fill=color + (230,))


def felicitacion():
    azar = random.Random(27)
    lienzo = n.cielo()
    n.estrellas(lienzo, azar)
    fuegos = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for datos in ((155, 555, 122, ORO), (940, 550, 118, ROSA), (125, 835, 98, CELESTE),
                  (960, 835, 98, ORO), (115, 95, 85, ROSA), (965, 100, 90, VERDE),
                  (540, 85, 70, CELESTE)):
        fuego(fuegos, azar, *datos)
    lienzo.alpha_composite(fuegos.filter(ImageFilter.GaussianBlur(11 * E)))
    lienzo.alpha_composite(fuegos)
    n.teide(lienzo)
    s = n.surtidor(430 * E, pantalla=ANO)
    x, y = (W - s.width) // 2, 345 * E
    lienzo.alpha_composite(n.g.sombra(s, 10 * E, 14 * E, 70), (x - 28 * E, y - 28 * E))
    lienzo.alpha_composite(s, (x, y))
    d = ImageDraw.Draw(lienzo)
    n.centrado(d, 188, f"¡Feliz {ANO}!", n.g.fuente(132 * E, "Bold"), n.BLANCO)
    n.centrado(d, 346, "Que el año venga con el depósito lleno", n.g.fuente(42 * E, "Medium"), (214, 232, 252))
    n.centrado(d, 1236, "GasoCan · Gasolineras de Canarias", n.g.fuente(34 * E, "Medium"), n.BLANCO)
    return lienzo.convert("RGB").resize((W // E, H // E), Image.LANCZOS)


if __name__ == "__main__":
    felicitacion().save(RAIZ / "felicitacion.png", optimize=True)
    print(RAIZ / "felicitacion.png")

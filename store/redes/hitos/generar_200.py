"""Imágenes del hito «200 descargas» (diciembre de 2026).

Uso: python3 store/redes/hitos/generar_200.py
Genera, en store/redes/hitos/:
  - 200-descargas.png  (1080x1350, 4:5: LinkedIn e Instagram)
  - 200-descargas-historia.png (1080x1920, historia de Instagram)
Datos: 164 en Google Play + 54 en App Store a 4/12/2026; 124 en el último mes.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI.parents[1]))
from generar_capturas import fondo, fuente, movil, sombra  # noqa: E402

BLANCO = (255, 255, 255)
CELESTE = (220, 236, 255)
AZUL = (4, 70, 150)
PANTALLA = AQUI.parent / "linkedin" / "pantallas" / "01-lista.png"


def centrado(d, W, y, texto, f, color):
    d.text(((W - d.textlength(texto, font=f)) / 2, y), texto, font=f, fill=color)


def pastilla(lienzo, W, y, texto, tam=32):
    f = fuente(tam, "Semibold")
    d = ImageDraw.Draw(lienzo)
    tw = d.textlength(texto, font=f)
    alto = round(tam * 1.75)
    caja = (round((W - tw) / 2 - 28), y, round((W + tw) / 2 + 28), y + alto)
    d.rounded_rectangle(caja, alto // 2, fill=BLANCO)
    d.text(((W - tw) / 2, y + (alto - tam) / 2 - 4), texto, font=f, fill=AZUL)


def generar(W, H, nombre, y0, ancho_tel, margen_inferior=0):
    lienzo = fondo(W, H)
    d = ImageDraw.Draw(lienzo)

    centrado(d, W, y0, "GasoCan ya supera las", fuente(52, "Medium"), CELESTE)
    centrado(d, W, y0 + 60, "200", fuente(250), BLANCO)
    centrado(d, W, y0 + 330, "descargas", fuente(76), BLANCO)
    pastilla(lienzo, W, y0 + 450, "Más de la mitad, este último mes")
    centrado(d, W, y0 + 530, "Gracias por usarla para decidir dónde repostar",
             fuente(32, "Medium"), CELESTE)

    tel = movil(Image.open(PANTALLA), ancho_tel)
    x, y = (W - tel.width) // 2, y0 + 610
    lienzo.alpha_composite(sombra(tel, 20, 30), (x - 60, y - 60))
    lienzo.alpha_composite(tel, (x, y))

    # Franja inferior opaca, encima del móvil (que se corta a propósito). En la
    # historia sube por encima de la barra de respuesta de Instagram.
    franja = 120 + margen_inferior
    lienzo.alpha_composite(Image.new("RGBA", (W, franja), (3, 36, 84, 255)), (0, H - franja))
    d = ImageDraw.Draw(lienzo)
    centrado(d, W, H - franja + 38, "Gratis y sin anuncios · Android e iPhone", fuente(36, "Semibold"), BLANCO)

    salida = AQUI / nombre
    lienzo.convert("RGB").save(salida, optimize=True)
    print(salida)


if __name__ == "__main__":
    generar(1080, 1350, "200-descargas.png", 60, 400)
    generar(1080, 1920, "200-descargas-historia.png", 220, 520, margen_inferior=200)

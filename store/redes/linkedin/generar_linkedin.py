"""Imagen para LinkedIn: «¿Dónde me compensa repostar hoy?».

Uso: python3 store/redes/linkedin/generar_linkedin.py
Lee las pantallas del simulador de store/redes/linkedin/pantallas/ y
genera store/redes/linkedin/compensa-desviarse.png (1080x1350, 4:5).
Reutiliza el fondo y el marco de móvil de store/generar_capturas.py.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI.parents[1]))
from generar_capturas import fondo, fuente, movil, sombra  # noqa: E402

W, H = 1080, 1350
BLANCO = (255, 255, 255)
CELESTE = (220, 236, 255)


def centrado(d, y, texto, f, color):
    d.text(((W - d.textlength(texto, font=f)) / 2, y), texto, font=f, fill=color)


def etiqueta(lienzo, texto, x, y):
    """Pastilla blanca con texto azul, centrada en x."""
    f = fuente(30, "Semibold")
    d = ImageDraw.Draw(lienzo)
    tw = d.textlength(texto, font=f)
    pad_x, alto = 24, 52
    caja = (round(x - tw / 2 - pad_x), y, round(x + tw / 2 + pad_x), y + alto)
    d.rounded_rectangle(caja, alto // 2, fill=BLANCO)
    d.text((x - tw / 2, y + (alto - f.size) / 2 - 3), texto, font=f, fill=(4, 70, 150))


def main():
    lienzo = fondo(W, H)
    d = ImageDraw.Draw(lienzo)

    centrado(d, 70, "¿Dónde me compensa", fuente(76), BLANCO)
    centrado(d, 158, "repostar hoy?", fuente(76), BLANCO)
    centrado(d, 262, "Precio, distancia y lo que pagas por 40 L, de un vistazo", fuente(32, "Medium"), CELESTE)

    ancho_tel = 430
    lista = movil(Image.open(AQUI / "pantallas" / "01-lista.png"), ancho_tel)
    ficha = movil(Image.open(AQUI / "pantallas" / "02-detalle.png"), ancho_tel)

    hueco = 56
    x1 = (W - 2 * lista.width - hueco) // 2
    x2 = x1 + lista.width + hueco
    y_etiquetas = 345
    y_tel = y_etiquetas + 80

    etiqueta(lienzo, "1 · Compara", x1 + lista.width / 2, y_etiquetas)
    etiqueta(lienzo, "2 · Decide", x2 + ficha.width / 2, y_etiquetas)

    for tel, x in ((lista, x1), (ficha, x2)):
        lienzo.alpha_composite(sombra(tel, 20, 30), (x - 60, y_tel - 60))
        lienzo.alpha_composite(tel, (x, y_tel))

    # Los móviles se cortan por abajo a propósito: lo importante está arriba.
    salida = AQUI / "compensa-desviarse.png"
    lienzo.convert("RGB").save(salida, optimize=True)
    print(salida)


if __name__ == "__main__":
    main()

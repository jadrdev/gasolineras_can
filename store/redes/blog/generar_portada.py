"""Portada del artículo del blog (Ghost) y de su vista previa al compartirlo.

Uso: python3 store/redes/blog/generar_portada.py
Genera store/redes/blog/portada-compensa-desviarse.png (1600x840, ~1,91:1,
la proporción de las vistas previas de LinkedIn, X y WhatsApp).
Usa las mismas pantallas que la imagen de LinkedIn.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI.parents[1]))
from generar_capturas import fondo, fuente, movil, sombra  # noqa: E402

W, H = 1600, 840
PANTALLAS = AQUI.parent / "linkedin" / "pantallas"


def main():
    lienzo = fondo(W, H)
    d = ImageDraw.Draw(lienzo)

    x = 110
    f_tit = fuente(84)
    for i, linea in enumerate(["¿Te compensa", "desviarte para", "repostar?"]):
        d.text((x, 190 + i * 96), linea, font=f_tit, fill=(255, 255, 255))
    d.text((x, 512), "Un ejemplo real en La Laguna:", font=fuente(36, "Medium"), fill=(220, 236, 255))
    d.text((x, 560), "4,64 € de diferencia por 40 litros", font=fuente(36, "Bold"), fill=(255, 255, 255))

    ancho = 360
    lista = movil(Image.open(PANTALLAS / "01-lista.png"), ancho)
    ficha = movil(Image.open(PANTALLAS / "02-detalle.png"), ancho)
    # Dos móviles a la derecha, el segundo algo más bajo; se cortan por abajo.
    for tel, (tx, ty) in ((lista, (870, 90)), (ficha, (1180, 150))):
        lienzo.alpha_composite(sombra(tel, 18, 28), (tx - 56, ty - 56))
        lienzo.alpha_composite(tel, (tx, ty))

    salida = AQUI / "portada-compensa-desviarse.png"
    lienzo.convert("RGB").save(salida, optimize=True)
    print(salida)


if __name__ == "__main__":
    main()

"""Felicitación de Navidad para Facebook e Instagram.

Uso: python3 store/redes/navidad/generar_navidad.py
Deja en store/redes/navidad/ felicitacion.png (1080x1350, 4:5).
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter

RAIZ = Path(__file__).resolve().parent
sys.path.insert(0, str(RAIZ.parent.parent))
import generar_capturas as g  # noqa: E402

E = 2  # se dibuja al doble y se reduce, para bordes suaves
W, H = 1080 * E, 1350 * E
BLANCO = (255, 255, 255)
ROJO, ROJO_OSCURO = (214, 40, 48), (168, 24, 36)


def curva(p0, p1, p2, p3, n=40):
    for i in range(n + 1):
        t = i / n
        yield tuple((1 - t) ** 3 * a + 3 * (1 - t) ** 2 * t * b + 3 * (1 - t) * t * t * c + t ** 3 * e
                    for a, b, c, e in zip(p0, p1, p2, p3))


def sobre_texto(x, y):
    """Zonas de los textos, para que no caigan copos encima."""
    x, y = x / E, y / E
    return (130 < x < 950 and 165 < y < 375) or (250 < x < 830 and 1220 < y < 1290)


def cielo():
    arriba, abajo = (4, 30, 84), (8, 110, 214)
    tira = Image.new("RGB", (1, H))
    for y in range(H):
        t = y / H
        tira.putpixel((0, y), tuple(round(a + (b - a) * t) for a, b in zip(arriba, abajo)))
    return tira.resize((W, H)).convert("RGBA")


def estrellas(lienzo, azar):
    capa = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(capa)
    for _ in range(150):
        x, y, r = azar.uniform(0, W), azar.uniform(0, H * 0.72), azar.uniform(1.5, 4.5) * E / 2
        if sobre_texto(x, y):
            continue
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, azar.randint(70, 210)))
    lienzo.alpha_composite(capa)


def teide(lienzo):
    d = ImageDraw.Draw(lienzo)
    base, cima = H, H * 0.735
    monte = [(-10, H * 0.93), *curva((-10, H * 0.93), (W * 0.22, H * 0.90), (W * 0.36, H * 0.80), (W * 0.455, cima)),
             (W * 0.50, cima - 8 * E), (W * 0.545, cima),
             *curva((W * 0.545, cima), (W * 0.64, H * 0.80), (W * 0.78, H * 0.90), (W + 10, H * 0.93)),
             (W + 10, base), (-10, base)]
    d.polygon(monte, fill=(6, 46, 112))
    # Nieve de la cumbre: la silueta recortada con un borde irregular.
    mascara = Image.new("L", (W, H), 0)
    ImageDraw.Draw(mascara).polygon(monte, fill=255)
    borde = [(W * 0.2, 0), (W * 0.8, 0)]
    xs = [0.80, 0.70, 0.665, 0.625, 0.59, 0.555, 0.52, 0.485, 0.45, 0.41, 0.375, 0.335, 0.30, 0.20]
    ys = [0.80, 0.815, 0.838, 0.806, 0.852, 0.812, 0.862, 0.815, 0.85, 0.808, 0.84, 0.81, 0.80, 0.80]
    borde += [(W * x, H * y) for x, y in zip(xs, ys)]
    nieve = Image.new("L", (W, H), 0)
    ImageDraw.Draw(nieve).polygon(borde, fill=235)
    lienzo.paste((236, 244, 255, 255), (0, 0),
                 Image.composite(nieve, Image.new("L", (W, H), 0), mascara))


def luces(lienzo):
    colores = [(255, 206, 84), (240, 72, 72), (76, 209, 142), (120, 200, 255)]
    halo = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dh, d, k = ImageDraw.Draw(halo), ImageDraw.Draw(lienzo), 0
    puntos = []
    for i in range(3):
        x0, x1 = W * i / 3, W * (i + 1) / 3
        tramo = [(x0 + (x1 - x0) * t / 60, 26 * E + 74 * E * 4 * (t / 60) * (1 - t / 60)) for t in range(61)]
        d.line(tramo, fill=(3, 20, 58), width=3 * E, joint="curve")
        puntos += tramo[6::12]
    for x, y in puntos:
        c, k = colores[k % 4], k + 1
        dh.ellipse((x - 34 * E, y - 16 * E, x + 34 * E, y + 52 * E), fill=c + (120,))
        d.rectangle((x - 6 * E, y - 2 * E, x + 6 * E, y + 9 * E), fill=(3, 20, 58))
    lienzo.alpha_composite(halo.filter(ImageFilter.GaussianBlur(14 * E)))
    for i, (x, y) in enumerate(puntos):
        d.ellipse((x - 11 * E, y + 6 * E, x + 11 * E, y + 36 * E), fill=colores[i % 4])
        d.ellipse((x - 5 * E, y + 12 * E, x - 1 * E, y + 20 * E), fill=(255, 255, 255))


def surtidor(alto, pantalla=None):
    """El surtidor del icono de la app, recortado, con gorro de Papá Noel.

    Con «pantalla» lleva ese texto iluminado en la ventanilla y va sin gorro.
    """
    icono = Image.open(g.ICONO).convert("RGB")
    lado = icono.width
    k = alto / (691 / 1254 * lado)
    margen = round(230 * k * lado / 1254)
    u = k * lado / 1254  # píxeles por unidad del icono (1254)
    x0, y0, x1, y1 = (round(v * lado / 1254) for v in (240, 276, 1034, 980))
    # El fondo es azul (rojo casi 0) y el dibujo blanco: el canal rojo es la máscara.
    alfa = icono.crop((x0, y0, x1, y1)).split()[0].point(lambda v: max(0, min(255, round((v - 30) * 1.25))))
    alfa = alfa.resize((round(alfa.width * k), round(alfa.height * k)), Image.LANCZOS)
    img = Image.new("RGBA", (alfa.width, alfa.height + margen), (0, 0, 0, 0))
    img.paste(BLANCO + (255,), (0, margen), alfa)

    def p(x, y):
        return (x - 240) * u, (y - 276) * u + margen

    if pantalla:
        d = ImageDraw.Draw(img)
        d.rounded_rectangle((*p(380, 345), *p(742, 545)), 44 * u, fill=(3, 20, 58))
        img.paste(BLANCO + (255,), (0, margen), alfa)
        f = g.fuente(round(130 * u), "Bold")
        x, y = p(561, 445)
        brillo = Image.new("RGBA", img.size, (0, 0, 0, 0))
        ImageDraw.Draw(brillo).text((x, y), pantalla, font=f, fill=(255, 190, 60, 200), anchor="mm")
        img.alpha_composite(brillo.filter(ImageFilter.GaussianBlur(9 * u)))
        ImageDraw.Draw(img).text((x, y), pantalla, font=f, fill=(255, 216, 110), anchor="mm")
        return img

    d = ImageDraw.Draw(img)
    gorro = [p(322, 300), *curva(p(322, 300), p(350, 170), p(470, 70), p(610, 78)),
             *curva(p(610, 78), p(740, 84), p(850, 150), p(872, 262)),
             *curva(p(872, 262), p(820, 200), p(770, 190), p(735, 205)),
             *curva(p(735, 205), p(775, 235), p(790, 265), p(798, 300))]
    d.polygon(gorro, fill=ROJO)
    d.line(list(curva(p(735, 205), p(700, 170), p(660, 155), p(620, 152))), fill=ROJO_OSCURO, width=round(9 * u))
    sombra = Image.new("RGBA", img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sombra).rounded_rectangle((*p(296, 280), *p(824, 366)), 40 * u, fill=(10, 50, 110, 120))
    img.alpha_composite(sombra.filter(ImageFilter.GaussianBlur(9 * u)))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((*p(294, 262), *p(826, 344)), 41 * u, fill=(246, 249, 255))
    d.ellipse((*p(832, 236), *p(916, 320)), fill=(246, 249, 255))
    return img


def nieve(lienzo, azar):
    capa = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(capa)
    for _ in range(70):
        x, y, r = azar.uniform(0, W), azar.uniform(H * 0.1, H), azar.uniform(3, 8) * E
        if sobre_texto(x, y):
            continue
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 255, 255, azar.randint(50, 130)))
    lienzo.alpha_composite(capa.filter(ImageFilter.GaussianBlur(1.5 * E)))


def centrado(d, y, texto, f, color):
    d.text(((W - d.textlength(texto, font=f)) / 2, y * E), texto, font=f, fill=color)


def felicitacion():
    azar = random.Random(24)
    lienzo = cielo()
    estrellas(lienzo, azar)
    teide(lienzo)
    nieve(lienzo, azar)
    luces(lienzo)
    s = surtidor(400 * E)
    # Se centra el cuerpo con la manguera; el gorro sobresale por arriba.
    lienzo.alpha_composite(g.sombra(s, 10 * E, 14 * E, 70), ((W - s.width) // 2 - 28 * E, 380 * E - 28 * E))
    lienzo.alpha_composite(s, ((W - s.width) // 2, 380 * E))
    d = ImageDraw.Draw(lienzo)
    centrado(d, 168, "¡Feliz Navidad!", g.fuente(118 * E, "Bold"), BLANCO)
    centrado(d, 312, "y buen viaje a casa", g.fuente(46 * E, "Medium"), (214, 232, 252))
    centrado(d, 1236, "GasoCan · Gasolineras de Canarias", g.fuente(34 * E, "Medium"), BLANCO)
    return lienzo.convert("RGB").resize((W // E, H // E), Image.LANCZOS)


if __name__ == "__main__":
    felicitacion().save(RAIZ / "felicitacion.png", optimize=True)
    print(RAIZ / "felicitacion.png")

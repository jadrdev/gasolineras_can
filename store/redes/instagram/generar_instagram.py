"""Carruseles, historias y portadas de destacados para Instagram.

Uso: python3 store/redes/instagram/generar_instagram.py
Reutiliza el fondo, la letra y el marco de móvil de store/generar_capturas.py
y las pantallas reales de store/pantallas/. Deja en store/redes/instagram/:
  como-funciona/01..08.png   carrusel 1080x1350 (fijado 2)
  sin-anuncios/01..07.png    carrusel 1080x1350 (fijado 3)
  historias/*.png            1080x1920, una por destacado
  destacados/*.png           1080x1920, portadas de los destacados
Los textos (y los del pie de cada publicación) están en textos.md.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

RAIZ = Path(__file__).resolve().parent
STORE = RAIZ.parents[1]
sys.path.insert(0, str(STORE))
import generar_capturas as g  # noqa: E402

PANTALLAS = STORE / "pantallas"
USUARIO = "@gasolinerascanarias"
BLANCO = (255, 255, 255)
SUAVE = (214, 232, 252)
VERDE = (52, 199, 120)
W, H = 1080, 1350
MARGEN = 120  # fuera de esto lo puede recortar la cuadrícula


def texto_centrado(d, y, texto, f, color, ancho=W - MARGEN * 2, interlinea=1.15, w=W):
    for linea in g.envolver(texto, f, ancho, d):
        d.text(((w - d.textlength(linea, font=f)) / 2, y), linea, font=f, fill=color)
        y += round(f.size * interlinea)
    return y


def pie(d, n, total, w=W, h=H):
    f = g.fuente(32, "Medium")
    # Con pastilla oscura: encima del móvil blanco también se lee.
    ancho = d.textlength(USUARIO, font=f)
    d.rounded_rectangle((50, h - 70 - 46, 90 + ancho, h - 70 + 12), 29, fill=g.AZUL_OSCURO)
    d.text((70, h - 70 - 36), USUARIO, font=f, fill=BLANCO)
    if n:
        marca = f"{n}/{total}"
        d.text((w - 70 - d.textlength(marca, font=f), 60), marca, font=f, fill=SUAVE)


def emoji(caracter, tam=160):
    """Emoji en color (Apple Color Emoji solo trae algunos tamaños: 160 vale)."""
    f = ImageFont.truetype(g.EMOJI, 160)
    capa = Image.new("RGBA", (200, 200), (0, 0, 0, 0))
    ImageDraw.Draw(capa).text((20, 20), caracter, font=f, embedded_color=True)
    capa = capa.crop(capa.getbbox())
    if tam != capa.width:
        capa = capa.resize((tam, round(capa.height * tam / capa.width)), Image.LANCZOS)
    return capa


def con_movil(titulo, cuerpo, pantalla, n, total, w=W, h=H, ancho_movil=560, y0=150):
    lienzo = g.fondo(w, h)
    d = ImageDraw.Draw(lienzo)
    y = texto_centrado(d, y0, titulo, g.fuente(76, "Bold"), BLANCO, w=w, ancho=w - MARGEN * 2)
    y = texto_centrado(d, y + 18, cuerpo, g.fuente(38, "Medium"), SUAVE, w=w, ancho=w - MARGEN * 2, interlinea=1.3)
    tel = g.movil(Image.open(PANTALLAS / pantalla), ancho_movil)
    tx, ty = (w - tel.width) // 2, y + 50
    lienzo.alpha_composite(g.sombra(tel, 20, 30), (tx - 60, ty - 60))
    lienzo.alpha_composite(tel, (tx, ty))  # lo que sobra por abajo se corta
    pie(ImageDraw.Draw(lienzo), n, total, w, h)
    return lienzo.convert("RGB")


def solo_texto(grande, cuerpo, n, total, sub=None, w=W, h=H):
    lienzo = g.fondo(w, h)
    d = ImageDraw.Draw(lienzo)
    f_g = g.fuente(104, "Bold")
    f_c = g.fuente(44, "Medium")
    alto = len(g.envolver(grande, f_g, w - MARGEN * 2, d)) * f_g.size * 1.1 + 40
    alto += len(g.envolver(cuerpo, f_c, w - MARGEN * 2, d)) * f_c.size * 1.35
    y = (h - alto) / 2 - 40
    y = texto_centrado(d, y, grande, f_g, BLANCO, w=w, interlinea=1.1)
    y = texto_centrado(d, y + 40, cuerpo, f_c, SUAVE, w=w, interlinea=1.35)
    if sub:
        texto_centrado(d, y + 50, sub, g.fuente(40, "Bold"), BLANCO, w=w)
    pie(d, n, total, w, h)
    return lienzo.convert("RGB")


def lista(titulo, puntos, cierre, n, total):
    lienzo = g.fondo(W, H)
    d = ImageDraw.Draw(lienzo)
    y = texto_centrado(d, 190, titulo, g.fuente(76, "Bold"), BLANCO)
    y += 60
    f = g.fuente(46, "Bold")
    for i, p in enumerate(puntos, 1):
        d.rounded_rectangle((MARGEN - 20, y, W - MARGEN + 20, y + 120), 30, fill=BLANCO)
        d.ellipse((MARGEN + 10, y + 25, MARGEN + 80, y + 95), fill=g.AZUL)
        num = str(i)
        fn = g.fuente(42, "Bold")
        d.text((MARGEN + 45 - d.textlength(num, font=fn) / 2, y + 34), num, font=fn, fill=BLANCO)
        d.text((MARGEN + 110, y + 35), p, font=f, fill=g.AZUL_OSCURO)
        y += 150
    texto_centrado(d, y + 30, cierre, g.fuente(44, "Bold"), BLANCO)
    pie(d, n, total)
    return lienzo.convert("RGB")


def guardar(img, carpeta, nombre):
    carpeta.mkdir(parents=True, exist_ok=True)
    img.save(carpeta / nombre, optimize=True)


def como_funciona():
    c, t = RAIZ / "como-funciona", 8
    guardar(con_movil("Gasolina más barata en 3 toques", "Así funciona GasoCan", "01-lista.png", 0, t,
                      ancho_movil=600, y0=170), c, "01.png")
    guardar(solo_texto("20 céntimos por litro",
                       "Esa diferencia hubo en el diésel en Tenerife el 19 de noviembre, en la misma isla y el mismo día.",
                       2, t, sub="Unos 10 € por depósito."), c, "02.png")
    guardar(con_movil("1. Ordena por precio",
                      "De la más barata a la más cara, con los precios oficiales del Ministerio.",
                      "01-lista.png", 3, t), c, "03.png")
    guardar(con_movil("2. Míralas en el mapa",
                      "Todas las de tu zona con su precio. Toca una y te lleva hasta allí.",
                      "03-mapa.png", 4, t), c, "04.png")
    guardar(con_movil("3. Calcula tu ahorro",
                      "Pon los litros y te dice cuánto pagas y cuánto ahorras frente a la más cara cerca.",
                      "02-detalle.png", 5, t), c, "05.png")
    guardar(con_movil("¿Coche eléctrico?",
                      "Toca el rayo: puntos de carga, su precio y si están libres.",
                      "05-electricos.png", 6, t), c, "06.png")
    guardar(lista("En resumen", ["Ordena por precio", "Míralas en el mapa", "Calcula tu ahorro",
                                 "El rayo, para eléctricos"],
                  "Gratis y sin anuncios", 7, t), c, "07.png")
    guardar(solo_texto("Guárdalo para cuando vayas a repostar",
                       "GasoCan está en iPhone y Android.", 8, t, sub="Enlace en el perfil"), c, "08.png")


def sin_anuncios():
    c, t = RAIZ / "sin-anuncios", 7
    lienzo = g.fondo(W, H)
    d = ImageDraw.Draw(lienzo)
    icono = Image.open(g.ICONO).convert("RGBA").resize((300, 300), Image.LANCZOS)
    icono = g.esquinas(icono, 66)
    lienzo.alpha_composite(g.sombra(icono, 14, 24), ((W - 300) // 2 - 48, 260 - 48))
    lienzo.alpha_composite(icono, ((W - 300) // 2, 260))
    d = ImageDraw.Draw(lienzo)
    y = texto_centrado(d, 640, "Por qué GasoCan no tiene anuncios", g.fuente(96, "Bold"), BLANCO, interlinea=1.1)
    texto_centrado(d, y + 30, "Desliza", g.fuente(40, "Medium"), SUAVE)
    pie(d, 0, t)
    guardar(lienzo.convert("RGB"), c, "01.png")
    guardar(solo_texto("Buscar gasolina no debería costarte",
                       "ni tiempo, ni anuncios, ni tus datos.", 2, t), c, "02.png")
    guardar(solo_texto("Sin anuncios",
                       "Ni banners ni vídeos que saltan. Abres, miras el precio y vas.", 3, t), c, "03.png")
    guardar(solo_texto("Sin registrarte",
                       "Para buscar no hace falta cuenta. Solo la usas si quieres guardar tus favoritas.",
                       4, t), c, "04.png")
    guardar(solo_texto("Datos oficiales",
                       "Precios del Ministerio, actualizados cada día. Puntos de carga de Red Eléctrica, cada 15 minutos.",
                       5, t), c, "05.png")
    guardar(solo_texto("Hecha en Canarias",
                       "La hace JadrDev, un desarrollador canario. Si te ahorra dinero, puedes invitarle a un café desde la app.",
                       6, t, sub="Es voluntario."), c, "06.png")
    guardar(solo_texto("Pásasela a quien siempre reposta en el mismo sitio",
                       "GasoCan es gratis en iPhone y Android.", 7, t, sub="Enlace en el perfil"), c, "07.png")


def historias():
    c, w, h = RAIZ / "historias", 1080, 1920
    guardar(con_movil("¿Dónde está la más barata hoy?", "Toda Canarias, con precios oficiales.",
                      "01-lista.png", 0, 0, w, h, ancho_movil=700, y0=260), c, "precios.png")
    guardar(con_movil("Abre, ordena y ve", "Y te dice cuánto ahorras en tu depósito.",
                      "02-detalle.png", 0, 0, w, h, ancho_movil=700, y0=260), c, "como-va.png")
    guardar(con_movil("¿El cargador está libre?", "Míralo antes de ir. Datos de Red Eléctrica.",
                      "05-electricos.png", 0, 0, w, h, ancho_movil=700, y0=260), c, "electricos.png")
    lienzo = g.fondo(w, h)
    icono = g.esquinas(Image.open(g.ICONO).convert("RGBA").resize((360, 360), Image.LANCZOS), 80)
    lienzo.alpha_composite(g.sombra(icono, 16, 28), ((w - 360) // 2 - 56, 520 - 56))
    lienzo.alpha_composite(icono, ((w - 360) // 2, 520))
    d = ImageDraw.Draw(lienzo)
    y = texto_centrado(d, 980, "Hecha en Canarias", g.fuente(96, "Bold"), BLANCO, w=w, ancho=w - 2 * MARGEN)
    texto_centrado(d, y + 30, "Gratis, sin anuncios y con datos oficiales. La hace JadrDev.",
                   g.fuente(48, "Medium"), SUAVE, w=w, ancho=w - 2 * MARGEN, interlinea=1.3)
    pie(d, 0, 0, w, h)
    guardar(lienzo.convert("RGB"), c, "quien-soy.png")


def destacados():
    """Portadas: Instagram las recorta en un círculo en el centro."""
    c, w, h = RAIZ / "destacados", 1080, 1920
    for nombre, caracter in [("precios", "⛽"), ("como-va", "📱"), ("electricos", "⚡"), ("quien-soy", "👋")]:
        lienzo = Image.new("RGBA", (w, h), g.AZUL + (255,))
        d = ImageDraw.Draw(lienzo)
        d.ellipse((w / 2 - 330, h / 2 - 330, w / 2 + 330, h / 2 + 330), fill=BLANCO)
        e = emoji(caracter, 360)
        lienzo.alpha_composite(e, ((w - e.width) // 2, (h - e.height) // 2))
        guardar(lienzo.convert("RGB"), c, f"{nombre}.png")


def historia_la_ola():
    """Historia del 02/12/2026: mención en la newsletter La Ola (serie 28).

    Solo el titular del artículo, entre comillas y con la fuente. El enlace
    al artículo se pone en Instagram con la pegatina de enlace, en el hueco
    que queda sobre el móvil.
    """
    w, h = 1080, 1920
    lienzo = g.fondo(w, h)
    d = ImageDraw.Draw(lienzo)
    y = texto_centrado(d, 230, "Salimos en La Ola", g.fuente(96, "Bold"), BLANCO, w=w)
    y = texto_centrado(d, y + 10, "la newsletter de marketing y redes desde Canarias",
                       g.fuente(42, "Medium"), SUAVE, w=w, interlinea=1.3)
    # Tarjeta con el titular
    f_cita = g.fuente(56, "Bold")
    lineas = g.envolver("«Gasolineras de Canarias, una app “amiga para tu bolsillo”»", f_cita, w - 2 * 170, d)
    alto = len(lineas) * round(56 * 1.2) + 150
    top = y + 60
    d.rounded_rectangle((110, top, w - 110, top + alto), 40, fill=BLANCO)
    yy = top + 50
    for linea in lineas:
        d.text(((w - d.textlength(linea, font=f_cita)) / 2, yy), linea, font=f_cita, fill=g.AZUL_OSCURO)
        yy += round(56 * 1.2)
    fuente = "La Ola · 17 de noviembre"
    f_f = g.fuente(36, "Medium")
    d.text(((w - d.textlength(fuente, font=f_f)) / 2, yy + 20), fuente, font=f_f, fill=g.AZUL)
    tel = g.movil(Image.open(PANTALLAS / "01-lista.png"), 620)
    tx, ty = (w - tel.width) // 2, top + alto + 230
    lienzo.alpha_composite(g.sombra(tel, 20, 30), (tx - 60, ty - 60))
    lienzo.alpha_composite(tel, (tx, ty))
    texto_centrado(ImageDraw.Draw(lienzo), top + alto + 70, "Gracias, Charlie. Enlace al artículo aquí abajo",
                   g.fuente(40, "Bold"), BLANCO, w=w)
    pie(ImageDraw.Draw(lienzo), 0, 0, w, h)
    guardar(lienzo.convert("RGB"), RAIZ / "historias", "la-ola.png")


if __name__ == "__main__":
    if sys.argv[1:] == ["la-ola"]:
        historia_la_ola()
        raise SystemExit
    como_funciona()
    sin_anuncios()
    historias()
    destacados()
    print(RAIZ)

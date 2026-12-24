"""Publica el post diario en la página de Facebook y en Instagram.

Uso: python3 store/redes/publicar_diario.py CARPETA [--especial] [--prueba]
CARPETA es la que deja generar_diario.py (precios.png y texto.txt).
Lo lanza cada mañana .github/workflows/post-diario.yml.

Necesita la variable META_TOKEN: un token de la API de Meta con
pages_show_list, pages_read_engagement, pages_manage_posts, instagram_basic
e instagram_content_publish. Vale un token de usuario del sistema (Business
Manager, sin caducidad) o uno de la página. La página y la cuenta de
Instagram se sacan del propio token.

--prueba comprueba el token, la página y la cuenta de Instagram sin publicar.
--comprobar solo mira si ya hay post de hoy en Instagram (la tarea lo usa antes
de generar la imagen; escribe publicado=si|no en GITHUB_OUTPUT).
--especial publica un post suelto (una felicitación, un hito): CARPETA tiene un
único .png y texto.txt, que va igual en las dos redes (máximo 5 etiquetas).

Instagram no sube archivos: pide una dirección pública de la imagen. Se usa
la de la foto recién publicada en Facebook.
"""
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
import uuid
from datetime import date
from pathlib import Path

GRAPH = "https://graph.facebook.com/v23.0"
# Instagram admite como mucho 5 etiquetas y en el texto los enlaces no se
# pueden tocar: allí van «Enlace en el perfil» y estas.
ETIQUETAS_IG = "#Canarias #Tenerife #GranCanaria #gasolina #ahorro"


def llamar(metodo, ruta, token, datos=None, archivo=None):
    url = f"{GRAPH}/{ruta}"
    datos = dict(datos or {}, access_token=token)
    if metodo == "GET":
        req = urllib.request.Request(url + "?" + urllib.parse.urlencode(datos))
    elif archivo:
        limite = uuid.uuid4().hex
        cuerpo = b""
        for clave, valor in datos.items():
            cuerpo += (f"--{limite}\r\nContent-Disposition: form-data; name=\"{clave}\"\r\n\r\n"
                       f"{valor}\r\n").encode()
        cuerpo += (f"--{limite}\r\nContent-Disposition: form-data; name=\"source\"; "
                   f"filename=\"{archivo.name}\"\r\nContent-Type: image/png\r\n\r\n").encode()
        cuerpo += archivo.read_bytes() + f"\r\n--{limite}--\r\n".encode()
        req = urllib.request.Request(url, data=cuerpo, method="POST")
        req.add_header("Content-Type", f"multipart/form-data; boundary={limite}")
    else:
        req = urllib.request.Request(url, data=urllib.parse.urlencode(datos).encode(), method="POST")
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return json.load(r)
    except urllib.error.HTTPError as e:
        # El token nunca sale en el error: solo el mensaje de Meta.
        detalle = json.loads(e.read() or b"{}").get("error", {})
        raise SystemExit(f"Meta respondió {e.code} en {ruta.split('?')[0]}: "
                         f"{detalle.get('message', 'sin detalle')}")


def pagina_e_instagram(token):
    """(id de página, token de página, id de Instagram) a partir del token."""
    cuentas = llamar("GET", "me/accounts", token, {"fields": "id,name,access_token"}).get("data", [])
    if cuentas:
        pagina = cuentas[0]
        id_pagina, token_pagina = pagina["id"], pagina["access_token"]
        print(f"Página: {pagina['name']}")
    else:  # ya es un token de página
        yo = llamar("GET", "me", token, {"fields": "id,name"})
        id_pagina, token_pagina = yo["id"], token
        print(f"Página: {yo['name']}")
    ig = llamar("GET", id_pagina, token_pagina,
                {"fields": "instagram_business_account{id,username}"}).get("instagram_business_account")
    if not ig:
        raise SystemExit("La página no tiene una cuenta de Instagram profesional conectada.")
    print(f"Instagram: @{ig['username']}")
    return id_pagina, token_pagina, ig["id"]


def texto_instagram(texto_fb):
    lineas = []
    for linea in texto_fb.splitlines():
        if linea.startswith(("🍎", "🤖", "#")):
            continue
        if linea.startswith("Busca la más barata"):
            linea = "Busca la más barata cerca de ti con GasoCan, gratis y sin anuncios. Enlace en el perfil."
        lineas.append(linea)
    return "\n".join(lineas).strip() + "\n\n" + ETIQUETAS_IG


def ya_publicado_hoy(id_ig, token, frase="más barata hoy"):
    """Por si la tarea se lanza dos veces el mismo día."""
    hoy = date.today().isoformat()
    medios = llamar("GET", f"{id_ig}/media", token, {"fields": "timestamp,caption", "limit": 5})
    return any(m.get("timestamp", "").startswith(hoy) and frase in (m.get("caption") or "")
               for m in medios.get("data", []))


def main():
    carpeta = Path(sys.argv[1])
    prueba = "--prueba" in sys.argv
    especial = "--especial" in sys.argv
    frase = "más barata hoy"
    if especial:
        imagenes = sorted(carpeta.glob("*.png"))
        if len(imagenes) != 1:
            raise SystemExit(f"Se espera un solo .png en {carpeta} y hay {len(imagenes)}.")
        frase = (carpeta / "texto.txt").read_text(encoding="utf-8").strip().splitlines()[0]
    token = os.environ.get("META_TOKEN", "").strip()
    if not token:
        raise SystemExit("Falta META_TOKEN.")
    id_pagina, token_pagina, id_ig = pagina_e_instagram(token)
    if "--comprobar" in sys.argv:
        # Para la tarea de GitHub: decide si hace falta generar la imagen.
        hecho = ya_publicado_hoy(id_ig, token_pagina)
        print("Hoy ya está publicado." if hecho else "Hoy aún no está publicado.")
        salida = os.environ.get("GITHUB_OUTPUT")
        if salida:
            with open(salida, "a") as f:
                f.write(f"publicado={'si' if hecho else 'no'}\n")
        return
    if prueba:
        print("Prueba: todo en orden, no se ha publicado nada.")
        return
    if ya_publicado_hoy(id_ig, token_pagina, frase):
        print("Hoy ya se había publicado en Instagram: no se repite.")
        return

    texto = (carpeta / "texto.txt").read_text(encoding="utf-8")
    imagen = imagenes[0] if especial else carpeta / "precios.png"
    texto_ig = texto.strip() if especial else texto_instagram(texto)

    foto = llamar("POST", f"{id_pagina}/photos", token_pagina, {"message": texto}, archivo=imagen)
    print(f"Facebook: publicado ({foto.get('post_id', foto['id'])})")
    imagenes = llamar("GET", foto["id"], token_pagina, {"fields": "images"})["images"]
    url = max(imagenes, key=lambda i: i["width"])["source"]

    contenedor = llamar("POST", f"{id_ig}/media", token_pagina,
                        {"image_url": url, "caption": texto_ig})["id"]
    for _ in range(30):  # Instagram tarda unos segundos en procesar la imagen
        estado = llamar("GET", contenedor, token_pagina, {"fields": "status_code"}).get("status_code")
        if estado == "FINISHED":
            break
        if estado == "ERROR":
            raise SystemExit("Instagram no pudo procesar la imagen.")
        time.sleep(5)
    publicado = llamar("POST", f"{id_ig}/media_publish", token_pagina, {"creation_id": contenedor})
    print(f"Instagram: publicado ({publicado['id']})")


if __name__ == "__main__":
    main()

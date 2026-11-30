"""Pone voz en off (ElevenLabs) a un reel que solo lleva texto e imagen.

Uso:
  python3 store/redes/reels/poner_voz.py --voces          # lista las voces de la cuenta
  python3 store/redes/reels/poner_voz.py VOICE_ID         # genera el reel con voz

Publicado con Yerom (voz canaria de la biblioteca): nBwP3V9cnubnfoXiV64G.

La clave se lee de ELEVENLABS_API_KEY o de ~/.config/elevenlabs/clave (fuera
del repo; nunca se guarda aquí). Si la voz dura más que el vídeo, se alarga
la última imagen. Deja compensa-desviarse-voz-1080x1920.mp4 y la voz en mp3.
"""
import json
import os
import subprocess
import sys
import urllib.error
import urllib.request
from pathlib import Path

RAIZ = Path(__file__).resolve().parent
VIDEO = RAIZ / "compensa-desviarse-1080x1920.mp4"
SALIDA = RAIZ / "compensa-desviarse-voz-1080x1920.mp4"
VOZ = RAIZ / "compensa-desviarse-voz.mp3"

# Precios del 23/11/2026 en La Laguna: 40 L de gasolina 95 a 1,179 € frente
# a 1,711 € a 16 km = 21,28 € (lo que se ve en el vídeo).
GUION = (
    "¿Te compensa desviarte para echar gasolina? "
    "El veintitrés de noviembre, en La Laguna, llenar cuarenta litros en la más barata "
    "eran veintiún euros menos que en la más cara de la zona. "
    "GasoCan te lo calcula. Gratis y sin anuncios."
)


def clave():
    k = os.environ.get("ELEVENLABS_API_KEY", "").strip()
    archivo = Path.home() / ".config" / "elevenlabs" / "clave"
    if not k and archivo.exists():
        k = archivo.read_text().strip()
    if not k:
        raise SystemExit("Falta la clave de ElevenLabs (~/.config/elevenlabs/clave).")
    return k


def peticion(ruta, cuerpo=None):
    req = urllib.request.Request(
        f"https://api.elevenlabs.io/v1/{ruta}",
        data=json.dumps(cuerpo).encode() if cuerpo else None,
        headers={"xi-api-key": clave(), "Content-Type": "application/json"},
        method="POST" if cuerpo else "GET",
    )
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            return r.read()
    except urllib.error.HTTPError as e:
        detalle = json.loads(e.read() or b"{}").get("detail", {})
        mensaje = detalle.get("message", detalle) if isinstance(detalle, dict) else detalle
        raise SystemExit(f"ElevenLabs respondió {e.code}: {mensaje}")


def duracion(ruta):
    return float(subprocess.check_output(
        ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(ruta)]))


def main():
    if sys.argv[1:] == ["--voces"]:
        for v in json.loads(peticion("voices"))["voices"]:
            etiquetas = v.get("labels") or {}
            print(v["voice_id"], v["name"], etiquetas.get("accent", ""), etiquetas.get("gender", ""))
        return
    voice_id = sys.argv[1]
    VOZ.write_bytes(peticion(
        f"text-to-speech/{voice_id}?output_format=mp3_44100_128",
        {"text": GUION, "model_id": "eleven_multilingual_v2", "language_code": "es",
         "voice_settings": {"stability": 0.5, "similarity_boost": 0.75, "style": 0.2}},
    ))
    sobra = max(0.0, duracion(VOZ) + 0.6 - duracion(VIDEO))
    subprocess.run([
        "ffmpeg", "-v", "error", "-y", "-i", str(VIDEO), "-i", str(VOZ),
        "-filter_complex", f"[0:v]tpad=stop_mode=clone:stop_duration={sobra:.2f}[v];"
                           "[1:a]adelay=300|300,apad[a]",
        "-map", "[v]", "-map", "[a]", "-shortest",
        "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "20",
        "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", str(SALIDA),
    ], check=True)
    print(f"{SALIDA} ({duracion(SALIDA):.1f} s, voz {duracion(VOZ):.1f} s)")


if __name__ == "__main__":
    main()

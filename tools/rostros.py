"""Rostros de los personajes para la página del ranking (Anime Server by 4RMAss).

Lee ranking/rostros.json (personaje -> páginas de Yugipedia / yugioh.fandom.com), baja la imagen principal
de cada página, busca la cara (detector de caras de anime), la recorta en un cuadrado y la guarda en
ranking/personajes_img.json (JPEG en base64). Deja una hoja de muestra en rostros_muestra.jpg y un
informe en rostros_informe.json.

Uso: python3 tools/rostros.py [cascada.xml] [personaje ...]
"""
import base64
import io
import json
import os
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

import cv2
import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MAP = os.path.join(ROOT, "ranking", "rostros.json")
IMGS = os.path.join(ROOT, "ranking", "personajes_img.json")
UA = "AnimeServer4RMAss-ranking/1.0 (https://github.com/4RMAss/cartas-edopro)"
WIKIS = [("Yugipedia", "https://yugipedia.com/api.php"), ("Fandom", "https://yugioh.fandom.com/api.php")]
SIZE = 192  # lado de la imagen guardada (px)


BLOCKED = set()  # wikis que nos rechazan (403/429): no se vuelven a intentar


def get(url, tries=2):
    for i in range(tries):
        try:
            req = urllib.request.Request(url, headers={"User-Agent": UA})
            with urllib.request.urlopen(req, timeout=20) as r:
                return r.read()
        except urllib.error.HTTPError as exc:
            err = exc
            if exc.code in (403, 404, 429):
                break
            time.sleep(1.5 * (i + 1))
        except Exception as exc:  # noqa: BLE001
            err = exc
            time.sleep(1.5 * (i + 1))
    raise err


def api(base, **params):
    params.update(format="json", redirects=1)
    return json.loads(get(base + "?" + urllib.parse.urlencode(params)))


def page_image(base, title):
    """URL de la imagen principal de una página (o None)."""
    d = api(base, action="query", prop="pageimages", piprop="thumbnail|name|original", pithumbsize=900,
            titles=title)
    for p in (d.get("query") or {}).get("pages", {}).values():
        if "missing" in p or "invalid" in p:
            return None
        t = p.get("thumbnail") or p.get("original")
        if t:
            return t["source"], p.get("title", title)
    return None


def file_url(base, name):
    name = name if name.lower().startswith("file:") else "File:" + name
    d = api(base, action="query", prop="imageinfo", iiprop="url", iiurlwidth=900, titles=name)
    for p in (d.get("query") or {}).get("pages", {}).values():
        info = (p.get("imageinfo") or [{}])[0]
        u = info.get("thumburl") or info.get("url")
        if u:
            return u, name
    return None


def find_image(entry):
    """[(wiki, página, url)] en orden de preferencia."""
    if isinstance(entry, list):
        entry = {"paginas": entry}
    out = []
    for wiki, base in WIKIS:
        if wiki in BLOCKED:
            continue
        try:
            if entry.get("archivo"):
                r = file_url(base, entry["archivo"])
                if r:
                    return wiki, r[1], r[0]
            for title in entry.get("paginas") or []:
                r = page_image(base, title)
                time.sleep(0.25)
                if r:
                    return wiki, r[1], r[0]
        except Exception as exc:  # noqa: BLE001
            if isinstance(exc, urllib.error.HTTPError) and exc.code in (403, 429):
                BLOCKED.add(wiki)
                print(f"  {wiki} nos rechaza ({exc.code}): se usa la otra", flush=True)
            out.append(f"{wiki}: {exc}")
    raise RuntimeError("sin imagen (" + "; ".join(out) + ")" if out else "sin imagen")


def load_image(data):
    im = Image.open(io.BytesIO(data))
    if im.mode in ("RGBA", "LA", "P"):
        im = im.convert("RGBA")
        bg = Image.new("RGBA", im.size, (30, 37, 64, 255))  # fondo oscuro como el de la página
        bg.alpha_composite(im)
        im = bg
    return im.convert("RGB")


def detect_face(im, cascade):
    W, H = im.size
    scale = min(1.0, 900 / max(W, H))
    small = im.resize((max(1, int(W * scale)), max(1, int(H * scale))))
    gray = cv2.equalizeHist(cv2.cvtColor(np.asarray(small), cv2.COLOR_RGB2GRAY))
    m = max(24, int(min(small.size) * 0.06))
    faces = cascade.detectMultiScale(gray, scaleFactor=1.05, minNeighbors=4, minSize=(m, m))
    if len(faces) == 0:
        return None
    sh = small.size[1]
    best = max(faces, key=lambda f: f[2] * f[3] * (1.35 - (f[1] + f[3] / 2) / sh))
    x, y, w, h = (v / scale for v in best)
    return x, y, w, h


def crop(im, face=None, foco=None):
    W, H = im.size
    if foco:
        fx, fy, fw = foco
        side = min(fw * W, W, H)
        cx, cy = fx * W, fy * H
    elif face:
        x, y, w, h = face
        side = min(max(w, h) * 2.1, W, H)
        cx, cy = x + w / 2, y + h * 0.45
    else:  # sin cara: la parte de arriba al centro (donde suele estar la cabeza)
        side = min(W, H) * (0.62 if H > W * 1.15 else 0.8)
        cx, cy = W / 2, side / 2 + H * 0.03
    x0 = min(max(cx - side / 2, 0), W - side)
    y0 = min(max(cy - side / 2, 0), H - side)
    out = im.crop((round(x0), round(y0), round(x0 + side), round(y0 + side)))
    return out.resize((SIZE, SIZE), Image.LANCZOS)


def b64(im):
    buf = io.BytesIO()
    im.save(buf, "JPEG", quality=86, optimize=True, progressive=True)
    return base64.b64encode(buf.getvalue()).decode()


def main():
    args = sys.argv[1:]
    xml = args.pop(0) if args and args[0].endswith(".xml") else "lbpcascade_animeface.xml"
    cascade = cv2.CascadeClassifier(xml)
    if cascade.empty():
        sys.exit("No se pudo cargar el detector de caras: " + xml)
    mapping = json.load(open(MAP, encoding="utf-8"))["personajes"]
    only = set(args) | {x.strip() for x in os.environ.get("ROSTROS_SOLO", "").split(",") if x.strip()}
    store = json.load(open(IMGS, encoding="utf-8"))
    sources = dict(store.get("_fuente") or {})
    focus = dict(store.get("_foco") or {})
    report, tiles = {}, []
    orig_dir = os.path.join(ROOT, "rostros_originales")
    os.makedirs(orig_dir, exist_ok=True)
    for name, entry in mapping.items():
        if only and name not in only:
            continue
        if isinstance(entry, dict) and entry.get("quitar"):  # sin imagen: se muestran sus iniciales
            for dct in (store, sources, focus):
                dct.pop(name, None)
            report[name] = {"estado": "quitada"}
            print(f"{name}: quitada", flush=True)
            continue
        try:
            wiki, title, url = find_image(entry)
            im = load_image(get(url))
            prev = im.copy()
            prev.thumbnail((520, 520))
            prev.save(os.path.join(orig_dir, name.replace("/", "_") + ".jpg"), quality=85)
            foco = entry.get("foco") if isinstance(entry, dict) else None
            face = None if foco else detect_face(im, cascade)
            pic = crop(im, face, foco)
            if "(Manga)" in name:  # los personajes del manga van en blanco y negro para diferenciarlos del anime
                pic = pic.convert("L").convert("RGB")
            store[name] = b64(pic)
            focus.pop(name, None)  # la imagen nueva ya viene centrada en la cara
            sources[name] = f"{wiki}: {title}"
            state = "a mano" if foco else ("cara" if face else "SIN CARA")
            report[name] = {"estado": state, "fuente": sources[name], "url": url}
            tiles.append((name, pic, state))
            print(f"{name}: {state} ({wiki}: {title})", flush=True)
        except Exception as exc:  # noqa: BLE001
            report[name] = {"estado": "ERROR", "error": str(exc)}
            print(f"{name}: ERROR {exc}", flush=True)
        time.sleep(0.3)
    # guardar: _ayuda, _foco y _fuente primero, después las imágenes en orden alfabético
    ayuda = ("Imagen (JPEG en base64) del rostro de cada personaje para la página del ranking, sacada de "
             "Yugipedia o yugioh.fandom.com (ver rostros.json y «_fuente»). \"_foco\": dónde está la cara en las "
             "imágenes que no vienen recortadas [x, y, ancho visible]. Los que no están aquí se muestran con sus iniciales.")
    lines = ["{", '"_ayuda": ' + json.dumps(ayuda, ensure_ascii=False) + ","]
    for key, val in (("_foco", focus), ("_fuente", sources)):
        items = sorted(val.items(), key=lambda kv: kv[0].lower())
        lines.append(f'"{key}": {{')
        lines += [json.dumps(k, ensure_ascii=False) + ": " + json.dumps(v, ensure_ascii=False)
                  + ("," if i < len(items) - 1 else "") for i, (k, v) in enumerate(items)]
        lines.append("},")
    names = sorted((k for k in store if not k.startswith("_")), key=str.lower)
    lines += [json.dumps(k, ensure_ascii=False) + ": " + json.dumps(store[k]) + ("," if i < len(names) - 1 else "")
              for i, k in enumerate(names)]
    lines.append("}")
    text = "\n".join(lines)
    json.loads(text)
    open(IMGS, "w", encoding="utf-8").write(text)
    json.dump(report, open(os.path.join(ROOT, "rostros_informe.json"), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    # hoja de muestra para revisar
    if tiles:
        S, cols = 128, 10
        rows = (len(tiles) + cols - 1) // cols
        sheet = Image.new("RGB", (cols * (S + 6), rows * (S + 26)), (16, 20, 36))
        dr = ImageDraw.Draw(sheet)
        for i, (n, pic, st) in enumerate(tiles):
            x, y = (i % cols) * (S + 6), (i // cols) * (S + 26)
            sheet.paste(pic.resize((S, S)), (x, y))
            dr.text((x + 2, y + S + 2), n[:22], fill=(255, 230, 150))
            dr.text((x + 2, y + S + 13), st, fill=(255, 120, 120) if st != "cara" else (140, 220, 160))
        sheet.save(os.path.join(ROOT, "rostros_muestra.jpg"), quality=88)
    bad = [n for n, r in report.items() if r["estado"] in ("ERROR", "SIN CARA")]
    print(f"Listo: {len(report) - len(bad)} bien, {len(bad)} para revisar: {', '.join(bad)}")


if __name__ == "__main__":
    main()

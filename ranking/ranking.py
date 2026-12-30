#!/usr/bin/env python3
"""Ranking de Anime Server by 4RMAss.

Lee las repeticiones (.yrpX) que guarda Multirole al terminar cada duelo, apunta quién
ganó y con qué deck, reconoce a qué personaje se parece cada deck y lo muestra en una
página web: ranking de jugadores, de personajes y de torneos. Los puntos funcionan como un
sistema Elo: cada personaje empieza con los puntos de su tier (tiers.json) y ganar
con un personaje débil contra uno fuerte vale más. Los torneos se definen en torneos.json.
Desde /admin, 4RMAss puede anular un resultado o cambiar el ganador.

tiers.json, torneos.json, personajes.json y este mismo programa se actualizan solos desde el
repositorio de GitHub cada 10 minutos. Los duelos en que alguien usó cartas que no son de su personaje
(no están en ninguno de sus decks) llevan un aviso con el nombre de esas cartas.
personajes_img.json trae la imagen de cada personaje (se muestra al lado de los ganadores).

Solo usa la biblioteca estándar de Python 3.
"""
import base64
import hashlib
import hmac
import html
import json
import lzma
import math
import os
import re
import secrets
import shutil
import sqlite3
import struct
import subprocess
import sys
import threading
import time
import urllib.parse
import urllib.request
import io
import zipfile
from collections import Counter
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

REPLAYS = os.environ.get("RANKING_REPLAYS", "/opt/multirole/replays")
DB = os.environ.get("RANKING_DB", "/opt/ranking/ranking.db")
PORT = int(os.environ.get("RANKING_PORT", "7920"))
PASSFILE = os.environ.get("RANKING_PASSFILE", "/opt/ranking/admin_password.txt")
CHARS = os.environ.get("RANKING_CHARS", "/opt/ranking/personajes.json")
CHARS_URL = os.environ.get("RANKING_CHARS_URL", "")  # si se indica, se actualiza solo desde GitHub
DATA_DIR = os.path.dirname(CHARS) or "."
TIERS = os.path.join(DATA_DIR, "tiers.json")
TOURN = os.path.join(DATA_DIR, "torneos.json")
NERFS = os.path.join(DATA_DIR, "nerfeos.json")
SALON = os.path.join(DATA_DIR, "salon_fama.json")
ALIASES = os.path.join(DATA_DIR, "jugadores.json")
CARDS = os.path.join(DATA_DIR, "cartas.json")
IMGS = os.path.join(DATA_DIR, "personajes_img.json")
CREADOR = os.path.join(DATA_DIR, "creador.html")  # creador de cartas manga (solo con la clave de admin)
ARTE = os.path.join(DATA_DIR, "personajes_arte.json")  # imágenes grandes para el cartel VS (opcional)
CORR = os.path.join(DATA_DIR, "correcciones.json")  # duelos anulados y personajes puestos a mano por 4RMAss
DECKS = os.path.join(DATA_DIR, "decks.json")  # decks de los personajes (apartado Decks de personajes)
ERRORS = os.path.join(DATA_DIR, "errores.json")  # errores de los jugadores y su solución
COMPL = os.path.join(DATA_DIR, "complementos.json")  # efectos que solo existen en el server (complementos)
# bases de cartas (las mismas que usa el server) para buscar cartas desde /admin y saber su tipo
CDB_DIR = os.path.join(DATA_DIR, "cdb")
CDB_URLS = [("cards.cdb", "https://raw.githubusercontent.com/ProjectIgnis/BabelCDB/master/cards.cdb"),
            ("cards-unofficial.cdb", "https://raw.githubusercontent.com/ProjectIgnis/BabelCDB/master/cards-unofficial.cdb")]
# los complementos apagados desde /admin: el motor del server lee este archivo (carpeta compartida con Multirole)
COMPL_OFF = os.path.join(REPLAYS, "complementos_apagados.txt")
# las demás direcciones salen de la de personajes.json (misma carpeta "ranking" del repositorio)
URL_BASE = CHARS_URL[:-len("personajes.json")] if CHARS_URL.endswith("personajes.json") else ""
# imágenes de las cartas: primero las del repositorio del server (pics/), si no está ahí, las del repositorio
# pics-edopro (todas las cartas: oficiales, anime/manga y las del server)
PIC_URLS = [URL_BASE[:-len("ranking/")] + "pics/{}.jpg" if URL_BASE.endswith("ranking/")
            else "https://raw.githubusercontent.com/4RMAss/cartas-edopro/main/pics/{}.jpg",
            "https://raw.githubusercontent.com/4RMAss/pics-edopro/main/pics/{}.jpg"]
SELF_PATH = os.path.abspath(__file__)
UPDATE_MARK = SELF_PATH + ".actualizado"
REJECTED = SELF_PATH + ".rechazada"  # huella de una versión que falló al arrancar (no se reinstala)
VERSION = "3.72"
TZ = timezone(timedelta(hours=int(os.environ.get("RANKING_TZ_HOURS", "-5"))))  # Lima
KEEP_DAYS = int(os.environ.get("RANKING_KEEP_DAYS", "0"))  # 0 = las repeticiones no se borran por antigüedad
# Si al disco del servidor le quedan menos de estos GB libres, se borran las repeticiones más antiguas
# (antes de que se llene: con el disco lleno el servidor dejaría de funcionar)
MIN_FREE_GB = float(os.environ.get("RANKING_MIN_FREE_GB", "2"))
MIN_PCT = int(os.environ.get("RANKING_MIN_PCT", "40"))  # parecido mínimo para asignar personaje
TITLE = "Anime Server by 4RMAss"
# Lista de salas de Multirole (con sus notas): las salas cuyas notas dicen «prueba» no cuentan
LOBBY_URL = os.environ.get("RANKING_LOBBY", "http://127.0.0.1:7922/")
TEST_WORDS = re.compile(r"prueba|test|pr[aá]ctica", re.I)
# Hasta esta fecha (20/11/2026 17:34, Lima) las desconexiones no contaban; desde entonces vuelven a contar
DISCONNECT_FREE_UNTIL = 1795214049

MSG_WIN = 5
MSG_NEW_TURN = 40
MSG_OLD_REPLAY = 231  # dentro va la repetición antigua (YRP), con los decks
REASONS = {
    0x00: "Rendición",
    0x01: "LP a 0",
    0x02: "Sin cartas para robar",
    0x03: "Tiempo agotado",
    0x04: "Desconexión",
    0x05: "Respuesta inválida",
    0x06: "Error del servidor",
}
# Cartas que hacen ganar el duelo por su efecto (código de victoria -> carta)
WIN_CARDS = {
    0x10: "Exodia the Forbidden One", 0x11: "Final Countdown", 0x12: "Vennominaga the Deity of Poisonous Snakes",
    0x13: "Holactie the Creator of Light", 0x14: "Exodius the Ultimate Forbidden Lord", 0x15: "Destiny Board",
    0x16: "Last Turn", 0x17: "Number 88: Gimmick Puppet of Leo", 0x18: "Number C88: Gimmick Puppet Disaster Leo",
    0x19: "Jackpot 7", 0x1a: "Relay Soul", 0x1b: "Ghostrick Angel of Mischief", 0x1c: "Phantasm Spiral Assault",
    0x1d: "F.A. Winners", 0x1e: "Flying Elephant", 0x1f: "Exodia, the Legendary Defender", 0x21: "Exodia",
    0x22: "Final Draw", 0x52: "Number iC1000: Numerounius Numerounia", 0x54: "Deuce", 0x56: "Deck Master",
    0x57: "Draw of Fate",
}
HEADER = struct.Struct("<IIIIII8sQ4Q")  # ExtendedReplayHeader de Multirole (72 bytes)
REPLAY_YRPX = 0x58707279
REPLAY_COMPRESSED = 0x1

db_lock = threading.Lock()


# ---------------------------------------------------------------- lectura de repeticiones
def read_names(buf, pos):
    teams = []
    for _ in range(2):
        (count,) = struct.unpack_from("<I", buf, pos)
        pos += 4
        names = []
        for _ in range(count):
            raw = buf[pos:pos + 40]
            pos += 40
            names.append(raw.decode("utf-16-le", "replace").split("\x00", 1)[0].strip())
        teams.append(names)
    return teams, pos


def read_decks(yrp, counts):
    """Decks de cada duelista dentro de la repetición antigua (YRP)."""
    pos = HEADER.size
    _teams, pos = read_names(yrp, pos)
    pos += 12 + 8  # LP inicial, robos iniciales, robos por turno, duelFlags
    decks = []
    for _ in range(counts[0] + counts[1]):
        cards = []
        for _part in range(2):  # Deck y Deck Extra
            (n,) = struct.unpack_from("<I", yrp, pos)
            pos += 4
            cards += list(struct.unpack_from(f"<{n}I", yrp, pos))
            pos += 4 * n
        decks.append(cards)
    return [decks[:counts[0]], decks[counts[0]:]]


def parse_replay(path):
    """Devuelve (timestamp, nombres0, nombres1, ganador, razón, decks0, decks1, turnos)."""
    data = open(path, "rb").read()
    if len(data) < HEADER.size:
        raise ValueError("archivo demasiado corto")
    rtype, _ver, flags, ts, size, _hash, props, _xver, *_seed = HEADER.unpack_from(data)
    if rtype != REPLAY_YRPX:
        raise ValueError("no es una repetición YRPX")
    body = data[HEADER.size:]
    if flags & REPLAY_COMPRESSED:
        body = lzma.decompress(props[:5] + struct.pack("<Q", size) + body, format=lzma.FORMAT_ALONE)
    teams, pos = read_names(body, 0)
    pos += 8  # duelFlags
    winner, reason = None, None
    decks = [[], []]
    turns = 0
    while pos + 5 <= len(body):
        mtype = body[pos]
        (length,) = struct.unpack_from("<I", body, pos + 1)
        pos += 5
        if mtype == MSG_NEW_TURN:
            turns += 1
        elif mtype == MSG_WIN and length >= 2:
            winner, reason = body[pos], body[pos + 1]
        elif mtype == MSG_OLD_REPLAY:
            try:
                decks = read_decks(body[pos:pos + length], (len(teams[0]), len(teams[1])))
            except Exception:
                decks = [[], []]
        pos += length
    return ts, teams[0], teams[1], winner, reason, decks[0], decks[1], turns


# ---------------------------------------------------------------- cartas agregadas a personajes desde /admin
CHAR_CARDS_V = {"v": 0, "rows": None, "rv": None}


def char_cards_rows():
    """Cartas que 4RMAss le agregó a un personaje desde /admin (van en su lista, su .ydk y su detección)."""
    if CHAR_CARDS_V["rv"] != CHAR_CARDS_V["v"]:
        try:
            con = db()  # solo lectura: sin db_lock
            try:
                rows = [dict(r) for r in con.execute("select * from char_cards order by ts")]
            finally:
                con.close()
        except Exception:
            return []
        CHAR_CARDS_V.update(rows=rows, rv=CHAR_CARDS_V["v"])
    return CHAR_CARDS_V["rows"]


def char_cards_changed():
    CHAR_CARDS_V["v"] += 1
    CHAR.load()


def card_norm(name):
    """Nombre de la carta sin el sufijo entre paréntesis ("(Anime)", "(Manga)"...): todas sus versiones cuentan igual."""
    n = re.sub(r"\s*\([^)]*\)\s*$", "", str(name).strip())
    n = re.sub(r"\s*\([^)]*\)\s*$", "", n)
    return re.sub(r"\s+", " ", n).lower()


EXTRA_TYPES = 0x40 | 0x2000 | 0x800000 | 0x4000000  # Fusión, Synchro, Xyz y Link van al Extra Deck


class CardIndex:
    """Todas las cartas (juego base y las del server) para buscarlas desde /admin: id -> (nombre, tipo)."""
    def __init__(self):
        self.stamp = None
        self.info = {}
        self.by_norm = {}
        self.lock = threading.Lock()

    def files(self):
        return [os.path.join(CDB_DIR, n) for n, _u in CDB_URLS] + [os.path.join(CDB_DIR, "anime-server-4rmass.cdb")]

    def load(self):
        stamp = tuple(os.path.getmtime(f) if os.path.exists(f) else 0 for f in self.files())
        if stamp == self.stamp:
            return
        info = {}
        for f in self.files():  # la del server va al final: si repite un número, gana la suya
            if not os.path.exists(f):
                continue
            try:
                con = sqlite3.connect(f)
                for i, n, t in con.execute("select t.id, t.name, d.type from texts t join datas d on d.id=t.id"):
                    info[int(i)] = (n, int(t))
                con.close()
            except Exception as exc:
                print(os.path.basename(f), "no se pudo leer:", exc, flush=True)
        by_norm = {}
        for i, (n, _t) in info.items():
            by_norm.setdefault(card_norm(n), []).append(i)
        with self.lock:
            self.info, self.by_norm, self.stamp = info, by_norm, stamp

    def ready(self):
        self.load()
        return bool(self.info)

    def search(self, q, limit=40):
        self.load()
        q = str(q or "").strip()
        if not q:
            return []
        if q.isdigit():
            hits = [int(q)] if int(q) in self.info else []
        else:
            words = q.lower().split()
            ql = q.lower()
            first = {}  # las versiones con otra imagen tienen el mismo nombre: se muestra una sola
            for i, (n, t) in self.info.items():
                if all(w in n.lower() for w in words) and not t & 0x4000 and (n not in first or i < first[n]):
                    first[n] = i
            hits = list(first.values())
            hits.sort(key=lambda i: (self.info[i][0].lower() != ql, not self.info[i][0].lower().startswith(ql),
                                     len(self.info[i][0]), self.info[i][0].lower(), i))
        return [{"id": i, "nombre": self.info[i][0], "tipo": deck_group(self.info[i][1])} for i in hits[:limit]]


CARD_INDEX = CardIndex()


def update_card_dbs(force=False):
    """Baja las bases de cartas (como mucho una vez al día): las de EDOPro y la del server."""
    os.makedirs(CDB_DIR, exist_ok=True)
    urls = list(CDB_URLS)
    if URL_BASE.endswith("ranking/"):
        urls.append(("anime-server-4rmass.cdb", URL_BASE[:-len("ranking/")] + "expansions/anime-server-4rmass.cdb"))
    for name, url in urls:
        path = os.path.join(CDB_DIR, name)
        # la del server cambia seguido (cartas nuevas): esa se revisa en cada vuelta
        if not force and os.path.exists(path) and name != "anime-server-4rmass.cdb" \
                and time.time() - os.path.getmtime(path) < 86400:
            continue
        try:
            data = fetch(url)
            if data[:15] != b"SQLite format 3":
                raise ValueError("no es una base de cartas")
            if not save_if_changed(path, data):
                os.utime(path)
        except Exception as exc:
            print(f"No se pudo actualizar {name}:", exc, flush=True)
    old = CARD_INDEX.stamp
    CARD_INDEX.load()
    if CARD_INDEX.stamp != old:  # con la base nueva, las cartas agregadas reconocen también sus otras versiones
        CHAR_CARDS_V["v"] += 1


# ---------------------------------------------------------------- personajes
class Characters:
    def __init__(self):
        self.mtime = None
        self.decks = []   # [(personaje, set de claves)]
        self.map = {}
        self.weight = {}
        self.unseen = 1.0
        self.rules = []   # [(personajes, cartas, con, sin)] para separar personajes parecidos (Jaden / Hao)
        self.union = {}   # personaje -> todas las cartas de sus decks
        self.lock = threading.Lock()

    def load(self):
        try:
            mtime = os.path.getmtime(CHARS)
        except OSError:
            return
        ov = CHAR_CARDS_V["v"]
        if mtime == self.mtime and ov == getattr(self, "ov", None):
            return
        try:
            data = json.load(open(CHARS, encoding="utf-8"))
        except Exception as exc:
            print("personajes.json no válido:", exc, flush=True)
            return
        cmap = {int(k): v for k, v in data["map"].items()}
        decks, df, unions = [], Counter(), {}
        # cartas agregadas a mano desde /admin: cuentan como de ese personaje (todas sus versiones)
        added = {}
        kidx = {k: i for i, k in enumerate(data.get("keys") or [])}
        for r in char_cards_rows():
            nk = card_norm(r["name"] or "")
            key = kidx.get(nk, "k:" + nk) if nk else ("id", r["cid"])
            for i in (CARD_INDEX.by_norm.get(nk) or []) + [r["cid"]]:
                cmap.setdefault(i, key)
            added.setdefault(r["char"], set()).add(key)
        for char, lists in data["characters"].items():
            union = set()
            for keys in lists:
                ks = set(keys) | added.get(char, set())
                decks.append((char, ks))
                union |= ks
            df.update(union)
            unions[char] = union
        n = max(1, len(data["characters"]))
        with self.lock:
            self.decks = decks
            self.union = unions
            self.map = cmap
            self.ov = ov
            # las cartas que usan muchos personajes (Pot of Greed...) pesan poco
            self.weight = {k: math.log(1 + n / c) for k, c in df.items()}
            self.unseen = math.log(1 + n)
            self.rules = [(set(r["entre"]), {int(i) for i in r["cartas"]}, r["con"], r.get("sin"))
                          for r in data.get("reglas") or [] if r.get("entre") and r.get("con")]
            self.mtime = mtime

    def detect(self, cards):
        """(personaje, porcentaje) del deck de referencia más parecido."""
        if not cards:
            return None, 0
        with self.lock:
            if not self.decks:
                return None, 0
            keys = {self.map.get(c, ("id", c)) for c in cards}
            w = {k: self.weight.get(k, self.unseen) for k in keys}
            total = sum(w.values()) or 1
            best, best_score, best_tie = None, 0.0, 0.0
            for char, ref in self.decks:
                common = keys & ref
                score = sum(w[k] for k in common) / total
                tie = len(common) / (len(ref) or 1)
                if score > best_score or (score == best_score and tie > best_tie):
                    best, best_score, best_tie = char, score, tie
            for chars, ids, with_cards, without in self.rules:  # en orden: decide la primera que aplique
                if best in chars:  # p. ej. Hao lleva Evil HEROs o Dark Fusion; Jaden, Damage Interest o Sabatiel
                    if ids & set(cards):
                        best = with_cards
                        break
                    if without:
                        best = without
                        break
        pct = round(100 * best_score)
        return (best if pct >= MIN_PCT else None), pct


    def foreign(self, char, cards):
        """Cartas del deck que no están en ningún deck de ese personaje (sin repetir, en orden)."""
        if not char or not cards:
            return []
        with self.lock:
            ref = self.union.get(char)
            if not ref:
                return []
            out = []
            for c in cards:
                if self.map.get(c, ("id", c)) not in ref and c not in out:
                    out.append(c)
            return out


CHAR = Characters()


class Portraits:
    """Imágenes de los personajes (personajes_img.json: nombre -> JPEG en base64)."""
    def __init__(self, path=None):
        self.path = path or IMGS
        self.mtime = None
        self.data = {}
        self.focus = {}  # nombre -> (x, y, ancho visible): dónde está la cara en la imagen

    def load(self):
        try:
            mtime = os.path.getmtime(self.path)
        except OSError:
            self.data, self.mtime = {}, None
            return
        if mtime == self.mtime:
            return
        try:
            raw = json.load(open(self.path, encoding="utf-8"))
            self.data = {k: base64.b64decode(v) for k, v in raw.items() if not k.startswith("_")}
            self.focus = {k: tuple(float(x) for x in v[:3]) for k, v in (raw.get("_foco") or {}).items()
                          if isinstance(v, list) and len(v) >= 3}
        except Exception as exc:
            print(os.path.basename(self.path), "no válido:", exc, flush=True)
            return
        self.mtime = mtime


PORTRAITS = Portraits()
ART = Portraits(ARTE)


def fetch(url):
    with urllib.request.urlopen(url, timeout=30) as r:
        return r.read()


def save_if_changed(path, data):
    old = open(path, "rb").read() if os.path.exists(path) else b""
    if data == old:
        return False
    tmp = path + ".nuevo"
    open(tmp, "wb").write(data)
    os.replace(tmp, path)
    return True


def update_self():
    """Descarga ranking.py del repositorio; si cambió y es válido, lo instala y se reinicia
    (systemd lo vuelve a arrancar). Se guarda una copia de la versión anterior."""
    data = fetch(URL_BASE + "ranking.py")
    current = open(SELF_PATH, "rb").read()
    digest = hashlib.sha256(data).hexdigest()
    if digest == hashlib.sha256(current).hexdigest():
        return
    if os.path.exists(REJECTED) and open(REJECTED).read().strip() == digest:
        return  # esa versión ya falló una vez; se espera a que la arreglen en GitHub
    compile(data, "ranking.py", "exec")  # si tiene errores de sintaxis, no se instala
    open(SELF_PATH + ".anterior", "wb").write(current)
    save_if_changed(SELF_PATH, data)
    open(UPDATE_MARK, "w").write(str(int(time.time())))
    print("ranking.py actualizado desde GitHub; reiniciando", flush=True)
    os._exit(0)


def updater():
    while True:
        if URL_BASE:
            try:
                update_card_dbs()
            except Exception as exc:
                print("No se pudieron actualizar las bases de cartas:", exc, flush=True)
        files = [(CHARS_URL, CHARS)]
        if URL_BASE:
            files += [(URL_BASE + "tiers.json", TIERS), (URL_BASE + "torneos.json", TOURN),
                      (URL_BASE + "nerfeos.json", NERFS), (URL_BASE + "salon_fama.json", SALON),
                      (URL_BASE + "jugadores.json", ALIASES), (URL_BASE + "correcciones.json", CORR),
                      (URL_BASE + "decks.json", DECKS), (URL_BASE + "errores.json", ERRORS),
                      (URL_BASE + "complementos.json", COMPL)]
        if URL_BASE:
            try:  # la lista de nombres de cartas es grande: se baja como mucho una vez al día
                if not os.path.exists(CARDS) or time.time() - os.path.getmtime(CARDS) > 86400:
                    data = fetch(URL_BASE + "cartas.json")
                    json.loads(data)
                    if not save_if_changed(CARDS, data):
                        os.utime(CARDS)
            except Exception as exc:
                print("No se pudo actualizar cartas.json:", exc, flush=True)
            try:  # las imágenes de los personajes: como mucho una vez por hora
                if not os.path.exists(IMGS) or time.time() - os.path.getmtime(IMGS) > 3600:
                    data = fetch(URL_BASE + "personajes_img.json")
                    json.loads(data)
                    if not save_if_changed(IMGS, data):
                        os.utime(IMGS)
            except Exception as exc:
                print("No se pudo actualizar personajes_img.json:", exc, flush=True)
            try:
                if not os.path.exists(ARTE) or time.time() - os.path.getmtime(ARTE) > 3600:
                    data = fetch(URL_BASE + "personajes_arte.json")
                    json.loads(data)
                    if not save_if_changed(ARTE, data):
                        os.utime(ARTE)
            except Exception as exc:
                print("No se pudo actualizar personajes_arte.json:", exc, flush=True)
            try:  # el creador de cartas (HTML): se revisa en cada vuelta, cada 10 minutos
                data = fetch(URL_BASE + "creador.html")
                if b"<html" in data[:2000].lower():
                    save_if_changed(CREADOR, data)
            except Exception as exc:
                print("No se pudo actualizar creador.html:", exc, flush=True)
        for url, path in files:
            if not url:
                continue
            try:
                data = fetch(url)
                json.loads(data)  # solo se guarda si es válido
                save_if_changed(path, data)
            except Exception as exc:
                print(f"No se pudo actualizar {os.path.basename(path)}:", exc, flush=True)
        CHAR.load()
        try:
            import_repo_steals()
        except Exception as exc:
            print("No se pudieron anotar los robos de correcciones.json:", exc, flush=True)
        try:
            ensure_custom_repo()
        except Exception as exc:
            print("No se pudo agregar el repositorio de cartas custom al servidor:", exc, flush=True)
        try:
            run_tasks()
        except Exception as exc:
            print("No se pudo hacer una tarea pendiente:", exc, flush=True)
        if URL_BASE:
            try:
                update_self()
            except Exception as exc:
                print("No se pudo actualizar ranking.py:", exc, flush=True)
        time.sleep(600)


def load_json(path, default):
    try:
        return json.load(open(path, encoding="utf-8"))
    except Exception:
        return default


# ---------------------------------------------------------------- nerfeos por personaje
class Nerfs:
    def __init__(self):
        self.mtime = None
        self.map = {}
        self.lists = {}

    def load(self):
        try:
            mtime = os.path.getmtime(NERFS)
        except OSError:
            return
        if mtime == self.mtime:
            return
        data = load_json(NERFS, None)
        if not data:
            return
        self.map = data.get("mapa") or {}
        self.lists = {n: [(set(g["ids"]), int(g["max"]), g.get("nombre", "?")) for g in groups]
                      for n, groups in (data.get("listas") or {}).items()}
        self.mtime = mtime

    def check(self, char, cards):
        """Cartas que el deck usa de más según los nerfeos de su personaje ([] si cumple)."""
        names = self.map.get(char) if char else None
        if not names or not cards:
            return []
        cnt = Counter(cards)
        best = None
        for name in names:
            bad = []
            for ids, mx, label in self.lists.get(name, []):
                n = sum(cnt[i] for i in ids)
                if n > mx:
                    bad.append(label if mx == 0 else f"{label} (máx. {mx})")
            if not bad:
                return []  # cumple al menos una de sus listas
            if best is None or len(bad) < len(best):
                best = bad
        return best or []


NERF = Nerfs()


# ---------------------------------------------------------------- nicknames de un mismo jugador
NICKS = {}  # nicks agregados desde /admin: {nick en minúsculas: (nick, nombre principal)}


SHOWN = {}


def load_nicks():
    global NICKS, SHOWN
    try:
        with db_lock, db() as con:
            NICKS = {r[0].strip().lower(): (r[0].strip(), r[1].strip()) for r in con.execute("select nick, main from nicks")}
            SHOWN = {r[0].strip().lower(): r[1].strip() for r in con.execute("select main, name from shown")}
    except Exception:
        NICKS, SHOWN = {}, {}


def alias_map(base=False):
    """{nick en minúsculas: nombre con el que se ve} según jugadores.json, los nicks agregados desde /admin
    y el nombre elegido en /admin para cada jugador (base=True: sin ese nombre elegido, el principal)."""
    out = {}
    for main, nicks in (load_json(ALIASES, {}).get("alias") or {}).items():
        main = str(main).strip()
        if not main:
            continue
        out[main.lower()] = main
        for n in nicks or []:
            if str(n).strip():
                out[str(n).strip().lower()] = main
    for k, (_nick, main) in list(NICKS.items()):
        main = main if main.lower() in known_names() else strip_signs(main)
        main = out.get(main.lower(), main)
        out.setdefault(main.lower(), main)
        out[k] = main
    if not base:
        for key, name in list(SHOWN.items()):
            main = out.get(key)
            if not main:
                continue
            group = [k for k, v in out.items() if v == main]
            if name.lower() not in group:
                continue  # ese nick ya no es de este jugador: se ve con su nombre principal
            for k in group:
                out[k] = name
    return out


def canon(name, amap):
    return amap.get((name or "").strip().lower(), name)


def strip_signs(n):
    """Quita los signos que a veces quedan pegados al nombre al leer una imagen (p. ej. «+Chito» o «• Kiiro»)."""
    return re.sub(r"^[\W_]+|[\W_]+$", "", n) or n


_KNOWN = {"t": 0, "names": set()}


def known_names():
    """Nombres con los que alguien jugó de verdad (en minúsculas): esos se dejan tal cual aunque tengan signos."""
    if time.time() - _KNOWN["t"] > 60:
        names = set()
        try:  # solo lectura y sin db_lock (se usa también dentro de otras consultas)
            con = sqlite3.connect(DB, timeout=30)
            try:
                for r in con.execute("select team0, team1 from duels"):
                    for col in r:
                        names.update(str(n).strip().lower() for n in json.loads(col or "[]"))
            finally:
                con.close()
        except Exception:
            pass
        _KNOWN.update(t=time.time(), names=names)
    return _KNOWN["names"]


def pname(name, amap):
    """Nombre de un participante de torneo: sin signos sueltos al principio o al final y con los alias del ranking."""
    n = str(name or "").strip()
    if n and n.lower() not in amap and n.lower() not in known_names():
        n = strip_signs(n)
    return canon(n, amap)


# ---------------------------------------------------------------- base de datos
def db():
    con = sqlite3.connect(DB, timeout=30)
    con.row_factory = sqlite3.Row
    return con


def init_db():
    os.makedirs(os.path.dirname(DB), exist_ok=True)
    with db_lock, db() as con:
        con.execute("""create table if not exists duels(
            file text primary key, ts integer, team0 text, team1 text,
            winner integer, reason integer, corrected integer, annulled integer default 0)""")
        cols = {r[1] for r in con.execute("pragma table_info(duels)")}
        for col in ("decks0", "decks1"):
            if col not in cols:
                con.execute(f"alter table duels add column {col} text default '[]'")
        if "turns" not in cols:  # turnos del duelo (desempate en torneos); -1 = no se pudo leer
            con.execute("alter table duels add column turns integer")
        con.execute("create table if not exists bad(file text primary key, error text)")
        con.execute("create table if not exists signups(tid text, key text, name text, ts integer, "
                    "primary key(tid, key))")
        con.execute("create table if not exists test_rooms(id integer primary key autoincrement, names text, "
                    "notes text, first_seen integer, last_seen integer)")
        con.execute("create table if not exists rooms(id integer primary key autoincrement, roomid integer, "
                    "names text, best_of integer, first_seen integer, last_seen integer)")
        # torneos creados desde /admin y marcadores puestos a mano (van en la copia de seguridad)
        con.execute("create table if not exists admin_tours(tid text primary key, data text, ts integer)")
        con.execute("create table if not exists tour_scores(tid text, a text, b text, wa integer, wb integer, "
                    "primary key(tid, a, b))")
        if "meet" not in {r[1] for r in con.execute("pragma table_info(tour_scores)")}:
            # 0 = primer cruce de la pareja; 1 = la revancha (llave de perdedores o gran final de la doble eliminación)
            con.execute("alter table tour_scores add column meet integer not null default 0")
        # cambios puntuales pedidos por 4RMAss que el servidor hace una sola vez
        con.execute("create table if not exists tareas(clave text primary key, ts integer, resultado text)")
        con.execute("create table if not exists tour_duels(file text primary key, tid text)")
        # torneos finalizados antes de su fecha de fin (botón «Finalizar torneo»), con su campeón
        con.execute("create table if not exists tour_end(tid text primary key, ts integer, champion text)")
        con.execute("create table if not exists nicks(nick text primary key, main text)")
        # con qué nombre se ve cada jugador (uno de sus nicks); clave: su nombre principal en minúsculas
        con.execute("create table if not exists shown(main text primary key, name text)")
        con.execute("create table if not exists addons_off(code integer primary key)")
        # personajes: tier cambiado desde /admin y cartas que se le agregan a un personaje (lista, .ydk y detección)
        con.execute("create table if not exists tier_set(char text primary key, tier text, base text, ts integer)")
        con.execute("create table if not exists char_cards(char text, cid integer, decks text, section text, "
                    "name text, type integer, ts integer, primary key(char, cid))")
        # nombre cambiado a mano desde /admin (el torneo conserva su id, así no se pierde nada)
        con.execute("create table if not exists tour_names(tid text primary key, name text)")
        # cómo se juega cada torneo (lo escribe 4RMAss) y los puestos finales puestos a mano (formato libre)
        con.execute("create table if not exists tour_rules(tid text primary key, text text)")
        con.execute("create table if not exists tour_manual_places(tid text primary key, names text)")
        # modalidad Robo de cartas: por cada match ganado, el ganador se queda con 1 carta del deck del que perdió
        con.execute("""create table if not exists steals(id integer primary key autoincrement, tid text, mkey text,
            ts integer, winner text, loser text, card integer, wchar text, lchar text, unique(tid, mkey))""")
        # robos de correcciones.json («robos») ya guardados: cada uno entra una sola vez (si se quita desde /admin no vuelve)
        con.execute("create table if not exists steal_imports(clave text primary key, ts integer)")
        # parejas de nombres que jugaron desde la misma conexión y que el admin dijo que no son el mismo jugador
        con.execute("create table if not exists conn_dismiss(a text, b text, primary key(a, b))")


def scan_once():
    if not os.path.isdir(REPLAYS):
        return
    with db_lock, db() as con:
        known = {r[0] for r in con.execute("select file from duels union select file from bad")}
        now = time.time()
        for fn in sorted(os.listdir(REPLAYS)):
            if not fn.endswith(".yrpX"):
                continue
            path = os.path.join(REPLAYS, fn)
            try:
                mtime = os.path.getmtime(path)
            except OSError:
                continue
            if fn not in known and now - mtime > 5:
                try:
                    ts, t0, t1, w, r, d0, d1, turns = parse_replay(path)
                    con.execute("insert into duels(file,ts,team0,team1,winner,reason,decks0,decks1,turns) "
                                "values (?,?,?,?,?,?,?,?,?)",
                                (fn, ts or int(mtime), json.dumps(t0, ensure_ascii=False),
                                 json.dumps(t1, ensure_ascii=False), w, r, json.dumps(d0), json.dumps(d1), turns))
                except Exception as exc:  # repetición rota: se apunta y no se vuelve a intentar
                    con.execute("insert or ignore into bad values (?,?)", (fn, str(exc)[:200]))
            # limpieza de repeticiones viejas (los resultados se quedan en la base de datos)
            if KEEP_DAYS > 0 and now - mtime > KEEP_DAYS * 86400 and fn in known:
                try:
                    os.remove(path)
                except OSError:
                    pass
        # duelos guardados antes de contar los turnos: se leen de su repetición (unos cuantos por vuelta)
        for (fn,) in con.execute("select file from duels where turns is null limit 300").fetchall():
            try:
                turns = parse_replay(os.path.join(REPLAYS, fn))[7]
            except Exception:
                turns = -1
            con.execute("update duels set turns=? where file=?", (turns, fn))
    free_space_cleanup(known)


def free_space_cleanup(known):
    """Las repeticiones se guardan siempre; solo si el disco se está llenando se borran las más antiguas
    (los resultados se quedan en la base de datos)."""
    if MIN_FREE_GB <= 0:
        return
    try:
        free = shutil.disk_usage(REPLAYS).free
    except OSError:
        return
    limit = MIN_FREE_GB * 1024 ** 3
    if free >= limit:
        return
    old = []
    for fn in os.listdir(REPLAYS):
        if fn.endswith(".yrpX") and fn in known:
            path = os.path.join(REPLAYS, fn)
            try:
                old.append((os.path.getmtime(path), os.path.getsize(path), path))
            except OSError:
                pass
    target, removed = limit + 1024 ** 3, 0  # deja 1 GB más de margen
    for _mtime, size, path in sorted(old):
        if free >= target:
            break
        try:
            os.remove(path)
            free += size
            removed += 1
        except OSError:
            pass
    if removed:
        print(f"Disco casi lleno: se borraron las {removed} repeticiones más antiguas", flush=True)


def keep_text():
    if KEEP_DAYS > 0:
        return f"se guardan {KEEP_DAYS} días"
    return "se guardan siempre; solo si el disco del servidor se llena se borran las más antiguas"


def scanner():
    while True:
        try:
            scan_once()
        except Exception as exc:
            print("Error al leer repeticiones:", exc, flush=True)
        time.sleep(20)


LIVE = {"rooms": [], "ts": 0}


def live_rooms():
    """Salas que están en duelo ahora mismo (según la última lectura de la lista de salas)."""
    return list(LIVE["rooms"]) if time.time() - LIVE["ts"] < 30 else []


def lobby_watcher():
    """Mira cada 5 segundos la lista de salas del servidor y apunta qué jugadores están en salas
    cuyas notas dicen «prueba» (o «test», «práctica»): esos duelos no cuentan para el ranking."""
    active = {}
    playing = {}  # (roomid, nombres) -> id en la tabla rooms
    started_at = {}
    warned = False
    while True:
        try:
            with urllib.request.urlopen(LOBBY_URL, timeout=5) as r:
                data = json.loads(r.read().decode("utf-8", "replace"))
            now = int(time.time())
            seen = set()
            seen_play = set()
            live = []
            with db_lock, db() as con:
                for room in data.get("rooms") or []:
                    notes = str(room.get("roomnotes") or "")
                    users = [(str(u.get("name") or "").strip(), int(u.get("pos") or 0)) for u in room.get("users") or []]
                    users = [u for u in users if u[0]]
                    pnames = sorted({u[0].lower() for u in users})
                    if room.get("istart") == "start" and len(pnames) >= 2:
                        pkey = (room.get("roomid"), "|".join(pnames))
                        seen_play.add(pkey)
                        if pkey in playing:
                            con.execute("update rooms set last_seen=? where id=?", (now, playing[pkey]))
                        else:
                            cur = con.execute("insert into rooms(roomid,names,best_of,first_seen,last_seen) values (?,?,?,?,?)",
                                              (pkey[0], pkey[1], int(room.get("best_of") or 1), now, now))
                            playing[pkey] = cur.lastrowid
                            started_at[pkey] = now
                        live.append({"key": pkey, "users": users, "t0": int(room.get("team1") or 1),
                                     "best_of": int(room.get("best_of") or 1), "first_seen": started_at[pkey]})
                    if not TEST_WORDS.search(notes):
                        continue
                    names = sorted({str(u.get("name") or "").strip().lower() for u in room.get("users") or []} - {""})
                    if not names:
                        continue
                    key = (room.get("roomid"), "|".join(names))
                    seen.add(key)
                    if key in active:
                        con.execute("update test_rooms set last_seen=? where id=?", (now, active[key]))
                    else:
                        cur = con.execute("insert into test_rooms(names,notes,first_seen,last_seen) values (?,?,?,?)",
                                          (key[1], notes[:200], now, now))
                        active[key] = cur.lastrowid
            for k in list(active):
                if k not in seen:
                    del active[k]
            for k in list(playing):
                if k not in seen_play:
                    del playing[k]
                    started_at.pop(k, None)
            LIVE["rooms"], LIVE["ts"] = live, time.time()
            warned = False
        except Exception as exc:
            if not warned:
                print("No se pudo leer la lista de salas:", exc, flush=True)
                warned = True
        time.sleep(5)


def load_duels(limit=None):
    with db_lock, db() as con:
        q = "select * from duels order by ts desc"
        if limit:
            q += f" limit {int(limit)}"
        rows = con.execute(q).fetchall()
        tests = [(set(t["names"].split("|")), t["first_seen"], t["last_seen"])
                 for t in con.execute("select names, first_seen, last_seen from test_rooms")]
        rooms = [dict(t) for t in con.execute("select * from rooms where best_of>1 order by first_seen")]
    out = []
    amap = alias_map()
    corr = load_json(CORR, {})
    for r in rows:
        d = dict(r)
        raw = {n.strip().lower() for n in json.loads(d["team0"]) + json.loads(d["team1"])}
        in_test_room = any(names == raw and first - 120 <= d["ts"] <= last + 600 for names, first, last in tests)
        d["raw"] = raw
        d["raw_names"] = [[n.strip().lower() for n in json.loads(d["team0"])], [n.strip().lower() for n in json.loads(d["team1"])]]
        d["team0"] = [canon(n, amap) for n in json.loads(d["team0"])]
        d["team1"] = [canon(n, amap) for n in json.loads(d["team1"])]
        decks = [json.loads(d.get("decks0") or "[]"), json.loads(d.get("decks1") or "[]")]
        d["chars"] = [[CHAR.detect(decks[t][i]) if i < len(decks[t]) else (None, 0)
                       for i in range(len(d["team" + str(t)]))] for t in (0, 1)]
        apply_corrections(d, corr, amap)
        if d["annulled"] == -1:  # restaurado a mano desde /admin: cuenta normal
            d["annulled"] = 0
        d["decks"] = decks
        # cartas que no son del personaje con el que se le reconoció (se avisan en la lista de duelos)
        d["foreign"] = [[CHAR.foreign(d["chars"][t][i][0], decks[t][i] if i < len(decks[t]) else [])
                         for i in range(len(d["team" + str(t)]))] for t in (0, 1)]
        d["final"] = d["corrected"] if d["corrected"] is not None else d["winner"]
        # Si alguien se desconectó o se le cerró el juego, el duelo no cuenta para el ranking
        # (salvo que 4RMAss le ponga un ganador desde /admin)
        d["disconnect"] = d["reason"] == 0x04 and d["corrected"] is None and d["ts"] < DISCONNECT_FREE_UNTIL
        # Duelos jugados en salas de prueba: no cuentan (salvo que 4RMAss les ponga un ganador)
        d["test"] = in_test_room and d["corrected"] is None
        d["self"] = bool({n.lower() for n in d["team0"]} & {n.lower() for n in d["team1"]})
        out.append(d)
    assign_matches(out, rooms)
    return out


def corr_hits(d, entry, amap):
    """¿La corrección de correcciones.json habla de este duelo? Por su archivo, o por la fecha y hora que
    muestra la página («2026-11-28 16:42», hora de Lima) y los jugadores."""
    if entry.get("archivo"):
        return entry["archivo"] == d["file"]
    try:
        t = datetime.strptime(str(entry.get("fecha", "")).strip(), "%Y-%m-%d %H:%M").replace(tzinfo=TZ).timestamp()
    except ValueError:
        return False
    if not (t <= (d["ts"] or 0) < t + 60):  # justo ese minuto, como lo muestra la página
        return False
    names = list(entry.get("jugadores") or []) + ([entry["jugador"]] if entry.get("jugador") else [])
    players = {n.lower() for n in d["team0"] + d["team1"]}
    if not names or not all(canon(n, amap).lower() in players for n in names):
        return False
    if entry.get("ganador"):  # si se indica, también tiene que coincidir quién ganó
        w = d["corrected"] if d["corrected"] is not None else d["winner"]
        if w not in (0, 1) or canon(entry["ganador"], amap).lower() not in {n.lower() for n in d["team" + str(w)]}:
            return False
    return True


def apply_corrections(d, corr, amap):
    """Duelos anulados y personajes puestos a mano en correcciones.json (se actualiza solo desde GitHub)."""
    try:
        for entry in corr.get("anular") or []:
            if d["annulled"] != -1 and corr_hits(d, entry, amap):
                d["annulled"] = 1
        for entry in corr.get("personajes") or []:
            if not entry.get("personaje") or not entry.get("jugador") or not corr_hits(d, entry, amap):
                continue
            who = canon(entry["jugador"], amap).lower()
            for t in (0, 1):
                for i, n in enumerate(d["team" + str(t)]):
                    if n.lower() == who and i < len(d["chars"][t]):
                        d["chars"][t][i] = (str(entry["personaje"]), 100)
    except Exception as exc:
        print("correcciones.json mal escrito:", exc, flush=True)


def assign_matches(duels, rooms):
    """Marca los duelos jugados al mejor de 3 (o 5) en una misma sala como un match. Un match está
    terminado cuando alguien llega a las victorias necesarias o cuando la sala ya se cerró."""
    now = time.time()
    live = {r["key"] for r in live_rooms()}
    for rm in rooms:
        names = set(rm["names"].split("|"))
        ds = sorted((d for d in duels if d["raw"] == names and "match" not in d
                     and rm["first_seen"] - 120 <= d["ts"] <= rm["last_seen"] + 600), key=lambda d: d["ts"])
        if not ds:
            continue
        need = rm["best_of"] // 2 + 1
        still_open = (rm["roomid"], rm["names"]) in live or now - rm["last_seen"] < 60

        def close(group, done):
            mid = group[0]["file"].split(".")[0]
            for i, d in enumerate(group):
                d["match"] = {"id": mid, "n": i + 1, "of": len(group), "done": done,
                              "files": [x["file"] for x in group], "best_of": rm["best_of"]}

        cur, wins = [], Counter()
        for d in ds:
            cur.append(d)
            if d["winner"] in (0, 1):
                for n in d["raw_names"][d["winner"]]:
                    wins[n] += 1
            if wins and max(wins.values()) >= need:
                close(cur, True)
                cur, wins = [], Counter()
        if cur:
            close(cur, not still_open)


def match_files(mid):
    """Repeticiones de un match terminado (o None si no existe o todavía se está jugando)."""
    for d in load_duels():
        m = d.get("match")
        if m and m["id"] == mid:
            return [f for f in m["files"] if replay_exists(f)] if m["done"] else None
    return None


def replay_locked(fn):
    """True si la repetición es de un match que todavía no termina."""
    for d in load_duels():
        if d["file"] == fn:
            m = d.get("match")
            return bool(m and not m["done"])
    return False


DEFAULT_POINTS = {"SSS": 1800, "SS": 1700, "S": 1600, "A+": 1550, "A": 1500, "B": 1450, "C": 1400, "D": 1300}
K_BASE = 32          # cuánto se mueven los puntos en cada duelo
K_TOURNAMENT = 2     # los duelos de torneo valen el doble
START_PLAYER = 1500  # puntos iniciales de cada jugador


TIER_SET_V = {"v": 0, "cache": None}


def tier_overrides():
    """Tiers cambiados desde /admin: {personaje: (tier, el que tenía tiers.json al cambiarlo)}."""
    if TIER_SET_V["cache"] is None or TIER_SET_V["cache"][0] != TIER_SET_V["v"]:
        try:
            con = db()  # solo lectura: sin db_lock (se puede llamar desde cualquier parte)
            try:
                rows = {r["char"]: (r["tier"], r["base"] or "") for r in con.execute("select * from tier_set")}
            finally:
                con.close()
        except Exception:
            return {}
        TIER_SET_V["cache"] = (TIER_SET_V["v"], rows)
    return TIER_SET_V["cache"][1]


def tiers_json():
    """tiers.json con los tiers cambiados desde /admin. Si después se cambia ese personaje en tiers.json
    (en GitHub), vale lo de tiers.json."""
    data = load_json(TIERS, {})
    chars = dict(data.get("personajes") or {})
    for char, (tier, base) in tier_overrides().items():
        if (chars.get(char) or "") == base:
            chars[char] = tier
    data["personajes"] = chars
    return data


def tiers_info():
    data = tiers_json()
    points = dict(DEFAULT_POINTS)
    points.update({k: v for k, v in (data.get("puntos") or {}).items() if isinstance(v, (int, float))})
    default = data.get("por_defecto", "B")
    chars = data.get("personajes") or {}

    def tier(char):
        t = chars.get(char, default)
        return t if t in points else default

    return tier, points, default


def parse_day(s, end=False):
    d = datetime.strptime(s, "%Y-%m-%d").replace(tzinfo=TZ)
    if end:
        d += timedelta(days=1)
    return d.timestamp()


FORMAT_LABELS = {"liga": "Liga", "eliminacion": "Eliminación directa", "grupos": "Fase de grupos",
                 "grupos+eliminacion": "Fase de grupos y eliminatoria", "champions": "Formato Champions",
                 "libre": "Formato libre", "doble": "Doble eliminación"}


def norm_format(f):
    f = str(f or "").lower()
    if "champ" in f:
        return "champions"
    if "libre" in f:
        return "libre"
    if "doble" in f or "double" in f:
        return "doble"
    if "grup" in f and "elim" in f:
        return "grupos+eliminacion"
    if "grup" in f:
        return "grupos"
    if "elim" in f:
        return "eliminacion"
    return "liga"


def slug(text):
    return re.sub(r"[^a-z0-9]+", "-", text.lower()).strip("-") or "torneo"


def load_signups(tid):
    try:
        with db_lock, db() as con:
            return [r[0] for r in con.execute("select name from signups where tid=? order by ts", (tid,))]
    except Exception:
        return []


def split_team(entry):
    """«Sky&Syrus» o «Kaiser & Coco» -> ['Sky', 'Syrus']."""
    return [p.strip() for p in re.split(r"\s*&\s*", str(entry)) if p.strip()]


EDITION_RE = re.compile(r"\s*\((\d+)\.ª edición\)\s*$", re.I)


def base_name(name):
    """«Copa Anime (3.ª edición)» -> «Copa Anime»."""
    return EDITION_RE.sub("", str(name or "")).strip()


def edition_of(name):
    m = EDITION_RE.search(str(name or ""))
    return int(m.group(1)) if m else 0


def with_edition(base, n):
    return f"{base} ({n}.ª edición)"


def load_tour_names():
    try:
        with db_lock, db() as con:
            return {r[0]: r[1] for r in con.execute("select tid, name from tour_names")}
    except Exception:
        return {}


def repeated_names(tours):
    """{nombre base en minúsculas: [torneos con ese nombre, del más antiguo al más nuevo]} (solo los repetidos)."""
    groups = {}
    for t in sorted(tours, key=lambda t: t["start"]):
        groups.setdefault(base_name(t["name"]).lower(), []).append(t)
    return {k: v for k, v in groups.items() if len(v) > 1}


def admin_rename_tour(tid, new):
    new = re.sub(r"\s+", " ", str(new or "")).strip()[:70]
    t = next((x for x in tournaments_info() if x["id"] == tid), None)
    if not t:
        return "⚠ No encontré ese torneo."
    if not new:
        return "⚠ Escribe el nombre nuevo."
    with db_lock, db() as con:
        con.execute("insert or replace into tour_names(tid, name) values(?,?)", (tid, new))
    return f"✅ «{t['name']}» ahora se llama «{new}»."


def admin_number_editions(key):
    """Pone «(1.ª edición)», «(2.ª edición)»… a los torneos que tienen el mismo nombre, por fecha de inicio."""
    group = repeated_names(tournaments_info()).get(str(key or "").lower())
    if not group:
        return "⚠ Ya no hay torneos repetidos con ese nombre."
    base = base_name(group[0]["name"])
    with db_lock, db() as con:
        for i, t in enumerate(group, 1):
            con.execute("insert or replace into tour_names(tid, name) values(?,?)", (t["id"], with_edition(base, i)))
    return f"✅ Listo: {len(group)} torneos «{base}» numerados del 1.ª al {len(group)}.ª edición, por fecha."


def admin_names_html(tours):
    """Cambiar el nombre de cualquier torneo (también los terminados) y numerar las ediciones repetidas."""
    rep_html = ""
    for key, group in repeated_names(tours).items():
        if [edition_of(t["name"]) for t in group] == list(range(1, len(group) + 1)):
            continue  # ya están numerados en orden
        names = " · ".join(f'«{html.escape(t["name"])}» ({html.escape(t["start_txt"])})' for t in group)
        rep_html += (f'<div class="duel"><b>⚠ Nombre repetido: {html.escape(base_name(group[0]["name"]))}</b>'
                     f'<div class="muted">{names}</div><form method="post" action="/admin">'
                     f'<input type="hidden" name="f" value="{html.escape(key)}"><button name="a" value="numerar">'
                     f'🔢 Numerar ediciones (1.ª, 2.ª…) por fecha</button></form></div>')
    rows = "".join(
        f'<div class="duel"><a href="/torneo{q(id=t["id"])}"><b>{html.escape(t["name"])}</b></a>'
        f'<div class="muted">{html.escape(t["start_txt"])} al {html.escape(t["end_txt"])} · {html.escape(t["state"])}</div>'
        f'<form method="post" action="/admin" class="score"><input type="hidden" name="f" value="{html.escape(t["id"])}">'
        f'<input name="nombre" value="{html.escape(t["name"])}" maxlength="70" style="width:min(320px,100%)">'
        f'<button name="a" value="renombrar">Guardar nombre</button></form></div>'
        for t in sorted(tours, key=lambda t: -t["start"]))
    return (f'<h2 id="nombres">✏️ Nombre y edición de los torneos</h2><p class="sub">Puedes cambiarle el nombre a '
            f'cualquier torneo, también a los que ya terminaron. Si creas un torneo con un nombre que ya existe, se le '
            f'agrega solo su número de edición (por ejemplo «(2.ª edición)»).</p>{rep_html}'
            f'<details class="tours"><summary>Ver todos los torneos ({len(tours)})</summary>{rows}</details>')


def load_tour_texts():
    """({id: cómo se juega}, {id: [puestos finales puestos a mano]})."""
    rules, places = {}, {}
    try:
        with db_lock, db() as con:
            rules = {r[0]: r[1] for r in con.execute("select tid, text from tour_rules")}
            places = {r[0]: json.loads(r[1]) for r in con.execute("select tid, names from tour_manual_places")}
    except Exception:
        pass
    return rules, places


def admin_tour_rules(tid, text):
    text = str(text or "").strip()[:4000]
    with db_lock, db() as con:
        if text:
            con.execute("insert or replace into tour_rules(tid, text) values(?,?)", (tid, text))
        else:
            con.execute("delete from tour_rules where tid=?", (tid,))
    return "✅ Guardé cómo se juega este torneo." if text else "✅ Quité la explicación del torneo."


def admin_tour_manual_places(tid, text):
    t = next((x for x in tournaments_info() if x["id"] == tid), None)
    if not t:
        return "⚠ No encontré ese torneo."
    amap = alias_map()
    names, bad = [], []
    for line in str(text or "").splitlines():
        n = re.sub(r"^\s*\d+\s*(?:[.º°ª)\-]+\s*|\s+)", "", line).strip()  # «1. Crash» o «1.º Crash» -> «Crash»
        if not n:
            continue
        u = next((x for x in t["everyone"] if x.lower() == pname(n, amap).lower()), None)
        (names if u else bad).append(u or n)
    if bad:
        return "⚠ No son participantes de este torneo: " + ", ".join(bad)
    if len({n.lower() for n in names}) != len(names):
        return "⚠ Hay un jugador repetido en los puestos."
    with db_lock, db() as con:
        if names:
            con.execute("insert or replace into tour_manual_places(tid, names) values(?,?)",
                        (tid, json.dumps(names, ensure_ascii=False)))
        else:
            con.execute("delete from tour_manual_places where tid=?", (tid,))
    return (f"✅ Puestos guardados: 1.º {names[0]}" + (f", 2.º {names[1]}" if len(names) > 1 else "")
            + (f", 3.º {names[2]}" if len(names) > 2 else "") + "…") if names else "✅ Quité los puestos puestos a mano."


def load_steals():
    """{id del torneo: [robos en orden]} de los torneos con la modalidad Robo de cartas."""
    out = {}
    try:
        with db_lock, db() as con:
            con.row_factory = sqlite3.Row
            for r in con.execute("select * from steals order by ts, id"):
                out.setdefault(r["tid"], []).append(dict(r))
    except Exception:
        pass
    return out


def card_label(cid):
    n = card_names().get(int(cid))
    if not n:
        n = (load_json(DECKS, {}).get("nombres") or {}).get(str(cid))
    if not n:  # cartas del server que no están en cartas.json ni en decks.json: su nombre de la base de cartas
        if not CARD_INDEX.info:
            CARD_INDEX.load()
        n = (CARD_INDEX.info.get(int(cid)) or (None, None))[0]
    return n or f"Carta {cid}"


def tour_matches(t, duels):
    """Partidas ganadas en un torneo: un match (al mejor de 3 en la misma sala) o un duelo suelto.
    [{key, ts, winner, loser, wchar, lchar, score, deck}] — deck: el deck del que perdió en su último duelo."""
    groups = {}
    for d in duels:
        if d.get("tour") is None or d["tour"]["id"] != t["id"] or not valid_duel(d):
            continue
        key = d["match"]["id"] if d.get("match") else d["file"]
        groups.setdefault(key, []).append(d)
    out = []
    for key, ds in groups.items():
        ds.sort(key=lambda d: d["ts"])
        wins = Counter()
        for d in ds:
            if d["final"] in (0, 1):
                wins[" & ".join(d["team" + str(d["final"])])] += 1
        if not wins:
            continue
        last = ds[-1]
        sides = [" & ".join(last["team0"]), " & ".join(last["team1"])]
        if wins[sides[0]] == wins[sides[1]]:
            continue  # todavía empatados (el match no terminó)
        w = 0 if wins[sides[0]] > wins[sides[1]] else 1
        if last.get("match") and not last["match"]["done"]:
            continue
        chars = [last["chars"][x][0][0] if last["chars"][x] else None for x in (0, 1)]
        deck = last.get("decks", [[], []])[1 - w]
        out.append({"key": key, "ts": last["ts"], "winner": sides[w], "loser": sides[1 - w],
                    "wchar": chars[w], "lchar": chars[1 - w], "score": f"{wins[sides[w]]}-{wins[sides[1 - w]]}",
                    "deck": deck[0] if deck else []})
    return sorted(out, key=lambda m: -m["ts"])


def without_stolen(deck, stolen):
    """El deck sin las copias robadas: de cada carta robada se quitan tantas copias como veces se robó."""
    left = Counter(stolen or {})
    out = []
    for c in deck:
        if left.get(c, 0) > 0:
            left[c] -= 1
        else:
            out.append(c)
    return out


def robo_rules_text():
    return ("Modalidad Robo de cartas: todos empiezan con el deck inicial de su personaje (el del apartado Decks). "
            "Por cada match que gana, el ganador se queda con 1 copia de 1 carta del deck del que perdió (no con todas "
            "las copias de esa carta) y la suma al deck de su personaje; el que perdió se queda con una copia menos. "
            "Las cartas robadas solo valen en este torneo.")


def robo_html(t):
    """Registro de robos de un torneo con la modalidad Robo de cartas (página pública del torneo)."""
    pc = t["pchars"]
    rows = "".join(
        f'<div class="tline">🃏 <b>{html.escape(x["winner"])}</b>{" (" + html.escape(x["wchar"]) + ")" if x["wchar"] else ""} '
        f'le robó <b>«{html.escape(card_label(x["card"]))}»</b> a <b>{html.escape(x["loser"])}</b>'
        f'{" (" + html.escape(x["lchar"]) + ")" if x["lchar"] else ""}'
        f'<span class="muted"> · {datetime.fromtimestamp(x["ts"], TZ).strftime("%d/%m %H:%M")}</span></div>'
        for x in reversed(t["steals"])) or '<p class="sub">Todavía no hay robos anotados.</p>'
    won, lost = {}, {}
    for x in t["steals"]:
        won.setdefault(x["winner"].lower(), []).append(x["card"])
        lost.setdefault(x["loser"].lower(), []).append(x["card"])
    people = []
    for u in sorted(t["everyone"], key=str.lower):
        k = u.lower()
        if k not in won and k not in lost:
            continue
        g = ", ".join(f"«{html.escape(card_label(c))}»" for c in won.get(k, [])) or "—"
        l_ = ", ".join(f"«{html.escape(card_label(c))}»" for c in lost.get(k, [])) or "—"
        people.append(f'<div class="duel"><b>{avatar(pc.get(k))}{html.escape(u)}</b>'
                      f'<div class="tline">➕ Ganó: {g}</div><div class="tline">➖ Perdió: {l_}</div></div>')
    people_html = (f'<details class="tours"><summary>Cartas ganadas y perdidas de cada uno</summary>{"".join(people)}</details>'
                   if people else "")
    return (f'<h2>🃏 Robo de cartas</h2><p class="sub">{html.escape(robo_rules_text())}</p>'
            f'<p class="sub"><a href="/decks">Ver los decks iniciales de los personajes</a></p>{rows}{people_html}')


BLANK_GIF = "data:image/gif;base64,R0lGODlhAQABAIAAAAAAAP///yH5BAEAAAAALAAAAAABAAEAAAIBRAA7"  # imagen vacía


def card_pic_tag(cid):
    """Imagen de una carta: la de pics/ del repositorio del server o, si no está, la de pics-edopro."""
    urls = [u.format(int(cid)) for u in PIC_URLS]
    nxt = "".join(f"if(!this.dataset.k){{this.dataset.k=1;this.src='{u}';return}}" for u in urls[1:2])
    return (f'<img src="{urls[0]}" loading="lazy" alt="" '
            f'onerror="{nxt}this.onerror=null;this.src=\'{BLANK_GIF}\';this.classList.add(\'nopic\')">')


def steal_pick(cid, n, first=False):
    """Una carta del deck del que perdió, para elegirla tocando su imagen."""
    name = html.escape(card_label(cid))
    return (f'<label class="cpick" title="{name}"><input type="radio" name="carta" value="{cid}"'
            f'{" required" if first else ""}>{card_pic_tag(cid)}'
            f'{f"<b class=cnum>×{n}</b>" if n > 1 else ""}<span>{name}</span></label>')


def admin_robo_html(duels, tours):
    """Anotar qué carta robó cada ganador (modalidad Robo de cartas)."""
    now = time.time()
    rts = [t for t in sorted(tours, key=lambda t: -t["start"]) if t["robo"] and t["end"] > now - 60 * 86400]
    if not rts:
        return ('<h2 id="robos">🃏 Robo de cartas</h2><p class="sub">No hay torneos con la modalidad Robo de cartas. '
                'Para usarla, marca «Modalidad 🃏 Robo de cartas» al crear el torneo (sirve con cualquier formato).</p>')
    parts = []
    for t in rts:
        done = {x["mkey"]: x for x in t["steals"]}
        repo = [x for x in t["steals"] if str(x["mkey"]).startswith("repo:")]  # anotados en correcciones.json
        lost = {}
        for x in t["steals"]:
            lost.setdefault(x["loser"].lower(), Counter())[x["card"]] += 1
        items = []
        for m in tour_matches(t, duels):
            when = datetime.fromtimestamp(m["ts"], TZ).strftime("%d/%m %H:%M")
            head = (f'<b>{html.escape(m["winner"])}</b>{" (" + html.escape(m["wchar"]) + ")" if m["wchar"] else ""} ganó a '
                    f'<b>{html.escape(m["loser"])}</b>{" (" + html.escape(m["lchar"]) + ")" if m["lchar"] else ""}'
                    f'<span class="muted"> · {m["score"]} · {when}</span>')
            x = done.get(m["key"])
            if not x:  # robo de ese match anotado en correcciones.json
                x = next((y for y in repo if y["winner"].lower() == m["winner"].lower()
                          and y["loser"].lower() == m["loser"].lower()), None)
                if x:
                    repo.remove(x)
            if x:
                items.append(f'<div class="duel">{head}<div class="tline">🃏 Robó <b>«{html.escape(card_label(x["card"]))}»</b></div>'
                             f'<form method="post" action="/admin"><input type="hidden" name="f" value="{x["id"]}">'
                             f'<button class="r" name="a" value="robo_quitar">Quitar este robo</button></form></div>')
                continue
            cnt = Counter(m["deck"])
            opts = "".join(steal_pick(c, n, i == 0)
                           for i, (c, n) in enumerate(sorted(cnt.items(), key=lambda kv: card_label(kv[0]).lower())))
            if not opts:
                items.append(f'<div class="duel">{head}<div class="muted">No se pudo leer el deck del que perdió.</div></div>')
                continue
            hidden = "".join(f'<input type="hidden" name="{k}" value="{html.escape(str(v or ""))}">' for k, v in
                             (("tid", t["id"]), ("mkey", m["key"]), ("ganador", m["winner"]), ("perdedor", m["loser"]),
                              ("pg", m["wchar"]), ("pp", m["lchar"]), ("ts", m["ts"])))
            items.append(f'<div class="duel">{head}<form method="post" action="/admin" class="score">{hidden}'
                         f'<div class="cpicks">{opts}</div><button name="a" value="robo">🃏 Anotar robo</button></form></div>')
        for x in repo:  # robos de correcciones.json sin su duelo en la página
            items.append(f'<div class="duel"><b>{html.escape(x["winner"])}</b> ganó a <b>{html.escape(x["loser"])}</b>'
                         f'<span class="muted"> · sin duelo (anotado en correcciones.json)</span><div class="tline">🃏 Robó '
                         f'<b>«{html.escape(card_label(x["card"]))}»</b></div><form method="post" action="/admin">'
                         f'<input type="hidden" name="f" value="{x["id"]}"><button class="r" name="a" '
                         f'value="robo_quitar">Quitar este robo</button></form></div>')
        body = "".join(items) or '<p class="sub">Todavía no hay matches terminados en este torneo.</p>'
        parts.append(f'<details class="tours"{" open" if t["state"] != "Terminado" else ""}><summary>'
                     f'{html.escape(t["name"])} · {html.escape(t["state"])} · {len(t["steals"])} robo(s)</summary>{body}</details>')
    warn = "".join(f'<div class="muted"><span class="warn">⚠ correcciones.json</span> {html.escape(x)}</div>'
                   for x in REPO_STEAL_ISSUES)
    return (f'<h2 id="robos">🃏 Robo de cartas</h2><p class="sub">Por cada match ganado, elige la carta del deck del que '
            f'perdió que se llevó el ganador. Quedan anotadas en la página del torneo.</p>{warn}{"".join(parts)}')


REPO_STEAL_ISSUES = []  # robos de correcciones.json que no se pudieron anotar (se avisa en /admin)


def import_repo_steals():
    """Robos anotados en correcciones.json («robos»): para los matches que no se pueden anotar desde /admin (p. ej. si
    falta el duelo). Cada uno se guarda una sola vez en la base de datos, como si se hubiera anotado desde /admin.
    «torneo» vacío = el torneo con Robo de cartas que está en curso y tiene a los dos jugadores."""
    entries = [e for e in (load_json(CORR, {}).get("robos") or [])
               if isinstance(e, dict) and str(e.get("clave") or "").strip()]
    issues = []
    if entries:
        with db_lock, db() as con:
            done = {r[0] for r in con.execute("select clave from steal_imports")}
        todo = [e for e in entries if str(e["clave"]).strip() not in done]
        if todo:
            amap = alias_map()
            key = lambda n: pname(str(n or ""), amap).lower()
            tours = tournaments_info()
            now = time.time()
            for e in todo:
                clave = str(e["clave"]).strip()
                w, l = key(e.get("ganador")), key(e.get("perdedor"))
                try:
                    card = int(e.get("carta"))
                except (TypeError, ValueError):
                    issues.append(f"«{clave}»: falta el número de la carta.")
                    continue
                want = str(e.get("torneo") or "").strip().lower()
                cands = [t for t in tours if t["robo"] and {w, l} <= {key(u) for u in t["everyone"]}
                         and ((want in (t["name"].lower(), t["id"].lower())) if want else t["start"] <= now < t["end"])]
                if len(cands) != 1:
                    issues.append(f"«{clave}»: " + ("no encontré un torneo con Robo de cartas en curso donde jueguen "
                                                    f"{e.get('ganador')} y {e.get('perdedor')}." if not cands else
                                                    "hay más de un torneo posible; escribe su nombre en «torneo»."))
                    continue
                t = cands[0]
                unit = {key(u): u for u in t["everyone"]}
                ts = int(now)
                if str(e.get("fecha") or "").strip():
                    try:
                        ts = int(datetime.strptime(str(e["fecha"]).strip(), "%Y-%m-%d %H:%M").replace(tzinfo=TZ).timestamp())
                    except ValueError:
                        pass
                pc = t.get("pchars") or {}
                with db_lock, db() as con:
                    con.execute("insert or ignore into steals(tid, mkey, ts, winner, loser, card, wchar, lchar) "
                                "values(?,?,?,?,?,?,?,?)", (t["id"], "repo:" + clave, ts, unit[w], unit[l], card,
                                                            pc.get(unit[w].lower(), ""), pc.get(unit[l].lower(), "")))
                    con.execute("insert or ignore into steal_imports(clave, ts) values(?,?)", (clave, int(now)))
                print(f"Robo anotado desde correcciones.json: {unit[w]} le robó {card} a {unit[l]} ({t['name']})", flush=True)
    REPO_STEAL_ISSUES[:] = issues


def admin_add_steal(form):
    g = lambda k: (form.get(k) or [""])[0].strip()
    try:
        card, ts = int(g("carta")), int(float(g("ts") or 0))
    except ValueError:
        return "⚠ Elige la carta que robó."
    if not g("tid") or not g("mkey") or not g("ganador") or not g("perdedor"):
        return "⚠ Faltan datos del match."
    with db_lock, db() as con:
        con.execute("insert or replace into steals(tid, mkey, ts, winner, loser, card, wchar, lchar) values(?,?,?,?,?,?,?,?)",
                    (g("tid"), g("mkey"), ts or int(time.time()), g("ganador"), g("perdedor"), card, g("pg"), g("pp")))
    return f"✅ Anotado: {g('ganador')} le robó «{card_label(card)}» a {g('perdedor')}."


def admin_del_steal(sid):
    with db_lock, db() as con:
        con.execute("delete from steals where id=?", (sid,))
    return "✅ Robo quitado."


def load_admin_tours():
    """Torneos creados desde la página de administración (con la imagen de participantes)."""
    try:
        with db_lock, db() as con:
            rows = con.execute("select data from admin_tours order by ts").fetchall()
        return [json.loads(r[0]) for r in rows]
    except Exception:
        return []


def load_tour_scores():
    """{id del torneo: {(a, b): (victorias de a, victorias de b, cruce)}} puestos a mano por el admin."""
    out = {}
    try:
        with db_lock, db() as con:
            for r in con.execute("select tid, a, b, wa, wb, meet from tour_scores"):
                out.setdefault(r[0], {})[(r[1], r[2])] = (int(r[3]), int(r[4]), int(r[5] or 0))
    except Exception:
        pass
    return out


def load_tour_end():
    """{id del torneo: (momento en que se finalizó, campeón)} puestos con el botón «Finalizar torneo»."""
    try:
        with db_lock, db() as con:
            return {r[0]: (int(r[1]), r[2] or "") for r in con.execute("select tid, ts, champion from tour_end")}
    except Exception:
        return {}


def load_tour_duels():
    """{archivo del duelo: id del torneo} elegido a mano por el admin ("" = ese duelo no es de torneo)."""
    try:
        with db_lock, db() as con:
            return {r[0]: r[1] or "" for r in con.execute("select file, tid from tour_duels")}
    except Exception:
        return {}


_CHAR_ALIAS = {"mtime": None, "map": {}}


def char_alias(name):
    """Nombre del personaje según los alias de tiers.json (p. ej. «Astro» -> «Aster»)."""
    n = str(name or "").strip()
    try:
        mt = os.path.getmtime(TIERS)
    except OSError:
        mt = None
    if mt != _CHAR_ALIAS["mtime"]:
        _CHAR_ALIAS.update(mtime=mt, map={str(k).strip().lower(): str(v).strip()
                                          for k, v in (tiers_json().get("alias") or {}).items()})
    al = _CHAR_ALIAS["map"]
    m = re.match(r"(.*?)(\s*(?:\(manga\)|\(anime\)|manga|anime|\sm|\sa))?$", n, re.I)
    base, suf = (m.group(1), m.group(2) or "") if m else (n, "")
    return al[base.lower()] + suf if base.lower() in al else n


def char_key(x):
    x = char_alias(x).lower().strip()
    manga = bool(re.search(r"(\(manga\)|\smanga|\sm)$", x))
    x = re.sub(r"\s*(\(manga\)|\(anime\)|manga|anime|\sm|\sa)$", "", x)
    return re.sub(r"[^a-z0-9]", "", x), manga


_KNOWN_CHARS = {"t": 0, "keys": set()}


def known_char_keys():
    """Personajes que existen (los de los decks y los de tiers.json), como los compara char_key."""
    if time.time() - _KNOWN_CHARS["t"] > 60:
        try:
            with CHAR.lock:
                names = {c for c, _k in CHAR.decks}
        except Exception:
            names = set()
        names |= set((tiers_json().get("personajes") or {}).keys())
        _KNOWN_CHARS.update(t=time.time(), keys={char_key(n)[0] for n in names if n})
    return _KNOWN_CHARS["keys"]


def char_match(want, got):
    """«Chazz A» = Chazz, «Jack M» = Jack Atlas (Manga), «Howard x Mill» = Howard X Miller, «Jesee» = Jesse."""
    import difflib
    (a, ma), (b, mb) = char_key(want), char_key(got)
    if not a or not b or ma != mb:
        return False
    if a == b:
        return True
    if a in known_char_keys():  # nombre exacto de un personaje: no se confunde con otro parecido (Aster ≠ Alister)
        return False
    if (min(len(a), len(b)) >= 4 and (a.startswith(b) or b.startswith(a))):
        return True
    return difflib.SequenceMatcher(None, a, b).ratio() >= 0.8


def chars_ok(t, d):
    """En los torneos con personaje anotado para cada jugador, el duelo cuenta solo si cada uno usó el suyo."""
    pc = t.get("pchars") or {}
    if not pc:
        return True
    for s in (0, 1):
        for i, n in enumerate(d["team" + str(s)]):
            want = pc.get(n.lower())
            if not want:
                continue
            got = d["chars"][s][i][0] if i < len(d["chars"][s]) else None
            if not got or not char_match(want, got):
                stolen = (t.get("stolen_by") or {}).get(n.lower()) if t.get("robo") else None
                deck = d["decks"][s][i] if stolen and i < len(d.get("decks", [[], []])[s]) else None
                if deck:  # se vuelve a reconocer sin las copias que robó en este torneo (1 por robo)
                    got = CHAR.detect(without_stolen(deck, stolen))[0]
                    if got and char_match(want, got):
                        continue
                return False
    return True


def tour_reasons(d, choosable):
    """Por qué un duelo no cuenta para los torneos donde está anotado alguno de sus jugadores (para /admin)."""
    out = []
    sides = [frozenset(n.lower() for n in d["team" + str(x)]) for x in (0, 1)]
    for t in choosable:
        ins = [sides[0] in t["unit_of"], sides[1] in t["unit_of"]]
        if not any(ins):
            continue
        name = html.escape(t["name"])
        if all(ins):
            why = []
            if d.get("test") or d.get("disconnect") or d.get("annulled") or d.get("self"):
                why.append("este duelo no cuenta para el ranking (prueba, desconexión o anulado)")
            elif not t["start"] <= d["ts"] < t["end"]:
                why.append("se jugó fuera de las fechas del torneo")
            else:
                for x in (0, 1):
                    for i, n in enumerate(d["team" + str(x)]):
                        want = (t.get("pchars") or {}).get(n.lower())
                        got = d["chars"][x][i][0] if i < len(d["chars"][x]) else None
                        if want and not (got and char_match(want, got)):
                            why.append(f"{html.escape(n)} está anotado con «{html.escape(want)}» pero jugó con "
                                       f"«{html.escape(got)}»" if got else
                                       f"{html.escape(n)} está anotado con «{html.escape(want)}» y no reconozco su deck")
            if why:
                out.append(f'<div class="muted">No cuenta para «{name}»: {"; ".join(why)}. Si igual quieres que cuente, '
                           f'elígelo en el menú de abajo.</div>')
            continue
        miss = d["team0"] if not ins[0] else d["team1"]
        if len(miss) != 1:
            out.append(f'<div class="muted">No cuenta para «{name}»: {html.escape(" & ".join(miss))} no está anotado.</div>')
            continue
        known = {n.lower() for x in (0, 1) for n in d["team" + str(x)]}
        opts = "".join(f'<option value="{html.escape(p)}">{html.escape(p)}</option>' for p in t["everyone"]
                       if p.lower() not in known)
        out.append(f'<form class="score" method="post" action="/admin"><input type="hidden" name="a" value="nick_add">'
                   f'<input type="hidden" name="nick" value="{html.escape(miss[0])}"><span class="muted">No cuenta para '
                   f'«{name}»: «{html.escape(miss[0])}» no está anotado. ¿Quién es en el torneo?</span>'
                   f'<select name="main">{opts}</select><button>Es él</button></form>')
    return "".join(out)


def tournaments_info():
    out = []
    amap = alias_map()
    scores = load_tour_scores()
    ends = load_tour_end()
    renamed = load_tour_names()
    steals = load_steals()
    rules_db, places_db = load_tour_texts()
    for t in (load_json(TOURN, {}).get("torneos") or []) + load_admin_tours():
        try:
            unit_of = {}   # frozenset(miembros en minúsculas) -> nombre del jugador o del equipo
            members_of = {}

            def unit(entry):
                members = [pname(m, amap) for m in split_team(entry)]
                if not members:
                    return None
                disp = "&".join(members)
                unit_of[frozenset(m.lower() for m in members)] = disp
                members_of[disp] = members
                return disp

            open_ = bool(t.get("inscripcion"))
            tid = slug(str(t.get("nombre") or "Torneo")) + "-" + str(t["inicio"])
            signups = load_signups(tid) if open_ else []
            # un lugar vacío ("") en las llaves es un pase directo para el rival
            seeds = [u for u in (BYE if not str(p).strip() else unit(p) for p in t.get("participantes") or [])
                     if u is not None]
            groups = {str(g): [u for u in (unit(p) for p in members) if u]
                      for g, members in (t.get("grupos") or {}).items()}
            if open_ and not [u for u in seeds if u != BYE] and not groups:  # sin lista fija: juegan los inscritos
                seeds = [u for u in (unit(p) for p in signups) if u]
            units = [u for u in seeds if u != BYE] + [u for members in groups.values() for u in members
                                                      if u not in seeds]
            fixtures = []  # formato Champions: cruces sorteados de la fase liga
            for pair in t.get("cruces") or []:
                if isinstance(pair, (list, tuple)) and len(pair) == 2:
                    a_, b_ = unit(pair[0]), unit(pair[1])
                    if a_ and b_ and a_.lower() != b_.lower():
                        fixtures.append((a_, b_))
            fmt = norm_format(t.get("formato"))
            ko = t.get("inicio_eliminacion")
            name = renamed.get(tid) or str(t.get("nombre") or "Torneo")
            label = str(t.get("tipo") or FORMAT_LABELS[fmt])
            end = parse_day(t.get("fin") or t["inicio"], end=True)
            end_txt = t.get("fin") or t["inicio"]
            champion = pname(str(t.get("campeon") or "").strip(), amap)
            early = ends.get(tid)  # finalizado con el botón «Finalizar torneo»
            if early:
                if early[0] < end:
                    end = early[0]
                    end_txt = datetime.fromtimestamp(end, TZ).strftime("%Y-%m-%d")
                if early[1]:
                    champion = pname(early[1], amap)
            # robos con el nombre con el que se ve ahora cada jugador (aunque se anotaran con otro de sus nicks)
            tsteals = [dict(x, winner=pname(x["winner"], amap), loser=pname(x["loser"], amap))
                       for x in steals.get(tid, [])]
            out.append({
                "name": name,
                "id": tid,
                "start": parse_day(t["inicio"]),
                "end": end,
                "early": bool(early),
                "start_txt": t["inicio"], "end_txt": end_txt,
                "seeds": seeds,
                "everyone": units,
                "unit_of": unit_of,
                "teams": any(len(m) > 1 for m in members_of.values()),
                "players": {m.lower() for ms in members_of.values() for m in ms},
                "groups": groups,
                "fixtures": fixtures,
                "pots": [[pname(str(x), amap) for x in pot] for pot in t.get("bombos") or []],
                "per_player": int(t.get("partidos_por_jugador") or 0),
                "qualify": max(1, int(t.get("clasifican") or 2)),
                "ko_start": parse_day(ko) if ko else None,
                "ko_txt": ko or "",
                "champion": champion or next((x for x in units if x.lower() == pname(str(places_db.get(tid, [""])[0]), amap).lower()), "") if places_db.get(tid) else champion,
                "bonus": float(t.get("bono_campeon") or 0),
                "format": fmt,
                "label": label,
                "category": str(t.get("categoria") or "").strip() or label,
                "robo": bool(t.get("robo")),  # modalidad Robo de cartas (se le puede dar a cualquier torneo)
                "rules": rules_db.get(tid, str(t.get("reglas") or "")).strip(),
                "manual_places": [u for u in (next((x for x in units if x.lower() == pname(str(n), amap).lower()), None)
                                              for n in places_db.get(tid, [])) if u],
                "steals": tsteals,
                # copias robadas de cada carta (cada robo es 1 copia)
                "stolen_by": {k: Counter(x["card"] for x in tsteals if x["winner"].lower() == k)
                              for k in {x["winner"].lower() for x in tsteals}},
                "open": open_,
                "signups": signups,
                "bo": max(1, int(t.get("al_mejor_de") or 1)),
                # doble eliminación: gran final con desempate (opcional) y enfrentamientos de perdedores puestos a mano
                "gf_reset": bool(t.get("desempate_final")),
                "lb_order": {str(k): [str(x) for x in v] for k, v in (t.get("orden_perdedores") or {}).items()
                             if isinstance(v, list)},
                "admin": bool(t.get("_admin")),
                "pchars": {pname(str(k), amap).lower(): char_alias(v) for k, v in (t.get("personajes") or {}).items() if v},
                "scores": {(pname(a, amap).lower(), pname(b, amap).lower()): v
                           for (a, b), v in scores.get(tid, {}).items()},
            })
        except Exception as exc:
            print("Torneo mal escrito en torneos.json:", exc, flush=True)
    return out


def valid_duel(d):
    return not (d["annulled"] or d["self"] or d.get("disconnect") or d.get("test") or d["final"] not in (0, 1, 2)
                or not d["team0"] or not d["team1"])


def expected(a, b):
    return 1 / (1 + 10 ** ((b - a) / 400))


# ---------------------------------------------------------------- temporadas (año con 2 semestres)
def period_bounds(key):
    if key == "todo":
        return None, None
    m = re.fullmatch(r"(\d{4})(?:-([12]))?", key or "")
    if not m:
        return None
    y = int(m.group(1))
    if m.group(2) is None:
        a, b = datetime(y, 1, 1, tzinfo=TZ), datetime(y + 1, 1, 1, tzinfo=TZ)
    elif m.group(2) == "1":
        a, b = datetime(y, 1, 1, tzinfo=TZ), datetime(y, 7, 1, tzinfo=TZ)
    else:
        a, b = datetime(y, 7, 1, tzinfo=TZ), datetime(y + 1, 1, 1, tzinfo=TZ)
    return a.timestamp(), b.timestamp()


def current_period():
    now = datetime.now(TZ)
    return f"{now.year}-{1 if now.month <= 6 else 2}"


def period_label(key):
    if key == "todo":
        return "Histórico"
    if "-" in key:
        y, s = key.split("-")
        return f"{'I' if s == '1' else 'II'} semestre {y}"
    return f"Temporada {key}"


def period_key(param):
    return param if param and period_bounds(param) is not None else current_period()


def seasons(duels):
    """Temporadas con duelos (o la actual): [(año, [semestres...])], de la más nueva a la más vieja."""
    now = datetime.now(TZ)
    years = {now.year} | {datetime.fromtimestamp(d["ts"], TZ).year for d in duels}
    out = []
    for y in sorted(years, reverse=True):
        sems = [f"{y}-{s}" for s in (2, 1) if period_bounds(f"{y}-{s}")[0] <= time.time()]
        out.append((str(y), sems))
    return out


# ---------------------------------------------------------------- cálculo de puntos y tablas
def stats(duels, start=None, end=None):
    """Puntos, V/D/E, racha y forma por jugador; puntos por personaje; torneos; en el periodo dado.
    Añade a cada duelo: 'tour' (torneo o None) y 'delta' (puntos ganados/perdidos por lado)."""
    tier, points, default = tiers_info()
    tours = tournaments_info()
    forced = load_tour_duels()
    players, chars = {}, {}
    history = {}

    def inside(ts):
        return (start is None or ts >= start) and (end is None or ts < end)

    def row(table, key, display):
        return table.setdefault(key, {"name": display, "w": 0, "l": 0, "d": 0, "spell": Counter(),
                                      "fav": Counter(), "pts": None, "res": [], "turns": 0})

    def char_pts(c):
        s = chars.get(c)
        if s is not None and s["pts"] is not None:
            return s["pts"]
        return points[tier(c)] if c else points[default]

    def player_pts(k):
        s = players.get(k)
        return s["pts"] if s is not None and s["pts"] is not None else START_PLAYER

    events = [(d["ts"], 0, d) for d in duels if valid_duel(d) and inside(d["ts"])]
    for t in tours:
        if t["champion"] and t["bonus"] and inside(t["end"]):
            events.append((t["end"], 1, t))
    events.sort(key=lambda e: (e[0], e[1], e[2]["file"] if e[1] == 0 else ""))

    for t in tours:
        t["table"] = {}
        t["wchars"] = {}  # personaje con el que ganó su último duelo del torneo cada jugador
        t["lchars"] = {}  # personaje con el que jugó su último duelo del torneo cada jugador (podio)
        t["pairs"] = Counter()
        t["plog"] = {}  # doble eliminación: ganador de cada duelo de cada pareja, en orden
        t["gtables"] = {g: {} for g in t["groups"]}
        for u in t["everyone"]:
            row(t["table"], u.lower(), u)
        for g, members in t["groups"].items():
            for p in members:
                row(t["gtables"][g], p.lower(), p)
        t["fix"] = {frozenset((a_.lower(), b_.lower())): {"a": a_, "b": b_, "wa": 0, "wb": 0, "d": 0, "res": None}
                    for a_, b_ in t.get("fixtures") or []}
        t["lturns"] = Counter()
    for ts, kind, d in events:
        if kind == 1:  # bono al campeón al terminar el torneo
            if ts <= time.time():
                k = d["champion"].lower()
                s = row(players, k, d["champion"])
                s["pts"] = player_pts(k) + d["bonus"]
                history.setdefault(k, []).append((ts, s["pts"]))
            continue
        keys = [[n.lower() for n in d["team" + str(s)]] for s in (0, 1)]
        everyone = set(keys[0]) | set(keys[1])
        sides = [frozenset(keys[0]), frozenset(keys[1])]
        if d["file"] in forced:  # elegido a mano por el admin
            ft = next((t for t in tours if t["id"] == forced[d["file"]]), None)
            if ft and not (sides[0] in ft["unit_of"] and sides[1] in ft["unit_of"]):
                ft, d["tour_bad"] = None, True  # esos jugadores no están anotados en ese torneo
            d["tour"] = ft
            d["tour_manual"] = True
        else:
            d["tour"] = next((t for t in tours if t["start"] <= d["ts"] < t["end"]
                              and sides[0] in t["unit_of"] and sides[1] in t["unit_of"] and chars_ok(t, d)), None)
        k_factor = K_BASE * (K_TOURNAMENT if d["tour"] else 1)
        r0 = 0.5 if d["final"] == 2 else (1.0 if d["final"] == 0 else 0.0)
        side_chars = [[c for c, _p in d["chars"][s]] for s in (0, 1)]
        # fuerza de cada lado = puntos de sus jugadores + ventaja/desventaja de su personaje
        strength, cstr = [], []
        for s in (0, 1):
            cp = sum(char_pts(c) for c in side_chars[s]) / len(side_chars[s])
            pp = sum(player_pts(k) for k in keys[s]) / len(keys[s])
            cstr.append(cp)
            strength.append(pp + (cp - START_PLAYER))
        e0 = expected(strength[0], strength[1])  # probabilidad de ganar del lado 0 antes del duelo
        d["exp"] = [e0, 1 - e0]
        delta = k_factor * (r0 - e0)
        d["delta"] = [round(delta), -round(delta)]
        cdelta = k_factor * (r0 - expected(cstr[0], cstr[1]))
        same = set(c for c in side_chars[0] if c) == set(c for c in side_chars[1] if c)
        for s in (0, 1):
            sign = 1 if s == 0 else -1
            result = "d" if d["final"] == 2 else ("w" if d["final"] == s else "l")
            for name, k, c in zip(d["team" + str(s)], keys[s], side_chars[s]):
                p = row(players, k, name)
                p["spell"][name] += 1
                p[result] += 1
                p["res"].append(result)
                p["pts"] = player_pts(k) + sign * delta
                history.setdefault(k, []).append((d["ts"], p["pts"]))
                if c:
                    p["fav"][c] += 1
                    cr = row(chars, c, c)
                    cr["spell"][c] += 1
                    cr[result] += 1
                    cr["pts"] = char_pts(c) + (0 if same else sign * cdelta)
        t = d["tour"]
        if t:
            units = [t["unit_of"][sides[0]], t["unit_of"][sides[1]]]
            if d["final"] in (0, 1):
                for k, c in zip(keys[d["final"]], side_chars[d["final"]]):
                    if c:
                        t["wchars"][k] = c
            for s_ in (0, 1):
                for k, c in zip(keys[s_], side_chars[s_]):
                    if c:
                        t["lchars"][k] = c
            ures = ["d" if d["final"] == 2 else ("w" if d["final"] == s_ else "l") for s_ in (0, 1)]
            dturns = max(d.get("turns") or 0, 0)  # turnos del duelo (desempate)
            for u, r_ in zip(units, ures):
                tr = row(t["table"], u.lower(), u)
                tr["spell"][u] += 1
                tr[r_] += 1
                tr["turns"] += dturns
            group_phase = t["format"] in ("grupos", "grupos+eliminacion") and (
                t["ko_start"] is None or d["ts"] < t["ko_start"])
            d["phase"] = ""
            if group_phase:
                ul = {units[0].lower(), units[1].lower()}
                g = next((g for g, m in t["groups"].items() if ul <= {x.lower() for x in m}), None)
                if g is not None:
                    d["phase"] = f"Grupo {g}"
                    for u, r_ in zip(units, ures):
                        gr = row(t["gtables"][g], u.lower(), u)
                        gr["spell"][u] += 1
                        gr[r_] += 1
                        gr["turns"] += dturns
            elif t["format"] == "champions" and (t["ko_start"] is None or d["ts"] < t["ko_start"]):
                # fase liga: solo cuentan los cruces sorteados, y cada cruce hasta que tiene resultado
                fx = t["fix"].get(frozenset((units[0].lower(), units[1].lower())))
                if fx is not None and fx["res"] is None:
                    d["phase"] = "Fase liga"
                    if d["final"] == 2:
                        fx["d"] += 1
                    elif units[d["final"]].lower() == fx["a"].lower():
                        fx["wa"] += 1
                    else:
                        fx["wb"] += 1
                    for u in units:
                        t["lturns"][u.lower()] += dturns
                    need = t["bo"] // 2 + 1
                    if fx["wa"] >= need:
                        fx["res"] = "a"
                    elif fx["wb"] >= need:
                        fx["res"] = "b"
                    elif t["bo"] == 1 and fx["d"]:
                        fx["res"] = "d"
            elif t["format"] in ("eliminacion", "grupos+eliminacion", "champions", "doble"):
                d["phase"] = "Eliminatoria"
                if d["final"] in (0, 1):
                    w_, l_ = (units[0], units[1]) if d["final"] == 0 else (units[1], units[0])
                    t["pairs"][(w_.lower(), l_.lower())] += 1
                    t["plog"].setdefault(frozenset((w_.lower(), l_.lower())), []).append(w_.lower())

    def finish(table, by_points=True):
        rows = list(table.values())
        for s in rows:
            s["name"] = s["spell"].most_common(1)[0][0] if s["spell"] else s["name"]
            s["key"] = s["name"].lower()
            s["total"] = s["w"] + s["l"] + s["d"]
            s["pct"] = round(100 * s["w"] / s["total"]) if s["total"] else 0
            s["favorite"] = s["fav"].most_common(1)[0][0] if s["fav"] else ""
            s["points"] = round(s["pts"]) if s["pts"] is not None else START_PLAYER
            s["tpts"] = 3 * s["w"] + s["d"]
            s["form"] = s["res"][-5:]
            streak = 0
            for r in reversed(s["res"]):
                if r != "w":
                    break
                streak += 1
            s["streak"] = streak
        if by_points:
            rows.sort(key=lambda s: (-s["points"], -s["w"], s["l"], s["name"].lower()))
        else:
            # liga y grupos: si empatan en todo, pasa el que menos turnos acumuló en el torneo
            rows.sort(key=lambda s: (-s["tpts"], -s["w"], s["l"], s["turns"], s["name"].lower()))
        return rows

    prow = [s for s in finish(players) if s["total"]]
    for i, s in enumerate(prow, 1):
        s["pos"] = i
        s["history"] = history.get(s["key"], [])
    crow = finish(chars)
    for c in crow:
        c["tier"] = tier(c["name"])
    now = time.time()
    for t in tours:
        t["rows"] = finish(t["table"], by_points=False)
        t["state"] = "Próximo" if now < t["start"] else ("En curso" if now < t["end"] else "Terminado")
        t["group_rows"] = {g: finish(gt, by_points=False) for g, gt in t["gtables"].items()}
        seeds = None
        if t["format"] == "eliminacion":
            seeds = list(t["seeds"])
        elif t["format"] == "grupos+eliminacion":
            seeds = ko_seeds(t, now)
        elif t["format"] == "champions":
            t["league_rows"] = champions_table(t)
            seeds = champions_seeds(t, now)
        if seeds is not None:
            t["bracket"], champ = bracket(t, seeds)
            if champ and not t["champion"]:
                t["auto_champion"] = champ
        if t["format"] == "doble":
            de = double_elim(t, list(t["seeds"]))
            t["de"] = de
            t["bracket"] = de["wb"] + de["lb"] + ([[de["gf"][-1]]] if de["gf"] else [])
            if de["champ"] and not t["champion"]:
                t["auto_champion"] = de["champ"]
    shown = [t for t in tours if (end is None or t["start"] < end) and (start is None or t["end"] > start)]
    return prow, crow, shown


BYE = ""  # lugar vacío en las llaves (pasa directo el otro)


# ---------------------------------------------------------------- formato Champions (como la Champions League)
def champions_sizes(n):
    """Tamaño del cuadro de la eliminatoria (sin contar el play-off) para n jugadores, con las mismas
    proporciones que la Champions (36 equipos: 8 directo a octavos, del 9.º al 24.º al play-off)."""
    k = 2
    while 1.5 * (k * 2) <= n:
        k *= 2
    return k


ROUND_OF = {2: "la final", 4: "las semifinales", 8: "los cuartos de final", 16: "los octavos de final",
            32: "los dieciseisavos de final"}


def champions_text(n, per_player, pots):
    k = champions_sizes(n)
    d = k // 2
    last = d + k
    txt = (f"Fase liga: cada jugador juega {per_player} partido{'s' if per_player != 1 else ''} contra rivales sorteados"
           + (f" ({per_player // len(pots)} de cada uno de los {len(pots)} bombos, armados por puntos)" if len(pots) > 1 else "")
           + ". Victoria 3 puntos, empate 1. "
           + (f"El 1.º pasa directo a {ROUND_OF.get(k, 'la siguiente ronda')}" if d == 1 else
              f"El 1.º y el 2.º pasan directo a {ROUND_OF.get(k, 'la siguiente ronda')}" if d == 2 else
              f"Del 1.º al {d}.º pasan directo a {ROUND_OF.get(k, 'la siguiente ronda')}")
           + f"; del {d + 1}.º al {last}.º juegan el play-off (el {d + 1}.º contra el {last}.º, el {d + 2}.º contra el "
           + f"{last - 1}.º…) y los ganadores se cruzan con los de arriba")
    txt += f"; del {last + 1}.º en adelante quedan eliminados." if n > last else "."
    return txt


def champions_table(t):
    """Tabla de la fase liga: puntos por cruce (3 / 1 / 0); desempate: diferencia de duelos, duelos ganados
    y, si siguen iguales, el que menos turnos acumuló."""
    rows = {u.lower(): {"name": u, "pts": 0, "pj": 0, "g": 0, "e": 0, "p": 0, "dw": 0, "dl": 0, "turns": 0,
                        "rivals": []} for u in t["everyone"]}
    for fx in t["fix"].values():
        a, b = rows.get(fx["a"].lower()), rows.get(fx["b"].lower())
        if not a or not b:
            continue
        a["dw"] += fx["wa"]; a["dl"] += fx["wb"]
        b["dw"] += fx["wb"]; b["dl"] += fx["wa"]
        res = fx["res"]
        a["rivals"].append((fx["b"], {"a": "w", "b": "l", "d": "d"}.get(res, ""), fx["wa"], fx["wb"]))
        b["rivals"].append((fx["a"], {"a": "l", "b": "w", "d": "d"}.get(res, ""), fx["wb"], fx["wa"]))
        if res is None:
            continue
        a["pj"] += 1
        b["pj"] += 1
        if res == "d":
            a["e"] += 1; b["e"] += 1; a["pts"] += 1; b["pts"] += 1
        else:
            w, l_ = (a, b) if res == "a" else (b, a)
            w["g"] += 1; w["pts"] += 3; l_["p"] += 1
    for k_, r in rows.items():
        r["turns"] = t["lturns"][k_]
    return sorted(rows.values(), key=lambda r: (-r["pts"], -(r["dw"] - r["dl"]), -r["dw"], r["turns"], r["name"].lower()))


def champions_seeds(t, now):
    """Primera ronda de la eliminatoria: los de arriba pasan directo (lugar vacío) y el play-off se arma como en
    la Champions: para cada uno de arriba (s), juegan el (2D+1-s).º contra el (2D+s).º y el ganador lo enfrenta."""
    k = champions_sizes(len(t["everyone"]))
    d = k // 2
    started = t["ko_start"] is not None and now >= t["ko_start"]
    order = [r["name"] for r in t.get("league_rows") or []]

    def pos(i):
        if not started:
            return None
        return order[i - 1] if i <= len(order) else BYE

    seq = [1]
    while len(seq) < d:
        m = len(seq) * 2
        seq = [x for s_ in seq for x in (s_, m + 1 - s_)]
    out = []
    for s_ in seq:
        out += [pos(s_), BYE, pos(2 * d + 1 - s_), pos(2 * d + s_)]
    return out


def regular_pairs(nodes, k, rng):
    """Cruces al azar en que cada uno de nodes juega k partidos, sin repetir rival (None si no se puede)."""
    m = len(nodes)
    if k == 0:
        return []
    if k > m - 1 or (m * k) % 2:
        return None
    edges = {frozenset((i, (i + j) % m)) for i in range(m) for j in range(1, k // 2 + 1)}
    if k % 2:
        edges |= {frozenset((i, i + m // 2)) for i in range(m // 2)}
    edges = [tuple(e) for e in edges]
    have = set(map(frozenset, edges))
    for _ in range(40 * len(edges)):  # mezclar intercambiando rivales
        i, j = rng.randrange(len(edges)), rng.randrange(len(edges))
        (a, b), (c, d) = edges[i], edges[j]
        if rng.random() < 0.5:
            c, d = d, c
        if len({a, b, c, d}) < 4 or frozenset((a, c)) in have or frozenset((b, d)) in have:
            continue
        have -= {frozenset((a, b)), frozenset((c, d))}
        have |= {frozenset((a, c)), frozenset((b, d))}
        edges[i], edges[j] = (a, c), (b, d)
    order = list(nodes)
    rng.shuffle(order)
    return [(order[a], order[b]) for a, b in edges]


def cross_pairs(xs, ys, k, rng):
    """Cruces al azar entre dos bombos del mismo tamaño: cada uno juega k partidos contra el otro bombo."""
    m = len(xs)
    if k > m or len(ys) != m:
        return None
    edges = [(i, (i + j) % m) for i in range(m) for j in range(k)]
    have = set(edges)
    for _ in range(40 * max(1, len(edges))):
        i, j = rng.randrange(len(edges)), rng.randrange(len(edges))
        (a, b), (c, d) = edges[i], edges[j]
        if a == c or b == d or (a, d) in have or (c, b) in have:
            continue
        have -= {(a, b), (c, d)}
        have |= {(a, d), (c, b)}
        edges[i], edges[j] = (a, d), (c, b)
    xo, yo = list(xs), list(ys)
    rng.shuffle(xo)
    rng.shuffle(yo)
    return [(xo[a], yo[b]) for a, b in edges]


def champions_draw(ranked, per_player, rng=None):
    """Sorteo de la fase liga como en la Champions: bombos por puntos (4 si se puede, si no 2 o 1) y cada jugador
    enfrenta la misma cantidad de rivales de cada bombo. Devuelve (cruces, bombos) o (None, None)."""
    import random
    rng = rng or random.Random()
    n = len(ranked)
    for npots in (4, 2, 1):
        if n % npots or per_player % npots:
            continue
        size, k = n // npots, per_player // npots
        pots = [ranked[i * size:(i + 1) * size] for i in range(npots)]
        pairs = []
        for i in range(npots):
            inner = regular_pairs(pots[i], k, rng)
            if inner is None:
                pairs = None
                break
            pairs += inner
            for j in range(i + 1, npots):
                cross = cross_pairs(pots[i], pots[j], k, rng)
                if cross is None:
                    pairs = None
                    break
                pairs += cross
            if pairs is None:
                break
        if pairs is not None:
            rng.shuffle(pairs)
            return [list(p) for p in pairs], pots
    return None, None


def champions_per_player(n, wanted):
    """Partidos por jugador en la fase liga: lo pedido (8 por defecto, como la Champions), sin pasar de n-1 y
    par si el número de jugadores es impar (cada partido es entre 2)."""
    try:
        m = int(wanted or 8)
    except (TypeError, ValueError):
        m = 8
    m = max(1, min(m, n - 1))
    if (n * m) % 2:
        m -= 1
    return m


def ko_seeds(t, now):
    """Clasificados de la fase de grupos a la eliminatoria. Con 2 por grupo se cruzan: 1.º A vs 2.º B,
    1.º B vs 2.º A... Mientras no empiece la eliminatoria, los lugares salen como «Por definir»."""
    names = list(t["groups"])
    n = t["qualify"]
    total = n * len(names)
    if t["ko_start"] is None or now < t["ko_start"]:
        return [None] * max(2, total)
    q = {g: [r["name"] for r in t["group_rows"][g]][:n] for g in names}
    for g in names:
        q[g] += [None] * (n - len(q[g]))
    if n == 2 and len(names) % 2 == 0:
        top, bottom = [], []
        for i in range(0, len(names), 2):
            a, b = names[i], names[i + 1]
            top += [q[a][0], q[b][1]]
            bottom += [q[b][0], q[a][1]]
        return top + bottom
    order = [q[g][pos] for pos in range(n) for g in names]
    slots = []
    while order:
        slots.append(order.pop(0))
        if order:
            slots.append(order.pop())
    return slots


def bracket(t, seeds):
    """Llaves de eliminación: se emparejan en el orden dado (1 vs 2, 3 vs 4...). Gana cada llave quien
    llegue antes a las victorias necesarias (al mejor de N) en sus duelos de eliminatoria."""
    seeds = list(seeds)
    size = 1
    while size < max(2, len(seeds)):
        size *= 2
    current = seeds + [BYE] * (size - len(seeds))
    need = t["bo"] // 2 + 1
    rounds = []
    while len(current) > 1:
        matches, nxt = [], []
        for i in range(0, len(current), 2):
            a, b = current[i], current[i + 1]
            wa = wb = 0
            winner = None  # None = por jugar
            if a is None or b is None:
                winner = None
            elif a == BYE or b == BYE:
                winner = b if a == BYE else a
            else:
                wa = t["pairs"][(a.lower(), b.lower())]
                wb = t["pairs"][(b.lower(), a.lower())]
                if wa >= need:
                    winner = a
                elif wb >= need:
                    winner = b
                ov = score_override(t, a, b)
                if ov and score_ok(ov[0], ov[1], need, winner, a, b):  # marcador corregido por el admin
                    wa, wb = ov
                    if winner is None:
                        winner = a if wa >= need else (b if wb >= need else None)
            matches.append({"a": a, "b": b, "wa": wa, "wb": wb, "winner": winner})
            nxt.append(winner)
        rounds.append(matches)
        current = nxt
    champ = current[0] if current and current[0] not in (None, BYE) else None
    return rounds, champ


def de_match(t, a, b, need, st):
    """Una llave de la doble eliminación. Los duelos de cada pareja se usan en orden: si dos jugadores se vuelven a
    cruzar (en la llave de perdedores o en la gran final), cuentan los duelos que jugaron después del primer cruce."""
    m = {"a": a, "b": b, "wa": 0, "wb": 0, "winner": None}
    if a is None or b is None:
        return m
    if a == BYE or b == BYE:
        m["winner"] = b if a == BYE else a
        return m
    key = frozenset((a.lower(), b.lower()))
    log = (t.get("plog") or {}).get(key, [])
    i = st["ptr"].get(key, 0)
    first = key not in st["met"]
    st["met"].add(key)
    m["rematch"] = not first
    cnt = st.setdefault("cnt", {})
    m["meet"] = cnt.get(key, 0)  # 0 = primer cruce de la pareja, 1 = segundo...
    cnt[key] = m["meet"] + 1
    while i < len(log) and m["winner"] is None:
        if log[i] == a.lower():
            m["wa"] += 1
        else:
            m["wb"] += 1
        i += 1
        if m["wa"] >= need:
            m["winner"] = a
        elif m["wb"] >= need:
            m["winner"] = b
    ov = score_override(t, a, b, m["meet"])  # marcador corregido a mano para este cruce de la pareja
    if ov:
        if score_ok(ov[0], ov[1], need, m["winner"], a, b):
            m["wa"], m["wb"] = ov
            if m["winner"] is None:
                m["winner"] = a if m["wa"] >= need else (b if m["wb"] >= need else None)
    if m["winner"] is not None:
        st["ptr"][key] = i
    return m


def de_loser(m):
    if m["winner"] is None:
        return None
    if BYE in (m["a"], m["b"]):
        return BYE
    return m["b"] if m["winner"] == m["a"] else m["a"]


def double_elim(t, seeds):
    """Doble eliminación: nadie queda fuera hasta perder 2 llaves. Quien pierde en la llave de ganadores (en
    cualquier ronda, también la semifinal y la final) baja a la llave de perdedores; quien pierde en la de perdedores
    queda eliminado. La gran final (un solo match) la juegan el ganador de cada llave y quien la gana es el campeón.
    Si el torneo tiene «desempate» y gana el que viene de perdedores, se juega otra final."""
    size = 1
    while size < max(2, len(seeds)):
        size *= 2
    cur = list(seeds) + [BYE] * (size - len(seeds))
    need = t["bo"] // 2 + 1
    st = {"ptr": {}, "met": set()}
    wb, losers = [], []
    while len(cur) > 1:
        ms = [de_match(t, cur[i], cur[i + 1], need, st) for i in range(0, len(cur), 2)]
        wb.append(ms)
        losers.append([de_loser(m) for m in ms])
        cur = [m["winner"] for m in ms]
    wb_champ = cur[0] if cur else None
    for k, ms in enumerate(wb):
        left = len(wb) - k
        title = ("Final de ganadores" if left == 1 else "Semifinal de ganadores" if left == 2 else
                 f"Ronda {k + 1} de ganadores")
        for m in ms:
            m["label"] = title
    lb = []

    def lb_round(pairs):
        names = [x for pr in pairs for x in pr]
        ov = (t.get("lb_order") or {}).get(str(len(lb)))
        if ov and None not in names and sorted(x.lower() for x in names) == sorted(x.lower() for x in ov):
            disp = {x.lower(): x for x in names}  # enfrentamientos cambiados a mano por 4RMAss
            order = [disp[x.lower()] for x in ov]
            pairs = [(order[i], order[i + 1]) for i in range(0, len(order), 2)]
        ms = [de_match(t, a, b, need, st) for a, b in pairs]
        lb.append(ms)
        return [m["winner"] for m in ms]

    lc = losers[0] if losers else []
    if len(lc) > 1:
        lc = lb_round([(lc[i], lc[i + 1]) for i in range(0, len(lc), 2)])
    for r in range(1, len(losers)):
        # los que bajan de la llave de ganadores entran como en Challonge: en la 1.ª, 3.ª... ronda en que bajan se
        # cruzan las mitades (los de abajo van arriba), en las otras en el mismo orden; así no se repiten cruces enseguida
        drop = list(losers[r])
        if r % 2 == 1 and len(drop) > 1:
            h = len(drop) // 2
            drop = drop[h:] + drop[:h]
        lc = lb_round(list(zip(drop, lc)))
        if r < len(losers) - 1 and len(lc) > 1:
            lc = lb_round([(lc[i], lc[i + 1]) for i in range(0, len(lc), 2)])
    lb_champ = lc[0] if lc else BYE
    for k, ms in enumerate(lb):
        for m in ms:
            m["label"] = "Final de perdedores" if k == len(lb) - 1 else f"Ronda {k + 1} de perdedores"
    gf, champ = [], None
    if lb_champ == BYE:
        champ = wb_champ
    else:
        m1 = de_match(t, wb_champ, lb_champ, need, st)
        m1["label"] = "Gran final"
        gf.append(m1)
        if m1["winner"] not in (None, BYE):
            if m1["winner"] == wb_champ or not t.get("gf_reset"):
                champ = m1["winner"]
            else:
                m2 = de_match(t, wb_champ, lb_champ, need, st)
                m2["label"] = "Gran final (desempate)"
                gf.append(m2)
                champ = m2["winner"]
    third = de_loser(lb[-1][0]) if lb and lb[-1] else None
    return {"wb": wb, "lb": lb, "gf": gf, "champ": champ if champ not in (None, BYE) else None,
            "third": third if third not in (None, BYE) else None}


def score_override(t, a, b, meet=0):
    """Marcador puesto a mano para esa pareja en ese cruce (0 = el primero, 1 = la revancha). Solo cambia las
    llaves: los puntos del ranking salen únicamente de los duelos jugados, así que un resultado puesto a mano
    (p. ej. una victoria por no presentarse) no suma ni resta puntos."""
    sc = t.get("scores") or {}
    k = (a.lower(), b.lower())
    v = sc.get(k)
    if v and (v[2] if len(v) > 2 else 0) == meet:
        return v[0], v[1]
    v = sc.get((k[1], k[0]))
    if v and (v[2] if len(v) > 2 else 0) == meet:
        return v[1], v[0]
    return None


def save_tour_score(con, tid, a, b, wa, wb, meet=0):
    """Guarda el marcador de una llave. Si esa pareja ya tiene guardado el de otro cruce, este va con los nombres
    al revés (la tabla admite una fila por cada orden de la pareja)."""
    a, b = a.lower(), b.lower()
    row = con.execute("select meet from tour_scores where tid=? and a=? and b=?", (tid, a, b)).fetchone()
    if row is not None and int(row[0] or 0) != meet:
        a, b, wa, wb = b, a, wb, wa
    con.execute("insert or replace into tour_scores(tid, a, b, wa, wb, meet) values(?,?,?,?,?,?)",
                (tid, a, b, wa, wb, meet))


def score_ok(wa, wb, need, winner, a, b):
    """El marcador puesto a mano no puede cambiar quién gana la llave según sus duelos. Si la llave todavía no
    tiene ganador (p. ej. sus duelos no se detectaron), sí se puede poner el resultado final."""
    if min(wa, wb) < 0 or wa > need or wb > need or (wa == need and wb == need):
        return False
    if winner is None:
        return True
    if winner == a:
        return wa == need and wb < need
    return wb == need and wa < need


def seeded_slots(names):
    """Llaves por puntos (names ya ordenados de más a menos): el 1.º contra el último, el 2.º contra el
    penúltimo..., y los dos mejores en lados opuestos (solo se cruzan en la final). Si no son potencia de 2,
    los mejores pasan directo (lugar vacío)."""
    size = 1
    while size < max(2, len(names)):
        size *= 2
    order = [1]
    while len(order) < size:
        m = len(order) * 2
        order = [x for s in order for x in (s, m + 1 - s)]
    return [names[s - 1] if s <= len(names) else "" for s in order]


def snake_groups(names, g):
    """Grupos por puntos (en serpiente): los mejores quedan repartidos, uno por grupo."""
    letters = [chr(65 + i) for i in range(g)]
    groups = {x: [] for x in letters}
    for i, n in enumerate(names):
        row, col = divmod(i, g)
        groups[letters[col if row % 2 == 0 else g - 1 - col]].append(n)
    return groups


def head_to_head(duels):
    """Historial (de siempre) entre jugadores y entre personajes, solo en duelos 1 contra 1."""
    hp, hc = {}, {}
    for d in duels:
        if not valid_duel(d) or len(d["team0"]) != 1 or len(d["team1"]) != 1:
            continue
        for table, a, b in ((hp, d["team0"][0].lower(), d["team1"][0].lower()),
                            (hc, d["chars"][0][0][0], d["chars"][1][0][0])):
            if not a or not b or a == b:
                continue
            key = tuple(sorted((a, b)))
            rec = table.setdefault(key, {key[0]: 0, key[1]: 0, "d": 0})
            if d["final"] == 2:
                rec["d"] += 1
            else:
                rec[a if d["final"] == 0 else b] += 1
    return hp, hc


# ---------------------------------------------------------------- páginas
CSS = """
body{font-family:system-ui,-apple-system,Segoe UI,Roboto,sans-serif;margin:0;background:#0f1320;color:#e8ecf5;overflow-x:clip}
main{max-width:780px;margin:0 auto;padding:16px}a{color:#9fb3ff}
h1{font-size:1.35rem;margin:.2em 0}h2{font-size:1.05rem;margin:1.6em 0 .5em;color:#9fb3ff}
p.sub{color:#9aa3b8;margin:.2em 0 1em}
table{width:100%;border-collapse:collapse;background:#171c2e;border-radius:10px;overflow:hidden}
th,td{padding:8px 6px;text-align:center;border-bottom:1px solid #232a42;font-size:.93rem}
th{background:#1e2540;color:#b9c4e6;font-weight:600}td.n{text-align:left;font-weight:600}
td.n a{color:inherit;text-decoration:none}td.c{text-align:left;color:#c9b6ff;font-size:.85rem}
tr:last-child td{border-bottom:none}.top1 td.n{color:#ffd56b}.top2 td.n{color:#d9dde8}.top3 td.n{color:#e0a46a}
.duel{background:#171c2e;border-radius:10px;padding:8px 10px;margin:6px 0;font-size:.92rem}
.win{color:#7ee2a1;font-weight:700}
.ch{color:#d9ccff;background:#2a2550;border-radius:9px;padding:1px 7px;font-size:.78rem;white-space:nowrap}
.muted{color:#8d96ad;font-size:.82rem}.off{opacity:.45;text-decoration:line-through}
button{background:#2b355c;color:#e8ecf5;border:1px solid #3c4878;border-radius:7px;padding:5px 8px;margin:3px 2px;font-size:.85rem}
button.r{background:#5a2733;border-color:#7a3443}footer{color:#7f88a0;font-size:.8rem;margin:24px 0 8px}
.up{color:#7ee2a1;font-size:.8rem}.down{color:#ff8a8a;font-size:.8rem}
.tour{color:#ffd56b;background:#3a3216;border-radius:9px;padding:1px 7px;font-size:.78rem;white-space:nowrap}
.warn{color:#ffb3b3;background:#4a1f26;border-radius:9px;padding:1px 7px;font-size:.78rem}
.tier{display:inline-block;min-width:2.2em;border-radius:6px;padding:1px 4px;font-weight:700;font-size:.8rem;background:#2a3150}
.tSSS{background:#7a2030}.tSS{background:#7a4a20}.tS{background:#6a6020}.tAp{background:#2f6a30}.tA{background:#215a5a}
.tB{background:#26407a}.tC{background:#4a2f7a}.tD{background:#444a58}
td.p{font-weight:700;color:#ffe9a8}
.form{display:inline-flex;gap:2px;margin-left:4px;vertical-align:middle}
.form i{display:inline-block;width:14px;height:14px;border-radius:3px;font-style:normal;font-size:.62rem;line-height:14px;
text-align:center;color:#0f1320;font-weight:800}.fw{background:#7ee2a1}.fl{background:#ff8a8a}.fd{background:#aab2c5}
.streak{font-size:.78rem;color:#ffb36b;margin-left:3px}
.tabs{display:flex;gap:6px;flex-wrap:wrap;margin:8px 0}.tabs a{background:#1e2540;border:1px solid #2f3a62;border-radius:16px;
padding:4px 10px;font-size:.85rem;color:#c9d3f2;text-decoration:none}.tabs a.on{background:#3a4a8a;color:#fff;border-color:#5b6cc0}
.calc{background:#171c2e;border-radius:10px;padding:12px}
.calc .row{display:flex;gap:8px;align-items:center;flex-wrap:wrap}
.calc .side{flex:1;min-width:150px;display:flex;flex-direction:column;gap:6px}
.calc select{background:#0f1320;color:#e8ecf5;border:1px solid #3c4878;border-radius:7px;padding:7px;font-size:.92rem}
.calc .vs{font-weight:800;color:#9fb3ff;padding:0 4px}
.bar{display:flex;height:30px;border-radius:8px;overflow:hidden;margin:12px 0 6px;font-weight:700;font-size:.9rem}
.bar div{display:flex;align-items:center;justify-content:center;white-space:nowrap;transition:width .3s}
#fa{background:#2f6a9a}#fb{background:#9a3a4a}
.bk-wrap{overflow-x:auto;padding:4px 6px 12px;-webkit-overflow-scrolling:touch;width:100vw;box-sizing:border-box;margin-left:calc(50% - 50vw)}
.bk-tip{margin:2px 0 6px;font-size:.8rem;color:#8d96ad}.bk{position:relative;margin:0 auto}.bk-lines{position:absolute;left:0;top:0;pointer-events:none}
.bk-lines path{fill:none;stroke-width:2;stroke-linejoin:round}.bk-lines .g{stroke:#3a4468}.bk-lines .v{stroke:#7ee2a1;stroke-width:3}
.bk-h{position:absolute;text-align:center;font-size:.8rem;font-weight:700;color:#9fb3ff;white-space:nowrap}
.bk-h.fin{color:#ffd56b;font-size:.95rem;letter-spacing:.04em;text-transform:uppercase}
.bk-s{position:absolute;box-sizing:border-box;display:flex;align-items:center;gap:5px;padding:4px 6px 4px 4px;background:#171c2e;
border:1px solid #2a3150;border-radius:8px;font-size:.84rem}
.bk-s.R{flex-direction:row-reverse;padding:4px 4px 4px 6px;text-align:right}
.bk-s .nm{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.bk-s .sc{font-size:1rem;min-width:12px;text-align:center}
.bk-s.w{border-color:#3f8a5c;background:#17291f}.bk-s.w .nm{color:#7ee2a1;font-weight:700}.bk-s.l{opacity:.62}
.bk-s.bye,.bk-s.tbd{border-style:dashed;background:#121626;color:#7f88a0;font-style:italic;justify-content:center}.bk-s.bye .nm,.bk-s.tbd .nm{text-align:center}
.bk-av{display:inline-block;flex:none;width:40px;height:40px;border-radius:6px;background:#2a2550 50% 50%/cover no-repeat;
border:1px solid #3c4878;box-sizing:border-box}
.bk-av.ini{display:inline-flex;align-items:center;justify-content:center;font-size:.7rem;font-weight:800;color:#d9ccff;font-style:normal}
.bk-s.w .bk-av{border-color:#7ee2a1}
.bk-champ{position:absolute;box-sizing:border-box;display:flex;align-items:center;justify-content:center;gap:10px;padding:8px;
background:#3a3216;border:1px solid #ffd56b;border-radius:12px}
.bk-champ small{display:block;color:#ffd56b;font-size:.75rem}.bk-champ b{color:#ffe9a8;font-size:1.05rem}
.bk-av.big{width:62px;height:62px;border:2px solid #ffd56b}
.de-cols{display:flex;gap:10px;overflow-x:auto;padding:0 8px 8px;-webkit-overflow-scrolling:touch;width:100vw;box-sizing:border-box;margin-left:calc(50% - 50vw);justify-content:safe center}.de-col{flex:none;width:176px}
.de-col h4{margin:4px 0;color:#9fb3ff;font-size:.8rem;text-align:center}.de-m{border:1px solid #2a3150;border-radius:8px;margin:6px 0;background:#171c2e;overflow:hidden}
.de-p{display:flex;align-items:center;gap:5px;padding:4px 6px 4px 4px;font-size:.84rem;min-height:30px}.de-p+.de-p{border-top:1px solid #262d47}
.de-p .nm{flex:1;min-width:0;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}.de-p b{min-width:12px;text-align:center}
.de-p .bk-av{width:30px;height:30px}.stl{flex:none;width:27px;height:39px;object-fit:cover;border-radius:3px;border:1px solid #ffd54a;background:#1b2136;cursor:zoom-in}.de-p .stl{width:22px;height:32px}.cbig{position:fixed;inset:0;z-index:999;background:#000d;display:flex;flex-direction:column;align-items:center;justify-content:center;gap:10px;cursor:zoom-out}.cbig img{max-width:92vw;max-height:80vh;border-radius:10px;box-shadow:0 8px 30px #000}.cbig p{color:#ffe9a8;font-weight:700;margin:0;text-align:center;padding:0 12px}.de-p.w{background:#17291f}.de-p.w .nm{color:#7ee2a1;font-weight:700}.de-p.l{opacity:.62}
.de-p.tbd{color:#7f88a0;font-style:italic;justify-content:center}
.de-champ{display:flex;align-items:center;gap:10px;padding:8px 12px;margin:8px 0;background:#3a3216;border:1px solid #ffd56b;border-radius:12px;max-width:340px}
.de-champ small{display:block;color:#ffd56b;font-size:.75rem}.de-champ b{color:#ffe9a8;font-size:1.05rem}
.vs{position:relative;display:flex;height:170px;border-radius:14px;overflow:hidden;margin:10px 0 14px;background:#0b0e18;border:1px solid #2a3150;box-shadow:0 6px 24px #0009}
.vs-side{position:relative;flex:1;overflow:hidden}
.vs-l{clip-path:polygon(0 0,100% 0,86% 100%,0 100%);margin-right:-7%}
.vs-r{clip-path:polygon(14% 0,100% 0,100% 100%,0 100%);margin-left:-7%}
.vs-bg{position:absolute;inset:0;background-size:cover;background-position:center 22%;transform:scale(1.06);filter:saturate(1.15) contrast(1.05)}
.vs-bg::after{content:"";position:absolute;inset:0}
.vs-l .vs-bg::after{background:linear-gradient(100deg,#0b0e18ee 8%,#0b0e1833 55%,#b3203a66)}
.vs-r .vs-bg::after{background:linear-gradient(260deg,#0b0e18ee 8%,#0b0e1833 55%,#1f56c066)}
.vs-noimg{background:radial-gradient(circle at 50% 40%,#2a3458,#0d1020 70%)}
.vs-tag{position:absolute;bottom:16px;z-index:1;padding:7px 14px;font:800 1.2rem/1.1 system-ui,sans-serif;letter-spacing:.05em;text-transform:uppercase;color:#fff;background:linear-gradient(90deg,#000c,#0007);text-shadow:0 2px 6px #000;max-width:70%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
.vs-l .vs-tag{left:0;border-left:5px solid #e2484f;border-radius:0 8px 8px 0}
.vs-r .vs-tag{right:0;border-right:5px solid #4a8cff;border-radius:8px 0 0 8px;text-align:right;background:linear-gradient(270deg,#000c,#0007)}
.vs-tag small{display:block;margin-top:3px;font:600 .72rem system-ui,sans-serif;letter-spacing:.02em;text-transform:none;color:#c9d1e6}
.vs-mid{position:absolute;left:50%;top:50%;transform:translate(-50%,-50%);z-index:2;text-align:center}
.vs-mid b{display:grid;place-items:center;width:64px;height:64px;margin:auto;border-radius:50%;background:radial-gradient(circle at 35% 30%,#fff,#dfe5f5);color:#e0482f;font:900 1.55rem system-ui,sans-serif;font-style:italic;box-shadow:0 0 0 4px #0b0e18,0 0 26px #ff7a3caa}
.vs-info{position:absolute;top:8px;left:50%;transform:translateX(-50%);z-index:3;font-size:.72rem;color:#fff;background:#000c;border:1px solid #ffffff22;border-radius:10px;padding:3px 10px;white-space:nowrap}
.live-dot{display:inline-block;width:10px;height:10px;border-radius:50%;background:#ff3b3b;margin-right:8px;vertical-align:middle;animation:livepulse 1.4s infinite}
@keyframes livepulse{0%{box-shadow:0 0 0 0 #ff3b3b99}70%{box-shadow:0 0 0 9px #ff3b3b00}100%{box-shadow:0 0 0 0 #ff3b3b00}}
.dl.lock{color:#9aa3bd;font-size:.8rem}
.match{background:#171c2e;border:1px solid #2a3150;border-radius:8px;font-size:.85rem}
.match div{display:flex;justify-content:space-between;padding:5px 8px}.match div+div{border-top:1px solid #232a42}
.match .w{color:#7ee2a1;font-weight:700}.match .av{width:20px;height:20px;margin-right:4px;border-width:1px}
form.nt label{display:flex;flex-direction:column;gap:3px;margin:7px 0;font-size:.85rem;color:#b9c4e6}form.nt label.chk{flex-direction:row;align-items:center;gap:8px;color:#ffd56b}form.nt label.chk input{width:auto}
form.nt input,form.nt select,form.score input{background:#0f1320;color:#e8ecf5;border:1px solid #3c4878;border-radius:7px;padding:7px;font-size:.9rem}
#t_tab input{width:100%;box-sizing:border-box}#t_tab input.bad{border-color:#ff6b6b;background:#2a1418}#t_tab input.new{border-color:#d9b44a}
#t_tab td{padding:4px}form.score{display:flex;align-items:center;gap:6px;flex-wrap:wrap;padding:6px 0;border-top:1px solid #232a42;font-size:.88rem}
form.score input{width:46px;padding:5px}.cpicks{display:grid;grid-template-columns:repeat(auto-fill,minmax(84px,1fr));gap:8px;width:100%;max-height:440px;overflow-y:auto;padding:4px 2px}.cpick{position:relative;display:flex;flex-direction:column;align-items:center;gap:3px;cursor:pointer;font-size:.7rem;line-height:1.15;text-align:center;color:#c9d2ea}.cpick input{position:absolute;opacity:0;width:1px;height:1px}.cpick img{width:100%;aspect-ratio:1000/1458;object-fit:cover;border-radius:5px;background:#1b2136;border:2px solid transparent}.cpick img.nopic{border:2px dashed #3c4878}.cpick input:checked~img{border-color:#ffd54a;box-shadow:0 0 0 3px #ffd54a88}.cpick input:checked~span{color:#ffd54a;font-weight:700}.cpick input:focus-visible~img{outline:2px solid #7aa2ff}.cpick .cnum{position:absolute;top:4px;right:4px;background:#000c;color:#fff;border-radius:6px;padding:1px 5px;font-size:.72rem}.cpick span{display:-webkit-box;-webkit-line-clamp:2;-webkit-box-orient:vertical;overflow:hidden}.okmsg{background:#173a26;border-radius:8px;padding:8px 10px}.tline{margin:5px 0;line-height:1.5}.tchar{display:flex;align-items:center;gap:6px;flex-wrap:wrap;margin-bottom:4px}.th3{margin:.8em 0 .3em;font-size:1rem;color:#ffd56b}.tpods{display:flex;flex-wrap:wrap;gap:8px;align-items:center;margin:4px 0 8px}.tpods span{background:#171c2e;border:1px solid #2a3150;border-radius:9px;padding:6px 10px;font-weight:700}.tpods span.muted{background:none;border:0;font-weight:400}.adm-sec [id]{scroll-margin-top:130px}.adm-tabs{display:flex;flex-wrap:wrap;gap:6px;margin:10px 0 4px;position:sticky;top:0;z-index:5;background:#0f1320;padding:6px 0}.adm-tabs a{text-decoration:none;font-size:.88rem;font-weight:600;padding:7px 11px;border-radius:9px;background:#1a2040;border:1px solid #3a4468;color:#e8ecff}.adm-tabs a.on{background:#ffd56b;color:#1b1600;border-color:#ffd56b}.errmsg{background:#4a1f26;border-radius:8px;padding:8px 10px}.match .tbd{color:#7f88a0;font-style:italic}
.usage{display:flex;align-items:center;gap:8px;margin:4px 0;font-size:.88rem}
.usage .lbl{width:150px;flex-shrink:0}.usage .b{height:14px;background:#5b4bb0;border-radius:4px}
.dl{font-size:.78rem;margin-left:6px;white-space:nowrap}
svg.chart{width:100%;height:auto;background:#171c2e;border-radius:10px}
.picker{display:flex;gap:8px;align-items:center;flex-wrap:wrap;margin:10px 0}
.picker select{background:#171c2e;color:#e8ecf5;border:1px solid #3c4878;border-radius:8px;padding:7px 10px;font-size:.92rem}
details.tours{background:#171c2e;border-radius:10px;padding:4px 10px;margin:6px 0}
details.tours summary{cursor:pointer;padding:8px 0;font-weight:700;color:#ffd56b}
.titem{display:block;padding:8px 2px;border-top:1px solid #232a42;color:#e8ecf5;text-decoration:none}
.titem b{color:#ffe9a8}.live{background:#3a3216;border-radius:10px;padding:8px 10px;margin:6px 0;display:block;
color:#ffe9a8;text-decoration:none}
.groups{display:grid;grid-template-columns:repeat(auto-fit,minmax(230px,1fr));gap:10px}
table.ucl tr.zd td:first-child{box-shadow:inset 4px 0 #3fb36b}table.ucl tr.zp td:first-child{box-shadow:inset 4px 0 #4f7cff}
table.ucl tr.ze td:first-child{box-shadow:inset 4px 0 #c0485a}table.ucl tr.ze td{opacity:.72}
.zl{font-size:.82rem;margin:.2em 0 .5em}.zl span{margin-right:12px}.zl .zd{color:#3fb36b}.zl .zp{color:#7f9dff}.zl .ze{color:#e06b7c}
.podium{display:flex;gap:8px;flex-wrap:wrap;margin:6px 0 10px}.podium div{flex:1;min-width:110px;background:#171c2e;
border-radius:10px;padding:10px;text-align:center;font-weight:700}.podium span{display:block;font-size:1.6rem}
.fame{display:grid;grid-template-columns:repeat(auto-fit,minmax(240px,1fr));gap:10px;margin-top:8px}
.fame .card{background:#171c2e;border-radius:10px;padding:10px 12px}.fame h4{margin:0 0 6px;color:#ffd56b;font-size:.9rem}
.fame .r{display:flex;justify-content:space-between;gap:6px;padding:3px 0;border-top:1px solid #232a42;font-size:.88rem}
.fame .r:first-of-type{border-top:none}.fame .st{white-space:nowrap;color:#ffe9a8}
.badges{display:flex;flex-wrap:wrap;gap:6px;margin:6px 0}.badge{background:#22294a;border:1px solid #34407a;border-radius:9px;
padding:5px 8px;font-size:.85rem}.badge small{display:block;color:#8d96ad;font-size:.75rem}
.icons{font-size:1.05rem;letter-spacing:2px}
.tierrow{display:flex;gap:8px;align-items:flex-start;padding:6px 0;border-top:1px solid #232a42}.tierrow:first-child{border-top:none}
details.deck{border-top:1px solid #262d47;padding:2px 0}details.deck summary{cursor:pointer;padding:6px 0;display:flex;align-items:center;gap:6px;flex-wrap:wrap}details.err{border-top:1px solid #262d47;padding:2px 0}details.err summary{cursor:pointer;padding:7px 0;font-weight:600}details.err .msg{font-family:monospace;font-size:.82rem;background:#0f1430;border:1px solid #262d47;border-radius:6px;padding:6px 8px}details.err ol{margin:4px 0 8px;padding-left:22px}details.err li{margin:3px 0}details.pj{border-top:1px solid #262d47;padding:2px 0}details.pj summary{cursor:pointer;padding:6px 0;display:flex;align-items:center;gap:6px;flex-wrap:wrap}.opts{display:flex;flex-wrap:wrap;gap:6px;margin:4px 0 8px}button.opt{font:inherit;font-size:.88rem;font-weight:600;padding:6px 12px;border-radius:8px;border:1px solid #3a4468;background:#1a2040;color:#e8ecff;cursor:pointer}button.opt.on{background:#ffd56b;color:#1b1600;border-color:#ffd56b}.ver{padding-bottom:6px}.deckcols{display:grid;grid-template-columns:repeat(auto-fit,minmax(210px,1fr));gap:8px}.deckcols h4{margin:4px 0;color:#ffd56b}.deckcols h5{margin:8px 0 2px;color:#9fb3ff;font-size:.8rem;text-transform:uppercase;letter-spacing:.03em}.deckcols ul{margin:0;padding-left:4px;list-style:none;font-size:.86rem}.deckcols .qty{color:#9fb3ff;display:inline-block;min-width:24px}input.buscar{width:100%;box-sizing:border-box;padding:8px;margin:4px 0 8px;border-radius:8px;border:1px solid #3a4468;background:#10142a;color:#e8ecff}.tierrow .chips{display:flex;flex-wrap:wrap;gap:5px}.chip{background:#22294a;border-radius:8px;padding:2px 7px;font-size:.82rem}
.chip .upc{color:#7ee2a1}.chip .dnc{color:#ff8a8a}
.av{display:inline-block;width:28px;height:28px;border-radius:50%;background:#2a2550 50% 50%/cover no-repeat;
vertical-align:middle;margin-right:5px;border:2px solid #7ee2a1;box-sizing:border-box}
.av.ini{display:inline-flex;align-items:center;justify-content:center;font-size:.6rem;font-weight:800;color:#d9ccff;
font-style:normal}
.avbig{display:inline-block;width:92px;height:92px;border-radius:14px;background:#1e2540 50% 50%/cover no-repeat;
border:2px solid #ffd56b;box-sizing:border-box;vertical-align:middle}
.avbig.ini{display:inline-flex;align-items:center;justify-content:center;font-size:1.5rem;font-weight:800;color:#d9ccff}
.champ{display:flex;gap:12px;align-items:center;background:#3a3216;border-radius:12px;padding:10px 12px;margin:10px 0}
.champ .who{font-size:1.1rem;font-weight:800;color:#ffe9a8}.champ .pics{display:flex;gap:6px}
.podium .pics{display:flex;gap:6px;justify-content:center;margin-bottom:4px}
.stairs{display:flex;align-items:flex-end;justify-content:center;gap:6px;max-width:520px;margin:8px auto 14px}
.stairs .col{flex:1;min-width:0;display:flex;flex-direction:column;align-items:center}
.stairs .pics{display:flex;gap:4px;justify-content:center;margin-bottom:4px}
.stairs .pics .avbig{width:62px;height:62px;border-radius:12px}
.stairs .medal{font-size:1.7rem;line-height:1.1}
.stairs .who{font-weight:800;text-align:center;font-size:.9rem;padding:2px 2px 0;overflow-wrap:anywhere}
.stairs .pj{text-align:center;font-size:.76rem;color:#aab4d4;padding:0 2px;overflow-wrap:anywhere}
.stairs .step{margin-top:6px}.stairs .p2 .pics .avbig,.stairs .p3 .pics .avbig{width:52px;height:52px;border-radius:10px}
.stairs .step{width:100%;box-sizing:border-box;border-radius:10px 10px 0 0;display:flex;justify-content:center;
padding-top:8px;font-size:1.7rem;font-weight:900;box-shadow:inset 0 -6px 0 rgba(0,0,0,.18)}
.stairs .p1 .step{height:125px;background:linear-gradient(#ffe08a,#c2911f);color:#3a2a00}
.stairs .p2 .step{height:88px;background:linear-gradient(#eef1f7,#9099ad);color:#262c3a}
.stairs .p3 .step{height:60px;background:linear-gradient(#efb27a,#94592a);color:#3a2210}
.stairs .p1 .who{color:#ffe9a8;font-size:1.02rem}
.how{font-size:.84rem;color:#c9d3f2;margin-top:3px}.how.chk{color:#ffb3b3}
.hlgrid{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:8px;margin:8px 0 12px}
.hlbox{background:#171c2e;border:1px solid #2a3150;border-radius:10px;padding:8px 10px;font-size:.85rem}
.hlbox .k{color:#ffd56b;font-weight:700}.hlbox .v{display:block;font-size:1.25rem;font-weight:800;margin:2px 0;color:#e8ecf5}
.hlbox small{color:#8d96ad}.hlduel h3{margin:0 0 4px;font-size:1rem;color:#ffd56b}.hlduel .ctx{font-size:.85rem;color:#c9d3f2;margin:3px 0 6px}
.hlduel .big{color:#7ee2a1;font-weight:800}.hlduel .bad{color:#ff8a8a;font-weight:800}
form.sign{display:flex;gap:6px;flex-wrap:wrap;margin:8px 0}form.sign input{flex:1;min-width:150px;background:#0f1320;
color:#e8ecf5;border:1px solid #3c4878;border-radius:7px;padding:7px}
"""


def page(body, title=TITLE):
    return f"""<!DOCTYPE html><html lang="es"><head><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1"><title>{html.escape(title)}</title>
<style>{CSS}</style></head><body><main>{body}</main></body></html>"""


def fmt_ts(ts):
    return datetime.fromtimestamp(ts, TZ).strftime("%d/%m/%Y %H:%M")


def q(**kw):
    return "?" + urllib.parse.urlencode({k: v for k, v in kw.items() if v})


def player_link(name, period):
    return f'<a href="/jugador{q(n=name, t=period)}">{html.escape(name)}</a>'


def initials(name):
    words = re.findall(r"[A-Za-z0-9]+", name)
    if not words:
        return "?"
    return (words[0][0] + (words[1][0] if len(words) > 1 else words[0][1:2])).upper()


def avatar(char, cls="av"):
    """Imagen del personaje (o sus iniciales si no hay imagen)."""
    if not char:
        return ""
    title = html.escape(char)
    if char in PORTRAITS.data:
        url = f"/img/{urllib.parse.quote(char)}.jpg?v={int(PORTRAITS.mtime or 0)}"
        return f'<span class="{cls}" title="{title}" style="background-image:url(\'{url}\'){face_style(char)}"></span>'
    return f'<span class="{cls} ini" title="{title}">{html.escape(initials(char))}</span>'


def face_style(char):
    """Acerca y centra la imagen del personaje en su cara (personajes_img.json, "_foco": [x, y, ancho])."""
    f = PORTRAITS.focus.get(char)
    if not f:
        return ""
    fx, fy, w = f
    z = 1 / min(max(w, 0.2), 1.0)
    if z <= 1.001:
        return ";background-size:cover;background-position:50% 50%"

    def pos(c):
        return round(min(max((c * z - 0.5) / (z - 1), 0), 1) * 100, 1)
    return f";background-size:{round(z * 100, 1)}%;background-position:{pos(fx)}% {pos(fy)}%"


def art_url(char):
    if char in ART.data:
        return f"/arte/{urllib.parse.quote(char)}.jpg?v={int(ART.mtime or 0)}"
    if char in PORTRAITS.data:
        return f"/img/{urllib.parse.quote(char)}.jpg?v={int(PORTRAITS.mtime or 0)}"
    return None


def live_html(duels=None):
    """Duelos que se están jugando ahora: personaje de fondo y nombres delante."""
    rooms = live_rooms()
    if not rooms:
        return ""
    duels = duels if duels is not None else load_duels()
    amap = alias_map()
    last = {}  # nombre -> [(ts, personaje)] del más nuevo al más viejo
    for d in duels:
        for t in (0, 1):
            for n, (ch, _pct) in zip(d["raw_names"][t], d["chars"][t]):
                if ch:
                    last.setdefault(n, []).append((d["ts"], ch))

    def char_before(name, ts):
        # el personaje de su último duelo ANTES de esta sala (así no se revela el deck del match en curso)
        for t, ch in last.get(name.lower(), []):
            if t < ts:
                return ch
        return None

    cards = []
    for rm in rooms:
        sides = [[n for n, pos in rm["users"] if pos < rm["t0"]], [n for n, pos in rm["users"] if pos >= rm["t0"]]]
        if not sides[0] or not sides[1]:
            continue
        mid = ""
        if rm["best_of"] > 1:
            names = set(rm["key"][1].split("|"))
            ds = [d for d in duels if d["raw"] == names and d["ts"] >= rm["first_seen"] - 120]
            w = [0, 0]
            for d in ds:
                if d["winner"] in (0, 1):
                    won = set(d["raw_names"][d["winner"]])
                    w[0 if won & {n.lower() for n in sides[0]} else 1] += 1
            mid = f'<div class="vs-info">Match al mejor de {rm["best_of"]} · {w[0]} - {w[1]}</div>'
        halves = []
        for i, names in enumerate(sides):
            ch = char_before(names[0], rm["first_seen"] - 120)
            url = art_url(ch) if ch else None
            bg = (f'<div class="vs-bg" style="background-image:url(\'{url}\')"></div>' if url
                  else '<div class="vs-bg vs-noimg"></div>')
            label = " & ".join(html.escape(canon(n, amap)) for n in names)
            sub = f"<small>{html.escape(ch)}</small>" if ch else ""
            halves.append(f'<div class="vs-side vs-{"lr"[i]}">{bg}<div class="vs-tag">{label}{sub}</div></div>')
        cards.append(f'<div class="vs">{halves[0]}<div class="vs-mid"><b>VS</b></div>{halves[1]}{mid}</div>')
    if not cards:
        return ""
    return ('<h2><span class="live-dot"></span>En vivo</h2><p class="sub">Se actualiza solo. El personaje es el '
            'del último duelo de cada jugador antes de esta sala.</p>' + "".join(cards))


def side_html(names, chars, won, delta=None, period=None):
    parts = []
    for name, (char, pct) in zip(names, chars):
        txt = player_link(name, period) if name and period else html.escape(name or "?")
        if won:
            txt = f'{avatar(char)}<span class="win">{txt}</span>'
        if delta is not None:
            txt += (f' <span class="up">+{delta}</span>' if delta >= 0 else
                    f' <span class="down">−{-delta}</span>')
        if char:
            txt += f' <span class="ch">{html.escape(char)} · {pct}%</span>'
        parts.append(txt)
    return " y ".join(parts) or "?"


def replay_exists(fn):
    return bool(re.fullmatch(r"\d+\.yrpX", fn)) and os.path.isfile(os.path.join(REPLAYS, fn))


def how_it_ended(d):
    """Frase que explica cómo terminó el duelo (quién ganó y por qué), con el resultado original.
    Devuelve (texto, aviso): aviso=True en los casos que conviene revisar (desconexión, fallos)."""
    w, r = d["winner"], d["reason"] or 0

    def who(side):
        names = d["team" + str(side)]
        return names[0] if len(names) == 1 else "el equipo de " + " y ".join(names)
    if w == 2:
        text, warn = "Empate", False
    elif w not in (0, 1):
        text, warn = "El duelo terminó sin ganador", True
    else:
        winner, loser = who(w), who(1 - w)
        lose = {
            0x00: (f"{loser} se rindió", False),
            0x01: ("los LP " + ("del " + loser[3:] if loser.startswith("el ") else "de " + loser) + " llegaron a 0", False),
            0x02: (f"{loser} se quedó sin cartas para robar", False),
            0x03: (("al " + loser[3:] if loser.startswith("el ") else "a " + loser) + " se le acabó el tiempo", False),
            0x04: (f"{loser} perdió por desconexión (se le cerró el juego o se le cayó la conexión)", True),
            0x05: (f"el juego de {loser} envió una respuesta inválida (fallo del programa)", True),
            0x06: ("hubo un error del servidor y se le dio la derrota " + ("al " + loser[3:] if loser.startswith("el ") else "a " + loser), True),
        }
        if r in lose:
            why, warn = lose[r]
            text = f"Ganó {winner}: {why}"
        elif r >= 0x10:
            card = WIN_CARDS.get(r)
            text = f"Ganó {winner} con el efecto de «{card}»" if card else f"Ganó {winner} por el efecto de una carta"
            warn = False
        else:
            text, warn = f"Ganó {winner}", False
    if d["annulled"]:
        text += ". Duelo anulado por 4RMAss"
    elif d["corrected"] is not None and d["corrected"] != w:
        c = d["corrected"]
        text += ". Resultado corregido por 4RMAss: " + ("empate" if c == 2 else f"ganó {who(c)}")
    return text, warn


def duel_line(d, period=None):
    f = None if d.get("disconnect") or d.get("test") else d["final"]
    delta = d.get("delta") or [None, None]
    a = side_html(d["team0"], d["chars"][0], f == 0, delta[0], period)
    b = side_html(d["team1"], d["chars"][1], f == 1, delta[1], period)
    res = "· Empate" if f == 2 else ("· Sin resultado" if f not in (0, 1) else "")
    if d.get("disconnect"):
        res = '· <span class="warn">Desconexión: no cuenta para el ranking</span>'
    if d.get("test"):
        res = '· <span class="warn">Sala de prueba: no cuenta para el ranking</span>'
    how, check = how_it_ended(d)
    how_html = (f'<div class="how{" chk" if check else ""}">🏁 {html.escape(how)}</div>')
    meta = html.escape(fmt_ts(d["ts"]))
    m = d.get("match")
    if m and not m["done"]:
        meta += f' <span class="dl lock">🔒 Duelo {m["n"]} de un match en curso: repeticiones al terminar</span>'
    elif m:
        if m["n"] == m["of"]:
            if any(replay_exists(x) for x in m["files"]):
                meta += (f' <a class="dl" href="/match/{html.escape(m["id"])}.zip" download>'
                         f'⬇ Repeticiones del match ({m["of"]} duelos)</a>')
        else:
            meta += f' <span class="dl lock">🎬 Duelo {m["n"]} del match: repeticiones en su último duelo</span>'
    elif replay_exists(d["file"]):
        meta += f' <a class="dl" href="/replay/{html.escape(d["file"])}" download>⬇ Repetición</a>'
    tour = (f' <a class="tour" style="text-decoration:none" href="/torneo{q(id=d["tour"]["id"])}">🏆 '
            f'{html.escape(d["tour"]["name"])}</a>' if d.get("tour") else "")
    warns = []
    tr = d.get("tour") or {}
    for side in (0, 1):
        for i, (name, bad) in enumerate(zip(d["team" + str(side)], d.get("foreign", [[], []])[side])):
            if bad and tr.get("robo"):  # en Robo de cartas valen las cartas robadas en ese torneo: 1 copia por robo
                stolen = (tr.get("stolen_by") or {}).get(name.lower()) or Counter()
                deck = d["decks"][side][i] if i < len(d.get("decks", [[], []])[side]) else []
                bad = [c for c in bad if deck.count(c) > stolen.get(c, 0)]
            if bad:
                ch = d["chars"][side][i][0] if i < len(d["chars"][side]) else None
                names = [card_label(c) for c in bad]
                shown = ", ".join(names[:5]) + (f" y {len(names) - 5} más" if len(names) > 5 else "")
                warns.append(f'<div class="muted" title="{html.escape(", ".join(names))}"><span class="warn">⚠ Cartas ajenas</span> '
                             f'{html.escape(name)} usó cartas que no son de {html.escape(ch or "su personaje")}: '
                             f'{html.escape(shown)}</div>')
    return f'{a} <b>vs</b> {b} {res}{tour}{how_html}<div class="muted">{meta}</div>{reconnect_note(d)}{"".join(warns)}'


def tier_badge(t):
    cls = "t" + t.replace("+", "p")
    return f'<span class="tier {cls}">{html.escape(t)}</span>'


def form_html(s):
    letters = {"w": ("V", "fw"), "l": ("D", "fl"), "d": ("E", "fd")}
    chips = "".join(f'<i class="{letters[r][1]}">{letters[r][0]}</i>' for r in s["form"])
    streak = f'<span class="streak" title="Victorias seguidas">🔥{s["streak"]}</span>' if s["streak"] >= 2 else ""
    return f'<span class="form" title="Últimos 5 duelos">{chips}</span>{streak}'


def players_table(rows, period):
    if not rows:
        return '<p class="sub">Todavía no hay duelos registrados en esta temporada.</p>'
    head = ('<tr><th>#</th><th>Jugador · forma</th><th>Puntos</th><th>V</th><th>D</th><th>E</th><th>%</th>'
            '<th>Favorito</th></tr>')
    trs = []
    for s in rows:
        trs.append(f'<tr class="top{s["pos"]}"><td>{s["pos"]}</td><td class="n">{player_link(s["name"], period)}'
                   f'<br>{form_html(s)}</td><td class="p">{s["points"]}</td><td>{s["w"]}</td><td>{s["l"]}</td>'
                   f'<td>{s["d"]}</td><td>{s["pct"]}%</td><td class="c">{html.escape(s["favorite"]) or "—"}</td></tr>')
    return f"<table>{head}{''.join(trs)}</table>"


def chars_table(rows):
    if not rows:
        return '<p class="sub">Todavía no hay duelos registrados en esta temporada.</p>'
    head = ('<tr><th>#</th><th>Personaje</th><th>Tier</th><th>Puntos</th><th>V</th><th>D</th><th>E</th>'
            '<th>%</th></tr>')
    trs = []
    for i, s in enumerate(rows, 1):
        trs.append(f'<tr class="top{i}"><td>{i}</td><td class="n">{html.escape(s["name"])}</td>'
                   f'<td>{tier_badge(s["tier"])}</td><td class="p">{s["points"]}</td><td>{s["w"]}</td>'
                   f'<td>{s["l"]}</td><td>{s["d"]}</td><td>{s["pct"]}%</td></tr>')
    return f"<table>{head}{''.join(trs)}</table>"


def usage_html(chars):
    if not chars:
        return '<p class="sub">Todavía no hay datos.</p>'
    total = sum(c["total"] for c in chars) or 1
    rows = sorted(chars, key=lambda c: (-c["total"], c["name"].lower()))[:10]
    top = rows[0]["total"] or 1
    return "".join(f'<div class="usage"><span class="lbl">{html.escape(c["name"])}</span>'
                   f'<span class="b" style="width:{max(4, round(60 * c["total"] / top))}%"></span>'
                   f'<span class="muted">{c["total"]} · {round(100 * c["total"] / total)}%</span></div>'
                   for c in rows)


def matchups_html(hc):
    if not hc:
        return '<p class="sub">Todavía no hay duelos entre personajes distintos.</p>'
    items = sorted(hc.items(), key=lambda kv: (-(sum(v for k, v in kv[1].items())), kv[0]))[:25]
    trs = []
    for (a, b), rec in items:
        n = rec[a] + rec[b] + rec["d"]
        pa = round(100 * (rec[a] + rec["d"] / 2) / n) if n else 50
        if rec[b] > rec[a]:
            a, b, pa = b, a, 100 - pa
        emp = f' <span class="muted">({rec["d"]} E)</span>' if rec["d"] else ""
        trs.append(f'<tr><td class="n">{html.escape(a)} <span class="muted">vs</span> {html.escape(b)}</td>'
                   f'<td>{rec[a]} - {rec[b]}{emp}</td><td>{pa}% - {100 - pa}%</td><td>{n}</td></tr>')
    return ('<table><tr><th>Enfrentamiento</th><th>Resultado</th><th>Porcentaje</th><th>Duelos</th></tr>'
            + "".join(trs) + "</table>")


def bracket_html(t, rounds=None, final_title="Final", champ_box=True):
    """Llaves a dos lados (como un cuadro de torneo): la mitad de arriba entra por la izquierda, la de abajo por la
    derecha y los dos finalistas se encuentran en el centro. Las líneas unen cada llave con la siguiente ronda y el
    camino del ganador va en verde."""
    names = {1: "Final", 2: "Semifinal", 4: "Cuartos de final", 8: "Octavos de final", 16: "Dieciseisavos"}
    rounds = rounds if rounds is not None else t["bracket"]
    if not rounds:
        return ""
    pchars = t.get("pchars") or {}
    W, H, G, Q, C, CF, TOP = 152, 50, 6, 22, 20, 16, 34  # ancho/alto de casilla, separaciones y espacio de arriba
    if any(m.get("steal") for rnd in rounds for m in rnd):
        W = 182  # sitio para la carta robada
    S = len(rounds) - 1  # rondas por lado (sin la final)

    def slot(p, w, win, x, y, side, bye=False, card=None):
        st = f"left:{x}px;top:{y - H / 2:.0f}px;width:{W}px;height:{H}px"
        if p is None:
            return f'<div class="bk-s tbd {side}" style="{st}"><span class="nm">Por definir</span></div>'
        if p == BYE:
            txt = "Pasa directo" if t.get("format") == "champions" else "—"
            return f'<div class="bk-s bye {side}" style="{st}"><span class="nm">{txt}</span></div>'
        cls = " w" if win == p else (" l" if win else "")
        ch = pchars.get(p.lower())
        pic = avatar(ch, "bk-av") if ch else '<span class="bk-av ini">?</span>'
        tip = html.escape(p + (f" · {ch}" if ch else ""))
        sc = "" if bye else w  # si pasa directo no hay marcador
        stl = steal_thumb(card) if card and win == p else ""
        return (f'<div class="bk-s{cls} {side}" style="{st}" title="{tip}">{pic}'
                f'<span class="nm">{html.escape(p)}</span>{stl}<b class="sc">{sc}</b></div>')

    # alturas (centro de cada casilla) de un lado: la 1.ª ronda en parejas, y cada ronda siguiente al medio de su llave
    ys = []
    if S:
        n0 = len(rounds[0])  # casillas por lado en la 1.ª ronda = llaves de la ronda
        ys.append([TOP + H / 2 + i * (H + G) + (i // 2) * Q for i in range(n0)])
        for r in range(1, S):
            prev = ys[-1]
            ys.append([(prev[2 * k] + prev[2 * k + 1]) / 2 for k in range(len(prev) // 2)])
        yf = (ys[-1][0] + ys[-1][1]) / 2
        height = ys[0][-1] + H / 2 + 8
    else:
        yf = TOP + H / 2
        height = yf + H / 2 + 8
    champ = rounds[-1][0]["winner"] if champ_box else None
    need = H / 2 + 30 + 92  # sitio sobre la final para el campeón
    if champ not in (None, BYE) and yf < need:
        d = need - yf
        ys = [[y + d for y in col] for col in ys]
        yf += d
        height += d
    top_h = (ys[0][0] if ys else yf) - H / 2 - 26
    width = 2 * S * (W + C) + 2 * W + CF
    boxes, lines, glines, heads = [], [], [], []

    def colx(r, side):
        return r * (W + C) if side == "L" else width - W - r * (W + C)

    for r in range(S):
        rnd = rounds[r]
        half = len(rnd) // 2
        title = names.get(len(rnd), f"Ronda de {2 * len(rnd)}")
        if r == 0 and t.get("format") == "champions":
            title = "Play-off"
        for side, ms in (("L", rnd[:half]), ("R", rnd[half:])):
            x = colx(r, side)
            heads.append(f'<div class="bk-h" style="left:{x}px;top:{top_h:.0f}px;width:{W}px">{title}</div>')
            for k, m in enumerate(ms):
                ya, yb = ys[r][2 * k], ys[r][2 * k + 1]
                bye = BYE in (m["a"], m["b"])
                boxes.append(slot(m["a"], m["wa"], m["winner"], x, ya, side, bye, m.get("steal")))
                boxes.append(slot(m["b"], m["wb"], m["winner"], x, yb, side, bye, m.get("steal")))
                # corchete hacia la siguiente ronda
                x0 = x + W if side == "L" else x
                xm = x0 + C / 2 if side == "L" else x0 - C / 2
                x1 = x0 + C if side == "L" else x0 - C
                ym = (ya + yb) / 2
                lines.append(f"M{x0} {ya:.0f}H{xm}M{x0} {yb:.0f}H{xm}M{xm} {ya:.0f}V{yb:.0f}M{xm} {ym:.0f}H{x1}")
                wn = m["winner"]
                if wn not in (None, BYE):
                    yw = ya if wn == m["a"] else yb
                    glines.append(f"M{x0} {yw:.0f}H{xm}V{ym:.0f}H{x1}")
    # final en el centro
    fm = rounds[-1][0]
    xl = S * (W + C)
    xr = xl + W + CF
    heads.append(f'<div class="bk-h fin" style="left:{xl}px;top:{yf - H / 2 - 26:.0f}px;width:{2 * W + CF}px">{final_title}</div>')
    boxes.append(slot(fm["a"], fm["wa"], fm["winner"], xl, yf, "L", False, fm.get("steal")))
    boxes.append(slot(fm["b"], fm["wb"], fm["winner"], xr, yf, "R", False, fm.get("steal")))
    lines.append(f"M{xl + W} {yf:.0f}H{xr}")
    if champ_box and fm["winner"] not in (None, BYE):
        ch = pchars.get(fm["winner"].lower())
        pic = avatar(ch, "bk-av big") if ch else ""
        boxes.append(f'<div class="bk-champ" style="left:{xl}px;top:{yf - H / 2 - 30 - 88:.0f}px;width:{2 * W + CF}px">'
                     f'{pic}<div><small>🏆 Campeón</small><b>{html.escape(fm["winner"])}</b></div></div>')
    svg = (f'<svg class="bk-lines" width="{width}" height="{height:.0f}" viewBox="0 0 {width} {height:.0f}">'
           f'<path d="{"".join(lines)}" class="g"/><path d="{"".join(glines)}" class="v"/></svg>')
    tip = (f'<style>@media(min-width:{width + 14}px){{.bk-tip.w{width}{{display:none}}}}</style>'
           f'<p class="bk-tip w{width}">↔ Desliza a los lados para ver todo el cuadro.</p>')
    return (f'{tip}<div class="bk-wrap"><div class="bk" style="width:{width}px;height:{height:.0f}px">'
            f'{svg}{"".join(heads)}{"".join(boxes)}</div></div>')


def assign_steals(t, matches):
    """Modalidad Robo de cartas: pone en cada llave de la eliminatoria (de cualquier formato) la carta que robó el
    ganador. Solo cuentan los robos de la eliminatoria (en grupos y en la Champions, los de después de empezar la
    eliminatoria). Los robos de cada pareja van en orden: el 1.º a su primer cruce, el 2.º al siguiente (doble
    eliminación), y solo si coincide quién ganó."""
    if not t.get("robo"):
        return False
    ko = t.get("ko_start") if t.get("format") in ("grupos+eliminacion", "champions") else None
    by_pair = {}
    for x in sorted(t.get("steals") or [], key=lambda x: (x["ts"], x["id"])):
        if ko is None or x["ts"] >= ko:
            by_pair.setdefault(frozenset((x["winner"].lower(), x["loser"].lower())), []).append(x)
    played = [m for m in matches
              if m.get("winner") not in (None, BYE) and BYE not in (m["a"], m["b"]) and None not in (m["a"], m["b"])]
    ptr, found = {}, False
    for m in sorted(played, key=lambda m: m.get("meet", 0)):
        m.pop("steal", None)
        key = frozenset((m["a"].lower(), m["b"].lower()))
        lst, j = by_pair.get(key, []), ptr.get(key, 0)
        if j < len(lst) and lst[j]["winner"].lower() == m["winner"].lower():
            m["steal"] = lst[j]["card"]
            ptr[key] = j + 1
            found = True
    return found


def steal_thumb(cid):
    """Miniatura de la carta robada en la llave; al tocarla se ve en grande."""
    urls = [u.format(int(cid)) for u in PIC_URLS]
    name = html.escape("Robó «" + card_label(cid) + "»")
    return (f'<img class="stl" src="{urls[0]}" alt="" title="{name}" data-n="{name}" loading="lazy" onclick="cardBig(this)" '
            f'onerror="if(!this.dataset.k){{this.dataset.k=1;this.src=\'{urls[1]}\';return}}'
            f'this.onerror=null;this.src=\'{BLANK_GIF}\'">')


CARD_BIG_JS = ("<script>function cardBig(i){var d=document.createElement('div');d.className='cbig';"
               "var g=document.createElement('img');g.src=i.currentSrc||i.src;var p=document.createElement('p');"
               "p.textContent=i.dataset.n||'';d.appendChild(g);d.appendChild(p);d.onclick=function(){d.remove()};"
               "document.body.appendChild(d)}</script>")
STEAL_NOTE = ('<p class="sub">🃏 Junto al ganador de cada llave sale la carta que le robó al que perdió (tócala para '
              'verla en grande).</p>' + CARD_BIG_JS)


def ko_bracket_html(t):
    """La eliminatoria (eliminación directa, grupos + eliminatoria y Champions) con las cartas robadas."""
    robos = assign_steals(t, [m for rnd in (t.get("bracket") or []) for m in rnd])
    return (STEAL_NOTE if robos else "") + bracket_html(t)


def de_player(p, w, win, pchars, bye=False, card=None):
    if p is None:
        return '<div class="de-p tbd"><span class="nm">Por definir</span></div>'
    if p == BYE:
        return '<div class="de-p tbd"><span class="nm">—</span></div>'
    cls = " w" if win == p else (" l" if win else "")
    ch = pchars.get(p.lower())
    pic = avatar(ch, "bk-av") if ch else '<span class="bk-av ini">?</span>'
    stl = steal_thumb(card) if card and win == p else ""
    return (f'<div class="de-p{cls}" title="{html.escape(p + (f" · {ch}" if ch else ""))}">{pic}'
            f'<span class="nm">{html.escape(p)}</span>{stl}<b>{"" if bye else w}</b></div>')


def de_cols_html(rounds, pchars):
    cols = []
    for rnd in rounds:
        rnd = [m for m in rnd if not (m["a"] == BYE and m["b"] == BYE)]  # cruces vacíos (por los pases directos)
        if not rnd:
            continue
        ms = "".join(f'<div class="de-m">{de_player(m["a"], m["wa"], m["winner"], pchars, BYE in (m["a"], m["b"]), m.get("steal"))}'
                     f'{de_player(m["b"], m["wb"], m["winner"], pchars, BYE in (m["a"], m["b"]), m.get("steal"))}</div>'
                     for m in rnd)
        cols.append(f'<div class="de-col"><h4>{html.escape(rnd[0].get("label", ""))}</h4>{ms}</div>')
    return f'<div class="de-cols">{"".join(cols)}</div>'


def double_html(t):
    de = t.get("de")
    if not de:
        return ""
    pc = t.get("pchars") or {}
    need = t["bo"] // 2 + 1
    robos = assign_steals(t, [m for rnd in de["wb"] + de["lb"] + [de["gf"]] for m in rnd])
    final_txt = ("La gran final la juegan el ganador de cada llave; si gana el que viene de la de perdedores, se juega una "
                 "final más (desempate), porque el otro todavía no había perdido ninguna llave." if t.get("gf_reset") else
                 "La gran final (un solo match) la juegan el ganador de cada llave: quien la gana es el campeón.")
    parts = [f'<h2>Doble eliminación</h2><p class="sub">Al mejor de {t["bo"]}: gana la llave quien gane {need} '
             f'duelo(s) primero. Nadie queda fuera hasta perder 2 llaves: quien pierde en la llave de ganadores (en '
             f'cualquier ronda, también la semifinal y la final) baja a la llave de perdedores, y quien pierde en la de '
             f'perdedores queda eliminado. {final_txt}</p>',
             STEAL_NOTE if robos else "",
             '<h3>🏅 Llave de ganadores</h3>' + bracket_html(t, de["wb"], "Final de ganadores", False)]
    if de["lb"]:
        parts.append('<h3>🔻 Llave de perdedores</h3>' + de_cols_html(de["lb"], pc))
    if de["gf"]:
        parts.append('<h3>🏆 Gran final</h3>' + de_cols_html([[m] for m in de["gf"]], pc))
    champ = de["champ"]
    if champ:
        ch = pc.get(champ.lower())
        pic = avatar(ch, "bk-av big") if ch else ""
        parts.append(f'<div class="de-champ">{pic}<div><small>🏆 Campeón</small><b>{html.escape(champ)}</b></div></div>')
    return "".join(parts)


def tour_champion(t):
    return t["champion"] or t.get("auto_champion") or (
        t["rows"][0]["name"] if t["state"] == "Terminado" and t["rows"] and t["format"] == "liga"
        and t["rows"][0]["total"] else "")


def champ_chars(t):
    """[(jugador, personaje)] del campeón (o de cada miembro de la pareja campeona):
    el personaje con el que ganó su último duelo del torneo (en eliminatoria, la final)."""
    champ = tour_champion(t)
    if not champ:
        return []
    amap = alias_map()
    out = []
    for name in split_team(champ):
        k = canon(name, amap).lower()
        out.append((name, (t.get("wchars") or {}).get(k) or (t.get("lchars") or {}).get(k)))
    return out


def tour_summary(t):
    info = f'{t["label"]} · {t["start_txt"]} al {t["end_txt"]} · {t["state"]}'
    champ = tour_champion(t)
    if champ:
        info += f" · Campeón: {champ}"
    return info


TIE_NOTE = ("Si empatan en puntos, victorias y derrotas, va primero el que menos turnos acumuló "
            "en sus duelos del torneo.")


def league_table(rows, qualify=0, pchars=None):
    if not rows:
        return '<p class="sub">Sin participantes.</p>'
    pchars = pchars or {}
    head = '<tr><th>#</th><th>Jugador</th><th>Pts</th><th>V</th><th>D</th><th>E</th><th>Duelos</th><th>Turnos</th></tr>'
    trs = "".join(f'<tr class="top{i}"><td>{i}{" ✓" if qualify and i <= qualify else ""}</td>'
                  f'<td class="n">{avatar(pchars.get(r["name"].lower()))}{html.escape(r["name"])}</td><td class="p">{r["tpts"]}</td><td>{r["w"]}</td>'
                  f'<td>{r["l"]}</td><td>{r["d"]}</td><td>{r["total"]}</td><td>{r["turns"]}</td></tr>' for i, r in enumerate(rows, 1))
    return f"<table>{head}{trs}</table>"


def rules_html(t):
    if not t.get("rules"):
        return ""
    txt = "<br>".join(html.escape(x) for x in t["rules"].splitlines())
    return f'<h2>📜 Cómo se juega</h2><div class="duel rules">{txt}</div>'


def tournament_body(t):
    parts = [rules_html(t)]
    if t["format"] == "libre":
        mp = t.get("manual_places") or []
        if mp:
            pl = "".join(f'<div class="tline">{MEDAL.get(i, "🎖️")} <b>{i}.º</b> {avatar(t["pchars"].get(u.lower()))}'
                         f'{html.escape(u)}</div>' for i, u in enumerate(mp, 1))
            parts.append(f'<h2>🏁 Puestos finales</h2>{pl}')
        parts.append(f'<h2>Tabla general</h2><p class="sub">Todos los duelos del torneo: 3 puntos por victoria y 1 por '
                     f'empate. {"Los puestos finales los pone 4RMAss según las reglas del torneo." if not mp else ""} '
                     f'{TIE_NOTE}</p>{league_table(t["rows"], 0, t["pchars"])}')
    if t["format"] in ("grupos", "grupos+eliminacion"):
        q = t["qualify"] if t["format"] == "grupos+eliminacion" else 0
        boxes = "".join(f'<div><h3 style="margin:.4em 0">Grupo {html.escape(g)}</h3>{league_table(rows, q, t["pchars"])}</div>'
                        for g, rows in t["group_rows"].items())
        note = (f'<p class="sub">✓ = clasifica a la eliminatoria ({q} por grupo). {TIE_NOTE}</p>' if q
                else f'<p class="sub">{TIE_NOTE}</p>')
        parts.append(f'<h2>Fase de grupos</h2>{note}<div class="groups">{boxes}</div>')
    if t["format"] in ("eliminacion", "grupos+eliminacion"):
        when = (f' <span class="muted">(desde el {html.escape(t["ko_txt"])})</span>'
                if t["format"] == "grupos+eliminacion" and t["ko_txt"] else "")
        parts.append(f'<h2>Eliminatoria{when}</h2><p class="sub">Al mejor de {t["bo"]}: pasa quien gane '
                     f'{t["bo"] // 2 + 1} duelo(s) primero.</p>{ko_bracket_html(t)}')
    if t["format"] == "champions":
        parts.append(champions_html(t))
    if t["format"] == "doble":
        parts.append(double_html(t))
    if t.get("robo"):
        parts.append(robo_html(t))
    if t["format"] == "liga":
        parts.append(f'<h2>Tabla</h2><p class="sub">3 puntos por victoria y 1 por empate. {TIE_NOTE}</p>{league_table(t["rows"], 0, t["pchars"])}')
    return "".join(parts)


def champions_html(t):
    """Fase liga (tabla con las zonas de la Champions y los cruces de cada uno) y la eliminatoria."""
    rows = t.get("league_rows") or []
    n = len(t["everyone"])
    k = champions_sizes(n)
    d = k // 2
    per = t["per_player"] or max((len(r["rivals"]) for r in rows), default=0)
    pc = t["pchars"]
    head = ('<tr><th>#</th><th>Jugador</th><th>Pts</th><th>PJ</th><th>G</th><th>E</th><th>P</th>'
            '<th title="Duelos ganados - duelos perdidos">Dif</th><th>Turnos</th></tr>')
    trs = []
    for i, r in enumerate(rows, 1):
        zone = "zd" if i <= d else ("zp" if i <= d + k else "ze")
        dif = r["dw"] - r["dl"]
        trs.append(f'<tr class="{zone}"><td>{i}</td><td class="n">{avatar(pc.get(r["name"].lower()))}'
                   f'{html.escape(r["name"])}</td><td class="p">{r["pts"]}</td><td>{r["pj"]}/{len(r["rivals"])}</td>'
                   f'<td>{r["g"]}</td><td>{r["e"]}</td><td>{r["p"]}</td><td>{"+" if dif > 0 else ""}{dif}</td>'
                   f'<td>{r["turns"]}</td></tr>')
    legend = (f'<p class="zl"><span class="zd">■ Directo a {html.escape(ROUND_OF.get(k, "la eliminatoria"))}</span> '
              f'<span class="zp">■ Play-off</span>' + (' <span class="ze">■ Eliminado</span>' if n > d + k else "") + "</p>")
    mark = {"w": "✅", "l": "❌", "d": "🤝", "": "⏳"}
    fixtures = "".join(
        f'<div class="duel"><b>{avatar(pc.get(r["name"].lower()))}{html.escape(r["name"])}</b><div class="muted">'
        + " · ".join(f'{mark[res]} {html.escape(op)}' + (f" ({wa}-{wb})" if t["bo"] > 1 and (wa or wb) else "")
                     for op, res, wa, wb in sorted(r["rivals"], key=lambda x: x[0].lower()))
        + "</div></div>" for r in sorted(rows, key=lambda r: r["name"].lower()))
    pots = ""
    if len(t["pots"]) > 1:
        pots = "".join(f'<div class="duel"><b>Bombo {i}</b><div class="muted">{html.escape(", ".join(p))}</div></div>'
                       for i, p in enumerate(t["pots"], 1))
        pots = f'<details class="tours"><summary>🎱 Bombos del sorteo</summary>{pots}</details>'
    bo = (f" Cada partido es al mejor de {t['bo']}: lo gana quien llegue primero a {t['bo'] // 2 + 1} victoria(s)."
          if t["bo"] > 1 else " Cada partido es un duelo.")
    when = f' <span class="muted">(hasta el {html.escape(t["ko_txt"])})</span>' if t["ko_txt"] else ""
    out = (f'<h2>Fase liga{when}</h2><p class="sub">{html.escape(champions_text(n, per, t["pots"] or [1]))}{bo} '
           f'Desempate: diferencia de duelos, duelos ganados y, si siguen iguales, el que menos turnos acumuló.</p>'
           f'{legend}<table class="ucl">{head}{"".join(trs)}</table>'
           f'<details class="tours"><summary>📋 Partidos de cada jugador (✅ ganó · ❌ perdió · 🤝 empate · ⏳ por jugar)</summary>'
           f'{fixtures}</details>{pots}')
    when = f' <span class="muted">(desde el {html.escape(t["ko_txt"])})</span>' if t["ko_txt"] else ""
    out += (f'<h2>Eliminatoria{when}</h2><p class="sub">Al mejor de {t["bo"]}: pasa quien gane {t["bo"] // 2 + 1} '
            f'duelo(s) primero. Los cruces salen de la tabla de la fase liga cuando empieza la eliminatoria.</p>'
            f'{ko_bracket_html(t)}')
    return out


def tournaments_list_html(tours):
    if not tours:
        return '<p class="sub">Todavía no hay torneos. 4RMAss los anuncia aquí cuando los organiza.</p>'
    ordered = sorted(tours, key=lambda t: -t["start"])
    live = "".join(f'<a class="live" href="/torneo{q(id=t["id"])}">🔴 En curso: <b>{html.escape(t["name"])}</b>'
                   f'<div class="muted">{html.escape(tour_summary(t))}</div></a>'
                   for t in ordered if t["state"] == "En curso")
    upcoming = sorted((t for t in ordered if t["state"] == "Próximo"), key=lambda t: t["start"])
    if upcoming:
        live += ('<details class="tours" open><summary>📅 Próximos torneos</summary>'
                 + "".join(f'<a class="titem" href="/torneo{q(id=t["id"])}"><b>{html.escape(t["name"])}</b>'
                           f'{" · inscripciones abiertas" if t["open"] else ""}'
                           f'<div class="muted">{html.escape(tour_summary(t))}</div></a>' for t in upcoming)
                 + "</details>")
    cats = {}
    for t in ordered:  # cada tipo en su apartado, del más reciente al primero
        cats.setdefault(t["category"], []).append(t)
    boxes = "".join(
        f'<details class="tours"><summary>🏆 {html.escape(cat)} ({len(lst)})</summary>'
        + "".join(f'<a class="titem" href="/torneo{q(id=t["id"])}">'
                  f'{"".join(avatar(c) for _n, c in champ_chars(t) if c)}<b>{html.escape(t["name"])}</b>'
                  f'<div class="muted">{html.escape(tour_summary(t))}</div></a>' for t in lst)
        + "</details>" for cat, lst in cats.items())
    return live + boxes


def render_tournament(params):
    tid = (params.get("id") or [""])[0]
    duels = load_duels()
    _p, _c, tours = stats(duels)
    t = next((x for x in tours if x["id"] == tid), None)
    back = '<p><a href="/">← Volver al ranking</a></p>'
    if not t:
        return page(f'{back}<p>No existe ese torneo.</p>', "Torneo · " + TITLE)
    mine = sorted((d for d in duels if d.get("tour") is t), key=lambda d: -d["ts"])
    def phase(d):
        return f'<div class="muted">{html.escape(d["phase"])}</div>' if d.get("phase") else ""

    dl = ("".join(f'<div class="duel">{phase(d)}{duel_line(d, "todo")}</div>' for d in mine)
          or '<p class="sub">Todavía no hay duelos.</p>')
    bonus = f" (+{round(t['bonus'])} puntos de bono)" if t["champion"] and t["bonus"] else ""
    signup = ""
    if t["open"]:
        lst = ", ".join(html.escape(n) for n in t["signups"]) or "—"
        form = ""
        if t["state"] == "Próximo":
            msg = '<p class="sub" style="color:#7ee2a1">¡Listo, quedaste inscrito!</p>' if params.get("ok") else ""
            form = (f'{msg}<form class="sign" method="post" action="/inscribir"><input type="hidden" name="id" '
                    f'value="{html.escape(t["id"])}"><input name="nombre" maxlength="30" required '
                    f'placeholder="Tu nombre en EDOPro"><button>Inscribirme</button></form>')
        signup = (f'<h2>Inscripciones</h2><p class="sub">Escribe tu nombre tal como lo usas en EDOPro.</p>{form}'
                  f'<p class="sub">Inscritos ({len(t["signups"])}): {lst}</p>')
    champ_box = ""
    cc = champ_chars(t)
    if cc:
        pics = "".join(avatar(c, "avbig") for _n, c in cc if c)
        with_ = " y ".join(f"{html.escape(n)} ({html.escape(c)})" if c else html.escape(n) for n, c in cc)
        champ_box = (f'<div class="champ">{f"<div class=pics>{pics}</div>" if pics else ""}<div>'
                     f'<div class="muted">🥇 Campeón</div><div class="who">{with_}</div></div></div>')
    people = ", ".join(f'{n} ({t["pchars"][n.lower()]})' if n.lower() in t["pchars"] else n
                       for n in t["everyone"]) or "—"
    body = f"""{back}<h1>🏆 {html.escape(t["name"])}</h1>
<p class="sub">{html.escape(tour_summary(t))}{html.escape(bonus)}</p>
{champ_box}
<p class="sub">Participantes: {html.escape(people)}. Los duelos del torneo valen el doble en la tabla general.</p>
{signup}
{tournament_body(t)}
<h2>Duelos del torneo</h2>{dl}
<footer>v{VERSION}</footer>"""
    return page(body, t["name"] + " · " + TITLE)


# ---------------------------------------------------------------- salón de la fama automático
def tour_podium(t):
    """Podio de un torneo terminado: 1.º el campeón, 2.º el que perdió la final (o el 2.º de la tabla) y
    3.º el que más puntos y victorias consiguió en el torneo entre los demás (si empatan, el de menos turnos)."""
    champ = tour_champion(t)
    if not champ:
        return []
    if t.get("manual_places"):  # puestos puestos a mano por 4RMAss
        mp = t["manual_places"]
        out = [["🥇", mp[0], [c for _n, c in champ_chars(t) if c]]]
        out += [[m, u, place_chars(t, u)] for m, u in zip(("🥈", "🥉"), mp[1:3])]
        return out
    second = ""
    if t.get("bracket"):
        final = t["bracket"][-1][0]
        if final["winner"]:
            second = final["b"] if final["winner"] == final["a"] else final["a"]
    else:
        rows = [r for r in t["rows"] if r["total"] and r["name"].lower() != champ.lower()]
        second = rows[0]["name"] if rows else ""
    if second in (None, BYE):
        second = ""
    taken = {champ.lower(), second.lower()}
    rest = sorted((r for r in t["rows"] if r["total"] and r["name"].lower() not in taken),
                  key=lambda r: (-r["tpts"], -r["w"], r["turns"], r["name"].lower()))
    third = (t.get("de") or {}).get("third")
    if third and third.lower() not in taken:
        rest = [r for r in rest if r["name"].lower() == third.lower()] + [r for r in rest if r["name"].lower() != third.lower()]
    out = [["🥇", champ, [c for _n, c in champ_chars(t) if c]]]
    if second:
        out.append(["🥈", second, place_chars(t, second)])
    if rest:
        out.append(["🥉", rest[0]["name"], place_chars(t, rest[0]["name"])])
    return out


def tour_places(t):
    """Puestos de todos los que jugaron un torneo terminado: [(puesto, unidad)]. Los 3 primeros son los del podio
    y del 4.º en adelante sigue la misma regla que el 3.º: más puntos, más victorias y, si empatan, menos turnos."""
    pod = tour_podium(t)
    if not pod:
        return []
    if t.get("manual_places"):
        out = list(enumerate(t["manual_places"], 1))
        taken = {u.lower() for _i, u in out}
        rest = sorted((r for r in t["rows"] if r["total"] and r["name"].lower() not in taken),
                      key=lambda r: (-r["tpts"], -r["w"], r["turns"], r["name"].lower()))
        return out + [(len(out) + i, r["name"]) for i, r in enumerate(rest, 1)]
    out = [(i, unit) for i, (_m, unit, _c) in enumerate(pod, 1)]
    taken = {u.lower() for _i, u in out}
    rest = sorted((r for r in t["rows"] if r["total"] and r["name"].lower() not in taken),
                  key=lambda r: (-r["tpts"], -r["w"], r["turns"], r["name"].lower()))
    out += [(len(out) + i, r["name"]) for i, r in enumerate(rest, 1)]
    return out


def player_tours(name, all_tours, duels):
    """Torneos terminados en que jugó «name» (el más reciente primero):
    [{puesto, de, torneo, personajes, pareja}]. Los personajes son los que usó en sus duelos de ese torneo."""
    amap = alias_map()
    key = canon(name, amap).lower()
    used = {}  # id del torneo -> personajes que usó en sus duelos del torneo (en orden)
    for d in sorted(duels, key=lambda d: d["ts"]):
        t = d.get("tour")
        if not t or not valid_duel(d):
            continue
        for side in (0, 1):
            for n, (c, _p) in zip(d["team" + str(side)], d["chars"][side]):
                if c and canon(n, amap).lower() == key:
                    lst = used.setdefault(t["id"], [])
                    if c not in lst:
                        lst.append(c)
    out = []
    for t in sorted((t for t in all_tours if t["state"] == "Terminado"), key=lambda t: -t["end"]):
        places = tour_places(t)
        for place, unit in places:
            members = split_team(unit)
            if key not in {canon(m, amap).lower() for m in members}:
                continue
            chars = list(used.get(t["id"]) or [])
            if not chars:
                c = ((t.get("wchars") or {}).get(key) if place == 1 else None) or (t.get("lchars") or {}).get(key) \
                    or (t.get("pchars") or {}).get(unit.lower())
                chars = [c] if c else []
            mates = [m for m in members if canon(m, amap).lower() != key]
            out.append({"puesto": place, "de": len(places), "torneo": t, "personajes": chars, "pareja": mates})
            break
    return out


MEDAL = {1: "🥇", 2: "🥈", 3: "🥉"}


def player_tours_html(name, all_tours, duels):
    rows = player_tours(name, all_tours, duels)
    if not rows:
        return '<h2>🏆 Torneos</h2><p class="sub">Todavía no terminó ningún torneo en el que haya jugado.</p>'
    cnt = Counter(r["puesto"] for r in rows)
    medals = (f'<div class="tpods"><span>🥇 1.º × {cnt[1]}</span><span>🥈 2.º × {cnt[2]}</span>'
              f'<span>🥉 3.º × {cnt[3]}</span><span class="muted">de {len(rows)} '
              f'{"torneo jugado" if len(rows) == 1 else "torneos jugados"}</span></div>')

    def line(r, show_char=True):
        t = r["torneo"]
        who = ""
        if show_char:
            who = (" con " + ", ".join(f'{avatar(c)}<b>{html.escape(c)}</b>' for c in r["personajes"])
                   if r["personajes"] else " (personaje no reconocido)")
        mate = f' · en pareja con {html.escape(" y ".join(r["pareja"]))}' if r["pareja"] else ""
        return (f'<div class="tline">{MEDAL.get(r["puesto"], "🎖️")} <b>{r["puesto"]}.º de {r["de"]}</b> en '
                f'<a href="/torneo{q(id=t["id"])}">{html.escape(t["name"])}</a>{who}{mate}'
                f'<span class="muted"> · {html.escape(t["end_txt"])}</span></div>')

    best = min(r["puesto"] for r in rows)
    best_html = "".join(line(r) for r in rows if r["puesto"] == best)
    # por personaje: cada torneo en que lo usó y su puesto
    by_char = {}
    for r in rows:
        for c in r["personajes"] or ["Personaje no reconocido"]:
            by_char.setdefault(c, []).append(r)
    cards = []
    for c, lst in sorted(by_char.items(), key=lambda kv: (min(r["puesto"] for r in kv[1]), -len(kv[1]), kv[0].lower())):
        b = min(r["puesto"] for r in lst)
        lst = sorted(lst, key=lambda r: (r["puesto"], -r["torneo"]["end"]))
        cards.append(f'<div class="duel"><div class="tchar">{avatar(c) if c != "Personaje no reconocido" else ""}'
                     f'<b>{html.escape(c)}</b><span class="muted"> · {len(lst)} torneo{"s" if len(lst) != 1 else ""} · '
                     f'mejor puesto: {MEDAL.get(b, "")} {b}.º</span></div>'
                     + "".join(line(r, False) for r in lst) + "</div>")
    return (f'<h2>🏆 Torneos</h2><p class="sub">Sus puestos en los torneos terminados del server, de siempre '
            f'(no depende de la temporada elegida arriba).</p>{medals}'
            f'<h3 class="th3">Su mejor participación</h3>{best_html}'
            f'<h3 class="th3">Con cada personaje</h3>{"".join(cards)}')


def place_chars(t, unit):
    """Personajes con los que jugó su último duelo del torneo un jugador (o cada miembro de la pareja)."""
    amap = alias_map()
    return [c for c in ((t.get("lchars") or {}).get(canon(n, amap).lower()) for n in split_team(unit)) if c]


def salon_data(all_tours):
    """Salón de la Fama: lo escrito en salon_fama.json más los campeones de los torneos del servidor."""
    data = load_json(SALON, {})
    cats = [{"nombre": c.get("nombre", ""), "campeones": [list(x) for x in c.get("campeones") or []]}
            for c in data.get("categorias") or []]
    last = data.get("ultimo_torneo") or {}
    amap = alias_map()
    finished = sorted((t for t in all_tours if t["state"] == "Terminado" and tour_champion(t)),
                      key=lambda t: t["end"])
    for t in finished:
        champ = tour_champion(t)
        cat = next((c for c in cats if c["nombre"].strip().lower() == t["category"].strip().lower()), None)
        if cat is None:
            cat = {"nombre": t["category"], "campeones": []}
            cats.append(cat)
        key = canon(champ, amap).lower()
        entry = next((e for e in cat["campeones"] if canon(str(e[0]), amap).lower() == key), None)
        if entry:
            entry[1] = int(entry[1]) + 1
        else:
            cat["campeones"].append([champ, 1])
        cat["campeones"].sort(key=lambda e: -int(e[1]))
    if finished:
        pod = tour_podium(finished[-1])
        if pod:
            last = {"nombre": finished[-1]["name"], "podio": pod,
                    "personajes": [c for _n, c in champ_chars(finished[-1]) if c]}
    return cats, last


# ---------------------------------------------------------------- logros
ACHIEVEMENTS = [
    ("first", "🎉", "Primera victoria", "Ganó su primer duelo"),
    ("w10", "🔟", "10 victorias", "Ganó 10 duelos"),
    ("w25", "🏅", "25 victorias", "Ganó 25 duelos"),
    ("w50", "👑", "50 victorias", "Ganó 50 duelos"),
    ("s3", "🔥", "Racha de 3", "Ganó 3 duelos seguidos"),
    ("s5", "☄️", "Racha de 5", "Ganó 5 duelos seguidos"),
    ("s10", "🌋", "Racha de 10", "Ganó 10 duelos seguidos"),
    ("giant", "🗡️", "Matagigantes", "Le ganó a un personaje SSS o SS con uno de tier C o D"),
    ("upset", "⚡", "Gran sorpresa", "Ganó 40 puntos o más en un solo duelo"),
    ("collector", "🎭", "Coleccionista", "Jugó con 5 personajes distintos"),
    ("loyal", "❤️", "Fiel", "Jugó 10 duelos con el mismo personaje"),
    ("champ", "🏆", "Campeón", "Ganó un torneo del servidor"),
]


def achievements(duels, all_tours):
    """Logros de cada jugador con todos sus duelos (se llama justo después de stats() de todo el historial)."""
    tier, _points, _default = tiers_info()
    wins, streak, best, chars, got = Counter(), Counter(), Counter(), {}, {}

    def give(k, code):
        got.setdefault(k, set()).add(code)

    for d in sorted((d for d in duels if valid_duel(d)), key=lambda d: d["ts"]):
        for side in (0, 1):
            won = d["final"] == side
            opp = [c for c, _p in d["chars"][1 - side]]
            for name, (c, _pct) in zip(d["team" + str(side)], d["chars"][side]):
                k = name.lower()
                if c:
                    chars.setdefault(k, Counter())[c] += 1
                if won:
                    wins[k] += 1
                    streak[k] += 1
                    best[k] = max(best[k], streak[k])
                    if c and tier(c) in ("C", "D") and any(o and tier(o) in ("SSS", "SS") for o in opp):
                        give(k, "giant")
                    if (d.get("delta") or [0, 0])[side] >= 40:
                        give(k, "upset")
                elif d["final"] != 2:
                    streak[k] = 0
    for k, w in wins.items():
        for n, code in ((1, "first"), (10, "w10"), (25, "w25"), (50, "w50")):
            if w >= n:
                give(k, code)
    for k, b in best.items():
        for n, code in ((3, "s3"), (5, "s5"), (10, "s10")):
            if b >= n:
                give(k, code)
    for k, cs in chars.items():
        if len(cs) >= 5:
            give(k, "collector")
        if cs and max(cs.values()) >= 10:
            give(k, "loyal")
    for t in all_tours:
        champ = tour_champion(t)
        if t["state"] == "Terminado" and champ:
            for m in split_team(champ):
                give(m.lower(), "champ")
    return {k: [a for a in ACHIEVEMENTS if a[0] in codes] for k, codes in got.items()}


def achievements_html(players, ach):
    rows = [(s, ach.get(s["key"], [])) for s in players]
    rows = [(s, a) for s, a in rows if a]
    if not rows:
        return ""
    items = "".join(f'<div class="r"><span>{html.escape(s["name"])}</span><span class="icons" '
                    f'title="{html.escape(", ".join(x[2] for x in a))}">{"".join(x[1] for x in a)}</span></div>'
                    for s, a in sorted(rows, key=lambda r: -len(r[1])))
    legend = " · ".join(f"{a[1]} {a[2]}" for a in ACHIEVEMENTS)
    return (f'<h2>🏅 Logros</h2><details class="tours"><summary>Ver los logros de cada jugador</summary>'
            f'<div class="fame"><div class="card">{items}</div></div><p class="muted">{html.escape(legend)}</p>'
            f'</details>')


# ---------------------------------------------------------------- la mayor sorpresa
def biggest_upset(duels):
    best = None
    for d in duels:
        if not valid_duel(d) or d["final"] not in (0, 1) or not d.get("delta"):
            continue
        g = d["delta"][d["final"]]
        if g > 0 and (best is None or g > best[0]):
            best = (g, d)
    return best


def upsets_html(period_duels, key):
    week = [d for d in period_duels if d["ts"] >= time.time() - 7 * 86400]
    parts = []
    for label, lst in (("Esta semana", week), (period_label(key), period_duels)):
        b = biggest_upset(lst)
        if b:
            parts.append(f'<p class="sub"><b>{html.escape(label)}:</b> +{b[0]} puntos</p>'
                         f'<div class="duel">{duel_line(b[1], key)}</div>')
    if not parts:
        return ""
    return ('<h2>⚡ La mayor sorpresa</h2><p class="sub">El duelo en que el ganador sumó más puntos '
            'venciendo a alguien que era favorito.</p>' + "".join(parts))


# ---------------------------------------------------------------- estadísticas de cartas
CARD_NAMES = {"mtime": None, "names": {}}


def card_names():
    try:
        mtime = os.path.getmtime(CARDS)
    except OSError:
        return {}
    if CARD_NAMES["mtime"] != mtime:
        data = load_json(CARDS, {})
        CARD_NAMES["names"] = {int(k): v for k, v in (data.get("n") or {}).items()}
        CARD_NAMES["mtime"] = mtime
    return CARD_NAMES["names"]


def cards_html(period_duels):
    names = card_names()
    if not names:
        return ""
    used, won, decks = Counter(), Counter(), 0
    for d in period_duels:
        if not valid_duel(d):
            continue
        for side in (0, 1):
            for deck in (d.get("decks") or [[], []])[side]:
                cards = {names[c] for c in deck if c in names}
                if not cards:
                    continue
                decks += 1
                for c in cards:
                    used[c] += 1
                    if d["final"] == side:
                        won[c] += 1
    if not decks:
        return ""
    top = used.most_common(15)
    min_uses = max(3, round(decks * 0.1))
    best = sorted(((c, won[c] / n, n) for c, n in used.items() if n >= min_uses), key=lambda x: (-x[1], -x[2]))[:10]

    def table(rows, head):
        return (f'<table><tr><th>Carta</th><th>{head[0]}</th><th>{head[1]}</th></tr>'
                + "".join(f'<tr><td class="n">{html.escape(c)}</td><td>{a}</td><td>{b}</td></tr>' for c, a, b in rows)
                + "</table>")
    t1 = table([(c, f"{round(100 * n / decks)}%", f"{round(100 * won[c] / n)}%") for c, n in top],
               ("En decks", "Ganan"))
    t2 = (table([(c, f"{round(100 * w)}%", n) for c, w, n in best], ("Ganan", "Decks")) if best else
          f'<p class="sub">Todavía faltan duelos (cada carta necesita estar en {min_uses} decks).</p>')
    return (f'<h2>🃏 Estadísticas de cartas</h2><details class="tours"><summary>Ver las cartas más usadas y las que más '
            f'ganan ({decks} decks)</summary><h3 style="margin:.6em 0 .3em">Las más usadas</h3>{t1}'
            f'<h3 style="margin:.9em 0 .3em">Las que más ganan</h3><p class="muted">Solo cartas que estuvieron en '
            f'{min_uses} decks o más.</p>{t2}</details>')


# ---------------------------------------------------------------- tier list en vivo
class Decks:
    """decks.json en memoria (se vuelve a leer solo si cambió)."""
    def __init__(self):
        self.mtime, self.data = None, {}

    def get(self):
        try:
            m = os.path.getmtime(DECKS)
        except OSError:
            return {}
        ov = CHAR_CARDS_V["v"]
        if m != self.mtime or ov != getattr(self, "ov", None):
            data = load_json(DECKS, {})
            names, types = data.setdefault("nombres", {}), data.setdefault("tipos", {})
            for r in char_cards_rows():
                only = set(json.loads(r["decks"] or "[]"))
                for c in data.get("personajes") or []:
                    if c["nombre"] != r["char"]:
                        continue
                    for d in c.get("decks") or []:
                        if only and d["nombre"] not in only:
                            continue
                        nk = card_norm(r["name"] or names.get(str(r["cid"])) or "")
                        if any(r["cid"] == cid or (nk and card_norm(names.get(str(cid)) or "") == nk)
                               for k in ("main", "extra", "side") for cid, _n in d.get(k) or []):
                            continue  # ya está en el deck (esa u otra versión de la carta): manda la versión del deck
                        d.setdefault(r["section"] or "main", []).append([r["cid"], 1])
                names[str(r["cid"])] = r["name"] or names.get(str(r["cid"])) or str(r["cid"])
                if r["type"] is not None:
                    types[str(r["cid"])] = r["type"]
            self.data, self.mtime, self.ov = data, m, ov
        return self.data

    def deck(self, ci, di):
        try:
            c = self.get().get("personajes", [])[int(ci)]
            return c["nombre"], c["decks"][int(di)]
        except (IndexError, ValueError, KeyError, TypeError):
            return None, None


DECKS_DATA = Decks()


def decks_count():
    return sum(len(c.get("decks") or []) for c in DECKS_DATA.get().get("personajes") or [])


def decks_html():
    """Apartado de la página principal: la lista se descarga recién al abrirlo (la página sigue siendo liviana)."""
    total = decks_count()
    if not total:
        return ""
    script = ("<script>(function(){var box=document.getElementById('decks');if(!box)return;"
              "box.addEventListener('toggle',function(ev){var d=ev.target;if(!d.open)return;"
              "if(d.classList.contains('pj')){var o=d.querySelectorAll('.opt');if(o.length==1&&!o[0].classList.contains('on'))"
              "verDeck(o[0]);return}"
              "if(d.dataset.ok||!d.dataset.u)return;"
              "d.dataset.ok=1;var t=d.querySelector('.cargar');fetch(d.dataset.u).then(function(r){return r.text()})"
              ".then(function(h){t.innerHTML=h;t.classList.remove('muted')}).catch(function(){t.textContent="
              "'No se pudo cargar.';delete d.dataset.ok})},true);"
              "box.addEventListener('click',function(ev){var b=ev.target.closest('.opt');if(b)verDeck(b)})})();"
              "function verDeck(b){var pj=b.closest('.pj'),v=pj.querySelector('.ver');"
              "pj.querySelectorAll('.opt').forEach(function(x){x.classList.toggle('on',x===b)});"
              "var top='<p class=\"muted\">'+b.dataset.c+'</p><p><a class=\"dl\" href=\"'+b.dataset.u+'.ydk\">"
              "⬇ Descargar .ydk</a></p>';"
              "if(b.dataset.h){v.innerHTML=top+b.dataset.h;v.classList.remove('muted');return}"
              "v.innerHTML='Cargando…';v.classList.add('muted');fetch(b.dataset.u).then(function(r){return r.text()})"
              ".then(function(h){b.dataset.h=h;if(b.classList.contains('on')){v.innerHTML=top+h;v.classList.remove('muted')}})"
              ".catch(function(){v.textContent='No se pudo cargar.'})}"
              "function buscarDeck(v){v=v.toLowerCase();document.querySelectorAll('#decks details.pj').forEach("
              "function(d){d.style.display=d.dataset.f.indexOf(v)<0?'none':''})}</script>")
    return (f'<h2>🗂️ Decks de personajes</h2><details class="tours" id="decks" data-u="/decks"><summary>Ver los '
            f'{total} decks</summary><div class="cargar muted">Cargando…</div></details>{script}')


def decks_by_character():
    """Agrupa los decks por personaje: las versiones manga ("X (Manga)") van dentro de "X" como opción "Manga".
    "Leo & Luna (Manga)" va dentro de Leo y también de Luna. Devuelve [(personaje, [(etiqueta, ci, di, deck)])]."""
    chars = DECKS_DATA.get().get("personajes") or []
    groups, order = {}, []

    def add(base, item, avatar_name):
        if base not in groups:
            groups[base] = {"anime": [], "manga": [], "av": []}
            order.append(base)
        groups[base]["manga" if item[3] else "anime"].append(item)
        groups[base]["av"].append(avatar_name)

    for ci, c in enumerate(chars):
        name = c["nombre"]
        manga = name.endswith(" (Manga)")
        base = name[:-len(" (Manga)")] if manga else name
        bases = [b.strip() for b in base.split("&")] if manga and "&" in base else [base]
        for di, d in enumerate(c.get("decks") or []):
            for b in bases:
                add(b, (ci, di, d, manga), name)
    out = []
    for base in sorted(order, key=lambda x: x.lower()):
        g = groups[base]
        opts = []
        for kind, items in (("Anime", g["anime"]), ("Manga", g["manga"])):
            for ci, di, d, _m in items:
                label = kind if len(items) == 1 else (d["nombre"] if kind == "Anime" else f'Manga · {d["nombre"]}')
                opts.append((label, ci, di, d))
        av = next((n for n in [base] + g["av"] if n in PORTRAITS.data), base)
        out.append((base, av, opts))
    return out


def decks_list_html():
    rows = []
    for base, av, opts in decks_by_character():
        buttons, find = [], [base]
        for label, ci, di, d in opts:
            m, e, sd = (sum(n for _cid, n in d.get(k) or []) for k in ("main", "extra", "side"))
            find.append(label)
            buttons.append(f'<button type="button" class="opt" data-u="/deck/{ci}/{di}" '
                           f'data-c="Main {m} · Extra {e} · Side {sd}">{html.escape(label)}</button>')
        n = len(opts)
        rows.append(
            f'<details class="pj" data-f="{html.escape(" ".join(find).lower())}"><summary>{avatar(av)} '
            f'<b>{html.escape(base)}</b> <span class="muted">· {n} deck{"s" if n != 1 else ""}</span></summary>'
            f'<div class="opts">{"".join(buttons)}</div><div class="ver muted">Elige un deck.</div></details>')
    return ('<p class="sub">Toca un personaje y elige su deck para ver sus cartas. ⬇ Descargar .ydk: lo guardas en la '
            'carpeta deck de EDOPro para usarlo.</p><input class="buscar" type="search" placeholder="Buscar personaje" '
            f'oninput="buscarDeck(this.value)">{"".join(rows)}')


DECK_GROUPS = ["Monstruos Normales", "Monstruos de Efecto", "Monstruos de Ritual", "Monstruos de Péndulo",
               "Monstruos de Fusión", "Monstruos Synchro", "Monstruos Xyz", "Monstruos Link", "Tokens",
               "Mágicas (Spell)", "Trampas (Trap)", "Skill", "Otras"]


def deck_group(t):
    """Apartado de la lista del deck según el tipo de la carta (como en Yugipedia / Yu-Gi-Oh! Fandom)."""
    if t is None:
        return "Otras"
    if t & 0x8000000:
        return "Skill"
    if t & 0x2:
        return "Mágicas (Spell)"
    if t & 0x4:
        return "Trampas (Trap)"
    if not t & 0x1:
        return "Otras"
    for bit, name in ((0x40, "Monstruos de Fusión"), (0x2000, "Monstruos Synchro"), (0x800000, "Monstruos Xyz"),
                      (0x4000000, "Monstruos Link"), (0x80, "Monstruos de Ritual"), (0x1000000, "Monstruos de Péndulo"),
                      (0x4000, "Tokens")):
        if t & bit:
            return name
    return "Monstruos Normales" if t & 0x10 and not t & 0x20 else "Monstruos de Efecto"


def deck_list_html(d):
    data = DECKS_DATA.get()
    names, types = data.get("nombres") or {}, data.get("tipos") or {}
    cols = []
    for key, title in (("main", "Main Deck"), ("extra", "Extra Deck"), ("side", "Side Deck")):
        cards = d.get(key) or []
        if not cards:
            continue
        groups = {}
        for cid, n in cards:
            groups.setdefault(deck_group(types.get(str(cid))), []).append((cid, n))
        parts = []
        for g in DECK_GROUPS:
            if g not in groups:
                continue
            items = "".join(f'<li><span class="qty">{n}×</span> {html.escape(names.get(str(cid), str(cid)))}</li>'
                            for cid, n in groups[g])
            parts.append(f'<h5>{g} ({sum(n for _c, n in groups[g])})</h5><ul>{items}</ul>')
        cols.append(f'<div><h4>{title} ({sum(n for _c, n in cards)})</h4>{"".join(parts)}</div>')
    return f'<div class="deckcols">{"".join(cols)}</div>'


def deck_ydk(d):
    lines = ["#created by Anime Server by 4RMAss", "#main"]
    for key, head in (("main", None), ("extra", "#extra"), ("side", "!side")):
        if head:
            lines.append(head)
        for cid, n in d.get(key) or []:
            lines += [str(cid)] * n
    return ("\n".join(lines) + "\n").encode("utf-8")


def tierlist_html(chars):
    tier, points, _default = tiers_info()
    order = sorted(points, key=lambda t: -points[t])
    live = {c["name"]: c["points"] for c in chars}
    all_names = set(tiers_json().get("personajes") or {}) | set(live)

    def performs(p):
        return next((t for t in order if p >= points[t]), order[-1])

    rows = []
    for t in order:
        members = sorted((n for n in all_names if tier(n) == t), key=lambda n: (-live.get(n, points[t]), n.lower()))
        if not members:
            continue
        chips = []
        for n in members:
            p = live.get(n)
            if p is None:
                chips.append(f'<span class="chip muted">{html.escape(n)}</span>')
                continue
            pt = performs(p)
            arrow = ""
            if order.index(pt) < order.index(t):
                arrow = f' <span class="upc">▲ {html.escape(pt)}</span>'
            elif order.index(pt) > order.index(t):
                arrow = f' <span class="dnc">▼ {html.escape(pt)}</span>'
            chips.append(f'<span class="chip">{html.escape(n)} · {p}{arrow}</span>')
        rows.append(f'<div class="tierrow">{tier_badge(t)}<div class="chips">{"".join(chips)}</div></div>')
    return ('<h2>📊 Tier list en vivo</h2><details class="tours"><summary>Ver la tier list con los puntos de '
            'esta temporada</summary><p class="muted">▲/▼ = con sus puntos actuales rinde como otra tier. En gris, '
            f'los que aún no jugaron.</p>{"".join(rows)}</details>')


def errors_html():
    """Apartado «Errores y soluciones»: los errores que les salen a los jugadores (errores.json) y cómo arreglarlos."""
    items = [x for x in (load_json(ERRORS, {}).get("errores") or []) if x.get("titulo")]
    if not items:
        return ""
    rows = []
    for x in items:
        msg = f'<p class="msg">{html.escape(x["mensaje"])}</p>' if x.get("mensaje") else ""
        cause = f'<p><b>Qué pasa:</b> {html.escape(x["causa"])}</p>' if x.get("causa") else ""
        steps = "".join(f"<li>{html.escape(str(p))}</li>" for p in x.get("pasos") or [])
        steps = f"<p><b>Cómo solucionarlo:</b></p><ol>{steps}</ol>" if steps else ""
        rows.append(f'<details class="err"><summary>⚠️ {html.escape(x["titulo"])}</summary>{msg}{cause}{steps}</details>')
    return ('<h2>🛠️ Errores y soluciones</h2><p class="sub">Si te sale alguno de estos errores en EDOPro, tócalo para ver '
            f'qué significa y cómo arreglarlo.</p><details class="tours"><summary>Ver los errores ({len(items)})</summary>'
            f'{"".join(rows)}</details>')


def salon_html(all_tours):
    cats, last = salon_data(all_tours)
    if not cats and not last.get("podio"):
        return ""
    places = list(last.get("podio") or [])[:3]

    def step(i):
        m, n = places[i][0], places[i][1]
        chs = list(places[i][2]) if len(places[i]) > 2 else (list(last.get("personajes") or []) if i == 0 else [])
        pics = "".join(avatar(c, "avbig") for c in chs)
        pics = f'<div class="pics">{pics}</div>' if pics else ""
        cname = f'<div class="pj">{html.escape(" & ".join(chs))}</div>' if chs else ""
        return (f'<div class="col p{i + 1}">{pics}<div class="medal">{html.escape(str(m))}</div>'
                f'<div class="who">{html.escape(str(n))}</div>{cname}<div class="step">{i + 1}</div></div>')

    # escalera: 2.º a la izquierda, el campeón en el escalón más alto al centro y 3.º a la derecha
    podium = "".join(step(i) for i in (1, 0, 2) if i < len(places))
    podium_html = (f'<p class="sub">Resultados del último torneo{": " + html.escape(last["nombre"]) if last.get("nombre") and last["nombre"] != "Último torneo" else ""}</p>'
                   f'<div class="stairs">{podium}</div>' if podium else "")

    def stars(n):
        n = int(n)
        return ("🌟" * n if n <= 6 else "🌟 × " + str(n))

    cards = "".join(
        f'<div class="card"><h4>{html.escape(c.get("nombre", ""))}</h4>'
        + "".join(f'<div class="r"><span>{html.escape(str(n))}</span><span class="st">{stars(k)}</span></div>'
                  for n, k in c.get("campeones") or [])
        + ("" if c.get("campeones") else '<div class="r muted">Todavía sin campeones</div>')
        + "</div>" for c in cats)
    return (f'<h2>🏛️ Salón de la Fama</h2><p class="sub">Campeones de los torneos. '
            f'Cada 🌟 es un torneo ganado.</p>{podium_html}'
            f'<details class="tours"><summary>Ver campeones por categoría ({len(cats)})</summary>'
            f'<div class="fame">{cards}</div></details>')


def favorites_html(players, chars, hp, hc):
    """Calculadora de favoritismo: probabilidad de ganar de cada jugador según sus puntos y los de
    su personaje (la misma cuenta que usan los puntos del ranking; no hay empates)."""
    tier, points, default = tiers_info()
    cdata = {}
    for name in (tiers_json().get("personajes") or {}):
        cdata[name] = {"p": points[tier(name)], "t": tier(name)}
    for c in chars:
        cdata[c["name"]] = {"p": c["points"], "t": c["tier"]}
    clist = [{"n": n, "p": v["p"], "t": v["t"]} for n, v in sorted(cdata.items(), key=lambda kv: kv[0].lower())]
    plist = [{"n": s["name"], "k": s["key"], "p": s["points"], "f": s["favorite"]} for s in players]
    plist.append({"n": "Otro jugador (sin duelos)", "k": "", "p": START_PLAYER, "f": ""})
    hpj = {f"{a}|{b}": [r[a], r[b], r["d"]] for (a, b), r in hp.items()}
    hcj = {f"{a}|{b}": [r[a], r[b], r["d"]] for (a, b), r in hc.items()}
    data = json.dumps({"P": plist, "C": clist, "D": points[default], "S": START_PLAYER, "HP": hpj, "HC": hcj},
                      ensure_ascii=False).replace("</", "<\\/")
    return f"""<h2>Favoritismo</h2>
<p class="sub">Elige a los dos jugadores y con qué personaje juega cada uno. Se calcula con los puntos del
jugador y los de su personaje, igual que el ranking. En Yu-Gi-Oh! no hay empates, así que entre los dos
siempre suman 100%. Debajo sale el historial entre ellos y entre sus personajes.</p>
<div class="calc"><div class="row">
<div class="side"><select id="pa"></select><select id="ca"></select></div>
<div class="vs">vs</div>
<div class="side"><select id="pb"></select><select id="cb"></select></div>
</div><div class="bar"><div id="fa"></div><div id="fb"></div></div>
<div class="muted" id="fr"></div><div class="muted" id="fh"></div></div>
<script>
(function(){{
const X={data};
const $=id=>document.getElementById(id);
function fill(sel,list,label){{sel.innerHTML="";list.forEach((o,i)=>{{const op=document.createElement("option");
op.value=i;op.textContent=label(o);sel.appendChild(op);}});}}
const none={{n:"Sin personaje reconocido",p:X.D,t:""}};
const C=[none].concat(X.C);
fill($("pa"),X.P,o=>o.n+" ("+o.p+" pts)");fill($("pb"),X.P,o=>o.n+" ("+o.p+" pts)");
fill($("ca"),C,o=>o.t?o.n+" · "+o.t+" ("+o.p+")":o.n);fill($("cb"),C,o=>o.t?o.n+" · "+o.t+" ("+o.p+")":o.n);
function fav(pi,cs){{const f=X.P[pi].f;const k=C.findIndex(c=>c.n===f);cs.value=k>0?k:0;}}
$("pb").value=X.P.length>2?1:0;fav($("pa").value,$("ca"));fav($("pb").value,$("cb"));
function rec(T,a,b){{if(!a||!b||a===b)return null;const k1=a+"|"+b,k2=b+"|"+a;
if(T[k1])return T[k1];if(T[k2]){{const r=T[k2];return [r[1],r[0],r[2]];}}return [0,0,0];}}
function hist(T,a,b,na,nb){{const r=rec(T,a,b);if(!r)return "";const e=r[2]?" ("+r[2]+(r[2]==1?" empate)":" empates)"):"";
return na+" "+r[0]+" - "+r[1]+" "+nb+e;}}
function upd(){{const a=X.P[$("pa").value],b=X.P[$("pb").value],ca=C[$("ca").value],cb=C[$("cb").value];
const sa=a.p+(ca.p-X.S),sb=b.p+(cb.p-X.S);const p=1/(1+Math.pow(10,(sb-sa)/400));
let pa=Math.round(100*p);if(pa<1)pa=1;if(pa>99)pa=99;const pb=100-pa;
$("fa").style.width=pa+"%";$("fb").style.width=pb+"%";
$("fa").textContent=pa+"%";$("fb").textContent=pb+"%";
const na=a.n+" ("+ca.n+")",nb=b.n+" ("+cb.n+")";
$("fr").textContent=pa===pb?"Duelo parejo: 50% y 50%.":(pa>pb?na:nb)+" es favorito: "+Math.max(pa,pb)+"% contra "+Math.min(pa,pb)+"%.";
const h1=hist(X.HP,a.k,b.k,a.n,b.n),h2=ca.t&&cb.t?hist(X.HC,ca.n,cb.n,ca.n,cb.n):"";
$("fh").textContent=[h1?"Historial: "+h1:"",h2?"Personajes: "+h2:""].filter(x=>x).join(" · ");}}
["pa","pb","ca","cb"].forEach(id=>$(id).addEventListener("change",e=>{{
if(id==="pa")fav($("pa").value,$("ca"));if(id==="pb")fav($("pb").value,$("cb"));upd();}}));
upd();
}})();
</script>"""


def tabs_html(duels, current, path="/", extra=None):
    """Selector compacto de temporada (lista desplegable)."""
    items = []
    for year, sems in seasons(duels):
        for k in sems:
            items.append((k, period_label(k)))
        items.append((year, f"Temporada {year} (año completo)"))
    items.append(("todo", "Histórico (todo)"))
    opts = "".join(f'<option value="{html.escape(k)}"{" selected" if k == current else ""}>{html.escape(lbl)}</option>'
                   for k, lbl in items)
    hidden = "".join(f'<input type="hidden" name="{html.escape(k)}" value="{html.escape(v)}">'
                     for k, v in (extra or {}).items())
    return (f'<form class="picker" method="get" action="{path}">{hidden}<span class="muted">Temporada:</span>'
            f'<select name="t" onchange="this.form.submit()">{opts}</select>'
            f'<noscript><button>Ver</button></noscript></form>')


def seasons_html(duels):
    rows = []
    now_key = current_period()
    for year, sems in seasons(duels):
        for k in sems + [year]:
            a, b = period_bounds(k)
            pl, ch, _t = stats(duels, a, b)
            if not pl:
                continue
            running = time.time() < b
            champ = f'{player_link(pl[0]["name"], k)} <span class="muted">({pl[0]["points"]} pts)</span>'
            best = html.escape(ch[0]["name"]) if ch else "—"
            label = period_label(k) + (" (en curso)" if running else "")
            cls = ' style="font-weight:700"' if "-" not in k else ""
            rows.append(f'<tr><td class="n"{cls}><a href="/{q(t=k)}">{html.escape(label)}</a></td>'
                        f'<td class="n">{"Líder: " if running else "🏆 "}{champ}</td><td>{best}</td></tr>')
    if not rows:
        return '<p class="sub">Todavía no hay temporadas con duelos.</p>'
    return ('<table><tr><th>Temporada</th><th>Campeón</th><th>Mejor personaje</th></tr>'
            + "".join(rows) + "</table>")


def render_public(params):
    duels = load_duels()
    key = period_key((params.get("t") or [""])[0])
    a, b = period_bounds(key)
    _p, _c, all_tours = stats(duels)  # torneos con todos sus duelos (antes de la temporada elegida)
    ach = achievements(duels, all_tours)  # con los puntos de todo el historial
    players, chars, _tours = stats(duels, a, b)
    hp, hc = head_to_head(duels)
    period_duels = [d for d in duels if not d["annulled"] and not d["self"]
                    and (a is None or d["ts"] >= a) and (b is None or d["ts"] < b)]
    duel_html = ("".join(f'<div class="duel">{duel_line(d, key)}</div>' for d in period_duels)
                 or '<p class="sub">—</p>')
    extra_html = upsets_html(period_duels, key) + achievements_html(players, ach)
    stats_html = tierlist_html(chars) + decks_html() + cards_html(period_duels)
    tours_html = ('<h2>Torneos</h2><p class="sub">Cada tipo de torneo tiene su apartado: tócalo para ver sus '
                  'torneos, del más reciente al primero, y toca un torneo para ver su tabla, sus grupos o sus llaves. '
                  'Los duelos de torneo también suman, el doble, a la tabla general.</p>'
                  + tournaments_list_html(all_tours))
    body = f"""<h1>🏆 Ranking · {TITLE}</h1>
<p><a class="dl" href="/creador">🎴 Creador de cartas</a></p>
<div id="vivo">{live_html(duels)}</div>
<script>setInterval(function(){{fetch('/vivo').then(function(r){{return r.text()}}).then(function(t){{document.getElementById('vivo').innerHTML=t}}).catch(function(){{}})}},10000)</script>
<p class="sub">Cada temporada es un año con 2 semestres: los puntos empiezan de cero en cada semestre y en cada
temporada. Estás viendo: <b>{html.escape(period_label(key))}</b>.</p>
{tabs_html(duels, key)}
<h2>Jugadores</h2>
<p class="sub">Todos empiezan con {START_PLAYER} puntos. En cada duelo el ganador le quita puntos al perdedor:
gana pocos si era el favorito y muchos si no lo era. El favorito se calcula con los puntos de cada jugador y la
tier de su personaje. Los duelos de torneo valen el doble. V = victorias · D = derrotas · E = empates. Los
cuadritos son los últimos 5 duelos y 🔥 las victorias seguidas. Toca un nombre para ver su ficha.</p>
{players_table(players, key)}
{extra_html}
<h2>Personajes</h2>
<p class="sub">Cada personaje empieza con los puntos de su tier (SSS {DEFAULT_POINTS["SSS"]} … D {DEFAULT_POINTS["D"]})
y sube o baja con sus duelos. Cada deck se compara con los decks de los personajes y cuenta para el más
parecido (desde un {MIN_PCT}% de parecido).</p>{chars_table(chars)}
<h2>Los más usados</h2>
<p class="sub">Cuántas veces se ha jugado con cada personaje en esta temporada.</p>{usage_html(chars)}
<h2>Enfrentamientos entre personajes</h2>
<p class="sub">Cómo le va a cada personaje contra otro, en todos los duelos 1 contra 1 jugados (de siempre).</p>
{matchups_html(hc)}
{stats_html}
{favorites_html(players, chars, hp, hc)}
{tours_html}
{salon_html(all_tours)}
<h2>Temporadas</h2>
<p class="sub">El campeón de cada temporada y de cada semestre es quien termina con más puntos.</p>
{seasons_html(duels)}
<h2>🎬 Duelos y repeticiones</h2>
<details class="tours"><summary>Ver los {len(period_duels)} duelos con sus repeticiones · {html.escape(period_label(key))}</summary>
<p class="sub">Del más reciente al primero. ⬇ Repetición: descarga el duelo para verlo en EDOPro ({keep_text()}).
En los matches hay un solo botón con todas sus repeticiones (un .zip), y aparece recién cuando el match termina.
⚠ Cartas ajenas: el deck llevó cartas que no son de su personaje (se nombran); 4RMAss decide si lo anula.</p>{duel_html}</details>
{errors_html()}
<footer>Se cuenta por el nombre que usas en EDOPro. 4RMAss revisa y corrige los resultados. · v{VERSION}</footer>"""
    return page(body)


def chart_svg(history):
    if len(history) < 1:
        return ""
    pts = [START_PLAYER] + [p for _ts, p in history]
    lo, hi = min(pts), max(pts)
    if hi - lo < 40:
        mid = (hi + lo) / 2
        lo, hi = mid - 20, mid + 20
    w, h, pad = 600, 200, 24
    n = len(pts)
    xy = [(pad + (w - 2 * pad) * i / max(1, n - 1), h - pad - (h - 2 * pad) * (p - lo) / (hi - lo))
          for i, p in enumerate(pts)]
    line = " ".join(f"{x:.1f},{y:.1f}" for x, y in xy)
    base_y = h - pad - (h - 2 * pad) * (START_PLAYER - lo) / (hi - lo)
    dots = "".join(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="3" fill="#ffd56b"/>' for x, y in xy[1:])
    return (f'<svg class="chart" viewBox="0 0 {w} {h}" role="img" aria-label="Puntos después de cada duelo">'
            f'<line x1="{pad}" y1="{base_y:.1f}" x2="{w - pad}" y2="{base_y:.1f}" stroke="#3a4468" stroke-dasharray="4 4"/>'
            f'<text x="{pad}" y="14" fill="#8d96ad" font-size="12">{round(hi)}</text>'
            f'<text x="{pad}" y="{h - 6}" fill="#8d96ad" font-size="12">{round(lo)}</text>'
            f'<polyline points="{line}" fill="none" stroke="#9fb3ff" stroke-width="2.5"/>{dots}</svg>')


def player_highlights_html(name, mine, s, duels, period):
    """Destacados del jugador en la temporada elegida: duelo sorpresa, el que más puntos le dio, la derrota que
    más le quitó, victoria más rápida, mejor racha, mejor puntaje, matches y rivales."""
    me = name.lower()
    rows = []  # (duelo, lado del jugador, resultado, puntos, probabilidad de ganar)
    for d in sorted(mine, key=lambda d: d["ts"]):
        side = next((x for x in (0, 1) if me in {n.lower() for n in d["team" + str(x)]}), None)
        if side is None:
            continue
        res = "d" if d["final"] == 2 else ("w" if d["final"] == side else "l")
        rows.append((d, side, res, (d.get("delta") or [0, 0])[side], (d.get("exp") or [None, None])[side]))
    if not rows:
        return '<h2>✨ Destacados</h2><p class="sub">Todavía no hay duelos en esta temporada.</p>'
    by_file = {d["file"]: d for d in duels}

    def match_score(m):
        """Victorias del jugador y de su rival en todo el match (solo duelos que cuentan)."""
        w = l = 0
        for f in m["files"]:
            x = by_file.get(f)
            if not x or not valid_duel(x) or x["final"] not in (0, 1):
                continue
            sd = next((k for k in (0, 1) if me in {n.lower() for n in x["team" + str(k)]}), None)
            if sd is None:
                continue
            if x["final"] == sd:
                w += 1
            else:
                l += 1
        return w, l

    def context(d):
        t = d.get("tour")
        if t:
            ph = f' · {html.escape(d["phase"])}' if d.get("phase") else ""
            out = f'🏆 En el torneo <a href="/torneo{q(id=t["id"])}">{html.escape(t["name"])}</a>{ph}'
        else:
            out = "🎮 Duelo casual"
        m = d.get("match")
        if m:
            w, l = match_score(m)
            if m["done"]:
                how = "lo ganó" if w > l else ("lo perdió" if l > w else "quedó empatado")
                out += (f' · Match al mejor de {m["best_of"]}: terminó <b>{w}-{l}</b> ({how}); '
                        f'fue el duelo {m["n"]} de {m["of"]}')
            else:
                out += f' · Match al mejor de {m["best_of"]} en curso: va <b>{w}-{l}</b>'
        else:
            out += " · Duelo suelto (no fue parte de un match)"
        return out

    def card(title, stat, r):
        d = r[0]
        return (f'<div class="duel hlduel"><h3>{title}</h3><div>{stat}</div><div class="ctx">{context(d)}</div>'
                f'{duel_line(d, period)}</div>')

    def chance(r):
        return f'{max(1, round(100 * r[4]))} %'

    wins = [r for r in rows if r[2] == "w"]
    losses = [r for r in rows if r[2] == "l"]
    cards = []
    surprise = min((r for r in wins if r[4] is not None and r[4] < 0.5), key=lambda r: (r[4], -r[3]), default=None)
    most = max((r for r in wins if r[3] > 0), key=lambda r: (r[3], -r[0]["ts"]), default=None)
    if surprise and most and surprise[0] is most[0]:
        cards.append(card("🎯💰 Su duelo sorpresa (y el que más puntos le dio)",
                          f'Ganó teniendo solo un <b>{chance(surprise)}</b> de probabilidad de ganar · '
                          f'<span class="big">+{surprise[3]} puntos</span>', surprise))
    else:
        if surprise:
            cards.append(card("🎯 Su duelo sorpresa",
                              f'Ganó teniendo solo un <b>{chance(surprise)}</b> de probabilidad de ganar · '
                              f'<span class="big">+{surprise[3]} puntos</span>', surprise))
        if most:
            cards.append(card("💰 El duelo que más puntos le dio",
                              f'<span class="big">+{most[3]} puntos</span>'
                              + (f' · tenía un {chance(most)} de probabilidad de ganar' if most[4] is not None else ""),
                              most))
    if not surprise and wins:
        cards.append('<p class="sub">🎯 Duelo sorpresa: todavía no le ganó a nadie siendo el menos favorito.</p>')
    worst = min((r for r in losses if r[3] < 0), key=lambda r: (r[3], -r[0]["ts"]), default=None)
    if worst:
        cards.append(card("💔 La derrota que más puntos le quitó",
                          f'<span class="bad">{worst[3]} puntos</span>'
                          + (f' · tenía un {chance(worst)} de probabilidad de ganar' if worst[4] is not None else ""),
                          worst))
    fast = min((r for r in wins if (r[0].get("turns") or 0) > 0), key=lambda r: (r[0]["turns"], r[0]["ts"]), default=None)
    if fast:
        cards.append(card("⚡ Su victoria más rápida", f'Ganó en <b>{fast[0]["turns"]} turnos</b>', fast))

    # cuadritos con números
    boxes = []
    best_run, run, run_start, best_span = 0, 0, None, None
    for r in rows:
        if r[2] == "w":
            run += 1
            if run == 1:
                run_start = r[0]["ts"]
            if run > best_run:
                best_run, best_span = run, (run_start, r[0]["ts"])
        else:
            run = 0
    if best_run:
        d0, d1 = fmt_ts(best_span[0]).split(" ")[0], fmt_ts(best_span[1]).split(" ")[0]
        when = d0 + (f" al {d1}" if d1 != d0 else "")
        boxes.append(("🔥 Mejor racha", f'{best_run} victoria{"s" if best_run != 1 else ""} seguida{"s" if best_run != 1 else ""}',
                      f'{when} · ahora lleva {s["streak"]} victoria{"s" if s["streak"] != 1 else ""}'))
    worst_run, run, run_start, worst_span = 0, 0, None, None
    for r in rows:
        if r[2] == "l":
            run += 1
            if run == 1:
                run_start = r[0]["ts"]
            if run > worst_run:
                worst_run, worst_span = run, (run_start, r[0]["ts"])
        else:
            run = 0
    if worst_run:
        d0, d1 = fmt_ts(worst_span[0]).split(" ")[0], fmt_ts(worst_span[1]).split(" ")[0]
        now_l = 0
        for r in reversed(rows):
            if r[2] != "l":
                break
            now_l += 1
        boxes.append(("🥶 Peor racha", f'{worst_run} derrota{"s" if worst_run != 1 else ""} seguida{"s" if worst_run != 1 else ""}',
                      d0 + (f" al {d1}" if d1 != d0 else "") + f' · ahora lleva {now_l} derrota{"s" if now_l != 1 else ""}'))
    if s.get("history"):
        top_ts, top = max(s["history"], key=lambda h: (h[1], -h[0]))
        boxes.append(("📈 Su mejor puntaje", f'{round(top)} puntos', f'el {fmt_ts(top_ts).split(" ")[0]} · ahora {s["points"]}'))
    seen, mw, ml, md = set(), 0, 0, 0
    for r in rows:
        m = r[0].get("match")
        if not m or not m["done"] or m["id"] in seen:
            continue
        seen.add(m["id"])
        w, l = match_score(m)
        if w > l:
            mw += 1
        elif l > w:
            ml += 1
        else:
            md += 1
    if seen:
        boxes.append(("🤝 Matches", f'{mw} ganado{"s" if mw != 1 else ""} · {ml} perdido{"s" if ml != 1 else ""}',
                      f'de {len(seen)} match{"es" if len(seen) != 1 else ""} terminado{"s" if len(seen) != 1 else ""}'
                      + (f' ({md} empatado{"s" if md != 1 else ""})' if md else "")))
    tw = sum(1 for r in wins if r[0].get("tour"))
    tt = sum(1 for r in rows if r[0].get("tour"))
    if tt:
        cas = len(rows) - tt
        boxes.append(("🏆 En torneos", f'{tw} de {tt} ganados', f'{round(100 * tw / tt)}%'
                      + (f' · casuales: {len(wins) - tw} de {cas} ganados' if cas else "")))
    vs = {}
    for d, side, res, _pts, _e in rows:
        rival = " y ".join(d["team" + str(1 - side)])
        v = vs.setdefault(rival.lower(), {"name": rival, "w": 0, "l": 0})
        if res in ("w", "l"):
            v[res] += 1
    nemesis = max((v for v in vs.values() if v["l"] >= 2), key=lambda v: (v["l"] - v["w"], v["l"]), default=None)
    victim = max((v for v in vs.values() if v["w"] >= 2), key=lambda v: (v["w"] - v["l"], v["w"]), default=None)
    if nemesis and nemesis["l"] > nemesis["w"]:
        boxes.append(("😈 Su bestia negra", html.escape(nemesis["name"]), f'le ganó {nemesis["l"]} de {nemesis["w"] + nemesis["l"]}'))
    if victim and victim["w"] > victim["l"]:
        boxes.append(("😎 Su víctima favorita", html.escape(victim["name"]), f'le ganó {victim["w"]} de {victim["w"] + victim["l"]}'))
    grid = ('<div class="hlgrid">' + "".join(f'<div class="hlbox"><span class="k">{k}</span><span class="v">{v}</span>'
                                             f'<small>{html.escape(sm)}</small></div>' for k, v, sm in boxes) + "</div>") if boxes else ""
    return (f'<h2>✨ Destacados</h2><p class="sub">De la temporada elegida arriba. La probabilidad de ganar sale de los '
            f'puntos de cada jugador y la fuerza (tier) de sus personajes antes del duelo.</p>{grid}{"".join(cards)}')


def render_player(params):
    name = canon((params.get("n") or [""])[0].strip(), alias_map())
    key = period_key((params.get("t") or [""])[0])
    a, b = period_bounds(key)
    duels = load_duels()
    _p, _c, all_tours = stats(duels)
    ach = achievements(duels, all_tours).get(name.lower(), [])
    players, _chars, _tours = stats(duels, a, b)
    hp, _hc = head_to_head(duels)
    s = next((p for p in players if p["key"] == name.lower()), None)
    back = f'<p><a href="/{q(t=key)}">← Volver al ranking</a></p>'
    tabs = tabs_html(duels, key, "/jugador", {"n": name})
    if not s:
        return page(f"""{back}<h1>{html.escape(name or "?")}</h1>{tabs}
<p class="sub">No jugó duelos en {html.escape(period_label(key))}.</p>""", name)
    mine = [d for d in duels if valid_duel(d) and (a is None or d["ts"] >= a) and (b is None or d["ts"] < b)
            and name.lower() in {n.lower() for n in d["team0"] + d["team1"]}]
    by_char = {}
    for d in mine:
        for side in (0, 1):
            for n, (c, _p) in zip(d["team" + str(side)], d["chars"][side]):
                if n.lower() != name.lower():
                    continue
                r = by_char.setdefault(c or "Sin personaje reconocido", {"w": 0, "l": 0, "d": 0})
                r["d" if d["final"] == 2 else ("w" if d["final"] == side else "l")] += 1
    crow = "".join(f'<tr><td class="n">{html.escape(c)}</td><td>{r["w"] + r["l"] + r["d"]}</td><td>{r["w"]}</td>'
                   f'<td>{r["l"]}</td><td>{r["d"]}</td><td>{round(100 * r["w"] / (r["w"] + r["l"] + r["d"]))}%</td></tr>'
                   for c, r in sorted(by_char.items(), key=lambda kv: -(kv[1]["w"] + kv[1]["l"] + kv[1]["d"])))
    rivals = []
    for (x, y), r in hp.items():
        if name.lower() in (x, y):
            other = y if x == name.lower() else x
            disp = next((p["name"] for p in players if p["key"] == other), other)
            rivals.append((disp, r[name.lower()], r[other], r["d"]))
    rivals.sort(key=lambda t: -(t[1] + t[2] + t[3]))
    rrow = "".join(f'<tr><td class="n">{player_link(n, key)}</td><td>{w}</td><td>{l}</td><td>{e}</td></tr>'
                   for n, w, l, e in rivals) or '<tr><td colspan="4" class="muted">—</td></tr>'
    dlist = "".join(f'<div class="duel">{duel_line(d, key)}</div>' for d in sorted(mine, key=lambda d: -d["ts"]))
    secs = [("p-resumen", "📊 Resumen"), ("p-destacados", "✨ Destacados"), ("p-torneos", "🏆 Torneos"), ("p-personajes", "🎭 Personajes"),
            ("p-rivales", "⚔️ Rivales"), ("p-duelos", f"📜 Duelos ({len(mine)})")]
    nav = '<nav class="adm-tabs">' + "".join(f'<a href="#{i}">{html.escape(t_)}</a>' for i, t_ in secs) + "</nav>"
    badges = (('<div class="badges">' + "".join(f'<div class="badge">{x[1]} {html.escape(x[2])}<small>{html.escape(x[3])}</small></div>'
                                                for x in ach) + '</div>') if ach else '<p class="sub">Todavía ninguno.</p>')
    body = f"""{back}<h1>{html.escape(s["name"])}</h1>
<p class="sub">{html.escape(period_label(key))} · Puesto {s["pos"]} de {len(players)} · <b>{s["points"]} puntos</b> ·
{s["w"]} V, {s["l"]} D, {s["d"]} E ({s["pct"]}%) · Forma: {form_html(s)}</p>
{tabs}
{nav}
<section class="adm-sec" id="p-resumen"><h2>Logros</h2>{badges}
<h2>Puntos después de cada duelo</h2>{chart_svg(s["history"])}</section>
<section class="adm-sec" id="p-destacados">{player_highlights_html(name, mine, s, duels, key)}</section>
<section class="adm-sec" id="p-torneos">{player_tours_html(name, all_tours, duels)}</section>
<section class="adm-sec" id="p-personajes"><h2>Personajes que usa</h2>
<table><tr><th>Personaje</th><th>Duelos</th><th>V</th><th>D</th><th>E</th><th>%</th></tr>{crow}</table></section>
<section class="adm-sec" id="p-rivales"><h2>Contra cada rival (de siempre)</h2>
<table><tr><th>Rival</th><th>V</th><th>D</th><th>E</th></tr>{rrow}</table></section>
<section class="adm-sec" id="p-duelos"><h2>Sus duelos</h2>{dlist}</section>
{ADMIN_TABS_JS.replace("__KEY__", "jugtab")}
<footer>v{VERSION}</footer>"""
    return page(body, s["name"] + " · " + TITLE)


ADMIN_TOUR_JS = r"""
(function(){
var PL=__PL__,CH=__CH__,ALR=__AL__,AL={},ALK=Object.keys(ALR);ALK.forEach(function(k){AL[nz(k)]=ALR[k]});
function $(i){return document.getElementById(i)}
function nz(s){return (s||'').toLowerCase().normalize('NFD').replace(/[\u0300-\u036f]/g,'').replace(/[^a-z0-9]/g,'')}
function lev(a,b){var m=a.length,n=b.length,d=[],i,j;for(i=0;i<=n;i++)d[i]=i;for(i=1;i<=m;i++){var p=d[0];d[0]=i;
for(j=1;j<=n;j++){var t=d[j];d[j]=Math.min(d[j]+1,d[j-1]+1,p+(a[i-1]===b[j-1]?0:1));p=t}}return d[n]}
function ratio(a,b){a=nz(a);b=nz(b);if(!a||!b)return 0;return 1-lev(a,b)/Math.max(a.length,b.length)}
function best(s,list,sub){var a=nz(s),bi='',bs=0;var L=list===CH?list.concat(ALK):list;L.forEach(function(x){var r=ratio(s,x),b=nz(x);if(sub&&b.length>=4&&a.length>b.length&&a.indexOf(b)>=0)r=Math.max(r,0.8+0.2*b.length/a.length);if(r>bs||(r===bs&&r>0&&AL[b])){bs=r;bi=x}});
/* otros nombres del mismo personaje (tiers.json "alias"): «Astro» es Aster, no Astral */
if(list===CH&&AL[nz(bi)])bi=AL[nz(bi)];return [bi,bs]}
var tab=$('t_tab');
function st(m){$('t_st').textContent=m}
function num(){[].forEach.call(tab.rows,function(r,k){if(k)r.cells[0].textContent=k})}
function check(){[].forEach.call(tab.querySelectorAll('input'),function(x){var ch=x.getAttribute('list')==='l_ch';
var L=ch?CH:PL;var ok=!x.value||L.indexOf(x.value.trim())>=0;x.classList.toggle(ch?'bad':'new',!ok)})}
var PV=null;
function drop(){if(PV){PV=null;$('t_vista').innerHTML='<p class="muted">Cambiaste la lista: vuelve a tocar «Ver enfrentamientos».</p>'}}
function esc(x){return String(x).replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/"/g,'&quot;')}
function lab(n){return n?esc(n)+(PV.personajes[n]?' · '+esc(PV.personajes[n]):''):'— pasa directo el rival'}
function gana(){var b=+$('t_bo').value||1;return b>1?'El que gane al mejor de '+b:'El que gane el duelo'}
function sel(v,k,withBye){var o=PV.jugadores.map(function(n){return '<option value="'+esc(n)+'"'+(n===v?' selected':'')+'>'+lab(n)+'</option>'}).join('');
 if(withBye)o+='<option value=""'+(v===''?' selected':'')+'>— pasa directo el rival</option>';return '<select data-k="'+k+'">'+o+'</select>'}
var RN={2:'Final',4:'Semifinal',8:'Cuartos de final',16:'Octavos de final',32:'Dieciseisavos de final',64:'Treintaidosavos de final'};
function draw(){var h='',v=$('t_vista');
 if(PV.formato==='champions'){var R={};PV.jugadores.forEach(function(n){R[n]=[]});
  PV.orden.forEach(function(p){(R[p[0]]=R[p[0]]||[]).push(p[1]);(R[p[1]]=R[p[1]]||[]).push(p[0])});
  h='<p class="sub">'+esc(PV.texto)+'</p>';
  if(PV.bombos.length>1)h+=PV.bombos.map(function(b,i){return '<div class="duel"><b>Bombo '+(i+1)+'</b><div class="muted">'+b.map(lab).join(', ')+'</div></div>'}).join('');
  h+='<p class="sub"><b>Rivales de cada uno en la fase liga ('+PV.partidos+' partidos):</b></p>'+PV.jugadores.map(function(n){
   return '<div class="duel"><b>'+lab(n)+'</b><div class="muted">vs '+R[n].map(esc).join(', ')+'</div></div>'}).join('');
  h+='<p><button type="button" id="t_resort">🎲 Sortear otra vez</button></p>';
  v.innerHTML=h;$('t_resort').onclick=function(){$('t_prev').click()};return}
 if(PV.formato==='liga'){h='<p class="sub">Liga: todos contra todos.</p><p>'+PV.jugadores.map(lab).join(', ')+'</p>'}
 else if(PV.formato==='libre'){h='<p class="sub">Formato libre: se juega como lo expliques en «Cómo se juega». La página cuenta todos los duelos del torneo en una tabla general y tú pones los puestos finales.</p><p>'+PV.jugadores.map(lab).join(', ')+'</p>'}
 else if(PV.formato==='eliminacion'||PV.formato==='doble'){var S=PV.orden,n=S.length,ok=n>=2&&!(n&(n-1));
  h='<p class="sub"><b>'+(ok&&RN[n]||'Primera ronda')+'</b> · '+gana()+' pasa a la siguiente ronda.'+(PV.formato==='doble'?' Doble eliminación: quien pierde baja a la llave de perdedores; queda fuera al perder 2 llaves.':'')+'</p>';
  for(var i=0;i<n;i+=2){var a=S[i],b=S[i+1],note=(!a&&!b)?'<div class="muted">Llave vacía: elige un jugador (su rival de antes pasará directo) o '+
   '<button type="button" class="r" data-del="'+i+'">quítala</button></div>':((!a||!b)?'<div class="muted">→ '+esc(a||b)+' pasa directo</div>':'');
   h+='<div class="duel"><b>Llave '+(i/2+1)+'</b><div class="score">'+sel(a,i,1)+' <b>vs</b> '+sel(b,i+1,1)+'</div>'+note+'</div>'}
  if(!ok)h+='<p class="errmsg">Para eliminación directa tiene que haber 1, 2, 4, 8 o 16 llaves (ahora hay '+(n/2)+
   '). Agrega llaves y deja a alguien pasando directo, o usa grupos.</p><p><button type="button" id="t_addm">+ Agregar llave</button></p>'}
 else{var q=+$('t_cl').value||2;h='<p class="sub">Todos contra todos dentro de cada grupo'+(PV.formato==='grupos+eliminacion'?
  '; los '+q+' primeros de cada grupo pasan a la eliminatoria':'')+'.</p>';
  Object.keys(PV.orden).forEach(function(g){h+='<div class="duel"><b>Grupo '+esc(g)+'</b>'+PV.orden[g].map(function(x,i){return '<div class="score">'+sel(x,g+'|'+i,0)+'</div>'}).join('')+'</div>'})}
 v.innerHTML=h;
 [].forEach.call(v.querySelectorAll('select'),function(s){s.onchange=function(){swap(s.getAttribute('data-k'),s.value)}});
 var am=$('t_addm');if(am)am.onclick=function(){PV.orden.push('','');draw()};
 [].forEach.call(v.querySelectorAll('[data-del]'),function(x){x.onclick=function(){PV.orden.splice(+x.getAttribute('data-del'),2);draw()}})}
function cell(k){if(PV.formato==='eliminacion'||PV.formato==='doble')return [PV.orden,+k];var p=k.split('|');return [PV.orden[p[0]],+p[1]]}
function keys(){if(PV.formato==='eliminacion'||PV.formato==='doble')return PV.orden.map(function(_,i){return String(i)});
 var r=[];Object.keys(PV.orden).forEach(function(g){PV.orden[g].forEach(function(_,i){r.push(g+'|'+i)})});return r}
function swap(k,val){var c=cell(k),old=c[0][c[1]];if(old===val)return;
 var j=keys().filter(function(x){if(x===k)return false;var d=cell(x);return d[0][d[1]]===val})[0];
 c[0][c[1]]=val;if(j!==undefined){var d=cell(j);d[0][d[1]]=old}draw()}
function payload(){var P=[];[].forEach.call(tab.rows,function(r,k){if(!k)return;var i=r.querySelectorAll('input');
 if(i[0].value.trim())P.push({jugador:i[0].value.trim(),personaje:i[1].value.trim()})});
 function v(i){return $(i).value.trim()}
 return {nombre:v('t_nombre'),categoria:v('t_cat'),formato:v('t_fmt'),fin:v('t_fin'),al_mejor_de:v('t_bo'),grupos:v('t_ng'),
 clasifican:v('t_cl'),inicio_eliminacion:v('t_ko'),partidos:v('t_pp'),robo:$('t_robo').checked,desempate_final:$('t_res').checked,reglas:$('t_reglas').value,participantes:P}}
$('t_prev').onclick=function(){var d=payload();if(d.participantes.length<2){st('Hacen falta al menos 2 participantes.');return}
 $('t_vista').innerHTML='<p class="muted">Armando los enfrentamientos…</p>';
 fetch('/admin',{method:'POST',credentials:'same-origin',headers:{'Content-Type':'application/x-www-form-urlencoded'},
  body:'a=vista_previa&datos='+encodeURIComponent(JSON.stringify(d))}).then(function(r){return r.json()}).then(function(j){
  if(j.error){$('t_vista').innerHTML='<p class="errmsg">'+esc(j.error)+'</p>';return}PV=j;draw()}).catch(function(){
  $('t_vista').innerHTML='<p class="errmsg">No se pudo armar la vista previa.</p>'})};
function row(j,c){var tr=tab.insertRow(-1);tr.innerHTML='<td></td><td><input list="l_pl" maxlength="30" placeholder="Jugador"></td>'+
'<td><input list="l_ch" maxlength="60" placeholder="Personaje"></td><td><button type="button" class="r">✕</button></td>';
var i=tr.querySelectorAll('input');i[0].value=j||'';i[1].value=c||'';
i[0].oninput=function(){check();drop()};i[1].oninput=function(){check();drop()};
tr.querySelector('button').onclick=function(){tr.remove();num();drop()};num();check();drop()}
function clear(){while(tab.rows.length>1)tab.deleteRow(1)}
var HEAD=/^(participantes?|jugador(es)?|personajes?|jugadorpersonaje|jugadoresypersonajes|nombres?|torneo)$/;
function clean(line){return line.replace(/[|_*•·~"“”●○◦▪■□►▸»«✓✔☐☑★☆]+/g,' ').replace(/^[\s+\-–—>.,;:=#']+/,'').replace(/^\s*\d+(?:\s*[.)\-:°º]|\s)\s*/,'').replace(/^[\s+\-–—>.,;:=#']+/,'').trim()}
function one(line){line=clean(line);
 if((line.match(/[a-zA-ZáéíóúÁÉÍÓÚñÑ]/g)||[]).length<2||HEAD.test(nz(line)))return null;
 var parts=line.split(/\s*(?:[-–—:=>\/()\[\]]|\t|\s{2,}|\bcon\b|\busa\b)\s*/i).filter(function(p){return /[a-z]/i.test(p)});
 var j='',c='';
 if(parts.length>=2){var bi=-1,bs=0;parts.forEach(function(q,k){var r=best(q,CH,1)[1];if(r>bs){bs=r;bi=k}});
  if(bs>=0.6){c=best(parts[bi],CH,1)[0];j=parts.filter(function(_,k){return k!==bi}).join(' ')}else{j=parts[0];c=parts.slice(1).join(' ')}}
 else{var w=line.split(/\s+/),bk=0,bsc=0,bm='';for(var k=1;k<w.length&&k<=4;k++){var b=best(w.slice(-k).join(' '),CH,1);if(b[1]>bsc){bsc=b[1];bk=k;bm=b[0]}}
  if(bsc>=0.75){c=bm;j=w.slice(0,-bk).join(' ')}else j=line}
 var bp=best(j,PL);if(bp[1]>=0.8)j=bp[0];
 if(c&&CH.indexOf(c)<0){var bc=best(c,CH,1);if(bc[1]>=0.6)c=bc[0]}
 j=j.replace(/^[^0-9A-Za-zÀ-ÖØ-öø-ÿ]+|[^0-9A-Za-zÀ-ÖØ-öø-ÿ]+$/g,'').trim();return j?[j,c.trim()]:null}
function parse(text){var out=[];text.split(/\n/).forEach(function(l){var r=one(l);if(r)out.push(r)});return out}
var VS=/\s+(?:vs\.?|v\/s|versus|contra)\s+/i,BYEW=/\b(pasa directo|pase directo|bye|libre|descansa|sin rival)\b/i,
 SKIP=/^(llaves?|ronda|octavos|cuartos|semifinal(es)?|final|torneo|enfrentamientos|partidos|fase)\b/i;
function seg(x){x=clean(x);if(!x||BYEW.test(x)&&x.replace(BYEW,'').replace(/[^a-z]/gi,'').length<2)return null;return one(x)}
function parseMatches(text){var pairs=[],groups={},g=null,loose=null,join=false;
 text.split(/\n/).forEach(function(raw){var line=clean(raw);if(!line)return;
  var gm=line.match(/^grupo\s*([a-z0-9]{1,2})\b/i);if(gm){g=gm[1].toUpperCase();groups[g]=groups[g]||[];return}
  if(/^(vs\.?|v\/s|versus|contra)$/i.test(line)){join=true;return}
  if(VS.test(' '+line+' ')){var q=(' '+line+' ').split(VS),x=seg(q[0]),y=seg(q.slice(1).join(' '));
   if(x||y)pairs.push([x,y]);loose=null;join=false;return}
  if(BYEW.test(line)){var r0=one(line.replace(BYEW,' '));if(r0){pairs.push([r0,null]);loose=null}return}
  if(SKIP.test(line))return;
  var r=one(line);if(!r)return;
  if(g){groups[g].push(r);return}
  if(join&&loose){pairs.push([loose,r]);loose=null;join=false;return}
  loose=r});
 return {pairs:pairs,groups:groups}}
function ocr(f,cb){st('Leyendo la imagen… (la primera vez tarda un poco más)');
 loadTess(function(){prep(f,function(cv){Tesseract.recognize(cv,'eng').then(function(r){cb(r.data.text)})
 .catch(function(e){st('No se pudo leer la imagen: '+e)})})})}
function loadTess(cb){if(window.Tesseract)return cb();var s=document.createElement('script');
s.src='https://cdn.jsdelivr.net/npm/tesseract.js@5/dist/tesseract.min.js';s.onload=cb;
s.onerror=function(){st('No se pudo cargar el lector de imágenes: revisa tu conexión.')};document.head.appendChild(s)}
function prep(file,cb){var img=new Image();img.onload=function(){var k=Math.min(3,Math.max(1,1600/Math.max(img.width,1)));
var cv=document.createElement('canvas');cv.width=Math.round(img.width*k);cv.height=Math.round(img.height*k);var x=cv.getContext('2d');
x.drawImage(img,0,0,cv.width,cv.height);var d=x.getImageData(0,0,cv.width,cv.height),p=d.data,sum=0,i;
for(i=0;i<p.length;i+=4){var g=.299*p[i]+.587*p[i+1]+.114*p[i+2];p[i]=p[i+1]=p[i+2]=g;sum+=g}
if(sum/(p.length/4)<115){for(i=0;i<p.length;i+=4){p[i]=p[i+1]=p[i+2]=255-p[i]}}
x.putImageData(d,0,0);cb(cv)};img.onerror=function(){st('No se pudo abrir esa imagen.')};img.src=URL.createObjectURL(file)}
$('t_img').onchange=function(){var f=this.files[0];if(!f)return;ocr(f,function(text){var rows=parse(text);
  if(!rows.length){st('No pude leer nombres en la imagen. Agrégalos a mano con «+ Agregar participante».');return}
  clear();rows.forEach(function(x){row(x[0],x[1])});
  st('Leí '+rows.length+' participantes. Revisa y corrige lo que haga falta: en rojo, personajes que no reconozco; en amarillo, jugadores nuevos.')})};
$('t_img2').onchange=function(){var f=this.files[0];if(!f)return;ocr(f,function(text){var m=parseMatches(text);
  var gk=Object.keys(m.groups).filter(function(k){return m.groups[k].length}),people=[],seen={};
  function add(r){if(!r)return '';var k=nz(r[0]);if(!seen[k]){seen[k]=r[0];people.push(r)}return seen[k]}
  var orden;
  if(gk.length){orden={};gk.forEach(function(k){orden[k]=m.groups[k].map(add)})}
  else if(m.pairs.length){orden=[];m.pairs.forEach(function(q){orden.push(add(q[0]),add(q[1]))})}
  else{st('No pude leer enfrentamientos en la imagen. Prueba con una imagen más clara (un enfrentamiento por línea, por ejemplo «Luisy - Yugi vs Lucius - Kaiba»).');return}
  clear();people.forEach(function(r){row(r[0],r[1])});
  if(gk.length){if($('t_fmt').value.indexOf('grupos')<0)$('t_fmt').value='grupos';$('t_ng').value=gk.length}
  else if($('t_fmt').value!=='doble')$('t_fmt').value='eliminacion';
  fmt();
  var pc={};people.forEach(function(r){if(r[1])pc[r[0]]=r[1]});
  PV={formato:$('t_fmt').value,orden:orden,jugadores:people.map(function(r){return r[0]}),personajes:pc};draw();
  st('Leí '+people.length+' participantes y '+(gk.length?gk.length+' grupos':(orden.length/2)+' llaves')+
   '. Revisa los nombres y los enfrentamientos, y corrige lo que haga falta.')})};
$('t_add').onclick=function(){row('','')};
function fmt(){var v=$('t_fmt').value;$('t_gr').hidden=v.indexOf('grupos')<0;$('t_resl').hidden=v!=='doble';$('t_ch').hidden=v!=='champions';
 $('t_kol').hidden=v!=='grupos+eliminacion'&&v!=='champions'}
$('t_fmt').onchange=function(){fmt();drop()};fmt();$('t_ng').oninput=drop;$('t_pp').oninput=drop;
$('nt').onsubmit=function(){var d=payload();
 if(d.participantes.length<2){st('Hacen falta al menos 2 participantes.');return false}
 if(PV&&PV.formato===d.formato&&PV.formato!=='liga'&&PV.formato!=='libre'){var n=PV.orden.length;
  if((PV.formato==='eliminacion'||PV.formato==='doble')&&(n<2||(n&(n-1)))){st('Para eliminación tiene que haber 1, 2, 4, 8 o 16 llaves.');return false}
  d.orden=PV.orden}
 $('datos').value=JSON.stringify(d);return true};
})();
"""


def admin_tournaments_html(duels, tours, allp):
    """Crear torneos desde una imagen, borrar los creados aquí y corregir marcadores de las llaves."""
    amap = alias_map()
    players = sorted({s["name"] for s in allp} | set(amap.values()), key=str.lower)
    with CHAR.lock:
        chars = {c for c, _k in CHAR.decks}
    chars = sorted(chars | set((tiers_json().get("personajes") or {}).keys()), key=str.lower)
    cats = sorted({c.get("nombre", "") for c in load_json(SALON, {}).get("categorias") or []}
                  | {t["category"] for t in tours} - {""}, key=str.lower)

    def dl(i, items):
        return f'<datalist id="{i}">' + "".join(f'<option value="{html.escape(x)}">' for x in items) + "</datalist>"

    js = (ADMIN_TOUR_JS.replace("__PL__", json.dumps(players, ensure_ascii=False).replace("</", "<\\/"))
          .replace("__CH__", json.dumps(chars, ensure_ascii=False).replace("</", "<\\/"))
          .replace("__AL__", json.dumps(tiers_json().get("alias") or {}, ensure_ascii=False).replace("</", "<\\/")))
    form = f"""<h2 id="torneos">🏆 Crear torneo desde una imagen</h2>
<p class="sub">Carga la imagen con los participantes y sus personajes: la página lee los nombres y tú los revisas.
Con «Ver enfrentamientos» ves quién juega contra quién y puedes cambiarlo a mano antes de crear el torneo.</p>
<form id="nt" class="nt" method="post" action="/admin"><input type="hidden" name="a" value="crear_torneo">
<input type="hidden" name="datos" id="datos">
<label>Nombre del torneo<input id="t_nombre" required maxlength="60"></label>
<label>Categoría (apartado del Salón de la Fama)<input id="t_cat" list="l_cat" maxlength="60"></label>
<label class="chk" id="t_resl" hidden><input type="checkbox" id="t_res"> Gran final con desempate (si gana el que viene de la llave de perdedores, se juega otra final). Sin marcar: la gran final es un solo match y quien la gana es el campeón.</label>
<label class="chk"><input type="checkbox" id="t_robo"> Modalidad 🃏 Robo de cartas (por cada match ganado, el ganador se queda con 1 carta del deck del que perdió)</label>
<label>Formato<select id="t_fmt"><option value="eliminacion">Eliminación directa</option><option value="doble">Doble eliminación</option><option value="liga">Liga</option>
<option value="grupos">Fase de grupos</option><option value="grupos+eliminacion">Fase de grupos y eliminatoria</option>
<option value="champions">Formato Champions (fase liga y eliminatoria)</option>
<option value="libre">Formato libre (lo explicas tú abajo)</option></select></label>
<label>Cómo se juega (se muestra en la página del torneo; en el formato libre es obligatorio)<textarea id="t_reglas" rows="4"
placeholder="Ej.: Fase 1: todos contra todos al mejor de 3. Pasan los 4 primeros a una final a 4 donde…"></textarea></label>
<label>Fin del torneo (empieza al crearlo: cada uno juega cuando pueda)<input type="date" id="t_fin" required></label>
<label>Al mejor de<select id="t_bo"><option>1</option><option selected>3</option><option>5</option></select></label>
<div id="t_gr" hidden><label>Cantidad de grupos (vacío = uno cada 4 jugadores)<input type="number" id="t_ng" min="1" max="16"></label>
<label>Clasifican por grupo<input type="number" id="t_cl" min="1" value="2"></label></div>
<div id="t_ch" hidden><label>Partidos por jugador en la fase liga (en la Champions son 8)<input type="number" id="t_pp" min="1" max="40" value="8"></label></div>
<label id="t_kol">Inicio de la eliminatoria<input type="date" id="t_ko"></label>
<label>📷 Imagen con los participantes y sus personajes (los enfrentamientos se arman solos)<input type="file" id="t_img" accept="image/*"></label>
<label>📷 Imagen con los enfrentamientos ya armados (por ejemplo «Luisy - Yugi vs Lucius - Kaiba», o «Grupo A» con sus jugadores)<input type="file" id="t_img2" accept="image/*"></label>
<p id="t_st" class="muted"></p>
<table id="t_tab"><tr><th>#</th><th>Jugador</th><th>Personaje</th><th></th></tr></table>
<p><button type="button" id="t_add">+ Agregar participante</button></p>
<p><button type="button" id="t_prev">👀 Ver enfrentamientos</button></p>
<div id="t_vista"></div>
<p><button>✅ Crear torneo</button></p></form>
{dl("l_pl", players)}{dl("l_ch", chars)}{dl("l_cat", cats)}<script>{js}</script>"""
    mine = [t for t in tours if t["admin"]]

    def format_form(t):
        """Pasar un torneo de eliminación directa a doble eliminación (o al revés) sin volver a crearlo."""
        if t["format"] not in ("eliminacion", "doble"):
            return ""
        to = "eliminacion" if t["format"] == "doble" else "doble"
        txt = "Pasar a eliminación directa" if to == "eliminacion" else "Pasar a doble eliminación"
        q = html.escape(json.dumps(f"¿{txt} «{t['name']}»? Los duelos ya jugados se mantienen.", ensure_ascii=False))
        return (f'<form class="score" method="post" action="/admin" onsubmit="return confirm({q})">'
                f'<input type="hidden" name="f" value="{html.escape(t["id"])}"><input type="hidden" name="v" value="{to}">'
                f'<span class="muted">Formato: {html.escape(FORMAT_LABELS.get(t["format"], t["format"]))}</span>'
                f'<button name="a" value="tour_formato">🔁 {txt}</button></form>')

    def double_form(t):
        """Doble eliminación: gran final con o sin desempate, y cambiar los enfrentamientos de la llave de perdedores."""
        if t["format"] != "doble" or not t.get("de"):
            return ""
        tid = html.escape(t["id"])
        on = t.get("gf_reset")
        out = [f'<form class="score" method="post" action="/admin"><input type="hidden" name="f" value="{tid}">'
               f'<span class="muted">Gran final: {"con desempate" if on else "un solo match (quien gana es el campeón)"}</span>'
               f'<input type="hidden" name="v" value="{0 if on else 1}"><button name="a" value="gf_desempate">'
               f'{"Quitar el desempate" if on else "Poner desempate"}</button></form>']
        for k, rnd in enumerate(t["de"]["lb"]):
            people = [x for m in rnd for x in (m["a"], m["b"])]
            label = html.escape(rnd[0].get("label") or f"Ronda {k + 1} de perdedores")
            if None in people:
                continue  # todavía no se sabe quiénes la juegan
            played = any(m["wa"] or m["wb"] or (m["winner"] is not None and BYE not in (m["a"], m["b"])) for m in rnd)
            manual = str(k) in (t.get("lb_order") or {})
            if played:
                continue
            opts = sorted(set(people), key=lambda x: (x == BYE, x.lower()))

            def sel(i, v):
                return (f'<select name="s{i}" data-v="{html.escape(v)}" onchange="lbSwap(this)">' + "".join(
                    f'<option value="{html.escape(o)}"{" selected" if o == v else ""}>'
                    f'{html.escape(o) if o != BYE else "— (pasa directo el rival)"}</option>' for o in opts) + "</select>")
            ms = "".join(f'<div class="score">{sel(2 * i, m["a"])} <b>vs</b> {sel(2 * i + 1, m["b"])}</div>'
                         for i, m in enumerate(rnd))
            auto = (f'<button class="r" name="a" value="lb_orden_auto">Volver al orden automático</button>' if manual else "")
            out.append(f'<details><summary class="muted">🔻 Cambiar enfrentamientos · {label}{" (puestos a mano)" if manual else ""}'
                       f'</summary><form method="post" action="/admin"><input type="hidden" name="f" value="{tid}">'
                       f'<input type="hidden" name="k" value="{k}">{ms}<button name="a" value="lb_orden">Guardar '
                       f'enfrentamientos</button>{auto}</form></details>')
        return "".join(out)

    def rules_form(t):
        places = ""
        if t["format"] == "libre":
            cur = "\n".join(f"{i}. {u}" for i, u in enumerate(t.get("manual_places") or [], 1))
            places = (f'<details><summary class="muted">🏁 Puestos finales (formato libre)</summary>'
                      f'<form method="post" action="/admin"><input type="hidden" name="f" value="{html.escape(t["id"])}">'
                      f'<p class="sub">Uno por línea, del 1.º en adelante (puedes poner solo los primeros). '
                      f'El 1.º queda como campeón.</p><textarea name="puestos" rows="5" style="width:100%">{html.escape(cur)}</textarea>'
                      f'<button name="a" value="puestos">Guardar puestos</button></form></details>')
        return (f'<details><summary class="muted">📜 Cómo se juega</summary><form method="post" action="/admin">'
                f'<input type="hidden" name="f" value="{html.escape(t["id"])}"><textarea name="reglas" rows="5" '
                f'style="width:100%">{html.escape(t.get("rules") or "")}</textarea>'
                f'<button name="a" value="reglas">Guardar explicación</button></form></details>{places}')

    def chars_form(t):
        rows_ = "".join(
            f'<div class="score"><span>{html.escape(p)}</span><input type="hidden" name="n{i}" value="{html.escape(p)}">'
            f'<input name="c{i}" list="l_ch" maxlength="60" value="{html.escape(t["pchars"].get(p.lower(), ""))}"></div>'
            for i, p in enumerate(t["everyone"]))
        return (f'<details><summary class="muted">Personajes de los participantes</summary><form method="post" action="/admin">'
                f'<input type="hidden" name="f" value="{html.escape(t["id"])}">{rows_}'
                f'<button name="a" value="tour_chars">Guardar personajes</button></form></details>')
    def add_form(t):
        """Agregar a alguien que se animó tarde."""
        if time.time() >= t["end"] or t["format"] == "champions":
            return ""
        head = '<details><summary class="muted">➕ Agregar participante</summary>'
        extra = ""
        if t["format"] in ("eliminacion", "doble"):
            libres = free_slots(t)
            if not libres:
                return (head + '<p class="muted">No hay lugares libres: todas las llaves de la primera ronda ya tienen '
                        'sus 2 jugadores (o los que pasaban directo ya jugaron la siguiente ronda).</p></details>')
            extra = ('<label>Contra quién juega (le tocaba pase directo)<select name="lugar">' + "".join(
                f'<option value="{i}">{html.escape(r)}</option>' for i, r in libres) + '</select></label>')
        elif t["format"] in ("grupos", "grupos+eliminacion"):
            if t["ko_start"] and time.time() >= t["ko_start"]:
                return ""
            gs = sorted(t["groups"].items(), key=lambda x: (len(x[1]), x[0]))
            extra = ('<label>Grupo<select name="grupo">' + "".join(
                f'<option value="{html.escape(g)}">Grupo {html.escape(g)} ({len(m)} jugadores)</option>'
                for g, m in gs) + '</select></label>')
        return (head + f'<form class="nt" method="post" action="/admin"><input type="hidden" name="f" '
                f'value="{html.escape(t["id"])}"><label>Jugador<input name="jugador" list="l_pl" required maxlength="30">'
                f'</label><label>Personaje<input name="personaje" list="l_ch" maxlength="60"></label>{extra}'
                f'<button name="a" value="tour_add">Agregar al torneo</button></form></details>')
    made = "".join(
        f'<div class="duel"><a href="/torneo{q(id=t["id"])}"><b>{html.escape(t["name"])}</b></a>'
        f'<div class="muted">{html.escape(tour_summary(t))}</div>{add_form(t)}{format_form(t)}{double_form(t)}{chars_form(t)}{rules_form(t)}<form method="post" action="/admin" '
        f'onsubmit="return confirm(\'¿Borrar este torneo?\')"><input type="hidden" name="f" value="{html.escape(t["id"])}">'
        f'<button class="r" name="a" value="borrar_torneo">Borrar torneo</button></form></div>' for t in mine)
    made = (f"<h2>Torneos creados aquí</h2>{made}<script>function lbSwap(s){{var v=s.value,o=s.getAttribute('data-v');"
            f"[].forEach.call(s.form.querySelectorAll('select'),function(x){{if(x!==s&&x.value===v){{x.value=o;"
            f"x.setAttribute('data-v',o)}}}});s.setAttribute('data-v',v)}}</script>") if made else ""
    rows = []
    names = {1: "Final", 2: "Semifinal", 4: "Cuartos", 8: "Octavos"}
    for t in tours:
        if not t.get("bracket"):
            continue
        need = t["bo"] // 2 + 1
        items = []
        for rnd in t["bracket"]:
            for m in rnd:
                if m["a"] in (None, BYE) or m["b"] in (None, BYE) or m.get("rematch"):
                    continue
                key = f'{t["id"]}|{m["a"].lower()}|{m["b"].lower()}'
                has = score_override(t, m["a"], m["b"]) is not None
                quit_ = '<button class="r" name="a" value="quitar_marcador">Quitar</button>' if has else ""
                items.append(
                    f'<form class="score" method="post" action="/admin"><input type="hidden" name="f" value="{html.escape(key)}">'
                    f'<span class="muted">{html.escape(m.get("label") or names.get(len(rnd), "Ronda"))}</span><b>{html.escape(m["a"])}</b>'
                    f'<input type="number" name="wa" min="0" max="{need}" value="{m["wa"]}"> - '
                    f'<input type="number" name="wb" min="0" max="{need}" value="{m["wb"]}"><b>{html.escape(m["b"])}</b>'
                    f'<button name="a" value="marcador">Guardar</button>{quit_}</form>')
        if items:
            rows.append(f'<details class="tours"><summary>{html.escape(t["name"])} · al mejor de {t["bo"]}</summary>'
                        + "".join(items) + "</details>")
    scores = ('<h2>Marcadores de las llaves</h2><p class="sub">Corrige el marcador de una llave (por ejemplo 2-1 en vez de '
              '2-0). Si la llave todavía no tiene ganador (por ejemplo, porque sus duelos no se detectaron), puedes poner '
              'el resultado final. Si ya tiene ganador por sus duelos, el marcador no puede cambiarlo: para eso corrige '
              'sus duelos más abajo.</p>' + "".join(rows)) if rows else ""
    return form + made + finish_html(tours) + scores


def champ_suggestion(t):
    """Campeón que propone el botón «Finalizar torneo»: el ganador de las llaves o el primero de la tabla."""
    if t["champion"] or t.get("auto_champion"):
        return t["champion"] or t["auto_champion"]
    if t["format"] in ("liga", "grupos") and t.get("rows") and t["rows"][0]["total"]:
        return t["rows"][0]["name"]
    return ""


def finish_html(tours):
    """Botón para terminar un torneo antes de su fecha de fin y darle la estrella al campeón."""
    now = time.time()
    items = []
    for t in tours:
        if now < t["start"]:
            continue
        tid = html.escape(t["id"])
        lid = "l_fin_" + slug(t["id"])
        if now < t["end"]:
            opts = "".join(f'<option value="{html.escape(u)}">' for u in t["everyone"])
            items.append(
                f'<form class="score" method="post" action="/admin" onsubmit="return confirm(\'¿Finalizar «'
                f'{html.escape(t["name"].replace(chr(39), ""))}» ahora? El campeón recibe su estrella en el Salón de la Fama.\')">'
                f'<input type="hidden" name="f" value="{tid}"><b>{html.escape(t["name"])}</b>'
                f'<span class="muted">Campeón</span><input name="campeon" list="{lid}" maxlength="60" required '
                f'value="{html.escape(champ_suggestion(t))}"><datalist id="{lid}">{opts}</datalist>'
                f'<button name="a" value="tour_fin">🏁 Finalizar torneo</button></form>')
        elif t.get("early"):
            items.append(
                f'<form class="score" method="post" action="/admin"><input type="hidden" name="f" value="{tid}">'
                f'<b>{html.escape(t["name"])}</b><span class="muted">finalizado el {html.escape(t["end_txt"])} · '
                f'campeón: {html.escape(tour_champion(t) or "—")}</span>'
                f'<button class="r" name="a" value="tour_reabrir">Deshacer (volver a abrirlo)</button></form>')
    if not items:
        return ""
    return ('<h2 id="finalizar">🏁 Finalizar torneo</h2><p class="sub">Si un torneo acabó antes de su fecha de fin, '
            'finalízalo aquí: queda como «Terminado», los duelos de después ya no cuentan para él y el campeón recibe '
            'su estrella en el Salón de la Fama. El campeón ya viene puesto (el ganador de las llaves o el primero de la '
            'tabla): cámbialo si no es el correcto.</p>' + "".join(items))


def admin_tour_finish(tid, form):
    t = next((x for x in tournaments_info() if x["id"] == tid), None)
    if not t:
        return "⚠ No encontré ese torneo."
    champ = pname((form.get("campeon") or [""])[0].strip()[:60], alias_map())
    unit = next((u for u in t["everyone"] if u.lower() == champ.lower()), None)
    if not unit and "&" in champ:  # pareja escrita en otro orden
        want = {m.lower() for m in split_team(champ)}
        unit = next((u for u in t["everyone"] if {m.lower() for m in split_team(u)} == want), None)
    if not unit:
        return f"⚠ «{champ}» no es participante de «{t['name']}»."
    with db_lock, db() as con:
        con.execute("insert or replace into tour_end(tid, ts, champion) values(?,?,?)",
                    (tid, int(time.time()), unit))
    return f"✅ «{t['name']}» finalizado. Campeón: {unit} (ya tiene su estrella en el Salón de la Fama)."


def tour_people(d):
    """Participantes del formulario: [(nombre, personaje)] sin repetir (con los alias del ranking)."""
    amap = alias_map()
    seen, people = set(), []
    for p in d.get("participantes") or []:
        n = pname(str(p.get("jugador") or "").strip()[:30], amap)
        if n and n.lower() not in seen:
            seen.add(n.lower())
            people.append((n, char_alias(str(p.get("personaje") or "").strip()[:60])))
    return people


def tour_points():
    a_, b_ = period_bounds(current_period())
    players, _c, _t = stats(load_duels(), a_, b_)
    return {s["key"]: s["points"] for s in players}


def arrange_tournament(fmt, people, d, pts):
    """Enfrentamientos por puntos (de más a menos). Devuelve (campos del torneo, error)."""
    ranked = [n for n, _c in sorted(people, key=lambda x: (-pts.get(x[0].lower(), START_PLAYER), x[0].lower()))]
    out = {}
    if fmt in ("liga", "libre"):
        out["participantes"] = ranked
    elif fmt == "champions":
        out["participantes"] = ranked
        per = champions_per_player(len(ranked), d.get("partidos"))
        out["partidos_por_jugador"] = per
        if len(ranked) >= 4 and per >= 1:
            out["cruces"], out["bombos"] = champions_draw(ranked, per)
    elif fmt in ("eliminacion", "doble"):
        out["participantes"] = seeded_slots(ranked)
    else:
        try:
            g = int(d.get("grupos") or 0)
        except ValueError:
            g = 0
        g = max(1, min(g or round(len(ranked) / 4) or 1, max(1, len(ranked) // 2), 16))
        out["grupos"] = snake_groups(ranked, g)
        try:
            out["clasifican"] = max(1, int(d.get("clasifican") or 2))
        except ValueError:
            out["clasifican"] = 2
    return out, ranked


def manual_order(fmt, names, order, amap):
    """Valida los enfrentamientos cambiados a mano en la vista previa. Devuelve (campos, error)."""
    want = {n.lower() for n in names}
    if fmt in ("eliminacion", "doble"):
        slots = [pname(str(x).strip(), amap) if str(x).strip() else "" for x in (order or [])]
        size = len(slots)
        got = [x.lower() for x in slots if x]
        if len(got) != len(set(got)) or set(got) != want:
            return None, "⚠ Los enfrentamientos no coinciden con los participantes: revisa que cada jugador esté una sola vez."
        if size < 2 or size & (size - 1):
            return None, "⚠ En eliminación tiene que haber 1, 2, 4, 8 o 16 llaves."
        if any(not slots[i] and not slots[i + 1] for i in range(0, size, 2)):
            return None, "⚠ Hay una llave sin ningún jugador: pon a alguien en ella."
        return {"participantes": slots}, None
    if fmt == "champions":
        if not isinstance(order, list):
            return None, "⚠ La vista previa no coincide con los participantes: vuelve a tocar «Ver enfrentamientos»."
        pairs, seen, count = [], set(), Counter()
        for pair in order:
            if not isinstance(pair, list) or len(pair) != 2:
                return None, "⚠ Los cruces no se pudieron leer: vuelve a tocar «Ver enfrentamientos»."
            a_, b_ = (pname(str(x).strip(), amap) for x in pair)
            key = frozenset((a_.lower(), b_.lower()))
            if a_.lower() not in want or b_.lower() not in want or len(key) < 2 or key in seen:
                return None, "⚠ Los cruces no coinciden con los participantes: vuelve a tocar «Ver enfrentamientos»."
            seen.add(key)
            count[a_.lower()] += 1
            count[b_.lower()] += 1
            pairs.append([a_, b_])
        if len(set(count[x] for x in want)) != 1:
            return None, "⚠ No todos juegan la misma cantidad de partidos: vuelve a tocar «Ver enfrentamientos»."
        return {"cruces": pairs}, None
    if fmt in ("grupos", "grupos+eliminacion"):
        if not isinstance(order, dict):
            return None, "⚠ La vista previa no coincide con los participantes: vuelve a tocar «Ver enfrentamientos»."
        groups = {str(k)[:3]: [pname(str(x).strip(), amap) for x in v if str(x).strip()] for k, v in order.items()}
        got = [x.lower() for v in groups.values() for x in v]
        if len(got) != len(set(got)) or set(got) != want:
            return None, "⚠ Los grupos no coinciden con los participantes: revisa que cada jugador esté una sola vez."
        if any(len(v) < 2 for v in groups.values()):
            return None, "⚠ Cada grupo necesita al menos 2 jugadores."
        return {"grupos": groups}, None
    return {}, None


def admin_preview(raw):
    """Vista previa de los enfrentamientos antes de crear el torneo (para cambiarlos a mano)."""
    try:
        d = json.loads(raw)
    except Exception:
        return {"error": "No se pudo leer el formulario."}
    people = tour_people(d)
    if len(people) < 2:
        return {"error": "Hacen falta al menos 2 participantes."}
    fmt = norm_format(d.get("formato"))
    if fmt == "champions" and len(people) < 4:
        return {"error": "El formato Champions necesita al menos 4 participantes."}
    pts = tour_points()
    arr, ranked = arrange_tournament(fmt, people, d, pts)
    if fmt == "champions":
        if not arr.get("cruces"):
            return {"error": "No se pudo sortear la fase liga con esa cantidad de partidos: prueba con otro número."}
        per = arr["partidos_por_jugador"]
        note = ""
        try:
            if int(d.get("partidos") or 8) != per:
                note = f" (ajusté los partidos por jugador a {per})"
        except ValueError:
            pass
        return {"formato": fmt, "orden": arr["cruces"], "bombos": arr["bombos"], "partidos": per,
                "texto": champions_text(len(ranked), per, arr["bombos"]) + note, "jugadores": ranked,
                "puntos": {n: round(pts.get(n.lower(), START_PLAYER)) for n in ranked},
                "personajes": {n: c for n, c in people if c}}
    return {"formato": fmt, "orden": arr.get("participantes") if fmt in ("eliminacion", "doble") else arr.get("grupos"),
            "jugadores": ranked, "puntos": {n: round(pts.get(n.lower(), START_PLAYER)) for n in ranked},
            "personajes": {n: c for n, c in people if c}}


def admin_create_tournament(raw):
    try:
        d = json.loads(raw)
    except Exception:
        return "⚠ No se pudo leer el formulario."
    name = str(d.get("nombre") or "").strip()[:60]
    fmt = norm_format(d.get("formato"))
    start = datetime.now(TZ).strftime("%Y-%m-%d")  # empieza al crearlo: cada uno juega cuando pueda
    end = str(d.get("fin") or "").strip()
    if not name:
        return "⚠ Falta el nombre del torneo."
    try:
        parse_day(end)
    except Exception:
        return "⚠ Falta la fecha de fin del torneo."
    if end < start:
        return "⚠ La fecha de fin ya pasó."
    people = tour_people(d)
    if len(people) < 2:
        return "⚠ Hacen falta al menos 2 participantes."
    same = [x for x in tournaments_info() if base_name(x["name"]).lower() == base_name(name).lower()]
    edition_note = ""
    if same:  # nombre repetido: se le agrega su número de edición
        n = max([len(same)] + [edition_of(x["name"]) for x in same]) + 1
        name = with_edition(base_name(name), n)
        edition_note = (f" Como ya había {len(same)} {'torneo' if len(same) == 1 else 'torneos'} con ese nombre, "
                        f"quedó como «{name}».")
    tid = slug(name) + "-" + start
    if any(slug(str(x.get("nombre") or "Torneo")) + "-" + str(x.get("inicio")) == tid
           for x in load_json(TOURN, {}).get("torneos") or []):
        return "⚠ Ya hay un torneo con ese nombre y esa fecha de inicio."
    if fmt == "champions" and len(people) < 4:
        return "⚠ El formato Champions necesita al menos 4 participantes."
    pts = tour_points()
    arr, ranked = arrange_tournament(fmt, people, d, pts)
    rules = str(d.get("reglas") or "").strip()[:4000]
    if fmt == "libre" and not rules:
        return "⚠ En el formato libre explica en «Cómo se juega» cómo será el torneo."
    if d.get("orden") is not None and fmt not in ("liga", "libre"):  # cambiado a mano en la vista previa
        man, err = manual_order(fmt, ranked, d.get("orden"), alias_map())
        if err:
            return err
        arr.update(man)
        if fmt == "champions":
            arr["partidos_por_jugador"] = len(man["cruces"]) * 2 // len(ranked)
    if fmt == "champions" and not arr.get("cruces"):
        return "⚠ No se pudo sortear la fase liga con esa cantidad de partidos: prueba con otro número."
    try:
        bo = int(d.get("al_mejor_de") or 1)
    except ValueError:
        bo = 1
    robo = bool(d.get("robo"))
    if rules:
        admin_tour_rules(tid, rules)
    t = {"nombre": name, "categoria": str(d.get("categoria") or "").strip()[:60], "robo": robo, "formato": fmt,
         "inicio": start,
         "fin": end, "al_mejor_de": bo if bo in (1, 3, 5) else 1, "personajes": {n: c for n, c in people if c},
         "puntos_al_crear": {n: round(pts.get(n.lower(), START_PLAYER)) for n in ranked}, "_admin": True}
    t.update(arr)
    if fmt == "doble":
        t["desempate_final"] = bool(d.get("desempate_final"))
    if fmt in ("grupos+eliminacion", "champions"):
        ko = str(d.get("inicio_eliminacion") or "").strip()
        try:
            parse_day(ko)
        except Exception:
            return "⚠ Falta la fecha de inicio de la eliminatoria."
        if not start <= ko <= end:
            return "⚠ La eliminatoria tiene que empezar entre hoy y el fin del torneo."
        t["inicio_eliminacion"] = ko
    with db_lock, db() as con:
        con.execute("insert or replace into admin_tours(tid, data, ts) values(?,?,?)",
                    (tid, json.dumps(t, ensure_ascii=False), int(time.time())))
    return f"✅ Torneo «{name}» creado con {len(ranked)} participantes.{edition_note}"


def admin_set_score(f, form, remove):
    tid, a, b = f.split("|", 2)
    amap = alias_map()

    def drop_old(con):  # el marcador de esta llave, también si se guardó con el nombre viejo (p. ej. «+chito»)
        for r in con.execute("select a, b from tour_scores where tid=? and meet=0", (tid,)).fetchall():
            if {pname(r[0], amap).lower(), pname(r[1], amap).lower()} == {a, b}:
                con.execute("delete from tour_scores where tid=? and a=? and b=?", (tid, r[0], r[1]))

    if remove:
        with db_lock, db() as con:
            drop_old(con)
        return "✅ Marcador quitado: vuelve a contar el de sus duelos."
    try:
        wa, wb = int((form.get("wa") or [""])[0]), int((form.get("wb") or [""])[0])
    except ValueError:
        return "⚠ Escribe el marcador con números."
    _p, _c, tours = stats(load_duels())
    t = next((x for x in tours if x["id"] == tid), None)
    m = next((m for rnd in (t or {}).get("bracket") or [] for m in rnd
              if m["a"] not in (None, BYE) and m["b"] not in (None, BYE)
              and m["a"].lower() == a and m["b"].lower() == b), None)
    if not m:
        return "⚠ No encontré esa llave."
    need = t["bo"] // 2 + 1
    ra, rb = t["pairs"][(a, b)], t["pairs"][(b, a)]
    winner = m["a"] if ra >= need else (m["b"] if rb >= need else None)
    if not score_ok(wa, wb, need, winner, m["a"], m["b"]):
        if winner:
            return (f"⚠ Ese marcador cambia quién gana. {winner} tiene que quedar con {need} y el otro con menos "
                    f"de {need}. Para cambiar al ganador, corrige sus duelos.")
        return f"⚠ Revisa el marcador: es al mejor de {t['bo']}, así que el ganador llega a {need} y el otro queda con menos."
    with db_lock, db() as con:
        drop_old(con)
        save_tour_score(con, tid, a, b, wa, wb)
    return f"✅ Marcador guardado: {m['a']} {wa} - {wb} {m['b']}."


def nick_suggestions(allp):
    """Nombres del ranking que se parecen mucho a otro (p. ej. «Chito» y «Chito_07:Eqpw»): quizás son el mismo."""
    import difflib
    mains = {str(m).lower() for m in (load_json(ALIASES, {}).get("alias") or {})} | {m.lower() for _n, m in NICKS.values()}
    people = [(s["name"], s["w"] + s["l"] + s["d"]) for s in allp]
    norm = lambda x: re.sub(r"[^a-z0-9]", "", x.lower())
    out = []
    for i, (a, na) in enumerate(people):
        for b, nb in people[i + 1:]:
            x, y = norm(a), norm(b)
            if not x or not y or x == y and a.lower() == b.lower():
                continue
            short, long_ = sorted((x, y), key=len)
            close = (len(short) >= 4 and long_.startswith(short)) or difflib.SequenceMatcher(None, x, y).ratio() >= 0.85
            if not close:
                continue
            # primero el que ya tiene nicks anotados, si no el que jugó más duelos
            if b.lower() in mains or (a.lower() not in mains and nb > na):
                a, b = b, a
            out.append((a, b))
    return out[:20]


def admin_nicks_html(allp):
    rows = {}
    for main, nicks in (load_json(ALIASES, {}).get("alias") or {}).items():
        for n in nicks or []:
            rows.setdefault(str(main), []).append((str(n), False))
    bmap = alias_map(base=True)
    amap = alias_map()
    for _k, (nick, main) in sorted(NICKS.items()):
        main = main if main.lower() in known_names() else strip_signs(main)
        rows.setdefault(bmap.get(main.lower(), main), []).append((nick, True))

    def show_form(m, v):
        """Elegir con cuál de sus nombres se ve en el ranking."""
        cur = amap.get(m.lower(), m)
        names = [m] + [n for n, _mine in v if n.lower() != m.lower()]
        opts = "".join(f'<option value="{html.escape(n)}"{" selected" if n == cur else ""}>{html.escape(n)}</option>'
                       for n in names)
        return (f'<form method="post" action="/admin" style="display:inline"><input type="hidden" name="a" value="nick_show">'
                f'<input type="hidden" name="main" value="{html.escape(m)}"> · Se ve como <select name="name">{opts}</select>'
                f' <button>Guardar</button></form>')
    lst = "".join(
        f'<div class="score"><b>{html.escape(amap.get(m.lower(), m))}</b>: ' + " · ".join(
            (f'{html.escape(n)} <form method="post" action="/admin" style="display:inline">'
             f'<input type="hidden" name="f" value="{html.escape(n)}"><button class="r" name="a" value="nick_del" '
             f'title="Quitar este nick">✕</button></form>') if mine else f'{html.escape(n)}'
            for n, mine in [(m, False)] + [x for x in v if x[0] != amap.get(m.lower(), m)] if n != amap.get(m.lower(), m))
        + show_form(m, v) + "</div>" for m, v in sorted(rows.items(), key=lambda x: amap.get(x[0].lower(), x[0]).lower()))
    def same(main, nick):
        return (f'<form method="post" action="/admin" style="display:inline"><input type="hidden" name="a" value="nick_add">'
                f'<input type="hidden" name="main" value="{html.escape(main)}"><input type="hidden" name="nick" '
                f'value="{html.escape(nick)}"><button>Que se vea «{html.escape(main)}»</button></form>')
    sug = "".join(f'<div class="score"><span><b>{html.escape(a)}</b> y <b>{html.escape(b)}</b></span>'
                  f'{same(a, b)}{same(b, a)}</div>' for a, b in nick_suggestions(allp))
    sug = (f'<p class="sub">Estos nombres se parecen: si son el mismo jugador, elige con qué nombre se ve.</p>{sug}'
           if sug else "")
    csug = "".join(
        f'<div class="score"><span><b>{html.escape(p["a"])}</b> y <b>{html.escape(p["b"])}</b> '
        f'<span class="muted">({p["n"]} duelo{"s" if p["n"] != 1 else ""}, el último el {html.escape(fmt_ts(p["last"]))})'
        f'</span></span>{same(p["a"], p["b"])}{same(p["b"], p["a"])}'
        f'<form method="post" action="/admin" style="display:inline"><input type="hidden" name="f" '
        f'value="{html.escape(p["a"] + "|" + p["b"])}"><button class="r" name="a" value="conn_no">No es el mismo</button>'
        f'</form></div>' for p in conn_suggestions())
    if csug:
        sug += ('<h3 class="th3" id="misma_conexion">Jugaron desde la misma conexión</h3><p class="sub">Estos nombres '
                'entraron al server desde la misma conexión (el mismo wifi o la misma IP): puede ser el mismo jugador con '
                'otro nick. Si es él, elige con qué nombre se ve; si no (por ejemplo, dos amigos en la misma casa), pulsa '
                '«No es el mismo».</p>' + csug)
    return f"""<h2 id="nicks">👥 Nicks de los jugadores</h2>
<p class="sub">Si un jugador entra con otro nombre, agrégalo aquí: todos sus duelos (también los que ya jugó) cuentan
para el mismo jugador. En «Se ve como» eliges con cuál de sus nombres aparece en la tabla y en los torneos.</p>
<form class="score" method="post" action="/admin"><input type="hidden" name="a" value="nick_add">
<input name="main" list="l_pl" placeholder="Jugador (el nombre que se ve)" required maxlength="30">
<input name="nick" placeholder="Otro nick" required maxlength="40"><button>Agregar</button></form>
{lst or '<p class="muted">Todavía no hay nicks anotados.</p>'}{sug}"""


def free_slots(t):
    """Eliminación directa: lugares libres de la primera ronda donde puede entrar alguien que llega tarde.
    Devuelve [(índice del lugar, rival que tenía pase directo)], solo si ese rival todavía no jugó la 2.ª ronda."""
    if t["format"] not in ("eliminacion", "doble"):
        return []
    seeds = list(t["seeds"])
    size = 1
    while size < max(2, len(seeds)):
        size *= 2
    seeds += [BYE] * (size - len(seeds))
    rounds = t.get("bracket") or []
    r2 = rounds[1] if len(rounds) > 1 else []
    out = []
    for i, u in enumerate(seeds):
        rival = seeds[i ^ 1]
        if u != BYE or rival == BYE:
            continue
        if any(rival in (m["a"], m["b"]) and (m["wa"] or m["wb"]) for m in r2):
            continue  # ya empezó a jugar la siguiente ronda
        out.append((i, rival))
    return out


def admin_tour_add(tid, form):
    """Agrega un participante a un torneo que ya empezó (alguien que se animó tarde)."""
    g1 = lambda k: (form.get(k) or [""])[0].strip()
    amap = alias_map()
    name = pname(g1("jugador")[:30], amap)
    char = char_alias(g1("personaje")[:60])
    if not name:
        return "⚠ Escribe el nombre del nuevo participante."
    _p, _c, tours = stats(load_duels())
    info = next((x for x in tours if x["id"] == tid and x["admin"]), None)
    if not info:
        return "⚠ No encontré ese torneo."
    if name.lower() in info["players"]:
        return f"⚠ {name} ya está en el torneo."
    if time.time() >= info["end"]:
        return "⚠ Ese torneo ya terminó."
    with db_lock, db() as con:
        row = con.execute("select data from admin_tours where tid=?", (tid,)).fetchone()
        if not row:
            return "⚠ No encontré ese torneo."
        t = json.loads(row[0])
        fmt = norm_format(t.get("formato"))
        where = ""
        if fmt in ("eliminacion", "doble"):
            libres = dict(free_slots(info))
            try:
                i = int(g1("lugar"))
            except ValueError:
                i = -1
            if i not in libres:
                return "⚠ Ese lugar ya no está libre: vuelve a abrir la página y elige otro."
            slots = list(t.get("participantes") or [])
            slots += [""] * (i + 1 - len(slots))
            slots[i] = name
            t["participantes"] = slots
            where = f" Juega contra {libres[i]}."
        elif fmt in ("grupos", "grupos+eliminacion"):
            if info["ko_start"] and time.time() >= info["ko_start"]:
                return "⚠ La fase de grupos ya terminó: ya no se puede agregar a nadie."
            g = g1("grupo")
            if g not in (t.get("grupos") or {}):
                return "⚠ Elige el grupo."
            t["grupos"][g].append(name)
            where = f" Está en el grupo {g}."
        else:
            t.setdefault("participantes", []).append(name)
        if char:
            t.setdefault("personajes", {})[name] = char
        con.execute("update admin_tours set data=? where tid=?", (json.dumps(t, ensure_ascii=False), tid))
    return f"✅ {name} entró al torneo «{t.get('nombre')}».{where}"


def admin_tour_format(tid, fmt):
    """Cambia un torneo creado aquí entre eliminación directa y doble eliminación. Usa el mismo cuadro y los duelos
    ya jugados se conservan: en doble eliminación, quien ya perdió una llave baja a la llave de perdedores."""
    if fmt not in ("eliminacion", "doble"):
        return "⚠ Ese formato no se puede elegir aquí."
    with db_lock, db() as con:
        row = con.execute("select data from admin_tours where tid=?", (tid,)).fetchone()
        if not row:
            return "⚠ No encontré ese torneo."
        t = json.loads(row[0])
        if norm_format(t.get("formato")) not in ("eliminacion", "doble"):
            return "⚠ Solo se puede cambiar entre eliminación directa y doble eliminación."
        t["formato"] = fmt
        con.execute("update admin_tours set data=? where tid=?", (json.dumps(t, ensure_ascii=False), tid))
    return ("✅ Ahora es de doble eliminación: los duelos ya jugados se mantienen y quien perdió una llave bajó a la "
            "llave de perdedores." if fmt == "doble" else "✅ Ahora es de eliminación directa.")


def admin_double_option(tid, on):
    """Doble eliminación: gran final de un solo match (por defecto) o con desempate."""
    with db_lock, db() as con:
        row = con.execute("select data from admin_tours where tid=?", (tid,)).fetchone()
        if not row:
            return "⚠ No encontré ese torneo."
        t = json.loads(row[0])
        t["desempate_final"] = bool(on)
        con.execute("update admin_tours set data=? where tid=?", (json.dumps(t, ensure_ascii=False), tid))
    return ("✅ Gran final con desempate: si gana el que viene de la llave de perdedores, se juega otra final."
            if on else "✅ La gran final es un solo match: quien la gana es el campeón.")


def admin_lb_order(tid, form, auto=False):
    """Cambia a mano los enfrentamientos de una ronda de la llave de perdedores (antes de que se juegue)."""
    try:
        k = int((form.get("k") or [""])[0])
    except ValueError:
        return "⚠ No encontré esa ronda."
    _p, _c, tours = stats(load_duels())
    info = next((x for x in tours if x["id"] == tid and x["admin"] and x["format"] == "doble"), None)
    if not info or not info.get("de") or not 0 <= k < len(info["de"]["lb"]):
        return "⚠ No encontré esa ronda."
    rnd = info["de"]["lb"][k]
    people = [x for m in rnd for x in (m["a"], m["b"])]
    if any(m["wa"] or m["wb"] or (m["winner"] is not None and BYE not in (m["a"], m["b"])) for m in rnd):
        return "⚠ Esa ronda ya empezó: ya no se pueden cambiar sus enfrentamientos."
    if not auto:
        slots = [(form.get(f"s{i}") or [None])[0] for i in range(len(people))]
        if None in people or None in slots:
            return "⚠ Todavía no se sabe quiénes juegan esa ronda."
        if sorted(x.lower() for x in slots) != sorted(x.lower() for x in people):
            return "⚠ Cada jugador tiene que estar una sola vez: vuelve a abrir la página y revisa los enfrentamientos."
        if any(slots[i] == BYE and slots[i + 1] == BYE for i in range(0, len(slots), 2)) and \
                not any(m["a"] == BYE and m["b"] == BYE for m in rnd):
            return "⚠ No dejes una llave sin jugadores."
    with db_lock, db() as con:
        row = con.execute("select data from admin_tours where tid=?", (tid,)).fetchone()
        if not row:
            return "⚠ No encontré ese torneo."
        t = json.loads(row[0])
        order = t.setdefault("orden_perdedores", {})
        if auto:
            order.pop(str(k), None)
        else:
            order[str(k)] = slots
        con.execute("update admin_tours set data=? where tid=?", (json.dumps(t, ensure_ascii=False), tid))
    label = rnd[0].get("label") or f"Ronda {k + 1} de perdedores"
    return f"✅ {label}: {'vuelve al orden automático' if auto else 'enfrentamientos guardados'}."


def admin_tour_chars(tid, form):
    with db_lock, db() as con:
        row = con.execute("select data from admin_tours where tid=?", (tid,)).fetchone()
        if not row:
            return "⚠ No encontré ese torneo."
        t = json.loads(row[0])
        pc = {}
        for k in form:
            if k.startswith("n") and k[1:].isdigit():
                n = form[k][0].strip()
                c = char_alias((form.get("c" + k[1:]) or [""])[0].strip()[:60])
                if n and c:
                    pc[n] = c
        t["personajes"] = pc
        con.execute("update admin_tours set data=? where tid=?", (json.dumps(t, ensure_ascii=False), tid))
    return "✅ Personajes guardados."


def admin_set_shown(main, name):
    """El jugador «main» (su nombre principal) se ve en el ranking como «name», que debe ser uno de sus nombres."""
    main, name = main.strip(), name.strip()
    bmap = alias_map(base=True)
    base = bmap.get(main.lower(), main)
    if not name or bmap.get(name.lower(), name).lower() != base.lower():
        return "⚠ Ese nombre no es de ese jugador."
    with db_lock, db() as con:
        if name.lower() == base.lower():
            con.execute("delete from shown where main=?", (base.lower(),))
        else:
            con.execute("insert or replace into shown(main, name) values(?,?)", (base.lower(), name))
    load_nicks()
    return f"✅ Listo: ahora se ve como {name}."


def admin_add_nick(main, nick):
    main, nick = main.strip()[:30], nick.strip()[:40]
    if not main or not nick:
        return "⚠ Escribe el jugador y su otro nick."
    amap = alias_map()
    main = pname(main, amap)
    if nick.lower() == main.lower():
        return "⚠ El nick es igual al nombre principal."
    json_mains = {str(m).lower(): str(m) for m in (load_json(ALIASES, {}).get("alias") or {})}
    db_mains = {m.lower() for _n, m in NICKS.values()}
    if nick.lower() in json_mains or nick.lower() in db_mains:
        return f"⚠ «{nick}» ya es el nombre principal de un jugador con sus propios nicks."
    if nick.lower() in amap and nick.lower() not in NICKS and amap[nick.lower()].lower() != nick.lower():
        return f"⚠ «{nick}» ya cuenta como {amap[nick.lower()]}."
    with db_lock, db() as con:
        con.execute("insert or replace into nicks(nick, main) values(?,?)", (nick, main))
    load_nicks()
    return f"✅ Listo: «{nick}» cuenta como {main}."


def addons_off():
    with db_lock, db() as con:
        return {r[0] for r in con.execute("select code from addons_off")}


def write_addons_off():
    """Deja anotados los complementos apagados para el motor del server (un número de carta por línea)."""
    try:
        if os.path.isdir(REPLAYS):
            data = "".join(f"{c}\n" for c in sorted(addons_off())).encode()
            save_if_changed(COMPL_OFF, data)
    except Exception as exc:
        print("No se pudo guardar complementos_apagados.txt:", exc, flush=True)


def admin_addon(code, on):
    try:
        code = int(code)
    except (TypeError, ValueError):
        return "⚠ No se encontró ese efecto."
    entry = next((e for e in load_json(COMPL, {}).get("complementos") or [] if int(e.get("id", 0)) == code), None)
    name = entry.get("carta", str(code)) if entry else str(code)
    with db_lock, db() as con:
        if on:
            con.execute("delete from addons_off where code=?", (code,))
        else:
            con.execute("insert or replace into addons_off(code) values(?)", (code,))
    write_addons_off()
    return (f"✅ El efecto del server de «{name}» está {'activado' if on else 'desactivado'}. "
            "Se aplica en las salas que se creen desde ahora.")


def admin_addons_html():
    items = load_json(COMPL, {}).get("complementos") or []
    if not items:
        return '<h2 id="efectos">✨ Efectos solo del server</h2><p class="sub">Todavía no hay efectos propios del server.</p>'
    off = addons_off()
    rows = []
    for e in items:
        try:
            code = int(e.get("id"))
        except (TypeError, ValueError):
            continue
        is_off = code in off
        who = f' · {html.escape(e["personaje"])}' if e.get("personaje") else ""
        rows.append(
            f'<div class="duel"><b>{html.escape(e.get("carta", str(code)))}</b>'
            f'<span class="muted"> · {code}{who} · {"⛔ Desactivado" if is_off else "✅ Activo"}</span>'
            f'<div class="muted">{html.escape(e.get("efecto", ""))}</div>'
            f'<form method="post" action="/admin"><input type="hidden" name="f" value="{code}">'
            + (f'<button name="a" value="compl_on">Activar</button>' if is_off else
               f'<button class="r" name="a" value="compl_off">Desactivar</button>')
            + "</form></div>")
    return ('<h2 id="efectos">✨ Efectos solo del server</h2><p class="sub">Efectos que solo existen en tu server (no cambian '
            'el texto de la carta ni el EDOPro de los jugadores). Si desactivas uno, la carta funciona normal en las '
            'salas que se creen desde ese momento; puedes volver a activarlo cuando quieras.</p>' + "".join(rows))


# ---------------------------------------------------------------------
# Reconexión del Multirole: se activa o se quita desde /admin (sin entrar por SSH).
MR_SCRIPTS = ((URL_BASE[:-len("ranking/")] if URL_BASE.endswith("ranking/")
               else "https://raw.githubusercontent.com/4RMAss/cartas-edopro/main/") + "multirole/")
RECON_IMAGE = "anime-server-multirole:reconexion"
RECON_UNIT = "anime-reconexion"
RECON_LOG = os.path.join(os.path.dirname(SELF_PATH), "reconexion.log")
RECON_MINUTES = (2, 3, 5, 10)


def run_cmd(args, timeout=15):
    try:
        r = subprocess.run(args, capture_output=True, text=True, timeout=timeout)
        return r.returncode, (r.stdout or "") + (r.stderr or "")
    except Exception as exc:  # docker o systemctl no están, o tardan demasiado
        return -1, str(exc)


def recon_status():
    code, out = run_cmd(["docker", "inspect", "-f",
                         "{{.Created}}|{{.Config.Image}}|{{.State.Running}}|{{range .Config.Env}}{{.}};{{end}}", "multirole"])
    created, image, running, env = (out.strip().split("|", 3) + ["", "", "", ""])[:4] if code == 0 else ("", "", "", "")
    try:  # cuándo se instaló (hora de Perú)
        since = (datetime.fromisoformat(created[:19]).replace(tzinfo=timezone.utc) - timedelta(hours=5)).strftime("%d/%m %H:%M")
    except ValueError:
        since = ""
    secs = next((e.split("=", 1)[1] for e in env.split(";") if e.startswith("RECONEXION_SEGUNDOS=")), "")
    busy = run_cmd(["systemctl", "is-active", RECON_UNIT])[1].strip() in ("active", "activating")
    try:
        log = open(RECON_LOG, encoding="utf-8", errors="replace").read()[-3000:]
    except OSError:
        log = ""
    return {"found": code == 0, "active": image == RECON_IMAGE, "running": running == "true", "since": since,
            "secs": int(secs) if secs.isdigit() else 180, "busy": busy, "log": log}


def lobby_room_count():
    """Cuántas salas hay abiertas ahora (esperando o en duelo); None si no se pudo ver."""
    try:
        with urllib.request.urlopen(LOBBY_URL, timeout=5) as r:
            data = json.loads(r.read().decode("utf-8", "replace"))
        return len(data.get("rooms") or [])
    except Exception:
        return None


def admin_reconnect(turn_on, form):
    st = recon_status()
    if st["busy"]:
        return "⚠ El servidor ya se está cambiando: espera unos minutos a que termine."
    if not st["found"]:
        return "⚠ No encontré el Multirole del servidor (el contenedor «multirole»)."
    try:
        minutes = int((form.get("min") or ["3"])[0])
    except ValueError:
        minutes = 3
    minutes = minutes if minutes in RECON_MINUTES else 3
    if not turn_on and not st["active"]:
        return "✅ El servidor ya está con el Multirole original (sin reconexión)."
    rooms = lobby_room_count()
    if rooms and not (form.get("forzar") or [""])[0]:
        return (f"⚠ Ahora hay {rooms} sala{'s' if rooms != 1 else ''} abierta{'s' if rooms != 1 else ''} en el servidor. "
                "Espera a que terminen (si cambias ahora, se cortan), o marca «Hacerlo igual».")
    script = "usar-reconexion.sh" if turn_on else "volver-al-original.sh"
    path = os.path.join(os.path.dirname(SELF_PATH), script)
    try:
        open(path, "wb").write(fetch(MR_SCRIPTS + script))
    except Exception as exc:
        return f"⚠ No pude descargar {script} de tu GitHub: {exc}"
    try:
        open(RECON_LOG, "w").write(time.strftime("%d/%m %H:%M") + (" Activando la reconexión\n" if turn_on
                                                                  else " Volviendo al Multirole original\n"))
    except OSError:
        pass
    cmd = f'sh "{path}" >> "{RECON_LOG}" 2>&1'
    env = f"RECONEXION_SEGUNDOS={minutes * 60}"
    # Se lanza fuera del servicio del ranking: así sigue aunque el ranking se reinicie.
    code, out = run_cmd(["systemd-run", "--unit", RECON_UNIT, "--collect", "--quiet", "--setenv", env,
                         "/bin/sh", "-c", cmd])
    if code != 0:
        try:
            subprocess.Popen(["/bin/sh", "-c", cmd], env=dict(os.environ, RECONEXION_SEGUNDOS=str(minutes * 60)),
                             start_new_session=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        except Exception as exc:
            return f"⚠ No pude empezar el cambio: {exc} {out}"
    return ("✅ Empezó el cambio. El servidor estará apagado unos minutos mientras vuelve a bajar las cartas. "
            "Abajo puedes ver cómo va (recarga la página).")


def admin_reconnect_html():
    st = recon_status()
    if not st["found"]:
        state = "⚠ No encontré el Multirole del servidor."
    elif st["busy"]:
        state = "⏳ Cambiando el servidor… (recarga la página en un rato)"
    elif st["active"]:
        m = st["secs"] // 60 if st["secs"] % 60 == 0 else round(st["secs"] / 60, 1)
        state = f"✅ Reconexión activada: el que se desconecta tiene {m} minutos para volver."
        if st["since"]:
            state += f' <span class="muted">(instalada el {html.escape(st["since"])})</span>'
    else:
        state = "⛔ Sin reconexión (Multirole original)."
    if st["found"] and not st["running"] and not st["busy"]:
        state += " ⚠ El Multirole está apagado."
    cur = st["secs"] // 60 if st["active"] else 3
    opts = "".join(f'<option value="{m}"{" selected" if m == cur else ""}>{m} minutos</option>' for m in RECON_MINUTES)
    force = ('<label class="muted"><input type="checkbox" name="forzar" value="1"> Hacerlo igual aunque haya salas '
             'abiertas (se cortan)</label>')
    log = (f'<details{" open" if st["busy"] else ""}><summary>Último cambio</summary><pre style="white-space:pre-wrap;'
           f'font-size:.8rem">{html.escape(st["log"])}</pre></details>' if st["log"] else "")
    # Lo último que hizo el Multirole (para ver si sigue bajando las cartas o si falló algo).
    code, mlog = run_cmd(["docker", "logs", "--tail", "25", "multirole"])
    mlog = "\n".join(re.sub(r"^\[[0-9-]+ ([0-9:]+)\.[0-9?]+\] ", r"\1 ", ln) for ln in mlog.strip().splitlines()[-25:])
    if mlog:
        log += (f'<details><summary>Registro del Multirole (lo último que hizo)</summary><pre style="white-space:pre-wrap;'
                f'font-size:.75rem">{html.escape(mlog)}</pre></details>')
    return (f'<h2 id="reconexion">🔌 Reconexión en los duelos</h2><p class="sub">Si alguien se desconecta en pleno duelo, '
            'el duelo no se termina: puede volver entrando a la misma sala con su mismo nombre, eligiendo su mismo deck '
            'y pulsando «Listo». Si no vuelve a tiempo, pierde por desconexión. Queda activada aunque cierres esta página. '
            'Al cambiar, los duelos en curso se cortan y el servidor tarda unos minutos en volver.</p>'
            f'<p><b>{state}</b></p>'
            f'<form method="post" action="/admin"><select name="min">{opts}</select> '
            + ('<button name="a" value="recon_on">🔄 Instalar la última versión</button> ' if st["active"] else
               '<button name="a" value="recon_on">🔌 Activar reconexión</button> ') +
            '<button class="r" name="a" value="recon_off">Volver al original</button><br>'
            f'{force}</form>{log}')


# ---------------------------------------------------------------------
# Lo que anota el Multirole junto a las repeticiones: las reconexiones de cada duelo y quién jugó
# desde qué conexión (solo una huella de la IP, no la IP).
RECONN_FILE = os.path.join(REPLAYS, "reconexiones.jsonl")
CONN_FILE = os.path.join(REPLAYS, "conexiones.jsonl")
_JSONL = {}


def read_jsonl(path):
    try:
        st = os.stat(path)
    except OSError:
        return []
    key = (st.st_mtime, st.st_size)
    cached = _JSONL.get(path)
    if cached and cached[0] == key:
        return cached[1]
    rows = []
    try:
        with open(path, encoding="utf-8", errors="replace") as fh:
            for ln in fh:
                try:
                    row = json.loads(ln)
                except ValueError:
                    continue
                if isinstance(row, dict):
                    rows.append(row)
    except OSError:
        return []
    _JSONL[path] = (key, rows)
    return rows


RECONN_HOW = {"misma-conexion": "desde la misma conexión", "rival": "desde otra conexión, aceptado por el rival",
              "sin-respuesta": "desde otra conexión, el rival no respondió", "sin-rival": "desde otra conexión"}


def reconnect_note(d):
    """Texto de las reconexiones de un duelo (vacío si no hubo)."""
    try:
        rid = int(str(d.get("file") or "").split(".")[0])
    except ValueError:
        return ""
    recs = [r for r in read_jsonl(RECONN_FILE) if r.get("repeticion") == rid]
    if not recs:
        return ""
    by = {}
    for r in recs:
        by.setdefault(str(r.get("jugador") or "?"), []).append(r)
    parts = []
    for name, rs in by.items():
        ok = [r for r in rs if r.get("como") != "rechazado"]
        bad = len(rs) - len(ok)
        if ok:
            hows = list(dict.fromkeys(RECONN_HOW[r["como"]] for r in ok if r.get("como") in RECONN_HOW))
            txt = f"{name} se reconectó" + (f" {len(ok)} veces" if len(ok) > 1 else "")
            if all(r.get("entre_duelos") for r in ok):
                txt += " después de este duelo (mientras armaban el side)"
            parts.append(txt + (f" ({'; '.join(hows)})" if hows else ""))
        if bad:
            parts.append(f"el rival no dejó volver a quien decía ser {name}" + (f" ({bad} veces)" if bad > 1 else ""))
    return f'<div class="muted">Reconexión: {html.escape("; ".join(parts))}.</div>'


def conn_suggestions():
    """Parejas de jugadores distintos que jugaron desde la misma conexión (posible mismo jugador con otro nick)."""
    amap = alias_map()
    seen = {}  # huella -> {jugador en minúsculas: [jugador, duelos, último]}
    together = set()  # jugaron en el mismo duelo: son personas distintas aunque compartan conexión
    for row in read_jsonl(CONN_FILE):
        t = int(row.get("t") or 0)
        names = []
        for j in row.get("jugadores") or []:
            n, red = str(j.get("nombre") or "").strip(), str(j.get("red") or "")
            if not n or not red:
                continue
            c = pname(n, amap)
            names.append(c.lower())
            e = seen.setdefault(red, {}).setdefault(c.lower(), [c, 0, 0])
            e[1] += 1
            e[2] = max(e[2], t)
        for i, x in enumerate(names):
            for y in names[i + 1:]:
                together.add(tuple(sorted((x, y))))
    with db_lock, db() as con:
        dismissed = {(r[0], r[1]) for r in con.execute("select a, b from conn_dismiss")} | together
    pairs = {}
    for players in seen.values():
        items = sorted(players.values(), key=lambda e: -e[1])
        for i, a in enumerate(items):
            for b in items[i + 1:]:
                key = tuple(sorted((a[0].lower(), b[0].lower())))
                if key in dismissed:
                    continue
                p = pairs.setdefault(key, {"a": a[0], "b": b[0], "n": 0, "last": 0})
                p["n"] += min(a[1], b[1])
                p["last"] = max(p["last"], a[2], b[2])
    return sorted(pairs.values(), key=lambda p: -p["last"])


def admin_conn_dismiss(f):
    a, _, b = f.partition("|")
    if not a or not b:
        return "⚠ No encontré esos nombres."
    key = tuple(sorted((a.strip().lower(), b.strip().lower())))
    with db_lock, db() as con:
        con.execute("insert or ignore into conn_dismiss(a, b) values(?,?)", key)
    return f"✅ Listo: «{a}» y «{b}» quedan como jugadores distintos."


# ---------------------------------------------------------------------
# Cartas custom de un grupo de amigos: el servidor (Multirole) las carga desde su repositorio aparte
# (cartas-custom) para que se puedan jugar online. No se mezclan con cartas-edopro ni se muestran en esta
# página, y los demás jugadores no las descargan. Se agrega una sola vez, cuando no hay salas abiertas.
MR_CONFIG = os.environ.get("MULTIROLE_CONFIG", "/opt/multirole/config.json")
CUSTOM_REPO = {"name": "custom", "remote": "https://github.com/4RMAss/cartas-custom",
               "path": "./sync/custom/", "webhookPort": 45455}
CUSTOM_STATE = os.path.join(os.path.dirname(SELF_PATH), "custom-servidor.estado")
CUSTOM_LOG = os.path.join(os.path.dirname(SELF_PATH), "custom-servidor.log")
CUSTOM_SH = r"""#!/bin/sh
# Reinicia el Multirole para que cargue las cartas custom; si no arranca bien, vuelve a la configuración de antes.
CFG="$1"; ESTADO="$2"
echo "$(date '+%d/%m %H:%M') Reiniciando el Multirole con las cartas custom..."
R0=$(docker inspect -f '{{.RestartCount}}' multirole 2>/dev/null || echo 0)
INICIO=$(date -u +%Y-%m-%dT%H:%M:%S)
docker restart multirole >/dev/null
sleep 20
i=0
while [ $i -lt 90 ]; do
  R=$(docker inspect -f '{{.RestartCount}}' multirole 2>/dev/null || echo 0)
  RUN=$(docker inspect -f '{{.State.Running}}' multirole 2>/dev/null || echo false)
  if [ "$R" -gt "$((R0 + 1))" ] || [ "$RUN" != "true" ]; then
    echo "No arrancó bien: vuelvo a la configuración de antes."
    docker logs --tail 20 multirole 2>&1
    cat "$CFG.antes-custom" > "$CFG"
    docker restart multirole >/dev/null
    echo "fallo $(date '+%d/%m %H:%M')" > "$ESTADO"
    exit 1
  fi
  if docker logs --since "$INICIO" multirole 2>&1 | grep -qE "Hosting will use|Initialization finished"; then
    echo "Listo: el servidor ya carga las cartas custom."
    exit 0
  fi
  i=$((i + 1))
  sleep 10
done
echo "Sigue arrancando, sin errores."
"""


TAREA_YAMI_KIIRO = "yami-vs-kiiro-por-default-2026-12-30"


def run_tasks():
    """Cambios puntuales pedidos por 4RMAss que el servidor hace una sola vez (quedan anotados en la tabla tareas)."""
    with db_lock, db() as con:
        done = {r[0] for r in con.execute("select clave from tareas")}
    if TAREA_YAMI_KIIRO not in done and time.time() < parse_day("2027-01-08", end=True):
        res = task_yami_kiiro()
        print("Tarea", TAREA_YAMI_KIIRO + ":", res or "todavía no se encontró la llave", flush=True)
        if res:
            with db_lock, db() as con:
                con.execute("insert or replace into tareas(clave, ts, resultado) values(?,?,?)",
                            (TAREA_YAMI_KIIRO, int(time.time()), res))


def task_yami_kiiro():
    """Torneo de doble eliminación en curso: la llave de perdedores Yami vs Kiiro no se jugó y se acababa el plazo.
    Se amplía la fecha de fin del torneo hasta el 8 de enero de 2027 y Kiiro gana esa llave por no presentarse
    (2-0 al mejor de 3). Es un marcador puesto a mano: no suma ni resta puntos del ranking."""
    amap = alias_map()
    want = {pname("Yami", amap).lower(), pname("Kiiro", amap).lower()}
    ends = load_tour_end()
    _p, _c, tours = stats(load_duels())
    exact, loose = [], []
    for t in tours:
        if t["format"] != "doble" or not t.get("admin") or t["id"] in ends or not t.get("de"):
            continue
        for rnd in t["de"]["lb"]:
            for m in rnd:
                if m["a"] in (None, BYE) or m["b"] in (None, BYE):
                    continue
                names = {m["a"].lower(), m["b"].lower()}
                if names == want:
                    exact.append((t, m))
                elif any("yami" in n for n in names) and any("kiiro" in n for n in names):
                    loose.append((t, m))
    found = exact or loose
    if len(found) != 1:
        return None
    t, m = found[0]
    if m["winner"] is not None:
        return f"La llave {m['a']} vs {m['b']} ya tenía ganador ({m['winner']}): no se cambió nada."
    need = t["bo"] // 2 + 1
    kiiro_a = "kiiro" in m["a"].lower() and "yami" not in m["a"].lower()
    wa, wb = (need, 0) if kiiro_a else (0, need)
    with db_lock, db() as con:
        row = con.execute("select data from admin_tours where tid=?", (t["id"],)).fetchone()
        if not row:
            return None
        data = json.loads(row[0])
        old_end = str(data.get("fin") or "")
        if old_end < "2027-01-08":
            data["fin"] = "2027-01-08"
            con.execute("update admin_tours set data=? where tid=?", (json.dumps(data, ensure_ascii=False), t["id"]))
        save_tour_score(con, t["id"], m["a"], m["b"], wa, wb, m.get("meet", 0))
    return (f"«{t['name']}»: fecha de fin {old_end} → {data.get('fin')}; llave de perdedores "
            f"{m['a']} {wa} - {wb} {m['b']} (puesto a mano, no suma al ranking).")


def ensure_custom_repo():
    if os.path.exists(CUSTOM_STATE) or not os.path.isfile(MR_CONFIG):
        return
    with open(MR_CONFIG, encoding="utf-8") as fh:
        cfg = json.load(fh)
    repos = cfg.get("repos")
    if not isinstance(repos, list):
        return
    if any(isinstance(r, dict) and r.get("name") == CUSTOM_REPO["name"] for r in repos):
        open(CUSTOM_STATE, "w").write("ya estaba\n")
        return
    if run_cmd(["systemctl", "is-active", RECON_UNIT])[1].strip() in ("active", "activating"):
        return  # el servidor se está cambiando (reconexión): se intenta en la próxima vuelta
    if lobby_room_count() != 0:
        return  # hay salas abiertas (o no se pudo ver): se intenta en la próxima vuelta
    token = secrets.token_hex(16)
    shutil.copy2(MR_CONFIG, MR_CONFIG + ".antes-custom")
    repos.append(dict(CUSTOM_REPO, webhookToken=token))
    for prov in ("dataProvider", "scriptProvider"):
        obs = (cfg.setdefault(prov, {})).setdefault("observedRepos", [])
        if CUSTOM_REPO["name"] not in obs:
            obs.append(CUSTOM_REPO["name"])
    with open(MR_CONFIG, "w", encoding="utf-8") as fh:  # en el mismo archivo (el Multirole lo tiene montado)
        json.dump(cfg, fh, ensure_ascii=False, indent=2)
        fh.write("\n")
    # Que también se actualicen solas cada 15 minutos, como las cartas de cartas-edopro.
    cron = "/etc/cron.d/multirole"
    line = (f"*/15 * * * * root curl -fsS -X POST http://127.0.0.1:{CUSTOM_REPO['webhookPort']}/{token} "
            ">/dev/null 2>&1\n")
    try:
        if os.path.isfile(cron):
            with open(cron, "a", encoding="utf-8") as fh:
                fh.write(line)
    except OSError as exc:
        print("No se pudo agregar la actualización de las cartas custom:", exc, flush=True)
    open(CUSTOM_STATE, "w").write("hecho " + time.strftime("%d/%m %H:%M") + "\n")
    path = os.path.join(os.path.dirname(SELF_PATH), "agregar-custom.sh")
    open(path, "w").write(CUSTOM_SH)
    cmd = f'sh "{path}" "{MR_CONFIG}" "{CUSTOM_STATE}" >> "{CUSTOM_LOG}" 2>&1'
    code, _out = run_cmd(["systemd-run", "--unit", "anime-custom", "--collect", "--quiet", "/bin/sh", "-c", cmd])
    if code != 0:
        subprocess.Popen(["/bin/sh", "-c", cmd], start_new_session=True,
                         stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print("Cartas custom: agregadas al servidor; reiniciando el Multirole.", flush=True)


def known_chars():
    """Personajes que se pueden elegir en /admin: los que el ranking reconoce y los de la página de decks."""
    with CHAR.lock:
        names = {c for c, _k in CHAR.decks}
    names |= {c["nombre"] for c in load_json(DECKS, {}).get("personajes") or []}
    return sorted(names, key=str.lower)


def admin_set_tier(char, tier):
    tier_of, points, default = tiers_info()
    if char not in known_chars() and char not in (tiers_json().get("personajes") or {}):
        return "⚠ Elige un personaje de la lista."
    if tier not in points:
        return "⚠ Elige un tier de la lista."
    base = (load_json(TIERS, {}).get("personajes") or {}).get(char) or ""
    with db_lock, db() as con:
        if tier == (base or default):
            con.execute("delete from tier_set where char=?", (char,))
        else:
            con.execute("insert or replace into tier_set(char, tier, base, ts) values(?,?,?,?)",
                        (char, tier, base, int(time.time())))
    TIER_SET_V["v"] += 1
    return f"✅ {char} ahora es tier {tier}."


def admin_del_tier(char):
    with db_lock, db() as con:
        con.execute("delete from tier_set where char=?", (char,))
    TIER_SET_V["v"] += 1
    return f"✅ {char} vuelve al tier de la lista general ({tiers_info()[0](char)})."


def admin_add_cards(char, cids, decks=()):
    """Le agrega cartas a un personaje: salen en la lista de su deck, en el .ydk que se descarga y ya no cuentan
    como «cartas ajenas» cuando alguien juega con él."""
    if char not in known_chars():
        return "⚠ Elige un personaje de la lista."
    CARD_INDEX.load()
    done, bad = [], []
    with db_lock, db() as con:
        for raw in cids:
            try:
                cid = int(str(raw).strip())
            except ValueError:
                continue
            name, typ = CARD_INDEX.info.get(cid, (None, None))
            if name is None:
                lab = card_label(cid)
                if lab.startswith("Carta "):
                    bad.append(str(cid))
                    continue
                name = lab
            section = "extra" if typ is not None and typ & EXTRA_TYPES else "main"
            con.execute("insert or replace into char_cards(char, cid, decks, section, name, type, ts) values(?,?,?,?,?,?,?)",
                        (char, cid, json.dumps(list(decks), ensure_ascii=False), section, name, typ, int(time.time())))
            done.append(name)
    char_cards_changed()
    if not done:
        return "⚠ No encontré esa carta." + (f" ({', '.join(bad)})" if bad else "")
    return (f"✅ Agregada{'s' if len(done) > 1 else ''} a {char}: {', '.join(done)}. Ya sale en su lista y en su .ydk, y "
            f"ya no cuenta como carta ajena." + (f" No encontré: {', '.join(bad)}." if bad else ""))


def admin_del_card(char, cid):
    with db_lock, db() as con:
        con.execute("delete from char_cards where char=? and cid=?", (char, cid))
    char_cards_changed()
    return f"✅ Quitada de {char}: {card_label(cid)}."


def admin_chars_html():
    chars = known_chars()
    tier_of, points, default = tiers_info()
    order = sorted(points, key=lambda t: -points[t])
    base = load_json(TIERS, {}).get("personajes") or {}
    ov = tier_overrides()
    cur = {c: tier_of(c) for c in chars}
    opts = "".join(f'<option value="{html.escape(c)}">{html.escape(c)} · {cur[c]}</option>' for c in chars)
    topts = "".join(f'<option value="{t}">{t}</option>' for t in order)
    changed = "".join(
        f'<div class="duel"><b>{html.escape(c)}</b> <span class="muted">· tier {html.escape(t)} '
        f'(en la lista general: {html.escape(b or default)})</span><form method="post" action="/admin" style="display:inline">'
        f'<input type="hidden" name="f" value="{html.escape(c)}"><button class="r" name="a" value="tier_quitar">'
        f'Volver al de la lista general</button></form></div>'
        for c, (t, b) in sorted(ov.items(), key=lambda x: x[0].lower()) if (base.get(c) or "") == b)
    tier_html = (f'<h2 id="tiers">📊 Tier de los personajes</h2><p class="sub">Cambia el tier de un personaje: se aplica al '
                 f'momento en la tier list y en los puntos. Si después se cambia ese personaje en la lista general '
                 f'(tiers.json), vale el de la lista general.</p>'
                 f'<form class="score" method="post" action="/admin"><select name="pj" required>{opts}</select>'
                 f'<select name="tier">{topts}</select><button name="a" value="tier">Guardar tier</button></form>'
                 + (f'<h3>Cambiados desde aquí</h3>{changed}' if changed else ""))
    decks_of = {c["nombre"]: [d["nombre"] for d in c.get("decks") or []]
                for c in load_json(DECKS, {}).get("personajes") or []}
    rows = char_cards_rows()
    added = {}
    for r in rows:
        added.setdefault(r["char"], []).append(r)
    lst = "".join(
        f'<details class="tours"><summary>{html.escape(c)} ({len(rs)})</summary>' + "".join(
            f'<form class="score" method="post" action="/admin"><input type="hidden" name="f" '
            f'value="{html.escape(c + "|" + str(r["cid"]))}"><span>{html.escape(r["name"] or str(r["cid"]))}</span>'
            f'<span class="muted">{r["cid"]} · {"Extra Deck" if r["section"] == "extra" else "Main Deck"}'
            f'{" · " + html.escape(", ".join(json.loads(r["decks"] or "[]"))) if json.loads(r["decks"] or "[]") else ""}</span>'
            f'<button class="r" name="a" value="pj_carta_quitar">Quitar</button></form>' for r in rs) + "</details>"
        for c, rs in sorted(added.items(), key=lambda x: x[0].lower()))
    cpts = "".join(f'<option value="{html.escape(c)}">{html.escape(c)}</option>' for c in chars)
    js = ("<script>(function(){var D=" + json.dumps(decks_of, ensure_ascii=False).replace("</", "<\\/") + ";"
          "var $=function(i){return document.getElementById(i)},sel=$('pc_pj');"
          "function decks(){var l=D[sel.value]||[];$('pc_dk').innerHTML=l.length?'<span class=\"muted\">Va en los decks de la '"
          "+'página:</span> '+l.map(function(n){return '<label class=\"chk\" style=\"display:inline\"><input type=\"checkbox\" '"
          "+'name=\"deck\" checked value=\"'+n.replace(/\"/g,'&quot;')+'\"> '+n.replace(/</g,'&lt;')+'</label>'}).join(' ')"
          ":'<span class=\"muted\">No tiene deck en la página: solo cuenta para reconocerlo en los duelos.</span>'}"
          "sel.onchange=decks;decks();"
          "function buscar(){var q=$('pc_q').value.trim();if(!q)return;$('pc_res').innerHTML='<p class=\"muted\">Buscando…</p>';"
          "fetch('/admin/cartas?q='+encodeURIComponent(q),{credentials:'same-origin'}).then(function(r){return r.json()})"
          ".then(function(j){if(j.error){$('pc_res').innerHTML='<p class=\"errmsg\">'+j.error+'</p>';return}"
          "if(!j.cartas.length){$('pc_res').innerHTML='<p class=\"muted\">No encontré cartas con ese nombre.</p>';return}"
          "$('pc_res').innerHTML=j.cartas.map(function(c){return '<div class=\"score\"><span>'+c.nombre.replace(/</g,'&lt;')+"
          "'</span><span class=\"muted\">'+c.id+' · '+c.tipo+'</span><button type=\"submit\" name=\"cid\" value=\"'+c.id+'\">"
          "➕ Agregar</button></div>'}).join('')}).catch(function(){$('pc_res').innerHTML='<p class=\"errmsg\">No se pudo buscar.</p>'})}"
          "$('pc_b').onclick=buscar;$('pc_q').onkeydown=function(e){if(e.key==='Enter'){e.preventDefault();buscar()}}})()</script>")
    cards_html = (f'<h2 id="cartas_pj">🃏 Cartas de los personajes</h2><p class="sub">Agrégale a un personaje una carta que le '
                  f'falta: sale en la lista de su deck y en el .ydk que se descarga, y ya no cuenta como «carta ajena» cuando '
                  f'alguien juega con él (cuentan todas sus versiones: anime, manga u oficial). También puedes hacerlo desde '
                  f'los duelos con «⚠ Cartas ajenas», con el botón «Agregar estas cartas».</p>'
                  f'<form method="post" action="/admin" class="nt"><input type="hidden" name="a" value="pj_carta">'
                  f'<label>Personaje<select name="pj" id="pc_pj" required>{cpts}</select></label><div id="pc_dk"></div>'
                  f'<label>Carta (nombre o número)<input id="pc_q" maxlength="80" placeholder="Ej.: Super Polymerization">'
                  f'</label><button type="button" id="pc_b">🔎 Buscar</button><div id="pc_res"></div></form>'
                  + (f'<h3>Agregadas desde aquí</h3>{lst}' if lst else "") + js)
    return tier_html + cards_html


ADMIN_TABS_JS = """<script>(function(){var secs=[].slice.call(document.querySelectorAll('.adm-sec')),
tabs=[].slice.call(document.querySelectorAll('.adm-tabs a'));if(!secs.length)return;
function show(id){secs.forEach(function(s){s.hidden=s.id!==id});tabs.forEach(function(a){a.classList.toggle('on',a.getAttribute('href')==='#'+id)});
try{sessionStorage.setItem('__KEY__',id)}catch(e){}}
function pick(){var h=location.hash.slice(1),el=h&&document.getElementById(h),s=el&&(el.classList.contains('adm-sec')?el:el.closest('.adm-sec'));
if(s){show(s.id);if(el!==s)setTimeout(function(){el.scrollIntoView()},0);return true}return false}
tabs.forEach(function(a){a.onclick=function(ev){ev.preventDefault();var id=a.getAttribute('href').slice(1);show(id);history.replaceState(null,'','#'+id);window.scrollTo(0,0)}});
window.addEventListener('hashchange',pick);
if(!pick()){var last=null;try{last=sessionStorage.getItem('__KEY__')}catch(e){}show(last&&document.getElementById(last)?last:secs[0].id)}})()</script>"""


def render_admin(params=None):
    items = []
    all_duels = load_duels()
    _allp, _allc, all_tours = stats(all_duels)
    duels = all_duels[:150]
    now = time.time()
    choosable = [t for t in sorted(all_tours, key=lambda t: -t["start"]) if t["end"] > now - 60 * 86400]
    for d in duels:
        cls = "duel off" if d["annulled"] else "duel"
        fid = html.escape(d["file"])
        n0 = html.escape(" y ".join(d["team0"]) or "?")
        n1 = html.escape(" y ".join(d["team1"]) or "?")
        state = "ANULADO · " if d["annulled"] else ("Mismo jugador en ambos lados (no cuenta) · " if d["self"] else "")
        buttons = (
            f'<button name="a" value="g0">Ganó {n0}</button><button name="a" value="g1">Ganó {n1}</button>'
            f'<button name="a" value="emp">Empate</button>'
            + ('<button name="a" value="res">Restaurar</button>' if d["annulled"] else
               '<button class="r" name="a" value="anu">Anular</button>')
            + ('<button name="a" value="orig">Quitar corrección</button>' if d["corrected"] is not None else "")
        )
        cur = d.get("tour")
        tnote = (f'🏆 {html.escape(cur["name"])}' if cur else "Fuera de torneo") + (" (elegido a mano)" if d.get("tour_manual") else " (automático)")
        if d.get("tour_bad"):
            tnote = "Fuera de torneo (el torneo elegido no tiene anotados a estos jugadores)"
        sides = [frozenset(n.lower() for n in d["team" + str(x)]) for x in (0, 1)]
        opts = [t for t in choosable if sides[0] in t["unit_of"] and sides[1] in t["unit_of"] and t is not cur]
        opts += [cur] if cur else []
        sel = (f'<option value="auto">Automático</option><option value="none"'
               f'{" selected" if d.get("tour_manual") and not cur else ""}>No es de torneo</option>'
               + "".join(f'<option value="{html.escape(t["id"])}"{" selected" if d.get("tour_manual") and cur is t else ""}>'
                         f'{html.escape(t["name"])}</option>' for t in opts))
        tform = (f'<form method="post" action="/admin" class="score"><input type="hidden" name="f" value="{fid}">'
                 f'<span class="muted">Torneo: {tnote}</span><select name="tid">{sel}</select>'
                 f'<button name="a" value="torneo_duelo">Guardar</button></form>')
        if not cur:
            tform = tour_reasons(d, choosable) + tform
        addf = ""
        for side in (0, 1):
            for i, bad in enumerate(d.get("foreign", [[], []])[side]):
                ch = d["chars"][side][i][0] if i < len(d["chars"][side]) else None
                if bad and ch:
                    addf += (f'<form method="post" action="/admin" class="score"><input type="hidden" name="pj" '
                             f'value="{html.escape(ch)}"><input type="hidden" name="cids" value="{",".join(map(str, bad))}">'
                             f'<span class="muted">{html.escape(", ".join(card_label(c) for c in bad[:4]))}'
                             f'{" y más" if len(bad) > 4 else ""}</span><button name="a" value="pj_cartas">'
                             f'➕ Agregar estas cartas a {html.escape(ch)}</button></form>')
        items.append(f'<div class="{cls}"><div class="muted">{state}</div>{duel_line(d)}'
                     f'<form method="post" action="/admin"><input type="hidden" name="f" value="{fid}">{buttons}</form>{addf}{tform}</div>')
    signs = []
    for t in tournaments_info():
        if t["open"] and t["signups"]:
            btns = "".join(f'<form method="post" action="/admin" style="display:inline"><input type="hidden" name="f" '
                           f'value="{html.escape(t["id"] + "|" + n.lower())}"><button class="r" name="a" value="quitar">'
                           f'Quitar {html.escape(n)}</button></form>' for n in t["signups"])
            signs.append(f'<div class="duel"><b>{html.escape(t["name"])}</b> · inscritos: {btns}</div>')
    signs_html = ("<h2>Inscripciones a torneos</h2>" + "".join(signs)) if signs else ""
    msg = ((params or {}).get("msg") or [""])[0]
    msg_html = (f'<p class="{"errmsg" if msg.startswith("⚠") else "okmsg"}">{html.escape(msg)}</p>' if msg else "")
    undo = ((params or {}).get("deshacer") or [""])[0]
    undo_d = next((d for d in all_duels if d["file"] == undo and d["annulled"]), None)
    if undo_d:  # justo después de anular: para volver atrás si fue el duelo equivocado
        msg_html += (f'<div class="duel" id="deshacer"><div class="muted">¿Te equivocaste de duelo?</div>{duel_line(undo_d)}'
                     f'<form method="post" action="/admin"><input type="hidden" name="f" value="{html.escape(undo)}">'
                     f'<button name="a" value="res">↩ Deshacer: restaurar este duelo</button></form></div>')
    annulled = [d for d in all_duels if d["annulled"]]
    ann_html = "".join(
        f'<div class="duel"><div class="muted">ANULADO</div>{duel_line(d)}<form method="post" action="/admin"><input type="hidden" name="f" '
        f'value="{html.escape(d["file"])}"><button name="a" value="res">↩ Restaurar</button></form></div>' for d in annulled)
    ann_html = (f'<h2 id="anulados">Duelos anulados ({len(annulled)})</h2><p class="sub">Si anulaste uno por error, '
                f'tócale «Restaurar» y vuelve a contar como antes.</p>'
                f'<details><summary class="muted">Ver los duelos anulados</summary>{ann_html}</details>') if annulled else ""
    n_ann = len(annulled)
    tabs = [("sec-duelos", "🎮 Duelos"), ("sec-anulados", f"↩ Anulados ({n_ann})"), ("sec-torneos", "🏆 Torneos"),
            ("sec-jugadores", "👥 Jugadores"), ("sec-personajes", "🎭 Personajes"), ("sec-efectos", "✨ Efectos del server"),
            ("sec-herramientas", "🧰 Herramientas")]
    nav = '<nav class="adm-tabs">' + "".join(f'<a href="#{i}">{html.escape(t)}</a>' for i, t in tabs) + "</nav>"
    ann_sec = ann_html.replace('<details><summary class="muted">Ver los duelos anulados</summary>', "").replace("</details>", "") \
        if annulled else '<h2 id="anulados">Duelos anulados</h2><p class="sub">No hay duelos anulados.</p>'
    body = f"""<h1>Administrar resultados</h1>{msg_html}
{nav}
<section class="adm-sec" id="sec-duelos"><h2>Duelos</h2>
<p class="sub">Los 150 más recientes. Los cambios se aplican al momento en el <a href="/">ranking</a>. Los duelos con
<span class="warn">⚠ Cartas ajenas</span> llevaron cartas que no son de su personaje: puedes anularlos. Los que anules quedan
en la pestaña «↩ Anulados», desde donde los puedes restaurar.</p>
{''.join(items) or '<p class="sub">Todavía no hay duelos registrados.</p>'}</section>
<section class="adm-sec" id="sec-anulados">{ann_sec}</section>
<section class="adm-sec" id="sec-torneos">{signs_html}{admin_tournaments_html(all_duels, all_tours, _allp)}{admin_robo_html(all_duels, all_tours)}{admin_names_html(all_tours)}</section>
<section class="adm-sec" id="sec-jugadores">{admin_nicks_html(_allp)}</section>
<section class="adm-sec" id="sec-personajes">{admin_chars_html()}</section>
<section class="adm-sec" id="sec-efectos">{admin_addons_html()}</section>
<section class="adm-sec" id="sec-herramientas"><h2>🧰 Herramientas</h2>
{admin_reconnect_html()}
<p><a class="dl" href="/creador">🎴 Creador de cartas manga</a></p>
<p><a href="/admin/respaldo">⬇ Descargar copia de seguridad de los resultados</a>
<span class="muted">(guárdala en tu PC o en Drive; si algún día se pierde el servidor, con ella se recupera todo)</span></p></section>
{ADMIN_TABS_JS.replace("__KEY__", "admtab")}"""
    return page(body, "Administrar · " + TITLE)


def admin_password():
    try:
        return open(PASSFILE, encoding="utf-8").read().strip()
    except OSError:
        return None


class Handler(BaseHTTPRequestHandler):
    server_version = "Ranking4RMAss/" + VERSION

    def log_message(self, fmt, *args):
        pass

    def send_html(self, text, code=200):
        data = text.encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "text/html; charset=utf-8")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def authorized(self):
        pw = admin_password()
        auth = self.headers.get("Authorization", "")
        if pw and auth.startswith("Basic "):
            try:
                _user, _, given = base64.b64decode(auth[6:]).decode("utf-8").partition(":")
            except Exception:
                return False
            return hmac.compare_digest(given, pw)
        return False

    def ask_auth(self):
        self.send_response(401)
        self.send_header("WWW-Authenticate", 'Basic realm="Ranking 4RMAss", charset="UTF-8"')
        self.send_header("Content-Length", "0")
        self.end_headers()

    def send_replay(self, fn):
        if not replay_exists(fn):
            return self.send_html(page("<p>Esa repetición ya no está guardada.</p>"), 404)
        if replay_locked(fn):
            return self.send_html(page("<p>Esa repetición es de un match que todavía se está jugando.</p>"), 403)
        data = open(os.path.join(REPLAYS, fn), "rb").read()
        self.send_response(200)
        self.send_header("Content-Type", "application/octet-stream")
        self.send_header("Content-Disposition", f'attachment; filename="AnimeServer4RMAss-{fn}"')
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def send_match(self, mid):
        files = match_files(mid) if re.fullmatch(r"\d+", mid or "") else None
        if not files:
            return self.send_html(page("<p>Ese match todavía se está jugando o sus repeticiones ya no están guardadas.</p>"), 404)
        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w", zipfile.ZIP_STORED) as z:
            for i, fn in enumerate(files, 1):
                z.write(os.path.join(REPLAYS, fn), f"AnimeServer4RMAss-match{mid}-duelo{i}.yrpX")
        data = buf.getvalue()
        self.send_response(200)
        self.send_header("Content-Type", "application/zip")
        self.send_header("Content-Disposition", f'attachment; filename="AnimeServer4RMAss-match-{mid}.zip"')
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def send_portrait(self, name, store=None):
        store = store or PORTRAITS
        data = store.data.get(urllib.parse.unquote(name))
        if data is None:
            return self.send_html(page("<p>No existe esta imagen.</p>"), 404)
        self.send_response(200)
        self.send_header("Content-Type", "image/jpeg")
        self.send_header("Cache-Control", "public, max-age=604800")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    EXTERNAL_HOSTS = ("ms.yugipedia.com", "images.ygoprodeck.com")

    def send_external(self, url):
        """Trae una imagen de Yugipedia o YGOPRODeck para que el creador de cartas la pueda usar y exportar."""
        limit = 8 * 1024 * 1024
        try:
            u = urllib.parse.urlparse(url)
            if u.scheme != "https" or u.hostname not in self.EXTERNAL_HOSTS:
                raise ValueError("host")
            req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0 (Anime Server by 4RMAss)"})
            with urllib.request.urlopen(req, timeout=20) as r:
                ctype = r.headers.get("Content-Type", "")
                data = r.read(limit + 1)
            if not ctype.startswith("image/") or len(data) > limit:
                raise ValueError("tipo")
        except Exception:
            return self.send_html(page("<p>No se pudo traer esa imagen.</p>"), 404)
        self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.send_header("Cache-Control", "private, max-age=86400")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def send_deck(self, rest):
        ydk = rest.endswith(".ydk")
        ci, _, di = (rest[:-4] if ydk else rest).partition("/")
        char, d = DECKS_DATA.deck(ci, di)
        if not d:
            return self.send_html("<p>Ese deck no existe.</p>", 404)
        if not ydk:
            return self.send_html(deck_list_html(d))
        data = deck_ydk(d)
        fname = re.sub(r'[\\/:*?"<>|]', "_", d["nombre"]) + ".ydk"
        self.send_response(200)
        self.send_header("Content-Type", "application/octet-stream")
        self.send_header("Content-Disposition", "attachment; filename=\"%s\"; filename*=UTF-8''%s"
                         % (fname.encode("ascii", "replace").decode().replace("?", "_"), urllib.parse.quote(fname)))
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def do_GET(self):
        CHAR.load()
        NERF.load()
        PORTRAITS.load()
        ART.load()
        url = urllib.parse.urlparse(self.path)
        params = urllib.parse.parse_qs(url.query)
        path = url.path
        if path == "/":
            self.send_html(render_public(params))
        elif path == "/jugador":
            self.send_html(render_player(params))
        elif path == "/torneo":
            self.send_html(render_tournament(params))
        elif path.startswith("/replay/"):
            self.send_replay(path[len("/replay/"):])
        elif path == "/vivo":
            self.send_html(live_html())
        elif path.startswith("/match/") and path.endswith(".zip"):
            self.send_match(path[len("/match/"):-len(".zip")])
        elif path.startswith("/arte/") and path.endswith(".jpg"):
            self.send_portrait(path[len("/arte/"):-len(".jpg")], ART)
        elif path.startswith("/img/") and path.endswith(".jpg"):
            self.send_portrait(path[len("/img/"):-len(".jpg")])
        elif path.startswith("/deck/"):
            self.send_deck(path[len("/deck/"):])
        elif path == "/externa":  # imagen de Yugipedia o YGOPRODeck para el creador de cartas (solo admin)
            if not self.authorized():
                return self.ask_auth()
            self.send_external((params.get("u") or [""])[0])
        elif path == "/decks":
            self.send_html(decks_list_html())
        elif path == "/admin":
            if not self.authorized():
                return self.ask_auth()
            self.send_html(render_admin(params))
        elif path == "/creador":  # solo el admin (la misma clave que /admin)
            if not self.authorized():
                return self.ask_auth()
            try:
                self.send_html(open(CREADOR, encoding="utf-8").read())
            except OSError:
                self.send_html(page("<p>El creador de cartas todavía no se ha descargado del repositorio. "
                                    "Prueba en unos minutos.</p>"), 503)
        elif path == "/admin/cartas":  # buscador de cartas para agregarlas a un personaje
            if not self.authorized():
                return self.ask_auth()
            if not CARD_INDEX.ready():
                if URL_BASE:
                    threading.Thread(target=update_card_dbs, kwargs={"force": True}, daemon=True).start()
                res = {"error": "Todavía estoy bajando la base de cartas. Prueba de nuevo en un minuto."}
            else:
                res = {"cartas": CARD_INDEX.search((params.get("q") or [""])[0])}
            data = json.dumps(res, ensure_ascii=False).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(data)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(data)
        elif path == "/admin/respaldo":
            if not self.authorized():
                return self.ask_auth()
            self.send_backup()
        else:
            self.send_html(page("<p>No existe esta página.</p>"), 404)

    def send_backup(self):
        tmp = DB + ".respaldo"
        with db_lock:
            src, dst = sqlite3.connect(DB), sqlite3.connect(tmp)
            src.backup(dst)
            dst.close()
            src.close()
        data = open(tmp, "rb").read()
        os.remove(tmp)
        stamp = datetime.now(TZ).strftime("%Y%m%d-%H%M")
        self.send_response(200)
        self.send_header("Content-Type", "application/octet-stream")
        self.send_header("Content-Disposition", f'attachment; filename="ranking-respaldo-{stamp}.db"')
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)

    def redirect(self, where):
        self.send_response(303)
        self.send_header("Location", where)
        self.send_header("Content-Length", "0")
        self.end_headers()

    def do_signup(self):
        length = int(self.headers.get("Content-Length", "0") or 0)
        form = urllib.parse.parse_qs(self.rfile.read(min(length, 4000)).decode("utf-8"))
        tid = (form.get("id") or [""])[0]
        name = re.sub(r"\s+", " ", (form.get("nombre") or [""])[0]).strip()[:30]
        t = next((x for x in tournaments_info() if x["id"] == tid), None)
        if not t or not t["open"] or time.time() >= t["start"] or not name:
            return self.redirect(f"/torneo{q(id=tid)}")
        name = canon(name, alias_map())
        with db_lock, db() as con:
            n = con.execute("select count(*) from signups where tid=?", (tid,)).fetchone()[0]
            if n < 64:
                con.execute("insert or ignore into signups values (?,?,?,?)", (tid, name.lower(), name, int(time.time())))
        self.redirect(f"/torneo{q(id=tid, ok=1)}")

    def do_POST(self):
        if urllib.parse.urlparse(self.path).path == "/inscribir":
            return self.do_signup()
        if urllib.parse.urlparse(self.path).path != "/admin":
            return self.send_html(page("<p>No existe esta página.</p>"), 404)
        if not self.authorized():
            return self.ask_auth()
        length = int(self.headers.get("Content-Length", "0") or 0)
        form = urllib.parse.parse_qs(self.rfile.read(min(length, 200000)).decode("utf-8"))
        f = (form.get("f") or [""])[0]
        a = (form.get("a") or [""])[0]
        msg, anchor = "", ""
        if a == "vista_previa":
            data = json.dumps(admin_preview((form.get("datos") or [""])[0]), ensure_ascii=False).encode("utf-8")
            self.send_response(200)
            self.send_header("Content-Type", "application/json; charset=utf-8")
            self.send_header("Content-Length", str(len(data)))
            self.send_header("Cache-Control", "no-store")
            self.end_headers()
            self.wfile.write(data)
            return
        if a == "crear_torneo":
            msg, anchor = admin_create_tournament((form.get("datos") or [""])[0]), "#torneos"
        elif a == "borrar_torneo" and f:
            with db_lock, db() as con:
                con.execute("delete from admin_tours where tid=?", (f,))
                con.execute("delete from tour_scores where tid=?", (f,))
            with db_lock, db() as con:
                con.execute("delete from tour_duels where tid=?", (f,))
                con.execute("delete from tour_end where tid=?", (f,))
            msg, anchor = "✅ Torneo borrado.", "#torneos"
        elif a in ("marcador", "quitar_marcador") and f.count("|") == 2:
            msg, anchor = admin_set_score(f, form, a == "quitar_marcador"), "#torneos"
        elif a == "tour_chars" and f:
            msg, anchor = admin_tour_chars(f, form), "#torneos"
        elif a == "tour_add" and f:
            msg, anchor = admin_tour_add(f, form), "#torneos"
        elif a == "tour_fin" and f:
            msg, anchor = admin_tour_finish(f, form), "#finalizar"
        elif a == "tour_reabrir" and f:
            with db_lock, db() as con:
                con.execute("delete from tour_end where tid=?", (f,))
            msg, anchor = "✅ El torneo vuelve a estar abierto hasta su fecha de fin.", "#finalizar"
        elif a == "nick_add":
            msg, anchor = admin_add_nick((form.get("main") or [""])[0], (form.get("nick") or [""])[0]), "#nicks"
        elif a == "nick_show":
            msg, anchor = admin_set_shown((form.get("main") or [""])[0], (form.get("name") or [""])[0]), "#nicks"
        elif a == "nick_del" and f:
            with db_lock, db() as con:
                con.execute("delete from nicks where lower(nick)=?", (f.strip().lower(),))
            load_nicks()
            msg, anchor = f"✅ «{f}» ya no cuenta como otro jugador.", "#nicks"
        elif a == "reglas" and f:
            msg, anchor = admin_tour_rules(f, (form.get("reglas") or [""])[0]), "#torneos"
        elif a == "puestos" and f:
            msg, anchor = admin_tour_manual_places(f, (form.get("puestos") or [""])[0]), "#torneos"
        elif a == "robo":
            msg, anchor = admin_add_steal(form), "#robos"
        elif a == "robo_quitar" and f:
            msg, anchor = admin_del_steal(f), "#robos"
        elif a == "renombrar" and f:
            msg, anchor = admin_rename_tour(f, (form.get("nombre") or [""])[0]), "#nombres"
        elif a == "numerar" and f:
            msg, anchor = admin_number_editions(f), "#nombres"
        elif a == "tour_formato" and f:
            msg, anchor = admin_tour_format(f, (form.get("v") or [""])[0]), "#torneos"
        elif a == "gf_desempate" and f:
            msg, anchor = admin_double_option(f, (form.get("v") or ["0"])[0] == "1"), "#torneos"
        elif a in ("lb_orden", "lb_orden_auto") and f:
            msg, anchor = admin_lb_order(f, form, a == "lb_orden_auto"), "#torneos"
        elif a == "tier":
            msg, anchor = admin_set_tier((form.get("pj") or [""])[0], (form.get("tier") or [""])[0]), "#tiers"
        elif a == "tier_quitar" and f:
            msg, anchor = admin_del_tier(f), "#tiers"
        elif a == "pj_carta":
            msg, anchor = admin_add_cards((form.get("pj") or [""])[0], form.get("cid") or [],
                                          [x for x in form.get("deck") or [] if x]), "#cartas_pj"
        elif a == "pj_cartas":
            msg, anchor = admin_add_cards((form.get("pj") or [""])[0], (form.get("cids") or [""])[0].split(",")), "#cartas_pj"
        elif a == "pj_carta_quitar" and "|" in f:
            ch_, _, cid_ = f.rpartition("|")
            msg, anchor = (admin_del_card(ch_, int(cid_)) if cid_.isdigit() else "⚠ No encontré esa carta."), "#cartas_pj"
        elif a == "conn_no" and f:
            msg, anchor = admin_conn_dismiss(f), "#nicks"
        elif a in ("recon_on", "recon_off"):
            msg, anchor = admin_reconnect(a == "recon_on", form), "#reconexion"
        elif a in ("compl_on", "compl_off") and f:
            msg, anchor = admin_addon(f, a == "compl_on"), "#efectos"
        elif a == "torneo_duelo" and f:
            tid = (form.get("tid") or ["auto"])[0]
            with db_lock, db() as con:
                if tid == "auto":
                    con.execute("delete from tour_duels where file=?", (f,))
                else:
                    con.execute("insert or replace into tour_duels(file, tid) values(?,?)", (f, "" if tid == "none" else tid))
            msg = ("✅ Ese duelo vuelve a contar de forma automática." if tid == "auto" else
                   "✅ Ese duelo ya no cuenta para ningún torneo." if tid == "none" else "✅ Duelo asignado al torneo.")
        sql = {
            "g0": "update duels set corrected=0 where file=?",
            "g1": "update duels set corrected=1 where file=?",
            "emp": "update duels set corrected=2 where file=?",
            "orig": "update duels set corrected=null where file=?",
            "anu": "update duels set annulled=1 where file=?",
            "res": "update duels set annulled=-1 where file=?",
        }.get(a)
        if a == "quitar" and "|" in f:
            tid, key = f.split("|", 1)
            with db_lock, db() as con:
                con.execute("delete from signups where tid=? and key=?", (tid, key))
        elif sql and f:
            with db_lock, db() as con:
                con.execute(sql, (f,))
        extra = {}
        if a == "anu" and f:
            msg, anchor, extra = "✅ Duelo anulado.", "#deshacer", {"deshacer": f}
        elif a == "res" and f:
            msg, anchor = "✅ Duelo restaurado: vuelve a contar como antes.", "#anulados"
        self.send_response(303)
        q = dict({"msg": msg} if msg else {}, **extra)
        self.send_header("Location", "/admin" + ("?" + urllib.parse.urlencode(q) if q else "") + anchor)
        self.send_header("Content-Length", "0")
        self.end_headers()


def restore_previous(exc):
    """Si la versión recién descargada falla al arrancar, se vuelve a la anterior."""
    prev = SELF_PATH + ".anterior"
    if os.path.exists(UPDATE_MARK) and os.path.exists(prev):
        print("La versión nueva falló al arrancar; se vuelve a la anterior:", exc, flush=True)
        open(REJECTED, "w").write(hashlib.sha256(open(SELF_PATH, "rb").read()).hexdigest())
        os.replace(prev, SELF_PATH)
        os.remove(UPDATE_MARK)
        sys.exit(1)  # systemd lo vuelve a arrancar con la versión anterior
    raise exc


def main():
    try:
        init_db()
        CARD_INDEX.load()
        write_addons_off()
        load_nicks()
        CHAR.load()
        NERF.load()
        duels = load_duels()
        stats(duels)  # comprueba que todo funciona antes de abrir la página
        render_public({})
        server = ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    except Exception as exc:
        restore_previous(exc)
    if os.path.exists(UPDATE_MARK):
        os.remove(UPDATE_MARK)
    threading.Thread(target=scanner, daemon=True).start()
    threading.Thread(target=updater, daemon=True).start()
    threading.Thread(target=lobby_watcher, daemon=True).start()
    print(f"Ranking de {TITLE} v{VERSION} escuchando en el puerto {PORT}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()

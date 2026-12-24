#!/usr/bin/env python3
"""Prueba de la reconexión de Multirole (Anime Server by 4RMAss).

Simula jugadores de EDOPro contra un Multirole ya encendido y comprueba que:
  1. Si un jugador se cae, el duelo no termina; puede volver con su mismo nombre y su
     mismo deck (con otro deck no lo deja), se le pone al día y el duelo sigue.
  2. Si no vuelve a tiempo, pierde por desconexión, y su tiempo de turno queda en pausa
     mientras se le espera (no pierde antes por tiempo).
  3. Si entra con su nombre y su deck mientras su conexión vieja sigue abierta, toma su
     puesto y la conexión vieja se cierra.
  4. En un match, si se cae mientras se arma el side, puede volver y el match sigue.
  5. Un espectador con otro nombre sigue entrando como espectador.
  6. Se guardan las repeticiones (el ranking las lee).

Uso: prueba_reconexion.py --puerto 7911 --repeticiones /ruta/replays --espera 30
"""
import argparse
import json
import ctypes
import os
import queue
import socket
import struct
import sys
import threading
import time

# --- Protocolo ------------------------------------------------------------------------
HANDSHAKE = 4043399681
VERSION = (41, 0, 11, 0)  # cliente 41.0, motor 11.0 (YGOPro/Config.hpp de Multirole)

CTOS_RESPONSE, CTOS_UPDATE_DECK, CTOS_RPS, CTOS_TURN = 0x01, 0x02, 0x03, 0x04
CTOS_PLAYER_INFO, CTOS_CREATE_GAME, CTOS_JOIN_GAME = 0x10, 0x11, 0x12
CTOS_SURRENDER, CTOS_READY, CTOS_NOT_READY, CTOS_START = 0x14, 0x22, 0x23, 0x25
CTOS_CHAT = 0x16

STOC_GAME_MSG, STOC_ERROR, STOC_CHOOSE_RPS, STOC_CHOOSE_ORDER = 0x01, 0x02, 0x03, 0x04
STOC_CHANGE_SIDE, STOC_WAITING_SIDE = 0x07, 0x08
STOC_CREATE_GAME, STOC_JOIN_GAME, STOC_TYPE_CHANGE = 0x11, 0x12, 0x13
STOC_DUEL_START, STOC_DUEL_END, STOC_TIME_LIMIT = 0x15, 0x16, 0x18
STOC_PLAYER_ENTER, STOC_PLAYER_CHANGE = 0x20, 0x21
STOC_CATCHUP, STOC_CHAT = 0xF0, 0xF3

MSG_WAITING, MSG_START, MSG_WIN = 3, 4, 5
MSG_SELECT_BATTLECMD, MSG_SELECT_IDLECMD, MSG_SELECT_CHAIN = 10, 11, 16
REQUESTS = {10, 11, 12, 13, 14, 15, 16, 18, 19, 20, 21, 22, 23, 24, 25, 26,
            132, 140, 141, 142, 143, 144}
WIN_SURRENDERED, WIN_TIMED_OUT, WIN_CONNECTION_LOST = 0, 3, 4
PCHANGE_READY, PCHANGE_NOT_READY = 0x9, 0xA

MR5 = 0x800 | 0x2000 | 0x4000 | 0x8000 | 0x20000
DECK_A = [15025844] * 40  # Mystical Elf
DECK_B = [91152256] * 40  # Celtic Guardian


class ClientVersion(ctypes.Structure):
    _fields_ = [("cmaj", ctypes.c_uint8), ("cmin", ctypes.c_uint8),
                ("kmaj", ctypes.c_uint8), ("kmin", ctypes.c_uint8)]


class Boundary(ctypes.Structure):
    _fields_ = [("min", ctypes.c_uint16), ("max", ctypes.c_uint16)]


class DeckLimits(ctypes.Structure):
    _fields_ = [("main", Boundary), ("extra", Boundary), ("side", Boundary)]


class HostInfo(ctypes.Structure):
    _fields_ = [("banlistHash", ctypes.c_uint32), ("allowed", ctypes.c_uint8),
                ("mode", ctypes.c_uint8), ("duelRule", ctypes.c_uint8),
                ("dontCheckDeckContent", ctypes.c_uint8), ("dontShuffleDeck", ctypes.c_uint8),
                ("startingLP", ctypes.c_uint32), ("startingDrawCount", ctypes.c_uint8),
                ("drawCountPerTurn", ctypes.c_uint8), ("timeLimitInSeconds", ctypes.c_uint16),
                ("duelFlagsHigh", ctypes.c_uint32), ("handshake", ctypes.c_uint32),
                ("version", ClientVersion), ("t0Count", ctypes.c_int32),
                ("t1Count", ctypes.c_int32), ("bestOf", ctypes.c_int32),
                ("duelFlagsLow", ctypes.c_uint32), ("forb", ctypes.c_int32),
                ("extraRules", ctypes.c_uint16), ("limits", DeckLimits)]


class CreateGame(ctypes.Structure):
    _fields_ = [("hostInfo", HostInfo), ("name", ctypes.c_uint16 * 20),
                ("pass_", ctypes.c_uint16 * 20), ("notes", ctypes.c_char * 200)]


class JoinGame(ctypes.Structure):
    _fields_ = [("version2", ctypes.c_uint16), ("id", ctypes.c_uint32),
                ("pass_", ctypes.c_uint16 * 20), ("version", ClientVersion)]


def utf16_array(text, n=20):
    arr = (ctypes.c_uint16 * n)()
    data = text.encode("utf-16-le")
    vals = struct.unpack("<%dH" % (len(data) // 2), data)[: n - 1]
    for i, v in enumerate(vals):
        arr[i] = v
    return arr


def read_utf16(buf):
    out = []
    for i in range(0, len(buf) - 1, 2):
        v = buf[i] | (buf[i + 1] << 8)
        if v == 0:
            break
        out.append(v)
    return struct.pack("<%dH" % len(out), *out).decode("utf-16-le", "replace")


class Falla(Exception):
    pass


def check(cond, texto):
    if not cond:
        raise Falla(texto)
    print("   ✓ " + texto, flush=True)


class Player:
    """Un jugador de EDOPro simulado."""

    def __init__(self, name, port, ip=None):
        """ip: desde qué dirección se conecta (127.0.0.x), para simular otra conexión."""
        self.name = name
        self.sock = socket.create_connection(("127.0.0.1", port), timeout=10,
                                             source_address=(ip, 0) if ip else None)
        self.sock.settimeout(None)
        self.q = queue.Queue()
        self.closed = threading.Event()
        self.log = []
        self.catching = False
        self.lock = threading.Lock()
        threading.Thread(target=self._reader, daemon=True).start()
        self.send(CTOS_PLAYER_INFO, bytes(utf16_array(name)))

    def _reader(self):
        buf = b""
        try:
            while True:
                data = self.sock.recv(65536)
                if not data:
                    break
                buf += data
                while len(buf) >= 2:
                    (ln,) = struct.unpack("<H", buf[:2])
                    if len(buf) < 2 + ln:
                        break
                    body = buf[2:2 + ln]
                    buf = buf[2 + ln:]
                    if not self._auto(body[0], body[1:]):
                        self.q.put((body[0], body[1:]))
        except OSError:
            pass
        self.closed.set()

    def send(self, t, payload=b""):
        with self.lock:
            self.sock.sendall(struct.pack("<HB", len(payload) + 1, t) + payload)

    def drop(self):
        """Corte brusco de la conexión (como cuando se va la señal)."""
        try:
            self.sock.setsockopt(socket.SOL_SOCKET, socket.SO_LINGER, struct.pack("ii", 1, 0))
        except OSError:
            pass
        # En Linux, close() no corta la conexión mientras el hilo lector sigue en recv():
        # shutdown() sí la corta y despierta al lector.
        try:
            self.sock.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass
        self.closed.wait(5)
        self.sock.close()

    def next(self, timeout=20):
        t, p = self.q.get(timeout=timeout)
        self.log.append((t, p))
        return t, p

    def _auto(self, t, p):
        """Como EDOPro: la pregunta «¿encadenar algo?» sin cartas para encadenar se
        responde sola, al momento (no durante la puesta al día, que solo muestra el duelo)."""
        if t == STOC_CATCHUP and p:
            self.catching = p[0] == 1
        if (t == STOC_GAME_MSG and len(p) >= 16 and p[0] == MSG_SELECT_CHAIN
                and not self.catching and struct.unpack("<I", p[12:16])[0] == 0):
            self.respond(-1)
            return True
        return False

    def wait(self, pred, timeout=30, what="mensaje"):
        end = time.time() + timeout
        while True:
            left = end - time.time()
            if left <= 0:
                raise Falla(f"{self.name}: no llegó {what}")
            try:
                t, p = self.next(left)
            except queue.Empty:
                raise Falla(f"{self.name}: no llegó {what}")
            if pred(t, p):
                return t, p

    def wait_type(self, t0, timeout=30):
        return self.wait(lambda t, p: t == t0, timeout, f"el mensaje 0x{t0:02X}")

    def wait_game(self, kinds, timeout=30):
        return self.wait(lambda t, p: t == STOC_GAME_MSG and p and p[0] in kinds, timeout,
                         f"el mensaje de duelo {sorted(kinds)}")

    def wait_chat(self, part, timeout=30):
        t, p = self.wait(lambda t, p: t == STOC_CHAT and part in read_utf16(p[42:]), timeout,
                         f"el aviso «{part}»")
        return read_utf16(p[42:])

    def deck(self, cards, ready=True):
        payload = struct.pack("<II", len(cards), 0) + struct.pack("<%dI" % len(cards), *cards)
        self.send(CTOS_UPDATE_DECK, payload)
        if ready:
            self.send(CTOS_READY)

    def chat(self, text):
        self.send(CTOS_CHAT, text.encode("utf-16-le") + b"\0\0")

    def respond(self, value):
        self.send(CTOS_RESPONSE, struct.pack("<i", value))

    def join(self, room_id):
        jg = JoinGame()
        jg.id = room_id
        jg.version = ClientVersion(*VERSION)
        self.send(CTOS_JOIN_GAME, bytes(jg))


def host_info(time_limit=0, best_of=1):
    hi = HostInfo()
    hi.allowed = 4
    hi.dontCheckDeckContent = 1
    hi.startingLP = 8000
    hi.startingDrawCount = 5
    hi.drawCountPerTurn = 1
    hi.timeLimitInSeconds = time_limit
    hi.handshake = HANDSHAKE
    hi.version = ClientVersion(*VERSION)
    hi.t0Count = 1
    hi.t1Count = 1
    hi.bestOf = best_of
    hi.duelFlagsLow = MR5
    hi.limits = DeckLimits(Boundary(40, 60), Boundary(0, 15), Boundary(0, 15))
    return hi


def nueva_sala(port, na, nb, time_limit=0, best_of=1):
    """Crea una sala, entran los dos, eligen deck, empiezan y juegan piedra-papel-tijera.
    Devuelve (id, a, b, primero, segundo) cuando el primero recibe su primera pregunta."""
    a = Player(na, port)
    cg = CreateGame()
    cg.hostInfo = host_info(time_limit, best_of)
    cg.name = utf16_array("Prueba reconexion")
    a.send(CTOS_CREATE_GAME, bytes(cg))
    _, p = a.wait_type(STOC_CREATE_GAME)
    (room_id,) = struct.unpack("<I", p[:4])
    b = Player(nb, port)
    b.join(room_id)
    b.wait_type(STOC_TYPE_CHANGE)
    a.deck(DECK_A)
    b.deck(DECK_B)
    a.wait(lambda t, p: t == STOC_PLAYER_CHANGE and p[0] == ((1 << 4) | PCHANGE_READY), 30,
           "que el rival esté listo")
    time.sleep(0.5)
    a.send(CTOS_START)
    jugar_inicio(a, b)
    first, second = quien_empieza(a, b)
    return room_id, a, b, first, second


def jugar_inicio(a, b):
    a.wait_type(STOC_CHOOSE_RPS)
    b.wait_type(STOC_CHOOSE_RPS)
    a.send(CTOS_RPS, bytes([1]))
    b.send(CTOS_RPS, bytes([2]))


def quien_empieza(a, b, timeout=60):
    """Atiende la elección de turno y devuelve (primero, segundo) según quién recibe la
    primera pregunta del duelo (MSG_SELECT_IDLECMD)."""
    end = time.time() + timeout
    while time.time() < end:
        for pl in (a, b):
            try:
                t, p = pl.next(0.2)
            except queue.Empty:
                continue
            if t == STOC_CHOOSE_ORDER:
                pl.send(CTOS_TURN, bytes([1]))
            elif t == STOC_GAME_MSG and p[0] == MSG_SELECT_IDLECMD:
                return (pl, b if pl is a else a)
            elif t == STOC_GAME_MSG and p[0] in REQUESTS:
                raise Falla(f"pregunta inesperada {p[0]} para {pl.name}")
    raise Falla("el duelo no empezó")


def pasar_turno(pl):
    """Responde las preguntas hasta pasar el turno (ir a la End Phase)."""
    pl.respond(7)


def esperar_pregunta(pl, timeout=30):
    _, p = pl.wait(lambda t, p: t == STOC_GAME_MSG and p[0] in REQUESTS, timeout,
                   "una pregunta del duelo")
    return p[0]


def volver(name, port, room_id, deck_ok, deck_malo=None, ip=None):
    """Un jugador vuelve a la sala con su nombre. Si se da deck_malo, primero intenta con él."""
    pl = Player(name, port, ip)
    pl.join(room_id)
    pl.wait_type(STOC_JOIN_GAME)
    _, p = pl.wait_type(STOC_TYPE_CHANGE)
    pos = p[0] & 0xF
    check(pos in (0, 1), f"{name} vuelve a ver la sala en su puesto ({pos})")
    pl.wait(lambda t, p: t == STOC_PLAYER_CHANGE and p[0] == ((pos << 4) | PCHANGE_NOT_READY), 10,
            "su puesto sin estar listo")
    pl.wait_chat("elige el mismo deck")
    check(True, f"{name} recibe el aviso de elegir su mismo deck")
    if deck_malo is not None:
        pl.deck(deck_malo)
        pl.wait(lambda t, p: t == STOC_PLAYER_CHANGE and p[0] == ((pos << 4) | PCHANGE_READY), 10,
                "su puesto marcado como listo")
        pl.wait_chat("no es el mismo")
        check(True, f"con otro deck no lo deja volver ({name})")
        pl.send(CTOS_NOT_READY)
        pl.wait(lambda t, p: t == STOC_PLAYER_CHANGE and p[0] == ((pos << 4) | PCHANGE_NOT_READY), 10,
                "el botón «Listo» otra vez")
        check(True, f"al pulsar «No listo» puede volver a elegir deck ({name})")
    pl.deck(deck_ok)
    return pl


def ponerse_al_dia(pl):
    """Comprueba que se le pone al día: DUEL_START, CATCHUP(1), mensajes, CATCHUP(0)."""
    pl.wait_type(STOC_DUEL_START)
    pl.wait(lambda t, p: t == STOC_CATCHUP and p[0] == 1, 10, "el inicio de la puesta al día")
    n = 0
    preguntas = 0
    vio_start = False
    while True:
        t, p = pl.next(10)
        if t == STOC_CATCHUP and p[0] == 0:
            break
        if t == STOC_GAME_MSG:
            n += 1
            if p[0] == MSG_START:
                vio_start = True
            if p[0] in REQUESTS:
                preguntas += 1
    check(vio_start and n > 5, f"{pl.name} recibe el duelo desde el principio ({n} mensajes)")
    check(preguntas == 0, f"no se le repiten las preguntas ya respondidas ({pl.name})")


def contar_repeticiones(carpeta):
    try:
        return len([f for f in os.listdir(carpeta) if f.endswith(".yrpX")])
    except OSError:
        return -1


def prueba_1(port, carpeta):
    print("\n1) Se cae el rival, vuelve con su deck (antes prueba otro) y el duelo sigue", flush=True)
    antes = contar_repeticiones(carpeta)
    room_id, a, b, f, o = nueva_sala(port, "Ana", "Beto")
    deck_o = DECK_A if o is a else DECK_B
    deck_malo = DECK_B if o is a else DECK_A
    o.drop()
    f.wait_chat("se desconectó")
    check(True, f"{f.name} recibe el aviso de que «{o.name}» se desconectó")
    pasar_turno(f)
    f.wait_game({MSG_WAITING})
    check(True, f"el duelo sigue: {f.name} pasa turno y espera a «{o.name}»")
    # Un espectador con otro nombre entra como espectador.
    esp = Player("Mirón", port)
    esp.join(room_id)
    _, p = esp.wait_type(STOC_TYPE_CHANGE)
    check((p[0] & 0xF) >= 2, "un espectador con otro nombre entra como espectador")
    esp.wait(lambda t, p: t == STOC_CATCHUP and p[0] == 0, 10, "la puesta al día del espectador")
    o2 = volver(o.name, port, room_id, deck_o, deck_malo)
    ponerse_al_dia(o2)
    req = esperar_pregunta(o2, 10)
    check(req == MSG_SELECT_IDLECMD, f"a «{o2.name}» le toca jugar su turno (pregunta {req})")
    f.wait_chat("volvió al duelo")
    check(True, f"{f.name} recibe el aviso de que «{o2.name}» volvió")
    pasar_turno(o2)
    req = esperar_pregunta(f)
    check(req == MSG_SELECT_IDLECMD, f"el duelo sigue normal: vuelve a jugar {f.name} (pregunta {req})")
    f.send(CTOS_SURRENDER)
    _, p = o2.wait_game({MSG_WIN})
    check(p[2] == WIN_SURRENDERED, "el duelo termina normal (rendición)")
    time.sleep(2)
    despues = contar_repeticiones(carpeta)
    if antes >= 0:
        check(despues > antes, f"se guardó la repetición ({despues} en total)")
    for pl in (f, o2, esp):
        pl.drop()


def prueba_2(port, espera):
    print("\n2) Se cae el que tiene que jugar y no vuelve: su tiempo de turno no corre y pierde"
          " por desconexión al acabar la espera", flush=True)
    limite = 10  # segundos de turno; menos que la espera, para ver que se pausa
    room_id, a, b, f, o = nueva_sala(port, "Carla", "Dani", time_limit=limite)
    inicio = time.time()
    f.drop()
    o.wait_chat("se desconectó")
    _, p = o.wait_game({MSG_WIN}, timeout=espera + 30)
    pasado = time.time() - inicio
    check(p[2] == WIN_CONNECTION_LOST, "pierde por desconexión (no por tiempo de turno)")
    check(pasado >= espera - 2, f"se le esperó el tiempo completo ({pasado:.0f} s de {espera} s)")
    o.wait_type(STOC_DUEL_END)
    o.drop()


def prueba_3(port):
    print("\n3) Entra con su nombre y su deck mientras su conexión vieja sigue abierta", flush=True)
    room_id, a, b, f, o = nueva_sala(port, "Eli", "Fede")
    deck_f = DECK_A if f is a else DECK_B
    f2 = volver(f.name, port, room_id, deck_f)
    ponerse_al_dia(f2)
    req = esperar_pregunta(f2, 10)
    check(req == MSG_SELECT_IDLECMD, f"«{f2.name}» sigue con su turno en la conexión nueva (pregunta {req})")
    check(f.closed.wait(15), "la conexión vieja se cierra")
    pasar_turno(f2)
    req = esperar_pregunta(o)
    check(req == MSG_SELECT_IDLECMD, f"el duelo sigue: le toca a {o.name} (pregunta {req})")
    o.send(CTOS_SURRENDER)
    f2.wait_game({MSG_WIN})
    f2.drop()
    o.drop()


def prueba_4(port):
    print("\n4) Match: se cae mientras se arma el side, vuelve y empieza el segundo duelo", flush=True)
    room_id, a, b, f, o = nueva_sala(port, "Gabi", "Hugo", best_of=3)
    deck_o = DECK_A if o is a else DECK_B
    deck_f = DECK_A if f is a else DECK_B
    f.send(CTOS_SURRENDER)
    f.wait_type(STOC_CHANGE_SIDE)
    o.wait_type(STOC_CHANGE_SIDE)
    o.drop()
    f.wait_chat("se desconectó")
    f.deck(deck_f, ready=False)  # arma el side (sin cambios)
    f.wait_type(STOC_DUEL_START)
    o2 = volver(o.name, port, room_id, deck_o)
    o2.wait_type(STOC_DUEL_START)
    o2.wait_type(STOC_CHANGE_SIDE)
    check(True, f"«{o2.name}» vuelve y se le pide armar su side")
    o2.deck(deck_o, ready=False)
    o2.wait_type(STOC_DUEL_START)
    primero, _ = quien_empieza(f, o2)
    check(True, f"empieza el segundo duelo del match (empieza {primero.name})")
    primero.send(CTOS_SURRENDER)
    time.sleep(1)
    for pl in (f, o2):
        pl.drop()


def prueba_5(port):
    print("\n5) Vuelve desde otra conexión (datos móviles): el rival confirma con «si»", flush=True)
    room_id, a, b, f, o = nueva_sala(port, "Ivo", "Juan")
    deck_o = DECK_A if o is a else DECK_B
    o.drop()
    f.wait_chat("se desconectó")
    o2 = volver(o.name, port, room_id, deck_o, ip="127.0.0.2")
    o2.wait_chat("tu rival tiene que confirmar")
    check(True, f"a «{o2.name}» le avisan que su rival tiene que confirmar")
    f.wait_chat("quiere volver al duelo desde otra conexión")
    check(True, f"a {f.name} le preguntan si es «{o2.name}»")
    f.chat("si")
    ponerse_al_dia(o2)
    f.wait_chat("volvió al duelo")
    check(True, f"con «si» del rival, «{o2.name}» vuelve al duelo")
    f.send(CTOS_SURRENDER)
    o2.wait_game({MSG_WIN})
    f.drop()
    o2.drop()
    return o.name


def prueba_6(port, confirmar):
    print("\n6) Vuelve desde otra conexión: el rival dice «no»; después nadie responde y vuelve solo",
          flush=True)
    room_id, a, b, f, o = nueva_sala(port, "Kai", "Leo")
    deck_o = DECK_A if o is a else DECK_B
    o.drop()
    f.wait_chat("se desconectó")
    o2 = volver(o.name, port, room_id, deck_o, ip="127.0.0.3")
    f.wait_chat("quiere volver al duelo desde otra conexión")
    f.chat("no")
    o2.wait_chat("dijo que no eres tú")
    check(o2.closed.wait(10), "con «no» del rival, no lo deja entrar (se le cierra la conexión)")
    f.wait_chat("No se dejó entrar")
    check(True, f"a {f.name} le avisan que no se le dejó entrar")
    o3 = volver(o.name, port, room_id, deck_o, ip="127.0.0.4")
    f.wait_chat("quiere volver al duelo desde otra conexión")
    inicio = time.time()
    ponerse_al_dia(o3)
    pasado = time.time() - inicio
    check(pasado >= confirmar - 2, f"si nadie responde, vuelve solo ({pasado:.0f} s de {confirmar} s)")
    f.wait_chat("volvió al duelo")
    f.send(CTOS_SURRENDER)
    o3.wait_game({MSG_WIN})
    f.drop()
    o3.drop()
    return o.name


def leer_jsonl(carpeta, nombre):
    try:
        with open(os.path.join(carpeta, nombre), encoding="utf-8") as fh:
            return [json.loads(x) for x in fh if x.strip()]
    except OSError:
        return None


def prueba_7(carpeta, quien5, quien6):
    print("\n7) Lo que se anota para la página del ranking", flush=True)
    if not carpeta:
        check(True, "(sin carpeta de repeticiones: no se revisa)")
        return
    rec = leer_jsonl(carpeta, "reconexiones.jsonl")
    check(rec is not None, "se crea reconexiones.jsonl")
    como = {(r["jugador"], r["como"]) for r in rec}
    for esperado in ((quien5, "rival"), (quien6, "rechazado"), (quien6, "sin-respuesta")):
        quien = next((r for r in rec if (r["jugador"], r["como"]) == esperado), None)
        check(quien is not None and quien.get("repeticion", 0) > 0,
              f"anota la reconexión de «{esperado[0]}» ({esperado[1]}) con su duelo")
    check(any(c == "misma-conexion" for _n, c in como), "anota las reconexiones desde la misma conexión")
    con = leer_jsonl(carpeta, "conexiones.jsonl")
    check(con is not None and len(con) >= 6, f"se anota quién jugó cada duelo ({len(con or [])} duelos)")
    redes = {}
    for c in con or []:
        for j in c["jugadores"]:
            redes.setdefault(j["nombre"], set()).add(j["red"])
    check(len(redes.get("Ana", ())) == 1 and "127.0.0.1" not in json.dumps(con),
          "solo se guarda una huella de la conexión, no la IP")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--puerto", type=int, default=7911)
    ap.add_argument("--repeticiones", default="")
    ap.add_argument("--espera", type=int, default=30, help="RECONEXION_SEGUNDOS del servidor")
    ap.add_argument("--confirmar", type=int, default=30, help="RECONEXION_CONFIRMAR_SEGUNDOS del servidor")
    args = ap.parse_args()
    try:
        prueba_1(args.puerto, args.repeticiones)
        prueba_2(args.puerto, args.espera)
        prueba_3(args.puerto)
        prueba_4(args.puerto)
        quien5 = prueba_5(args.puerto)
        quien6 = prueba_6(args.puerto, args.confirmar)
        prueba_7(args.repeticiones, quien5, quien6)
    except (Falla, queue.Empty, OSError) as exc:
        print(f"\n✗ FALLÓ: {exc}", flush=True)
        return 1
    print("\nTodas las pruebas pasaron.", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())

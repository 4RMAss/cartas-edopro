#!/bin/sh
# Cambia el Multirole del servidor por el que tiene la reconexión.
# Uso (en el servidor):  curl -fsSL https://raw.githubusercontent.com/4RMAss/cartas-edopro/main/multirole/usar-reconexion.sh | sudo sh
# Para cambiar el tiempo de espera (en segundos, de 10 a 3600; si no, 3 minutos):
#   curl -fsSL .../usar-reconexion.sh | sudo RECONEXION_SEGUNDOS=240 sh
# También se puede activar desde la página del ranking (Administrar → Herramientas).
set -e
IMAGEN=anime-server-multirole:reconexion
ORIGINAL=dyxel/multirole:latest
URL=https://github.com/4RMAss/cartas-edopro/releases/download/multirole-reconexion/multirole-reconexion.tar.gz
DIR=/opt/multirole
ESPERA="${RECONEXION_SEGUNDOS:-180}"

echo "1/3 Descargando el Multirole con reconexión..."
curl -fL --retry 3 -o /tmp/multirole-reconexion.tar.gz "$URL"
docker load -i /tmp/multirole-reconexion.tar.gz
rm -f /tmp/multirole-reconexion.tar.gz

echo "2/3 Cambiando el Multirole del servidor (los duelos en curso se cortan)..."
# Se usan las mismas carpetas que tenía el Multirole anterior.
VOLS=""
if docker inspect multirole >/dev/null 2>&1; then
  VOLS=$(docker inspect -f '{{range .Mounts}}-v {{.Source}}:{{.Destination}}{{if not .RW}}:ro{{end}} {{end}}' multirole)
fi
[ -n "$VOLS" ] || VOLS="-v $DIR/config.json:/multirole/config.json:ro -v $DIR/replays:/multirole/replays"

encender() {
  # $1 = imagen; el resto, opciones extra
  img="$1"; shift
  docker rm -f multirole >/dev/null 2>&1 || true
  # shellcheck disable=SC2086
  docker run -d -t --name multirole \
    --restart unless-stopped \
    --network host \
    --ulimit nofile=65536:65536 \
    "$@" \
    $VOLS \
    "$img" >/dev/null
}

volver_al_original() {
  echo "No arrancó bien: vuelvo a poner el Multirole original para que el servidor siga funcionando."
  docker logs --tail 20 multirole 2>&1 || true
  docker pull -q "$ORIGINAL" >/dev/null 2>&1 || true
  encender "$ORIGINAL" || true
  echo "El servidor quedó con el Multirole original (sin reconexión)."
  exit 1
}

encender "$IMAGEN" -e RECONEXION_SEGUNDOS="$ESPERA" || volver_al_original

echo "3/3 Esperando a que arranque (puede tardar unos minutos mientras baja las cartas)..."
for i in $(seq 1 180); do
  if docker logs multirole 2>&1 | grep -qE "Hosting will use|Initialization finished"; then
    echo "Listo: el servidor ya tiene reconexión (espera de $ESPERA segundos)."
    exit 0
  fi
  # (-t: así el Multirole escribe su registro línea por línea y se ve cuándo terminó de arrancar)
  # Si se cae una y otra vez, no sirve: se vuelve al original.
  if [ "$(docker inspect -f '{{.RestartCount}}' multirole 2>/dev/null || echo 0)" -ge 3 ]; then
    volver_al_original
  fi
  sleep 5
done
echo "Todavía está arrancando. Mira el registro con:  sudo docker logs --tail 50 multirole"

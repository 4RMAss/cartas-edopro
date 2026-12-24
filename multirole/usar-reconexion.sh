#!/bin/sh
# Cambia el Multirole del servidor por el que tiene la reconexión.
# Uso (en el servidor):  curl -fsSL https://raw.githubusercontent.com/4RMAss/cartas-edopro/main/multirole/usar-reconexion.sh | sudo sh
# Para cambiar el tiempo de espera (en segundos, de 10 a 3600; si no, 3 minutos):
#   curl -fsSL .../usar-reconexion.sh | sudo RECONEXION_SEGUNDOS=240 sh
set -e
IMAGEN=anime-server-multirole:reconexion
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
docker rm -f multirole >/dev/null 2>&1 || true
# shellcheck disable=SC2086
docker run -d --name multirole \
  --restart unless-stopped \
  --network host \
  --ulimit nofile=65536:65536 \
  -e RECONEXION_SEGUNDOS="$ESPERA" \
  $VOLS \
  "$IMAGEN" >/dev/null

echo "3/3 Esperando a que arranque (puede tardar unos minutos mientras baja las cartas)..."
for i in $(seq 1 180); do
  if docker logs multirole 2>&1 | grep -qE "Hosting will use|Initialization finished"; then
    echo "Listo: el servidor ya tiene reconexión (espera de $ESPERA segundos)."
    exit 0
  fi
  sleep 5
done
echo "Todavía está arrancando. Mira el registro con:  sudo docker logs --tail 50 multirole"

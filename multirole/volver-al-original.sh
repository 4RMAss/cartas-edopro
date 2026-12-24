#!/bin/sh
# Vuelve al Multirole original (sin reconexión), por si algo sale mal.
# Uso (en el servidor):  curl -fsSL https://raw.githubusercontent.com/4RMAss/cartas-edopro/main/multirole/volver-al-original.sh | sudo sh
set -e
IMAGEN=dyxel/multirole:latest
DIR=/opt/multirole

echo "1/2 Descargando el Multirole original..."
docker pull -q "$IMAGEN" >/dev/null

echo "2/2 Cambiando el Multirole del servidor (los duelos en curso se cortan)..."
VOLS=""
if docker inspect multirole >/dev/null 2>&1; then
  VOLS=$(docker inspect -f '{{range .Mounts}}-v {{.Source}}:{{.Destination}}{{if not .RW}}:ro{{end}} {{end}}' multirole)
fi
[ -n "$VOLS" ] || VOLS="-v $DIR/config.json:/multirole/config.json:ro -v $DIR/replays:/multirole/replays"
docker rm -f multirole >/dev/null 2>&1 || true
# shellcheck disable=SC2086
docker run -d -t --name multirole \
  --restart unless-stopped \
  --network host \
  --ulimit nofile=65536:65536 \
  $VOLS \
  "$IMAGEN" >/dev/null
echo "Listo: el servidor volvió al Multirole original. En unos minutos estará disponible."

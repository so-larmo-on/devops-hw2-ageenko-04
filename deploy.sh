#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
VERSION=${1:?укажите версию: bash deploy.sh 5.0}
PREFIX=ageenko-04
PORT=8012
REGISTRY=localhost:6004
IMAGE=$REGISTRY/$PREFIX/probe:$VERSION
NAME=$PREFIX-registry

if [ "$(docker info --format '{{.Swarm.LocalNodeState}}')" != active ]; then
  docker swarm init --advertise-addr eth0 >/dev/null
  echo "Swarm active"
fi
if ! docker container inspect "$NAME" >/dev/null 2>&1; then
  docker run -d --name "$NAME" --restart unless-stopped \
    -p 127.0.0.1:6004:5000 -v "$NAME:/var/lib/registry" registry:2
elif [ "$(docker inspect -f '{{.State.Running}}' "$NAME")" != true ]; then
  docker start "$NAME"
fi
SECONDS=0
until curl -sf -m 2 "$REGISTRY/v2/" >/dev/null; do
  if [ "$SECONDS" -ge 90 ]; then echo "Реестр недоступен" >&2; exit 1; fi
  sleep 1
done
echo "$REGISTRY ready"
docker build -q --build-arg VERSION="$VERSION" -t "$IMAGE" .
docker push -q "$IMAGE"
VERSION="$VERSION" docker stack deploy --detach=false -c stack.yaml "$PREFIX"

SECONDS=0
until curl -sf -m 2 "127.0.0.1:$PORT/notes" >/dev/null; do
  if [ "$SECONDS" -ge 90 ]; then echo "Нет ответа /notes" >&2; exit 1; fi
  sleep 2
done
curl -fsS "127.0.0.1:$PORT/notes"; echo

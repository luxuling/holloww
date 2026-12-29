#!/bin/sh
set -eu

ssh albedo podman run --detach --replace --name holloww-test-postgres \
  --memory 256m --publish 127.0.0.1:5433:5432 --tmpfs /var/lib/postgresql/data \
  --env POSTGRES_USER=holloww --env POSTGRES_PASSWORD=holloww --env POSTGRES_DB=holloww_test \
  docker.io/library/postgres:16 -c fsync=off >/dev/null

ssh albedo 'until podman exec holloww-test-postgres pg_isready --quiet --host 127.0.0.1; do sleep 1; done'

if ! ss --listening --tcp --numeric | grep --quiet '127.0.0.1:5433 '; then
  ssh -f -N -o ExitOnForwardFailure=yes -L 127.0.0.1:5433:127.0.0.1:5433 albedo
fi

echo 'test database ready on localhost:5433'

#!/usr/bin/env bash
set -euo pipefail

: "${CI_COMMIT_TAG:?CI_COMMIT_TAG is required}"
: "${ENV_FILE:?ENV_FILE is required}"

if [[ ! "$CI_COMMIT_TAG" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  echo 'the tag must look like v1.2.3' >&2
  exit 1
fi

app_dir="${APP_DIR:-/apps/holloww}"
site_file="${SITES_DIR:-/apps/platform/sites}/holloww.caddy"
retry_seconds="${RETRY_SECONDS:-10}"

repository=ghcr.io/luxuling/holloww/api
image="$repository:$CI_COMMIT_TAG"
container=holloww-api
previous=holloww-api-previous
port=8787
health_command="bun -e \"process.exit((await fetch('http://127.0.0.1:$port/health')).ok ? 0 : 1)\""

exists() {
  podman container exists "$1"
}

restore_previous() {
  exists "$previous" || return 0

  podman rm --force "$container" >/dev/null 2>&1 || true
  podman rename "$previous" "$container"
  podman start "$container" >/dev/null
  echo 'the previous version is running again' >&2
}

finish() {
  local status=$?
  rm -f "$app_dir/.env.next"

  if ((status != 0)); then
    echo "deploy of $CI_COMMIT_TAG failed" >&2
    restore_previous
  fi
}

write_env() {
  mkdir -p "$app_dir"
  (umask 077 && printf '%s\n' "$ENV_FILE" > "$app_dir/.env.next")
}

pull_image() {
  local attempt
  for attempt in {1..60}; do
    podman pull --quiet "$image" && return 0
    echo "$image is not available yet ($attempt/60)"
    sleep "$retry_seconds"
  done

  return 1
}

run_migrations() {
  podman run --rm --memory 256m --env-file "$app_dir/.env.next" \
    --env PUBLIC_URL=https://holloww-api.lxuu.dev "$image" bun scripts/migrate.ts
}

set_previous_aside() {
  exists "$container" || return 0

  podman rename "$container" "$previous"
  podman stop "$previous" >/dev/null
}

start_container() {
  podman run --detach --init --name "$container" --restart=always --memory 256m \
    --publish "127.0.0.1:$port:$port" --env-file "$app_dir/.env.next" \
    --env NODE_ENV=production --env "PORT=$port" --env PUBLIC_URL=https://holloww-api.lxuu.dev \
    --health-cmd "$health_command" --health-interval 60s --health-timeout 10s --health-start-period 30s \
    "$image" >/dev/null
}

wait_healthy() {
  for _ in {1..30}; do
    podman exec "$container" sh -c "$health_command" >/dev/null 2>&1 && return 0
    sleep "$((retry_seconds / 5))"
  done

  podman logs --tail 50 "$container" >&2
  return 1
}

publish_site() {
  local source
  source="$(dirname "$0")/site.caddy"

  cmp --silent "$source" "$site_file" || install -m 644 "$source" "$site_file"
}

remove_old_versions() {
  podman rm --force --ignore "$previous" >/dev/null

  podman images --format '{{.Repository}}:{{.Tag}}' | while read -r old; do
    if [[ "$old" == "$repository:"* && "$old" != "$image" ]]; then
      podman rmi "$old" >/dev/null || echo "could not remove $old"
    fi
  done
}

trap finish EXIT

restore_previous
write_env
pull_image
run_migrations
set_previous_aside
start_container
wait_healthy

mv "$app_dir/.env.next" "$app_dir/.env"
publish_site
remove_old_versions
echo "$CI_COMMIT_TAG is running"

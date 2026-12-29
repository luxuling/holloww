#!/usr/bin/env bash
set -euo pipefail

script="$(cd "$(dirname "$0")" && pwd)/release.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

mkdir "$work/bin"
cat > "$work/bin/podman" <<'FAKE'
#!/usr/bin/env bash
state="$STATE/containers"
case "$1 $*" in
  'container '*) [[ -f "$state/$3" ]] ;;
  'rename '*) mv "$state/$2" "$state/$3" ;;
  'rm '*) rm -f "$state/${!#}" ;;
  'stop '*) echo "$(cut -d' ' -f1 "$state/$2") stopped" > "$state/$2" ;;
  'start '*) echo "$(cut -d' ' -f1 "$state/$2") running" > "$state/$2" ;;
  'pull '*) [[ "$FAIL" != pull ]] ;;
  'run '*migrate.ts) [[ "$FAIL" != migrate ]] ;;
  'run '*)
    echo "${!#} running" > "$state/holloww-api"
    [[ "$FAIL" != start ]]
    ;;
  'exec '*) [[ "$FAIL" != health ]] ;;
esac
FAKE
chmod +x "$work/bin/podman"

repository=ghcr.io/luxuling/holloww/api

deploy() {
  local fail=$1 old=$2
  export STATE="$work/state" FAIL="$fail"

  rm -rf "$STATE"
  mkdir -p "$STATE/containers" "$STATE/app" "$STATE/sites"
  echo 'OLD=1' > "$STATE/app/.env"
  [[ -z "$old" ]] || echo "$repository:v1.0.0 running" > "$STATE/containers/$old"

  PATH="$work/bin:$PATH" APP_DIR="$STATE/app" SITES_DIR="$STATE/sites" RETRY_SECONDS=0 \
    CI_COMMIT_TAG="${TAG:-v1.1.0}" ENV_FILE='SECRET=do-not-print' bash "$script" > "$work/output" 2>&1
}

fail() {
  echo "FAILED: $1" >&2
  cat "$work/output" >&2
  exit 1
}

expect() {
  local name=$1 version=$2 env=$3

  [[ "$(cat "$STATE/containers/"* 2>/dev/null)" == "$version" ]] || fail "$name: wrong container"
  [[ "$(cat "$STATE/app/.env")" == "$env" ]] || fail "$name: wrong env file"
  [[ ! -e "$STATE/app/.env.next" ]] || fail "$name: left .env.next behind"
  ! grep --quiet do-not-print "$work/output" || fail "$name: printed a secret"
  echo "ok: $name"
}

deploy none holloww-api || fail 'deploy should succeed'
expect 'replaces the running version' "$repository:v1.1.0 running" 'SECRET=do-not-print'
[[ "$(stat --format %a "$STATE/app/.env")" == 600 ]] || fail 'env file is readable by others'
[[ -f "$STATE/sites/holloww.caddy" ]] || fail 'site was not published'

deploy none '' || fail 'first deploy should succeed'
expect 'deploys for the first time' "$repository:v1.1.0 running" 'SECRET=do-not-print'

deploy none holloww-api-previous || fail 'deploy after an interrupted one should succeed'
expect 'recovers from an interrupted deploy' "$repository:v1.1.0 running" 'SECRET=do-not-print'

for step in pull migrate start health; do
  ! deploy "$step" holloww-api || fail "a failed $step should fail the deploy"
  expect "keeps the old version when $step fails" "$repository:v1.0.0 running" 'OLD=1'
  [[ ! -f "$STATE/sites/holloww.caddy" ]] || fail "$step: published the site"
done

! TAG='v1;id' deploy none holloww-api || fail 'a malformed tag should be refused'
expect 'refuses a malformed tag' "$repository:v1.0.0 running" 'OLD=1'

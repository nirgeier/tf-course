#!/usr/bin/env bash
# Start the standalone Terragrunt course site.
#
# Usage:
#   ./course-terragrunt/start.sh              # static site on :3001
#   PORT=8082 ./course-terragrunt/start.sh    # different port
#   ./course-terragrunt/start.sh --rebuild    # regenerate site/ from content, then serve
#   ./course-terragrunt/start.sh --watch      # rebuild site/ on every change
#
# Environment:
#   PORT  port to serve on (default 3001)
#   HOST  address to bind (default 127.0.0.1)

set -euo pipefail

COURSE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$COURSE_DIR")"
SITE_DIR="$COURSE_DIR/site"
PORT="${PORT:-3001}"
HOST="${HOST:-127.0.0.1}"
REBUILD=0
WATCH=0

for arg in "$@"; do
  case "$arg" in
    --rebuild|--build) REBUILD=1 ;;
    --watch)           WATCH=1 ;;
    -h|--help)         sed -n '2,13p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) printf 'unknown option: %s (try --help)\n' "$arg" >&2; exit 2 ;;
  esac
done

log()  { printf '\033[1;35m[course-terragrunt]\033[0m %s\n' "$*"; }
fail() { printf '\033[1;31m[course-terragrunt]\033[0m %s\n' "$*" >&2; exit 1; }

command -v python3 >/dev/null || fail "python3 not found"

build() {
  python3 "$REPO_DIR/build-site.py" --course course-terragrunt
}

if [[ "$REBUILD" == "1" || ! -f "$SITE_DIR/index.html" ]]; then
  log "building the Terragrunt site from content..."
  build || fail "build failed"
fi

if [[ "$WATCH" == "1" ]]; then
  sources=(
    "$COURSE_DIR/content" "$COURSE_DIR/chapters.json" "$COURSE_DIR/labs"
    "$REPO_DIR/build-site.py" "$REPO_DIR/assets/codewizard.css"
  )
  rebuild_cmd="python3 '$REPO_DIR/build-site.py' --course course-terragrunt || echo '[course-terragrunt] rebuild failed - keeping the previous site'"
  if command -v watchmedo >/dev/null; then
    log "watching course sources for changes..."
    watchmedo shell-command \
      --patterns="*.md;*.json;*.py;*.css;*.hcl;*.tf;*.png;*.jpg;*.jpeg;*.svg;*.webp" \
      --ignore-patterns="*/.*" \
      --recursive \
      --command "$rebuild_cmd" \
      "${sources[@]}" &
  elif command -v fswatch >/dev/null; then
    log "watching course sources with fswatch..."
    ( fswatch -o -r --exclude '/\.' --exclude '\.tfstate.*$' "${sources[@]}" \
      | while read -r _; do
          log "change detected -> rebuilding"
          eval "$rebuild_cmd"
        done ) &
  else
    log "no watcher found (install watchmedo or fswatch) - polling every 3s"
    ( while true; do
        changed="$(find "${sources[@]}" -type d -name '.*' -prune -o \
                   -type f ! -name '.*' ! -name '*.tfstate*' -newer "$SITE_DIR/index.html" \
                   -print -quit)"
        if [[ -n "$changed" ]]; then
          log "change detected -> rebuilding"
          eval "$rebuild_cmd"
        fi
        sleep 3
      done ) &
  fi
  WATCH_PID=$!
  trap 'kill "$WATCH_PID" 2>/dev/null || true' EXIT INT TERM
fi

log "serving on http://$HOST:$PORT/  (Ctrl-C to stop)"
python3 -m http.server "$PORT" --bind "$HOST" --directory "$SITE_DIR"

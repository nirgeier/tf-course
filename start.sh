#!/usr/bin/env bash
# Start the Terraform course site.
#
# Default: serves the standalone Terraform Workshop static site (site/),
# built from this course's content by build-site.py - the same look as
# https://devops-courses.vercel.app/terraform-labs.
#
# Usage:
#   ./start.sh                 # static site on :3000
#   PORT=8081 ./start.sh       # different port
#   ./start.sh --rebuild       # regenerate site/ from content, then serve
#   ./start.sh --watch         # like nodemon: rebuild site/ on every change
#   ./start.sh --platform      # serve inside the OnlineCourses platform (Next.js)
#
# Environment:
#   TF_COURSE_PLATFORM  path to the platform checkout (--platform mode only)
#   COURSE_PUBLIC       true (default) in --platform mode: no login gate

set -euo pipefail

COURSE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SLUG="terraform-content"
PLATFORM="${TF_COURSE_PLATFORM:-$HOME/repositories/CodeWizard/CodeWizard-Academy/vercel/OnlineCourses/platform}"
PORT="${PORT:-3000}"
MODE="static"
REBUILD=0
WATCH=0
for arg in "$@"; do
  case "$arg" in
    --rebuild)  REBUILD=1 ;;
    --watch)    WATCH=1 ;;
    --platform) MODE="platform" ;;
    --build)    REBUILD=1 ;;
  esac
done

log()  { printf '\033[1;35m[tf-course]\033[0m %s\n' "$*"; }
fail() { printf '\033[1;31m[tf-course]\033[0m %s\n' "$*" >&2; exit 1; }
rebuild() {
  # single-flight: skip if a rebuild is already running (watch can fire fast)
  if [[ -f "$COURSE_DIR/site/.rebuilding" ]]; then
    return 0
  fi
  touch "$COURSE_DIR/site/.rebuilding" 2>/dev/null || true
  if ! python3 "$COURSE_DIR/build-site.py"; then
    log "rebuild failed - keeping the previous site"
  fi
  rm -f "$COURSE_DIR/site/.rebuilding" 2>/dev/null || true
}

# ---- static Terraform Workshop site (default) -----------------------------
if [[ "$MODE" == "static" ]]; then
  command -v python3 >/dev/null || fail "python3 not found"

  if [[ "$REBUILD" == "1" || ! -f "$COURSE_DIR/site/index.html" ]]; then
    log "building static site from content..."
    rebuild
  fi

  if [[ "$WATCH" == "1" ]]; then
    if command -v watchmedo >/dev/null; then
      log "watching content/ + build-site.py for changes (nodemon-style)..."
      exec watchmedo shell-command \
        --patterns="*.md;*.json;*.py" \
        --recursive \
        --command "echo '[tf-course] change detected -> rebuilding site'; python3 '$COURSE_DIR/build-site.py' || echo '[tf-course] rebuild failed - keeping previous site'" \
        --ignore-directories \
        "$COURSE_DIR/content" "$COURSE_DIR/build-site.py" "$COURSE_DIR/chapters.json" &
      WATCH_PID=$!
      trap 'kill $WATCH_PID 2>/dev/null' EXIT INT TERM
    elif command -v fswatch >/dev/null; then
      log "watching with fswatch (nodemon-style)..."
      ( fswatch -o -r "$COURSE_DIR/content" "$COURSE_DIR/build-site.py" "$COURSE_DIR/chapters.json" \
        | while read -r _; do
            log "change detected -> rebuilding site"
            python3 "$COURSE_DIR/build-site.py" || log "rebuild failed - keeping the previous site"
          done ) &
      WATCH_PID=$!
      trap 'kill $WATCH_PID 2>/dev/null' EXIT INT TERM
    else
      log "no watcher found (install watchmedo/fswatch) - polling every 3s instead"
      ( last=""; while true; do
          cur="$(find "$COURSE_DIR/content" "$COURSE_DIR/build-site.py" "$COURSE_DIR/chapters.json" \
                 -type f -newer "$COURSE_DIR/site/index.html" 2>/dev/null | head -1)"
          if [[ -n "$cur" && "$cur" != "$last" ]]; then
            last="$cur"
            log "change detected -> rebuilding site"
            python3 "$COURSE_DIR/build-site.py" || log "rebuild failed - keeping the previous site"
          fi
          sleep 3
        done ) &
      WATCH_PID=$!
      trap 'kill $WATCH_PID 2>/dev/null' EXIT INT TERM
    fi
  fi

  log "serving on http://localhost:$PORT  (Ctrl-C to stop)"
  exec python3 -m http.server "$PORT" --directory "$COURSE_DIR/site"
fi

# ---- OnlineCourses platform mode -------------------------------------------
command -v node >/dev/null || fail "node not found - install Node.js 18+ (https://nodejs.org)"
command -v npm  >/dev/null || fail "npm not found"
[[ -f "$PLATFORM/package.json" ]] || fail "platform not found at $PLATFORM (set TF_COURSE_PLATFORM)"

DEST="$PLATFORM/courses/$SLUG"
if [[ "$COURSE_DIR" != "$DEST" ]]; then
  log "syncing course into $DEST"
  mkdir -p "$PLATFORM/courses"
  rm -rf "$DEST"
  cp -R "$COURSE_DIR" "$DEST"
  rm -f "$DEST/start.sh"
fi

if [[ ! -d "$PLATFORM/node_modules" ]]; then
  log "installing platform dependencies (one time)..."
  (cd "$PLATFORM" && npm install --no-audit --no-fund)
fi

export COURSE_PUBLIC="${COURSE_PUBLIC:-true}"   # standalone: no login gate
log "serving on http://localhost:$PORT/courses/$SLUG (COURSE_PUBLIC=$COURSE_PUBLIC)"
cd "$PLATFORM"
npx next dev -p "$PORT"
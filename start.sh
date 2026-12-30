#!/usr/bin/env bash
# Start the DevOps course catalog and workshops.
#
# Default: serves the static course catalog from site/.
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
  local status=0
  python3 "$COURSE_DIR/build-site.py" || status=$?
  rm -f "$COURSE_DIR/site/.rebuilding" 2>/dev/null || true
  return "$status"
}

# ---- static course catalog (default) ---------------------------------------
if [[ "$MODE" == "static" ]]; then
  command -v python3 >/dev/null || fail "python3 not found"

  if [[ "$REBUILD" == "1" || ! -f "$COURSE_DIR/site/index.html" ||
        ! -f "$COURSE_DIR/site/setup.html" ||
        ! -f "$COURSE_DIR/site/terraform-course/index.html" ||
        ! -f "$COURSE_DIR/site/course-terragrunt/index.html" ||
        ! -f "$COURSE_DIR/site/course-packer/index.html" ||
        ! -f "$COURSE_DIR/site/course-vault/index.html" ||
        ! -f "$COURSE_DIR/site/course-consul/index.html" ||
        ! -f "$COURSE_DIR/site/course-modules/index.html" ]]; then
    log "building static site from content..."
    rebuild || fail "site build failed"
  fi

  if [[ "$WATCH" == "1" ]]; then
    sources=(
      "$COURSE_DIR/content" "$COURSE_DIR/build-site.py" "$COURSE_DIR/chapters.json"
      "$COURSE_DIR/assets/codewizard.css" "$COURSE_DIR/setup-gcp.sh"
      "$COURSE_DIR/course-terragrunt/content" "$COURSE_DIR/course-terragrunt/chapters.json"
      "$COURSE_DIR/course-terragrunt/labs"
      "$COURSE_DIR/course-packer/content" "$COURSE_DIR/course-packer/chapters.json"
      "$COURSE_DIR/course-packer/labs"
      "$COURSE_DIR/course-vault/content" "$COURSE_DIR/course-vault/chapters.json"
      "$COURSE_DIR/course-vault/labs"
      "$COURSE_DIR/course-consul/content" "$COURSE_DIR/course-consul/chapters.json"
      "$COURSE_DIR/course-consul/labs"
      "$COURSE_DIR/course-modules/content" "$COURSE_DIR/course-modules/chapters.json"
      "$COURSE_DIR/course-modules/labs"
    )
    if command -v watchmedo >/dev/null; then
      log "watching all courses for changes (nodemon-style)..."
      exec watchmedo shell-command \
        --patterns="*.md;*.json;*.py;*.css;*.hcl;*.tf;*.sh;*.yaml;*.png;*.jpg;*.jpeg;*.svg;*.webp" \
        --ignore-patterns="*/.*" \
        --recursive \
        --command "echo '[tf-course] change detected -> rebuilding site'; python3 '$COURSE_DIR/build-site.py' || echo '[tf-course] rebuild failed - keeping previous site'" \
        --ignore-directories \
        "${sources[@]}" &
      WATCH_PID=$!
      trap 'kill $WATCH_PID 2>/dev/null' EXIT INT TERM
    elif command -v fswatch >/dev/null; then
      log "watching with fswatch (nodemon-style)..."
      ( fswatch -o -r --exclude '/\.' --exclude '\.tfstate.*$' "${sources[@]}" \
        | while read -r _; do
            log "change detected -> rebuilding site"
            python3 "$COURSE_DIR/build-site.py" || log "rebuild failed - keeping the previous site"
          done ) &
      WATCH_PID=$!
      trap 'kill $WATCH_PID 2>/dev/null' EXIT INT TERM
    else
      log "no watcher found (install watchmedo/fswatch) - polling every 3s instead"
      ( last=""; while true; do
          cur="$(find "${sources[@]}" -type d -name '.*' -prune -o \
                 -type f ! -name '.*' ! -name '*.tfstate*' -newer "$COURSE_DIR/site/index.html" \
                 -print -quit)"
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
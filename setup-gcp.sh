#!/usr/bin/env bash
# Set up Terraform, Terragrunt, Packer, the downloaded Terragrunt lab files,
# and the local kind cluster on an Ubuntu VM (for example Google Cloud Compute
# Engine). No root privileges or cloud credentials are required. Kind needs Docker.
set -euo pipefail

TERRAFORM_VERSION="${TERRAFORM_VERSION:-1.13.5}"
TERRAGRUNT_VERSION="${TERRAGRUNT_VERSION:-1.2.4}"
PACKER_VERSION="${PACKER_VERSION:-1.16.3}"
INSTALL_DIR="${INSTALL_DIR:-$HOME/.local/bin}"
LABS_DIR="${LABS_DIR:-$HOME/terragrunt-labs}"
KIND_CLUSTER="${KIND_CLUSTER:-tg-course}"
KIND_NODE_IMAGE="${KIND_NODE_IMAGE:-kindest/node:v1.37.0}"
DEFAULT_LABS_URL="https://nirgeier.github.io/tf-course/course-terragrunt/assets/terragrunt-labs.zip"

SKIP_INSTALL="${SKIP_INSTALL:-0}"
START_KIND="${START_KIND:-1}"
LABS_SOURCE=""

log()  { printf '[setup] %s\n' "$*"; }
die()  { printf '[setup] ERROR: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Usage: ./setup-gcp-terragrunt.sh [LABS_ZIP_PATH_OR_URL]

Installs Terraform 1.13.5, Terragrunt 1.2.4 and Packer 1.16.3 into ~/.local/bin,
downloads (or reads) terragrunt-labs.zip, extracts it to ~/terragrunt-labs, and
makes sure the local kind cluster 'tg-course' is running (creating it if needed).

Kind, kubectl and Docker must already be installed on the VM, with the Docker
daemon running. A kind node needs at least 2 GB of RAM (Google Cloud e2-small
or larger recommended).

LABS_ZIP_PATH_OR_URL may be:
  - an https URL to terragrunt-labs.zip
  - a path to a terragrunt-labs.zip already uploaded to the VM

If omitted, the script checks ~/terragrunt-labs.zip, ./terragrunt-labs.zip,
and the file next to this script, then tries DEFAULT_LABS_URL.

Environment variables:
  LABS_URL            Direct URL for terragrunt-labs.zip (overrides auto-detect)
  LABS_DIR            Extraction target (default: ~/terragrunt-labs)
  INSTALL_DIR         Binary install directory (default: ~/.local/bin)
  TERRAFORM_VERSION   Terraform version (default: 1.13.5)
  TERRAGRUNT_VERSION  Terragrunt version (default: 1.2.4)
  PACKER_VERSION      Packer version (default: 1.16.3)
  KIND_CLUSTER        kind cluster name (default: tg-course)
  KIND_NODE_IMAGE     kind node image (default: kindest/node:v1.37.0)
  --skip-install      Keep already-installed terraform/terragrunt/packer
  --skip-kind         Do not check or start the kind cluster
  -h, --help          Show this help

On Google Cloud Console, create an Ubuntu e2-small (or larger) VM with Docker,
kind and kubectl installed, open SSH in the browser, and run:

  curl -fsSL -o setup-gcp-terragrunt.sh \
    https://raw.githubusercontent.com/nirgeier/tf-course/main/setup-gcp-terragrunt.sh
  bash setup-gcp-terragrunt.sh

The script creates the 'tg-course' kind cluster explicitly with:

  kind create cluster --name tg-course --image kindest/node:v1.37.0 \
    --kubeconfig "$HOME/terragrunt-labs/kubernetes/.kube/config" --wait 180s

To use a local zip instead of the hosted one, upload it with Console SSH
(Upload file) or "gcloud compute scp", then run:

  bash setup-gcp-terragrunt.sh ~/terragrunt-labs.zip
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -h|--help) usage; exit 0 ;;
    --skip-install|--labs-only) SKIP_INSTALL=1; shift ;;
    --skip-kind|--no-kind) START_KIND=0; shift ;;
    -* ) die "Unknown option: $1 (use --help)" ;;
    * )
      [[ -z "$LABS_SOURCE" ]] || die "Only one labs source argument is allowed"
      LABS_SOURCE="$1"
      shift
      ;;
  esac
done

detect_arch() {
  case "$(uname -m)" in
    x86_64) printf 'amd64' ;;
    aarch64|arm64) printf 'arm64' ;;
    *) die "Unsupported CPU architecture: $(uname -m)" ;;
  esac
}

ARCH="$(detect_arch)"

install_tools() {
  if [[ "$SKIP_INSTALL" == "1" ]]; then
    for tool in terraform terragrunt packer; do
      command -v "$tool" >/dev/null 2>&1 || die "--skip-install was set but $tool is not installed"
    done
    log "Skipping install; using existing terraform, terragrunt and packer"
    return
  fi

  # SHA256 checksums for the pinned default versions:
  # Terraform and Terragrunt from educates-workshops/lab-terragrunt/workshop/setup.d/10-install-tools.sh,
  # Packer from releases.hashicorp.com/packer/1.16.3/packer_1.16.3_SHA256SUMS.
  local tf_sha="" tg_sha="" pk_sha=""
  if [[ "$ARCH" == "amd64" ]]; then
    tf_sha="0dbe3fcc268eb670801af6a6456799d1ae26e72e73797f6c6167e18aafd1fd9a"
    tg_sha="333353b0cf5de257062f8794028f6dafe3c321782776b3ae8462954afa740bf7"
    pk_sha="9d625866a239583652e6ea210234abfd6416a27459cd482e5a03a845b9726d6c"
  else
    tf_sha="fc1ddcb403fb57e25bdbdceb1ef2b1a102650c01b4d65dd3410082d2ef8b4417"
    tg_sha="4dcd248653a7570030e2c8ef9df81473ed0fb22854cc792a39710a43567d5539"
    pk_sha="47f27ba2f2b313fc259e549d6bf9512b8f2a10fda9fdf4abd6aff8f267e7a032"
  fi
  local pinned=1
  if [[ "$TERRAFORM_VERSION" != "1.13.5" || "$TERRAGRUNT_VERSION" != "1.2.4" || "$PACKER_VERSION" != "1.16.3" ]]; then
    pinned=0
    log "Custom version requested; skipping pinned checksum verification"
  fi

  log "Downloading Terraform $TERRAFORM_VERSION, Terragrunt $TERRAGRUNT_VERSION and Packer $PACKER_VERSION (linux_$ARCH)"
  curl -fsSL --retry 3 --max-time 180 -o "$WORK_TMP/terraform.zip" \
    "https://releases.hashicorp.com/terraform/${TERRAFORM_VERSION}/terraform_${TERRAFORM_VERSION}_linux_${ARCH}.zip"
  curl -fsSL --retry 3 --max-time 180 -o "$WORK_TMP/terragrunt" \
    "https://github.com/gruntwork-io/terragrunt/releases/download/v${TERRAGRUNT_VERSION}/terragrunt_linux_${ARCH}"
  curl -fsSL --retry 3 --max-time 180 -o "$WORK_TMP/packer.zip" \
    "https://releases.hashicorp.com/packer/${PACKER_VERSION}/packer_${PACKER_VERSION}_linux_${ARCH}.zip"

  if [[ "$pinned" == "1" ]]; then
    printf '%s  %s\n%s  %s\n%s  %s\n' \
      "$tf_sha" "$WORK_TMP/terraform.zip" \
      "$tg_sha" "$WORK_TMP/terragrunt" \
      "$pk_sha" "$WORK_TMP/packer.zip" \
      | sha256sum -c - >/dev/null
    log "Checksums verified"
  fi

  python3 -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extract("terraform", sys.argv[2])' \
    "$WORK_TMP/terraform.zip" "$WORK_TMP"
  python3 -c 'import sys, zipfile; zipfile.ZipFile(sys.argv[1]).extract("packer", sys.argv[2])' \
    "$WORK_TMP/packer.zip" "$WORK_TMP"

  mkdir -p "$INSTALL_DIR"
  install -m 0755 "$WORK_TMP/terraform" "$WORK_TMP/terragrunt" "$WORK_TMP/packer" "$INSTALL_DIR/"
  log "Installed terraform, terragrunt and packer into $INSTALL_DIR"
}

persist_shell_env() {
  local rc="$HOME/.bashrc"
  touch "$rc"
  if ! grep -Fq "export PATH=\"$INSTALL_DIR:\$PATH\"" "$rc"; then
    printf '\n# Added by setup-gcp-terragrunt.sh\nexport PATH="%s:$PATH"\nexport TG_TF_PATH=terraform\n' "$INSTALL_DIR" >> "$rc"
    log "Added $INSTALL_DIR to PATH in $rc"
  fi
  if ! grep -Fq 'export LAB_KUBECONFIG=' "$rc"; then
    printf 'export LAB_PROJECT="%s/kubernetes"\nexport LAB_KUBECONFIG="%s/kubernetes/.kube/config"\nexport KIND_CLUSTER="%s"\nexport TG_LAB_KUBE_CONTEXT="kind-%s"\n' \
      "$LABS_DIR" "$LABS_DIR" "$KIND_CLUSTER" "$KIND_CLUSTER" >> "$rc"
    log "Added Kubernetes lab environment to $rc"
  elif ! grep -Fq "export TG_LAB_KUBE_CONTEXT=\"kind-$KIND_CLUSTER\"" "$rc"; then
    sed -i.bak -E "s|^export TG_LAB_KUBE_CONTEXT=.*|export TG_LAB_KUBE_CONTEXT=\"kind-$KIND_CLUSTER\"|" "$rc"
    rm -f "$rc.bak"
    log "Updated TG_LAB_KUBE_CONTEXT in $rc"
  fi
}

resolve_labs_source() {
  local source="${LABS_URL:-${LABS_SOURCE:-}}"

  if [[ -z "$source" ]]; then
    local candidate
    for candidate in "$HOME/terragrunt-labs.zip" "./terragrunt-labs.zip" "$(cd "$(dirname "$0")" && pwd)/terragrunt-labs.zip"; do
      if [[ -f "$candidate" ]]; then
        source="$candidate"
        break
      fi
    done
  fi

  if [[ -z "$source" ]]; then
    log "No local terragrunt-labs.zip found; trying $DEFAULT_LABS_URL"
    if curl -fsSLI --max-time 20 "$DEFAULT_LABS_URL" >/dev/null 2>&1; then
      source="$DEFAULT_LABS_URL"
    else
      die "Could not find terragrunt-labs.zip. Upload it to the VM first:

  1. On your machine run: python3 build-site.py --course course-terragrunt
  2. Copy the zip to the VM with Google Cloud Console SSH (Upload file), or:
     gcloud compute scp site/course-terragrunt/assets/terragrunt-labs.zip <VM_NAME>:~/terragrunt-labs.zip --zone <ZONE>
  3. Re-run: bash setup-gcp-terragrunt.sh ~/terragrunt-labs.zip

  Or pass any direct download URL: bash setup-gcp-terragrunt.sh https://.../terragrunt-labs.zip"
    fi
  fi

  if [[ "$source" == http://* || "$source" == https://* || "$source" == file://* ]]; then
    log "Downloading labs archive from $source"
    curl -fsSL --retry 3 --max-time 180 -o "$WORK_TMP/terragrunt-labs.zip" "$source"
    LABS_ZIP="$WORK_TMP/terragrunt-labs.zip"
  else
    source="${source/#\~/$HOME}"
    [[ -f "$source" ]] || die "Labs file not found: $source"
    LABS_ZIP="$source"
    log "Using local labs archive: $source"
  fi
}

extract_labs() {
  local staging="${LABS_DIR}.staging.$$"
  mkdir -p "$staging"
  log "Extracting labs to $LABS_DIR"

  python3 - "$LABS_ZIP" "$staging" <<'PY'
import sys, zipfile
from pathlib import Path

zip_path, target = Path(sys.argv[1]), Path(sys.argv[2])
with zipfile.ZipFile(zip_path) as archive:
    infos = archive.infolist()
    for info in infos:
        name = info.filename
        if name.startswith("/") or ".." in Path(name).parts:
            raise SystemExit(f"Unsafe path in zip archive: {name}")
    files = [i for i in infos if not i.is_dir()]
    tops = {Path(i.filename).parts[0] for i in files if len(Path(i.filename).parts) > 1}
    strip = len(tops) == 1 and all(len(Path(i.filename).parts) > 1 for i in files)
    for info in files:
        parts = Path(info.filename).parts
        rel = Path(*parts[1:]) if strip else Path(*parts)
        dest = target / rel
        if dest.resolve().is_relative_to(target.resolve()) is False:
            raise SystemExit(f"Unsafe extraction target: {rel}")
        try:
            dest.resolve().relative_to(target.resolve())
        except ValueError:
            raise SystemExit(f"Unsafe extraction target: {rel}")
        dest.parent.mkdir(parents=True, exist_ok=True)
        with archive.open(info) as src, dest.open("wb") as out:
            out.write(src.read())
    print(f"[setup] Extracted {len(files)} files", flush=True)
PY

  if [[ -e "$LABS_DIR" ]]; then
    local backup="${LABS_DIR}.prev.$(date +%s)"
    mv -- "$LABS_DIR" "$backup"
    log "Previous labs directory moved to $backup (state and cache preserved)"
  fi
  mv -- "$staging" "$LABS_DIR"
}

ensure_kind() {
  if [[ "$START_KIND" != "1" ]]; then
    log "Skipping kind cluster check (--skip-kind)"
    return
  fi

  for tool in docker kind kubectl; do
    command -v "$tool" >/dev/null 2>&1 || die "$tool is required for the kind cluster; install it and Docker first"
  done
  docker info >/dev/null 2>&1 || die "Docker daemon is not running; start it with 'sudo systemctl start docker'"

  local lab_kubeconfig="$LABS_DIR/kubernetes/.kube/config"
  mkdir -p "$(dirname "$lab_kubeconfig")"

  if kind get clusters 2>/dev/null | grep -Fxq "$KIND_CLUSTER"; then
    log "Kind cluster '$KIND_CLUSTER' already exists; exporting its kubeconfig"
    kind get kubeconfig --name "$KIND_CLUSTER" > "$lab_kubeconfig"
    chmod 600 "$lab_kubeconfig"
    kubectl --kubeconfig "$lab_kubeconfig" --context "kind-$KIND_CLUSTER" \
      --request-timeout=10s get nodes
    log "Kind cluster '$KIND_CLUSTER' is running"
    return
  fi

  log "Creating kind cluster '$KIND_CLUSTER' with $KIND_NODE_IMAGE"
  kind create cluster --name "$KIND_CLUSTER" --image "$KIND_NODE_IMAGE" \
    --kubeconfig "$lab_kubeconfig" --wait 180s
  chmod 600 "$lab_kubeconfig"
  kubectl --kubeconfig "$lab_kubeconfig" --context "kind-$KIND_CLUSTER" get nodes
  log "Kind cluster '$KIND_CLUSTER' is running"
}

smoke_test() {
  log "Installed tool versions:"
  terraform version | head -n 1
  terragrunt --version
  packer version

  local unit="$LABS_DIR/basics/live/dev/service"
  if [[ ! -f "$unit/terragrunt.hcl" ]]; then
    die "Extraction succeeded but $unit/terragrunt.hcl is missing; check the labs archive"
  fi
  log "Smoke testing resolved configuration in $unit"
  (cd "$unit" && terragrunt render --format hcl >/dev/null)
  log "Ready. Try:
  cd $LABS_DIR/basics/live/dev
  terragrunt run --all apply
  terragrunt --working-dir ./consumer output -raw message"
  log "Expected output: Received: Hello from dev"
}

main() {
  WORK_TMP="$(mktemp -d)"
  trap 'rm -rf -- "$WORK_TMP"' EXIT
  export PATH="$INSTALL_DIR:$PATH"
  export TG_TF_PATH=terraform
  install_tools
  persist_shell_env
  resolve_labs_source
  extract_labs
  ensure_kind
  smoke_test
}

main "$@"

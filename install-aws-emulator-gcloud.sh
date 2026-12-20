#!/usr/bin/env bash
# install-aws-emulator-gcloud.sh - install the AWS emulator for the course's
# AWS labs on a Google Cloud Compute Engine machine (Ubuntu 22.04 / 24.04).
#
# The emulator is LocalStack (S3, DynamoDB, EC2, IAM, STS on :4566).
#
# Target: a Google Cloud VM (gcloud compute instances create ...). A VM has
# working Docker, so this script uses the official localstack/localstack:3
# image - the same emulator version the course labs are verified against.
# (Google Cloud Shell blocks unprivileged Docker; if you run this in Cloud
# Shell instead, it falls back to rootless podman automatically.)
#
# The script refuses to run on a machine that is not a Google Cloud VM or
# Cloud Shell - it is meant for the cloud lab machine, not your laptop.
#
# Also installs (if missing): Terraform (HashiCorp apt repo) and AWS CLI v2.
#
# Usage (on the GCE machine):
#   bash install-aws-emulator-gcloud.sh              # install + start + smoke test
#   bash install-aws-emulator-gcloud.sh --no-terraform
#   bash install-aws-emulator-gcloud.sh --no-awscli
#   bash install-aws-emulator-gcloud.sh --start      # just (re)start the emulator
#   bash install-aws-emulator-gcloud.sh --stop       # stop it
#
# After it finishes:
#   source ~/aws-emulator.env     # point AWS tools at the emulator
#   cd labs-src/<lab> && terraform init && terraform apply
#
# To create the VM it is meant for:
#   gcloud compute instances create tf-lab \
#     --zone=us-central1-a --machine-type=e2-medium \
#     --image-family=ubuntu-2204-lts --image-project=ubuntu-os-cloud

set -euo pipefail

NO_TERRAFORM=0
NO_AWSCLI=0
MODE="install"
for arg in "$@"; do
  case "$arg" in
    --no-terraform) NO_TERRAFORM=1 ;;
    --no-awscli)    NO_AWSCLI=1 ;;
    --start)        MODE="start" ;;
    --stop)         MODE="stop" ;;
    -h|--help)      sed -n '2,40p' "$0"; exit 0 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

# ---- colors / helpers --------------------------------------------------------
if [[ -t 1 ]]; then
  C_STEP=$'\033[1;36m'; C_OK=$'\033[1;32m'; C_WARN=$'\033[1;33m'
  C_FAIL=$'\033[1;31m'; C_OFF=$'\033[0m'
else
  C_STEP=""; C_OK=""; C_WARN=""; C_FAIL=""; C_OFF=""
fi
banner() { printf '\n%s━━ %s %s\n' "$C_STEP" "$*" "$C_OFF"; }
ok()     { printf '%s✓%s %s\n' "$C_OK"   "$C_OFF" "$*"; }
warn()   { printf '%s!%s %s\n' "$C_WARN" "$C_OFF" "$*"; }
fail()   { printf '%s✗%s %s\n' "$C_FAIL" "$C_OFF" "$*" >&2; exit 1; }

ENDPOINT="http://localhost:4566"
LS_SERVICES="s3,dynamodb,ec2,iam,sts"
HOME_DIR="${HOME:-/root}"
VENV="$HOME_DIR/.localstack-venv"
PIDFILE="$HOME_DIR/.localstack.pid"
ENVFILE="$HOME_DIR/aws-emulator.env"
SUDO=""; [[ $EUID -ne 0 ]] && SUDO="sudo"

# ---- 0. environment: must be a Google Cloud machine -------------------------
banner "STEP 0/5 · Environment"
IS_GCE=0
if [[ -r /sys/class/dmi/id/product_name ]] \
   && grep -qi "google" /sys/class/dmi/id/product_name 2>/dev/null; then
  IS_GCE=1
elif [[ -n "${CLOUD_SHELL:-}" || -r /etc/cloudshell/config ]]; then
  IS_GCE=1
  warn "Google Cloud Shell detected - Docker is blocked there;"
  warn "this script will use rootless podman instead"
fi
if [[ $IS_GCE != 1 ]]; then
  fail "this script is for a Google Cloud machine (Compute Engine VM or
       Cloud Shell), not this host. Create one with:
         gcloud compute instances create tf-lab --zone=us-central1-a \\
           --machine-type=e2-medium --image-family=ubuntu-2204-lts \\
           --image-project=ubuntu-os-cloud
       then copy this script there and run it."
fi
ok "Google Cloud machine detected"

# container runtime: docker on a VM, podman in Cloud Shell
RT=""
if [[ $IS_GCE == 1 && -z "${CLOUD_SHELL:-}" ]]; then
  if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    RT="docker"
    ok "Docker is available - using the localstack image"
  else
    RT=""
    warn "Docker not usable yet - installing it now (step 3)"
  fi
else
  if command -v podman >/dev/null 2>&1 && podman info >/dev/null 2>&1; then
    RT="podman"
    ok "rootless podman works - using the localstack image"
  else
    RT="podman"   # will be installed in step 3
  fi
fi

wait_ready() {   # wait_ready <seconds>
  local t=${1:-120} i
  for i in $(seq 1 "$t"); do
    curl -s "$ENDPOINT/_localstack/health" 2>/dev/null | grep -q '"s3": *"available"' && return 0
    sleep 2
  done
  return 1
}

stop_ls() {
  if [[ -f "$PIDFILE" ]] && kill -0 "$(cat "$PIDFILE")" 2>/dev/null; then
    kill "$(cat "$PIDFILE")" && ok "emulator stopped"
  fi
  if [[ -n "$RT" ]] && command -v "$RT" >/dev/null 2>&1; then
    "$RT" rm -f localstack-gcloud >/dev/null 2>&1 && ok "$RT container removed" || true
  fi
  rm -f "$PIDFILE"
}

# ---- --stop ------------------------------------------------------------------
if [[ "$MODE" == "stop" ]]; then stop_ls; exit 0; fi

# ---- --start (re)start only --------------------------------------------------
if [[ "$MODE" == "start" ]]; then
  if curl -s "$ENDPOINT/_localstack/health" 2>/dev/null | grep -q '"s3": *"available"'; then
    ok "emulator already running on $ENDPOINT"; exit 0
  fi
  if [[ -n "$RT" ]] && command -v "$RT" >/dev/null 2>&1; then
    "$RT" rm -f localstack-gcloud >/dev/null 2>&1 || true
    "$RT" run -d --name localstack-gcloud -p 4566:4566 \
      -e SERVICES="$LS_SERVICES" localstack/localstack:3 >/dev/null
    wait_ready 120 || fail "emulator did not become ready - check: $RT logs localstack-gcloud"
  elif [[ -x "$VENV/bin/localstack" ]]; then
    "$VENV/bin/localstack" start --host --no-banner \
      > "$HOME_DIR/.localstack.log" 2>&1 &
    echo $! > "$PIDFILE"
    wait_ready 120 || { tail -20 "$HOME_DIR/.localstack.log" 2>/dev/null; fail "emulator did not become ready"; }
  else
    fail "nothing installed to start - run without --start first"
  fi
  ok "emulator running on $ENDPOINT - run: source $ENVFILE"
  exit 0
fi

# ---- 1. terraform ------------------------------------------------------------
banner "STEP 1/5 · Terraform"
if command -v terraform >/dev/null 2>&1; then
  ok "terraform already installed: $(terraform version | head -1)"
elif [[ $NO_TERRAFORM == 1 ]]; then
  warn "--no-terraform: skipping"
else
  $SUDO apt-get update -qq
  $SUDO apt-get install -y -qq gnupg software-properties-common curl ca-certificates >/dev/null
  $SUDO install -d -m 0755 /etc/apt/keyrings
  curl -fsSL https://apt.releases.hashicorp.com/gpg \
    | $SUDO gpg --dearmor -o /etc/apt/keyrings/hashicorp.gpg
  echo "deb [signed-by=/etc/apt/keyrings/hashicorp.gpg] https://apt.releases.hashicorp.com $(. /etc/os-release && echo "$VERSION_CODENAME") main" \
    | $SUDO tee /etc/apt/sources.list.d/hashicorp.list >/dev/null
  $SUDO apt-get update -qq
  $SUDO apt-get install -y -qq terraform >/dev/null
  ok "terraform installed: $(terraform version | head -1)"
fi

# ---- 2. AWS CLI v2 -----------------------------------------------------------
banner "STEP 2/5 · AWS CLI"
if command -v aws >/dev/null 2>&1; then
  ok "aws CLI already installed: $(aws --version 2>&1 | head -1)"
elif [[ $NO_AWSCLI == 1 ]]; then
  warn "--no-awscli: skipping"
else
  ARCH="$(dpkg --print-architecture 2>/dev/null || echo amd64)"
  TMPD="$(mktemp -d)"
  curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-${ARCH}.zip" -o "$TMPD/awscliv2.zip"
  $SUDO apt-get install -y -qq unzip >/dev/null 2>/dev/null || true
  ( cd "$TMPD" && unzip -q awscliv2.zip )
  $SUDO "$TMPD/aws/install"
  rm -rf "$TMPD"
  ok "aws CLI installed: $(aws --version 2>&1 | head -1)"
fi

# ---- 3. container runtime + LocalStack image ---------------------------------
banner "STEP 3/5 · AWS emulator (LocalStack)"
if [[ -z "$RT" ]]; then
  # GCE VM without working Docker: install Docker (works on a VM)
  $SUDO install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/ubuntu/gpg \
    | $SUDO gpg --dearmor -o /etc/apt/keyrings/docker.gpg
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" \
    | $SUDO tee /etc/apt/sources.list.d/docker.list >/dev/null
  $SUDO apt-get update -qq
  $SUDO apt-get install -y -qq docker.io >/dev/null 2>&1 \
    || $SUDO apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin >/dev/null
  $SUDO usermod -aG docker "$USER" 2>/dev/null || true
  RT="docker"
  ok "Docker installed - using the localstack/localstack:3 image"
elif [[ "$RT" == "podman" ]] && ! command -v podman >/dev/null 2>&1; then
  $SUDO apt-get install -y -qq podman >/dev/null 2>&1 \
    && ok "podman installed: $(podman --version)" \
    || warn "podman install failed - falling back to the native path"
fi
if [[ -z "$RT" ]]; then
  warn "no container runtime available - installing LocalStack natively from PyPI"
  $SUDO apt-get install -y -qq python3-venv python3-pip >/dev/null
  python3 -m venv "$VENV"
  "$VENV/bin/pip" install -q "localstack-core>=3.7,<4"
  warn "if 'localstack start --host' fails, a container runtime is the"
  warn "reliable option - or export LOCALSTACK_AUTH_TOKEN for an account"
fi

# ---- 4. configure + start ----------------------------------------------------
banner "STEP 4/5 · Configure and start"
cat > "$ENVFILE" <<EOF
# source this file to use the AWS emulator
export AWS_ENDPOINT_URL=$ENDPOINT
export AWS_ACCESS_KEY_ID=test
export AWS_SECRET_ACCESS_KEY=test
export AWS_EC2_METADATA_DISABLED=true
export AWS_DEFAULT_REGION=us-east-1
EOF
ok "wrote $ENVFILE"

if curl -s "$ENDPOINT/_localstack/health" 2>/dev/null | grep -q '"s3": *"available"'; then
  warn "emulator already running - reusing it"
else
  if [[ -n "$RT" ]] && command -v "$RT" >/dev/null 2>&1; then
    "$RT" rm -f localstack-gcloud >/dev/null 2>&1 || true
    "$RT" run -d --name localstack-gcloud -p 4566:4566 \
      -e SERVICES="$LS_SERVICES" localstack/localstack:3 >/dev/null
  else
    "$VENV/bin/localstack" start --host --no-banner \
      > "$HOME_DIR/.localstack.log" 2>&1 &
    echo $! > "$PIDFILE"
  fi
  wait_ready 120 || { tail -20 "$HOME_DIR/.localstack.log" 2>/dev/null; "$RT" logs localstack-gcloud 2>&1 | tail -20; fail "LocalStack did not become ready in time"; }
  ok "LocalStack is up (services: $LS_SERVICES)"
fi

# ---- 5. smoke test -----------------------------------------------------------
banner "STEP 5/5 · Smoke test"
set +u; source "$ENVFILE"; set -u
if command -v aws >/dev/null 2>&1; then
  aws --endpoint-url="$ENDPOINT" s3 mb s3://cloud-lab-smoke >/dev/null \
    && ok "aws CLI -> emulator S3: bucket created"
  aws --endpoint-url="$ENDPOINT" s3 rb s3://cloud-lab-smoke >/dev/null \
    && ok "bucket removed - emulator fully working"
else
  if curl -s "$ENDPOINT/_localstack/health" | grep -q '"s3": *"available"'; then
    ok "emulator S3 endpoint healthy (aws CLI not installed - skipped CLI test)"
  else
    fail "emulator S3 not healthy"
  fi
fi

banner "DONE"
cat <<EOF
  This session:   source $ENVFILE
  Restart later:  bash $0 --start
  Stop:           bash $0 --stop
EOF

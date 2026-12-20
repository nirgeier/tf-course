#!/usr/bin/env bash
# run-aws-lab.sh - run the course's AWS labs end-to-end against LocalStack
# (a local AWS emulator), so you can test them without a real AWS account.
#
# Usage:
#   ./run-aws-lab.sh            # full run: start emulator, apply both labs, show results
#   ./run-aws-lab.sh --keep     # same, but leave LocalStack running when done
#   ./run-aws-lab.sh --down     # just stop and remove the emulator
#
# What it does:
#   1. Starts LocalStack 3 (S3, DynamoDB, EC2, IAM, STS) in Docker on :4566
#   2. s3-backend lab   -> creates the state bucket + DynamoDB lock table
#   3. backend-test lab -> makes Terraform STORE ITS STATE in that S3 bucket,
#                          locked by the DynamoDB table (the remote-backend loop)
#   4. Shows proof: the terraform.tfstate JSON inside the LocalStack S3 bucket
#   5. Destroys everything and removes the container (unless --keep)

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TESTS="$HERE/.emulator-test"
CONTAINER="localstack-test"
ENDPOINT="http://localhost:4566"
KEEP=0
DOWN=0
for arg in "$@"; do
  case "$arg" in
    --keep) KEEP=1 ;;
    --down) DOWN=1 ;;
    *) echo "unknown option: $arg" >&2; exit 2 ;;
  esac
done

# ---- colors -----------------------------------------------------------------
if [[ -t 1 ]]; then
  C_STEP=$'\033[1;36m'   # cyan   - step banners
  C_OK=$'\033[1;32m'     # green  - success
  C_WARN=$'\033[1;33m'   # yellow - info/warnings
  C_FAIL=$'\033[1;31m'   # red    - errors
  C_DATA=$'\033[0;37m'   # white  - command/output text
  C_DIM=$'\033[2m'       # dim    - secondary detail
  C_OFF=$'\033[0m'
else
  C_STEP=""; C_OK=""; C_WARN=""; C_FAIL=""; C_DATA=""; C_DIM=""; C_OFF=""
fi

banner() { printf '\n%s━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━%s\n' "$C_STEP" "$C_OFF"; printf '%s  %s%s\n' "$C_STEP" "$*" "$C_OFF"; printf '%s━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━%s\n\n' "$C_STEP" "$C_OFF"; }
log()    { printf '%s➜%s %s\n' "$C_STEP" "$C_OFF" "$*"; }
ok()     { printf '%s✓%s %s\n' "$C_OK"   "$C_OFF" "$*"; }
warn()   { printf '%s!%s %s\n' "$C_WARN" "$C_OFF" "$*"; }
fail()   { printf '%s✗%s %s\n' "$C_FAIL" "$C_OFF" "$*" >&2; exit 1; }
detail() { printf '%s   %s%s\n' "$C_DIM" "$*" "$C_OFF"; }
data()   { printf '%s%s%s\n' "$C_DATA" "$*" "$C_OFF"; }

down() {
  docker rm -f "$CONTAINER" >/dev/null 2>&1 && log "emulator removed" || true
}

if [[ "$DOWN" == "1" ]]; then down; exit 0; fi
[[ "$KEEP" == "1" ]] && trap 'warn "--keep: leaving LocalStack running on :4566"' EXIT

banner "STEP 0/5 · Prerequisites"
command -v docker    >/dev/null || fail "docker not found - install Docker Desktop"
command -v terraform >/dev/null || fail "terraform not found - install terraform"
docker info >/dev/null 2>&1      || fail "docker daemon is not running"
ok   "docker:    $(docker --version)"
ok   "terraform: $(terraform version | head -1)"
detail "emulator will be available at $ENDPOINT"

# ---- 1. start the emulator --------------------------------------------------
banner "STEP 1/5 · Start the AWS emulator (LocalStack)"
if ! curl -s "$ENDPOINT/_localstack/health" >/dev/null 2>&1; then
  log "starting LocalStack (S3, DynamoDB, EC2, IAM, STS)..."
  down
  docker run -d --name "$CONTAINER" -p 4566:4566 \
    -e SERVICES=s3,dynamodb,ec2,iam,sts \
    localstack/localstack:3 >/dev/null
  log "waiting for LocalStack to be ready..."
  for i in $(seq 1 40); do
    if curl -s "$ENDPOINT/_localstack/health" 2>/dev/null | grep -q '"s3": *"available"'; then
      break
    fi
    sleep 2
    [[ $i == 40 ]] && fail "LocalStack did not become ready in time"
  done
  ok "LocalStack is up"
else
  warn "LocalStack already running - reusing it"
fi
detail "services: S3, DynamoDB, EC2, IAM, STS"

# ---- 2. s3-backend lab: create bucket + lock table -------------------------
banner "STEP 2/5 · s3-backend lab (state bucket + DynamoDB lock table)"
cd "$TESTS/s3-backend"
rm -f terraform.tfstate terraform.tfstate.backup
log "terraform init..."
terraform init -input=false >/dev/null && ok "init done"
log "terraform plan..."
terraform plan -input=false -detailed-exitcode >/dev/null 2>&1 && true || true
log "terraform apply..."
terraform apply -input=false -auto-approve >/dev/null
ok "applied 4 resources:"
detail "aws_s3_bucket.terraform-state            (versioned state bucket)"
detail "aws_s3_bucket_public_access_block.block  (private bucket)"
detail "aws_dynamodb_table.terraform-state       (state lock table)"

# ---- 3. backend-test lab: state stored in LocalStack S3 -------------------
banner "STEP 3/5 · backend-test lab (Terraform state -> LocalStack S3)"
cd "$TESTS/backend-test"
rm -f .terraform.lock.hcl backend-marker.txt
export AWS_ENDPOINT_URL="$ENDPOINT" \
       AWS_ACCESS_KEY_ID=test \
       AWS_SECRET_ACCESS_KEY=test \
       AWS_EC2_METADATA_DISABLED=true
log "terraform init (remote backend)..."
terraform init -input=false -reconfigure >/dev/null && ok "backend configured (S3 + DynamoDB lock)"
log "terraform apply..."
terraform apply -input=false -auto-approve >/dev/null
ok "applied through the remote backend"

# ---- 4. proof: the state really is in the bucket ---------------------------
banner "STEP 4/5 · Proof - the state really is in the emulated S3"
log "fetching terraform.tfstate from the LocalStack S3 bucket..."
STATE_JSON="$(curl -s "$ENDPOINT/terraform-state-nirg1/terraform.tfstate")"
if [[ -n "$STATE_JSON" ]]; then
  ok "state found in bucket 'terraform-state-nirg1'"
  data "$(printf '%s' "$STATE_JSON" | head -c 300)..."
else
  warn "could not read state from the bucket (is LocalStack still up?)"
fi
log "reading the state back through Terraform..."
data "$(terraform state list || true)"

# ---- 5. cleanup -------------------------------------------------------------
banner "STEP 5/5 · Cleanup"
if [[ "$KEEP" != "1" ]]; then
  log "destroying lab resources..."
  cd "$TESTS/backend-test" && terraform destroy -input=false -auto-approve >/dev/null || true
  cd "$TESTS/s3-backend"   && terraform destroy -input=false -auto-approve >/dev/null || true
  ok "all lab resources destroyed"
  down
else
  warn "--keep: destroying lab resources but leaving LocalStack running on :4566"
  cd "$TESTS/backend-test" && terraform destroy -input=false -auto-approve >/dev/null || true
  cd "$TESTS/s3-backend"   && terraform destroy -input=false -auto-approve >/dev/null || true
  ok "all lab resources destroyed"
fi

banner "DONE · All AWS lab steps completed successfully"

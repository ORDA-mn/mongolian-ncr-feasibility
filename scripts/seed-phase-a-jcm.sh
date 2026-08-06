#!/usr/bin/env bash
# Phase A pre-seed — companion to STAKEHOLDER_DEMO_GUIDE_JCM.md.
#
# Seeds exactly the one organisation Phase A walks through live (registration
# -> DNA approval), so the ~20-minute demo timing (see that guide's
# "Suggested time budgets" section) can skip the ~5-7 min live registration
# click-through and jump straight into Phase B with an already-Active
# Project Developer org to submit the INF against.
#
# This does NOT replace demoing Phase A live when you have the full ~30-45
# min slot — for that, run against a freshly reseeded stack (so the org
# doesn't already exist) and walk through /registerCompany by hand as
# written. This script is only for the time-constrained path, or for
# recovering a demo where the live registration step failed partway.
#
# Seeds:
#   - Taishir Green Energy State-Owned JSC (Project Developer), the real
#     PD of JCM project MN007 (renamed from Bogd River Hydroelectric Power
#     Plant LLC during validation) — see STAKEHOLDER_DEMO_GUIDE_JCM.md
#     Phase A step 2 for the field values this mirrors.
#   - Its first Admin login, A. Duger (the real Managing Director
#     interviewed in MN007's validation report) — Phase A step 3.
#   - DNA-approves the org (PENDING -> ACTIVE) — Phase A steps 4-5.
#
# Deliberately NOT seeded (left for the live demo, per Phase A step 6):
#   - The "Add User" invite-form walkthrough. Do that live, on this
#     already-approved org, to show the Users/Roles model Phase B depends
#     on — it's a short, low-risk UI moment worth keeping live.
#
# Requires: curl, jq, docker (with the compose stack already up, and
# backend/services/provinces.csv already seeded with Zavkhan — see the
# registry's location seed, not this script's job to fix).
#
# Usage:
#   ROOT_PASSWORD='...' ./scripts/seed-phase-a-jcm.sh
#
# On success, prints the org's Admin login email and temp password so you
# can log in as A. Duger later in the demo without digging through
# `docker logs` yourself (see README_feasibility.md for the general
# temp-password recovery trick, in case you need it for a different user).

set -euo pipefail

BASE="http://localhost:3000/national"
CONTAINER="mongolian-national-carbon-registry-national-1"

ROOT_EMAIL="root@localhost.test"
ROOT_PASSWORD="${ROOT_PASSWORD:?Set ROOT_PASSWORD to the current root temp password (see: docker logs $CONTAINER | grep 'Temporary Password')}"

PD_ADMIN_EMAIL="a.duger@taishirenergy.mn"
PD_ADMIN_NAME="A. Duger"
PD_ADMIN_PHONE="+97699112233"
PD_ORG_NAME="Taishir Green Energy State-Owned JSC"
PD_TAX_ID="5010020"
PD_PAYMENT_ID="5020020"
PD_ORG_EMAIL="contact@taishirenergy.mn"
PD_ORG_PHONE="+97670001122"
PD_ORG_WEBSITE="https://taishirenergy.mn"
PD_ORG_ADDRESS="Uliastai, Zavkhan Province, Mongolia"
PD_ORG_PROVINCE="Zavkhan"

log() { echo "[seed-phase-a] $*" >&2; }
die() { echo "[seed-phase-a] ERROR: $*" >&2; exit 1; }

login() {
  curl -s -X POST "$BASE/auth/login" \
    -H "Content-Type: application/json" \
    -d "$(jq -n --arg u "$1" --arg p "$2" '{username:$u, password:$p}')" \
  | jq -r '.access_token // empty'
}

extract_temp_password() {
  local email="$1" attempt=0
  local pw=""
  while [ -z "$pw" ] && [ "$attempt" -lt 20 ]; do
    pw=$(docker logs "$CONTAINER" 2>&1 \
      | grep "Email disabled, printing payload instead" \
      | grep -F "\"sender\":\"$email\"" \
      | tail -1 \
      | grep -oE 'Temporary Password: [^ <]+' \
      | sed 's/Temporary Password: //')
    [ -z "$pw" ] && { sleep 1.5; attempt=$((attempt+1)); }
  done
  [ -n "$pw" ] || die "Could not find temp password for $email in docker logs"
  echo "$pw"
}

api() {
  # api METHOD PATH TOKEN JSON_BODY
  curl -s -X "$1" "$BASE$2" \
    -H "Content-Type: application/json" \
    -H "Authorization: Bearer $3" \
    -d "$4"
}

# --- 0. Root login ---
log "Logging in as root..."
ROOT_TOKEN=$(login "$ROOT_EMAIL" "$ROOT_PASSWORD")
[ -n "$ROOT_TOKEN" ] || die "Root login failed — check ROOT_PASSWORD against current docker logs"

# --- 1-3. Register the org + its first Admin user (Phase A steps 1-3) ---
log "Registering $PD_ORG_NAME (Project Developer)..."
REG_RESP=$(jq -n \
  --arg email "$PD_ADMIN_EMAIL" --arg name "$PD_ADMIN_NAME" --arg phone "$PD_ADMIN_PHONE" \
  --arg orgName "$PD_ORG_NAME" --arg taxId "$PD_TAX_ID" --arg paymentId "$PD_PAYMENT_ID" \
  --arg orgEmail "$PD_ORG_EMAIL" --arg orgPhone "$PD_ORG_PHONE" --arg website "$PD_ORG_WEBSITE" \
  --arg address "$PD_ORG_ADDRESS" --arg province "$PD_ORG_PROVINCE" \
  '{
    email: $email, role: "Admin", name: $name, phoneNo: $phone,
    company: {
      taxId: $taxId, paymentId: $paymentId, name: $orgName, email: $orgEmail,
      phoneNo: $orgPhone, website: $website, address: $address,
      country: "MN", companyRole: "PD", provinces: [$province]
    }
  }' \
  | curl -s -X POST "$BASE/user/register" -H "Content-Type: application/json" -d @-)
PD_ID=$(echo "$REG_RESP" | jq -r .data.companyId)
[ -n "$PD_ID" ] && [ "$PD_ID" != "null" ] || die "Org registration failed (duplicate org from a previous run? reseed the stack first): $REG_RESP"
log "Registered, companyId=$PD_ID (status: Pending)"

# --- 4-5. DNA approves the org (Phase A steps 4-5) ---
log "Approving $PD_ORG_NAME as DNA..."
APPROVE_RESP=$(api PUT "/organisation/approve?id=$PD_ID" "$ROOT_TOKEN" '{}')
echo "$APPROVE_RESP" | jq -e '.statusCode == 200' >/dev/null || die "Approve failed for company $PD_ID: $APPROVE_RESP"
log "Approved — status: Active"

log "Retrieving $PD_ADMIN_NAME's temp password from docker logs..."
PD_ADMIN_PW=$(extract_temp_password "$PD_ADMIN_EMAIL")

cat <<EOF

[seed-phase-a] Done. Phase A steps 1-5 are pre-seeded:

  Organisation : $PD_ORG_NAME (companyId=$PD_ID, status: Active)
  Admin login  : $PD_ADMIN_EMAIL
  Temp password: $PD_ADMIN_PW

For the ~20 min demo: skip the live /registerCompany walkthrough, narrate
Phase A steps 1-5 from this already-Active org instead (open it under
root -> Companies to show status=Active + the KYC badge), then still do
step 6 (Users -> Add User) live on it before moving into Phase B.

EOF

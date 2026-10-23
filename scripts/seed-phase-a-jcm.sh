#!/usr/bin/env bash
# Phase A pre-seed — companion to docs/STAKEHOLDER_DEMO_GUIDE_JCM.md.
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
#     Plant LLC during validation) — see docs/STAKEHOLDER_DEMO_GUIDE_JCM.md
#     Phase A step 2 for the field values this mirrors.
#   - Its first Admin login, A. Duger (the real Managing Director
#     interviewed in MN007's validation report) — Phase A step 3.
#   - Japan Quality Assurance Organization (Independent Certifier), the
#     real TPE (Third-Party Entity) that validated/verified MN007, with
#     its first Admin login, S. Hashizume (the real Team Leader named
#     throughout the guide's Validation/Verification Report steps) — see
#     Phase B step 1's "Select the independent certifiers" row, which
#     offers registering this exact org as an alternative to picking a
#     pre-seeded IC.
#   - DNA-approves both orgs (PENDING -> ACTIVE) — Phase A steps 4-5.
#
# Deliberately NOT seeded (left for the live demo, per Phase A step 6):
#   - The "Add User" invite-form walkthrough. Do that live, on the PD org,
#     to show the Users/Roles model Phase B depends on — it's a short,
#     low-risk UI moment worth keeping live.
#
# Requires: curl, jq, docker (with the compose stack already up, and
# backend/services/provinces.csv already seeded with Zavkhan — see the
# registry's location seed, not this script's job to fix).
#
# Usage:
#   ./scripts/seed-phase-a-jcm.sh
#   DEMO_PASSWORD='...' ./scripts/seed-phase-a-jcm.sh   # to override the default
#   SKIP_PD_ORG=1 ./scripts/seed-phase-a-jcm.sh         # leave the PD org
#                                                       # unregistered, so the
#                                                       # walkthrough can register
#                                                       # it through the public
#                                                       # form. See the flag's
#                                                       # comment further down.
#
# On success, prints the org's Admin login email and its (fixed, stable
# across reseeds) password so you can log in as A. Duger later in the demo.

set -euo pipefail

BASE="http://localhost:3000/national"
CONTAINER="mongolian-national-carbon-registry-national-1"
DB_CONTAINER="db"
DB_NAME="carbondev"
DB_USER="root"

ROOT_EMAIL="root@localhost.test"
DEMO_PASSWORD="${DEMO_PASSWORD:-Demo1234!}"

# Placeholder base64 payload for the three company-registration document
# uploads (state registration certificate, charter document, authorised
# representative decision), all required by organisation.dto.ts since the
# Chapter 8.6 registration alignment. Same constant as seed-demo-data.sh.
DEMO_DOC_B64="ZGVtbyBkb2N1bWVudCBwbGFjZWhvbGRlcg=="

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

IC_ADMIN_EMAIL="s.hashizume@jqa.jp"
IC_ADMIN_NAME="S. Hashizume"
IC_ADMIN_PHONE="+97611000041"
IC_ORG_NAME="Japan Quality Assurance Organization"
IC_TAX_ID="5010021"
IC_PAYMENT_ID="5020021"
IC_ORG_EMAIL="contact@jqa.jp"
IC_ORG_PHONE="+97611000040"
IC_ORG_WEBSITE="https://www.jqa.jp"
IC_ORG_ADDRESS="Ulaanbaatar, Mongolia"

log() { echo "[seed-phase-a] $*" >&2; }
die() { echo "[seed-phase-a] ERROR: $*" >&2; exit 1; }

login() {
  curl -s -X POST "$BASE/auth/login" \
    -H "Content-Type: application/json" \
    -d "$(jq -n --arg u "$1" --arg p "$2" '{username:$u, password:$p}')" \
  | jq -r '.access_token // empty'
}

# Overwrite a user's server-generated password with the fixed
# DEMO_PASSWORD, directly in Postgres. Passwords are stored in plaintext
# in this dev stack (ENCODE_PASSWORD unset), so this is a plain UPDATE.
set_fixed_password() {
  local email="$1"
  docker exec "$DB_CONTAINER" psql -U "$DB_USER" -d "$DB_NAME" -v ON_ERROR_STOP=1 -c \
    "UPDATE \"user\" SET password = '$DEMO_PASSWORD' WHERE email = '$email'" \
    >/dev/null || die "Failed to set fixed password for $email"
}

api() {
  # api METHOD PATH TOKEN JSON_BODY
  curl -s -X "$1" "$BASE$2" \
    -H "Content-Type: application/json" \
    -H "Authorization: Bearer $3" \
    -d "$4"
}

# register_and_approve ADMIN_EMAIL ADMIN_NAME ADMIN_PHONE ORG_NAME TAX_ID
#                       PAYMENT_ID ORG_EMAIL ORG_PHONE WEBSITE ADDRESS
#                       COMPANY_ROLE [PROVINCE]
# Registers the org + its first Admin user via /user/register (same
# single-call shortcut scripts/seed-demo-data-jcm.sh uses in place of the
# public two-step /registerCompany flow), then DNA-approves it and fixes
# its Admin's password to DEMO_PASSWORD. Echoes "companyId" on success.
register_and_approve() {
  local adminEmail="$1" adminName="$2" adminPhone="$3" orgName="$4" taxId="$5" \
        paymentId="$6" orgEmail="$7" orgPhone="$8" website="$9" address="${10}" \
        role="${11}" province="${12:-}"

  log "Registering $orgName ($role)..."
  local reg_resp company_json
  if [ -n "$province" ]; then
    company_json=$(jq -n \
      --arg taxId "$taxId" --arg paymentId "$paymentId" --arg orgName "$orgName" \
      --arg orgEmail "$orgEmail" --arg orgPhone "$orgPhone" --arg website "$website" \
      --arg address "$address" --arg role "$role" --arg province "$province" \
      --arg doc "$DEMO_DOC_B64" \
      '{taxId:$taxId, paymentId:$paymentId, name:$orgName, email:$orgEmail,
        phoneNo:$orgPhone, website:$website, address:$address, country:"MN",
        companyRole:$role, provinces:[$province],
        stateRegistrationCertificate:$doc, charterDocument:$doc,
        authorizedRepresentativeDecision:$doc}')
  else
    company_json=$(jq -n \
      --arg taxId "$taxId" --arg paymentId "$paymentId" --arg orgName "$orgName" \
      --arg orgEmail "$orgEmail" --arg orgPhone "$orgPhone" --arg website "$website" \
      --arg address "$address" --arg role "$role" \
      --arg doc "$DEMO_DOC_B64" \
      '{taxId:$taxId, paymentId:$paymentId, name:$orgName, email:$orgEmail,
        phoneNo:$orgPhone, website:$website, address:$address, country:"MN",
        companyRole:$role,
        stateRegistrationCertificate:$doc, charterDocument:$doc,
        authorizedRepresentativeDecision:$doc}')
  fi
  # position + the three declaration flags are required on the
  # self-registration path since docs/DEVELOPMENT_LOG.md Phase 5 (Chapter 8.6
  # alignment) — seed data supplies demo-appropriate defaults.
  reg_resp=$(jq -n \
    --arg email "$adminEmail" --arg name "$adminName" --arg phone "$adminPhone" \
    --argjson company "$company_json" \
    '{email:$email, role:"Admin", name:$name, phoneNo:$phone, position:"Admin",
      amlDeclarationAccepted:true, conflictOfInterestAccepted:true,
      termsAccepted:true, company:$company}' \
    | curl -s -X POST "$BASE/user/register" -H "Content-Type: application/json" -d @-)
  local id
  id=$(echo "$reg_resp" | jq -r .data.companyId)
  [ -n "$id" ] && [ "$id" != "null" ] || die "Org registration failed for $orgName (duplicate org from a previous run? reseed the stack first): $reg_resp"
  log "Registered $orgName, companyId=$id (status: Pending)"

  log "Approving $orgName as DNA..."
  local approve_resp
  approve_resp=$(api PUT "/organisation/approve?id=$id" "$ROOT_TOKEN" '{}')
  echo "$approve_resp" | jq -e '.statusCode == 200' >/dev/null || die "Approve failed for company $id: $approve_resp"
  log "Approved $orgName — status: Active"

  set_fixed_password "$adminEmail"

  echo "$id"
}

# --- 0. Root login ---
log "Setting root's password to the fixed DEMO_PASSWORD..."
set_fixed_password "$ROOT_EMAIL"
log "Logging in as root..."
ROOT_TOKEN=$(login "$ROOT_EMAIL" "$DEMO_PASSWORD")
[ -n "$ROOT_TOKEN" ] || die "Root login failed"

# --- 1-5. Register + DNA-approve the PD org (Phase A steps 1-5) ---
#
# SKIP_PD_ORG=1 leaves the PD organisation unregistered.
#
# It exists for walking through organisation admission live: registering this
# exact organisation through the public form at /registerCompany and then
# approving it as the authority — which is precisely what this block does for
# you, invisibly and in advance. With the org already Active that walkthrough
# cannot be done at all: taxId and both emails are uniqueness-checked server
# side and SUBMIT fails with a 400.
#
# A flag rather than a deletion, because the normal path this script exists to
# serve — docs/STAKEHOLDER_DEMO_GUIDE_JCM.md Phase A — still wants the org
# pre-seeded and Active. Default is unchanged behaviour.
#
# The IC block below is deliberately NOT guarded: admission does not touch it
# and the later stages of the demo need JQA present and Active.
if [ "${SKIP_PD_ORG:-0}" = "1" ]; then
  log "SKIP_PD_ORG=1 — leaving $PD_ORG_NAME unregistered (register it through the public form)"
  PD_ID="(not registered — SKIP_PD_ORG=1)"
else
  PD_ID=$(register_and_approve \
    "$PD_ADMIN_EMAIL" "$PD_ADMIN_NAME" "$PD_ADMIN_PHONE" "$PD_ORG_NAME" "$PD_TAX_ID" \
    "$PD_PAYMENT_ID" "$PD_ORG_EMAIL" "$PD_ORG_PHONE" "$PD_ORG_WEBSITE" "$PD_ORG_ADDRESS" \
    "PD" "$PD_ORG_PROVINCE")
fi

# --- Register + DNA-approve the IC org (Phase B step 1's IC alternative) ---
IC_ID=$(register_and_approve \
  "$IC_ADMIN_EMAIL" "$IC_ADMIN_NAME" "$IC_ADMIN_PHONE" "$IC_ORG_NAME" "$IC_TAX_ID" \
  "$IC_PAYMENT_ID" "$IC_ORG_EMAIL" "$IC_ORG_PHONE" "$IC_ORG_WEBSITE" "$IC_ORG_ADDRESS" \
  "IC")

cat <<EOF

[seed-phase-a] Done.

  Organisation : $PD_ORG_NAME (companyId=$PD_ID)
  Admin login  : $PD_ADMIN_EMAIL
  Password     : $DEMO_PASSWORD

  Organisation : $IC_ORG_NAME (companyId=$IC_ID)
  Admin login  : $IC_ADMIN_EMAIL
  Password     : $DEMO_PASSWORD

For the ~20 min demo: skip the live /registerCompany walkthrough, narrate
Phase A steps 1-5 from the already-Active PD org instead (open it under
root -> Companies to show status=Active + the KYC badge), then still do
step 6 (Users -> Add User) live on it before moving into Phase B. In
Phase B step 1, pick "$IC_ORG_NAME" from the independent certifiers
dropdown instead of registering it live.

EOF

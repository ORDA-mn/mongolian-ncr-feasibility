#!/usr/bin/env bash
# Phase 0 demo data seed script (see PLAN.md).
#
# Scripts the existing single-record REST API (no bulk-import mechanism
# exists in this codebase) to populate realistic Mongolia-context demo
# data through the REAL, current project system: `documentManagement`
# (INF -> PDD -> Validation -> Authorisation -> Monitoring ->
# Verification -> credit issuance), NOT the legacy `programme.controller.ts`
# system (confirmed dead code left over from a "Programmes renamed to
# Project" rename — see PLAN.md and TODO.md).
#
# Populates: two Project Developer orgs, one Independent Certifier org,
# one project carried through the full real approval chain to issued
# credits, one completed domestic transfer between the two developers, and
# a Ministry (AUTHORITY_SECONDARY) user on root's DNA company for the
# Tier 3 dual-sig demo.
# Verified end-to-end (manually, step by step) to correctly populate the
# Dashboard, Project Details, Credits, and AEF Reports pages via the
# ledger -> background-replicator -> Postgres pipeline.
#
# Requires: curl, jq, docker (with the compose stack already up).
#
# Root's temp password is regenerated on every `docker compose down -v`
# (see docker logs national for "Email disabled, printing payload
# instead"). Pass the current one via ROOT_PASSWORD.
#
# IMPORTANT: run this against a freshly reseeded stack (`docker compose
# down -v && docker compose up -d`) — the `documentManagement/verify`
# calls below reference hardcoded numeric document ids (1=INF, 2=PDD,
# 3=VALIDATION, 4=MONITORING, 5=VERIFICATION), which only line up if this
# is the very first project/document sequence created since the DB was
# last wiped.
#
# Usage:
#   ROOT_PASSWORD='...' ./scripts/seed-demo-data.sh

set -euo pipefail

BASE="http://localhost:3000/national"
CONTAINER="mongolian-national-carbon-registry-national-1"
REPLICATOR_CONTAINER="mongolian-national-carbon-registry-replicator-1"

ROOT_EMAIL="root@localhost.test"
ROOT_PASSWORD="${ROOT_PASSWORD:?Set ROOT_PASSWORD to the current root temp password (see: docker logs $CONTAINER | grep 'Temporary Password')}"

log() { echo "[seed] $*" >&2; }
die() { echo "[seed] ERROR: $*" >&2; exit 1; }

# Known flake (see README_feasibility.md): the replicator container can
# start querying the ledger DB before `national` has finished creating
# its tables, hits repeated "relation ... does not exist" errors, and its
# replication loop dies while the container itself stays "Up" — silently
# starving every read (project/document state) this script depends on.
# Unconditionally restarting it here costs a few seconds but has proven
# to reliably clear the flake, so every run pays that cost instead of
# only the runs that happen to hit it.
log "Restarting replicator container to clear the known startup-ordering flake..."
docker restart "$REPLICATOR_CONTAINER" >/dev/null
sleep 5

login() {
  curl -s -X POST "$BASE/auth/login" \
    -H "Content-Type: application/json" \
    -d "$(jq -n --arg u "$1" --arg p "$2" '{username:$u, password:$p}')" \
  | jq -r '.access_token // empty'
}

# Extract a user's auto-generated temp password from the national
# container's console log. Emails are disabled in this dev setup, so the
# temp password is only recoverable this way (see async-operations-
# database.service.ts's disabled-email logging, added in a3a327dbd).
extract_temp_password() {
  local email="$1" attempt=0
  local pw=""
  while [ -z "$pw" ] && [ "$attempt" -lt 10 ]; do
    pw=$(docker logs "$CONTAINER" 2>&1 \
      | grep "Email disabled, printing payload instead" \
      | grep -F "\"sender\":\"$email\"" \
      | tail -1 \
      | grep -oE 'Temporary Password: [^ <]+' \
      | sed 's/Temporary Password: //')
    [ -z "$pw" ] && { sleep 1; attempt=$((attempt+1)); }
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

register_org() {
  # register_org ADMIN_EMAIL ADMIN_NAME PHONE ORG_NAME TAX_ID ORG_EMAIL COMPANY_ROLE
  jq -n \
    --arg adminEmail "$1" --arg adminName "$2" --arg phone "$3" \
    --arg orgName "$4" --arg taxId "$5" --arg orgEmail "$6" --arg role "$7" \
    '{
      email: $adminEmail, role: "Admin", name: $adminName, phoneNo: $phone,
      company: {
        taxId: $taxId, paymentId: $taxId, name: $orgName, email: $orgEmail,
        phoneNo: $phone, website: "https://example.mn",
        address: "Ulaanbaatar, Mongolia", country: "MN", companyRole: $role
      }
    }' \
  | curl -s -X POST "$BASE/user/register" -H "Content-Type: application/json" -d @-
}

# --- 0. Root login ---
log "Logging in as root..."
ROOT_TOKEN=$(login "$ROOT_EMAIL" "$ROOT_PASSWORD")
[ -n "$ROOT_TOKEN" ] || die "Root login failed — check ROOT_PASSWORD against current docker logs"

# --- 1. Register + approve organisations ---
log "Registering Erdenet Solar LLC (Project Developer)..."
PD1_REG=$(register_org "bat-erdene@erdenetsolar.mn" "B. Bat-Erdene" "+97611000000" \
  "Erdenet Solar LLC" "5010001" "contact@erdenetsolar.mn" "PD")
PD1_ID=$(echo "$PD1_REG" | jq -r .data.companyId)
[ -n "$PD1_ID" ] && [ "$PD1_ID" != "null" ] || die "PD1 registration failed: $PD1_REG"

log "Registering Steppe Verification Services (Independent Certifier)..."
IC_REG=$(register_org "tuya@steppeverify.mn" "G. Tuya" "+97611000001" \
  "Steppe Verification Services" "5010002" "contact@steppeverify.mn" "IC")
IC_ID=$(echo "$IC_REG" | jq -r .data.companyId)
[ -n "$IC_ID" ] && [ "$IC_ID" != "null" ] || die "IC registration failed: $IC_REG"

log "Registering Khangai Energy Partners LLC (Project Developer, transfer recipient)..."
PD2_REG=$(register_org "n.oyunaa@khangaienergy.mn" "N. Oyunaa" "+97611000002" \
  "Khangai Energy Partners LLC" "5010003" "contact@khangaienergy.mn" "PD")
PD2_ID=$(echo "$PD2_REG" | jq -r .data.companyId)
[ -n "$PD2_ID" ] && [ "$PD2_ID" != "null" ] || die "PD2 registration failed: $PD2_REG"

log "Approving organisations (PD1=$PD1_ID, IC=$IC_ID, PD2=$PD2_ID)..."
for id in "$PD1_ID" "$IC_ID" "$PD2_ID"; do
  resp=$(api PUT "/organisation/approve?id=$id" "$ROOT_TOKEN" '{}')
  echo "$resp" | jq -e '.statusCode == 200' >/dev/null || die "Approve failed for company $id: $resp"
done

PD1_PW=$(extract_temp_password "bat-erdene@erdenetsolar.mn")
PD2_PW=$(extract_temp_password "n.oyunaa@khangaienergy.mn")
IC_PW=$(extract_temp_password "tuya@steppeverify.mn")
log "Org admin temp passwords retrieved."

PD1_TOKEN=$(login "bat-erdene@erdenetsolar.mn" "$PD1_PW")
[ -n "$PD1_TOKEN" ] || die "PD1 login failed"
IC_TOKEN=$(login "tuya@steppeverify.mn" "$IC_PW")
[ -n "$IC_TOKEN" ] || die "IC login failed"

# --- 2. INF (Initial Notification Form) ---
log "Submitting INF (Erdenet Solar Power JCM Project)..."
INF_RESP=$(api POST "/documentManagement/add" "$PD1_TOKEN" '{
  "documentType": "INF",
  "data": {
    "title": "Erdenet Solar Power JCM Project (INF)",
    "independentCertifiers": ['"$IC_ID"'],
    "sectoralScope": "ENERGY_INDUSTRIES",
    "sector": "ENERGY"
  }
}')
PROJECT_REF_ID=$(echo "$INF_RESP" | jq -r .data.refId)
[ -n "$PROJECT_REF_ID" ] && [ "$PROJECT_REF_ID" != "null" ] || die "INF submission failed: $INF_RESP"
log "Project created: refId=$PROJECT_REF_ID"
sleep 3

# --- 3. Approve INF (DNA) ---
log "Approving INF as DNA..."
api POST "/documentManagement/verify" "$ROOT_TOKEN" '{"refId":1,"remarks":"Approved for demo","action":"DNA_APPROVED"}' \
  | jq -e '.statusCode == 200' >/dev/null || die "INF approval failed"
sleep 3

# --- 4. PDD (Project Design Document) ---
log "Submitting PDD..."
PDD_RESP=$(api POST "/documentManagement/add" "$PD1_TOKEN" '{
  "projectRefId": "'"$PROJECT_REF_ID"'",
  "documentType": "PDD",
  "data": {
    "applicationOfMethodology": {
      "netGHGEmissionReductions": { "totalNetEmissionReductions": 5000 }
    }
  }
}')
echo "$PDD_RESP" | jq -e '.statusCode == 200' >/dev/null || die "PDD submission failed: $PDD_RESP"
sleep 3

log "Approving PDD as IC, then DNA..."
api POST "/documentManagement/verify" "$IC_TOKEN" '{"refId":2,"remarks":"Looks good","action":"IC_APPROVED"}' \
  | jq -e '.statusCode == 200' >/dev/null || die "PDD IC approval failed"
sleep 2
api POST "/documentManagement/verify" "$ROOT_TOKEN" '{"refId":2,"remarks":"Approved","action":"DNA_APPROVED"}' \
  | jq -e '.statusCode == 200' >/dev/null || die "PDD DNA approval failed"
sleep 3

# --- 5. Validation report (IC) -> Authorisation (DNA) ---
log "Submitting validation report..."
VAL_RESP=$(api POST "/documentManagement/add" "$IC_TOKEN" '{
  "projectRefId": "'"$PROJECT_REF_ID"'",
  "documentType": "VALIDATION",
  "data": {
    "ghgProjectDescription": { "totalNetEmissionReductions": 5000 }
  }
}')
echo "$VAL_RESP" | jq -e '.statusCode == 200' >/dev/null || die "Validation report submission failed: $VAL_RESP"
sleep 3

log "Approving validation report as DNA (this authorises the project and generates the LoA)..."
api POST "/documentManagement/verify" "$ROOT_TOKEN" '{"refId":3,"remarks":"Approved for authorisation","action":"DNA_APPROVED"}' \
  | jq -e '.statusCode == 200' >/dev/null || die "Validation report DNA approval failed"
sleep 3

# --- 6. Monitoring report (PD) -> Verification report (IC) -> credit issuance (DNA) ---
VINTAGE_TS=$(( $(date -j -f "%Y-%m-%d" "2026-01-01" "+%s" 2>/dev/null || date -d "2026-01-01" "+%s") * 1000 ))

log "Submitting monitoring report (4500 credits)..."
MON_RESP=$(api POST "/documentManagement/add" "$PD1_TOKEN" '{
  "projectRefId": "'"$PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "calcEmissionReductions": {
      "netGHGEmissionReductions": {
        "yearlyGHGEmissionReductions": [
          { "vintage": "'"$VINTAGE_TS"'", "netEmissionReductions": "4500" }
        ]
      }
    }
  }
}')
echo "$MON_RESP" | jq -e '.statusCode == 200' >/dev/null || die "Monitoring report submission failed: $MON_RESP"
sleep 3

log "Approving monitoring report as IC..."
api POST "/documentManagement/verify" "$IC_TOKEN" '{"refId":4,"remarks":"Monitoring verified","action":"IC_APPROVED"}' \
  | jq -e '.statusCode == 200' >/dev/null || die "Monitoring report IC approval failed"
sleep 3

log "Submitting verification report (4500 credits)..."
VER_RESP=$(api POST "/documentManagement/add" "$IC_TOKEN" '{
  "projectRefId": "'"$PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "ghgProjectDescription": {
      "estimatedNetEmissionReductions": [
        { "vintage": "'"$VINTAGE_TS"'", "netEmissionReductions": "4500" }
      ]
    }
  }
}')
echo "$VER_RESP" | jq -e '.statusCode == 200' >/dev/null || die "Verification report submission failed: $VER_RESP"
sleep 3

log "Approving verification report as DNA (this issues the credits)..."
api POST "/documentManagement/verify" "$ROOT_TOKEN" '{"refId":5,"remarks":"Verification approved, issue credits","action":"DNA_APPROVED"}' \
  | jq -e '.statusCode == 200' >/dev/null || die "Verification report DNA approval failed"
sleep 4

# --- 7. Domestic transfer (PD1 -> PD2) ---
log "Requesting transfer of 1000 credits to Khangai Energy Partners..."
TRANSFER_RESP=$(api POST "/creditTransactionsManagement/transfer" "$PD1_TOKEN" '{
  "receiverOrgId": '"$PD2_ID"',
  "blockId": "CA0NNN-MN-XX-1-1",
  "amount": 1000
}')
echo "$TRANSFER_RESP" | jq -e '.statusCode == 200' >/dev/null || die "Transfer failed: $TRANSFER_RESP"
log "Transfer completed."

# --- 8. Cross-border ITMO transfer + Corresponding Adjustment (CA) demo
# — see PLAN.md's Corresponding Adjustment correction note (Phase 2/3).
# Root needs the AUTHORITY_PRIMARY designation to sign off Tier 3/4
# dual-signature gates (Phase 1's approval-gate mockup); no seed-script
# support exists yet for assigning designations through the API (see
# README_feasibility.md), so this is set directly via psql, same as the
# manual step documented there.
log "Granting root the AUTHORITY_PRIMARY designation (for CA/dual-sig demo)..."
docker exec db psql -U root -d carbondev -c \
  "UPDATE \"user\" SET designation = 'AUTHORITY_PRIMARY' WHERE email = '$ROOT_EMAIL'" \
  >/dev/null || die "Failed to set root's designation"
# designation flows through the JWT payload, not a live DB lookup per
# request — the token from the top-of-script login is now stale and
# would fail approvalGate/signoff's designation check. Re-login to pick
# up the fresh claim.
ROOT_TOKEN=$(login "$ROOT_EMAIL" "$ROOT_PASSWORD")
[ -n "$ROOT_TOKEN" ] || die "Root re-login (post-designation) failed"

# --- 8b. Ministry (AUTHORITY_SECONDARY) user, for the Tier 3 dual-sig demo
# — no second DNA org can be registered (root's company already fills the
# DNA slot), so the Ministry user is added as a second user on that same
# company via `user/add` with designation: AUTHORITY_SECONDARY.
MECC_EMAIL="d.narantsetseg@mecc.gov.mn"
log "Adding Ministry of Environment and Climate Change user (AUTHORITY_SECONDARY)..."
MECC_RESP=$(api POST "/user/add" "$ROOT_TOKEN" '{
  "email": "'"$MECC_EMAIL"'",
  "role": "Admin",
  "name": "D. Narantsetseg",
  "phoneNo": "+97611000010",
  "designation": "AUTHORITY_SECONDARY"
}')
echo "$MECC_RESP" | jq -e '.statusCode == 201' >/dev/null || die "Ministry user creation failed: $MECC_RESP"
MECC_PW=$(extract_temp_password "$MECC_EMAIL")
log "Ministry user created: $MECC_EMAIL / $MECC_PW"

log "Requesting a cross-border ITMO transfer (500 credits) to Japan (JCM)..."
INTL_TRANSFER_RESP=$(api POST "/creditTransactionsManagement/internationalTransferRequest" "$PD1_TOKEN" '{
  "blockId": "CA0NNN-MN-XX-1-1",
  "amount": 500,
  "country": "JP",
  "organizationName": "JCM Secretariat / METI"
}')
echo "$INTL_TRANSFER_RESP" | jq -e '.statusCode == 200' >/dev/null || die "International transfer request failed: $INTL_TRANSFER_RESP"
INTL_TRANSFER_ID=$(echo "$INTL_TRANSFER_RESP" | jq -r .data.id)
log "International transfer request created (id=$INTL_TRANSFER_ID)."

log "Signing Tier 3 (net transfer volume) as root (Primary)..."
SIGNOFF_RESP=$(api POST "/approvalGate/signoff" "$ROOT_TOKEN" '{
  "targetType": "INTERNATIONAL_TRANSFER",
  "targetRef": "'"$INTL_TRANSFER_ID"'",
  "signoffRole": "PRIMARY"
}')
echo "$SIGNOFF_RESP" | jq -e '.primarySigned == true' >/dev/null || die "Tier 3 Primary signoff failed: $SIGNOFF_RESP"
log "(Left PENDING intentionally: complete live via DEMO_GUIDE.md — log in as"
log " $MECC_EMAIL and sign Tier 3 as Secondary too, then the DNA can Accept — which is"
log " what fires the Tier 4 CA/ring-fence check and creates the Corresponding Adjustment"
log " register entry.)"

log ""
log "=== Seed complete ==="
log "Project: refId=$PROJECT_REF_ID (Erdenet Solar Power JCM Project)"
log "Erdenet Solar LLC (PD, id=$PD1_ID): admin bat-erdene@erdenetsolar.mn / $PD1_PW"
log "Khangai Energy Partners LLC (PD, id=$PD2_ID): admin n.oyunaa@khangaienergy.mn / $PD2_PW"
log "Steppe Verification Services (IC, id=$IC_ID): admin tuya@steppeverify.mn / $IC_PW"
log "Ministry of Environment and Climate Change (AUTHORITY_SECONDARY): $MECC_EMAIL / $MECC_PW"
log "Credit balance: Erdenet Solar 3500 (500 reserved pending international transfer), Khangai Energy 1000"

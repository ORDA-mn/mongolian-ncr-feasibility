#!/usr/bin/env bash
# Phase 0 demo data seed script (see PLAN.md).
#
# Scripts the existing single-record REST API (no bulk-import mechanism
# exists in this codebase) to populate realistic Mongolia-context demo
# data: two Project Developer orgs, one Independent Certifier org, one
# authorised programme with issued ITMO credits, and one completed
# domestic transfer between the two developers.
#
# Requires: curl, jq, docker (with the compose stack already up).
#
# Root's temp password is regenerated on every `docker compose down -v`
# (see docker logs national for "Email disabled, printing payload
# instead"). Pass the current one via ROOT_PASSWORD.
#
# Usage:
#   ROOT_PASSWORD='...' ./scripts/seed-demo-data.sh

set -euo pipefail

BASE="http://localhost:3000/national"
CONTAINER="mongolian-national-carbon-registry-national-1"

ROOT_EMAIL="root@localhost.test"
ROOT_PASSWORD="${ROOT_PASSWORD:?Set ROOT_PASSWORD to the current root temp password (see: docker logs $CONTAINER | grep 'Temporary Password')}"

log() { echo "[seed] $*" >&2; }
die() { echo "[seed] ERROR: $*" >&2; exit 1; }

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
        address: "Ulaanbaatar, Mongolia", country: "MN", companyRole: $role,
        logo: "placeholder-logo"
      }
    }' \
  | curl -s -X POST "$BASE/user/register" -H "Content-Type: application/json" -d @-
}

pdf_data_uri() {
  echo "data:application/pdf;base64,$(printf '%s' "$1" | base64)"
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
log "Org admin temp passwords retrieved."

# --- 2. Create programme (as PD1) ---
log "Logging in as Erdenet Solar admin..."
PD1_TOKEN=$(login "bat-erdene@erdenetsolar.mn" "$PD1_PW")
[ -n "$PD1_TOKEN" ] || die "PD1 login failed"

START_TS=$(( $(date -j -f "%Y-%m-%d" "2026-08-01" "+%s" 2>/dev/null || date -d "2026-08-01" "+%s") * 1000 ))
END_TS=$(( $(date -j -f "%Y-%m-%d" "2027-08-01" "+%s" 2>/dev/null || date -d "2027-08-01" "+%s") * 1000 ))
DESIGN_DOC=$(pdf_data_uri "Placeholder Design Document - Erdenet Solar Power JCM Project - Mongolia NCR Demo")

log "Creating programme (Erdenet Solar Power JCM Project)..."
CREATE_BODY=$(jq -n --argjson start "$START_TS" --argjson end "$END_TS" --arg doc "$DESIGN_DOC" '{
  title: "Erdenet Solar Power JCM Project",
  externalId: "JCM-MN-001",
  sectoralScope: "2",
  sector: "Energy",
  startTime: $start,
  endTime: $end,
  proponentTaxVatId: ["5010001"],
  article6trade: true,
  proponentPercentage: [100],
  creditUnit: "ITMO",
  designDocument: $doc,
  programmeProperties: {
    estimatedProgrammeCostUSD: 500000,
    sourceOfFunding: "BoardSourceFunding",
    geographicalLocation: ["Orkhon"],
    greenHouseGasses: [0]
  },
  creditEst: 5000,
  environmentalAssessmentRegistrationNo: "EIA-2026-001"
}')
CREATE_RESP=$(api POST "/programme/create" "$PD1_TOKEN" "$CREATE_BODY")
PROGRAMME_ID=$(echo "$CREATE_RESP" | jq -r .programmeId)
[ -n "$PROGRAMME_ID" ] && [ "$PROGRAMME_ID" != "null" ] || die "Programme create failed: $CREATE_RESP"
log "Programme created: $PROGRAMME_ID"
# The programme table is populated via an async ledger-replicator process
# that polls roughly once per second (see docker logs replicator); allow
# it to catch up before querying/mutating the programme further.
sleep 3

# --- 3. Approve design doc -> add methodology doc (auto-accepted, moves to Approved) ---
log "Accepting design document..."
DOCS=$(api POST "/programme/queryDocs" "$ROOT_TOKEN" "$(jq -n --arg pid "$PROGRAMME_ID" '{page:1,size:10,filterAnd:[{key:"programmeId",operation:"=",value:$pid}]}')")
DESIGN_DOC_ID=$(echo "$DOCS" | jq -r '.data[] | select(.type == "0") | .id')
api POST "/programme/docAction" "$ROOT_TOKEN" "$(jq -n --argjson id "$DESIGN_DOC_ID" '{id:$id, status:"Accepted"}')" >/dev/null

log "Adding methodology document (auto-accepted by DNA, moves programme to Approved)..."
METH_DOC=$(pdf_data_uri "Placeholder Methodology Document - Mongolia NCR Demo")
api POST "/programme/addDocument" "$ROOT_TOKEN" "$(jq -n --arg doc "$METH_DOC" --arg pid "$PROGRAMME_ID" '{data:$doc, programmeId:$pid, type:"1"}')" >/dev/null

# --- 4. Authorize ---
# Note: adding the methodology document (previous step) already triggers
# authorization as a side effect when done by the DNA, so this call is
# usually a no-op that fails with "already been authorised" — tolerate
# that specific case rather than treating it as an error.
log "Authorizing programme..."
AUTH_RESP=$(api PUT "/programme/authorize" "$ROOT_TOKEN" "$(jq -n --arg pid "$PROGRAMME_ID" '{programmeId:$pid}')")
if echo "$AUTH_RESP" | jq -e '.data.currentStage == "Authorised"' >/dev/null 2>&1; then
  log "Programme authorised."
elif echo "$AUTH_RESP" | jq -e '.message == "This project has already been authorised"' >/dev/null 2>&1; then
  log "Programme was already authorised (side effect of methodology doc approval)."
else
  die "Authorize failed: $AUTH_RESP"
fi
sleep 3

# --- 5. NDC mitigation action -> monitoring report -> verification report ---
log "Adding NDC mitigation action..."
NDC_RESP=$(api POST "/programme/addNDCAction" "$ROOT_TOKEN" "$(jq -n --arg pid "$PROGRAMME_ID" '{
  programmeId: $pid, action: "mitigation", methodology: "AMS-I.D",
  typeOfMitigation: "Solar", subTypeOfMitigation: "SolarThermalPower",
  ndcFinancing: { userEstimatedCredits: 5000 }
}')")
ACTION_ID=$(echo "$NDC_RESP" | jq -r .data.id)
[ -n "$ACTION_ID" ] && [ "$ACTION_ID" != "null" ] || die "addNDCAction failed: $NDC_RESP"
log "NDC action created: $ACTION_ID"

log "Adding monitoring report..."
MON_DOC=$(pdf_data_uri "Placeholder Monitoring Report - Mongolia NCR Demo")
api POST "/programme/addDocument" "$ROOT_TOKEN" "$(jq -n --arg doc "$MON_DOC" --arg pid "$PROGRAMME_ID" --arg aid "$ACTION_ID" '{data:$doc, programmeId:$pid, type:"2", actionId:$aid}')" >/dev/null

log "Adding verification report..."
VER_DOC=$(pdf_data_uri "Placeholder Verification Report - Mongolia NCR Demo")
api POST "/programme/addDocument" "$ROOT_TOKEN" "$(jq -n --arg doc "$VER_DOC" --arg pid "$PROGRAMME_ID" --arg aid "$ACTION_ID" '{data:$doc, programmeId:$pid, type:"3", actionId:$aid}')" >/dev/null

# --- 6. Issue credits ---
log "Issuing 4500 credits..."
ISSUE_RESP=$(api PUT "/programme/issue" "$ROOT_TOKEN" "$(jq -n --arg pid "$PROGRAMME_ID" --arg aid "$ACTION_ID" '{
  programmeId: $pid,
  issueAmount: [{actionId: $aid, issueCredit: 4500}],
  comment: "Initial credit issuance for Erdenet Solar Power JCM Project"
}')")
CREDIT_BALANCE=$(echo "$ISSUE_RESP" | jq -r .data.creditBalance)
[ "$CREDIT_BALANCE" = "4500" ] || die "Issue failed or unexpected balance: $ISSUE_RESP"
SERIAL_NO=$(echo "$ISSUE_RESP" | jq -r .data.serialNo)
log "Credits issued. Balance: $CREDIT_BALANCE. Serial number: $SERIAL_NO"

# --- 7. Domestic transfer (PD1 -> PD2) ---
log "Requesting transfer of 1000 credits to Khangai Energy Partners..."
TRANSFER_RESP=$(api POST "/programme/transferRequest" "$PD1_TOKEN" "$(jq -n --arg pid "$PROGRAMME_ID" --argjson from "$PD1_ID" --argjson to "$PD2_ID" '{
  programmeId: $pid, fromCompanyIds: [$from], toCompanyId: $to, companyCredit: [1000],
  comment: "Domestic transfer demo - Erdenet Solar to Khangai Energy Partners"
}')")
TRANSFER_STATUS=$(echo "$TRANSFER_RESP" | jq -r .data.creditTransferred[0])
[ "$TRANSFER_STATUS" = "1000" ] || die "Transfer request failed: $TRANSFER_RESP"
log "Transfer completed (auto-approved)."

log ""
log "=== Seed complete ==="
log "Programme: $PROGRAMME_ID ($SERIAL_NO)"
log "Erdenet Solar LLC (PD, id=$PD1_ID): admin bat-erdene@erdenetsolar.mn / $PD1_PW"
log "Khangai Energy Partners LLC (PD, id=$PD2_ID): admin n.oyunaa@khangaienergy.mn / $PD2_PW"
log "Steppe Verification Services (IC, id=$IC_ID)"
log "Credit balance: Erdenet Solar 3500, Khangai Energy 1000"

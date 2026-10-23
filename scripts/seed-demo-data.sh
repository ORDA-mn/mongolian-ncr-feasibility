#!/usr/bin/env bash
# Phase 0 demo data seed script (see docs/DEVELOPMENT_LOG.md).
#
# Scripts the existing single-record REST API (no bulk-import mechanism
# exists in this codebase) to populate the demo stack's shared
# prerequisites: organisations, national-account withholding rates, and
# the two-person authority setup the Tier 3 dual-signature gate needs.
#
# Populates: one Project Developer org (a domestic transfer recipient),
# one Independent Certifier org, the two Ministry orgs (MECC and MoED),
# the §8.5.2 withholding percentages, root's AUTHORITY_PRIMARY
# designation, and a Ministry (AUTHORITY_SECONDARY) user for the Tier 3
# dual-sig demo.
#
# NO PROJECTS ARE SEEDED HERE. This script used to carry one entirely
# fictional project — "Erdenet Solar Power JCM Project", developer
# "Erdenet Solar LLC" — through the full INF -> PDD -> Validation ->
# Authorisation -> Monitoring -> Verification -> issuance chain, and to
# replay both the domestic and the cross-border transfer against its
# credits. The JCM secretariat's review of the demo flagged that the
# registry's public project list was showing JCM projects that "are still
# not correct": a project titled "JCM Project", marked AUTHORISED with
# credits issued, that appears in no JCM project summary in
# context/jcm-mongolia-projects/ and therefore exists in no JCM registry.
# It has been removed. Every project in this registry is now a real,
# publicly-published JCM Mongolia project seeded by
# scripts/seed-demo-data-jcm.sh, and both transfers are replayed there
# against MN006 (Introduction of 15MW Solar Power System near New
# Airport, Tenuun Gerel Construction LLC).
#
# The withholding config and the authority setup below must still run
# BEFORE that script: withholding percentages only apply to issuances
# that happen after they are configured, and the cross-border transfer
# there is signed with root's AUTHORITY_PRIMARY designation granted here.
#
# Requires: curl, jq, docker (with the compose stack already up).
#
# All demo users (root included) get their password forced to a known,
# fixed value right after creation (see set_fixed_password() below),
# instead of relying on the server's randomly-generated temp password.
# This keeps credentials stable across `docker compose down -v` reseeds,
# so they don't need to be redistributed to stakeholders on every
# redeploy. Override the default via DEMO_PASSWORD.
#
# IMPORTANT: run this against a freshly reseeded stack (`docker compose
# down -v && docker compose up -d`) — organisation registration rejects
# duplicate tax IDs and admin emails, so a second run against a live
# stack fails at the first register_org() call.
#
# Usage:
#   ./scripts/seed-demo-data.sh
#   DEMO_PASSWORD='...' ./scripts/seed-demo-data.sh   # to override the default

set -euo pipefail

BASE="http://localhost:3000/national"
CONTAINER="mongolian-national-carbon-registry-national-1"
REPLICATOR_CONTAINER="mongolian-national-carbon-registry-replicator-1"
DB_CONTAINER="db"
DB_NAME="carbondev"
DB_USER="root"

ROOT_EMAIL="root@localhost.test"
DEMO_PASSWORD="${DEMO_PASSWORD:-Demo1234!}"

log() { echo "[seed] $*" >&2; }
die() { echo "[seed] ERROR: $*" >&2; exit 1; }

# Known flake (see docs/README_feasibility.md): the replicator container can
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

# Overwrite a user's server-generated password with the fixed
# DEMO_PASSWORD, directly in Postgres. Passwords are stored in plaintext
# in this dev stack (ENCODE_PASSWORD unset), so this is a plain UPDATE —
# same technique already used below to set root's designation.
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

# Placeholder base64 "document" content for the three registration uploads
# Chapter 8.6.2 (user.service.ts requiredDocumentFields, added in
# fc84c9494) requires on the self-registration path — that commit never
# updated any seed script, so every register_org()/register_ministry()
# call was failing with "missingRegistrationDocument" until this. Not a
# real document, just a non-empty string; the service only checks presence.
DEMO_DOC_B64="ZGVtbyBkb2N1bWVudCBwbGFjZWhvbGRlcg=="

register_org() {
  # register_org ADMIN_EMAIL ADMIN_NAME PHONE ORG_NAME TAX_ID ORG_EMAIL COMPANY_ROLE
  #
  # position + the three declaration flags are required on the
  # self-registration path since docs/DEVELOPMENT_LOG.md Phase 5 (Chapter 8.6
  # alignment) — seed data supplies demo-appropriate defaults. The three
  # document uploads are likewise required (see DEMO_DOC_B64 above).
  jq -n \
    --arg adminEmail "$1" --arg adminName "$2" --arg phone "$3" \
    --arg orgName "$4" --arg taxId "$5" --arg orgEmail "$6" --arg role "$7" \
    --arg doc "$DEMO_DOC_B64" \
    '{
      email: $adminEmail, role: "Admin", name: $adminName, phoneNo: $phone,
      position: "Admin",
      amlDeclarationAccepted: true, conflictOfInterestAccepted: true,
      termsAccepted: true,
      company: {
        taxId: $taxId, paymentId: $taxId, name: $orgName, email: $orgEmail,
        phoneNo: $phone, website: "https://example.mn",
        address: "Ulaanbaatar, Mongolia", country: "MN", companyRole: $role,
        stateRegistrationCertificate: $doc, charterDocument: $doc,
        authorizedRepresentativeDecision: $doc
      }
    }' \
  | curl -s -X POST "$BASE/user/register" -H "Content-Type: application/json" -d @-
}

register_ministry() {
  # register_ministry ADMIN_EMAIL ADMIN_NAME PHONE ORG_NAME ORG_EMAIL \
  #                   [WEBSITE] [MINISTRY] [GOV_DEP] [TAX_ID]
  #
  # CompanyRole.MINISTRY registration path (organisation.dto.ts) skips
  # taxId/paymentId (not required for Ministry) but requires
  # nameOfMinister/govDep/ministry/sectoralScope instead — a different
  # required-field shape than register_org()'s PD/IC path, so this is a
  # separate helper rather than an extra register_org() branch. Same three
  # document uploads as register_org() are still required (see
  # DEMO_DOC_B64 above — that requirement isn't role-conditional).
  #
  # The trailing four arguments default to MECC's values so the original
  # call site is unchanged; MoED overrides them. `ministry` must be a value
  # of the Ministry enum (backend/services/libs/shared/src/enum/ministry.enum.ts)
  # and `govDep` a key of GovDepartment (govDep.enum.ts), or the DTO rejects
  # the registration. taxId is optional for this role but is passed anyway so
  # each Ministry org still carries a distinct identifier in the companies list.
  local website="${6:-https://mecc.gov.mn}"
  local ministry="${7:-Environment}"
  local govDep="${8:-80}"
  local taxId="${9:-5010004}"
  jq -n \
    --arg adminEmail "$1" --arg adminName "$2" --arg phone "$3" \
    --arg orgName "$4" --arg orgEmail "$5" --arg doc "$DEMO_DOC_B64" \
    --arg website "$website" --arg ministry "$ministry" \
    --arg govDep "$govDep" --arg taxId "$taxId" \
    '{
      email: $adminEmail, role: "Admin", name: $adminName, phoneNo: $phone,
      position: "Admin",
      amlDeclarationAccepted: true, conflictOfInterestAccepted: true,
      termsAccepted: true,
      company: {
        taxId: $taxId, paymentId: $taxId,
        name: $orgName, email: $orgEmail, phoneNo: $phone,
        website: $website, address: "Ulaanbaatar, Mongolia",
        country: "MN", companyRole: "Ministry",
        stateRegistrationCertificate: $doc, charterDocument: $doc,
        authorizedRepresentativeDecision: $doc,
        nameOfMinister: "[Minister Name - TBD]",
        govDep: $govDep, ministry: $ministry, sectoralScope: ["1"]
      }
    }' \
  | curl -s -X POST "$BASE/user/register" -H "Content-Type: application/json" -d @-
}

# --- 0. Root login ---
log "Setting root's password to the fixed DEMO_PASSWORD..."
set_fixed_password "$ROOT_EMAIL"
log "Logging in as root..."
ROOT_TOKEN=$(login "$ROOT_EMAIL" "$DEMO_PASSWORD")
[ -n "$ROOT_TOKEN" ] || die "Root login failed"

# --- 1. Register + approve organisations ---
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

# Ministry of Environment and Climate Change (MECC) — CompanyRole.MINISTRY,
# distinct from the DNA (NAMEM, root's company — see docs/DEVELOPMENT_LOG.md Phase 6).
# MECC is the policy ministry; §8.15's Government/Adaptation withholding
# accounts (docs/DEVELOPMENT_LOG.md Phase 7) are owned by whichever company holds
# CompanyRole.MINISTRY, so this company must exist for that withholding to
# take effect (previously the seed had no Ministry-role company at all).
log "Registering Ministry of Environment and Climate Change (Ministry)..."
MECC_ORG_REG=$(register_ministry "s.bold@mecc.gov.mn" "S. Bold" "+97611000003" \
  "Ministry of Environment and Climate Change" "info@mecc.gov.mn")
MECC_ORG_ID=$(echo "$MECC_ORG_REG" | jq -r .data.companyId)
[ -n "$MECC_ORG_ID" ] && [ "$MECC_ORG_ID" != "null" ] || die "MECC registration failed: $MECC_ORG_REG"

# Ministry of Economy and Development (MoED) — the second Ministry-role org.
#
# WHY IT HAS TO EXIST. The Law on Climate Change, Arts. 8.3.5-8.3.8, makes
# MECC's determinations conditional on a proposal from the central state
# administrative body in charge of economic and development affairs —
# "эдийн засаг, хөгжлийн асуудал эрхэлсэн төрийн захиргааны төв байгууллагын
# саналыг үндэслэн". That is MoED. The UNDP review of the registry asked for
# that step to be visible, and until now MoED did not exist anywhere in the
# codebase, so the demo showed MECC deciding alone — which the law does not
# permit.
#
# Distinct tax ID (5010005; MECC takes the 5010004 default, PDs/IC hold
# 5010001-3, and scripts/seed-phase-a-jcm.sh holds 5010020-21) and a distinct
# admin. Ministry="Economy", govDep=41 ("National Planning Commission") are
# the closest values the two backend enums offer.
#
# REGISTER THIS AFTER MECC, NOT BEFORE. Two places resolve "the Ministry"
# with an unordered findOne on companyRole=MINISTRY —
# programme-ledger.service.ts:344, which decides who holds the §8.5.2
# Reserve/Adaptation/Government withholding accounts, and
# credit-transactions-management.service.ts:903, which labels the placeholder
# national-account rows. With two Ministry-role companies that resolves to
# the lower companyId in practice, so MECC must be registered first to keep
# holding those accounts.
log "Registering Ministry of Economy and Development (Ministry)..."
MOED_ORG_REG=$(register_ministry "b.tsogtbaatar@moed.gov.mn" "B. Tsogtbaatar" "+97611000004" \
  "Ministry of Economy and Development" "info@moed.gov.mn" \
  "https://moed.gov.mn" "Economy" "41" "5010005")
MOED_ORG_ID=$(echo "$MOED_ORG_REG" | jq -r .data.companyId)
[ -n "$MOED_ORG_ID" ] && [ "$MOED_ORG_ID" != "null" ] || die "MoED registration failed: $MOED_ORG_REG"

log "Approving organisations (IC=$IC_ID, PD2=$PD2_ID, MECC=$MECC_ORG_ID, MoED=$MOED_ORG_ID)..."
for id in "$IC_ID" "$PD2_ID" "$MECC_ORG_ID" "$MOED_ORG_ID"; do
  resp=$(api PUT "/organisation/approve?id=$id" "$ROOT_TOKEN" '{}')
  echo "$resp" | jq -e '.statusCode == 200' >/dev/null || die "Approve failed for company $id: $resp"
done

set_fixed_password "n.oyunaa@khangaienergy.mn"
set_fixed_password "tuya@steppeverify.mn"
set_fixed_password "s.bold@mecc.gov.mn"
set_fixed_password "b.tsogtbaatar@moed.gov.mn"
log "Org admin passwords fixed to DEMO_PASSWORD."

# --- 1b. §8.5.2 national account withholding (Phase 7/8, docs/DEVELOPMENT_LOG.md) ---
# No percentage is specified anywhere in the draft NCR regulation or the
# Phase 2 Technical Report for Reserve/Adaptation/Government withholding —
# §8.14.3 defers the Reserve rate to a risk-assessment methodology, and the
# Technical Report defers it to future "Art. 8.3.5 subsidiary instruments."
# These are therefore illustrative demo values, not sourced figures — set
# so the National Accounts page shows non-zero balances out of the box,
# not a claim about what Mongolia's actual rates will be.
log "Configuring illustrative withholding percentages (Reserve 10%, Adaptation 5%, Government 5%)..."
for pair in "reserve:10" "adaptation:5" "local:5"; do
  acct="${pair%%:*}"; pct="${pair##*:}"
  resp=$(api POST "/creditTransactionsManagement/updateAccountConfig" "$ROOT_TOKEN" \
    "{\"accountType\":\"$acct\",\"withholdingPercentage\":$pct}")
  echo "$resp" | jq -e --arg acct "$acct" '.accountType == $acct' >/dev/null \
    || die "Failed to configure $acct withholding: $resp"
done

# --- 2. Authority designations for the Tier 3/4 dual-signature gates
# — see docs/DEVELOPMENT_LOG.md's Corresponding Adjustment correction note (Phase 2/3).
# The cross-border ITMO transfer these gates guard is created at the end of
# scripts/seed-demo-data-jcm.sh, against a real JCM project's credits.
# Root needs the AUTHORITY_PRIMARY designation to sign off Tier 3/4
# dual-signature gates (Phase 1's approval-gate mockup); no seed-script
# support exists yet for assigning designations through the API (see
# docs/README_feasibility.md), so this is set directly via psql, same as the
# manual step documented there.
log "Granting root the AUTHORITY_PRIMARY designation (for CA/dual-sig demo)..."
docker exec "$DB_CONTAINER" psql -U "$DB_USER" -d "$DB_NAME" -c \
  "UPDATE \"user\" SET designation = 'AUTHORITY_PRIMARY' WHERE email = '$ROOT_EMAIL'" \
  >/dev/null || die "Failed to set root's designation"
# designation flows through the JWT payload, not a live DB lookup per
# request — the token from the top-of-script login is now stale and
# would fail approvalGate/signoff's designation check. Re-login to pick
# up the fresh claim.
ROOT_TOKEN=$(login "$ROOT_EMAIL" "$DEMO_PASSWORD")
[ -n "$ROOT_TOKEN" ] || die "Root re-login (post-designation) failed"

# --- 2b. Ministry (AUTHORITY_SECONDARY) user, for the Tier 3 dual-sig demo
# — Climate Law Art. 8.3/11 and Chapter 8 §8.3.2-8.3.4 split registry
# governance into two distinct bodies: NAMEM as the registry *operator*
# (Art. 11.1.3) and the Ministry as the "эрх бухий төрийн байгууллага"
# that alone may make legal decisions on high-risk actions (§8.3.4) —
# exactly the class of actions §8.19.3's two-level authorization covers.
# So Secondary sign-off belongs on the Ministry org (already registered
# above as MECC_ORG_ID), added via `user/add` using the Ministry admin's
# own token (not root's) so the user lands on that company, not NAMEM's.
MECC_TOKEN=$(login "s.bold@mecc.gov.mn" "$DEMO_PASSWORD")
[ -n "$MECC_TOKEN" ] || die "Ministry admin (s.bold) login failed"
MECC_EMAIL="d.narantsetseg@mecc.gov.mn"
log "Adding Ministry Authority Secondary user..."
MECC_RESP=$(api POST "/user/add" "$MECC_TOKEN" '{
  "email": "'"$MECC_EMAIL"'",
  "role": "Admin",
  "name": "D. Narantsetseg",
  "phoneNo": "+97611000010",
  "designation": "AUTHORITY_SECONDARY"
}')
echo "$MECC_RESP" | jq -e '.statusCode == 201' >/dev/null || die "Ministry Authority Secondary user creation failed: $MECC_RESP"
set_fixed_password "$MECC_EMAIL"
log "Ministry Authority Secondary user created: $MECC_EMAIL"
log ""
log "=== Seed complete ==="
log "All demo users share the password: $DEMO_PASSWORD"
log "Khangai Energy Partners LLC (PD, id=$PD2_ID): admin n.oyunaa@khangaienergy.mn"
log "Steppe Verification Services (IC, id=$IC_ID): admin tuya@steppeverify.mn"
log "Ministry of Environment and Climate Change (Ministry, id=$MECC_ORG_ID): admin s.bold@mecc.gov.mn"
log "Ministry of Economy and Development (Ministry, id=$MOED_ORG_ID): admin b.tsogtbaatar@moed.gov.mn"
log "Ministry (AUTHORITY_SECONDARY): $MECC_EMAIL"
log "No projects or credits are seeded here — every project in the registry is a"
log "real JCM Mongolia project, seeded by scripts/seed-demo-data-jcm.sh, which also"
log "replays the domestic and cross-border transfers against one of them (MN006)."

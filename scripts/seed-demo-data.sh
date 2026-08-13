#!/usr/bin/env bash
# Phase 0 demo data seed script (see docs/PLAN.md).
#
# Scripts the existing single-record REST API (no bulk-import mechanism
# exists in this codebase) to populate realistic Mongolia-context demo
# data through the REAL, current project system: `documentManagement`
# (INF -> PDD -> Validation -> Authorisation -> Monitoring ->
# Verification -> credit issuance), NOT the legacy `programme.controller.ts`
# system (confirmed dead code left over from a "Programmes renamed to
# Project" rename — see docs/PLAN.md and docs/TODO.md).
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
# All demo users (root included) get their password forced to a known,
# fixed value right after creation (see set_fixed_password() below),
# instead of relying on the server's randomly-generated temp password.
# This keeps credentials stable across `docker compose down -v` reseeds,
# so they don't need to be redistributed to stakeholders on every
# redeploy. Override the default via DEMO_PASSWORD.
#
# IMPORTANT: run this against a freshly reseeded stack (`docker compose
# down -v && docker compose up -d`) — the `documentManagement/verify`
# calls below reference hardcoded numeric document ids (1=INF, 2=PDD,
# 3=VALIDATION, 4=MONITORING, 5=VERIFICATION), which only line up if this
# is the very first project/document sequence created since the DB was
# last wiped.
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
  # self-registration path since docs/PLAN.md Phase 5 (Chapter 8.6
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
  # register_ministry ADMIN_EMAIL ADMIN_NAME PHONE ORG_NAME ORG_EMAIL
  #
  # CompanyRole.MINISTRY registration path (organisation.dto.ts) skips
  # taxId/paymentId (not required for Ministry) but requires
  # nameOfMinister/govDep/ministry/sectoralScope instead — a different
  # required-field shape than register_org()'s PD/IC path, so this is a
  # separate helper rather than an extra register_org() branch. Same three
  # document uploads as register_org() are still required (see
  # DEMO_DOC_B64 above — that requirement isn't role-conditional).
  jq -n \
    --arg adminEmail "$1" --arg adminName "$2" --arg phone "$3" \
    --arg orgName "$4" --arg orgEmail "$5" --arg doc "$DEMO_DOC_B64" \
    '{
      email: $adminEmail, role: "Admin", name: $adminName, phoneNo: $phone,
      position: "Admin",
      amlDeclarationAccepted: true, conflictOfInterestAccepted: true,
      termsAccepted: true,
      company: {
        name: $orgName, email: $orgEmail, phoneNo: $phone,
        website: "https://mecc.gov.mn", address: "Ulaanbaatar, Mongolia",
        country: "MN", companyRole: "Ministry",
        stateRegistrationCertificate: $doc, charterDocument: $doc,
        authorizedRepresentativeDecision: $doc,
        nameOfMinister: "[Minister Name - TBD]",
        govDep: "80", ministry: "Environment", sectoralScope: ["1"]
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

# Ministry of Environment and Climate Change (MECC) — CompanyRole.MINISTRY,
# distinct from the DNA (NAMEM, root's company — see docs/PLAN.md Phase 6).
# MECC is the policy ministry; §8.15's Government/Adaptation withholding
# accounts (docs/PLAN.md Phase 7) are owned by whichever company holds
# CompanyRole.MINISTRY, so this company must exist for that withholding to
# take effect (previously the seed had no Ministry-role company at all).
log "Registering Ministry of Environment and Climate Change (Ministry)..."
MECC_ORG_REG=$(register_ministry "s.bold@mecc.gov.mn" "S. Bold" "+97611000003" \
  "Ministry of Environment and Climate Change" "info@mecc.gov.mn")
MECC_ORG_ID=$(echo "$MECC_ORG_REG" | jq -r .data.companyId)
[ -n "$MECC_ORG_ID" ] && [ "$MECC_ORG_ID" != "null" ] || die "MECC registration failed: $MECC_ORG_REG"

log "Approving organisations (PD1=$PD1_ID, IC=$IC_ID, PD2=$PD2_ID, MECC=$MECC_ORG_ID)..."
for id in "$PD1_ID" "$IC_ID" "$PD2_ID" "$MECC_ORG_ID"; do
  resp=$(api PUT "/organisation/approve?id=$id" "$ROOT_TOKEN" '{}')
  echo "$resp" | jq -e '.statusCode == 200' >/dev/null || die "Approve failed for company $id: $resp"
done

set_fixed_password "bat-erdene@erdenetsolar.mn"
set_fixed_password "n.oyunaa@khangaienergy.mn"
set_fixed_password "tuya@steppeverify.mn"
set_fixed_password "s.bold@mecc.gov.mn"
log "Org admin passwords fixed to DEMO_PASSWORD."

PD1_TOKEN=$(login "bat-erdene@erdenetsolar.mn" "$DEMO_PASSWORD")
[ -n "$PD1_TOKEN" ] || die "PD1 login failed"
IC_TOKEN=$(login "tuya@steppeverify.mn" "$DEMO_PASSWORD")
[ -n "$IC_TOKEN" ] || die "IC login failed"

# --- 1b. §8.5.2 national account withholding (Phase 7/8, docs/PLAN.md) ---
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

# --- 2. INF (Initial Notification Form) ---
log "Submitting INF (Erdenet Solar Power JCM Project)..."
INF_RESP=$(api POST "/documentManagement/add" "$PD1_TOKEN" '{
  "documentType": "INF",
  "data": {
    "title": "Erdenet Solar Power JCM Project (INF)",
    "independentCertifiers": ['"$IC_ID"'],
    "sectoralScope": "ENERGY_INDUSTRIES",
    "sector": "ENERGY",
    "startDate": 1787184000,
    "estimatedProjectCost": 2500000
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
  "data":
    {
      "projectDetails": {
        "projectTitle": "Erdenet Solar Power JCM Project",
        "versionNumber": 1,
        "appliedMethodologies": "AMS-I.D: Grid connected renewable electricity generation, Version 18",
        "estimatedAvgGHGEmissionReductionBasicInformation": "5,000 tCO2e/year",
        "projectProponent": "Erdenet Solar LLC",
        "completionDate": 1787184000,
        "hostParty": "Mongolia",
        "sectoralScope": "ENERGY_INDUSTRIES"
      },
      "projectActivity": {
        "introduction": "A grid-connected 15MW solar PV facility in Orkhon Province displacing coal-based grid electricity.",
        "locationsOfProjectActivity": [
          {
            "locationOfProjectActivity": "Erdenet Solar Site 1",
            "siteNo": "ES-01",
            "province": "Orkhon",
            "district": "Bayan-Undur",
            "city": "Erdenet",
            "geographicalLocationCoordinates": "49.0333,104.0833",
            "additionalDocuments": [],
            "startDate": 1787184000,
            "commissioningDate": 1790812800
          }
        ],
        "projectParticipants": [
          {
            "partiesInvolved": "Mongolia",
            "projectParticipants": [
              {
                "participant": "Erdenet Solar LLC"
              }
            ]
          }
        ],
        "technologies": "Crystalline-silicon PV modules with string inverters",
        "publicFundingOfProjectActivity": "No public funding has been used to develop this project.",
        "histroyOfProjectActivity": "Project development began in 2026 following feasibility studies.",
        "unbundling": "This project is not a debundled component of a larger project activity."
      },
      "applicationOfMethodology": {
        "titleAndReference": "AMS-I.D., Version 18.0, UNFCCC CDM",
        "applicability": "The project meets all applicability conditions of AMS-I.D as a Greenfield grid-connected renewable power plant.",
        "descriptionOfBaselineScenario": "Continued grid electricity supply from the predominantly coal-fired national grid of Mongolia.",
        "demonstrationOfAdditionality": "Barrier analysis under AMS-I.D. shows unsubsidized solar PV is not yet financially attractive versus coal-fired grid electricity.",
        "exAnteCalculationOfEmissionReduction": "Ex ante annual emission reductions estimated at approximately 5,000 tCO2e based on 24,000 MWh per year generation.",
        "emissionReductionEstimation": "ERy equals BEy minus PEy minus LEy, where BEy is grid electricity displaced (MWh) multiplied by the combined margin grid emission factor, PEy = 0 (no fossil fuel use on site), and LEy = 0 (no leakage under AMS-I.D.).",
        "monitoringPlan": "Continuous monitoring via SCADA of net electricity delivered to the grid, cross-checked monthly against revenue-grade meter readings and reconciled quarterly with the grid operator.",
        "dataAndParametersExAnte": {
          "parameter": "EFgrid,CM,y",
          "unit": "tCO2/MWh",
          "description": "Combined margin CO2 emission factor for the Mongolian national grid",
          "source": "Ministry of Energy, Mongolia",
          "descriptionOfMeasurementMethods": "Obtained from the most recent grid emission factor calculation published by the Ministry of Energy of Mongolia",
          "purpose": "Calculation of baseline emissions",
          "valueApplied": "0.8541",
          "comments": "Value to be updated annually if a more recent grid emission factor is published."
        },
        "dataAndParametersMonitored": {
          "monitoringParameter": "EGy",
          "monitoringUnit": "MWh/year",
          "monitoringDescription": "Net electricity supplied to the grid by the project in year y",
          "data_parameterDescription": "Net electricity supplied to the grid by the project in year y",
          "monitoringSource": "Revenue-grade meter readings at the grid connection point",
          "monitoringMeasurementMethods": "Continuous measurement via calibrated revenue meter, recorded via SCADA",
          "monitoringFrequency": "Continuous, aggregated monthly",
          "monitoringValueApplied": "24,000 MWh/year (estimated)",
          "monitoringEquipment": "Revenue-grade bi-directional energy meter, IEC 62053-22 Class 0.2S",
          "monitoringQAProcedures": "Annual meter calibration per national metrology standards; cross-checked against inverter-level generation data",
          "monitoringPurpose": "Calculation of project emission reductions",
          "monitoringCalculation": "Meter readings aggregated monthly and summed annually to determine EGy",
          "monitoringComments": "No adjustments required outside standard calibration tolerances"
        },
        "samplingPlan": "Not applicable - all parameters are continuously monitored via SCADA.",
        "otherElementsOfMonitoringPlan": "Monitoring responsibilities rest with the Project Developer operations team; data retained for at least two years after the end of the crediting period.",
        "methodologyDeviations": "No deviations from the applied methodology were required.",
        "explanationOfEmissionMethodologicalChoices": "AMS-I.D. Version 18 was selected as it directly applies to grid-connected renewable electricity generation below the applicable capacity threshold; the combined-margin approach is standard practice for the national grid of Mongolia.",
        "projectBoundary": {
          "baseline": [
            {
              "source": "Grid electricity supplied by the Central Energy System of Mongolia, calculated using the combined margin grid emission factor per AMS-I.D. Version 18.",
              "isCO2Included": true,
              "co2Justification": "CO2 is the only significant GHG emitted by displaced grid electricity generation.",
              "isCH4Included": false,
              "ch4Justification": "CH4 emissions from grid generation are negligible under AMS-I.D.",
              "isN2OIncluded": false,
              "n2oJustification": "N2O emissions from grid generation are negligible under AMS-I.D.",
              "isOtherIncluded": false,
              "otherJustification": "No other GHGs are relevant to this source category."
            }
          ],
          "project": [
            {
              "source": "Solar PV electricity generation, which produces zero direct GHG emissions during operation.",
              "isCO2Included": false,
              "co2Justification": "Solar PV generation produces no direct CO2 emissions.",
              "isCH4Included": false,
              "ch4Justification": "Solar PV generation produces no direct CH4 emissions.",
              "isN2OIncluded": false,
              "n2oJustification": "Solar PV generation produces no direct N2O emissions.",
              "isOtherIncluded": false,
              "otherJustification": "Solar PV generation produces no direct other emissions."
            }
          ]
        },
        "netGHGEmissionReductions": {
          "description": "Estimated net GHG emission reductions for the project crediting period.",
          "yearlyGHGEmissionReductions": [
            {
              "vintage": {
                "year": 2027,
                "month": 1,
                "day": 1
              },
              "baselineEmissionReductions": 5000,
              "projectEmissionReductions": 0,
              "leakageEmissionReductions": 0,
              "netEmissionReductions": 5000
            }
          ],
          "totalBaselineEmissionReductions": 5000,
          "totalProjectEmissionReductions": 0,
          "totalLeakageEmissionReductions": 0,
          "totalNetEmissionReductions": 5000,
          "totalNumberOfCredingYears": 1,
          "avgBaselineEmissionReductions": 5000,
          "avgProjectEmissionReductions": 0,
          "avgLeakageEmissionReductions": 0,
          "avgNetEmissionReductions": 5000
        }
      },
      "startDateCreditingPeriod": {
        "projectActivityStartDate": 1787184000,
        "projectCreditingPeriodStartDate": 1798761600,
        "projectCreditingPeriodEndDate": 2429827200,
        "creditingPeriodStart": 1798761600,
        "operationalLifetime": "20 years",
        "creditingPeriodType": "Fixed",
        "projectCreditingPeriodDuration": "20 years, 0 months and 0 days"
      },
      "environmentImpacts": {
        "analysis": "An EIA was conducted in 2026 in accordance with Mongolian environmental law; no significant adverse impacts identified.",
        "assessment": "The EIA concluded the project poses no significant risk to local ecosystems, water resources, or air quality, and no mitigation measures beyond standard construction practices are required."
      },
      "localStakeholderConsultation": {
        "stakeholderConsultationProcess": "A public consultation meeting was held in Erdenet with local government and community representatives.",
        "summaryOfComments": "No objections were raised; community members expressed support for local job creation.",
        "considerationOfComments": "All comments received were supportive; no changes to project design were requested or required."
      },
      "approvalAndAuthorization": {
        "approvalAndAuthorization": "This project has received Letter of Approval consideration from the Mongolian DNA."
      },
      "appendix": {
        "organizationName": "Erdenet Solar LLC",
        "email": "contact@erdenetsolar.mn",
        "website": "https://erdenetsolar.mn",
        "telephone": "+97611000000",
        "contactPerson": "B. Bat-Erdene",
        "fax": "+976 1145 0022",
        "country": "MN",
        "address": "Erdenet, Orkhon Province, Mongolia",
        "annexures": "",
        "appendix2Comments": "No public funding was used.",
        "appendix2Documents": [],
        "appendix3Comments": "Methodology applicability details are documented in Section 2 of this PDD.",
        "appendix3Documents": [],
        "appendix4Comments": "Ex-ante calculation background is documented in Section 2 of this PDD.",
        "appendix4Documents": [],
        "appendix5Comments": "Monitoring plan background is documented in Section 2 of this PDD.",
        "appendix5Documents": [],
        "appendix6Comments": "No additional stakeholder comments beyond those summarized in Section 5.",
        "appendix6Documents": [],
        "appendix7Comments": "No post-registration changes have been made to date.",
        "appendix7Documents": []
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
  "data":
    {
      "basicInformation": {
        "titleOfTheProjectActivity": "Erdenet Solar Power JCM Project",
        "versionNumberValidationReport": 1,
        "versionNumberPDD": 1,
        "projectDeveloper": "Erdenet Solar LLC",
        "projectScale": "Large Scale",
        "appliedMethodologies": "AMS-I.D., Version 18.0, UNFCCC CDM",
        "conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
        "titleOfSpecificCase": "Not applicable - standalone project activity, not part of a Programme of Activities.",
        "completionDate": 1789430400,
        "pddUploadedGlobalStakeholderConsultation": 1787184000,
        "hostParty": "Mongolia",
        "mandatarySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
        "annualAverageGHGReduction": "5,000 tCO2e/year",
        "unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry, not registered with the UNFCCC.",
        "creditingPeriod": "20 years",
        "creditingPeriodStart": 1798761600,
        "creditingPeriodEnd": 2429827200,
        "locationOfProjectActivity": "Erdenet Solar Site 1",
        "siteNo": "ES-01",
        "province": "Orkhon",
        "district": "Bayan-Undur",
        "city": "Erdenet",
        "geographicalLocationCoordinates": "49.0333,104.0833",
        "optionalImages": [],
        "locationsOfProjectActivity": [
          {
            "locationOfProjectActivity": "Erdenet Solar Site 1",
            "siteNo": "ES-01",
            "province": "Orkhon",
            "district": "Bayan-Undur",
            "city": "Erdenet",
            "geographicalLocationCoordinates": "49.0333,104.0833",
            "additionalDocuments": []
          }
        ],
        "extraLocations": []
      },
      "ghgProjectDescription": {
        "calculationOfBaselineEmissionFactor": "The combined-margin grid emission factor for the national grid of Mongolia was applied.",
        "gridEmissionFactorValue": "0.8541",
        "gridEmissionFactorUnit": "tCO2/MWh",
        "gridEmissionFactorSource": "Ministry of Energy, Mongolia (2026)",
        "plantFactor": "Estimated at 22 percent, consistent with typical utility-scale solar PV capacity factors in the climate of Mongolia.",
        "annualEmissionReductionCalculation": "ERy equals EGy multiplied by EFgrid,CM,y, using metered net electricity supplied to the grid multiplied by the combined margin grid emission factor.",
        "baselineEmissions": [
          {
            "location": "Erdenet Solar Site 1",
            "projectCapacity": "15000",
            "plantFactor": "22",
            "avgEnergyOutput": "24000",
            "gridEmissionFactor": "0.8541",
            "emissionReduction": "5000"
          }
        ],
        "projectemission": "Zero - solar PV generation produces no direct project emissions.",
        "leakageEmission": "Zero - no leakage under AMS-I.D.",
        "estimatedNetEmissionReductions": [
          {
            "vintage": 1798761600000,
            "baselineEmissionReductions": 5000,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 5000
          }
        ],
        "totalBaselineEmissionReductions": 5000,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 5000,
        "totalNumberOfCreditingYears": 20,
        "avgBaselineEmissionReductions": 250,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 250
      },
      "executiveSummary": {
        "summaryDescription": "Erdenet Solar Power is a 15MW grid-connected solar PV plant in Orkhon Province, expected to reduce approximately 5,000 tCO2e annually."
      },
      "validationMethdology": {
        "validationTeamMembers": [
          {
            "role": "TL",
            "typeOfResource": "IR",
            "lastName": "Tuya",
            "firstName": "G.",
            "affliation": "Steppe Verification Services",
            "documentReview": true,
            "onsiteInspections": false,
            "interviews": false,
            "verificationFindings": true
          }
        ],
        "technicalReviews": [
          {
            "role": "technicalReviewer",
            "typeOfResource": "IR",
            "lastName": "Bold",
            "firstName": "D.",
            "affliation": "Steppe Verification Services"
          }
        ]
      },
      "meansOfValidation": {
        "documentReview": "Desk review of the PDD and INF was conducted remotely.",
        "siteInspectionDurationStart": 1789862400,
        "siteInspectionDurationEnd": 1789948800,
        "onSiteInspection": [
          {
            "activity": "Site walkdown and verification of installed PV capacity",
            "siteLocation": "Erdenet Solar Site 1",
            "date": 1789862400,
            "teamMember": "G. Tuya"
          }
        ],
        "interviewees": [
          {
            "lastName": "Bat-Erdene",
            "firstName": "B.",
            "affliationName": "Erdenet Solar LLC",
            "date": 1789862400,
            "subject ": "Project operations and O&M arrangements",
            "teamMember": "G. Tuya"
          }
        ],
        "samplingApproach": "Not applicable - a single project site was assessed in full.",
        "clarificationOthers": "",
        "finding-cl-1": 0,
        "finding-car-1": 0,
        "finding-far-1": 0,
        "finding-cl-2": 0,
        "finding-car-2": 0,
        "finding-far-2": 0,
        "finding-cl-3": 0,
        "finding-car-3": 0,
        "finding-far-3": 0,
        "finding-cl-4": 0,
        "finding-car-4": 0,
        "finding-far-4": 0,
        "finding-cl-5": 0,
        "finding-car-5": 0,
        "finding-far-5": 0,
        "finding-cl-6": 0,
        "finding-car-6": 0,
        "finding-far-6": 0,
        "finding-cl-7": 0,
        "finding-car-7": 0,
        "finding-far-7": 0,
        "finding-cl-8": 0,
        "finding-car-8": 0,
        "finding-far-8": 0,
        "finding-cl-9": 0,
        "finding-car-9": 0,
        "finding-far-9": 0,
        "finding-cl-10": 0,
        "finding-car-10": 0,
        "finding-far-10": 0,
        "finding-cl-11": 0,
        "finding-car-11": 0,
        "finding-far-11": 0,
        "finding-cl-12": 0,
        "finding-car-12": 0,
        "finding-far-12": 0,
        "finding-cl-13": 0,
        "finding-car-13": 0,
        "finding-far-13": 0,
        "finding-cl-14": 0,
        "finding-car-14": 0,
        "finding-far-14": 0,
        "finding-cl-15": 0,
        "finding-car-15": 0,
        "finding-far-15": 0,
        "finding-cl-16": 0,
        "finding-car-16": 0,
        "finding-far-16": 0,
        "finding-cl-17": 0,
        "finding-car-17": 0,
        "finding-far-17": 0,
        "finding-cl-18": 0,
        "finding-car-18": 0,
        "finding-far-18": 0,
        "finding-cl-19": 0,
        "finding-car-19": 0,
        "finding-far-19": 0,
        "finding-cl-20": 0,
        "finding-car-20": 0,
        "finding-far-20": 0,
        "cl-total": 0,
        "car-total": 0,
        "far-total": 0
      },
      "validationFindings": {
        "cdm_meansOfValidation": "No findings; requirement fully met.",
        "cdm_findings": "No findings; requirement fully met.",
        "cdm_conclusions": "No findings; requirement fully met.",
        "projectType_meansOfValidation": "No findings; requirement fully met.",
        "projectType_findings": "No findings; requirement fully met.",
        "projectType_conclusions": "No findings; requirement fully met.",
        "projectActivity_meansOfValidation": "No findings; requirement fully met.",
        "projectActivity_findings": "No findings; requirement fully met.",
        "projectActivity_conclusions": "No findings; requirement fully met.",
        "applicationMethodologies_meansOfValidation": "No findings; requirement fully met.",
        "applicationMethodologies_findings": "No findings; requirement fully met.",
        "applicationMethodologies_conclusions": "No findings; requirement fully met.",
        "deviationMethodology_meansOfValidation": "No findings; requirement fully met.",
        "deviationMethodology_findings": "No findings; requirement fully met.",
        "deviationMethodology_conclusions": "No findings; requirement fully met.",
        "clarificationOnMethodology_meansOfValidation": "No findings; requirement fully met.",
        "clarificationOnMethodology_findings": "No findings; requirement fully met.",
        "clarificationOnMethodology_conclusions": "No findings; requirement fully met.",
        "projectBoundarySources_meansOfValidation": "No findings; requirement fully met.",
        "projectBoundarySources_findings": "No findings; requirement fully met.",
        "projectBoundarySources_conclusions": "No findings; requirement fully met.",
        "baselineScenario_meansOfValidation": "No findings; requirement fully met.",
        "baselineScenario_findings": "No findings; requirement fully met.",
        "baselineScenario_conclusions": "No findings; requirement fully met.",
        "demonstrationOfAdditionality_meansOfValidation": "No findings; requirement fully met.",
        "demonstrationOfAdditionality_findings": "No findings; requirement fully met.",
        "demonstrationOfAdditionality_conclusions": "No findings; requirement fully met.",
        "estimationOfEmissionReduction_meansOfValidation": "No findings; requirement fully met.",
        "estimationOfEmissionReduction_findings": "No findings; requirement fully met.",
        "estimationOfEmissionReduction_conclusions": "No findings; requirement fully met.",
        "monitoringPlan_meansOfValidation": "No findings; requirement fully met.",
        "monitoringPlan_findings": "No findings; requirement fully met.",
        "monitoringPlan_conclusions": "No findings; requirement fully met.",
        "startDateCreditingPeriod_meansOfValidation": "No findings; requirement fully met.",
        "startDateCreditingPeriod_findings": "No findings; requirement fully met.",
        "startDateCreditingPeriod_conclusions": "No findings; requirement fully met.",
        "environmentImpacts_meansOfValidation": "No findings; requirement fully met.",
        "environmentImpacts_findings": "No findings; requirement fully met.",
        "environmentImpacts_conclusions": "No findings; requirement fully met.",
        "localStakeholderConsultation_meansOfValidation": "No findings; requirement fully met.",
        "localStakeholderConsultation_findings": "No findings; requirement fully met.",
        "localStakeholderConsultation_conclusions": "No findings; requirement fully met.",
        "sustainableDevelopment_meansOfValidation": "No findings; requirement fully met.",
        "sustainableDevelopment_findings": "No findings; requirement fully met.",
        "sustainableDevelopment_conclusions": "No findings; requirement fully met.",
        "approval_meansOfValidation": "No findings; requirement fully met.",
        "approval_findings": "No findings; requirement fully met.",
        "approval_conclusions": "No findings; requirement fully met.",
        "authorization_meansOfValidation": "No findings; requirement fully met.",
        "authorization_findings": "No findings; requirement fully met.",
        "authorization_conclusions": "No findings; requirement fully met.",
        "modalitiesOfCommunication_meansOfValidation": "No findings; requirement fully met.",
        "modalitiesOfCommunication_findings": "No findings; requirement fully met.",
        "modalitiesOfCommunication_conclusions": "No findings; requirement fully met.",
        "globalStakeholderConsultation_meansOfValidation": "No findings; requirement fully met.",
        "globalStakeholderConsultation_findings": "No findings; requirement fully met.",
        "globalStakeholderConsultation_conclusions": "No findings; requirement fully met."
      },
      "internalQualityControl": {
        "internalQualityControl": "Internal technical review was conducted prior to report finalization per the QMS procedures of Steppe Verification Services."
      },
      "validationOpinion": {
        "opinion": "Based on the validation performed, the project conforms to the requirements of the applied methodology and is recommended for registration."
      },
      "appendix": {
        "appendix1Comments": "Competence of team members is summarized in the table below.",
        "appendix1Documents": [],
        "documentsReviewed": [
          {
            "author": "IPCC",
            "title": "2006 IPCC Guidelines for National Greenhouse Gas Inventories",
            "referencesToDocument": "Vol. 2, Ch. 2",
            "provider": "Project Developer"
          }
        ],
        "cl_id": "N/A",
        "cl_section": "N/A",
        "cl_description": "No clarification, corrective, or forward action requests were raised during this validation.",
        "cl_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
        "cl_documentationProvidedByProjectParticipant": "Not applicable - no finding of this type was raised.",
        "cl_doeAssesment": "Not applicable - no finding of this type was raised.",
        "cl_date": 1787184000,
        "cl_projectParticipantResponseDate": 1787616000,
        "cl_doeAssesmentDate": 1788220800,
        "car_id": "N/A",
        "car_section": "N/A",
        "car_description": "No clarification, corrective, or forward action requests were raised during this validation.",
        "car_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
        "car_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
        "car_doeAssesment": "Not applicable - no finding of this type was raised.",
        "car_date": 1787184000,
        "car_projectParticipantResponseDate": 1787616000,
        "car_doeAssesmentDate": 1788220800,
        "far_id": "N/A",
        "far_section": "N/A",
        "far_description": "No clarification, corrective, or forward action requests were raised during this validation.",
        "far_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
        "far_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
        "far_doeAssesment": "Not applicable - no finding of this type was raised.",
        "far_date": 1787184000,
        "far_projectParticipantResponseDate": 1787616000,
        "far_doeAssesmentDate": 1788220800
      }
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
  "data":
    {
      "projectDetails": {
        "bi_projectTitle": "Erdenet Solar Power JCM Project",
        "bi_applicablePDDVersionNo": "1.0",
        "bi_completionDate": 1790812800,
        "bi_duration": "1 January 2027 - 31 December 2027",
        "bi_projectDeveloper": "Erdenet Solar LLC",
        "bi_appliedMethodologies": "AMS-I.D., Version 18.0, UNFCCC CDM",
        "bi_achievedGHGReductions": "4,500 tCO2e",
        "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
        "bi_versionNoOfMR": "1",
        "bi_monitoringPeriodNo": "1",
        "bi_monitoringNoForMonitoringPeriod": "1",
        "bi_hostParty": "Mongolia",
        "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
        "bi_projectedGHGReductions": "5,000 tCO2e"
      },
      "projectActivityDetails": {
        "pa_monitoringPurpose": "This report covers monitoring of net electricity delivered to the grid during the first monitoring period.",
        "projectParticipants": [
          {
            "partiesInvolved": "Mongolia",
            "projectParticipants": [
              {
                "participant": "Erdenet Solar LLC"
              }
            ]
          }
        ],
        "pa_methodology": "AMS-I.D., Version 18.0, UNFCCC CDM",
        "pa_creditingPeriodType": "Fixed crediting period",
        "pa_projectCreditingPeriod": 1798761600,
        "pa_projectCreditingPeriodEndDate": 2429827200,
        "locationDetailsOfProjectActivity": [
          {
            "locationOfProjectActivity": "Erdenet Solar Site 1",
            "siteNo": "ES-01",
            "province": "Orkhon",
            "district": "Bayan-Undur",
            "city": "Erdenet",
            "geographicalLocationCoordinates": "49.0333,104.0833",
            "additionalDocuments": []
          }
        ]
      },
      "implementationOfProjectActivityDetails": {
        "io_descriptionOfPA": "The project has been implemented as designed with no material deviations.",
        "io_postRegistrationChanges": "None.",
        "io_tempDeviations": "None.",
        "io_corrections": "None.",
        "io_changesToTheStartDate": "None.",
        "io_inclusionOfMP": "Not applicable.",
        "io_permanantMonitoringPlan": "Not applicable.",
        "io_changesToProjectDesign": "None.",
        "io_changesSpecificToAfforestrationOrReforestration": "Not applicable."
      },
      "descriptionOfMonitoringReport": {
        "do_descriptionOfMonitoringSystem": "Net electricity delivered to the grid is continuously metered via a calibrated revenue-grade meter, with monthly recording and quarterly QA/QC checks."
      },
      "dataAndParameterDetails": {
        "dp_dataParameter": "EGy - Net electricity delivered to the grid",
        "dp_dataUnit": "MWh",
        "dp_description": "Net electricity delivered to the grid by the project during the monitoring period, measured continuously via the on-site revenue-grade meter.",
        "dp_sourceOfData": "On-site revenue meter readings",
        "dp_valueApplied": "24,000",
        "dp_choiceOfDataOrMeasurement": "Continuous metering via calibrated revenue-grade meter, calibrated annually per manufacturer specifications and national metrology standards.",
        "dp_purposeOfData": "Calculation of baseline and project emissions",
        "dp_comments": "No anomalies observed during the monitoring period.",
        "dp_implementationOfSamplingPlan": "Not applicable - full metering, no sampling required."
      },
      "calcEmissionReductions": {
        "ce_baselineEmission": "Baseline emissions equal the grid emission factor multiplied by net electricity generated: 0.8541 times 24,000 equals 20,498 tCO2e.",
        "ce_documentUpload": [],
        "ce_projectEmissions": "Zero, per AMS-I.D.",
        "ce_leakage": "None.",
        "netGHGEmissionReductions": {
          "description": "Net GHG emission reductions were calculated as baseline emission reductions minus project emissions minus leakage emissions for the monitoring period.",
          "yearlyGHGEmissionReductions": [
            {
              "vintage": "'"$VINTAGE_TS"'",
              "baselineEmissionReductions": 4500,
              "projectEmissionReductions": 0,
              "leakageEmissionReductions": 0,
              "netEmissionReductions": 4500
            }
          ],
          "totalBaselineEmissionReductions": 4500,
          "totalProjectEmissionReductions": 0,
          "totalLeakageEmissionReductions": 0,
          "totalNetEmissionReductions": 4500,
          "totalNumberOfCreditingYears": 1,
          "avgBaselineEmissionReductions": 4500,
          "avgProjectEmissionReductions": 0,
          "avgLeakageEmissionReductions": 0,
          "avgNetEmissionReductions": 4500
        },
        "item": "Net electricity delivered to grid (EGy)",
        "valueApplied": "24,000 MWh (ex-ante estimate)",
        "actualValues": "24,000 MWh (actual monitored)",
        "ce_remarks": "Actual generation was slightly lower than the ex-ante estimate due to a shorter-than-planned commissioning ramp-up."
      },
      "appendix": {
        "appendix": "Supporting calculation spreadsheets are attached.",
        "a_uploadDoc": [],
        "mrvSourced": false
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
  "data":
    {
      "basicInformation": {
        "b_projectTitle": "Erdenet Solar Power JCM Project",
        "b_scaleOfProject": "1",
        "b_monitoringPeriodDuration": "1 January 2027 - 31 December 2027",
        "b_completionDate": 1791158400,
        "b_versionNoOfMonitoringReport": "1",
        "b_projectDeveloper": "Erdenet Solar LLC",
        "b_appliedMethodologies": "AMS-I.D., Version 18.0, UNFCCC CDM",
        "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
        "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
        "b_versionNoOfVerificationReport": "1",
        "b_monitoringPeriodNo": "1",
        "b_creditingPeriod": "20 years",
        "b_hostParty": "Mongolia",
        "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
        "b_estimatedGHGEmissionReduction": "5,000 tCO2e",
        "b_certfiedGHGReductions": 4500
      },
      "ghgProjectDescription": {
        "g_projectEmissions": "Zero, per AMS-I.D.",
        "g_leakageEmission": "None.",
        "estimatedNetEmissionReductions": [
          {
            "vintage": "'"$VINTAGE_TS"'",
            "baselineEmissionReductions": 4500,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 4500
          }
        ],
        "totalBaselineEmissionReductions": 4500,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 4500,
        "avgBaselineEmissionReductions": 4500,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 4500
      },
      "executiveSummary": {
        "e_executiveSummary": "Steppe Verification Services performed an independent verification of the monitoring report for the period 1 January to 31 December 2027, confirming net emission reductions of 4,500 tCO2e."
      },
      "verificationTeam": {
        "verificationTeamMembers": [
          {
            "role": "TL",
            "typeOfResource": "IR",
            "lastName": "Tuya",
            "firstName": "G.",
            "affliation": "Steppe Verification Services",
            "documentReview": true,
            "onsiteInspections": true,
            "interviews": false,
            "verificationFindings": true
          }
        ],
        "technicalReviews": [
          {
            "role": "verifier",
            "typeOfResource": "IR",
            "lastName": "Munkhbat",
            "firstName": "S.",
            "affliation": "Steppe Verification Services"
          }
        ]
      },
      "applicationOfMateriality": {
        "materialityTable": [
          {
            "riskThatCouldLead": "Metering error in net electricity delivered to the grid",
            "riskLevel": "Low",
            "justification": "Revenue-grade metering with annual calibration provides high confidence in reported generation data.",
            "response": "Cross-checked meter readings against inverter-level generation logs during the site visit."
          }
        ],
        "am_considerationOfMaterialityTextBox": "A materiality threshold of 5 percent was applied; no material discrepancies were identified between reported and verified data."
      },
      "meansOfVerification": {
        "m_meansOfVerification": "Desk review of the monitoring report and supporting metering data, followed by a site visit.",
        "siteInspectionDurationStart": 1789862400,
        "siteInspectionDurationEnd": 1789948800,
        "onSiteInspection": [
          {
            "activity": "Site walkdown and verification of metering equipment",
            "siteLocation": "Erdenet Solar Site 1",
            "teamMember": "G. Tuya",
            "activityPerformedDate": 1789862400
          }
        ],
        "interviewees": [
          {
            "lastName": "Bat-Erdene",
            "firstName": "B.",
            "affliationName": "Erdenet Solar LLC",
            "subject": "Monitoring and metering procedures",
            "teamMember": "G. Tuya",
            "date": 1789862400
          }
        ],
        "samplingApproach": "Not applicable - full metering data reviewed.",
        "clarificationOthers": "",
        "finding-cl-1": 0,
        "finding-car-1": 0,
        "finding-far-1": 0,
        "finding-cl-2": 0,
        "finding-car-2": 0,
        "finding-far-2": 0,
        "finding-cl-3": 0,
        "finding-car-3": 0,
        "finding-far-3": 0,
        "finding-cl-4": 0,
        "finding-car-4": 0,
        "finding-far-4": 0,
        "finding-cl-5": 0,
        "finding-car-5": 0,
        "finding-far-5": 0,
        "finding-cl-6": 0,
        "finding-car-6": 0,
        "finding-far-6": 0,
        "finding-cl-7": 0,
        "finding-car-7": 0,
        "finding-far-7": 0,
        "finding-cl-8": 0,
        "finding-car-8": 0,
        "finding-far-8": 0,
        "finding-cl-9": 0,
        "finding-car-9": 0,
        "finding-far-9": 0,
        "finding-cl-10": 0,
        "finding-car-10": 0,
        "finding-far-10": 0,
        "finding-cl-11": 0,
        "finding-car-11": 0,
        "finding-far-11": 0,
        "finding-cl-12": 0,
        "finding-car-12": 0,
        "finding-far-12": 0,
        "finding-cl-13": 0,
        "finding-car-13": 0,
        "finding-far-13": 0,
        "finding-cl-14": 0,
        "finding-car-14": 0,
        "finding-far-14": 0,
        "finding-cl-15": 0,
        "finding-car-15": 0,
        "finding-far-15": 0,
        "finding-cl-16": 0,
        "finding-car-16": 0,
        "finding-far-16": 0,
        "finding-cl-17": 0,
        "finding-car-17": 0,
        "finding-far-17": 0,
        "finding-cl-18": 0,
        "finding-car-18": 0,
        "finding-far-18": 0,
        "finding-cl-19": 0,
        "finding-car-19": 0,
        "finding-far-19": 0,
        "finding-cl-20": 0,
        "finding-car-20": 0,
        "finding-far-20": 0,
        "cl-total": 0,
        "car-total": 0,
        "far-total": 0
      },
      "verificationFindings": {
        "remainingFARsFromValidation": "No forward action requests remain open from the validation report.",
        "complianceMonitoringReportForm_meansOfVerification": "No findings; requirement fully met.",
        "complianceMonitoringReportForm_findings": "No findings; requirement fully met.",
        "complianceMonitoringReportForm_conclusions": "No findings; requirement fully met.",
        "complianceProjectImplementation_meansOfVerification": "No findings; requirement fully met.",
        "complianceProjectImplementation_findings": "No findings; requirement fully met.",
        "complianceProjectImplementation_conclusions": "No findings; requirement fully met.",
        "temporaryDeviations_meansOfVerification": "No findings; requirement fully met.",
        "temporaryDeviations_findings": "No findings; requirement fully met.",
        "temporaryDeviations_conclusions": "No findings; requirement fully met.",
        "corrections_meansOfVerification": "No findings; requirement fully met.",
        "corrections_findings": "No findings; requirement fully met.",
        "corrections_conclusions": "No findings; requirement fully met.",
        "changesCreditingPeriodStartDate_meansOfVerification": "No findings; requirement fully met.",
        "changesCreditingPeriodStartDate_findings": "No findings; requirement fully met.",
        "changesCreditingPeriodStartDate_conclusions": "No findings; requirement fully met.",
        "inclusionMonitoringPlan_meansOfVerification": "No findings; requirement fully met.",
        "inclusionMonitoringPlan_findings": "No findings; requirement fully met.",
        "inclusionMonitoringPlan_conclusions": "No findings; requirement fully met.",
        "permanentChangesMonitoringPlan_meansOfVerification": "No findings; requirement fully met.",
        "permanentChangesMonitoringPlan_findings": "No findings; requirement fully met.",
        "permanentChangesMonitoringPlan_conclusions": "No findings; requirement fully met.",
        "changesProjectDesign_meansOfVerification": "No findings; requirement fully met.",
        "changesProjectDesign_findings": "No findings; requirement fully met.",
        "changesProjectDesign_conclusions": "No findings; requirement fully met.",
        "changesAfforestationReforestation_meansOfVerification": "No findings; requirement fully met.",
        "changesAfforestationReforestation_findings": "No findings; requirement fully met.",
        "changesAfforestationReforestation_conclusions": "No findings; requirement fully met.",
        "complianceRegisteredMonitoringPlan_meansOfVerification": "No findings; requirement fully met.",
        "complianceRegisteredMonitoringPlan_findings": "No findings; requirement fully met.",
        "complianceRegisteredMonitoringPlan_conclusions": "No findings; requirement fully met.",
        "dataParametersFixedExAnte_meansOfVerification": "No findings; requirement fully met.",
        "dataParametersFixedExAnte_findings": "No findings; requirement fully met.",
        "dataParametersFixedExAnte_conclusions": "No findings; requirement fully met.",
        "dataParametersMonitored_meansOfVerification": "No findings; requirement fully met.",
        "dataParametersMonitored_findings": "No findings; requirement fully met.",
        "dataParametersMonitored_conclusions": "No findings; requirement fully met.",
        "implementationSamplingPlan_meansOfVerification": "No findings; requirement fully met.",
        "implementationSamplingPlan_findings": "No findings; requirement fully met.",
        "implementationSamplingPlan_conclusions": "No findings; requirement fully met.",
        "complianceCalibrationFrequency_meansOfVerification": "No findings; requirement fully met.",
        "complianceCalibrationFrequency_findings": "No findings; requirement fully met.",
        "complianceCalibrationFrequency_conclusions": "No findings; requirement fully met.",
        "calculationBaselineEmissions_meansOfVerification": "No findings; requirement fully met.",
        "calculationBaselineEmissions_findings": "No findings; requirement fully met.",
        "calculationBaselineEmissions_conclusions": "No findings; requirement fully met.",
        "calculationProjectEmissions_meansOfVerification": "No findings; requirement fully met.",
        "calculationProjectEmissions_findings": "No findings; requirement fully met.",
        "calculationProjectEmissions_conclusions": "No findings; requirement fully met.",
        "calculationLeakageEmissions_meansOfVerification": "No findings; requirement fully met.",
        "calculationLeakageEmissions_findings": "No findings; requirement fully met.",
        "calculationLeakageEmissions_conclusions": "No findings; requirement fully met.",
        "summaryGHGEmissionReductions_meansOfVerification": "No findings; requirement fully met.",
        "summaryGHGEmissionReductions_findings": "No findings; requirement fully met.",
        "summaryGHGEmissionReductions_conclusions": "No findings; requirement fully met.",
        "comparisonGHG_meansOfVerification": "No findings; requirement fully met.",
        "comparisonGHG_findings": "No findings; requirement fully met.",
        "comparisonGHG_conclusions": "No findings; requirement fully met.",
        "remarkDif_meansOfVerification": "No findings; requirement fully met.",
        "remarkDif_findings": "No findings; requirement fully met.",
        "remarkDif_conclusions": "No findings; requirement fully met.",
        "actualGHG_meansOfVerification": "No findings; requirement fully met.",
        "actualGHG_findings": "No findings; requirement fully met.",
        "actualGHG_conclusions": "No findings; requirement fully met.",
        "assesmentOfReport_meansOfVerification": "No findings; requirement fully met.",
        "assesmentOfReport_findings": "No findings; requirement fully met.",
        "assesmentOfReport_conclusions": "No findings; requirement fully met.",
        "globalStakeholderConsultation_meansOfVerification": "No findings; requirement fully met.",
        "globalStakeholderConsultation_findings": "No findings; requirement fully met.",
        "globalStakeholderConsultation_conclusions": "No findings; requirement fully met."
      },
      "internalQualityControl": {
        "iq_internalQuality": "Internal technical review completed per the QMS procedures of Steppe Verification Services prior to report issuance."
      },
      "verificationOpinion": {
        "verificationOpinion": "Confirms net GHG emission reductions of 4,500 tCO2e, in conformance with the registered PDD and applied methodology."
      },
      "certificationStatement": {
        "cs_certificationStatement": "Steppe Verification Services hereby certifies 4,500 tCO2e of emission reductions for the monitoring period 1 January to 31 December 2027."
      },
      "appendix1Comments": "Competence of team members summarized below.",
      "appendix1Documents": [],
      "documentsReviewed": [
        {
          "author": "IPCC",
          "title": "2006 IPCC Guidelines for National Greenhouse Gas Inventories",
          "referenceToTheDoc": "Vol. 2, Ch. 2",
          "provider": "Project Developer"
        }
      ],
      "farId": "N/A",
      "farIdDate": 1791158400,
      "sectionNo": "N/A",
      "descriptionOfFAR": "No forward action requests were raised during this verification.",
      "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "responseDate": 1791158400,
      "documentationProvided": "Not applicable - no finding of this type was raised.",
      "doeAssesment": "Not applicable - no finding of this type was raised.",
      "doeDate": 1791158400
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
# — see docs/PLAN.md's Corresponding Adjustment correction note (Phase 2/3).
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

# --- 8b. Ministry (AUTHORITY_SECONDARY) user, for the Tier 3 dual-sig demo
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
log "(Left PENDING intentionally: complete live via docs/DEMO_GUIDE.md — log in as"
log " $MECC_EMAIL and sign Tier 3 as Secondary too, then the DNA can Accept — which is"
log " what fires the Tier 4 CA/ring-fence check and creates the Corresponding Adjustment"
log " register entry.)"

log ""
log "=== Seed complete ==="
log "All demo users share the password: $DEMO_PASSWORD"
log "Project: refId=$PROJECT_REF_ID (Erdenet Solar Power JCM Project)"
log "Erdenet Solar LLC (PD, id=$PD1_ID): admin bat-erdene@erdenetsolar.mn"
log "Khangai Energy Partners LLC (PD, id=$PD2_ID): admin n.oyunaa@khangaienergy.mn"
log "Steppe Verification Services (IC, id=$IC_ID): admin tuya@steppeverify.mn"
log "Ministry of Environment and Climate Change (Ministry, id=$MECC_ORG_ID): admin s.bold@mecc.gov.mn"
log "Ministry (AUTHORITY_SECONDARY): $MECC_EMAIL"
log "Credit balance: Erdenet Solar 3500 (500 reserved pending international transfer), Khangai Energy 1000"

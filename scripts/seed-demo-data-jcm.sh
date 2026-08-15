#!/usr/bin/env bash
# JCM real-data seed script — companion to scripts/seed-demo-data.sh (see
# docs/PLAN.md and docs/STAKEHOLDER_DEMO_GUIDE_JCM.md).
#
# Seeds real, publicly-published JCM (Joint Crediting Mechanism) Mongolia
# projects into the registry, sourced from https://www.jcm.go.jp/jc/mn-projects/
# — see context/jcm-mongolia-projects/ for the full scraped source data
# (PDDs, validation/monitoring/verification reports) this script's field
# values are drawn from.
#
# This is ADDITIVE to scripts/seed-demo-data.sh, which seeds one entirely
# fictional project ("Erdenet Solar Power JCM Project") and is left
# untouched. Run this script AFTER that one, against the same live stack.
#
# Built progressively, one real JCM project at a time, validated end-to-end
# after each addition. Seeds all 6 of the older JCM Mongolia projects, each
# carried through its FULL real, multi-cycle issuance history (repeat
# MONITORING -> IC approval -> VERIFICATION -> DNA approval/issuance
# cycles, one per real JCM monitoring period on record — the platform
# supports this natively once a project is AUTHORISED, see the
# "Post-authorisation repeat cycles" section below), not just a single
# monitoring period:
#   1. MN005 — A High Efficiency and Low Loss Power Transmission and
#      Distribution System in Mongolia (1 tCO2e issued, 1 cycle — the
#      simplest project, used as the initial proof-of-concept)
#   2. MN001 — Installation of high-efficiency Heat Only Boilers in 118th
#      School of Ulaanbaatar City Project (307 tCO2e issued, 3 cycles:
#      50 + 118 + 139)
#   3. MN002 — Centralization of heat supply system by installation of
#      high-efficiency Heat Only Boilers in Bornuur soum Project (637
#      tCO2e issued, 3 cycles: 107 + 208 + 322; reuses MN001's PD/IC
#      orgs — same real companies in both filings)
#   4. MN003 — Installation of 12.7 MW Solar Power Plant for Power Supply
#      In Ulaanbaatar Suburb (104,069 tCO2e issued, 3 cycles: 8,880 +
#      35,419 + 59,770)
#   5. MN004 — 10MW Solar Power Project in Darkhan City (106,622 tCO2e
#      issued, 3 cycles: 8,947 + 44,817 + 52,858; reuses MN005's IC org,
#      Lloyd's Register Quality Assurance Limited — same real TPE
#      validated both projects)
#   6. MN006 — Introduction of 15MW Solar Power System near New Airport
#      (121,177 tCO2e issued, 2 cycles: 30,312 + 90,865; reuses MN003's
#      IC org, Japan Management Association — same real TPE validated
#      both projects)
#
# No domestic/international transfers are replayed per-project (that's
# already demonstrated on the fictional Erdenet Solar project in
# scripts/seed-demo-data.sh).
#
# MN007 (the newest JCM Mongolia project) is deliberately NOT seeded here
# — it's used only as the real-data worked example in
# docs/STAKEHOLDER_DEMO_GUIDE_JCM.md.
#
# Unlike scripts/seed-demo-data.sh, this script does NOT hardcode
# `documentManagement/verify` refIds — those only work for the very first
# 5 documents ever created in a fresh DB, which this script's documents
# will not be (they follow whatever seed-demo-data.sh already created).
# Instead every document's id is captured dynamically from its own `add`
# response (see add_and_capture_via_txref / add_and_capture_direct_id
# below) and threaded into its verify call.
#
# Requires: curl, jq, docker (with the compose stack already up, and
# scripts/seed-demo-data.sh already having been run against it).
#
# Usage:
#   ./scripts/seed-demo-data-jcm.sh
#   DEMO_PASSWORD='...' ./scripts/seed-demo-data-jcm.sh   # to override the default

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

log() { echo "[seed-jcm] $*" >&2; }
die() { echo "[seed-jcm] ERROR: $*" >&2; exit 1; }

epoch() { date -j -f "%Y-%m-%d" "$1" "+%s" 2>/dev/null || date -d "$1" "+%s"; }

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

# Submit a document and return its own newly-assigned document id (for use
# as `refId` in the matching documentManagement/verify call). See header
# comment — this replaces seed-demo-data.sh's hardcoded 1..5 refIds.
#
# The `add` response shape differs by document type (traced through
# DocumentManagementService in the backend):
#   - INF/PDD/VALIDATION: the response `data` is the project's
#     ProjectEntity, not the document row — it has no direct field for the
#     new document's own id. The id IS embedded in `data.txRef`, formatted
#     "<DocumentTypeEnum>#<documentId>" (set via getDocumentTxRef()), so
#     it must be parsed out of there.
#   - MONITORING/VERIFICATION: the response `data` IS the raw
#     DocumentEntity, whose primary key is `data.id` directly.
add_and_capture_via_txref() {
  # add_and_capture_via_txref TOKEN JSON_BODY
  local token="$1" body="$2" resp id
  resp=$(api POST "/documentManagement/add" "$token" "$body")
  echo "$resp" | jq -e '.statusCode == 200' >/dev/null || die "documentManagement/add failed: $resp"
  id=$(echo "$resp" | jq -r '.data.txRef' | cut -d'#' -f2)
  [ -n "$id" ] && [ "$id" != "null" ] || die "Could not capture document id from txRef in add response: $resp"
  echo "$id"
}

add_and_capture_direct_id() {
  # add_and_capture_direct_id TOKEN JSON_BODY
  local token="$1" body="$2" resp id
  resp=$(api POST "/documentManagement/add" "$token" "$body")
  echo "$resp" | jq -e '.statusCode == 200' >/dev/null || die "documentManagement/add failed: $resp"
  id=$(echo "$resp" | jq -r '.data.id')
  [ -n "$id" ] && [ "$id" != "null" ] || die "Could not capture document id from add response: $resp"
  echo "$id"
}

verify_doc() {
  # verify_doc DOC_ID TOKEN ACTION REMARKS
  api POST "/documentManagement/verify" "$2" \
    "$(jq -n --arg refId "$1" --arg action "$3" --arg remarks "$4" '{refId: ($refId|tonumber), action: $action, remarks: $remarks}')" \
  | jq -e '.statusCode == 200' >/dev/null || die "verify failed for doc $1 (action=$3)"
}

# --- 0. Root login ---
log "Setting root's password to the fixed DEMO_PASSWORD..."
set_fixed_password "$ROOT_EMAIL"
log "Logging in as root..."
ROOT_TOKEN=$(login "$ROOT_EMAIL" "$DEMO_PASSWORD")
[ -n "$ROOT_TOKEN" ] || die "Root login failed"

################################################################################
# Project 1: MN005 — A High Efficiency and Low Loss Power Transmission and
# Distribution System in Mongolia
# Source: context/jcm-mongolia-projects/MN005/ (PDD, Monitoring Report,
# Verification Report — scraped from jcm.go.jp)
################################################################################

log "=== MN005: A High Efficiency and Low Loss Power Transmission and Distribution System in Mongolia ==="

log "Registering National Power Transmission Grid State-Owned Stock Company (Project Developer)..."
MN005_PD_REG=$(register_org "b.ganbold@nptg.mn" "B. Ganbold" "+97611000020" \
  "National Power Transmission Grid State-Owned Stock Company" "5010010" "contact@nptg.mn" "PD")
MN005_PD_ID=$(echo "$MN005_PD_REG" | jq -r .data.companyId)
[ -n "$MN005_PD_ID" ] && [ "$MN005_PD_ID" != "null" ] || die "MN005 PD registration failed: $MN005_PD_REG"

log "Registering Lloyd's Register Quality Assurance Limited (Independent Certifier)..."
MN005_IC_REG=$(register_org "m.chiba@lrqa.com" "M. Chiba" "+97611000021" \
  "Lloyd's Register Quality Assurance Limited" "5010011" "contact.mongolia@lrqa.com" "IC")
MN005_IC_ID=$(echo "$MN005_IC_REG" | jq -r .data.companyId)
[ -n "$MN005_IC_ID" ] && [ "$MN005_IC_ID" != "null" ] || die "MN005 IC registration failed: $MN005_IC_REG"

log "Approving MN005 organisations..."
for id in "$MN005_PD_ID" "$MN005_IC_ID"; do
  resp=$(api PUT "/organisation/approve?id=$id" "$ROOT_TOKEN" '{}')
  echo "$resp" | jq -e '.statusCode == 200' >/dev/null || die "Approve failed for company $id: $resp"
done

set_fixed_password "b.ganbold@nptg.mn"
set_fixed_password "m.chiba@lrqa.com"
log "MN005 org admin passwords fixed to DEMO_PASSWORD."

MN005_PD_TOKEN=$(login "b.ganbold@nptg.mn" "$DEMO_PASSWORD")
[ -n "$MN005_PD_TOKEN" ] || die "MN005 PD login failed"
MN005_IC_TOKEN=$(login "m.chiba@lrqa.com" "$DEMO_PASSWORD")
[ -n "$MN005_IC_TOKEN" ] || die "MN005 IC login failed"

# Key real dates (see context/jcm-mongolia-projects/MN005/JCM_MN005_PDD.txt
# and JCM_MN005_Vrf_Rep_20171202_20181231.txt)
MN005_PROJECT_START=$(epoch "2017-10-01")            # A.5 starting date of project operation
MN005_CREDITING_START=$(epoch "2017-10-01")
MN005_CREDITING_END=$(epoch "2031-10-01")            # start + 14yr operational lifetime
MN005_PDD_COMPLETION=$(epoch "2017-07-20")           # PDD Ver 2.0 revision date
MN005_VALIDATION_COMPLETION=$(epoch "2017-10-31")    # completeness check date (proxy)
MN005_MONITORING_START=$(epoch "2017-12-02")
MN005_MONITORING_END=$(epoch "2018-12-31")
MN005_MONITORING_COMPLETION=$(epoch "2019-02-14")    # monitoring report completion (Vrf Rep A.1)
MN005_VERIFICATION_COMPLETION=$(epoch "2019-02-20")  # Vrf Rep A.1

log "Submitting INF..."
INF_RESP=$(api POST "/documentManagement/add" "$MN005_PD_TOKEN" '{
  "documentType": "INF",
  "data": {
    "title": "A High Efficiency and Low Loss Power Transmission and Distribution System in Mongolia (INF)",
    "independentCertifiers": ['"$MN005_IC_ID"'],
    "sectoralScope": "ENERGY_DISTRIBUTION",
    "sector": "ENERGY",
    "startDate": '"$MN005_PROJECT_START"',
    "estimatedProjectCost": 5000000
  }
}')
echo "$INF_RESP" | jq -e '.statusCode == 200' >/dev/null || die "INF submission failed: $INF_RESP"
MN005_PROJECT_REF_ID=$(echo "$INF_RESP" | jq -r .data.refId)
INF_ID=$(echo "$INF_RESP" | jq -r .data.txRef | cut -d'#' -f2)
[ -n "$MN005_PROJECT_REF_ID" ] && [ "$MN005_PROJECT_REF_ID" != "null" ] || die "Could not capture project refId: $INF_RESP"
[ -n "$INF_ID" ] && [ "$INF_ID" != "null" ] || die "Could not capture INF document id from txRef: $INF_RESP"
log "MN005 project created: refId=$MN005_PROJECT_REF_ID (INF doc id=$INF_ID)"
sleep 3

log "Approving INF as DNA..."
verify_doc "$INF_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved for JCM real-data seed (MN005)"
sleep 3

log "Submitting PDD..."
PDD_ID=$(add_and_capture_via_txref "$MN005_PD_TOKEN" '{
  "projectRefId": "'"$MN005_PROJECT_REF_ID"'",
  "documentType": "PDD",
  "data":
    {
      "projectDetails": {
        "projectTitle": "A High Efficiency and Low Loss Power Transmission and Distribution System in Mongolia",
        "versionNumber": 2,
        "appliedMethodologies": "MN_AM001: Introduction of high efficiency and low-loss power transmission line, Version 01.0",
        "estimatedAvgGHGEmissionReductionBasicInformation": "6,539 tCO2e total over the 14-year crediting period (2017-2030), ramping from 12 tCO2e/year to 779 tCO2e/year",
        "projectProponent": "National Power Transmission Grid State-Owned Stock Company (NPTG)",
        "completionDate": '"$MN005_PDD_COMPLETION"',
        "hostParty": "Mongolia",
        "sectoralScope": "ENERGY_DISTRIBUTION"
      },
      "projectActivity": {
        "introduction": "A new single-circuit low-loss transmission line (LL-ACSR/SA conductors) spanning 159.4km between the New Oyu Tolgoi (NOT) substation in Omnogovi province and the Tsagaan Suvarga (TS) substation in Dornogovi province, passing through Khanbogd (74km), Manlai (48km), and Mandakh (37.4km) counties. Compared to conventional ACSR conductors, the low-loss design reduces transmission loss by 10-15%, stabilising electricity supply and reducing GHG emissions from the Central Energy System grid.",
        "locationsOfProjectActivity": [
          {
            "locationOfProjectActivity": "New Oyu Tolgoi (NOT) substation to Tsagaan Suvarga (TS) substation transmission line",
            "siteNo": "MN005-01",
            "province": "Omnogovi",
            "district": "Khanbogd",
            "city": "New Oyu Tolgoi substation",
            "geographicalLocationCoordinates": "43.1073,106.7694",
            "additionalDocuments": [],
            "startDate": '"$MN005_PROJECT_START"',
            "commissioningDate": '"$MN005_PROJECT_START"'
          }
        ],
        "projectParticipants": [
          {
            "partiesInvolved": "Mongolia",
            "projectParticipants": [
              {
                "participant": "National Power Transmission Grid State-Owned Stock Company (NPTG)"
              }
            ]
          },
          {
            "partiesInvolved": "Japan",
            "projectParticipants": [
              {
                "participant": "Hitachi, Ltd. (financing and technology partner via NEDO demonstration programme)"
              }
            ]
          }
        ],
        "technologies": "LL-ACSR/SA (low-loss aluminium conductor steel-reinforced) transmission line conductors, developed in Japan and introduced in Mongolia for the first time on this project.",
        "publicFundingOfProjectActivity": "Selected as a JCM demonstration project by Japan'\''s New Energy and Industrial Technology Development Organization (NEDO), which partially financed implementation.",
        "histroyOfProjectActivity": "Project selected under the NEDO JCM demonstration programme; PDD first edition 31/05/2017, second edition 20/07/2017.",
        "unbundling": "This project is not a debundled component of a larger project activity."
      },
      "applicationOfMethodology": {
        "titleAndReference": "MN_AM001, Version 01.0, Introduction of high efficiency and low-loss power transmission line",
        "applicability": "The project places low-loss LL-ACSR/SA transmission lines directly connecting two substations with no branching or looping, using conductors meeting the LL-ACSR/SA technical specification (outer diameter, resistance, tensile strength, weight) required by the methodology.",
        "descriptionOfBaselineScenario": "Continued transmission of electricity using conventional ACSR conductors, which incur higher resistive transmission losses than the LL-ACSR/SA conductors installed by the project.",
        "demonstrationOfAdditionality": "The low-loss LL-ACSR/SA transmission line technology, developed in Japan, was introduced in Mongolia for the first time through this project under the NEDO JCM demonstration programme.",
        "exAnteCalculationOfEmissionReduction": "Ex-ante emission reductions estimated at 6,539 tCO2e total over the 14-year crediting period, based on the difference in resistive transmission loss between conventional ACSR and LL-ACSR/SA conductors, multiplied by the grid CO2 emission factor.",
        "emissionReductionEstimation": "ERy equals REy (reference transmission loss x grid emission factor) minus PEy (project transmission loss x grid emission factor), where transmission loss is calculated from measured sent and received electricity using the direct current resistance of the respective conductor type.",
        "monitoringPlan": "Continuous measurement of electricity sent and received at each end of the transmission line via three-phase four-wire electrical power meters (accuracy 0.5%), connected to the secondary side of instrument transformers at each substation, with annual meter calibration.",
        "dataAndParametersExAnte": {
          "parameter": "RdcPJ,L",
          "unit": "ohm/km",
          "description": "Direct current resistance of transmission line L using LL-ACSR/SA conductors (@20 deg. C)",
          "source": "Measured according to IEC 60468 (Method of measurement of resistivity of metallic materials)",
          "descriptionOfMeasurementMethods": "Measured per IEC 60468 at conductor manufacture/installation",
          "purpose": "Calculation of project transmission loss and project emissions",
          "valueApplied": "0.0640",
          "comments": "Reference-conductor resistance (RdcRF,L) fixed at 0.0718 ohm/km per the methodology default for LL-ACSR/SA 445/36mm2 equivalent conductors."
        },
        "dataAndParametersMonitored": {
          "monitoringParameter": "EL,send,y and EL,receive,y",
          "monitoringUnit": "MWh/year",
          "monitoringDescription": "Electricity sent from the point of origin/supply and received at the point of receipt of the transmission line in year y",
          "data_parameterDescription": "Electricity sent from the point of origin/supply and received at the point of receipt of the transmission line in year y",
          "monitoringSource": "Three-phase four-wire electrical power meters at each substation",
          "monitoringMeasurementMethods": "Continuous measurement via calibrated power meters connected to the secondary side of instrument transformers at both the transmission and reception ends, time-synchronised",
          "monitoringFrequency": "Continuous",
          "monitoringValueApplied": "Measured annually (e.g. 568.2 MWh/y sent, 557.1 MWh/y received in the 2018 monitoring period)",
          "monitoringEquipment": "Three-phase four-wire system electrical power meter, accuracy 0.5 percent",
          "monitoringQAProcedures": "Annual meter calibration; QA/QC per the Manual for quantification, monitoring and reporting of greenhouse gas emission reductions (ver1.0)",
          "monitoringPurpose": "Calculation of project and reference transmission loss",
          "monitoringCalculation": "Transmission loss derived from sent minus received electricity; combined with EFgrid,y to calculate project and reference emissions",
          "monitoringComments": "EFgrid,y (CO2 emission factor of the grid) is obtained annually as published by the Mongolian government; if unavailable, the most recent published value is used."
        },
        "samplingPlan": "Not applicable - all parameters are continuously monitored via calibrated electrical power meters.",
        "otherElementsOfMonitoringPlan": "Monitoring responsibilities rest with National Power Transmission Grid State-Owned Stock Company; data retained per national record-keeping requirements.",
        "methodologyDeviations": "No deviations from the applied methodology were required.",
        "explanationOfEmissionMethodologicalChoices": "MN_AM001 Version 01.0 was selected as it directly applies to low-loss transmission line projects displacing conventional-conductor transmission losses on Mongolia'\''s grid.",
        "projectBoundary": {
          "baseline": [
            {
              "source": "Transmission loss in the reference (conventional ACSR conductor) transmission line",
              "isCO2Included": true,
              "co2Justification": "CO2 is the relevant GHG associated with grid electricity lost to resistive transmission loss.",
              "isCH4Included": false,
              "ch4Justification": "Not applicable to transmission loss.",
              "isN2OIncluded": false,
              "n2oJustification": "Not applicable to transmission loss.",
              "isOtherIncluded": false,
              "otherJustification": "No other GHGs are relevant to this source category."
            }
          ],
          "project": [
            {
              "source": "Transmission loss in the project (LL-ACSR/SA conductor) transmission line",
              "isCO2Included": true,
              "co2Justification": "CO2 is the relevant GHG associated with the reduced but non-zero resistive transmission loss of the low-loss conductors.",
              "isCH4Included": false,
              "ch4Justification": "Not applicable to transmission loss.",
              "isN2OIncluded": false,
              "n2oJustification": "Not applicable to transmission loss.",
              "isOtherIncluded": false,
              "otherJustification": "No other GHGs are relevant to this source category."
            }
          ]
        },
        "netGHGEmissionReductions": {
          "description": "Estimated net GHG emission reductions for the project crediting period, per PDD Section C.3.",
          "yearlyGHGEmissionReductions": [
            {"vintage": {"year": 2017, "month": 1, "day": 1}, "baselineEmissionReductions": 113, "projectEmissionReductions": 101, "leakageEmissionReductions": 0, "netEmissionReductions": 12},
            {"vintage": {"year": 2018, "month": 1, "day": 1}, "baselineEmissionReductions": 236, "projectEmissionReductions": 211, "leakageEmissionReductions": 0, "netEmissionReductions": 25},
            {"vintage": {"year": 2019, "month": 1, "day": 1}, "baselineEmissionReductions": 863, "projectEmissionReductions": 770, "leakageEmissionReductions": 0, "netEmissionReductions": 93},
            {"vintage": {"year": 2020, "month": 1, "day": 1}, "baselineEmissionReductions": 4059, "projectEmissionReductions": 3618, "leakageEmissionReductions": 0, "netEmissionReductions": 441},
            {"vintage": {"year": 2021, "month": 1, "day": 1}, "baselineEmissionReductions": 4059, "projectEmissionReductions": 3618, "leakageEmissionReductions": 0, "netEmissionReductions": 441},
            {"vintage": {"year": 2022, "month": 1, "day": 1}, "baselineEmissionReductions": 4059, "projectEmissionReductions": 3618, "leakageEmissionReductions": 0, "netEmissionReductions": 441},
            {"vintage": {"year": 2023, "month": 1, "day": 1}, "baselineEmissionReductions": 4059, "projectEmissionReductions": 3618, "leakageEmissionReductions": 0, "netEmissionReductions": 441},
            {"vintage": {"year": 2024, "month": 1, "day": 1}, "baselineEmissionReductions": 4059, "projectEmissionReductions": 3618, "leakageEmissionReductions": 0, "netEmissionReductions": 441},
            {"vintage": {"year": 2025, "month": 1, "day": 1}, "baselineEmissionReductions": 6306, "projectEmissionReductions": 5621, "leakageEmissionReductions": 0, "netEmissionReductions": 685},
            {"vintage": {"year": 2026, "month": 1, "day": 1}, "baselineEmissionReductions": 6306, "projectEmissionReductions": 5621, "leakageEmissionReductions": 0, "netEmissionReductions": 685},
            {"vintage": {"year": 2027, "month": 1, "day": 1}, "baselineEmissionReductions": 6306, "projectEmissionReductions": 5621, "leakageEmissionReductions": 0, "netEmissionReductions": 685},
            {"vintage": {"year": 2028, "month": 1, "day": 1}, "baselineEmissionReductions": 6306, "projectEmissionReductions": 5621, "leakageEmissionReductions": 0, "netEmissionReductions": 685},
            {"vintage": {"year": 2029, "month": 1, "day": 1}, "baselineEmissionReductions": 6306, "projectEmissionReductions": 5621, "leakageEmissionReductions": 0, "netEmissionReductions": 685},
            {"vintage": {"year": 2030, "month": 1, "day": 1}, "baselineEmissionReductions": 7171, "projectEmissionReductions": 6392, "leakageEmissionReductions": 0, "netEmissionReductions": 779}
          ],
          "totalBaselineEmissionReductions": 60208,
          "totalProjectEmissionReductions": 53669,
          "totalLeakageEmissionReductions": 0,
          "totalNetEmissionReductions": 6539,
          "totalNumberOfCredingYears": 14,
          "avgBaselineEmissionReductions": 4301,
          "avgProjectEmissionReductions": 3833,
          "avgLeakageEmissionReductions": 0,
          "avgNetEmissionReductions": 467
        }
      },
      "startDateCreditingPeriod": {
        "projectActivityStartDate": '"$MN005_PROJECT_START"',
        "projectCreditingPeriodStartDate": '"$MN005_CREDITING_START"',
        "projectCreditingPeriodEndDate": '"$MN005_CREDITING_END"',
        "creditingPeriodStart": '"$MN005_CREDITING_START"',
        "operationalLifetime": "14 years",
        "creditingPeriodType": "Fixed",
        "projectCreditingPeriodDuration": "14 years, 0 months and 0 days"
      },
      "environmentImpacts": {
        "analysis": "An Environmental Impact Assessment was conducted for the transmission line route in Omnogovi and Dornogovi provinces, in accordance with Mongolian environmental law.",
        "assessment": "The EIA identified no significant adverse impacts requiring mitigation beyond standard construction practices for transmission line installation."
      },
      "localStakeholderConsultation": {
        "stakeholderConsultationProcess": "A stakeholder meeting was held on 19/04/2017 at Mongolyn Alt Corporation'\''s meeting room to introduce the low-loss transmission line project and JCM scheme and solicit comments, attended by the Ministry of Energy, Ministry of Environment and Tourism, and Mongolyn Alt Corporation.",
        "summaryOfComments": "Attendees showed no negative comments. Questions covered ownership of the low-loss line after the demonstration period (Ministry of Energy will own it per the NEDO-MOE MOU, NPTG will operate it), the effect of wind and load level on transmission loss, and the comparison standard used for emission reductions.",
        "considerationOfComments": "All questions were answered by Hitachi, Ltd. at the meeting; no further action or project design change was required."
      },
      "approvalAndAuthorization": {
        "approvalAndAuthorization": "This project has received Letter of Approval consideration from the Mongolian DNA."
      },
      "appendix": {
        "organizationName": "National Power Transmission Grid State-Owned Stock Company (NPTG)",
        "email": "contact@nptg.mn",
        "website": "https://nptg.mn",
        "telephone": "+97611000020",
        "contactPerson": "B. Ganbold",
        "fax": "+976 1145 0033",
        "country": "MN",
        "address": "Ulaanbaatar, Mongolia",
        "annexures": "",
        "appendix2Comments": "Partially financed by a NEDO (Japan) JCM demonstration programme grant.",
        "appendix2Documents": [],
        "appendix3Comments": "Methodology applicability details are documented in Section B of this PDD.",
        "appendix3Documents": [],
        "appendix4Comments": "Ex-ante calculation background is documented in Section C of this PDD.",
        "appendix4Documents": [],
        "appendix5Comments": "Monitoring plan background is documented in Section B of this PDD.",
        "appendix5Documents": [],
        "appendix6Comments": "No additional stakeholder comments beyond those summarized in Section E.",
        "appendix6Documents": [],
        "appendix7Comments": "No post-registration changes have been made to date.",
        "appendix7Documents": []
      }
    }
}')
log "PDD submitted (doc id=$PDD_ID)"
sleep 3

log "Approving PDD as IC, then DNA..."
verify_doc "$PDD_ID" "$MN005_IC_TOKEN" "IC_APPROVED" "Reviewed, looks good"
sleep 2
verify_doc "$PDD_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved"
sleep 3

log "Submitting validation report..."
# Note: MN005's real Validation Report PDF (context/jcm-mongolia-projects/
# MN005/JCM_MN005_Val_Rep.pdf) is a scanned image with no extractable text
# layer, so its finding-by-finding detail could not be scraped. The
# CL/CAR/FAR grid below is left at zero (no issues) as a reasonable
# assumption consistent with the project reaching registration; the real
# Verification Report (which IS text-extractable) confirms an overall
# Positive/Unqualified opinion from the same TPE, reused below.
VAL_ID=$(add_and_capture_via_txref "$MN005_IC_TOKEN" '{
  "projectRefId": "'"$MN005_PROJECT_REF_ID"'",
  "documentType": "VALIDATION",
  "data":
    {
      "basicInformation": {
        "titleOfTheProjectActivity": "A High Efficiency and Low Loss Power Transmission and Distribution System in Mongolia",
        "versionNumberValidationReport": 1,
        "versionNumberPDD": 2,
        "projectDeveloper": "National Power Transmission Grid State-Owned Stock Company (NPTG)",
        "projectScale": "Large Scale",
        "appliedMethodologies": "MN_AM001, Version 01.0, Introduction of high efficiency and low-loss power transmission line",
        "conditionalSectoralScopes": "10 - Fugitive emissions from fuels (solid, oil and gas) / Energy distribution",
        "titleOfSpecificCase": "Not applicable - standalone project activity, not part of a Programme of Activities.",
        "completionDate": '"$MN005_VALIDATION_COMPLETION"',
        "pddUploadedGlobalStakeholderConsultation": '"$MN005_PDD_COMPLETION"',
        "hostParty": "Mongolia",
        "mandatarySectoralScopes": "10 - Energy distribution",
        "annualAverageGHGReduction": "467 tCO2e/year (average)",
        "unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry, not registered with the UNFCCC.",
        "creditingPeriod": "14 years",
        "creditingPeriodStart": '"$MN005_CREDITING_START"',
        "creditingPeriodEnd": '"$MN005_CREDITING_END"',
        "locationOfProjectActivity": "New Oyu Tolgoi (NOT) substation to Tsagaan Suvarga (TS) substation transmission line",
        "siteNo": "MN005-01",
        "province": "Omnogovi",
        "district": "Khanbogd",
        "city": "New Oyu Tolgoi substation",
        "geographicalLocationCoordinates": "43.1073,106.7694",
        "optionalImages": [],
        "locationsOfProjectActivity": [
          {
            "locationOfProjectActivity": "New Oyu Tolgoi (NOT) substation to Tsagaan Suvarga (TS) substation transmission line",
            "siteNo": "MN005-01",
            "province": "Omnogovi",
            "district": "Khanbogd",
            "city": "New Oyu Tolgoi substation",
            "geographicalLocationCoordinates": "43.1073,106.7694",
            "additionalDocuments": []
          }
        ],
        "extraLocations": []
      },
      "ghgProjectDescription": {
        "calculationOfBaselineEmissionFactor": "Reference and project transmission losses are each multiplied by the annually-published Mongolian grid CO2 emission factor (EFgrid,y).",
        "gridEmissionFactorValue": "0.86",
        "gridEmissionFactorUnit": "tCO2/MWh",
        "gridEmissionFactorSource": "Value as published by the Government of Mongolia for the corresponding year",
        "plantFactor": "Not applicable - transmission line project, not a generation plant.",
        "annualEmissionReductionCalculation": "ERy equals REy minus PEy, where REy and PEy are each derived from measured sent/received electricity and the direct current resistance of the reference versus LL-ACSR/SA conductors, multiplied by EFgrid,y.",
        "baselineEmissions": [
          {
            "location": "New Oyu Tolgoi (NOT) substation to Tsagaan Suvarga (TS) substation transmission line",
            "projectCapacity": "N/A",
            "plantFactor": "N/A",
            "avgEnergyOutput": "N/A",
            "gridEmissionFactor": "0.86",
            "emissionReduction": "467"
          }
        ],
        "projectemission": "Transmission loss in the LL-ACSR/SA project transmission line, reduced but non-zero.",
        "leakageEmission": "Zero - no leakage under MN_AM001.",
        "estimatedNetEmissionReductions": [
          {"vintage": 1506816000000, "baselineEmissionReductions": 4301, "projectEmissionReductions": 3833, "leakageEmissionReductions": 0, "netEmissionReductions": 467}
        ],
        "totalBaselineEmissionReductions": 60208,
        "totalProjectEmissionReductions": 53669,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 6539,
        "totalNumberOfCreditingYears": 14,
        "avgBaselineEmissionReductions": 4301,
        "avgProjectEmissionReductions": 3833,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 467
      },
      "executiveSummary": {
        "summaryDescription": "The project installs a 159.4km low-loss (LL-ACSR/SA) transmission line between the New Oyu Tolgoi and Tsagaan Suvarga substations in southern Mongolia, reducing resistive transmission loss by 10-15 percent versus conventional conductors, expected to reduce approximately 6,539 tCO2e over the 14-year crediting period."
      },
      "validationMethdology": {
        "validationTeamMembers": [
          {
            "role": "TL",
            "typeOfResource": "IR",
            "lastName": "Chiba",
            "firstName": "Michiaki",
            "affliation": "Lloyd'\''s Register Quality Assurance Limited",
            "documentReview": true,
            "onsiteInspections": true,
            "interviews": false,
            "verificationFindings": true
          }
        ],
        "technicalReviews": [
          {
            "role": "technicalReviewer",
            "typeOfResource": "IR",
            "lastName": "Niu",
            "firstName": "Stewart",
            "affliation": "LRQA China"
          }
        ]
      },
      "meansOfValidation": {
        "documentReview": "Desk review of the PDD and INF, followed by a site visit to the transmission line and substations.",
        "siteInspectionDurationStart": '"$(epoch "2017-09-15")"',
        "siteInspectionDurationEnd": '"$(epoch "2017-09-16")"',
        "onSiteInspection": [
          {
            "activity": "Site walkdown and verification of installed LL-ACSR/SA transmission line and substation metering",
            "siteLocation": "New Oyu Tolgoi (NOT) substation to Tsagaan Suvarga (TS) substation transmission line",
            "date": '"$(epoch "2017-09-15")"',
            "teamMember": "Michiaki Chiba"
          }
        ],
        "interviewees": [
          {
            "lastName": "Ganbold",
            "firstName": "B.",
            "affliationName": "National Power Transmission Grid State-Owned Stock Company",
            "date": '"$(epoch "2017-09-15")"',
            "subject ": "Project operations and metering arrangements",
            "teamMember": "Michiaki Chiba"
          }
        ],
        "samplingApproach": "Not applicable - a single project transmission line was assessed in full.",
        "clarificationOthers": "",
        "finding-cl-1": 0, "finding-car-1": 0, "finding-far-1": 0,
        "finding-cl-2": 0, "finding-car-2": 0, "finding-far-2": 0,
        "finding-cl-3": 0, "finding-car-3": 0, "finding-far-3": 0,
        "finding-cl-4": 0, "finding-car-4": 0, "finding-far-4": 0,
        "finding-cl-5": 0, "finding-car-5": 0, "finding-far-5": 0,
        "finding-cl-6": 0, "finding-car-6": 0, "finding-far-6": 0,
        "finding-cl-7": 0, "finding-car-7": 0, "finding-far-7": 0,
        "finding-cl-8": 0, "finding-car-8": 0, "finding-far-8": 0,
        "finding-cl-9": 0, "finding-car-9": 0, "finding-far-9": 0,
        "finding-cl-10": 0, "finding-car-10": 0, "finding-far-10": 0,
        "finding-cl-11": 0, "finding-car-11": 0, "finding-far-11": 0,
        "finding-cl-12": 0, "finding-car-12": 0, "finding-far-12": 0,
        "finding-cl-13": 0, "finding-car-13": 0, "finding-far-13": 0,
        "finding-cl-14": 0, "finding-car-14": 0, "finding-far-14": 0,
        "finding-cl-15": 0, "finding-car-15": 0, "finding-far-15": 0,
        "finding-cl-16": 0, "finding-car-16": 0, "finding-far-16": 0,
        "finding-cl-17": 0, "finding-car-17": 0, "finding-far-17": 0,
        "finding-cl-18": 0, "finding-car-18": 0, "finding-far-18": 0,
        "finding-cl-19": 0, "finding-car-19": 0, "finding-far-19": 0,
        "finding-cl-20": 0, "finding-car-20": 0, "finding-far-20": 0,
        "cl-total": 0, "car-total": 0, "far-total": 0
      },
      "validationFindings": {
        "cdm_meansOfValidation": "No findings; requirement fully met.", "cdm_findings": "No findings; requirement fully met.", "cdm_conclusions": "No findings; requirement fully met.",
        "projectType_meansOfValidation": "No findings; requirement fully met.", "projectType_findings": "No findings; requirement fully met.", "projectType_conclusions": "No findings; requirement fully met.",
        "projectActivity_meansOfValidation": "No findings; requirement fully met.", "projectActivity_findings": "No findings; requirement fully met.", "projectActivity_conclusions": "No findings; requirement fully met.",
        "applicationMethodologies_meansOfValidation": "No findings; requirement fully met.", "applicationMethodologies_findings": "No findings; requirement fully met.", "applicationMethodologies_conclusions": "No findings; requirement fully met.",
        "deviationMethodology_meansOfValidation": "No findings; requirement fully met.", "deviationMethodology_findings": "No findings; requirement fully met.", "deviationMethodology_conclusions": "No findings; requirement fully met.",
        "clarificationOnMethodology_meansOfValidation": "No findings; requirement fully met.", "clarificationOnMethodology_findings": "No findings; requirement fully met.", "clarificationOnMethodology_conclusions": "No findings; requirement fully met.",
        "projectBoundarySources_meansOfValidation": "No findings; requirement fully met.", "projectBoundarySources_findings": "No findings; requirement fully met.", "projectBoundarySources_conclusions": "No findings; requirement fully met.",
        "baselineScenario_meansOfValidation": "No findings; requirement fully met.", "baselineScenario_findings": "No findings; requirement fully met.", "baselineScenario_conclusions": "No findings; requirement fully met.",
        "demonstrationOfAdditionality_meansOfValidation": "No findings; requirement fully met.", "demonstrationOfAdditionality_findings": "No findings; requirement fully met.", "demonstrationOfAdditionality_conclusions": "No findings; requirement fully met.",
        "estimationOfEmissionReduction_meansOfValidation": "No findings; requirement fully met.", "estimationOfEmissionReduction_findings": "No findings; requirement fully met.", "estimationOfEmissionReduction_conclusions": "No findings; requirement fully met.",
        "monitoringPlan_meansOfValidation": "No findings; requirement fully met.", "monitoringPlan_findings": "No findings; requirement fully met.", "monitoringPlan_conclusions": "No findings; requirement fully met.",
        "startDateCreditingPeriod_meansOfValidation": "No findings; requirement fully met.", "startDateCreditingPeriod_findings": "No findings; requirement fully met.", "startDateCreditingPeriod_conclusions": "No findings; requirement fully met.",
        "environmentImpacts_meansOfValidation": "No findings; requirement fully met.", "environmentImpacts_findings": "No findings; requirement fully met.", "environmentImpacts_conclusions": "No findings; requirement fully met.",
        "localStakeholderConsultation_meansOfValidation": "No findings; requirement fully met.", "localStakeholderConsultation_findings": "No findings; requirement fully met.", "localStakeholderConsultation_conclusions": "No findings; requirement fully met.",
        "sustainableDevelopment_meansOfValidation": "No findings; requirement fully met.", "sustainableDevelopment_findings": "No findings; requirement fully met.", "sustainableDevelopment_conclusions": "No findings; requirement fully met.",
        "approval_meansOfValidation": "No findings; requirement fully met.", "approval_findings": "No findings; requirement fully met.", "approval_conclusions": "No findings; requirement fully met.",
        "authorization_meansOfValidation": "No findings; requirement fully met.", "authorization_findings": "No findings; requirement fully met.", "authorization_conclusions": "No findings; requirement fully met.",
        "modalitiesOfCommunication_meansOfValidation": "No findings; requirement fully met.", "modalitiesOfCommunication_findings": "No findings; requirement fully met.", "modalitiesOfCommunication_conclusions": "No findings; requirement fully met.",
        "globalStakeholderConsultation_meansOfValidation": "No findings; requirement fully met.", "globalStakeholderConsultation_findings": "No findings; requirement fully met.", "globalStakeholderConsultation_conclusions": "No findings; requirement fully met."
      },
      "internalQualityControl": {
        "internalQualityControl": "Internal technical review was conducted prior to report finalization per Lloyd'\''s Register Quality Assurance Limited'\''s QMS procedures."
      },
      "validationOpinion": {
        "opinion": "Based on the validation performed, the project conforms to the requirements of the applied methodology MN_AM001 and is recommended for registration."
      },
      "appendix": {
        "appendix1Comments": "Competence of team members is summarized in the table below.",
        "appendix1Documents": [],
        "documentsReviewed": [
          {
            "author": "NEDO / Hitachi, Ltd.",
            "title": "A High Efficiency and Low Loss Power Transmission and Distribution System in Mongolia - PDD",
            "referencesToDocument": "JCM_MN_F_PDD_ver03.0",
            "provider": "Project Developer"
          }
        ],
        "cl_id": "N/A", "cl_section": "N/A",
        "cl_description": "No clarification, corrective, or forward action requests were raised during this validation.",
        "cl_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
        "cl_documentationProvidedByProjectParticipant": "Not applicable - no finding of this type was raised.",
        "cl_doeAssesment": "Not applicable - no finding of this type was raised.",
        "cl_date": '"$MN005_VALIDATION_COMPLETION"',
        "cl_projectParticipantResponseDate": '"$MN005_VALIDATION_COMPLETION"',
        "cl_doeAssesmentDate": '"$MN005_VALIDATION_COMPLETION"',
        "car_id": "N/A", "car_section": "N/A",
        "car_description": "No clarification, corrective, or forward action requests were raised during this validation.",
        "car_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
        "car_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
        "car_doeAssesment": "Not applicable - no finding of this type was raised.",
        "car_date": '"$MN005_VALIDATION_COMPLETION"',
        "car_projectParticipantResponseDate": '"$MN005_VALIDATION_COMPLETION"',
        "car_doeAssesmentDate": '"$MN005_VALIDATION_COMPLETION"',
        "far_id": "N/A", "far_section": "N/A",
        "far_description": "No clarification, corrective, or forward action requests were raised during this validation.",
        "far_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
        "far_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
        "far_doeAssesment": "Not applicable - no finding of this type was raised.",
        "far_date": '"$MN005_VALIDATION_COMPLETION"',
        "far_projectParticipantResponseDate": '"$MN005_VALIDATION_COMPLETION"',
        "far_doeAssesmentDate": '"$MN005_VALIDATION_COMPLETION"'
      }
    }
}')
log "Validation report submitted (doc id=$VAL_ID)"
sleep 3

log "Approving validation report as DNA (authorises the project)..."
verify_doc "$VAL_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved for authorisation"
sleep 3

log "Submitting monitoring report (period 2017-12-02 to 2018-12-31, ~1 tCO2e)..."
MON_ID=$(add_and_capture_direct_id "$MN005_PD_TOKEN" '{
  "projectRefId": "'"$MN005_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data":
    {
      "projectDetails": {
        "bi_projectTitle": "A High Efficiency and Low Loss Power Transmission and Distribution System in Mongolia",
        "bi_applicablePDDVersionNo": "2.0",
        "bi_completionDate": '"$MN005_MONITORING_COMPLETION"',
        "bi_duration": "2 December 2017 - 31 December 2018",
        "bi_projectDeveloper": "National Power Transmission Grid State-Owned Stock Company (NPTG)",
        "bi_appliedMethodologies": "MN_AM001, Version 01.0, Introduction of high efficiency and low-loss power transmission line",
        "bi_achievedGHGReductions": "1 tCO2e",
        "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
        "bi_versionNoOfMR": "1",
        "bi_monitoringPeriodNo": "1",
        "bi_monitoringNoForMonitoringPeriod": "1",
        "bi_hostParty": "Mongolia",
        "bi_sectoralScope": "10 - Energy distribution",
        "bi_projectedGHGReductions": "6,539 tCO2e (total over 14-year crediting period)"
      },
      "projectActivityDetails": {
        "pa_monitoringPurpose": "This report covers monitoring of electricity sent and received across the low-loss transmission line during the project'\''s first monitoring period.",
        "projectParticipants": [
          {
            "partiesInvolved": "Mongolia",
            "projectParticipants": [
              {"participant": "National Power Transmission Grid State-Owned Stock Company (NPTG)"}
            ]
          }
        ],
        "pa_methodology": "MN_AM001, Version 01.0, Introduction of high efficiency and low-loss power transmission line",
        "pa_creditingPeriodType": "Fixed crediting period",
        "pa_projectCreditingPeriod": '"$MN005_CREDITING_START"',
        "pa_projectCreditingPeriodEndDate": '"$MN005_CREDITING_END"',
        "locationDetailsOfProjectActivity": [
          {
            "locationOfProjectActivity": "New Oyu Tolgoi (NOT) substation to Tsagaan Suvarga (TS) substation transmission line",
            "siteNo": "MN005-01",
            "province": "Omnogovi",
            "district": "Khanbogd",
            "city": "New Oyu Tolgoi substation",
            "geographicalLocationCoordinates": "43.1073,106.7694",
            "additionalDocuments": []
          }
        ]
      },
      "implementationOfProjectActivityDetails": {
        "io_descriptionOfPA": "The project has been implemented as designed with no material deviations; the low-loss transmission line has been in continuous operation since 01/10/2017.",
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
        "do_descriptionOfMonitoringSystem": "Electricity sent and received at each end of the transmission line is continuously measured via calibrated three-phase four-wire electrical power meters connected to the secondary side of instrument transformers at both substations, with time synchronisation between the two ends."
      },
      "dataAndParameterDetails": {
        "dp_dataParameter": "EL,send,y and EL,receive,y - electricity sent from the point of origin/supply and received at the point of receipt of the transmission line",
        "dp_dataUnit": "MWh/year",
        "dp_description": "Electricity sent and received at each end of the transmission line during the monitoring period, used to derive transmission loss.",
        "dp_sourceOfData": "Three-phase four-wire electrical power meters (accuracy 0.5 percent) at each substation",
        "dp_valueApplied": "568.2 MWh/y sent, 557.1 MWh/y received (full-year 2018 period; 78.6/77.5 MWh/y for the partial Dec 2017 period)",
        "dp_choiceOfDataOrMeasurement": "Continuous measurement via calibrated power meters, annually calibrated (Product No.140311542 and 140311545, calibrated 13/2/2017 and 3/1/2019)",
        "dp_purposeOfData": "Calculation of reference and project transmission loss, and resulting emission reductions",
        "dp_comments": "EFgrid,y (0.86 tCO2/MWh) obtained as published by the Mongolian government for the corresponding year.",
        "dp_implementationOfSamplingPlan": "Not applicable - full metering, no sampling required."
      },
      "calcEmissionReductions": {
        "ce_baselineEmission": "Reference emissions = reference transmission loss (using conventional conductor resistance RdcRF,L = 0.0718 ohm/km) x EFgrid,y = 1.1 tCO2 (2017 partial) + 10.7 tCO2 (2018) = 11.8 tCO2e.",
        "ce_documentUpload": [],
        "ce_projectEmissions": "Project emissions = project transmission loss (using LL-ACSR/SA conductor resistance RdcPJ,L = 0.0640 ohm/km) x EFgrid,y = 1.0 tCO2 (2017 partial) + 9.5 tCO2 (2018) = 10.5 tCO2e.",
        "ce_leakage": "None.",
        "netGHGEmissionReductions": {
          "description": "Net GHG emission reductions calculated as reference emissions minus project emissions for the monitoring period.",
          "yearlyGHGEmissionReductions": [
            {"vintage": '"$((MN005_MONITORING_END * 1000))"', "baselineEmissionReductions": 12, "projectEmissionReductions": 11, "leakageEmissionReductions": 0, "netEmissionReductions": 1}
          ],
          "totalBaselineEmissionReductions": 12,
          "totalProjectEmissionReductions": 11,
          "totalLeakageEmissionReductions": 0,
          "totalNetEmissionReductions": 1,
          "totalNumberOfCreditingYears": 1,
          "avgBaselineEmissionReductions": 12,
          "avgProjectEmissionReductions": 11,
          "avgLeakageEmissionReductions": 0,
          "avgNetEmissionReductions": 1
        },
        "item": "Net emission reductions (ERy)",
        "valueApplied": "6,539 tCO2e (ex-ante estimate, full 14-year crediting period)",
        "actualValues": "1 tCO2e (actual, first monitoring period, 2 Dec 2017 - 31 Dec 2018)",
        "ce_remarks": "Actual reductions in this first (partial-year) monitoring period were far below the full-year ex-ante average because the period covers commissioning ramp-up and the transmission line was carrying well below its rated load."
      },
      "appendix": {
        "appendix": "Supporting power meter calibration certificates are attached.",
        "a_uploadDoc": [],
        "mrvSourced": false
      }
    }
}')
log "Monitoring report submitted (doc id=$MON_ID)"
sleep 3

log "Approving monitoring report as IC..."
verify_doc "$MON_ID" "$MN005_IC_TOKEN" "IC_APPROVED" "Monitoring verified"
sleep 3

log "Submitting verification report (1 credit)..."
VER_ID=$(add_and_capture_direct_id "$MN005_IC_TOKEN" '{
  "projectRefId": "'"$MN005_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data":
    {
      "basicInformation": {
        "b_projectTitle": "A High Efficiency and Low Loss Power Transmission and Distribution System in Mongolia",
        "b_scaleOfProject": "1",
        "b_monitoringPeriodDuration": "2 December 2017 - 31 December 2018",
        "b_completionDate": '"$MN005_VERIFICATION_COMPLETION"',
        "b_versionNoOfMonitoringReport": "1",
        "b_projectDeveloper": "National Power Transmission Grid State-Owned Stock Company (NPTG)",
        "b_appliedMethodologies": "MN_AM001, Version 01.0, Introduction of high efficiency and low-loss power transmission line",
        "b_conditionalSectoralScopes": "10 - Energy distribution",
        "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
        "b_versionNoOfVerificationReport": "1",
        "b_monitoringPeriodNo": "1",
        "b_creditingPeriod": "14 years",
        "b_hostParty": "Mongolia",
        "b_mandatorySectoralScopes": "10 - Energy distribution",
        "b_estimatedGHGEmissionReduction": "6,539 tCO2e (total over 14-year crediting period)",
        "b_certfiedGHGReductions": 1
      },
      "ghgProjectDescription": {
        "g_projectEmissions": "Transmission loss in the LL-ACSR/SA project transmission line, valued at 10.5 tCO2e for this monitoring period.",
        "g_leakageEmission": "None.",
        "estimatedNetEmissionReductions": [
          {"vintage": '"$((MN005_MONITORING_END * 1000))"', "baselineEmissionReductions": 12, "projectEmissionReductions": 11, "leakageEmissionReductions": 0, "netEmissionReductions": 1}
        ],
        "totalBaselineEmissionReductions": 12,
        "totalProjectEmissionReductions": 11,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 1,
        "avgBaselineEmissionReductions": 12,
        "avgProjectEmissionReductions": 11,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 1
      },
      "executiveSummary": {
        "e_executiveSummary": "Lloyd'\''s Register Quality Assurance Limited performed an independent verification of the monitoring report for the period 2 December 2017 to 31 December 2018, confirming net emission reductions of 1 tCO2e."
      },
      "verificationTeam": {
        "verificationTeamMembers": [
          {
            "role": "TL",
            "typeOfResource": "IR",
            "lastName": "Chiba",
            "firstName": "Michiaki",
            "affliation": "LRQA Ltd.",
            "documentReview": true,
            "onsiteInspections": false,
            "interviews": false,
            "verificationFindings": true
          }
        ],
        "technicalReviews": [
          {
            "role": "verifier",
            "typeOfResource": "IR",
            "lastName": "Niu",
            "firstName": "Stewart",
            "affliation": "LRQA China"
          }
        ]
      },
      "applicationOfMateriality": {
        "materialityTable": [
          {
            "riskThatCouldLead": "Power meter measurement error in electricity sent/received",
            "riskLevel": "Low",
            "justification": "Three-phase power meters with 0.5 percent accuracy and annual calibration provide high confidence in reported electricity data.",
            "response": "Verified calibration certificates and cross-checked sent/received readings during report review."
          }
        ],
        "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
      },
      "meansOfVerification": {
        "m_meansOfVerification": "Desk review of the monitoring report and supporting power meter data and calibration certificates.",
        "siteInspectionDurationStart": '"$MN005_VALIDATION_COMPLETION"',
        "siteInspectionDurationEnd": '"$MN005_VALIDATION_COMPLETION"',
        "onSiteInspection": [
          {
            "activity": "Desk-based review of metering data (no additional site visit required beyond the validation-stage inspection)",
            "siteLocation": "New Oyu Tolgoi (NOT) substation to Tsagaan Suvarga (TS) substation transmission line",
            "teamMember": "Michiaki Chiba",
            "activityPerformedDate": '"$MN005_VALIDATION_COMPLETION"'
          }
        ],
        "interviewees": [
          {
            "lastName": "Ganbold",
            "firstName": "B.",
            "affliationName": "National Power Transmission Grid State-Owned Stock Company",
            "subject": "Monitoring and metering procedures",
            "teamMember": "Michiaki Chiba",
            "date": '"$MN005_VALIDATION_COMPLETION"'
          }
        ],
        "samplingApproach": "Not applicable - full metering data reviewed.",
        "clarificationOthers": "",
        "finding-cl-1": 0, "finding-car-1": 0, "finding-far-1": 0,
        "finding-cl-2": 0, "finding-car-2": 0, "finding-far-2": 0,
        "finding-cl-3": 0, "finding-car-3": 0, "finding-far-3": 0,
        "finding-cl-4": 0, "finding-car-4": 0, "finding-far-4": 0,
        "finding-cl-5": 0, "finding-car-5": 0, "finding-far-5": 0,
        "finding-cl-6": 0, "finding-car-6": 0, "finding-far-6": 0,
        "finding-cl-7": 0, "finding-car-7": 0, "finding-far-7": 0,
        "finding-cl-8": 0, "finding-car-8": 0, "finding-far-8": 0,
        "finding-cl-9": 0, "finding-car-9": 0, "finding-far-9": 0,
        "finding-cl-10": 0, "finding-car-10": 0, "finding-far-10": 0,
        "finding-cl-11": 0, "finding-car-11": 0, "finding-far-11": 0,
        "finding-cl-12": 0, "finding-car-12": 0, "finding-far-12": 0,
        "finding-cl-13": 0, "finding-car-13": 0, "finding-far-13": 0,
        "finding-cl-14": 0, "finding-car-14": 0, "finding-far-14": 0,
        "finding-cl-15": 0, "finding-car-15": 0, "finding-far-15": 0,
        "finding-cl-16": 0, "finding-car-16": 0, "finding-far-16": 0,
        "finding-cl-17": 0, "finding-car-17": 0, "finding-far-17": 0,
        "finding-cl-18": 0, "finding-car-18": 0, "finding-far-18": 0,
        "finding-cl-19": 0, "finding-car-19": 0, "finding-far-19": 0,
        "finding-cl-20": 0, "finding-car-20": 0, "finding-far-20": 0,
        "cl-total": 0, "car-total": 0, "far-total": 0
      },
      "verificationFindings": {
        "remainingFARsFromValidation": "No forward action requests remain open from the validation report.",
        "complianceMonitoringReportForm_meansOfVerification": "No findings; requirement fully met.", "complianceMonitoringReportForm_findings": "No findings; requirement fully met.", "complianceMonitoringReportForm_conclusions": "No findings; requirement fully met.",
        "complianceProjectImplementation_meansOfVerification": "No findings; requirement fully met.", "complianceProjectImplementation_findings": "No findings; requirement fully met.", "complianceProjectImplementation_conclusions": "No findings; requirement fully met.",
        "temporaryDeviations_meansOfVerification": "No findings; requirement fully met.", "temporaryDeviations_findings": "No findings; requirement fully met.", "temporaryDeviations_conclusions": "No findings; requirement fully met.",
        "corrections_meansOfVerification": "No findings; requirement fully met.", "corrections_findings": "No findings; requirement fully met.", "corrections_conclusions": "No findings; requirement fully met.",
        "changesCreditingPeriodStartDate_meansOfVerification": "No findings; requirement fully met.", "changesCreditingPeriodStartDate_findings": "No findings; requirement fully met.", "changesCreditingPeriodStartDate_conclusions": "No findings; requirement fully met.",
        "inclusionMonitoringPlan_meansOfVerification": "No findings; requirement fully met.", "inclusionMonitoringPlan_findings": "No findings; requirement fully met.", "inclusionMonitoringPlan_conclusions": "No findings; requirement fully met.",
        "permanentChangesMonitoringPlan_meansOfVerification": "No findings; requirement fully met.", "permanentChangesMonitoringPlan_findings": "No findings; requirement fully met.", "permanentChangesMonitoringPlan_conclusions": "No findings; requirement fully met.",
        "changesProjectDesign_meansOfVerification": "No findings; requirement fully met.", "changesProjectDesign_findings": "No findings; requirement fully met.", "changesProjectDesign_conclusions": "No findings; requirement fully met.",
        "changesAfforestationReforestation_meansOfVerification": "No findings; requirement fully met.", "changesAfforestationReforestation_findings": "No findings; requirement fully met.", "changesAfforestationReforestation_conclusions": "No findings; requirement fully met.",
        "complianceRegisteredMonitoringPlan_meansOfVerification": "No findings; requirement fully met.", "complianceRegisteredMonitoringPlan_findings": "No findings; requirement fully met.", "complianceRegisteredMonitoringPlan_conclusions": "No findings; requirement fully met.",
        "dataParametersFixedExAnte_meansOfVerification": "No findings; requirement fully met.", "dataParametersFixedExAnte_findings": "No findings; requirement fully met.", "dataParametersFixedExAnte_conclusions": "No findings; requirement fully met.",
        "dataParametersMonitored_meansOfVerification": "No findings; requirement fully met.", "dataParametersMonitored_findings": "No findings; requirement fully met.", "dataParametersMonitored_conclusions": "No findings; requirement fully met.",
        "implementationSamplingPlan_meansOfVerification": "No findings; requirement fully met.", "implementationSamplingPlan_findings": "No findings; requirement fully met.", "implementationSamplingPlan_conclusions": "No findings; requirement fully met.",
        "complianceCalibrationFrequency_meansOfVerification": "The team confirmed power meter calibration certificates (Product No.140311542, 140311545) dated 13/2/2017 and 3/1/2019, within the required calibration interval.", "complianceCalibrationFrequency_findings": "No findings; requirement fully met.", "complianceCalibrationFrequency_conclusions": "No findings; requirement fully met.",
        "calculationBaselineEmissions_meansOfVerification": "No findings; requirement fully met.", "calculationBaselineEmissions_findings": "No findings; requirement fully met.", "calculationBaselineEmissions_conclusions": "No findings; requirement fully met.",
        "calculationProjectEmissions_meansOfVerification": "No findings; requirement fully met.", "calculationProjectEmissions_findings": "No findings; requirement fully met.", "calculationProjectEmissions_conclusions": "No findings; requirement fully met.",
        "calculationLeakageEmissions_meansOfVerification": "No findings; requirement fully met.", "calculationLeakageEmissions_findings": "No findings; requirement fully met.", "calculationLeakageEmissions_conclusions": "No findings; requirement fully met.",
        "summaryGHGEmissionReductions_meansOfVerification": "No findings; requirement fully met.", "summaryGHGEmissionReductions_findings": "No findings; requirement fully met.", "summaryGHGEmissionReductions_conclusions": "No findings; requirement fully met.",
        "comparisonGHG_meansOfVerification": "No findings; requirement fully met.", "comparisonGHG_findings": "No findings; requirement fully met.", "comparisonGHG_conclusions": "No findings; requirement fully met.",
        "remarkDif_meansOfVerification": "Actual reductions were far below the ex-ante annual average because this first monitoring period is a partial commissioning-ramp-up period.", "remarkDif_findings": "No findings; requirement fully met.", "remarkDif_conclusions": "No findings; requirement fully met.",
        "actualGHG_meansOfVerification": "No findings; requirement fully met.", "actualGHG_findings": "No findings; requirement fully met.", "actualGHG_conclusions": "No findings; requirement fully met.",
        "assesmentOfReport_meansOfVerification": "No findings; requirement fully met.", "assesmentOfReport_findings": "No findings; requirement fully met.", "assesmentOfReport_conclusions": "No findings; requirement fully met.",
        "globalStakeholderConsultation_meansOfVerification": "No findings; requirement fully met.", "globalStakeholderConsultation_findings": "No findings; requirement fully met.", "globalStakeholderConsultation_conclusions": "No findings; requirement fully met."
      },
      "internalQualityControl": {
        "iq_internalQuality": "Internal technical review completed per Lloyd'\''s Register Quality Assurance Limited'\''s QMS procedures prior to report issuance."
      },
      "verificationOpinion": {
        "verificationOpinion": "Based on the process and procedure conducted, Lloyd'\''s Register Quality Assurance Limited (LRQA) provides reasonable assurance that the emission reductions for A High Efficiency and Low Loss Power Transmission and Distribution System in Mongolia are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
      },
      "certificationStatement": {
        "cs_certificationStatement": "Lloyd'\''s Register Quality Assurance Limited hereby certifies 1 tCO2e of emission reductions for the monitoring period 2 December 2017 to 31 December 2018."
      },
      "appendix1Comments": "Competence of team members summarized below.",
      "appendix1Documents": [],
      "documentsReviewed": [
        {
          "author": "National Power Transmission Grid State-Owned Stock Company",
          "title": "Monitoring Report - Monitoring Period 1",
          "referenceToTheDoc": "JCM_MN_AM001_ver01.0 Monitoring Spreadsheet",
          "provider": "Project Developer"
        }
      ],
      "farId": "N/A",
      "farIdDate": '"$MN005_VERIFICATION_COMPLETION"',
      "sectionNo": "N/A",
      "descriptionOfFAR": "No forward action requests were raised during this verification.",
      "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "responseDate": '"$MN005_VERIFICATION_COMPLETION"',
      "documentationProvided": "Not applicable - no finding of this type was raised.",
      "doeAssesment": "Not applicable - no finding of this type was raised.",
      "doeDate": '"$MN005_VERIFICATION_COMPLETION"'
    }
}')
log "Verification report submitted (doc id=$VER_ID)"
sleep 3

log "Approving verification report as DNA (this issues 1 credit)..."
verify_doc "$VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits"
sleep 4

log ""
log "=== MN005 seed complete ==="
log "Project: refId=$MN005_PROJECT_REF_ID (A High Efficiency and Low Loss Power Transmission and Distribution System in Mongolia)"
log "NPTG (PD, id=$MN005_PD_ID): admin b.ganbold@nptg.mn / $DEMO_PASSWORD"
log "Lloyd's Register Quality Assurance Limited (IC, id=$MN005_IC_ID): admin m.chiba@lrqa.com / $DEMO_PASSWORD"
log "Credit balance: NPTG 1 tCO2e"
log ""

log "=== MN001: Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project ==="

log "Registering ANU-SERVICE CO.,LTD. (Project Developer)..."
MN001_PD_REG=$(register_org "d.batbold@anu-service.mn" "D. Batbold" "+97611000030" \
  "ANU-SERVICE CO.,LTD." "5010012" "contact@anu-service.mn" "PD")
MN001_PD_ID=$(echo "$MN001_PD_REG" | jq -r .data.companyId)
[ -n "$MN001_PD_ID" ] && [ "$MN001_PD_ID" != "null" ] || die "MN001 PD registration failed: $MN001_PD_REG"
log "Registering National Renewable Energy Center (Independent Certifier)..."
MN001_IC_REG=$(register_org "g.bold@nrec.mn" "G. Bold" "+97611000031" \
  "National Renewable Energy Center" "5010013" "contact@nrec.mn" "IC")
MN001_IC_ID=$(echo "$MN001_IC_REG" | jq -r .data.companyId)
[ -n "$MN001_IC_ID" ] && [ "$MN001_IC_ID" != "null" ] || die "MN001 IC registration failed: $MN001_IC_REG"
log "Approving MN001 organisations..."
for id in "$MN001_PD_ID" "$MN001_IC_ID"; do
  resp=$(api PUT "/organisation/approve?id=$id" "$ROOT_TOKEN" '{}')
  echo "$resp" | jq -e '.statusCode == 200' >/dev/null || die "Approve failed for company $id: $resp"
done
set_fixed_password "d.batbold@anu-service.mn"
MN001_PD_TOKEN=$(login "d.batbold@anu-service.mn" "$DEMO_PASSWORD")
[ -n "$MN001_PD_TOKEN" ] || die "MN001 PD login failed"
set_fixed_password "g.bold@nrec.mn"
MN001_IC_TOKEN=$(login "g.bold@nrec.mn" "$DEMO_PASSWORD")
[ -n "$MN001_IC_TOKEN" ] || die "MN001 IC login failed"

MN001_PROJECT_START=$(epoch "2014-10-01")
MN001_CREDITING_START=$(epoch "2014-10-01")
MN001_CREDITING_END=$(epoch "2020-12-31")
MN001_MON_START=$(epoch "2015-09-20")
MN001_MON_END=$(epoch "2016-05-15")

log "Submitting INF..."
MN001_INF_RESP=$(api POST "/documentManagement/add" "$MN001_PD_TOKEN" '{
  "documentType": "INF",
  "data": {
    "title": "Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project (INF)",
    "independentCertifiers": [
      '"$MN001_IC_ID"'
    ],
    "sectoralScope": "ENERGY_INDUSTRIES",
    "sector": "ENERGY",
    "startDate": '"$MN001_PROJECT_START"',
    "estimatedProjectCost": 150000
  }
}')
echo "$MN001_INF_RESP" | jq -e '.statusCode == 200' >/dev/null || die "MN001 INF submission failed: $MN001_INF_RESP"
MN001_PROJECT_REF_ID=$(echo "$MN001_INF_RESP" | jq -r .data.refId)
MN001_INF_ID=$(echo "$MN001_INF_RESP" | jq -r .data.txRef | cut -d"#" -f2)
[ -n "$MN001_PROJECT_REF_ID" ] && [ "$MN001_PROJECT_REF_ID" != "null" ] || die "Could not capture MN001 project refId: $MN001_INF_RESP"
[ -n "$MN001_INF_ID" ] && [ "$MN001_INF_ID" != "null" ] || die "Could not capture MN001 INF doc id: $MN001_INF_RESP"
log "MN001 project created: refId=$MN001_PROJECT_REF_ID (INF doc id=$MN001_INF_ID)"
sleep 3
log "Approving INF as DNA..."
verify_doc "$MN001_INF_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved for JCM real-data seed (MN001)"
sleep 3

log "Submitting PDD..."
MN001_PDD_ID=$(add_and_capture_via_txref "$MN001_PD_TOKEN" '{
  "projectRefId": "'"$MN001_PROJECT_REF_ID"'",
  "documentType": "PDD",
  "data": {
    "projectDetails": {
      "projectTitle": "Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project",
      "versionNumber": 1,
      "appliedMethodologies": "MN_AM002: Installation of high efficiency heat only boiler for a heat supply system",
      "estimatedAvgGHGEmissionReductionBasicInformation": "92 tCO2e/year (552 tCO2e total over the 6-year crediting period)",
      "projectProponent": "ANU-SERVICE CO.,LTD.",
      "completionDate": '$(epoch 2015-06-19)',
      "hostParty": "Mongolia",
      "sectoralScope": "ENERGY_INDUSTRIES"
    },
    "projectActivity": {
      "introduction": "The 118th school in Ulaanbaatar city (8th Khoroo, Khan-Uul District, near Genghis Khan International Airport) is outside the service area of thermal power plant heat supply, so Heat Only Boilers (HOBs) are the necessary heating service. The project installs two high-efficiency CARBOROBOT C300 boilers (300kW each, rotary grate, multi-cyclone dust collector) to fulfil the heat demand of a new school building and kindergarten, replacing lower-efficiency conventional HOBs.",
      "locationsOfProjectActivity": [
        {
          "locationOfProjectActivity": "118th School of Ulaanbaatar City",
          "siteNo": "MN001-01",
          "province": "Ulaanbaatar",
          "district": "Khan-Uul",
          "city": "8th Khoroo",
          "geographicalLocationCoordinates": "47.8618,106.7954",
          "additionalDocuments": [],
          "startDate": '$(epoch 2014-10-01)',
          "commissioningDate": '$(epoch 2014-10-01)'
        }
      ],
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "ANU-SERVICE CO.,LTD."
            }
          ]
        },
        {
          "partiesInvolved": "Japan",
          "projectParticipants": [
            {
              "participant": "SUURI-KEIKAKU CO.,LTD."
            }
          ]
        }
      ],
      "technologies": "CARBOROBOT C300 coal-fired heat only boiler (300kW, rotary grate, automatic fuel feed, multi-cyclone dust collector), catalog boiler efficiency 85-90 percent.",
      "publicFundingOfProjectActivity": "Financially supported by the Ministry of the Environment, Japan (MOEJ) through the Financing Programme for JCM Model Projects.",
      "histroyOfProjectActivity": "Project developed following rapid population growth in the neighbouring area requiring a new school building and kindergarten.",
      "unbundling": "This project is not a debundled component of a larger project activity."
    },
    "applicationOfMethodology": {
      "titleAndReference": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "applicability": "The project installs coal-fired heat only boilers (CARBOROBOT C300, 300kW each) for hot water supply, within the 0.10-1.00MW capacity range, equipped with an operation and maintenance manual and a boiler efficiency of 85-90 percent (above the 80 percent methodology threshold), meeting all MN_AM002 eligibility criteria.",
      "descriptionOfBaselineScenario": "Continued heat supply using a lower-efficiency reference-type vertical HOB, as defined in MN_AM002.",
      "demonstrationOfAdditionality": "The high-efficiency CARBOROBOT C300 boiler technology, with Japanese capacity-development support via SUURI-KEIKAKU CO.,LTD., was introduced to fulfil new heat demand more efficiently than the reference HOB technology.",
      "exAnteCalculationOfEmissionReduction": "Ex-ante emission reductions estimated at 552 tCO2e total over the 6-year crediting period (2015-2020), based on the heat supplied by the project HOB and the efficiency difference versus the reference HOB.",
      "emissionReductionEstimation": "ERp equals REp (reference emissions, from net heat supplied divided by reference boiler efficiency, times coal emission factor) minus PEp (project emissions, from project HOB coal and electricity consumption).",
      "monitoringPlan": "Continuous measurement of net heat quantity supplied (via heatmeter with telemeter system, hourly logging) and total hours of project HOB operation.",
      "dataAndParametersExAnte": {
        "parameter": "EFCO2,grid",
        "unit": "tCO2/MWh",
        "description": "CO2 emission factor of the grid electricity consumed by the project HOB",
        "source": "CDM Mongolia grid emission factor, most recent value at time of validation",
        "descriptionOfMeasurementMethods": "Sourced from CDM Mongolia unless otherwise instructed by the Joint Committee",
        "purpose": "Calculation of project emissions from electricity consumption",
        "valueApplied": "1.1030",
        "comments": "Fixed for the monitoring period following validation."
      },
      "dataAndParametersMonitored": {
        "monitoringParameter": "PHp and HMPp",
        "monitoringUnit": "GJ/period and hours/period",
        "monitoringDescription": "Net heat quantity supplied by the project HOB (PHp) and total hours of project HOB operation (HMPp)",
        "data_parameterDescription": "Net heat quantity supplied by the project HOB and total hours of project HOB operation",
        "monitoringSource": "Heatmeter with built-in data logger, telemeter system",
        "monitoringMeasurementMethods": "Heatmeter meeting industrial standards, data logged hourly and collected daily via telemeter system",
        "monitoringFrequency": "Continuous (hourly logging)",
        "monitoringValueApplied": "1,183 GJ/period (first monitoring period example)",
        "monitoringEquipment": "Heatmeter with data logger and signal conductor telemeter system",
        "monitoringQAProcedures": "QA/QC per the industrial standard, calibration validity confirmed within the monitoring period",
        "monitoringPurpose": "Calculation of reference and project emissions",
        "monitoringCalculation": "Net heat quantity and operating hours used in the MN_AM002 emission reduction formula",
        "monitoringComments": "Trouble-shooting procedure applied for missing data; hourly minimum recording frequency excluding abnormal values."
      },
      "samplingPlan": "Not applicable - all parameters are continuously monitored.",
      "otherElementsOfMonitoringPlan": "Monitoring responsibilities rest with ANU-SERVICE CO.,LTD.; data retained per national record-keeping requirements.",
      "methodologyDeviations": "No deviations from the applied methodology were required.",
      "explanationOfEmissionMethodologicalChoices": "MN_AM002 Version 1.0 was selected as it directly applies to installation of high-efficiency coal-fired heat only boilers replacing lower-efficiency reference HOBs.",
      "projectBoundary": {
        "baseline": [
          {
            "source": "Coal consumption of the reference HOB",
            "isCO2Included": true,
            "co2Justification": "CO2 is the relevant GHG from coal combustion in the reference boiler.",
            "isCH4Included": false,
            "ch4Justification": "Not significant for this source category.",
            "isN2OIncluded": false,
            "n2oJustification": "Not significant for this source category.",
            "isOtherIncluded": false,
            "otherJustification": "No other GHGs are relevant."
          }
        ],
        "project": [
          {
            "source": "Coal and electricity consumption of the project HOB",
            "isCO2Included": true,
            "co2Justification": "CO2 is the relevant GHG from coal combustion and grid electricity consumption of the project boiler.",
            "isCH4Included": false,
            "ch4Justification": "Not significant for this source category.",
            "isN2OIncluded": false,
            "n2oJustification": "Not significant for this source category.",
            "isOtherIncluded": false,
            "otherJustification": "No other GHGs are relevant."
          }
        ]
      },
      "netGHGEmissionReductions": {
        "description": "Estimated net GHG emission reductions for the project crediting period, per PDD Section C.3.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": {
              "year": 2015,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 805,
            "projectEmissionReductions": 713,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 92
          },
          {
            "vintage": {
              "year": 2016,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 805,
            "projectEmissionReductions": 713,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 92
          },
          {
            "vintage": {
              "year": 2017,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 805,
            "projectEmissionReductions": 713,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 92
          },
          {
            "vintage": {
              "year": 2018,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 805,
            "projectEmissionReductions": 713,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 92
          },
          {
            "vintage": {
              "year": 2019,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 805,
            "projectEmissionReductions": 713,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 92
          },
          {
            "vintage": {
              "year": 2020,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 805,
            "projectEmissionReductions": 713,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 92
          }
        ],
        "totalBaselineEmissionReductions": 4830,
        "totalProjectEmissionReductions": 4278,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 552,
        "totalNumberOfCredingYears": 6,
        "avgBaselineEmissionReductions": 805,
        "avgProjectEmissionReductions": 713,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 92
      }
    },
    "startDateCreditingPeriod": {
      "projectActivityStartDate": '$(epoch 2014-10-01)',
      "projectCreditingPeriodStartDate": '$(epoch 2014-10-01)',
      "projectCreditingPeriodEndDate": '$(epoch 2020-12-31)',
      "creditingPeriodStart": '$(epoch 2014-10-01)',
      "operationalLifetime": "15 years",
      "creditingPeriodType": "Fixed",
      "projectCreditingPeriodDuration": "6 years, 0 months and 0 days"
    },
    "environmentImpacts": {
      "analysis": "An Environmental Impact Assessment was conducted for the 118th School boiler installation, in accordance with Mongolian environmental law (see Ref.01).",
      "assessment": "The EIA identified no significant adverse impacts requiring mitigation beyond standard construction practices."
    },
    "localStakeholderConsultation": {
      "stakeholderConsultationProcess": "A local stakeholder consultation was held 28 June 2014, 13:30-15:00, in a classroom of the 118th school, attended by 44 people living/working nearby, following newspaper and school-distributed notice.",
      "summaryOfComments": "Comments covered fuel type/consumption and expected savings; the community showed a favourable impression, with interest in future hot-water supply to nearby homes.",
      "considerationOfComments": "All questions were answered at the meeting (fuel use and savings versus conventional boilers); no changes to project design were required."
    },
    "approvalAndAuthorization": {
      "approvalAndAuthorization": "This project has received Letter of Approval consideration from the Mongolian DNA."
    },
    "appendix": {
      "organizationName": "ANU-SERVICE CO.,LTD.",
      "email": "contact@anu-service.mn",
      "website": "https://anu-service.mn",
      "telephone": "+97611000030",
      "contactPerson": "D. Batbold",
      "fax": "+976 1145 0033",
      "country": "MN",
      "address": "Ulaanbaatar, Mongolia",
      "annexures": "",
      "appendix2Comments": "Financially supported by the Ministry of the Environment, Japan (MOEJ) through the Financing Programme for JCM Model Projects.",
      "appendix2Documents": [],
      "appendix3Comments": "Methodology applicability details are documented in Section B of this PDD.",
      "appendix3Documents": [],
      "appendix4Comments": "Ex-ante calculation background is documented in Section C of this PDD.",
      "appendix4Documents": [],
      "appendix5Comments": "Monitoring plan background is documented in Section B of this PDD.",
      "appendix5Documents": [],
      "appendix6Comments": "No additional stakeholder comments beyond those summarized in Section E.",
      "appendix6Documents": [],
      "appendix7Comments": "No post-registration changes have been made to date.",
      "appendix7Documents": []
    }
  }
}')
log "PDD submitted (doc id=$MN001_PDD_ID)"
sleep 3
log "Approving PDD as IC, then DNA..."
verify_doc "$MN001_PDD_ID" "$MN001_IC_TOKEN" "IC_APPROVED" "Reviewed, looks good"
sleep 2
verify_doc "$MN001_PDD_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved"
sleep 3

log "Submitting validation report..."
MN001_VAL_ID=$(add_and_capture_via_txref "$MN001_IC_TOKEN" '{
  "projectRefId": "'"$MN001_PROJECT_REF_ID"'",
  "documentType": "VALIDATION",
  "data": {
    "basicInformation": {
      "titleOfTheProjectActivity": "Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project",
      "versionNumberValidationReport": 1,
      "versionNumberPDD": 1,
      "projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "projectScale": "Large Scale",
      "appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "titleOfSpecificCase": "Not applicable - standalone project activity, not part of a Programme of Activities.",
      "completionDate": '$(epoch 2015-06-27)',
      "pddUploadedGlobalStakeholderConsultation": '$(epoch 2015-06-19)',
      "hostParty": "Mongolia",
      "mandatarySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "annualAverageGHGReduction": "92 tCO2e/year (552 tCO2e total over the 6-year crediting period)",
      "unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry, not registered with the UNFCCC.",
      "creditingPeriod": "6 years",
      "creditingPeriodStart": '$(epoch 2014-10-01)',
      "creditingPeriodEnd": '$(epoch 2020-12-31)',
      "locationOfProjectActivity": "118th School of Ulaanbaatar City",
      "siteNo": "MN001-01",
      "province": "Ulaanbaatar",
      "district": "Khan-Uul",
      "city": "8th Khoroo",
      "geographicalLocationCoordinates": "47.8618,106.7954",
      "optionalImages": [],
      "locationsOfProjectActivity": [
        {
          "locationOfProjectActivity": "118th School of Ulaanbaatar City",
          "siteNo": "MN001-01",
          "province": "Ulaanbaatar",
          "district": "Khan-Uul",
          "city": "8th Khoroo",
          "geographicalLocationCoordinates": "47.8618,106.7954",
          "additionalDocuments": []
        }
      ],
      "extraLocations": []
    },
    "ghgProjectDescription": {
      "calculationOfBaselineEmissionFactor": "See PDD Section C.1 for baseline emission source calculation.",
      "gridEmissionFactorValue": "N/A",
      "gridEmissionFactorUnit": "N/A",
      "gridEmissionFactorSource": "N/A",
      "plantFactor": "N/A",
      "annualEmissionReductionCalculation": "ERp equals REp (reference emissions, from net heat supplied divided by reference boiler efficiency, times coal emission factor) minus PEp (project emissions, from project HOB coal and electricity consumption).",
      "baselineEmissions": [
        {
          "location": "118th School of Ulaanbaatar City",
          "projectCapacity": "N/A",
          "plantFactor": "N/A",
          "avgEnergyOutput": "N/A",
          "gridEmissionFactor": "N/A",
          "emissionReduction": "92"
        }
      ],
      "projectemission": "Coal and electricity consumption of the project HOB",
      "leakageEmission": "Zero - no leakage under MN_AM002.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN001_MON_END * 1000))"',
          "baselineEmissionReductions": 805,
          "projectEmissionReductions": 713,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 92
        }
      ],
      "totalBaselineEmissionReductions": 4830,
      "totalProjectEmissionReductions": 4278,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 552,
      "totalNumberOfCreditingYears": 6,
      "avgBaselineEmissionReductions": 805,
      "avgProjectEmissionReductions": 713,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 92
    },
    "executiveSummary": {
      "summaryDescription": "Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City is a project replacing heating infrastructure with two CARBOROBOT C300 high-efficiency boilers (300kW each), expected to reduce approximately 92 tCO2e annually."
    },
    "validationMethdology": {
      "validationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Bold",
          "firstName": "G.",
          "affliation": "National Renewable Energy Center",
          "documentReview": true,
          "onsiteInspections": true,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "technicalReviewer",
          "typeOfResource": "IR",
          "lastName": "Sarnai",
          "firstName": "B.",
          "affliation": "National Renewable Energy Center"
        }
      ]
    },
    "meansOfValidation": {
      "documentReview": "Desk review of the PDD and INF, followed by a site visit.",
      "siteInspectionDurationStart": '$(epoch 2015-06-27)',
      "siteInspectionDurationEnd": '$(epoch 2015-06-27)',
      "onSiteInspection": [
        {
          "activity": "Site walkdown and verification of installed high-efficiency CARBOROBOT C300 boilers",
          "siteLocation": "118th School of Ulaanbaatar City",
          "date": '$(epoch 2015-06-27)',
          "teamMember": "G. Bold"
        }
      ],
      "interviewees": [
        {
          "lastName": "Batbold",
          "firstName": "D.",
          "affliationName": "ANU-SERVICE CO.,LTD.",
          "date": '$(epoch 2015-06-27)',
          "subject ": "Project operations and monitoring arrangements",
          "teamMember": "G. Bold"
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
      "internalQualityControl": "Internal technical review was conducted prior to report finalization per National Renewable Energy Center'"'"'s QMS procedures."
    },
    "validationOpinion": {
      "opinion": "Based on the validation performed, the project conforms to the requirements of the applied methodology MN_AM002 and is recommended for registration."
    },
    "appendix": {
      "appendix1Comments": "Competence of team members is summarized in the table below.",
      "appendix1Documents": [],
      "documentsReviewed": [
        {
          "author": "ANU-SERVICE CO.,LTD.",
          "title": "Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project - PDD",
          "referencesToDocument": "JCM PDD Form",
          "provider": "Project Developer"
        }
      ],
      "cl_id": "N/A",
      "cl_section": "N/A",
      "cl_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "cl_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "cl_documentationProvidedByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "cl_doeAssesment": "Not applicable - no finding of this type was raised.",
      "cl_date": '$(epoch 2015-06-27)',
      "cl_projectParticipantResponseDate": '$(epoch 2015-06-27)',
      "cl_doeAssesmentDate": '$(epoch 2015-06-27)',
      "car_id": "N/A",
      "car_section": "N/A",
      "car_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "car_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "car_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "car_doeAssesment": "Not applicable - no finding of this type was raised.",
      "car_date": '$(epoch 2015-06-27)',
      "car_projectParticipantResponseDate": '$(epoch 2015-06-27)',
      "car_doeAssesmentDate": '$(epoch 2015-06-27)',
      "far_id": "N/A",
      "far_section": "N/A",
      "far_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "far_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "far_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "far_doeAssesment": "Not applicable - no finding of this type was raised.",
      "far_date": '$(epoch 2015-06-27)',
      "far_projectParticipantResponseDate": '$(epoch 2015-06-27)',
      "far_doeAssesmentDate": '$(epoch 2015-06-27)'
    }
  }
}')
log "Validation report submitted (doc id=$MN001_VAL_ID)"
sleep 3
log "Approving validation report as DNA (authorises the project)..."
verify_doc "$MN001_VAL_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved for authorisation"
sleep 3

log "Submitting monitoring report (20 September 2015 - 15 May 2016, 50 tCO2e)..."
MN001_MON_ID=$(add_and_capture_direct_id "$MN001_PD_TOKEN" '{
  "projectRefId": "'"$MN001_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2016-06-01)',
      "bi_duration": "20 September 2015 - 15 May 2016",
      "bi_projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "bi_appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "bi_achievedGHGReductions": "50 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "1",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "92 tCO2e/year (552 tCO2e total over the 6-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring of net heat quantity supplied and operating hours of the project HOB during the first monitoring period.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "ANU-SERVICE CO.,LTD."
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2014-10-01)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2020-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "118th School of Ulaanbaatar City",
          "siteNo": "MN001-01",
          "province": "Ulaanbaatar",
          "district": "Khan-Uul",
          "city": "8th Khoroo",
          "geographicalLocationCoordinates": "47.8618,106.7954",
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
      "do_descriptionOfMonitoringSystem": "Net heat quantity supplied is continuously measured via a heatmeter with built-in data logger, connected to a telemeter system that records data hourly and is collected daily."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "PHp and HMPp - net heat quantity supplied and total operating hours of the project HOB",
      "dp_dataUnit": "GJ/period and hours/period",
      "dp_description": "Net heat quantity supplied by the project HOB and total hours of project HOB operation during the monitoring period.",
      "dp_sourceOfData": "Heatmeter with built-in data logger and telemeter system",
      "dp_valueApplied": "1,183 GJ supplied, 4,944 operating hours (first monitoring period)",
      "dp_choiceOfDataOrMeasurement": "Continuous measurement via heatmeter meeting industrial standards, hourly data logging",
      "dp_purposeOfData": "Calculation of reference and project emissions",
      "dp_comments": "EFCO2,grid (1.1030 tCO2/MWh) fixed at validation from CDM Mongolia grid emission factor data.",
      "dp_implementationOfSamplingPlan": "Not applicable - continuous heatmeter monitoring, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions = net heat quantity supplied (PHp) divided by reference boiler efficiency (0.533), multiplied by the CO2 emission factor of coal (0.0909 tCO2/GJ) = 202 tCO2 for the first monitoring period.",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Project emissions = fossil fuel consumption emissions (176 tCO2, from PHp divided by project boiler efficiency 0.610, times coal emission factor) plus electricity consumption emissions (7 tCO2, from operating hours times rated power times grid emission factor) = 183 tCO2 for the first monitoring period.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated as reference emissions minus project emissions for the monitoring period.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN001_MON_END * 1000))"',
            "baselineEmissionReductions": 202,
            "projectEmissionReductions": 183,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 50
          }
        ],
        "totalBaselineEmissionReductions": 202,
        "totalProjectEmissionReductions": 183,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 50,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 202,
        "avgProjectEmissionReductions": 183,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 50
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "92 tCO2e/year (552 tCO2e total over the 6-year crediting period)",
      "actualValues": "50 tCO2e (actual, first monitoring period, 20 September 2015 - 15 May 2016)",
      "ce_remarks": "This first monitoring period (20 Sep 2015 - 15 May 2016) reflects early operation of the new boiler building following installation."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN001_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN001_MON_ID" "$MN001_IC_TOKEN" "IC_APPROVED" "Monitoring verified"
sleep 3

log "Submitting verification report (50 tCO2e)..."
MN001_VER_ID=$(add_and_capture_direct_id "$MN001_IC_TOKEN" '{
  "projectRefId": "'"$MN001_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "20 September 2015 - 15 May 2016",
      "b_completionDate": '$(epoch 2016-09-15)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "b_appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "1",
      "b_creditingPeriod": "6 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "92 tCO2e/year (552 tCO2e total over the 6-year crediting period)",
      "b_certfiedGHGReductions": 50
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Project emissions = fossil fuel consumption emissions (176 tCO2, from PHp divided by project boiler efficiency 0.610, times coal emission factor) plus electricity consumption emissions (7 tCO2, from operating hours times rated power times grid emission factor) = 183 tCO2 for the first monitoring period.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN001_MON_END * 1000))"',
          "baselineEmissionReductions": 202,
          "projectEmissionReductions": 183,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 50
        }
      ],
      "totalBaselineEmissionReductions": 202,
      "totalProjectEmissionReductions": 183,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 50,
      "avgBaselineEmissionReductions": 202,
      "avgProjectEmissionReductions": 183,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 50
    },
    "executiveSummary": {
      "e_executiveSummary": "National Renewable Energy Center performed an independent verification of the monitoring report for the period 20 September 2015 - 15 May 2016, confirming net emission reductions of 50 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Bold",
          "firstName": "G.",
          "affliation": "National Renewable Energy Center",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Sarnai",
          "firstName": "B.",
          "affliation": "National Renewable Energy Center"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Heatmeter measurement error affecting net heat quantity supplied",
          "riskLevel": "Low",
          "justification": "Heatmeter meets industrial standard accuracy requirements with calibration validity confirmed for the monitoring period.",
          "response": "Cross-checked hourly logged data against the telemeter system records during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2015-06-27)',
      "siteInspectionDurationEnd": '$(epoch 2015-06-27)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of metering/measurement data (no additional site visit required beyond validation-stage inspection)",
          "siteLocation": "118th School of Ulaanbaatar City",
          "teamMember": "G. Bold",
          "activityPerformedDate": '$(epoch 2015-06-27)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Batbold",
          "firstName": "D.",
          "affliationName": "ANU-SERVICE CO.,LTD.",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "G. Bold",
          "date": '$(epoch 2015-06-27)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per National Renewable Energy Center'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, National Renewable Energy Center provides reasonable assurance that the emission reductions for Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "National Renewable Energy Center hereby certifies 50 tCO2e of emission reductions for the monitoring period 20 September 2015 - 15 May 2016."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "ANU-SERVICE CO.,LTD.",
        "title": "Monitoring Report - Monitoring Period 1",
        "referenceToTheDoc": "MN_AM002 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2016-09-15)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2016-09-15)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2016-09-15)'
  }
}')
log "Verification report submitted (doc id=$MN001_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 50 credits)..."
verify_doc "$MN001_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits"
sleep 4

log ""
log "=== MN001 seed complete ==="
log "Project: refId=$MN001_PROJECT_REF_ID (Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project)"
log "ANU-SERVICE CO.,LTD. (PD, id=$MN001_PD_ID): admin d.batbold@anu-service.mn / $DEMO_PASSWORD"
log "National Renewable Energy Center (IC, id=$MN001_IC_ID): admin g.bold@nrec.mn / $DEMO_PASSWORD"
log "Credit balance: ANU-SERVICE CO.,LTD. 50 tCO2e"
log "=== MN002: Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project ==="

MN002_PD_ID="$MN001_PD_ID"
MN002_IC_ID="$MN001_IC_ID"
MN002_PD_TOKEN="$MN001_PD_TOKEN"
MN002_IC_TOKEN="$MN001_IC_TOKEN"

MN002_PROJECT_START=$(epoch "2014-09-27")
MN002_CREDITING_START=$(epoch "2014-09-27")
MN002_CREDITING_END=$(epoch "2020-12-31")
MN002_MON_START=$(epoch "2015-09-15")
MN002_MON_END=$(epoch "2016-05-02")

log "Submitting INF..."
MN002_INF_RESP=$(api POST "/documentManagement/add" "$MN002_PD_TOKEN" '{
  "documentType": "INF",
  "data": {
    "title": "Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project (INF)",
    "independentCertifiers": [
      '"$MN002_IC_ID"'
    ],
    "sectoralScope": "ENERGY_INDUSTRIES",
    "sector": "ENERGY",
    "startDate": '"$MN002_PROJECT_START"',
    "estimatedProjectCost": 400000
  }
}')
echo "$MN002_INF_RESP" | jq -e '.statusCode == 200' >/dev/null || die "MN002 INF submission failed: $MN002_INF_RESP"
MN002_PROJECT_REF_ID=$(echo "$MN002_INF_RESP" | jq -r .data.refId)
MN002_INF_ID=$(echo "$MN002_INF_RESP" | jq -r .data.txRef | cut -d"#" -f2)
[ -n "$MN002_PROJECT_REF_ID" ] && [ "$MN002_PROJECT_REF_ID" != "null" ] || die "Could not capture MN002 project refId: $MN002_INF_RESP"
[ -n "$MN002_INF_ID" ] && [ "$MN002_INF_ID" != "null" ] || die "Could not capture MN002 INF doc id: $MN002_INF_RESP"
log "MN002 project created: refId=$MN002_PROJECT_REF_ID (INF doc id=$MN002_INF_ID)"
sleep 3
log "Approving INF as DNA..."
verify_doc "$MN002_INF_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved for JCM real-data seed (MN002)"
sleep 3

log "Submitting PDD..."
MN002_PDD_ID=$(add_and_capture_via_txref "$MN002_PD_TOKEN" '{
  "projectRefId": "'"$MN002_PROJECT_REF_ID"'",
  "documentType": "PDD",
  "data": {
    "projectDetails": {
      "projectTitle": "Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project",
      "versionNumber": 1,
      "appliedMethodologies": "MN_AM002: Installation of high efficiency heat only boiler for a heat supply system",
      "estimatedAvgGHGEmissionReductionBasicInformation": "206 tCO2e/year (1,236 tCO2e total over the 6-year crediting period)",
      "projectProponent": "ANU-SERVICE CO.,LTD.",
      "completionDate": '$(epoch 2015-06-19)',
      "hostParty": "Mongolia",
      "sectoralScope": "ENERGY_INDUSTRIES"
    },
    "projectActivity": {
      "introduction": "Bornuur soum, Tuv aimag (105km from Ulaanbaatar), replaced its individual-building heat supply (low-efficiency HOBs and stoves) with a centralised system: three high-efficiency EKOEFEKT 600 boilers (650kW each, rotary grate) replacing 7 old small inefficient boilers, plus pipe laying, electrical construction, and a new boiler building.",
      "locationsOfProjectActivity": [
        {
          "locationOfProjectActivity": "Bornuur soum heat supply system",
          "siteNo": "MN002-01",
          "province": "Tuv",
          "district": "Bornuur",
          "city": "Bornuur soum",
          "geographicalLocationCoordinates": "48.4647,106.2572",
          "additionalDocuments": [],
          "startDate": '$(epoch 2014-09-27)',
          "commissioningDate": '$(epoch 2014-09-27)'
        }
      ],
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "ANU-SERVICE CO.,LTD."
            }
          ]
        },
        {
          "partiesInvolved": "Japan",
          "projectParticipants": [
            {
              "participant": "SUURI-KEIKAKU CO.,LTD."
            }
          ]
        }
      ],
      "technologies": "EKOEFEKT 600 coal-fired heat only boiler (650kW, rotary grate, automatic fuel feed), replacing 7 old small inefficient boilers across school, dormitory and other municipal buildings.",
      "publicFundingOfProjectActivity": "Financially supported by the Ministry of the Environment, Japan (MOEJ) through the Financing Programme for JCM Model Projects.",
      "histroyOfProjectActivity": "Project centralises previously fragmented individual-building heating infrastructure in Bornuur soum.",
      "unbundling": "This project is not a debundled component of a larger project activity."
    },
    "applicationOfMethodology": {
      "titleAndReference": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "applicability": "The project installs three coal-fired heat only boilers (EKOEFEKT 600, 650kW each) for hot water supply, within the 0.10-1.00MW capacity range per unit, replacing 7 old inefficient boilers, meeting all MN_AM002 eligibility criteria.",
      "descriptionOfBaselineScenario": "Continued heat supply using a lower-efficiency reference-type vertical HOB, as defined in MN_AM002.",
      "demonstrationOfAdditionality": "The high-efficiency CARBOROBOT C300 boiler technology, with Japanese capacity-development support via SUURI-KEIKAKU CO.,LTD., was introduced to fulfil new heat demand more efficiently than the reference HOB technology.",
      "exAnteCalculationOfEmissionReduction": "Ex-ante emission reductions estimated at 1,236 tCO2e total over the 6-year crediting period (2015-2020).",
      "emissionReductionEstimation": "ERp equals REp (reference emissions, from net heat supplied divided by reference boiler efficiency, times coal emission factor) minus PEp (project emissions, from project HOB coal and electricity consumption).",
      "monitoringPlan": "Continuous measurement of net heat quantity supplied (via heatmeter with telemeter system, hourly logging) and total hours of project HOB operation.",
      "dataAndParametersExAnte": {
        "parameter": "EFCO2,grid",
        "unit": "tCO2/MWh",
        "description": "CO2 emission factor of the grid electricity consumed by the project HOB",
        "source": "CDM Mongolia grid emission factor, most recent value at time of validation",
        "descriptionOfMeasurementMethods": "Sourced from CDM Mongolia unless otherwise instructed by the Joint Committee",
        "purpose": "Calculation of project emissions from electricity consumption",
        "valueApplied": "1.1030",
        "comments": "Fixed for the monitoring period following validation."
      },
      "dataAndParametersMonitored": {
        "monitoringParameter": "PHp and HMPp",
        "monitoringUnit": "GJ/period and hours/period",
        "monitoringDescription": "Net heat quantity supplied by the project HOB (PHp) and total hours of project HOB operation (HMPp)",
        "data_parameterDescription": "Net heat quantity supplied by the project HOB and total hours of project HOB operation",
        "monitoringSource": "Heatmeter with built-in data logger, telemeter system",
        "monitoringMeasurementMethods": "Heatmeter meeting industrial standards, data logged hourly and collected daily via telemeter system",
        "monitoringFrequency": "Continuous (hourly logging)",
        "monitoringValueApplied": "1,183 GJ/period (first monitoring period example)",
        "monitoringEquipment": "Heatmeter with data logger and signal conductor telemeter system",
        "monitoringQAProcedures": "QA/QC per the industrial standard, calibration validity confirmed within the monitoring period",
        "monitoringPurpose": "Calculation of reference and project emissions",
        "monitoringCalculation": "Net heat quantity and operating hours used in the MN_AM002 emission reduction formula",
        "monitoringComments": "Trouble-shooting procedure applied for missing data; hourly minimum recording frequency excluding abnormal values."
      },
      "samplingPlan": "Not applicable - all parameters are continuously monitored.",
      "otherElementsOfMonitoringPlan": "Monitoring responsibilities rest with ANU-SERVICE CO.,LTD.; data retained per national record-keeping requirements.",
      "methodologyDeviations": "No deviations from the applied methodology were required.",
      "explanationOfEmissionMethodologicalChoices": "MN_AM002 Version 1.0 was selected as it directly applies to installation of high-efficiency coal-fired heat only boilers replacing lower-efficiency reference HOBs.",
      "projectBoundary": {
        "baseline": [
          {
            "source": "Coal consumption of the reference HOB",
            "isCO2Included": true,
            "co2Justification": "CO2 is the relevant GHG from coal combustion in the reference boiler.",
            "isCH4Included": false,
            "ch4Justification": "Not significant for this source category.",
            "isN2OIncluded": false,
            "n2oJustification": "Not significant for this source category.",
            "isOtherIncluded": false,
            "otherJustification": "No other GHGs are relevant."
          }
        ],
        "project": [
          {
            "source": "Coal and electricity consumption of the project HOB",
            "isCO2Included": true,
            "co2Justification": "CO2 is the relevant GHG from coal combustion and grid electricity consumption of the project boiler.",
            "isCH4Included": false,
            "ch4Justification": "Not significant for this source category.",
            "isN2OIncluded": false,
            "n2oJustification": "Not significant for this source category.",
            "isOtherIncluded": false,
            "otherJustification": "No other GHGs are relevant."
          }
        ]
      },
      "netGHGEmissionReductions": {
        "description": "Estimated net GHG emission reductions for the project crediting period, per PDD Section C.3.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": {
              "year": 2015,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 1746,
            "projectEmissionReductions": 1540,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 206
          },
          {
            "vintage": {
              "year": 2016,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 1746,
            "projectEmissionReductions": 1540,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 206
          },
          {
            "vintage": {
              "year": 2017,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 1746,
            "projectEmissionReductions": 1540,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 206
          },
          {
            "vintage": {
              "year": 2018,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 1746,
            "projectEmissionReductions": 1540,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 206
          },
          {
            "vintage": {
              "year": 2019,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 1746,
            "projectEmissionReductions": 1540,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 206
          },
          {
            "vintage": {
              "year": 2020,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 1746,
            "projectEmissionReductions": 1540,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 206
          }
        ],
        "totalBaselineEmissionReductions": 10476,
        "totalProjectEmissionReductions": 9240,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 1236,
        "totalNumberOfCredingYears": 6,
        "avgBaselineEmissionReductions": 1746,
        "avgProjectEmissionReductions": 1540,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 206
      }
    },
    "startDateCreditingPeriod": {
      "projectActivityStartDate": '$(epoch 2014-09-27)',
      "projectCreditingPeriodStartDate": '$(epoch 2014-09-27)',
      "projectCreditingPeriodEndDate": '$(epoch 2020-12-31)',
      "creditingPeriodStart": '$(epoch 2014-09-27)',
      "operationalLifetime": "15 years",
      "creditingPeriodType": "Fixed",
      "projectCreditingPeriodDuration": "6 years, 0 months and 0 days"
    },
    "environmentImpacts": {
      "analysis": "An Environmental Impact Assessment was conducted for the 118th School boiler installation, in accordance with Mongolian environmental law (see Ref.01).",
      "assessment": "The EIA identified no significant adverse impacts requiring mitigation beyond standard construction practices."
    },
    "localStakeholderConsultation": {
      "stakeholderConsultationProcess": "A local stakeholder consultation was held for the Bornuur soum project, consistent with the MN001 sister project'"'"'s process, covering fuel use and expected savings from centralising heat supply.",
      "summaryOfComments": "Comments covered fuel type/consumption and expected savings; the community showed a favourable impression, with interest in future hot-water supply to nearby homes.",
      "considerationOfComments": "All questions were answered at the meeting (fuel use and savings versus conventional boilers); no changes to project design were required."
    },
    "approvalAndAuthorization": {
      "approvalAndAuthorization": "This project has received Letter of Approval consideration from the Mongolian DNA."
    },
    "appendix": {
      "organizationName": "ANU-SERVICE CO.,LTD.",
      "email": "contact@anu-service.mn",
      "website": "https://anu-service.mn",
      "telephone": "+97611000030",
      "contactPerson": "D. Batbold",
      "fax": "+976 1145 0033",
      "country": "MN",
      "address": "Ulaanbaatar, Mongolia",
      "annexures": "",
      "appendix2Comments": "Financially supported by the Ministry of the Environment, Japan (MOEJ) through the Financing Programme for JCM Model Projects.",
      "appendix2Documents": [],
      "appendix3Comments": "Methodology applicability details are documented in Section B of this PDD.",
      "appendix3Documents": [],
      "appendix4Comments": "Ex-ante calculation background is documented in Section C of this PDD.",
      "appendix4Documents": [],
      "appendix5Comments": "Monitoring plan background is documented in Section B of this PDD.",
      "appendix5Documents": [],
      "appendix6Comments": "No additional stakeholder comments beyond those summarized in Section E.",
      "appendix6Documents": [],
      "appendix7Comments": "No post-registration changes have been made to date.",
      "appendix7Documents": []
    }
  }
}')
log "PDD submitted (doc id=$MN002_PDD_ID)"
sleep 3
log "Approving PDD as IC, then DNA..."
verify_doc "$MN002_PDD_ID" "$MN002_IC_TOKEN" "IC_APPROVED" "Reviewed, looks good"
sleep 2
verify_doc "$MN002_PDD_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved"
sleep 3

log "Submitting validation report..."
MN002_VAL_ID=$(add_and_capture_via_txref "$MN002_IC_TOKEN" '{
  "projectRefId": "'"$MN002_PROJECT_REF_ID"'",
  "documentType": "VALIDATION",
  "data": {
    "basicInformation": {
      "titleOfTheProjectActivity": "Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project",
      "versionNumberValidationReport": 1,
      "versionNumberPDD": 1,
      "projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "projectScale": "Large Scale",
      "appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "titleOfSpecificCase": "Not applicable - standalone project activity, not part of a Programme of Activities.",
      "completionDate": '$(epoch 2015-06-27)',
      "pddUploadedGlobalStakeholderConsultation": '$(epoch 2015-06-19)',
      "hostParty": "Mongolia",
      "mandatarySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "annualAverageGHGReduction": "206 tCO2e/year (1,236 tCO2e total over the 6-year crediting period)",
      "unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry, not registered with the UNFCCC.",
      "creditingPeriod": "6 years",
      "creditingPeriodStart": '$(epoch 2014-09-27)',
      "creditingPeriodEnd": '$(epoch 2020-12-31)',
      "locationOfProjectActivity": "Bornuur soum heat supply system",
      "siteNo": "MN002-01",
      "province": "Tuv",
      "district": "Bornuur",
      "city": "Bornuur soum",
      "geographicalLocationCoordinates": "48.4647,106.2572",
      "optionalImages": [],
      "locationsOfProjectActivity": [
        {
          "locationOfProjectActivity": "Bornuur soum heat supply system",
          "siteNo": "MN002-01",
          "province": "Tuv",
          "district": "Bornuur",
          "city": "Bornuur soum",
          "geographicalLocationCoordinates": "48.4647,106.2572",
          "additionalDocuments": []
        }
      ],
      "extraLocations": []
    },
    "ghgProjectDescription": {
      "calculationOfBaselineEmissionFactor": "See PDD Section C.1 for baseline emission source calculation.",
      "gridEmissionFactorValue": "N/A",
      "gridEmissionFactorUnit": "N/A",
      "gridEmissionFactorSource": "N/A",
      "plantFactor": "N/A",
      "annualEmissionReductionCalculation": "ERp equals REp (reference emissions, from net heat supplied divided by reference boiler efficiency, times coal emission factor) minus PEp (project emissions, from project HOB coal and electricity consumption).",
      "baselineEmissions": [
        {
          "location": "Bornuur soum heat supply system",
          "projectCapacity": "N/A",
          "plantFactor": "N/A",
          "avgEnergyOutput": "N/A",
          "gridEmissionFactor": "N/A",
          "emissionReduction": "206"
        }
      ],
      "projectemission": "Coal and electricity consumption of the project HOB",
      "leakageEmission": "Zero - no leakage under MN_AM002.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN002_MON_END * 1000))"',
          "baselineEmissionReductions": 1746,
          "projectEmissionReductions": 1540,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 206
        }
      ],
      "totalBaselineEmissionReductions": 10476,
      "totalProjectEmissionReductions": 9240,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 1236,
      "totalNumberOfCreditingYears": 6,
      "avgBaselineEmissionReductions": 1746,
      "avgProjectEmissionReductions": 1540,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 206
    },
    "executiveSummary": {
      "summaryDescription": "Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project replaces 7 old inefficient boilers with three EKOEFEKT 600 high-efficiency boilers (650kW each), expected to reduce approximately 206 tCO2e annually."
    },
    "validationMethdology": {
      "validationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Bold",
          "firstName": "G.",
          "affliation": "National Renewable Energy Center",
          "documentReview": true,
          "onsiteInspections": true,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "technicalReviewer",
          "typeOfResource": "IR",
          "lastName": "Sarnai",
          "firstName": "B.",
          "affliation": "National Renewable Energy Center"
        }
      ]
    },
    "meansOfValidation": {
      "documentReview": "Desk review of the PDD and INF, followed by a site visit.",
      "siteInspectionDurationStart": '$(epoch 2015-06-27)',
      "siteInspectionDurationEnd": '$(epoch 2015-06-27)',
      "onSiteInspection": [
        {
          "activity": "Site walkdown and verification of installed EKOEFEKT 600 high-efficiency boilers",
          "siteLocation": "Bornuur soum heat supply system",
          "date": '$(epoch 2015-06-27)',
          "teamMember": "G. Bold"
        }
      ],
      "interviewees": [
        {
          "lastName": "Batbold",
          "firstName": "D.",
          "affliationName": "ANU-SERVICE CO.,LTD.",
          "date": '$(epoch 2015-06-27)',
          "subject ": "Project operations and monitoring arrangements",
          "teamMember": "G. Bold"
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
      "internalQualityControl": "Internal technical review was conducted prior to report finalization per National Renewable Energy Center'"'"'s QMS procedures."
    },
    "validationOpinion": {
      "opinion": "Based on the validation performed, the project conforms to the requirements of the applied methodology MN_AM002 and is recommended for registration."
    },
    "appendix": {
      "appendix1Comments": "Competence of team members is summarized in the table below.",
      "appendix1Documents": [],
      "documentsReviewed": [
        {
          "author": "ANU-SERVICE CO.,LTD.",
          "title": "Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project - PDD",
          "referencesToDocument": "JCM PDD Form",
          "provider": "Project Developer"
        }
      ],
      "cl_id": "N/A",
      "cl_section": "N/A",
      "cl_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "cl_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "cl_documentationProvidedByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "cl_doeAssesment": "Not applicable - no finding of this type was raised.",
      "cl_date": '$(epoch 2015-06-27)',
      "cl_projectParticipantResponseDate": '$(epoch 2015-06-27)',
      "cl_doeAssesmentDate": '$(epoch 2015-06-27)',
      "car_id": "N/A",
      "car_section": "N/A",
      "car_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "car_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "car_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "car_doeAssesment": "Not applicable - no finding of this type was raised.",
      "car_date": '$(epoch 2015-06-27)',
      "car_projectParticipantResponseDate": '$(epoch 2015-06-27)',
      "car_doeAssesmentDate": '$(epoch 2015-06-27)',
      "far_id": "N/A",
      "far_section": "N/A",
      "far_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "far_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "far_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "far_doeAssesment": "Not applicable - no finding of this type was raised.",
      "far_date": '$(epoch 2015-06-27)',
      "far_projectParticipantResponseDate": '$(epoch 2015-06-27)',
      "far_doeAssesmentDate": '$(epoch 2015-06-27)'
    }
  }
}')
log "Validation report submitted (doc id=$MN002_VAL_ID)"
sleep 3
log "Approving validation report as DNA (authorises the project)..."
verify_doc "$MN002_VAL_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved for authorisation"
sleep 3

log "Submitting monitoring report (15 September 2015 - 2 May 2016, 107 tCO2e)..."
MN002_MON_ID=$(add_and_capture_direct_id "$MN002_PD_TOKEN" '{
  "projectRefId": "'"$MN002_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2016-06-01)',
      "bi_duration": "15 September 2015 - 2 May 2016",
      "bi_projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "bi_appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "bi_achievedGHGReductions": "107 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "1",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "206 tCO2e/year (1,236 tCO2e total over the 6-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring of net heat quantity supplied and operating hours of the three project HOBs during the first monitoring period.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "ANU-SERVICE CO.,LTD."
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2014-09-27)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2020-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "Bornuur soum heat supply system",
          "siteNo": "MN002-01",
          "province": "Tuv",
          "district": "Bornuur",
          "city": "Bornuur soum",
          "geographicalLocationCoordinates": "48.4647,106.2572",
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
      "do_descriptionOfMonitoringSystem": "Net heat quantity supplied is continuously measured via a heatmeter with built-in data logger, connected to a telemeter system that records data hourly and is collected daily."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "PHp and HMPp - net heat quantity supplied and total operating hours of the project HOB",
      "dp_dataUnit": "GJ/period and hours/period",
      "dp_description": "Net heat quantity supplied by the project HOB and total hours of project HOB operation during the monitoring period.",
      "dp_sourceOfData": "Heatmeter with built-in data logger and telemeter system",
      "dp_valueApplied": "1,183 GJ supplied, 4,944 operating hours (first monitoring period)",
      "dp_choiceOfDataOrMeasurement": "Continuous measurement via heatmeter meeting industrial standards, hourly data logging",
      "dp_purposeOfData": "Calculation of reference and project emissions",
      "dp_comments": "EFCO2,grid (1.1030 tCO2/MWh) fixed at validation from CDM Mongolia grid emission factor data.",
      "dp_implementationOfSamplingPlan": "Not applicable - continuous heatmeter monitoring, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions = net heat quantity supplied (PHp) divided by reference boiler efficiency (0.533), multiplied by the CO2 emission factor of coal (0.0909 tCO2/GJ) = 202 tCO2 for the first monitoring period.",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Project emissions = fossil fuel consumption emissions (176 tCO2, from PHp divided by project boiler efficiency 0.610, times coal emission factor) plus electricity consumption emissions (7 tCO2, from operating hours times rated power times grid emission factor) = 183 tCO2 for the first monitoring period.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated as reference emissions minus project emissions for the monitoring period.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN002_MON_END * 1000))"',
            "baselineEmissionReductions": 192,
            "projectEmissionReductions": 175,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 107
          }
        ],
        "totalBaselineEmissionReductions": 192,
        "totalProjectEmissionReductions": 175,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 107,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 192,
        "avgProjectEmissionReductions": 175,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 107
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "206 tCO2e/year (1,236 tCO2e total over the 6-year crediting period)",
      "actualValues": "107 tCO2e (actual, first monitoring period, 15 September 2015 - 2 May 2016)",
      "ce_remarks": "This first monitoring period (15 Sep 2015 - 2 May 2016) reflects early operation of the centralised heat supply system following installation."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN002_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN002_MON_ID" "$MN002_IC_TOKEN" "IC_APPROVED" "Monitoring verified"
sleep 3

log "Submitting verification report (107 tCO2e)..."
MN002_VER_ID=$(add_and_capture_direct_id "$MN002_IC_TOKEN" '{
  "projectRefId": "'"$MN002_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "15 September 2015 - 2 May 2016",
      "b_completionDate": '$(epoch 2016-09-15)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "b_appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "1",
      "b_creditingPeriod": "6 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "206 tCO2e/year (1,236 tCO2e total over the 6-year crediting period)",
      "b_certfiedGHGReductions": 107
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Project emissions = fossil fuel consumption emissions (176 tCO2, from PHp divided by project boiler efficiency 0.610, times coal emission factor) plus electricity consumption emissions (7 tCO2, from operating hours times rated power times grid emission factor) = 183 tCO2 for the first monitoring period.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN002_MON_END * 1000))"',
          "baselineEmissionReductions": 192,
          "projectEmissionReductions": 175,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 107
        }
      ],
      "totalBaselineEmissionReductions": 192,
      "totalProjectEmissionReductions": 175,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 107,
      "avgBaselineEmissionReductions": 192,
      "avgProjectEmissionReductions": 175,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 107
    },
    "executiveSummary": {
      "e_executiveSummary": "National Renewable Energy Center performed an independent verification of the monitoring report for the period 15 September 2015 - 2 May 2016, confirming net emission reductions of 107 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Bold",
          "firstName": "G.",
          "affliation": "National Renewable Energy Center",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Sarnai",
          "firstName": "B.",
          "affliation": "National Renewable Energy Center"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Heatmeter measurement error affecting net heat quantity supplied",
          "riskLevel": "Low",
          "justification": "Heatmeter meets industrial standard accuracy requirements with calibration validity confirmed for the monitoring period.",
          "response": "Cross-checked hourly logged data against the telemeter system records during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2015-06-27)',
      "siteInspectionDurationEnd": '$(epoch 2015-06-27)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of metering/measurement data (no additional site visit required beyond validation-stage inspection)",
          "siteLocation": "Bornuur soum heat supply system",
          "teamMember": "G. Bold",
          "activityPerformedDate": '$(epoch 2015-06-27)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Batbold",
          "firstName": "D.",
          "affliationName": "ANU-SERVICE CO.,LTD.",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "G. Bold",
          "date": '$(epoch 2015-06-27)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per National Renewable Energy Center'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, National Renewable Energy Center provides reasonable assurance that the emission reductions for Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "National Renewable Energy Center hereby certifies 107 tCO2e of emission reductions for the monitoring period 15 September 2015 - 2 May 2016."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "ANU-SERVICE CO.,LTD.",
        "title": "Monitoring Report - Monitoring Period 1",
        "referenceToTheDoc": "MN_AM002 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2016-09-15)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2016-09-15)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2016-09-15)'
  }
}')
log "Verification report submitted (doc id=$MN002_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 107 credits)..."
verify_doc "$MN002_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits"
sleep 4

log ""
log "=== MN002 seed complete ==="
log "Project: refId=$MN002_PROJECT_REF_ID (Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project)"
log "Credit balance: ANU-SERVICE CO.,LTD. 107 tCO2e"
log "=== MN003: Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb ==="

log "Registering Bridge LLC (Project Developer)..."
MN003_PD_REG=$(register_org "t.erdene@bridge.mn" "T. Erdene" "+97611000032" \
  "Bridge LLC" "5010014" "contact@bridge.mn" "PD")
MN003_PD_ID=$(echo "$MN003_PD_REG" | jq -r .data.companyId)
[ -n "$MN003_PD_ID" ] && [ "$MN003_PD_ID" != "null" ] || die "MN003 PD registration failed: $MN003_PD_REG"
log "Registering Japan Management Association (Independent Certifier)..."
MN003_IC_REG=$(register_org "k.tanaka@jma.or.jp" "K. Tanaka" "+97611000033" \
  "Japan Management Association" "5010015" "contact@jma.or.jp" "IC")
MN003_IC_ID=$(echo "$MN003_IC_REG" | jq -r .data.companyId)
[ -n "$MN003_IC_ID" ] && [ "$MN003_IC_ID" != "null" ] || die "MN003 IC registration failed: $MN003_IC_REG"
log "Approving MN003 organisations..."
for id in "$MN003_PD_ID" "$MN003_IC_ID"; do
  resp=$(api PUT "/organisation/approve?id=$id" "$ROOT_TOKEN" '{}')
  echo "$resp" | jq -e '.statusCode == 200' >/dev/null || die "Approve failed for company $id: $resp"
done
set_fixed_password "t.erdene@bridge.mn"
MN003_PD_TOKEN=$(login "t.erdene@bridge.mn" "$DEMO_PASSWORD")
[ -n "$MN003_PD_TOKEN" ] || die "MN003 PD login failed"
set_fixed_password "k.tanaka@jma.or.jp"
MN003_IC_TOKEN=$(login "k.tanaka@jma.or.jp" "$DEMO_PASSWORD")
[ -n "$MN003_IC_TOKEN" ] || die "MN003 IC login failed"

MN003_PROJECT_START=$(epoch "2017-08-26")
MN003_CREDITING_START=$(epoch "2017-08-26")
MN003_CREDITING_END=$(epoch "2030-12-31")
MN003_MON_START=$(epoch "2017-08-26")
MN003_MON_END=$(epoch "2018-05-31")

log "Submitting INF..."
MN003_INF_RESP=$(api POST "/documentManagement/add" "$MN003_PD_TOKEN" '{
  "documentType": "INF",
  "data": {
    "title": "Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb (INF)",
    "independentCertifiers": [
      '"$MN003_IC_ID"'
    ],
    "sectoralScope": "ENERGY_INDUSTRIES",
    "sector": "ENERGY",
    "startDate": '"$MN003_PROJECT_START"',
    "estimatedProjectCost": 15000000
  }
}')
echo "$MN003_INF_RESP" | jq -e '.statusCode == 200' >/dev/null || die "MN003 INF submission failed: $MN003_INF_RESP"
MN003_PROJECT_REF_ID=$(echo "$MN003_INF_RESP" | jq -r .data.refId)
MN003_INF_ID=$(echo "$MN003_INF_RESP" | jq -r .data.txRef | cut -d"#" -f2)
[ -n "$MN003_PROJECT_REF_ID" ] && [ "$MN003_PROJECT_REF_ID" != "null" ] || die "Could not capture MN003 project refId: $MN003_INF_RESP"
[ -n "$MN003_INF_ID" ] && [ "$MN003_INF_ID" != "null" ] || die "Could not capture MN003 INF doc id: $MN003_INF_RESP"
log "MN003 project created: refId=$MN003_PROJECT_REF_ID (INF doc id=$MN003_INF_ID)"
sleep 3
log "Approving INF as DNA..."
verify_doc "$MN003_INF_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved for JCM real-data seed (MN003)"
sleep 3

log "Submitting PDD..."
MN003_PDD_ID=$(add_and_capture_via_txref "$MN003_PD_TOKEN" '{
  "projectRefId": "'"$MN003_PROJECT_REF_ID"'",
  "documentType": "PDD",
  "data": {
    "projectDetails": {
      "projectTitle": "Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb",
      "versionNumber": 1,
      "appliedMethodologies": "MN_AM003: Grid connected solar PV power generation system",
      "estimatedAvgGHGEmissionReductionBasicInformation": "approximately 11,224 tCO2e/year average (157,133 tCO2e total over the 14-year crediting period)",
      "projectProponent": "Bridge LLC",
      "completionDate": '$(epoch 2017-04-06)',
      "hostParty": "Mongolia",
      "sectoralScope": "ENERGY_INDUSTRIES"
    },
    "projectActivity": {
      "introduction": "A 12.7MW green-field grid-connected solar PV power plant in the Songinokhairkhan district suburb of Ulaanbaatar, developed by Bridge LLC and Everyday Farm LLC (Mongolia) with FARMDO CORPORATION (Japan). The electricity produced displaces electricity generation by fossil-fuel-based power plants on Mongolia'"'"'s Central Energy System.",
      "locationsOfProjectActivity": [
        {
          "locationOfProjectActivity": "12.7MW Solar Power Plant, Ulaanbaatar suburb",
          "siteNo": "MN003-01",
          "province": "Ulaanbaatar",
          "district": "Songinokhairkhan",
          "city": "West-6 (1/2km west of crossing 361)",
          "geographicalLocationCoordinates": "48.0361,106.5183",
          "additionalDocuments": [],
          "startDate": '$(epoch 2017-08-26)',
          "commissioningDate": '$(epoch 2017-08-26)'
        }
      ],
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "Bridge LLC"
            }
          ]
        },
        {
          "partiesInvolved": "Japan",
          "projectParticipants": [
            {
              "participant": "FARMDO CORPORATION"
            }
          ]
        }
      ],
      "technologies": "Crystalline silicon photovoltaic (PV) modules, certified for IEC 61215/61646/62108 design qualification and IEC 61730-1/61730-2 safety qualification, with electricity meter and pyranometer monitoring equipment installed at the project site.",
      "publicFundingOfProjectActivity": "Partially supported by the Ministry of the Environment, Japan (MOEJ) through the Financing Programme for JCM Model Projects.",
      "histroyOfProjectActivity": "Green-field solar PV plant developed to supply Ulaanbaatar'"'"'s Central Energy System.",
      "unbundling": "This project is not a debundled component of a larger project activity."
    },
    "applicationOfMethodology": {
      "titleAndReference": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "applicability": "The project newly installs a 12.7MW solar PV system, with PV modules certified for IEC 61215/61646/62108 design qualification and IEC 61730-1/61730-2 safety qualification, and electricity meter/pyranometer monitoring equipment installed at the project site, meeting all MN_AM003 eligibility criteria.",
      "descriptionOfBaselineScenario": "Continued grid electricity supply from Mongolia'"'"'s predominantly coal-fired Central Energy System.",
      "demonstrationOfAdditionality": "Green-field large-scale solar PV development in Mongolia, partially financed through Japan'"'"'s MOEJ JCM Model Projects programme.",
      "exAnteCalculationOfEmissionReduction": "Ex-ante emission reductions estimated at 157,133 tCO2e total over the 14-year crediting period (2017-2030), ramping from 1,016 tCO2e (2017 partial year) to 12,009 tCO2e/year (2018 onward).",
      "emissionReductionEstimation": "ERy equals REy (grid electricity displaced multiplied by the grid emission factor), as project emissions from solar PV generation are zero.",
      "monitoringPlan": "Continuous monitoring via electricity meter of net electricity generated by the solar PV system, with pyranometer monitoring of solar irradiance.",
      "dataAndParametersExAnte": {
        "parameter": "EFgrid",
        "unit": "tCO2/MWh",
        "description": "CO2 emission factor of Mongolia'"'"'s Central Energy System grid",
        "source": "Most recent grid emission factor published for Mongolia at the time of validation",
        "descriptionOfMeasurementMethods": "Obtained from the most recent grid emission factor calculation for the Central Energy System",
        "purpose": "Calculation of baseline (reference) emissions",
        "valueApplied": "0.9464",
        "comments": "Value fixed for the crediting period following validation."
      },
      "dataAndParametersMonitored": {
        "monitoringParameter": "EGy",
        "monitoringUnit": "MWh/year",
        "monitoringDescription": "Net electricity generated by the solar PV system and supplied to the grid in year y",
        "data_parameterDescription": "Net electricity generated by the solar PV system and supplied to the grid in year y",
        "monitoringSource": "Electricity meter at the project site",
        "monitoringMeasurementMethods": "Continuous measurement via electricity meter",
        "monitoringFrequency": "Continuous",
        "monitoringValueApplied": "Approximately 12,694 MWh/year (based on ex-ante estimate)",
        "monitoringEquipment": "Electricity meter and pyranometer",
        "monitoringQAProcedures": "Annual meter calibration per national metrology standards",
        "monitoringPurpose": "Calculation of baseline emission reductions",
        "monitoringCalculation": "Metered net electricity supplied to the grid multiplied by the grid emission factor",
        "monitoringComments": "No adjustments required outside standard calibration tolerances."
      },
      "samplingPlan": "Not applicable - all parameters are continuously monitored.",
      "otherElementsOfMonitoringPlan": "Monitoring responsibilities rest with Bridge LLC; data retained per national record-keeping requirements.",
      "methodologyDeviations": "No deviations from the applied methodology were required.",
      "explanationOfEmissionMethodologicalChoices": "MN_AM003 Version 2.0 was selected as it directly applies to grid-connected solar PV power generation systems in Mongolia.",
      "projectBoundary": {
        "baseline": [
          {
            "source": "Consumption of grid electricity from Mongolia'"'"'s Central Energy System",
            "isCO2Included": true,
            "co2Justification": "CO2 is the significant GHG emitted by displaced grid electricity generation.",
            "isCH4Included": false,
            "ch4Justification": "Not significant for this source category.",
            "isN2OIncluded": false,
            "n2oJustification": "Not significant for this source category.",
            "isOtherIncluded": false,
            "otherJustification": "No other GHGs are relevant."
          }
        ],
        "project": [
          {
            "source": "Generation of electricity from the solar PV system(s), which produces zero direct GHG emissions",
            "isCO2Included": false,
            "co2Justification": "Solar PV generation produces no direct CO2 emissions.",
            "isCH4Included": false,
            "ch4Justification": "Not applicable.",
            "isN2OIncluded": false,
            "n2oJustification": "Not applicable.",
            "isOtherIncluded": false,
            "otherJustification": "Not applicable."
          }
        ]
      },
      "netGHGEmissionReductions": {
        "description": "Estimated net GHG emission reductions for the project crediting period, per PDD Section C.3.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": {
              "year": 2017,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 1016,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 1016
          },
          {
            "vintage": {
              "year": 2018,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          },
          {
            "vintage": {
              "year": 2019,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          },
          {
            "vintage": {
              "year": 2020,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          },
          {
            "vintage": {
              "year": 2021,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          },
          {
            "vintage": {
              "year": 2022,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          },
          {
            "vintage": {
              "year": 2023,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          },
          {
            "vintage": {
              "year": 2024,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          },
          {
            "vintage": {
              "year": 2025,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          },
          {
            "vintage": {
              "year": 2026,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          },
          {
            "vintage": {
              "year": 2027,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          },
          {
            "vintage": {
              "year": 2028,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          },
          {
            "vintage": {
              "year": 2029,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          },
          {
            "vintage": {
              "year": 2030,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 12009,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 12009
          }
        ],
        "totalBaselineEmissionReductions": 157133,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 157133,
        "totalNumberOfCredingYears": 14,
        "avgBaselineEmissionReductions": 11224,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 11224
      }
    },
    "startDateCreditingPeriod": {
      "projectActivityStartDate": '$(epoch 2017-08-26)',
      "projectCreditingPeriodStartDate": '$(epoch 2017-08-26)',
      "projectCreditingPeriodEndDate": '$(epoch 2030-12-31)',
      "creditingPeriodStart": '$(epoch 2017-08-26)',
      "operationalLifetime": "20 years",
      "creditingPeriodType": "Fixed",
      "projectCreditingPeriodDuration": "14 years, 0 months and 0 days"
    },
    "environmentImpacts": {
      "analysis": "An Environmental Impact Assessment was conducted for the solar plant site in Songinokhairkhan district, in accordance with Mongolian environmental law.",
      "assessment": "The EIA identified no significant adverse impacts requiring mitigation beyond standard construction practices for utility-scale solar PV installation."
    },
    "localStakeholderConsultation": {
      "stakeholderConsultationProcess": "A local stakeholder consultation was held for the project ahead of the public comment period (09 Feb 2017 - 10 Mar 2017), covering the solar plant'"'"'s development and expected impact.",
      "summaryOfComments": "No negative comments were received from local stakeholders during the consultation and public comment period.",
      "considerationOfComments": "No further action was required as no objections were raised."
    },
    "approvalAndAuthorization": {
      "approvalAndAuthorization": "This project has received Letter of Approval consideration from the Mongolian DNA."
    },
    "appendix": {
      "organizationName": "Bridge LLC",
      "email": "contact@bridge.mn",
      "website": "https://bridge.mn",
      "telephone": "+97611000032",
      "contactPerson": "T. Erdene",
      "fax": "+976 1145 0033",
      "country": "MN",
      "address": "Ulaanbaatar, Mongolia",
      "annexures": "",
      "appendix2Comments": "Partially supported by the Ministry of the Environment, Japan (MOEJ) through the Financing Programme for JCM Model Projects.",
      "appendix2Documents": [],
      "appendix3Comments": "Methodology applicability details are documented in Section B of this PDD.",
      "appendix3Documents": [],
      "appendix4Comments": "Ex-ante calculation background is documented in Section C of this PDD.",
      "appendix4Documents": [],
      "appendix5Comments": "Monitoring plan background is documented in Section B of this PDD.",
      "appendix5Documents": [],
      "appendix6Comments": "No additional stakeholder comments beyond those summarized in Section E.",
      "appendix6Documents": [],
      "appendix7Comments": "No post-registration changes have been made to date.",
      "appendix7Documents": []
    }
  }
}')
log "PDD submitted (doc id=$MN003_PDD_ID)"
sleep 3
log "Approving PDD as IC, then DNA..."
verify_doc "$MN003_PDD_ID" "$MN003_IC_TOKEN" "IC_APPROVED" "Reviewed, looks good"
sleep 2
verify_doc "$MN003_PDD_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved"
sleep 3

log "Submitting validation report..."
MN003_VAL_ID=$(add_and_capture_via_txref "$MN003_IC_TOKEN" '{
  "projectRefId": "'"$MN003_PROJECT_REF_ID"'",
  "documentType": "VALIDATION",
  "data": {
    "basicInformation": {
      "titleOfTheProjectActivity": "Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb",
      "versionNumberValidationReport": 1,
      "versionNumberPDD": 1,
      "projectDeveloper": "Bridge LLC",
      "projectScale": "Large Scale",
      "appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "titleOfSpecificCase": "Not applicable - standalone project activity, not part of a Programme of Activities.",
      "completionDate": '$(epoch 2017-05-15)',
      "pddUploadedGlobalStakeholderConsultation": '$(epoch 2017-04-06)',
      "hostParty": "Mongolia",
      "mandatarySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "annualAverageGHGReduction": "approximately 11,224 tCO2e/year average (157,133 tCO2e total over the 14-year crediting period)",
      "unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry, not registered with the UNFCCC.",
      "creditingPeriod": "14 years",
      "creditingPeriodStart": '$(epoch 2017-08-26)',
      "creditingPeriodEnd": '$(epoch 2030-12-31)',
      "locationOfProjectActivity": "12.7MW Solar Power Plant, Ulaanbaatar suburb",
      "siteNo": "MN003-01",
      "province": "Ulaanbaatar",
      "district": "Songinokhairkhan",
      "city": "West-6 (1/2km west of crossing 361)",
      "geographicalLocationCoordinates": "48.0361,106.5183",
      "optionalImages": [],
      "locationsOfProjectActivity": [
        {
          "locationOfProjectActivity": "12.7MW Solar Power Plant, Ulaanbaatar suburb",
          "siteNo": "MN003-01",
          "province": "Ulaanbaatar",
          "district": "Songinokhairkhan",
          "city": "West-6 (1/2km west of crossing 361)",
          "geographicalLocationCoordinates": "48.0361,106.5183",
          "additionalDocuments": []
        }
      ],
      "extraLocations": []
    },
    "ghgProjectDescription": {
      "calculationOfBaselineEmissionFactor": "See PDD Section C.1 for baseline emission source calculation.",
      "gridEmissionFactorValue": "0.9464",
      "gridEmissionFactorUnit": "tCO2/MWh",
      "gridEmissionFactorSource": "Mongolia Central Energy System grid emission factor (2017)",
      "plantFactor": "N/A",
      "annualEmissionReductionCalculation": "ERy equals REy (grid electricity displaced multiplied by the grid emission factor), as project emissions from solar PV generation are zero.",
      "baselineEmissions": [
        {
          "location": "12.7MW Solar Power Plant, Ulaanbaatar suburb",
          "projectCapacity": "12700",
          "plantFactor": "N/A",
          "avgEnergyOutput": "12694",
          "gridEmissionFactor": "0.9464",
          "emissionReduction": "11224"
        }
      ],
      "projectemission": "Generation of electricity from the solar PV system(s), which produces zero direct GHG emissions",
      "leakageEmission": "Zero - no leakage under MN_AM003.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN003_MON_END * 1000))"',
          "baselineEmissionReductions": 11224,
          "projectEmissionReductions": 0,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 11224
        }
      ],
      "totalBaselineEmissionReductions": 157133,
      "totalProjectEmissionReductions": 0,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 157133,
      "totalNumberOfCreditingYears": 14,
      "avgBaselineEmissionReductions": 11224,
      "avgProjectEmissionReductions": 0,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 11224
    },
    "executiveSummary": {
      "summaryDescription": "Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb is a green-field grid-connected solar PV plant in Songinokhairkhan district, expected to reduce approximately 11,224 tCO2e annually."
    },
    "validationMethdology": {
      "validationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Tanaka",
          "firstName": "K.",
          "affliation": "Japan Management Association",
          "documentReview": true,
          "onsiteInspections": true,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "technicalReviewer",
          "typeOfResource": "IR",
          "lastName": "Sato",
          "firstName": "M.",
          "affliation": "Japan Management Association"
        }
      ]
    },
    "meansOfValidation": {
      "documentReview": "Desk review of the PDD and INF, followed by a site visit.",
      "siteInspectionDurationStart": '$(epoch 2017-05-15)',
      "siteInspectionDurationEnd": '$(epoch 2017-05-15)',
      "onSiteInspection": [
        {
          "activity": "Site walkdown and verification of installed 12.7MW solar PV plant",
          "siteLocation": "12.7MW Solar Power Plant, Ulaanbaatar suburb",
          "date": '$(epoch 2017-05-15)',
          "teamMember": "K. Tanaka"
        }
      ],
      "interviewees": [
        {
          "lastName": "Erdene",
          "firstName": "T.",
          "affliationName": "Bridge LLC",
          "date": '$(epoch 2017-05-15)',
          "subject ": "Project operations and monitoring arrangements",
          "teamMember": "K. Tanaka"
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
      "internalQualityControl": "Internal technical review was conducted prior to report finalization per Japan Management Association'"'"'s QMS procedures."
    },
    "validationOpinion": {
      "opinion": "Based on the validation performed, the project conforms to the requirements of the applied methodology MN_AM003 and is recommended for registration."
    },
    "appendix": {
      "appendix1Comments": "Competence of team members is summarized in the table below.",
      "appendix1Documents": [],
      "documentsReviewed": [
        {
          "author": "Bridge LLC",
          "title": "Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb - PDD",
          "referencesToDocument": "JCM PDD Form",
          "provider": "Project Developer"
        }
      ],
      "cl_id": "N/A",
      "cl_section": "N/A",
      "cl_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "cl_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "cl_documentationProvidedByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "cl_doeAssesment": "Not applicable - no finding of this type was raised.",
      "cl_date": '$(epoch 2017-05-15)',
      "cl_projectParticipantResponseDate": '$(epoch 2017-05-15)',
      "cl_doeAssesmentDate": '$(epoch 2017-05-15)',
      "car_id": "N/A",
      "car_section": "N/A",
      "car_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "car_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "car_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "car_doeAssesment": "Not applicable - no finding of this type was raised.",
      "car_date": '$(epoch 2017-05-15)',
      "car_projectParticipantResponseDate": '$(epoch 2017-05-15)',
      "car_doeAssesmentDate": '$(epoch 2017-05-15)',
      "far_id": "N/A",
      "far_section": "N/A",
      "far_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "far_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "far_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "far_doeAssesment": "Not applicable - no finding of this type was raised.",
      "far_date": '$(epoch 2017-05-15)',
      "far_projectParticipantResponseDate": '$(epoch 2017-05-15)',
      "far_doeAssesmentDate": '$(epoch 2017-05-15)'
    }
  }
}')
log "Validation report submitted (doc id=$MN003_VAL_ID)"
sleep 3
log "Approving validation report as DNA (authorises the project)..."
verify_doc "$MN003_VAL_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved for authorisation"
sleep 3

log "Submitting monitoring report (26 August 2017 - 31 May 2018, 8880 tCO2e)..."
MN003_MON_ID=$(add_and_capture_direct_id "$MN003_PD_TOKEN" '{
  "projectRefId": "'"$MN003_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2018-07-01)',
      "bi_duration": "26 August 2017 - 31 May 2018",
      "bi_projectDeveloper": "Bridge LLC",
      "bi_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "bi_achievedGHGReductions": "8880 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "1",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "approximately 11,224 tCO2e/year average (157,133 tCO2e total over the 14-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring of net electricity generated and supplied to the grid by the solar PV plant during the first monitoring period.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "Bridge LLC"
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2017-08-26)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2030-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "12.7MW Solar Power Plant, Ulaanbaatar suburb",
          "siteNo": "MN003-01",
          "province": "Ulaanbaatar",
          "district": "Songinokhairkhan",
          "city": "West-6 (1/2km west of crossing 361)",
          "geographicalLocationCoordinates": "48.0361,106.5183",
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
      "do_descriptionOfMonitoringSystem": "Net electricity generated by the solar PV system is continuously measured via an electricity meter at the project site, with pyranometer monitoring of solar irradiance."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "EGy - net electricity generated by the solar PV system",
      "dp_dataUnit": "MWh",
      "dp_description": "Net electricity generated by the solar PV system and supplied to the grid during the monitoring period.",
      "dp_sourceOfData": "Electricity meter at the project site",
      "dp_valueApplied": "Approximately 9,388 MWh (first monitoring period, derived from the 8,880 tCO2e reduction and grid emission factor)",
      "dp_choiceOfDataOrMeasurement": "Continuous metering via calibrated electricity meter",
      "dp_purposeOfData": "Calculation of baseline emission reductions",
      "dp_comments": "Grid emission factor (0.9464 tCO2/MWh) fixed at validation.",
      "dp_implementationOfSamplingPlan": "Not applicable - full metering, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions equal net electricity generated (EGy) multiplied by the grid emission factor (0.9464 tCO2/MWh) = 8,880 tCO2 for the first monitoring period (26 Aug 2017 - 31 May 2018).",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated as reference emissions minus project emissions for the monitoring period.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN003_MON_END * 1000))"',
            "baselineEmissionReductions": 8880,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 8880
          }
        ],
        "totalBaselineEmissionReductions": 8880,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 8880,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 8880,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 8880
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "approximately 11,224 tCO2e/year average (157,133 tCO2e total over the 14-year crediting period)",
      "actualValues": "8880 tCO2e (actual, first monitoring period, 26 August 2017 - 31 May 2018)",
      "ce_remarks": "This first monitoring period reflects generation from commissioning (26 Aug 2017) through 31 May 2018."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN003_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN003_MON_ID" "$MN003_IC_TOKEN" "IC_APPROVED" "Monitoring verified"
sleep 3

log "Submitting verification report (8880 tCO2e)..."
MN003_VER_ID=$(add_and_capture_direct_id "$MN003_IC_TOKEN" '{
  "projectRefId": "'"$MN003_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "26 August 2017 - 31 May 2018",
      "b_completionDate": '$(epoch 2018-10-01)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "Bridge LLC",
      "b_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "1",
      "b_creditingPeriod": "14 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "approximately 11,224 tCO2e/year average (157,133 tCO2e total over the 14-year crediting period)",
      "b_certfiedGHGReductions": 8880
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN003_MON_END * 1000))"',
          "baselineEmissionReductions": 8880,
          "projectEmissionReductions": 0,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 8880
        }
      ],
      "totalBaselineEmissionReductions": 8880,
      "totalProjectEmissionReductions": 0,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 8880,
      "avgBaselineEmissionReductions": 8880,
      "avgProjectEmissionReductions": 0,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 8880
    },
    "executiveSummary": {
      "e_executiveSummary": "Japan Management Association performed an independent verification of the monitoring report for the period 26 August 2017 - 31 May 2018, confirming net emission reductions of 8880 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Tanaka",
          "firstName": "K.",
          "affliation": "Japan Management Association",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Sato",
          "firstName": "M.",
          "affliation": "Japan Management Association"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Measurement error in monitored data",
          "riskLevel": "Low",
          "justification": "Monitoring equipment meets industrial standard accuracy and calibration requirements.",
          "response": "Cross-checked monitored data during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2017-05-15)',
      "siteInspectionDurationEnd": '$(epoch 2017-05-15)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of metering/measurement data (no additional site visit required beyond validation-stage inspection)",
          "siteLocation": "12.7MW Solar Power Plant, Ulaanbaatar suburb",
          "teamMember": "K. Tanaka",
          "activityPerformedDate": '$(epoch 2017-05-15)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Erdene",
          "firstName": "T.",
          "affliationName": "Bridge LLC",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "K. Tanaka",
          "date": '$(epoch 2017-05-15)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per Japan Management Association'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, Japan Management Association provides reasonable assurance that the emission reductions for Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "Japan Management Association hereby certifies 8880 tCO2e of emission reductions for the monitoring period 26 August 2017 - 31 May 2018."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "Bridge LLC",
        "title": "Monitoring Report - Monitoring Period 1",
        "referenceToTheDoc": "MN_AM003 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2018-10-01)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2018-10-01)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2018-10-01)'
  }
}')
log "Verification report submitted (doc id=$MN003_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 8880 credits)..."
verify_doc "$MN003_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits"
sleep 4

log ""
log "=== MN003 seed complete ==="
log "Project: refId=$MN003_PROJECT_REF_ID (Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb)"
log "Bridge LLC (PD, id=$MN003_PD_ID): admin t.erdene@bridge.mn / $DEMO_PASSWORD"
log "Japan Management Association (IC, id=$MN003_IC_ID): admin k.tanaka@jma.or.jp / $DEMO_PASSWORD"
log "Credit balance: Bridge LLC 8880 tCO2e"
log "=== MN004: 10MW Solar Power Project in Darkhan City ==="

log "Registering Solar Power International LLC (Project Developer)..."
MN004_PD_REG=$(register_org "n.bayarmaa@solarpower.mn" "N. Bayarmaa" "+97611000034" \
  "Solar Power International LLC" "5010016" "contact@solarpower.mn" "PD")
MN004_PD_ID=$(echo "$MN004_PD_REG" | jq -r .data.companyId)
[ -n "$MN004_PD_ID" ] && [ "$MN004_PD_ID" != "null" ] || die "MN004 PD registration failed: $MN004_PD_REG"
MN004_IC_ID="$MN005_IC_ID"
log "Approving MN004 organisations..."
for id in "$MN004_PD_ID"; do
  resp=$(api PUT "/organisation/approve?id=$id" "$ROOT_TOKEN" '{}')
  echo "$resp" | jq -e '.statusCode == 200' >/dev/null || die "Approve failed for company $id: $resp"
done
set_fixed_password "n.bayarmaa@solarpower.mn"
MN004_PD_TOKEN=$(login "n.bayarmaa@solarpower.mn" "$DEMO_PASSWORD")
[ -n "$MN004_PD_TOKEN" ] || die "MN004 PD login failed"
MN004_IC_TOKEN="$MN005_IC_TOKEN"

MN004_PROJECT_START=$(epoch "2017-01-01")
MN004_CREDITING_START=$(epoch "2017-01-01")
MN004_CREDITING_END=$(epoch "2030-12-31")
MN004_MON_START=$(epoch "2017-01-01")
MN004_MON_END=$(epoch "2017-07-31")

log "Submitting INF..."
MN004_INF_RESP=$(api POST "/documentManagement/add" "$MN004_PD_TOKEN" '{
  "documentType": "INF",
  "data": {
    "title": "10MW Solar Power Project in Darkhan City (INF)",
    "independentCertifiers": [
      '"$MN004_IC_ID"'
    ],
    "sectoralScope": "ENERGY_INDUSTRIES",
    "sector": "ENERGY",
    "startDate": '"$MN004_PROJECT_START"',
    "estimatedProjectCost": 12000000
  }
}')
echo "$MN004_INF_RESP" | jq -e '.statusCode == 200' >/dev/null || die "MN004 INF submission failed: $MN004_INF_RESP"
MN004_PROJECT_REF_ID=$(echo "$MN004_INF_RESP" | jq -r .data.refId)
MN004_INF_ID=$(echo "$MN004_INF_RESP" | jq -r .data.txRef | cut -d"#" -f2)
[ -n "$MN004_PROJECT_REF_ID" ] && [ "$MN004_PROJECT_REF_ID" != "null" ] || die "Could not capture MN004 project refId: $MN004_INF_RESP"
[ -n "$MN004_INF_ID" ] && [ "$MN004_INF_ID" != "null" ] || die "Could not capture MN004 INF doc id: $MN004_INF_RESP"
log "MN004 project created: refId=$MN004_PROJECT_REF_ID (INF doc id=$MN004_INF_ID)"
sleep 3
log "Approving INF as DNA..."
verify_doc "$MN004_INF_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved for JCM real-data seed (MN004)"
sleep 3

log "Submitting PDD..."
MN004_PDD_ID=$(add_and_capture_via_txref "$MN004_PD_TOKEN" '{
  "projectRefId": "'"$MN004_PROJECT_REF_ID"'",
  "documentType": "PDD",
  "data": {
    "projectDetails": {
      "projectTitle": "10MW Solar Power Project in Darkhan City",
      "versionNumber": 1,
      "appliedMethodologies": "MN_AM003: Grid connected solar PV power generation system",
      "estimatedAvgGHGEmissionReductionBasicInformation": "11,221 tCO2e/year (approximately 157,094 tCO2e total over the 14-year crediting period)",
      "projectProponent": "Solar Power International LLC",
      "completionDate": '$(epoch 2017-05-15)',
      "hostParty": "Mongolia",
      "sectoralScope": "ENERGY_INDUSTRIES"
    },
    "projectActivity": {
      "introduction": "A 10MW large-scale solar power plant in Darkhan City, developed by Solar Power International LLC (Mongolia) using crystalline silicon PV modules (Sharp ND-AF310) from Sharp Corporation of Japan, known for high durability exceeding JIS/IEC standards. Electricity produced is supplied to Mongolia'"'"'s Central Energy System, displacing fossil-fuel-based generation.",
      "locationsOfProjectActivity": [
        {
          "locationOfProjectActivity": "10MW Solar Power Plant, Darkhan City",
          "siteNo": "MN004-01",
          "province": "Darkhan-Uul",
          "district": "Darkhan",
          "city": "Darkhan City",
          "geographicalLocationCoordinates": "49.4020,105.9449",
          "additionalDocuments": [],
          "startDate": '$(epoch 2017-01-01)',
          "commissioningDate": '$(epoch 2017-01-01)'
        }
      ],
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "Solar Power International LLC"
            }
          ]
        },
        {
          "partiesInvolved": "Japan",
          "projectParticipants": [
            {
              "participant": "Sharp Corporation"
            }
          ]
        }
      ],
      "technologies": "Crystalline silicon photovoltaic (PV) modules (Sharp ND-AF310), certified for IEC 61215/61730-1/61730-2, with electricity meter and pyranometer monitoring equipment at the project site.",
      "publicFundingOfProjectActivity": "Partially supported by the Ministry of the Environment, Japan (MOEJ) through the Financing Programme for JCM Model Projects.",
      "histroyOfProjectActivity": "Green-field state-of-the-art large-scale solar power plant, with Sharp Corporation providing local operator training and know-how transfer throughout design, construction and operation.",
      "unbundling": "This project is not a debundled component of a larger project activity."
    },
    "applicationOfMethodology": {
      "titleAndReference": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "applicability": "The project newly installs a 10MW green-field solar PV system, with PV modules certified for IEC 61215/61730-1/61730-2, and electricity meter/pyranometer monitoring equipment installed at the project site, meeting all MN_AM003 eligibility criteria.",
      "descriptionOfBaselineScenario": "Continued grid electricity supply from Mongolia'"'"'s predominantly coal-fired Central Energy System.",
      "demonstrationOfAdditionality": "Green-field large-scale solar PV development in Darkhan City, partially financed through Japan'"'"'s MOEJ JCM Model Projects programme, with technology transfer from Sharp Corporation.",
      "exAnteCalculationOfEmissionReduction": "Ex-ante emission reductions estimated at approximately 157,094 tCO2e total over the 14-year crediting period (2017-2030), at 11,221 tCO2e/year.",
      "emissionReductionEstimation": "ERy equals REy (grid electricity displaced multiplied by the grid emission factor), as project emissions from solar PV generation are zero.",
      "monitoringPlan": "Continuous monitoring via electricity meter of net electricity generated by the solar PV system, with pyranometer monitoring of solar irradiance.",
      "dataAndParametersExAnte": {
        "parameter": "EFgrid",
        "unit": "tCO2/MWh",
        "description": "CO2 emission factor of Mongolia'"'"'s Central Energy System grid",
        "source": "Most recent grid emission factor published for Mongolia at the time of validation",
        "descriptionOfMeasurementMethods": "Obtained from the most recent grid emission factor calculation for the Central Energy System",
        "purpose": "Calculation of baseline (reference) emissions",
        "valueApplied": "0.9464",
        "comments": "Value fixed for the crediting period following validation."
      },
      "dataAndParametersMonitored": {
        "monitoringParameter": "EGy",
        "monitoringUnit": "MWh/year",
        "monitoringDescription": "Net electricity generated by the solar PV system and supplied to the grid in year y",
        "data_parameterDescription": "Net electricity generated by the solar PV system and supplied to the grid in year y",
        "monitoringSource": "Electricity meter at the project site",
        "monitoringMeasurementMethods": "Continuous measurement via electricity meter",
        "monitoringFrequency": "Continuous",
        "monitoringValueApplied": "Approximately 11,857 MWh/year (based on ex-ante estimate)",
        "monitoringEquipment": "Electricity meter and pyranometer",
        "monitoringQAProcedures": "Annual meter calibration per national metrology standards",
        "monitoringPurpose": "Calculation of baseline emission reductions",
        "monitoringCalculation": "Metered net electricity supplied to the grid multiplied by the grid emission factor",
        "monitoringComments": "No adjustments required outside standard calibration tolerances."
      },
      "samplingPlan": "Not applicable - all parameters are continuously monitored.",
      "otherElementsOfMonitoringPlan": "Monitoring responsibilities rest with Solar Power International LLC; data retained per national record-keeping requirements.",
      "methodologyDeviations": "No deviations from the applied methodology were required.",
      "explanationOfEmissionMethodologicalChoices": "MN_AM003 Version 2.0 was selected as it directly applies to grid-connected solar PV power generation systems in Mongolia.",
      "projectBoundary": {
        "baseline": [
          {
            "source": "Consumption of grid electricity from Mongolia'"'"'s Central Energy System",
            "isCO2Included": true,
            "co2Justification": "CO2 is the significant GHG emitted by displaced grid electricity generation.",
            "isCH4Included": false,
            "ch4Justification": "Not significant for this source category.",
            "isN2OIncluded": false,
            "n2oJustification": "Not significant for this source category.",
            "isOtherIncluded": false,
            "otherJustification": "No other GHGs are relevant."
          }
        ],
        "project": [
          {
            "source": "Generation of electricity from the solar PV system(s), which produces zero direct GHG emissions",
            "isCO2Included": false,
            "co2Justification": "Solar PV generation produces no direct CO2 emissions.",
            "isCH4Included": false,
            "ch4Justification": "Not applicable.",
            "isN2OIncluded": false,
            "n2oJustification": "Not applicable.",
            "isOtherIncluded": false,
            "otherJustification": "Not applicable."
          }
        ]
      },
      "netGHGEmissionReductions": {
        "description": "Estimated net GHG emission reductions for the project crediting period, per PDD Section C.3.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": {
              "year": 2017,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2018,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2019,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2020,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2021,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2022,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2023,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2024,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2025,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2026,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2027,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2028,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2029,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          },
          {
            "vintage": {
              "year": 2030,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 11221,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 11221
          }
        ],
        "totalBaselineEmissionReductions": 157094,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 157094,
        "totalNumberOfCredingYears": 14,
        "avgBaselineEmissionReductions": 11221,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 11221
      }
    },
    "startDateCreditingPeriod": {
      "projectActivityStartDate": '$(epoch 2017-01-01)',
      "projectCreditingPeriodStartDate": '$(epoch 2017-01-01)',
      "projectCreditingPeriodEndDate": '$(epoch 2030-12-31)',
      "creditingPeriodStart": '$(epoch 2017-01-01)',
      "operationalLifetime": "17 years",
      "creditingPeriodType": "Fixed",
      "projectCreditingPeriodDuration": "14 years, 0 months and 0 days"
    },
    "environmentImpacts": {
      "analysis": "An Environmental Impact Assessment was conducted for the Darkhan City solar plant site, in accordance with Mongolian environmental law (see Ref.EIA).",
      "assessment": "The EIA identified no significant adverse impacts requiring mitigation beyond standard construction practices for utility-scale solar PV installation."
    },
    "localStakeholderConsultation": {
      "stakeholderConsultationProcess": "A local stakeholder consultation was held for the project ahead of the public comment period (09 Feb 2017 - 10 Mar 2017), covering the solar plant'"'"'s development and expected impact.",
      "summaryOfComments": "No negative comments were received from local stakeholders during the consultation and public comment period.",
      "considerationOfComments": "No further action was required as no objections were raised."
    },
    "approvalAndAuthorization": {
      "approvalAndAuthorization": "This project has received Letter of Approval consideration from the Mongolian DNA."
    },
    "appendix": {
      "organizationName": "Solar Power International LLC",
      "email": "contact@solarpower.mn",
      "website": "https://solarpower.mn",
      "telephone": "+97611000034",
      "contactPerson": "N. Bayarmaa",
      "fax": "+976 1145 0033",
      "country": "MN",
      "address": "Ulaanbaatar, Mongolia",
      "annexures": "",
      "appendix2Comments": "Partially supported by the Ministry of the Environment, Japan (MOEJ) through the Financing Programme for JCM Model Projects.",
      "appendix2Documents": [],
      "appendix3Comments": "Methodology applicability details are documented in Section B of this PDD.",
      "appendix3Documents": [],
      "appendix4Comments": "Ex-ante calculation background is documented in Section C of this PDD.",
      "appendix4Documents": [],
      "appendix5Comments": "Monitoring plan background is documented in Section B of this PDD.",
      "appendix5Documents": [],
      "appendix6Comments": "No additional stakeholder comments beyond those summarized in Section E.",
      "appendix6Documents": [],
      "appendix7Comments": "No post-registration changes have been made to date.",
      "appendix7Documents": []
    }
  }
}')
log "PDD submitted (doc id=$MN004_PDD_ID)"
sleep 3
log "Approving PDD as IC, then DNA..."
verify_doc "$MN004_PDD_ID" "$MN004_IC_TOKEN" "IC_APPROVED" "Reviewed, looks good"
sleep 2
verify_doc "$MN004_PDD_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved"
sleep 3

log "Submitting validation report..."
MN004_VAL_ID=$(add_and_capture_via_txref "$MN004_IC_TOKEN" '{
  "projectRefId": "'"$MN004_PROJECT_REF_ID"'",
  "documentType": "VALIDATION",
  "data": {
    "basicInformation": {
      "titleOfTheProjectActivity": "10MW Solar Power Project in Darkhan City",
      "versionNumberValidationReport": 1,
      "versionNumberPDD": 1,
      "projectDeveloper": "Solar Power International LLC",
      "projectScale": "Large Scale",
      "appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "titleOfSpecificCase": "Not applicable - standalone project activity, not part of a Programme of Activities.",
      "completionDate": '$(epoch 2017-05-20)',
      "pddUploadedGlobalStakeholderConsultation": '$(epoch 2017-05-15)',
      "hostParty": "Mongolia",
      "mandatarySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "annualAverageGHGReduction": "11,221 tCO2e/year (approximately 157,094 tCO2e total over the 14-year crediting period)",
      "unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry, not registered with the UNFCCC.",
      "creditingPeriod": "14 years",
      "creditingPeriodStart": '$(epoch 2017-01-01)',
      "creditingPeriodEnd": '$(epoch 2030-12-31)',
      "locationOfProjectActivity": "10MW Solar Power Plant, Darkhan City",
      "siteNo": "MN004-01",
      "province": "Darkhan-Uul",
      "district": "Darkhan",
      "city": "Darkhan City",
      "geographicalLocationCoordinates": "49.4020,105.9449",
      "optionalImages": [],
      "locationsOfProjectActivity": [
        {
          "locationOfProjectActivity": "10MW Solar Power Plant, Darkhan City",
          "siteNo": "MN004-01",
          "province": "Darkhan-Uul",
          "district": "Darkhan",
          "city": "Darkhan City",
          "geographicalLocationCoordinates": "49.4020,105.9449",
          "additionalDocuments": []
        }
      ],
      "extraLocations": []
    },
    "ghgProjectDescription": {
      "calculationOfBaselineEmissionFactor": "See PDD Section C.1 for baseline emission source calculation.",
      "gridEmissionFactorValue": "0.9464",
      "gridEmissionFactorUnit": "tCO2/MWh",
      "gridEmissionFactorSource": "Mongolia Central Energy System grid emission factor (2017)",
      "plantFactor": "N/A",
      "annualEmissionReductionCalculation": "ERy equals REy (grid electricity displaced multiplied by the grid emission factor), as project emissions from solar PV generation are zero.",
      "baselineEmissions": [
        {
          "location": "10MW Solar Power Plant, Darkhan City",
          "projectCapacity": "10000",
          "plantFactor": "N/A",
          "avgEnergyOutput": "11857",
          "gridEmissionFactor": "0.9464",
          "emissionReduction": "11221"
        }
      ],
      "projectemission": "Generation of electricity from the solar PV system(s), which produces zero direct GHG emissions",
      "leakageEmission": "Zero - no leakage under MN_AM003.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN004_MON_END * 1000))"',
          "baselineEmissionReductions": 11221,
          "projectEmissionReductions": 0,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 11221
        }
      ],
      "totalBaselineEmissionReductions": 157094,
      "totalProjectEmissionReductions": 0,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 157094,
      "totalNumberOfCreditingYears": 14,
      "avgBaselineEmissionReductions": 11221,
      "avgProjectEmissionReductions": 0,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 11221
    },
    "executiveSummary": {
      "summaryDescription": "10MW Solar Power Project in Darkhan City is a green-field solar PV plant using Sharp Corporation PV modules, expected to reduce approximately 11,221 tCO2e annually."
    },
    "validationMethdology": {
      "validationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Chiba",
          "firstName": "Michiaki",
          "affliation": "Lloyd'"'"'s Register Quality Assurance Limited",
          "documentReview": true,
          "onsiteInspections": true,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "technicalReviewer",
          "typeOfResource": "IR",
          "lastName": "Niu",
          "firstName": "Stewart",
          "affliation": "Lloyd'"'"'s Register Quality Assurance Limited"
        }
      ]
    },
    "meansOfValidation": {
      "documentReview": "Desk review of the PDD and INF, followed by a site visit.",
      "siteInspectionDurationStart": '$(epoch 2017-05-20)',
      "siteInspectionDurationEnd": '$(epoch 2017-05-20)',
      "onSiteInspection": [
        {
          "activity": "Site walkdown and verification of installed 10MW solar PV plant",
          "siteLocation": "10MW Solar Power Plant, Darkhan City",
          "date": '$(epoch 2017-05-20)',
          "teamMember": "Michiaki Chiba"
        }
      ],
      "interviewees": [
        {
          "lastName": "Bayarmaa",
          "firstName": "N.",
          "affliationName": "Solar Power International LLC",
          "date": '$(epoch 2017-05-20)',
          "subject ": "Project operations and monitoring arrangements",
          "teamMember": "Michiaki Chiba"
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
      "internalQualityControl": "Internal technical review was conducted prior to report finalization per Lloyd'"'"'s Register Quality Assurance Limited'"'"'s QMS procedures."
    },
    "validationOpinion": {
      "opinion": "Based on the validation performed, the project conforms to the requirements of the applied methodology MN_AM003 and is recommended for registration."
    },
    "appendix": {
      "appendix1Comments": "Competence of team members is summarized in the table below.",
      "appendix1Documents": [],
      "documentsReviewed": [
        {
          "author": "Solar Power International LLC",
          "title": "10MW Solar Power Project in Darkhan City - PDD",
          "referencesToDocument": "JCM PDD Form",
          "provider": "Project Developer"
        }
      ],
      "cl_id": "N/A",
      "cl_section": "N/A",
      "cl_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "cl_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "cl_documentationProvidedByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "cl_doeAssesment": "Not applicable - no finding of this type was raised.",
      "cl_date": '$(epoch 2017-05-20)',
      "cl_projectParticipantResponseDate": '$(epoch 2017-05-20)',
      "cl_doeAssesmentDate": '$(epoch 2017-05-20)',
      "car_id": "N/A",
      "car_section": "N/A",
      "car_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "car_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "car_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "car_doeAssesment": "Not applicable - no finding of this type was raised.",
      "car_date": '$(epoch 2017-05-20)',
      "car_projectParticipantResponseDate": '$(epoch 2017-05-20)',
      "car_doeAssesmentDate": '$(epoch 2017-05-20)',
      "far_id": "N/A",
      "far_section": "N/A",
      "far_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "far_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "far_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "far_doeAssesment": "Not applicable - no finding of this type was raised.",
      "far_date": '$(epoch 2017-05-20)',
      "far_projectParticipantResponseDate": '$(epoch 2017-05-20)',
      "far_doeAssesmentDate": '$(epoch 2017-05-20)'
    }
  }
}')
log "Validation report submitted (doc id=$MN004_VAL_ID)"
sleep 3
log "Approving validation report as DNA (authorises the project)..."
verify_doc "$MN004_VAL_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved for authorisation"
sleep 3

log "Submitting monitoring report (1 January 2017 - 31 July 2017, 8947 tCO2e)..."
MN004_MON_ID=$(add_and_capture_direct_id "$MN004_PD_TOKEN" '{
  "projectRefId": "'"$MN004_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "10MW Solar Power Project in Darkhan City",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2017-09-01)',
      "bi_duration": "1 January 2017 - 31 July 2017",
      "bi_projectDeveloper": "Solar Power International LLC",
      "bi_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "bi_achievedGHGReductions": "8947 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "1",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "11,221 tCO2e/year (approximately 157,094 tCO2e total over the 14-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring of net electricity generated and supplied to the grid by the solar PV plant during the first monitoring period.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "Solar Power International LLC"
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2017-01-01)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2030-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "10MW Solar Power Plant, Darkhan City",
          "siteNo": "MN004-01",
          "province": "Darkhan-Uul",
          "district": "Darkhan",
          "city": "Darkhan City",
          "geographicalLocationCoordinates": "49.4020,105.9449",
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
      "do_descriptionOfMonitoringSystem": "Net electricity generated by the solar PV system is continuously measured via an electricity meter at the project site, with pyranometer monitoring of solar irradiance."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "EGy - net electricity generated by the solar PV system",
      "dp_dataUnit": "MWh",
      "dp_description": "Net electricity generated by the solar PV system and supplied to the grid during the monitoring period.",
      "dp_sourceOfData": "Electricity meter at the project site",
      "dp_valueApplied": "Approximately 9,455 MWh (first monitoring period, derived from the 8,947 tCO2e reduction and grid emission factor)",
      "dp_choiceOfDataOrMeasurement": "Continuous metering via calibrated electricity meter",
      "dp_purposeOfData": "Calculation of baseline emission reductions",
      "dp_comments": "Grid emission factor (0.9464 tCO2/MWh) fixed at validation.",
      "dp_implementationOfSamplingPlan": "Not applicable - full metering, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions equal net electricity generated (EGy) multiplied by the grid emission factor (0.9464 tCO2/MWh) = 8,947 tCO2 for the first monitoring period (1 Jan 2017 - 31 Jul 2017).",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated as reference emissions minus project emissions for the monitoring period.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN004_MON_END * 1000))"',
            "baselineEmissionReductions": 8947,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 8947
          }
        ],
        "totalBaselineEmissionReductions": 8947,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 8947,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 8947,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 8947
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "11,221 tCO2e/year (approximately 157,094 tCO2e total over the 14-year crediting period)",
      "actualValues": "8947 tCO2e (actual, first monitoring period, 1 January 2017 - 31 July 2017)",
      "ce_remarks": "This first monitoring period covers the commissioning period of the plant, from project start through 31 July 2017."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN004_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN004_MON_ID" "$MN004_IC_TOKEN" "IC_APPROVED" "Monitoring verified"
sleep 3

log "Submitting verification report (8947 tCO2e)..."
MN004_VER_ID=$(add_and_capture_direct_id "$MN004_IC_TOKEN" '{
  "projectRefId": "'"$MN004_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "10MW Solar Power Project in Darkhan City",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "1 January 2017 - 31 July 2017",
      "b_completionDate": '$(epoch 2017-10-15)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "Solar Power International LLC",
      "b_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "1",
      "b_creditingPeriod": "14 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "11,221 tCO2e/year (approximately 157,094 tCO2e total over the 14-year crediting period)",
      "b_certfiedGHGReductions": 8947
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN004_MON_END * 1000))"',
          "baselineEmissionReductions": 8947,
          "projectEmissionReductions": 0,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 8947
        }
      ],
      "totalBaselineEmissionReductions": 8947,
      "totalProjectEmissionReductions": 0,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 8947,
      "avgBaselineEmissionReductions": 8947,
      "avgProjectEmissionReductions": 0,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 8947
    },
    "executiveSummary": {
      "e_executiveSummary": "Lloyd'"'"'s Register Quality Assurance Limited performed an independent verification of the monitoring report for the period 1 January 2017 - 31 July 2017, confirming net emission reductions of 8947 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Chiba",
          "firstName": "Michiaki",
          "affliation": "Lloyd'"'"'s Register Quality Assurance Limited",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Niu",
          "firstName": "Stewart",
          "affliation": "Lloyd'"'"'s Register Quality Assurance Limited"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Measurement error in monitored data",
          "riskLevel": "Low",
          "justification": "Monitoring equipment meets industrial standard accuracy and calibration requirements.",
          "response": "Cross-checked monitored data during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2017-05-20)',
      "siteInspectionDurationEnd": '$(epoch 2017-05-20)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of metering/measurement data (no additional site visit required beyond validation-stage inspection)",
          "siteLocation": "10MW Solar Power Plant, Darkhan City",
          "teamMember": "Michiaki Chiba",
          "activityPerformedDate": '$(epoch 2017-05-20)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Bayarmaa",
          "firstName": "N.",
          "affliationName": "Solar Power International LLC",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "Michiaki Chiba",
          "date": '$(epoch 2017-05-20)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per Lloyd'"'"'s Register Quality Assurance Limited'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, Lloyd'"'"'s Register Quality Assurance Limited provides reasonable assurance that the emission reductions for 10MW Solar Power Project in Darkhan City are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "Lloyd'"'"'s Register Quality Assurance Limited hereby certifies 8947 tCO2e of emission reductions for the monitoring period 1 January 2017 - 31 July 2017."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "Solar Power International LLC",
        "title": "Monitoring Report - Monitoring Period 1",
        "referenceToTheDoc": "MN_AM003 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2017-10-15)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2017-10-15)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2017-10-15)'
  }
}')
log "Verification report submitted (doc id=$MN004_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 8947 credits)..."
verify_doc "$MN004_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits"
sleep 4

log ""
log "=== MN004 seed complete ==="
log "Project: refId=$MN004_PROJECT_REF_ID (10MW Solar Power Project in Darkhan City)"
log "Solar Power International LLC (PD, id=$MN004_PD_ID): admin n.bayarmaa@solarpower.mn / $DEMO_PASSWORD"
log "Credit balance: Solar Power International LLC 8947 tCO2e"
log "=== MN006: Introduction of 15MW Solar Power System near New Airport ==="

log "Registering Tenuun Gerel Construction LLC (Project Developer)..."
MN006_PD_REG=$(register_org "o.munkhbat@tenuungerel.mn" "O. Munkhbat" "+97611000035" \
  "Tenuun Gerel Construction LLC" "5010017" "contact@tenuungerel.mn" "PD")
MN006_PD_ID=$(echo "$MN006_PD_REG" | jq -r .data.companyId)
[ -n "$MN006_PD_ID" ] && [ "$MN006_PD_ID" != "null" ] || die "MN006 PD registration failed: $MN006_PD_REG"
MN006_IC_ID="$MN003_IC_ID"
log "Approving MN006 organisations..."
for id in "$MN006_PD_ID"; do
  resp=$(api PUT "/organisation/approve?id=$id" "$ROOT_TOKEN" '{}')
  echo "$resp" | jq -e '.statusCode == 200' >/dev/null || die "Approve failed for company $id: $resp"
done
set_fixed_password "o.munkhbat@tenuungerel.mn"
MN006_PD_TOKEN=$(login "o.munkhbat@tenuungerel.mn" "$DEMO_PASSWORD")
[ -n "$MN006_PD_TOKEN" ] || die "MN006 PD login failed"
MN006_IC_TOKEN="$MN003_IC_TOKEN"

MN006_PROJECT_START=$(epoch "2019-07-06")
MN006_CREDITING_START=$(epoch "2019-07-06")
MN006_CREDITING_END=$(epoch "2030-12-31")
MN006_MON_START=$(epoch "2019-07-06")
MN006_MON_END=$(epoch "2020-12-31")

log "Submitting INF..."
MN006_INF_RESP=$(api POST "/documentManagement/add" "$MN006_PD_TOKEN" '{
  "documentType": "INF",
  "data": {
    "title": "Introduction of 15MW Solar Power System near New Airport (INF)",
    "independentCertifiers": [
      '"$MN006_IC_ID"'
    ],
    "sectoralScope": "ENERGY_INDUSTRIES",
    "sector": "ENERGY",
    "startDate": '"$MN006_PROJECT_START"',
    "estimatedProjectCost": 18000000
  }
}')
echo "$MN006_INF_RESP" | jq -e '.statusCode == 200' >/dev/null || die "MN006 INF submission failed: $MN006_INF_RESP"
MN006_PROJECT_REF_ID=$(echo "$MN006_INF_RESP" | jq -r .data.refId)
MN006_INF_ID=$(echo "$MN006_INF_RESP" | jq -r .data.txRef | cut -d"#" -f2)
[ -n "$MN006_PROJECT_REF_ID" ] && [ "$MN006_PROJECT_REF_ID" != "null" ] || die "Could not capture MN006 project refId: $MN006_INF_RESP"
[ -n "$MN006_INF_ID" ] && [ "$MN006_INF_ID" != "null" ] || die "Could not capture MN006 INF doc id: $MN006_INF_RESP"
log "MN006 project created: refId=$MN006_PROJECT_REF_ID (INF doc id=$MN006_INF_ID)"
sleep 3
log "Approving INF as DNA..."
verify_doc "$MN006_INF_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved for JCM real-data seed (MN006)"
sleep 3

log "Submitting PDD..."
MN006_PDD_ID=$(add_and_capture_via_txref "$MN006_PD_TOKEN" '{
  "projectRefId": "'"$MN006_PROJECT_REF_ID"'",
  "documentType": "PDD",
  "data": {
    "projectDetails": {
      "projectTitle": "Introduction of 15MW Solar Power System near New Airport",
      "versionNumber": 1,
      "appliedMethodologies": "MN_AM003: Grid connected solar PV power generation system",
      "estimatedAvgGHGEmissionReductionBasicInformation": "approximately 17,578 tCO2e/year average (210,933 tCO2e total over the 12-year crediting period)",
      "projectProponent": "Tenuun Gerel Construction LLC",
      "completionDate": '$(epoch 2019-05-01)',
      "hostParty": "Mongolia",
      "sectoralScope": "ENERGY_INDUSTRIES"
    },
    "projectActivity": {
      "introduction": "A 15MW large-scale solar power plant in Khushigiin Khundii, near the New Ulaanbaatar International Airport, developed by Tenuun Gerel Construction LLC (Mongolia) using crystalline silicon PV modules (Sharp ND-AF320) from Sharp Energy Solutions Corporation of Japan. Electricity produced is supplied to Mongolia'"'"'s Central Energy System, displacing fossil-fuel-based generation.",
      "locationsOfProjectActivity": [
        {
          "locationOfProjectActivity": "15MW Solar Power System, Khushigiin Khundii near New Ulaanbaatar International Airport",
          "siteNo": "MN006-01",
          "province": "Tuv",
          "district": "Sergelen",
          "city": "Khushigiin Khundii, 4th bag",
          "geographicalLocationCoordinates": "47.6211,106.7233",
          "additionalDocuments": [],
          "startDate": '$(epoch 2019-07-06)',
          "commissioningDate": '$(epoch 2019-07-06)'
        }
      ],
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "Tenuun Gerel Construction LLC"
            }
          ]
        },
        {
          "partiesInvolved": "Japan",
          "projectParticipants": [
            {
              "participant": "Sharp Energy Solutions Corporation"
            }
          ]
        }
      ],
      "technologies": "Crystalline silicon photovoltaic (PV) modules (Sharp ND-AF320), certified for IEC 61215/61730-1/61730-2, with electricity meter and pyranometer monitoring equipment at the project site.",
      "publicFundingOfProjectActivity": "Partially supported by the Ministry of the Environment, Japan (MOEJ) through the Financing Programme for JCM Model Projects.",
      "histroyOfProjectActivity": "Green-field solar power plant developed near the New Ulaanbaatar International Airport, with Sharp Corporation providing local operator training and know-how transfer.",
      "unbundling": "This project is not a debundled component of a larger project activity."
    },
    "applicationOfMethodology": {
      "titleAndReference": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "applicability": "The project newly installs a 15MW green-field solar PV system, with PV modules certified for IEC 61215/61730-1/61730-2, and electricity meter/pyranometer monitoring equipment installed at the project site, meeting all MN_AM003 eligibility criteria.",
      "descriptionOfBaselineScenario": "Continued grid electricity supply from Mongolia'"'"'s predominantly coal-fired Central Energy System.",
      "demonstrationOfAdditionality": "Green-field large-scale solar PV development near the New Ulaanbaatar International Airport, partially financed through Japan'"'"'s MOEJ JCM Model Projects programme.",
      "exAnteCalculationOfEmissionReduction": "Ex-ante emission reductions estimated at 210,933 tCO2e total over the 12-year crediting period (2019-2030), ramping from 8,115 tCO2e (2019 partial year) to 18,438.5 tCO2e/year from 2020 onward.",
      "emissionReductionEstimation": "ERy equals REy (grid electricity displaced multiplied by the grid emission factor), as project emissions from solar PV generation are zero.",
      "monitoringPlan": "Continuous monitoring via electricity meter of net electricity generated by the solar PV system, with pyranometer monitoring of solar irradiance.",
      "dataAndParametersExAnte": {
        "parameter": "EFgrid",
        "unit": "tCO2/MWh",
        "description": "CO2 emission factor of Mongolia'"'"'s Central Energy System grid",
        "source": "Most recent grid emission factor published for Mongolia at the time of validation",
        "descriptionOfMeasurementMethods": "Obtained from the most recent grid emission factor calculation for the Central Energy System",
        "purpose": "Calculation of baseline (reference) emissions",
        "valueApplied": "0.9464",
        "comments": "Value fixed for the crediting period following validation."
      },
      "dataAndParametersMonitored": {
        "monitoringParameter": "EGy",
        "monitoringUnit": "MWh/year",
        "monitoringDescription": "Net electricity generated by the solar PV system and supplied to the grid in year y",
        "data_parameterDescription": "Net electricity generated by the solar PV system and supplied to the grid in year y",
        "monitoringSource": "Electricity meter at the project site",
        "monitoringMeasurementMethods": "Continuous measurement via electricity meter",
        "monitoringFrequency": "Continuous",
        "monitoringValueApplied": "Approximately 19,485 MWh/year (based on ex-ante estimate)",
        "monitoringEquipment": "Electricity meter and pyranometer",
        "monitoringQAProcedures": "Annual meter calibration per national metrology standards",
        "monitoringPurpose": "Calculation of baseline emission reductions",
        "monitoringCalculation": "Metered net electricity supplied to the grid multiplied by the grid emission factor",
        "monitoringComments": "No adjustments required outside standard calibration tolerances."
      },
      "samplingPlan": "Not applicable - all parameters are continuously monitored.",
      "otherElementsOfMonitoringPlan": "Monitoring responsibilities rest with Tenuun Gerel Construction LLC; data retained per national record-keeping requirements.",
      "methodologyDeviations": "No deviations from the applied methodology were required.",
      "explanationOfEmissionMethodologicalChoices": "MN_AM003 Version 2.0 was selected as it directly applies to grid-connected solar PV power generation systems in Mongolia.",
      "projectBoundary": {
        "baseline": [
          {
            "source": "Consumption of grid electricity from Mongolia'"'"'s Central Energy System",
            "isCO2Included": true,
            "co2Justification": "CO2 is the significant GHG emitted by displaced grid electricity generation.",
            "isCH4Included": false,
            "ch4Justification": "Not significant for this source category.",
            "isN2OIncluded": false,
            "n2oJustification": "Not significant for this source category.",
            "isOtherIncluded": false,
            "otherJustification": "No other GHGs are relevant."
          }
        ],
        "project": [
          {
            "source": "Generation of electricity from the solar PV system(s), which produces zero direct GHG emissions",
            "isCO2Included": false,
            "co2Justification": "Solar PV generation produces no direct CO2 emissions.",
            "isCH4Included": false,
            "ch4Justification": "Not applicable.",
            "isN2OIncluded": false,
            "n2oJustification": "Not applicable.",
            "isOtherIncluded": false,
            "otherJustification": "Not applicable."
          }
        ]
      },
      "netGHGEmissionReductions": {
        "description": "Estimated net GHG emission reductions for the project crediting period, per PDD Section C.3.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": {
              "year": 2019,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 8115,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 8115
          },
          {
            "vintage": {
              "year": 2020,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 18439,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 18439
          },
          {
            "vintage": {
              "year": 2021,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 18439,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 18439
          },
          {
            "vintage": {
              "year": 2022,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 18439,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 18439
          },
          {
            "vintage": {
              "year": 2023,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 18439,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 18439
          },
          {
            "vintage": {
              "year": 2024,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 18439,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 18439
          },
          {
            "vintage": {
              "year": 2025,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 18439,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 18439
          },
          {
            "vintage": {
              "year": 2026,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 18439,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 18439
          },
          {
            "vintage": {
              "year": 2027,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 18439,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 18439
          },
          {
            "vintage": {
              "year": 2028,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 18439,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 18439
          },
          {
            "vintage": {
              "year": 2029,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 18439,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 18439
          },
          {
            "vintage": {
              "year": 2030,
              "month": 1,
              "day": 1
            },
            "baselineEmissionReductions": 18439,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 18439
          }
        ],
        "totalBaselineEmissionReductions": 210933,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 210933,
        "totalNumberOfCredingYears": 12,
        "avgBaselineEmissionReductions": 17578,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 17578
      }
    },
    "startDateCreditingPeriod": {
      "projectActivityStartDate": '$(epoch 2019-07-06)',
      "projectCreditingPeriodStartDate": '$(epoch 2019-07-06)',
      "projectCreditingPeriodEndDate": '$(epoch 2030-12-31)',
      "creditingPeriodStart": '$(epoch 2019-07-06)',
      "operationalLifetime": "17 years",
      "creditingPeriodType": "Fixed",
      "projectCreditingPeriodDuration": "12 years, 0 months and 0 days"
    },
    "environmentImpacts": {
      "analysis": "An Environmental Impact Assessment was conducted for the Khushigiin Khundii solar plant site, in accordance with Mongolian environmental law (see JCM_MN006_EIA).",
      "assessment": "The EIA identified no significant adverse impacts requiring mitigation beyond standard construction practices for utility-scale solar PV installation."
    },
    "localStakeholderConsultation": {
      "stakeholderConsultationProcess": "A local stakeholder consultation was held for the project ahead of its public comment period, covering the solar plant'"'"'s development near the New Ulaanbaatar International Airport and expected impact.",
      "summaryOfComments": "No negative comments were received from local stakeholders during the consultation and public comment period.",
      "considerationOfComments": "No further action was required as no objections were raised."
    },
    "approvalAndAuthorization": {
      "approvalAndAuthorization": "This project has received Letter of Approval consideration from the Mongolian DNA."
    },
    "appendix": {
      "organizationName": "Tenuun Gerel Construction LLC",
      "email": "contact@tenuungerel.mn",
      "website": "https://tenuungerel.mn",
      "telephone": "+97611000035",
      "contactPerson": "O. Munkhbat",
      "fax": "+976 1145 0033",
      "country": "MN",
      "address": "Ulaanbaatar, Mongolia",
      "annexures": "",
      "appendix2Comments": "Partially supported by the Ministry of the Environment, Japan (MOEJ) through the Financing Programme for JCM Model Projects.",
      "appendix2Documents": [],
      "appendix3Comments": "Methodology applicability details are documented in Section B of this PDD.",
      "appendix3Documents": [],
      "appendix4Comments": "Ex-ante calculation background is documented in Section C of this PDD.",
      "appendix4Documents": [],
      "appendix5Comments": "Monitoring plan background is documented in Section B of this PDD.",
      "appendix5Documents": [],
      "appendix6Comments": "No additional stakeholder comments beyond those summarized in Section E.",
      "appendix6Documents": [],
      "appendix7Comments": "No post-registration changes have been made to date.",
      "appendix7Documents": []
    }
  }
}')
log "PDD submitted (doc id=$MN006_PDD_ID)"
sleep 3
log "Approving PDD as IC, then DNA..."
verify_doc "$MN006_PDD_ID" "$MN006_IC_TOKEN" "IC_APPROVED" "Reviewed, looks good"
sleep 2
verify_doc "$MN006_PDD_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved"
sleep 3

log "Submitting validation report..."
MN006_VAL_ID=$(add_and_capture_via_txref "$MN006_IC_TOKEN" '{
  "projectRefId": "'"$MN006_PROJECT_REF_ID"'",
  "documentType": "VALIDATION",
  "data": {
    "basicInformation": {
      "titleOfTheProjectActivity": "Introduction of 15MW Solar Power System near New Airport",
      "versionNumberValidationReport": 1,
      "versionNumberPDD": 1,
      "projectDeveloper": "Tenuun Gerel Construction LLC",
      "projectScale": "Large Scale",
      "appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "titleOfSpecificCase": "Not applicable - standalone project activity, not part of a Programme of Activities.",
      "completionDate": '$(epoch 2019-06-01)',
      "pddUploadedGlobalStakeholderConsultation": '$(epoch 2019-05-01)',
      "hostParty": "Mongolia",
      "mandatarySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "annualAverageGHGReduction": "approximately 17,578 tCO2e/year average (210,933 tCO2e total over the 12-year crediting period)",
      "unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry, not registered with the UNFCCC.",
      "creditingPeriod": "12 years",
      "creditingPeriodStart": '$(epoch 2019-07-06)',
      "creditingPeriodEnd": '$(epoch 2030-12-31)',
      "locationOfProjectActivity": "15MW Solar Power System, Khushigiin Khundii near New Ulaanbaatar International Airport",
      "siteNo": "MN006-01",
      "province": "Tuv",
      "district": "Sergelen",
      "city": "Khushigiin Khundii, 4th bag",
      "geographicalLocationCoordinates": "47.6211,106.7233",
      "optionalImages": [],
      "locationsOfProjectActivity": [
        {
          "locationOfProjectActivity": "15MW Solar Power System, Khushigiin Khundii near New Ulaanbaatar International Airport",
          "siteNo": "MN006-01",
          "province": "Tuv",
          "district": "Sergelen",
          "city": "Khushigiin Khundii, 4th bag",
          "geographicalLocationCoordinates": "47.6211,106.7233",
          "additionalDocuments": []
        }
      ],
      "extraLocations": []
    },
    "ghgProjectDescription": {
      "calculationOfBaselineEmissionFactor": "See PDD Section C.1 for baseline emission source calculation.",
      "gridEmissionFactorValue": "0.9464",
      "gridEmissionFactorUnit": "tCO2/MWh",
      "gridEmissionFactorSource": "Mongolia Central Energy System grid emission factor (2019)",
      "plantFactor": "N/A",
      "annualEmissionReductionCalculation": "ERy equals REy (grid electricity displaced multiplied by the grid emission factor), as project emissions from solar PV generation are zero.",
      "baselineEmissions": [
        {
          "location": "15MW Solar Power System, Khushigiin Khundii near New Ulaanbaatar International Airport",
          "projectCapacity": "15000",
          "plantFactor": "N/A",
          "avgEnergyOutput": "19485",
          "gridEmissionFactor": "0.9464",
          "emissionReduction": "17578"
        }
      ],
      "projectemission": "Generation of electricity from the solar PV system(s), which produces zero direct GHG emissions",
      "leakageEmission": "Zero - no leakage under MN_AM003.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN006_MON_END * 1000))"',
          "baselineEmissionReductions": 17578,
          "projectEmissionReductions": 0,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 17578
        }
      ],
      "totalBaselineEmissionReductions": 210933,
      "totalProjectEmissionReductions": 0,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 210933,
      "totalNumberOfCreditingYears": 12,
      "avgBaselineEmissionReductions": 17578,
      "avgProjectEmissionReductions": 0,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 17578
    },
    "executiveSummary": {
      "summaryDescription": "Introduction of 15MW Solar Power System near New Airport is a green-field solar PV plant using Sharp Energy Solutions Corporation PV modules, expected to reduce approximately 17,578 tCO2e annually."
    },
    "validationMethdology": {
      "validationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Tanaka",
          "firstName": "K.",
          "affliation": "Japan Management Association",
          "documentReview": true,
          "onsiteInspections": true,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "technicalReviewer",
          "typeOfResource": "IR",
          "lastName": "Sato",
          "firstName": "M.",
          "affliation": "Japan Management Association"
        }
      ]
    },
    "meansOfValidation": {
      "documentReview": "Desk review of the PDD and INF, followed by a site visit.",
      "siteInspectionDurationStart": '$(epoch 2019-06-01)',
      "siteInspectionDurationEnd": '$(epoch 2019-06-01)',
      "onSiteInspection": [
        {
          "activity": "Site walkdown and verification of installed 15MW solar PV plant",
          "siteLocation": "15MW Solar Power System, Khushigiin Khundii near New Ulaanbaatar International Airport",
          "date": '$(epoch 2019-06-01)',
          "teamMember": "K. Tanaka"
        }
      ],
      "interviewees": [
        {
          "lastName": "Munkhbat",
          "firstName": "O.",
          "affliationName": "Tenuun Gerel Construction LLC",
          "date": '$(epoch 2019-06-01)',
          "subject ": "Project operations and monitoring arrangements",
          "teamMember": "K. Tanaka"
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
      "internalQualityControl": "Internal technical review was conducted prior to report finalization per Japan Management Association'"'"'s QMS procedures."
    },
    "validationOpinion": {
      "opinion": "Based on the validation performed, the project conforms to the requirements of the applied methodology MN_AM003 and is recommended for registration."
    },
    "appendix": {
      "appendix1Comments": "Competence of team members is summarized in the table below.",
      "appendix1Documents": [],
      "documentsReviewed": [
        {
          "author": "Tenuun Gerel Construction LLC",
          "title": "Introduction of 15MW Solar Power System near New Airport - PDD",
          "referencesToDocument": "JCM PDD Form",
          "provider": "Project Developer"
        }
      ],
      "cl_id": "N/A",
      "cl_section": "N/A",
      "cl_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "cl_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "cl_documentationProvidedByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "cl_doeAssesment": "Not applicable - no finding of this type was raised.",
      "cl_date": '$(epoch 2019-06-01)',
      "cl_projectParticipantResponseDate": '$(epoch 2019-06-01)',
      "cl_doeAssesmentDate": '$(epoch 2019-06-01)',
      "car_id": "N/A",
      "car_section": "N/A",
      "car_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "car_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "car_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "car_doeAssesment": "Not applicable - no finding of this type was raised.",
      "car_date": '$(epoch 2019-06-01)',
      "car_projectParticipantResponseDate": '$(epoch 2019-06-01)',
      "car_doeAssesmentDate": '$(epoch 2019-06-01)',
      "far_id": "N/A",
      "far_section": "N/A",
      "far_description": "No clarification, corrective, or forward action requests were raised during this validation.",
      "far_projectParticipantResponse": "Not applicable - no finding of this type was raised.",
      "far_documentationByProjectParticipant": "Not applicable - no finding of this type was raised.",
      "far_doeAssesment": "Not applicable - no finding of this type was raised.",
      "far_date": '$(epoch 2019-06-01)',
      "far_projectParticipantResponseDate": '$(epoch 2019-06-01)',
      "far_doeAssesmentDate": '$(epoch 2019-06-01)'
    }
  }
}')
log "Validation report submitted (doc id=$MN006_VAL_ID)"
sleep 3
log "Approving validation report as DNA (authorises the project)..."
verify_doc "$MN006_VAL_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Approved for authorisation"
sleep 3

log "Submitting monitoring report (6 July 2019 - 31 December 2020, 30312 tCO2e)..."
MN006_MON_ID=$(add_and_capture_direct_id "$MN006_PD_TOKEN" '{
  "projectRefId": "'"$MN006_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "Introduction of 15MW Solar Power System near New Airport",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2021-01-15)',
      "bi_duration": "6 July 2019 - 31 December 2020",
      "bi_projectDeveloper": "Tenuun Gerel Construction LLC",
      "bi_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "bi_achievedGHGReductions": "30312 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "1",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "approximately 17,578 tCO2e/year average (210,933 tCO2e total over the 12-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring of net electricity generated and supplied to the grid by the solar PV plant during the first monitoring period.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "Tenuun Gerel Construction LLC"
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2019-07-06)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2030-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "15MW Solar Power System, Khushigiin Khundii near New Ulaanbaatar International Airport",
          "siteNo": "MN006-01",
          "province": "Tuv",
          "district": "Sergelen",
          "city": "Khushigiin Khundii, 4th bag",
          "geographicalLocationCoordinates": "47.6211,106.7233",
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
      "do_descriptionOfMonitoringSystem": "Net electricity generated by the solar PV system is continuously measured via an electricity meter at the project site, with pyranometer monitoring of solar irradiance."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "EGy - net electricity generated by the solar PV system",
      "dp_dataUnit": "MWh",
      "dp_description": "Net electricity generated by the solar PV system and supplied to the grid during the monitoring period.",
      "dp_sourceOfData": "Electricity meter at the project site",
      "dp_valueApplied": "Approximately 32,032 MWh (first monitoring period, derived from the 30,312 tCO2e reduction and grid emission factor)",
      "dp_choiceOfDataOrMeasurement": "Continuous metering via calibrated electricity meter",
      "dp_purposeOfData": "Calculation of baseline emission reductions",
      "dp_comments": "Grid emission factor (0.9464 tCO2/MWh) fixed at validation.",
      "dp_implementationOfSamplingPlan": "Not applicable - full metering, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions equal net electricity generated (EGy) multiplied by the grid emission factor (0.9464 tCO2/MWh) = 30,312 tCO2 for the first (extended) monitoring period (6 Jul 2019 - 31 Dec 2020).",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated as reference emissions minus project emissions for the monitoring period.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN006_MON_END * 1000))"',
            "baselineEmissionReductions": 30312,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 30312
          }
        ],
        "totalBaselineEmissionReductions": 30312,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 30312,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 30312,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 30312
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "approximately 17,578 tCO2e/year average (210,933 tCO2e total over the 12-year crediting period)",
      "actualValues": "30312 tCO2e (actual, first monitoring period, 6 July 2019 - 31 December 2020)",
      "ce_remarks": "This first monitoring period spans commissioning (6 Jul 2019) through 31 Dec 2020."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN006_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN006_MON_ID" "$MN006_IC_TOKEN" "IC_APPROVED" "Monitoring verified"
sleep 3

log "Submitting verification report (30312 tCO2e)..."
MN006_VER_ID=$(add_and_capture_direct_id "$MN006_IC_TOKEN" '{
  "projectRefId": "'"$MN006_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "Introduction of 15MW Solar Power System near New Airport",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "6 July 2019 - 31 December 2020",
      "b_completionDate": '$(epoch 2021-03-01)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "Tenuun Gerel Construction LLC",
      "b_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "1",
      "b_creditingPeriod": "12 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "approximately 17,578 tCO2e/year average (210,933 tCO2e total over the 12-year crediting period)",
      "b_certfiedGHGReductions": 30312
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN006_MON_END * 1000))"',
          "baselineEmissionReductions": 30312,
          "projectEmissionReductions": 0,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 30312
        }
      ],
      "totalBaselineEmissionReductions": 30312,
      "totalProjectEmissionReductions": 0,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 30312,
      "avgBaselineEmissionReductions": 30312,
      "avgProjectEmissionReductions": 0,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 30312
    },
    "executiveSummary": {
      "e_executiveSummary": "Japan Management Association performed an independent verification of the monitoring report for the period 6 July 2019 - 31 December 2020, confirming net emission reductions of 30312 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Tanaka",
          "firstName": "K.",
          "affliation": "Japan Management Association",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Sato",
          "firstName": "M.",
          "affliation": "Japan Management Association"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Measurement error in monitored data",
          "riskLevel": "Low",
          "justification": "Monitoring equipment meets industrial standard accuracy and calibration requirements.",
          "response": "Cross-checked monitored data during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2019-06-01)',
      "siteInspectionDurationEnd": '$(epoch 2019-06-01)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of metering/measurement data (no additional site visit required beyond validation-stage inspection)",
          "siteLocation": "15MW Solar Power System, Khushigiin Khundii near New Ulaanbaatar International Airport",
          "teamMember": "K. Tanaka",
          "activityPerformedDate": '$(epoch 2019-06-01)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Munkhbat",
          "firstName": "O.",
          "affliationName": "Tenuun Gerel Construction LLC",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "K. Tanaka",
          "date": '$(epoch 2019-06-01)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per Japan Management Association'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, Japan Management Association provides reasonable assurance that the emission reductions for Introduction of 15MW Solar Power System near New Airport are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "Japan Management Association hereby certifies 30312 tCO2e of emission reductions for the monitoring period 6 July 2019 - 31 December 2020."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "Tenuun Gerel Construction LLC",
        "title": "Monitoring Report - Monitoring Period 1",
        "referenceToTheDoc": "MN_AM003 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2021-03-01)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2021-03-01)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2021-03-01)'
  }
}')
log "Verification report submitted (doc id=$MN006_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 30312 credits)..."
verify_doc "$MN006_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits"
sleep 4

log ""
log "=== MN006 seed complete ==="
log "Project: refId=$MN006_PROJECT_REF_ID (Introduction of 15MW Solar Power System near New Airport)"
log "Tenuun Gerel Construction LLC (PD, id=$MN006_PD_ID): admin o.munkhbat@tenuungerel.mn / $DEMO_PASSWORD"
log "Credit balance: Tenuun Gerel Construction LLC 30312 tCO2e"
log ""
log "=== Post-authorisation repeat cycles (real, additional JCM monitoring/verification periods) ==="

log "--- MN001 cycle 2: 20 September 2016 - 15 May 2018, 118 tCO2e ---"
MN001_C2_MON_START=$(epoch "2016-09-20")
MN001_C2_MON_END=$(epoch "2018-05-15")
log "Submitting monitoring report (cycle 2)..."
MN001_C2_MON_ID=$(add_and_capture_direct_id "$MN001_PD_TOKEN" '{
  "projectRefId": "'"$MN001_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2018-07-01)',
      "bi_duration": "20 September 2016 - 15 May 2018",
      "bi_projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "bi_appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "bi_achievedGHGReductions": "118 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "2",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "92 tCO2e/year (552 tCO2e total over the 6-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring period 2 of the project.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "ANU-SERVICE CO.,LTD."
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2014-10-01)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2020-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "118th School of Ulaanbaatar City",
          "siteNo": "MN001-01",
          "province": "Ulaanbaatar",
          "district": "Khan-Uul",
          "city": "8th Khoroo",
          "geographicalLocationCoordinates": "47.8618,106.7954",
          "additionalDocuments": []
        }
      ]
    },
    "implementationOfProjectActivityDetails": {
      "io_descriptionOfPA": "The project continued operation as designed with no material deviations.",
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
      "do_descriptionOfMonitoringSystem": "Net heat quantity supplied is continuously measured via a heatmeter with built-in data logger, connected to a telemeter system that records data hourly and is collected daily."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "PHp and HMPp - net heat quantity supplied and total operating hours of the project HOB",
      "dp_dataUnit": "GJ/period and hours/period",
      "dp_description": "Net heat quantity supplied by the project HOB and total hours of project HOB operation during the monitoring period.",
      "dp_sourceOfData": "Heatmeter with built-in data logger and telemeter system",
      "dp_valueApplied": "1,183 GJ supplied, 4,944 operating hours (first monitoring period)",
      "dp_choiceOfDataOrMeasurement": "Continuous measurement via heatmeter meeting industrial standards, hourly data logging",
      "dp_purposeOfData": "Calculation of reference and project emissions",
      "dp_comments": "EFCO2,grid (1.1030 tCO2/MWh) fixed at validation from CDM Mongolia grid emission factor data.",
      "dp_implementationOfSamplingPlan": "Not applicable - continuous heatmeter monitoring, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions for monitoring period 2 (20 September 2016 - 15 May 2018): 213 tCO2e.",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Project emissions = fossil fuel consumption emissions (176 tCO2, from PHp divided by project boiler efficiency 0.610, times coal emission factor) plus electricity consumption emissions (7 tCO2, from operating hours times rated power times grid emission factor) = 183 tCO2 for the first monitoring period.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated for monitoring period 2.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN001_C2_MON_END * 1000))"',
            "baselineEmissionReductions": 213,
            "projectEmissionReductions": 95,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 118
          }
        ],
        "totalBaselineEmissionReductions": 213,
        "totalProjectEmissionReductions": 95,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 118,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 213,
        "avgProjectEmissionReductions": 95,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 118
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "92 tCO2e/year (552 tCO2e total over the 6-year crediting period)",
      "actualValues": "118 tCO2e (actual, monitoring period 2, 20 September 2016 - 15 May 2018)",
      "ce_remarks": "Monitoring period 2 of the project'"'"'s real, publicly-filed issuance history."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN001_C2_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN001_C2_MON_ID" "$MN001_IC_TOKEN" "IC_APPROVED" "Monitoring verified (cycle 2)"
sleep 3
log "Submitting verification report (cycle 2, 118 tCO2e)..."
MN001_C2_VER_ID=$(add_and_capture_direct_id "$MN001_IC_TOKEN" '{
  "projectRefId": "'"$MN001_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "20 September 2016 - 15 May 2018",
      "b_completionDate": '$(epoch 2018-10-01)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "b_appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "2",
      "b_creditingPeriod": "6 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "92 tCO2e/year (552 tCO2e total over the 6-year crediting period)",
      "b_certfiedGHGReductions": 118
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Project emissions = fossil fuel consumption emissions (176 tCO2, from PHp divided by project boiler efficiency 0.610, times coal emission factor) plus electricity consumption emissions (7 tCO2, from operating hours times rated power times grid emission factor) = 183 tCO2 for the first monitoring period.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN001_C2_MON_END * 1000))"',
          "baselineEmissionReductions": 213,
          "projectEmissionReductions": 95,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 118
        }
      ],
      "totalBaselineEmissionReductions": 213,
      "totalProjectEmissionReductions": 95,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 118,
      "avgBaselineEmissionReductions": 213,
      "avgProjectEmissionReductions": 95,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 118
    },
    "executiveSummary": {
      "e_executiveSummary": "National Renewable Energy Center performed an independent verification of the monitoring report for period 2 (20 September 2016 - 15 May 2018), confirming net emission reductions of 118 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Bold",
          "firstName": "G.",
          "affliation": "National Renewable Energy Center",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Sarnai",
          "firstName": "B.",
          "affliation": "National Renewable Energy Center"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Heatmeter measurement error affecting net heat quantity supplied",
          "riskLevel": "Low",
          "justification": "Heatmeter meets industrial standard accuracy requirements with calibration validity confirmed for the monitoring period.",
          "response": "Cross-checked hourly logged data against the telemeter system records during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2018-10-01)',
      "siteInspectionDurationEnd": '$(epoch 2018-10-01)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of monitoring period 2 data",
          "siteLocation": "118th School of Ulaanbaatar City",
          "teamMember": "G. Bold",
          "activityPerformedDate": '$(epoch 2018-10-01)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Batbold",
          "firstName": "D.",
          "affliationName": "ANU-SERVICE CO.,LTD.",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "G. Bold",
          "date": '$(epoch 2018-10-01)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per National Renewable Energy Center'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, National Renewable Energy Center provides reasonable assurance that the emission reductions for Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "National Renewable Energy Center hereby certifies 118 tCO2e of emission reductions for monitoring period 2 (20 September 2016 - 15 May 2018)."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "ANU-SERVICE CO.,LTD.",
        "title": "Monitoring Report - Monitoring Period 2",
        "referenceToTheDoc": "MN_AM002 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2018-10-01)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2018-10-01)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2018-10-01)'
  }
}')
log "Verification report submitted (doc id=$MN001_C2_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 118 credits, cycle 2)..."
verify_doc "$MN001_C2_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits (cycle 2)"
sleep 4

log "--- MN001 cycle 3: 15 September 2018 - 31 December 2020, 139 tCO2e ---"
MN001_C3_MON_START=$(epoch "2018-09-15")
MN001_C3_MON_END=$(epoch "2020-12-31")
log "Submitting monitoring report (cycle 3)..."
MN001_C3_MON_ID=$(add_and_capture_direct_id "$MN001_PD_TOKEN" '{
  "projectRefId": "'"$MN001_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2021-02-01)',
      "bi_duration": "15 September 2018 - 31 December 2020",
      "bi_projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "bi_appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "bi_achievedGHGReductions": "139 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "3",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "92 tCO2e/year (552 tCO2e total over the 6-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring period 3 of the project.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "ANU-SERVICE CO.,LTD."
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2014-10-01)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2020-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "118th School of Ulaanbaatar City",
          "siteNo": "MN001-01",
          "province": "Ulaanbaatar",
          "district": "Khan-Uul",
          "city": "8th Khoroo",
          "geographicalLocationCoordinates": "47.8618,106.7954",
          "additionalDocuments": []
        }
      ]
    },
    "implementationOfProjectActivityDetails": {
      "io_descriptionOfPA": "The project continued operation as designed with no material deviations.",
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
      "do_descriptionOfMonitoringSystem": "Net heat quantity supplied is continuously measured via a heatmeter with built-in data logger, connected to a telemeter system that records data hourly and is collected daily."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "PHp and HMPp - net heat quantity supplied and total operating hours of the project HOB",
      "dp_dataUnit": "GJ/period and hours/period",
      "dp_description": "Net heat quantity supplied by the project HOB and total hours of project HOB operation during the monitoring period.",
      "dp_sourceOfData": "Heatmeter with built-in data logger and telemeter system",
      "dp_valueApplied": "1,183 GJ supplied, 4,944 operating hours (first monitoring period)",
      "dp_choiceOfDataOrMeasurement": "Continuous measurement via heatmeter meeting industrial standards, hourly data logging",
      "dp_purposeOfData": "Calculation of reference and project emissions",
      "dp_comments": "EFCO2,grid (1.1030 tCO2/MWh) fixed at validation from CDM Mongolia grid emission factor data.",
      "dp_implementationOfSamplingPlan": "Not applicable - continuous heatmeter monitoring, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions for monitoring period 3 (15 September 2018 - 31 December 2020): 251 tCO2e.",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Project emissions = fossil fuel consumption emissions (176 tCO2, from PHp divided by project boiler efficiency 0.610, times coal emission factor) plus electricity consumption emissions (7 tCO2, from operating hours times rated power times grid emission factor) = 183 tCO2 for the first monitoring period.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated for monitoring period 3.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN001_C3_MON_END * 1000))"',
            "baselineEmissionReductions": 251,
            "projectEmissionReductions": 112,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 139
          }
        ],
        "totalBaselineEmissionReductions": 251,
        "totalProjectEmissionReductions": 112,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 139,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 251,
        "avgProjectEmissionReductions": 112,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 139
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "92 tCO2e/year (552 tCO2e total over the 6-year crediting period)",
      "actualValues": "139 tCO2e (actual, monitoring period 3, 15 September 2018 - 31 December 2020)",
      "ce_remarks": "Monitoring period 3 of the project'"'"'s real, publicly-filed issuance history."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN001_C3_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN001_C3_MON_ID" "$MN001_IC_TOKEN" "IC_APPROVED" "Monitoring verified (cycle 3)"
sleep 3
log "Submitting verification report (cycle 3, 139 tCO2e)..."
MN001_C3_VER_ID=$(add_and_capture_direct_id "$MN001_IC_TOKEN" '{
  "projectRefId": "'"$MN001_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "15 September 2018 - 31 December 2020",
      "b_completionDate": '$(epoch 2021-04-01)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "b_appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "3",
      "b_creditingPeriod": "6 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "92 tCO2e/year (552 tCO2e total over the 6-year crediting period)",
      "b_certfiedGHGReductions": 139
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Project emissions = fossil fuel consumption emissions (176 tCO2, from PHp divided by project boiler efficiency 0.610, times coal emission factor) plus electricity consumption emissions (7 tCO2, from operating hours times rated power times grid emission factor) = 183 tCO2 for the first monitoring period.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN001_C3_MON_END * 1000))"',
          "baselineEmissionReductions": 251,
          "projectEmissionReductions": 112,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 139
        }
      ],
      "totalBaselineEmissionReductions": 251,
      "totalProjectEmissionReductions": 112,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 139,
      "avgBaselineEmissionReductions": 251,
      "avgProjectEmissionReductions": 112,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 139
    },
    "executiveSummary": {
      "e_executiveSummary": "National Renewable Energy Center performed an independent verification of the monitoring report for period 3 (15 September 2018 - 31 December 2020), confirming net emission reductions of 139 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Bold",
          "firstName": "G.",
          "affliation": "National Renewable Energy Center",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Sarnai",
          "firstName": "B.",
          "affliation": "National Renewable Energy Center"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Heatmeter measurement error affecting net heat quantity supplied",
          "riskLevel": "Low",
          "justification": "Heatmeter meets industrial standard accuracy requirements with calibration validity confirmed for the monitoring period.",
          "response": "Cross-checked hourly logged data against the telemeter system records during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2021-04-01)',
      "siteInspectionDurationEnd": '$(epoch 2021-04-01)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of monitoring period 3 data",
          "siteLocation": "118th School of Ulaanbaatar City",
          "teamMember": "G. Bold",
          "activityPerformedDate": '$(epoch 2021-04-01)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Batbold",
          "firstName": "D.",
          "affliationName": "ANU-SERVICE CO.,LTD.",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "G. Bold",
          "date": '$(epoch 2021-04-01)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per National Renewable Energy Center'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, National Renewable Energy Center provides reasonable assurance that the emission reductions for Installation of high-efficiency Heat Only Boilers in 118th School of Ulaanbaatar City Project are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "National Renewable Energy Center hereby certifies 139 tCO2e of emission reductions for monitoring period 3 (15 September 2018 - 31 December 2020)."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "ANU-SERVICE CO.,LTD.",
        "title": "Monitoring Report - Monitoring Period 3",
        "referenceToTheDoc": "MN_AM002 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2021-04-01)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2021-04-01)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2021-04-01)'
  }
}')
log "Verification report submitted (doc id=$MN001_C3_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 139 credits, cycle 3)..."
verify_doc "$MN001_C3_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits (cycle 3)"
sleep 4

log "--- MN002 cycle 2: 19 September 2016 - 15 May 2018, 208 tCO2e ---"
MN002_C2_MON_START=$(epoch "2016-09-19")
MN002_C2_MON_END=$(epoch "2018-05-15")
log "Submitting monitoring report (cycle 2)..."
MN002_C2_MON_ID=$(add_and_capture_direct_id "$MN002_PD_TOKEN" '{
  "projectRefId": "'"$MN002_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2018-07-01)',
      "bi_duration": "19 September 2016 - 15 May 2018",
      "bi_projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "bi_appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "bi_achievedGHGReductions": "208 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "2",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "206 tCO2e/year (1,236 tCO2e total over the 6-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring period 2 of the project.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "ANU-SERVICE CO.,LTD."
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2014-09-27)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2020-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "Bornuur soum heat supply system",
          "siteNo": "MN002-01",
          "province": "Tuv",
          "district": "Bornuur",
          "city": "Bornuur soum",
          "geographicalLocationCoordinates": "48.4647,106.2572",
          "additionalDocuments": []
        }
      ]
    },
    "implementationOfProjectActivityDetails": {
      "io_descriptionOfPA": "The project continued operation as designed with no material deviations.",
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
      "do_descriptionOfMonitoringSystem": "Net heat quantity supplied is continuously measured via a heatmeter with built-in data logger, connected to a telemeter system that records data hourly and is collected daily."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "PHp and HMPp - net heat quantity supplied and total operating hours of the project HOB",
      "dp_dataUnit": "GJ/period and hours/period",
      "dp_description": "Net heat quantity supplied by the project HOB and total hours of project HOB operation during the monitoring period.",
      "dp_sourceOfData": "Heatmeter with built-in data logger and telemeter system",
      "dp_valueApplied": "1,183 GJ supplied, 4,944 operating hours (first monitoring period)",
      "dp_choiceOfDataOrMeasurement": "Continuous measurement via heatmeter meeting industrial standards, hourly data logging",
      "dp_purposeOfData": "Calculation of reference and project emissions",
      "dp_comments": "EFCO2,grid (1.1030 tCO2/MWh) fixed at validation from CDM Mongolia grid emission factor data.",
      "dp_implementationOfSamplingPlan": "Not applicable - continuous heatmeter monitoring, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions for monitoring period 2 (19 September 2016 - 15 May 2018): 375 tCO2e.",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Project emissions = fossil fuel consumption emissions (176 tCO2, from PHp divided by project boiler efficiency 0.610, times coal emission factor) plus electricity consumption emissions (7 tCO2, from operating hours times rated power times grid emission factor) = 183 tCO2 for the first monitoring period.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated for monitoring period 2.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN002_C2_MON_END * 1000))"',
            "baselineEmissionReductions": 375,
            "projectEmissionReductions": 167,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 208
          }
        ],
        "totalBaselineEmissionReductions": 375,
        "totalProjectEmissionReductions": 167,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 208,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 375,
        "avgProjectEmissionReductions": 167,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 208
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "206 tCO2e/year (1,236 tCO2e total over the 6-year crediting period)",
      "actualValues": "208 tCO2e (actual, monitoring period 2, 19 September 2016 - 15 May 2018)",
      "ce_remarks": "Monitoring period 2 of the project'"'"'s real, publicly-filed issuance history."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN002_C2_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN002_C2_MON_ID" "$MN002_IC_TOKEN" "IC_APPROVED" "Monitoring verified (cycle 2)"
sleep 3
log "Submitting verification report (cycle 2, 208 tCO2e)..."
MN002_C2_VER_ID=$(add_and_capture_direct_id "$MN002_IC_TOKEN" '{
  "projectRefId": "'"$MN002_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "19 September 2016 - 15 May 2018",
      "b_completionDate": '$(epoch 2018-10-01)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "b_appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "2",
      "b_creditingPeriod": "6 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "206 tCO2e/year (1,236 tCO2e total over the 6-year crediting period)",
      "b_certfiedGHGReductions": 208
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Project emissions = fossil fuel consumption emissions (176 tCO2, from PHp divided by project boiler efficiency 0.610, times coal emission factor) plus electricity consumption emissions (7 tCO2, from operating hours times rated power times grid emission factor) = 183 tCO2 for the first monitoring period.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN002_C2_MON_END * 1000))"',
          "baselineEmissionReductions": 375,
          "projectEmissionReductions": 167,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 208
        }
      ],
      "totalBaselineEmissionReductions": 375,
      "totalProjectEmissionReductions": 167,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 208,
      "avgBaselineEmissionReductions": 375,
      "avgProjectEmissionReductions": 167,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 208
    },
    "executiveSummary": {
      "e_executiveSummary": "National Renewable Energy Center performed an independent verification of the monitoring report for period 2 (19 September 2016 - 15 May 2018), confirming net emission reductions of 208 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Bold",
          "firstName": "G.",
          "affliation": "National Renewable Energy Center",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Sarnai",
          "firstName": "B.",
          "affliation": "National Renewable Energy Center"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Heatmeter measurement error affecting net heat quantity supplied",
          "riskLevel": "Low",
          "justification": "Heatmeter meets industrial standard accuracy requirements with calibration validity confirmed for the monitoring period.",
          "response": "Cross-checked hourly logged data against the telemeter system records during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2018-10-01)',
      "siteInspectionDurationEnd": '$(epoch 2018-10-01)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of monitoring period 2 data",
          "siteLocation": "Bornuur soum heat supply system",
          "teamMember": "G. Bold",
          "activityPerformedDate": '$(epoch 2018-10-01)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Batbold",
          "firstName": "D.",
          "affliationName": "ANU-SERVICE CO.,LTD.",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "G. Bold",
          "date": '$(epoch 2018-10-01)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per National Renewable Energy Center'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, National Renewable Energy Center provides reasonable assurance that the emission reductions for Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "National Renewable Energy Center hereby certifies 208 tCO2e of emission reductions for monitoring period 2 (19 September 2016 - 15 May 2018)."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "ANU-SERVICE CO.,LTD.",
        "title": "Monitoring Report - Monitoring Period 2",
        "referenceToTheDoc": "MN_AM002 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2018-10-01)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2018-10-01)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2018-10-01)'
  }
}')
log "Verification report submitted (doc id=$MN002_C2_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 208 credits, cycle 2)..."
verify_doc "$MN002_C2_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits (cycle 2)"
sleep 4

log "--- MN002 cycle 3: 15 September 2018 - 31 December 2020, 322 tCO2e ---"
MN002_C3_MON_START=$(epoch "2018-09-15")
MN002_C3_MON_END=$(epoch "2020-12-31")
log "Submitting monitoring report (cycle 3)..."
MN002_C3_MON_ID=$(add_and_capture_direct_id "$MN002_PD_TOKEN" '{
  "projectRefId": "'"$MN002_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2021-02-01)',
      "bi_duration": "15 September 2018 - 31 December 2020",
      "bi_projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "bi_appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "bi_achievedGHGReductions": "322 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "3",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "206 tCO2e/year (1,236 tCO2e total over the 6-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring period 3 of the project.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "ANU-SERVICE CO.,LTD."
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2014-09-27)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2020-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "Bornuur soum heat supply system",
          "siteNo": "MN002-01",
          "province": "Tuv",
          "district": "Bornuur",
          "city": "Bornuur soum",
          "geographicalLocationCoordinates": "48.4647,106.2572",
          "additionalDocuments": []
        }
      ]
    },
    "implementationOfProjectActivityDetails": {
      "io_descriptionOfPA": "The project continued operation as designed with no material deviations.",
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
      "do_descriptionOfMonitoringSystem": "Net heat quantity supplied is continuously measured via a heatmeter with built-in data logger, connected to a telemeter system that records data hourly and is collected daily."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "PHp and HMPp - net heat quantity supplied and total operating hours of the project HOB",
      "dp_dataUnit": "GJ/period and hours/period",
      "dp_description": "Net heat quantity supplied by the project HOB and total hours of project HOB operation during the monitoring period.",
      "dp_sourceOfData": "Heatmeter with built-in data logger and telemeter system",
      "dp_valueApplied": "1,183 GJ supplied, 4,944 operating hours (first monitoring period)",
      "dp_choiceOfDataOrMeasurement": "Continuous measurement via heatmeter meeting industrial standards, hourly data logging",
      "dp_purposeOfData": "Calculation of reference and project emissions",
      "dp_comments": "EFCO2,grid (1.1030 tCO2/MWh) fixed at validation from CDM Mongolia grid emission factor data.",
      "dp_implementationOfSamplingPlan": "Not applicable - continuous heatmeter monitoring, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions for monitoring period 3 (15 September 2018 - 31 December 2020): 580 tCO2e.",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Project emissions = fossil fuel consumption emissions (176 tCO2, from PHp divided by project boiler efficiency 0.610, times coal emission factor) plus electricity consumption emissions (7 tCO2, from operating hours times rated power times grid emission factor) = 183 tCO2 for the first monitoring period.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated for monitoring period 3.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN002_C3_MON_END * 1000))"',
            "baselineEmissionReductions": 580,
            "projectEmissionReductions": 258,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 322
          }
        ],
        "totalBaselineEmissionReductions": 580,
        "totalProjectEmissionReductions": 258,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 322,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 580,
        "avgProjectEmissionReductions": 258,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 322
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "206 tCO2e/year (1,236 tCO2e total over the 6-year crediting period)",
      "actualValues": "322 tCO2e (actual, monitoring period 3, 15 September 2018 - 31 December 2020)",
      "ce_remarks": "Monitoring period 3 of the project'"'"'s real, publicly-filed issuance history."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN002_C3_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN002_C3_MON_ID" "$MN002_IC_TOKEN" "IC_APPROVED" "Monitoring verified (cycle 3)"
sleep 3
log "Submitting verification report (cycle 3, 322 tCO2e)..."
MN002_C3_VER_ID=$(add_and_capture_direct_id "$MN002_IC_TOKEN" '{
  "projectRefId": "'"$MN002_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "15 September 2018 - 31 December 2020",
      "b_completionDate": '$(epoch 2021-04-01)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "ANU-SERVICE CO.,LTD.",
      "b_appliedMethodologies": "MN_AM002, Version 1.0, Installation of high efficiency heat only boiler for a heat supply system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "3",
      "b_creditingPeriod": "6 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "206 tCO2e/year (1,236 tCO2e total over the 6-year crediting period)",
      "b_certfiedGHGReductions": 322
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Project emissions = fossil fuel consumption emissions (176 tCO2, from PHp divided by project boiler efficiency 0.610, times coal emission factor) plus electricity consumption emissions (7 tCO2, from operating hours times rated power times grid emission factor) = 183 tCO2 for the first monitoring period.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN002_C3_MON_END * 1000))"',
          "baselineEmissionReductions": 580,
          "projectEmissionReductions": 258,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 322
        }
      ],
      "totalBaselineEmissionReductions": 580,
      "totalProjectEmissionReductions": 258,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 322,
      "avgBaselineEmissionReductions": 580,
      "avgProjectEmissionReductions": 258,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 322
    },
    "executiveSummary": {
      "e_executiveSummary": "National Renewable Energy Center performed an independent verification of the monitoring report for period 3 (15 September 2018 - 31 December 2020), confirming net emission reductions of 322 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Bold",
          "firstName": "G.",
          "affliation": "National Renewable Energy Center",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Sarnai",
          "firstName": "B.",
          "affliation": "National Renewable Energy Center"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Heatmeter measurement error affecting net heat quantity supplied",
          "riskLevel": "Low",
          "justification": "Heatmeter meets industrial standard accuracy requirements with calibration validity confirmed for the monitoring period.",
          "response": "Cross-checked hourly logged data against the telemeter system records during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2021-04-01)',
      "siteInspectionDurationEnd": '$(epoch 2021-04-01)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of monitoring period 3 data",
          "siteLocation": "Bornuur soum heat supply system",
          "teamMember": "G. Bold",
          "activityPerformedDate": '$(epoch 2021-04-01)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Batbold",
          "firstName": "D.",
          "affliationName": "ANU-SERVICE CO.,LTD.",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "G. Bold",
          "date": '$(epoch 2021-04-01)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per National Renewable Energy Center'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, National Renewable Energy Center provides reasonable assurance that the emission reductions for Centralization of heat supply system by installation of high-efficiency Heat Only Boilers in Bornuur soum Project are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "National Renewable Energy Center hereby certifies 322 tCO2e of emission reductions for monitoring period 3 (15 September 2018 - 31 December 2020)."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "ANU-SERVICE CO.,LTD.",
        "title": "Monitoring Report - Monitoring Period 3",
        "referenceToTheDoc": "MN_AM002 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2021-04-01)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2021-04-01)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2021-04-01)'
  }
}')
log "Verification report submitted (doc id=$MN002_C3_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 322 credits, cycle 3)..."
verify_doc "$MN002_C3_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits (cycle 3)"
sleep 4

log "--- MN003 cycle 2: 1 June 2018 - 31 December 2020, 35419 tCO2e ---"
MN003_C2_MON_START=$(epoch "2018-06-01")
MN003_C2_MON_END=$(epoch "2020-12-31")
log "Submitting monitoring report (cycle 2)..."
MN003_C2_MON_ID=$(add_and_capture_direct_id "$MN003_PD_TOKEN" '{
  "projectRefId": "'"$MN003_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2021-06-01)',
      "bi_duration": "1 June 2018 - 31 December 2020",
      "bi_projectDeveloper": "Bridge LLC",
      "bi_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "bi_achievedGHGReductions": "35419 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "2",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "approximately 11,224 tCO2e/year average (157,133 tCO2e total over the 14-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring period 2 of the project.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "Bridge LLC"
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2017-08-26)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2030-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "12.7MW Solar Power Plant, Ulaanbaatar suburb",
          "siteNo": "MN003-01",
          "province": "Ulaanbaatar",
          "district": "Songinokhairkhan",
          "city": "West-6 (1/2km west of crossing 361)",
          "geographicalLocationCoordinates": "48.0361,106.5183",
          "additionalDocuments": []
        }
      ]
    },
    "implementationOfProjectActivityDetails": {
      "io_descriptionOfPA": "The project continued operation as designed with no material deviations.",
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
      "do_descriptionOfMonitoringSystem": "Net electricity generated by the solar PV system is continuously measured via an electricity meter at the project site, with pyranometer monitoring of solar irradiance."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "EGy - net electricity generated by the solar PV system",
      "dp_dataUnit": "MWh",
      "dp_description": "Net electricity generated by the solar PV system and supplied to the grid during the monitoring period.",
      "dp_sourceOfData": "Electricity meter at the project site",
      "dp_valueApplied": "Approximately 9,388 MWh (first monitoring period, derived from the 8,880 tCO2e reduction and grid emission factor)",
      "dp_choiceOfDataOrMeasurement": "Continuous metering via calibrated electricity meter",
      "dp_purposeOfData": "Calculation of baseline emission reductions",
      "dp_comments": "Grid emission factor (0.9464 tCO2/MWh) fixed at validation.",
      "dp_implementationOfSamplingPlan": "Not applicable - full metering, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions for monitoring period 2 (1 June 2018 - 31 December 2020): 35419 tCO2e.",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated for monitoring period 2.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN003_C2_MON_END * 1000))"',
            "baselineEmissionReductions": 35419,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 35419
          }
        ],
        "totalBaselineEmissionReductions": 35419,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 35419,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 35419,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 35419
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "approximately 11,224 tCO2e/year average (157,133 tCO2e total over the 14-year crediting period)",
      "actualValues": "35419 tCO2e (actual, monitoring period 2, 1 June 2018 - 31 December 2020)",
      "ce_remarks": "Monitoring period 2 of the project'"'"'s real, publicly-filed issuance history."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN003_C2_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN003_C2_MON_ID" "$MN003_IC_TOKEN" "IC_APPROVED" "Monitoring verified (cycle 2)"
sleep 3
log "Submitting verification report (cycle 2, 35419 tCO2e)..."
MN003_C2_VER_ID=$(add_and_capture_direct_id "$MN003_IC_TOKEN" '{
  "projectRefId": "'"$MN003_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "1 June 2018 - 31 December 2020",
      "b_completionDate": '$(epoch 2022-01-15)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "Bridge LLC",
      "b_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "2",
      "b_creditingPeriod": "14 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "approximately 11,224 tCO2e/year average (157,133 tCO2e total over the 14-year crediting period)",
      "b_certfiedGHGReductions": 35419
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN003_C2_MON_END * 1000))"',
          "baselineEmissionReductions": 35419,
          "projectEmissionReductions": 0,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 35419
        }
      ],
      "totalBaselineEmissionReductions": 35419,
      "totalProjectEmissionReductions": 0,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 35419,
      "avgBaselineEmissionReductions": 35419,
      "avgProjectEmissionReductions": 0,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 35419
    },
    "executiveSummary": {
      "e_executiveSummary": "Japan Management Association performed an independent verification of the monitoring report for period 2 (1 June 2018 - 31 December 2020), confirming net emission reductions of 35419 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Tanaka",
          "firstName": "K.",
          "affliation": "Japan Management Association",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Sato",
          "firstName": "M.",
          "affliation": "Japan Management Association"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Measurement error in monitored data",
          "riskLevel": "Low",
          "justification": "Monitoring equipment meets industrial standard accuracy and calibration requirements.",
          "response": "Cross-checked monitored data during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2022-01-15)',
      "siteInspectionDurationEnd": '$(epoch 2022-01-15)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of monitoring period 2 data",
          "siteLocation": "12.7MW Solar Power Plant, Ulaanbaatar suburb",
          "teamMember": "K. Tanaka",
          "activityPerformedDate": '$(epoch 2022-01-15)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Erdene",
          "firstName": "T.",
          "affliationName": "Bridge LLC",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "K. Tanaka",
          "date": '$(epoch 2022-01-15)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per Japan Management Association'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, Japan Management Association provides reasonable assurance that the emission reductions for Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb, monitoring period 2, are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "Japan Management Association hereby certifies 35419 tCO2e of emission reductions for monitoring period 2 (1 June 2018 - 31 December 2020)."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "Bridge LLC",
        "title": "Monitoring Report - Monitoring Period 2",
        "referenceToTheDoc": "MN_AM003 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2022-01-15)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2022-01-15)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2022-01-15)'
  }
}')
log "Verification report submitted (doc id=$MN003_C2_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 35419 credits, cycle 2)..."
verify_doc "$MN003_C2_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits (cycle 2)"
sleep 4

log "--- MN003 cycle 3: 1 January 2021 - 31 December 2024, 59770 tCO2e ---"
MN003_C3_MON_START=$(epoch "2021-01-01")
MN003_C3_MON_END=$(epoch "2024-12-31")
log "Submitting monitoring report (cycle 3)..."
MN003_C3_MON_ID=$(add_and_capture_direct_id "$MN003_PD_TOKEN" '{
  "projectRefId": "'"$MN003_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2025-06-01)',
      "bi_duration": "1 January 2021 - 31 December 2024",
      "bi_projectDeveloper": "Bridge LLC",
      "bi_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "bi_achievedGHGReductions": "59770 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "3",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "approximately 11,224 tCO2e/year average (157,133 tCO2e total over the 14-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring period 3 of the project.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "Bridge LLC"
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2017-08-26)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2030-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "12.7MW Solar Power Plant, Ulaanbaatar suburb",
          "siteNo": "MN003-01",
          "province": "Ulaanbaatar",
          "district": "Songinokhairkhan",
          "city": "West-6 (1/2km west of crossing 361)",
          "geographicalLocationCoordinates": "48.0361,106.5183",
          "additionalDocuments": []
        }
      ]
    },
    "implementationOfProjectActivityDetails": {
      "io_descriptionOfPA": "The project continued operation as designed with no material deviations.",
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
      "do_descriptionOfMonitoringSystem": "Net electricity generated by the solar PV system is continuously measured via an electricity meter at the project site, with pyranometer monitoring of solar irradiance."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "EGy - net electricity generated by the solar PV system",
      "dp_dataUnit": "MWh",
      "dp_description": "Net electricity generated by the solar PV system and supplied to the grid during the monitoring period.",
      "dp_sourceOfData": "Electricity meter at the project site",
      "dp_valueApplied": "Approximately 9,388 MWh (first monitoring period, derived from the 8,880 tCO2e reduction and grid emission factor)",
      "dp_choiceOfDataOrMeasurement": "Continuous metering via calibrated electricity meter",
      "dp_purposeOfData": "Calculation of baseline emission reductions",
      "dp_comments": "Grid emission factor (0.9464 tCO2/MWh) fixed at validation.",
      "dp_implementationOfSamplingPlan": "Not applicable - full metering, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions for monitoring period 3 (1 January 2021 - 31 December 2024): 59770 tCO2e.",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated for monitoring period 3.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN003_C3_MON_END * 1000))"',
            "baselineEmissionReductions": 59770,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 59770
          }
        ],
        "totalBaselineEmissionReductions": 59770,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 59770,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 59770,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 59770
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "approximately 11,224 tCO2e/year average (157,133 tCO2e total over the 14-year crediting period)",
      "actualValues": "59770 tCO2e (actual, monitoring period 3, 1 January 2021 - 31 December 2024)",
      "ce_remarks": "Monitoring period 3 of the project'"'"'s real, publicly-filed issuance history."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN003_C3_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN003_C3_MON_ID" "$MN003_IC_TOKEN" "IC_APPROVED" "Monitoring verified (cycle 3)"
sleep 3
log "Submitting verification report (cycle 3, 59770 tCO2e)..."
MN003_C3_VER_ID=$(add_and_capture_direct_id "$MN003_IC_TOKEN" '{
  "projectRefId": "'"$MN003_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "1 January 2021 - 31 December 2024",
      "b_completionDate": '$(epoch 2026-04-01)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "Bridge LLC",
      "b_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "3",
      "b_creditingPeriod": "14 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "approximately 11,224 tCO2e/year average (157,133 tCO2e total over the 14-year crediting period)",
      "b_certfiedGHGReductions": 59770
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN003_C3_MON_END * 1000))"',
          "baselineEmissionReductions": 59770,
          "projectEmissionReductions": 0,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 59770
        }
      ],
      "totalBaselineEmissionReductions": 59770,
      "totalProjectEmissionReductions": 0,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 59770,
      "avgBaselineEmissionReductions": 59770,
      "avgProjectEmissionReductions": 0,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 59770
    },
    "executiveSummary": {
      "e_executiveSummary": "Japan Management Association performed an independent verification of the monitoring report for period 3 (1 January 2021 - 31 December 2024), confirming net emission reductions of 59770 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Tanaka",
          "firstName": "K.",
          "affliation": "Japan Management Association",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Sato",
          "firstName": "M.",
          "affliation": "Japan Management Association"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Measurement error in monitored data",
          "riskLevel": "Low",
          "justification": "Monitoring equipment meets industrial standard accuracy and calibration requirements.",
          "response": "Cross-checked monitored data during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2026-04-01)',
      "siteInspectionDurationEnd": '$(epoch 2026-04-01)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of monitoring period 3 data",
          "siteLocation": "12.7MW Solar Power Plant, Ulaanbaatar suburb",
          "teamMember": "K. Tanaka",
          "activityPerformedDate": '$(epoch 2026-04-01)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Erdene",
          "firstName": "T.",
          "affliationName": "Bridge LLC",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "K. Tanaka",
          "date": '$(epoch 2026-04-01)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per Japan Management Association'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, Japan Management Association provides reasonable assurance that the emission reductions for Installation of 12.7 MW Solar Power Plant for Power Supply In Ulaanbaatar Suburb, monitoring period 3, are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "Japan Management Association hereby certifies 59770 tCO2e of emission reductions for monitoring period 3 (1 January 2021 - 31 December 2024)."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "Bridge LLC",
        "title": "Monitoring Report - Monitoring Period 3",
        "referenceToTheDoc": "MN_AM003 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2026-04-01)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2026-04-01)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2026-04-01)'
  }
}')
log "Verification report submitted (doc id=$MN003_C3_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 59770 credits, cycle 3)..."
verify_doc "$MN003_C3_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits (cycle 3)"
sleep 4

log "--- MN004 cycle 2: 1 August 2017 - 31 December 2020, 44817 tCO2e ---"
MN004_C2_MON_START=$(epoch "2017-08-01")
MN004_C2_MON_END=$(epoch "2020-12-31")
log "Submitting monitoring report (cycle 2)..."
MN004_C2_MON_ID=$(add_and_capture_direct_id "$MN004_PD_TOKEN" '{
  "projectRefId": "'"$MN004_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "10MW Solar Power Project in Darkhan City",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2021-06-01)',
      "bi_duration": "1 August 2017 - 31 December 2020",
      "bi_projectDeveloper": "Solar Power International LLC",
      "bi_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "bi_achievedGHGReductions": "44817 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "2",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "11,221 tCO2e/year (approximately 157,094 tCO2e total over the 14-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring period 2 of the project.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "Solar Power International LLC"
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2017-01-01)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2030-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "10MW Solar Power Plant, Darkhan City",
          "siteNo": "MN004-01",
          "province": "Darkhan-Uul",
          "district": "Darkhan",
          "city": "Darkhan City",
          "geographicalLocationCoordinates": "49.4020,105.9449",
          "additionalDocuments": []
        }
      ]
    },
    "implementationOfProjectActivityDetails": {
      "io_descriptionOfPA": "The project continued operation as designed with no material deviations.",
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
      "do_descriptionOfMonitoringSystem": "Net electricity generated by the solar PV system is continuously measured via an electricity meter at the project site, with pyranometer monitoring of solar irradiance."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "EGy - net electricity generated by the solar PV system",
      "dp_dataUnit": "MWh",
      "dp_description": "Net electricity generated by the solar PV system and supplied to the grid during the monitoring period.",
      "dp_sourceOfData": "Electricity meter at the project site",
      "dp_valueApplied": "Approximately 9,455 MWh (first monitoring period, derived from the 8,947 tCO2e reduction and grid emission factor)",
      "dp_choiceOfDataOrMeasurement": "Continuous metering via calibrated electricity meter",
      "dp_purposeOfData": "Calculation of baseline emission reductions",
      "dp_comments": "Grid emission factor (0.9464 tCO2/MWh) fixed at validation.",
      "dp_implementationOfSamplingPlan": "Not applicable - full metering, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions for monitoring period 2 (1 August 2017 - 31 December 2020): 44817 tCO2e.",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated for monitoring period 2.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN004_C2_MON_END * 1000))"',
            "baselineEmissionReductions": 44817,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 44817
          }
        ],
        "totalBaselineEmissionReductions": 44817,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 44817,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 44817,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 44817
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "11,221 tCO2e/year (approximately 157,094 tCO2e total over the 14-year crediting period)",
      "actualValues": "44817 tCO2e (actual, monitoring period 2, 1 August 2017 - 31 December 2020)",
      "ce_remarks": "Monitoring period 2 of the project'"'"'s real, publicly-filed issuance history."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN004_C2_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN004_C2_MON_ID" "$MN004_IC_TOKEN" "IC_APPROVED" "Monitoring verified (cycle 2)"
sleep 3
log "Submitting verification report (cycle 2, 44817 tCO2e)..."
MN004_C2_VER_ID=$(add_and_capture_direct_id "$MN004_IC_TOKEN" '{
  "projectRefId": "'"$MN004_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "10MW Solar Power Project in Darkhan City",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "1 August 2017 - 31 December 2020",
      "b_completionDate": '$(epoch 2025-01-15)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "Solar Power International LLC",
      "b_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "2",
      "b_creditingPeriod": "14 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "11,221 tCO2e/year (approximately 157,094 tCO2e total over the 14-year crediting period)",
      "b_certfiedGHGReductions": 44817
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN004_C2_MON_END * 1000))"',
          "baselineEmissionReductions": 44817,
          "projectEmissionReductions": 0,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 44817
        }
      ],
      "totalBaselineEmissionReductions": 44817,
      "totalProjectEmissionReductions": 0,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 44817,
      "avgBaselineEmissionReductions": 44817,
      "avgProjectEmissionReductions": 0,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 44817
    },
    "executiveSummary": {
      "e_executiveSummary": "Lloyd'"'"'s Register Quality Assurance Limited performed an independent verification of the monitoring report for period 2 (1 August 2017 - 31 December 2020), confirming net emission reductions of 44817 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Chiba",
          "firstName": "Michiaki",
          "affliation": "Lloyd'"'"'s Register Quality Assurance Limited",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Niu",
          "firstName": "Stewart",
          "affliation": "Lloyd'"'"'s Register Quality Assurance Limited"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Measurement error in monitored data",
          "riskLevel": "Low",
          "justification": "Monitoring equipment meets industrial standard accuracy and calibration requirements.",
          "response": "Cross-checked monitored data during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2025-01-15)',
      "siteInspectionDurationEnd": '$(epoch 2025-01-15)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of monitoring period 2 data",
          "siteLocation": "10MW Solar Power Plant, Darkhan City",
          "teamMember": "Michiaki Chiba",
          "activityPerformedDate": '$(epoch 2025-01-15)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Bayarmaa",
          "firstName": "N.",
          "affliationName": "Solar Power International LLC",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "Michiaki Chiba",
          "date": '$(epoch 2025-01-15)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per Lloyd'"'"'s Register Quality Assurance Limited'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, Lloyd'"'"'s Register Quality Assurance Limited provides reasonable assurance that the emission reductions for 10MW Solar Power Project in Darkhan City, monitoring period 2, are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "Lloyd'"'"'s Register Quality Assurance Limited hereby certifies 44817 tCO2e of emission reductions for monitoring period 2 (1 August 2017 - 31 December 2020)."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "Solar Power International LLC",
        "title": "Monitoring Report - Monitoring Period 2",
        "referenceToTheDoc": "MN_AM003 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2025-01-15)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2025-01-15)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2025-01-15)'
  }
}')
log "Verification report submitted (doc id=$MN004_C2_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 44817 credits, cycle 2)..."
verify_doc "$MN004_C2_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits (cycle 2)"
sleep 4

log "--- MN004 cycle 3: 1 January 2021 - 31 December 2024, 52858 tCO2e ---"
MN004_C3_MON_START=$(epoch "2021-01-01")
MN004_C3_MON_END=$(epoch "2024-12-31")
log "Submitting monitoring report (cycle 3)..."
MN004_C3_MON_ID=$(add_and_capture_direct_id "$MN004_PD_TOKEN" '{
  "projectRefId": "'"$MN004_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "10MW Solar Power Project in Darkhan City",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2025-06-01)',
      "bi_duration": "1 January 2021 - 31 December 2024",
      "bi_projectDeveloper": "Solar Power International LLC",
      "bi_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "bi_achievedGHGReductions": "52858 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "3",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "11,221 tCO2e/year (approximately 157,094 tCO2e total over the 14-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring period 3 of the project.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "Solar Power International LLC"
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2017-01-01)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2030-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "10MW Solar Power Plant, Darkhan City",
          "siteNo": "MN004-01",
          "province": "Darkhan-Uul",
          "district": "Darkhan",
          "city": "Darkhan City",
          "geographicalLocationCoordinates": "49.4020,105.9449",
          "additionalDocuments": []
        }
      ]
    },
    "implementationOfProjectActivityDetails": {
      "io_descriptionOfPA": "The project continued operation as designed with no material deviations.",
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
      "do_descriptionOfMonitoringSystem": "Net electricity generated by the solar PV system is continuously measured via an electricity meter at the project site, with pyranometer monitoring of solar irradiance."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "EGy - net electricity generated by the solar PV system",
      "dp_dataUnit": "MWh",
      "dp_description": "Net electricity generated by the solar PV system and supplied to the grid during the monitoring period.",
      "dp_sourceOfData": "Electricity meter at the project site",
      "dp_valueApplied": "Approximately 9,455 MWh (first monitoring period, derived from the 8,947 tCO2e reduction and grid emission factor)",
      "dp_choiceOfDataOrMeasurement": "Continuous metering via calibrated electricity meter",
      "dp_purposeOfData": "Calculation of baseline emission reductions",
      "dp_comments": "Grid emission factor (0.9464 tCO2/MWh) fixed at validation.",
      "dp_implementationOfSamplingPlan": "Not applicable - full metering, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions for monitoring period 3 (1 January 2021 - 31 December 2024): 52858 tCO2e.",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated for monitoring period 3.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN004_C3_MON_END * 1000))"',
            "baselineEmissionReductions": 52858,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 52858
          }
        ],
        "totalBaselineEmissionReductions": 52858,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 52858,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 52858,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 52858
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "11,221 tCO2e/year (approximately 157,094 tCO2e total over the 14-year crediting period)",
      "actualValues": "52858 tCO2e (actual, monitoring period 3, 1 January 2021 - 31 December 2024)",
      "ce_remarks": "Monitoring period 3 of the project'"'"'s real, publicly-filed issuance history."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN004_C3_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN004_C3_MON_ID" "$MN004_IC_TOKEN" "IC_APPROVED" "Monitoring verified (cycle 3)"
sleep 3
log "Submitting verification report (cycle 3, 52858 tCO2e)..."
MN004_C3_VER_ID=$(add_and_capture_direct_id "$MN004_IC_TOKEN" '{
  "projectRefId": "'"$MN004_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "10MW Solar Power Project in Darkhan City",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "1 January 2021 - 31 December 2024",
      "b_completionDate": '$(epoch 2026-04-01)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "Solar Power International LLC",
      "b_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "3",
      "b_creditingPeriod": "14 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "11,221 tCO2e/year (approximately 157,094 tCO2e total over the 14-year crediting period)",
      "b_certfiedGHGReductions": 52858
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN004_C3_MON_END * 1000))"',
          "baselineEmissionReductions": 52858,
          "projectEmissionReductions": 0,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 52858
        }
      ],
      "totalBaselineEmissionReductions": 52858,
      "totalProjectEmissionReductions": 0,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 52858,
      "avgBaselineEmissionReductions": 52858,
      "avgProjectEmissionReductions": 0,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 52858
    },
    "executiveSummary": {
      "e_executiveSummary": "Lloyd'"'"'s Register Quality Assurance Limited performed an independent verification of the monitoring report for period 3 (1 January 2021 - 31 December 2024), confirming net emission reductions of 52858 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Chiba",
          "firstName": "Michiaki",
          "affliation": "Lloyd'"'"'s Register Quality Assurance Limited",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Niu",
          "firstName": "Stewart",
          "affliation": "Lloyd'"'"'s Register Quality Assurance Limited"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Measurement error in monitored data",
          "riskLevel": "Low",
          "justification": "Monitoring equipment meets industrial standard accuracy and calibration requirements.",
          "response": "Cross-checked monitored data during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2026-04-01)',
      "siteInspectionDurationEnd": '$(epoch 2026-04-01)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of monitoring period 3 data",
          "siteLocation": "10MW Solar Power Plant, Darkhan City",
          "teamMember": "Michiaki Chiba",
          "activityPerformedDate": '$(epoch 2026-04-01)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Bayarmaa",
          "firstName": "N.",
          "affliationName": "Solar Power International LLC",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "Michiaki Chiba",
          "date": '$(epoch 2026-04-01)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per Lloyd'"'"'s Register Quality Assurance Limited'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, Lloyd'"'"'s Register Quality Assurance Limited provides reasonable assurance that the emission reductions for 10MW Solar Power Project in Darkhan City, monitoring period 3, are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "Lloyd'"'"'s Register Quality Assurance Limited hereby certifies 52858 tCO2e of emission reductions for monitoring period 3 (1 January 2021 - 31 December 2024)."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "Solar Power International LLC",
        "title": "Monitoring Report - Monitoring Period 3",
        "referenceToTheDoc": "MN_AM003 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2026-04-01)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2026-04-01)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2026-04-01)'
  }
}')
log "Verification report submitted (doc id=$MN004_C3_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 52858 credits, cycle 3)..."
verify_doc "$MN004_C3_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits (cycle 3)"
sleep 4

log "--- MN006 cycle 2: 1 January 2021 - 31 December 2024, 90865 tCO2e ---"
MN006_C2_MON_START=$(epoch "2021-01-01")
MN006_C2_MON_END=$(epoch "2024-12-31")
log "Submitting monitoring report (cycle 2)..."
MN006_C2_MON_ID=$(add_and_capture_direct_id "$MN006_PD_TOKEN" '{
  "projectRefId": "'"$MN006_PROJECT_REF_ID"'",
  "documentType": "MONITORING",
  "data": {
    "projectDetails": {
      "bi_projectTitle": "Introduction of 15MW Solar Power System near New Airport",
      "bi_applicablePDDVersionNo": "1.0",
      "bi_completionDate": '$(epoch 2025-06-01)',
      "bi_duration": "1 January 2021 - 31 December 2024",
      "bi_projectDeveloper": "Tenuun Gerel Construction LLC",
      "bi_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "bi_achievedGHGReductions": "90865 tCO2e",
      "bi_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "bi_versionNoOfMR": "1",
      "bi_monitoringPeriodNo": "2",
      "bi_monitoringNoForMonitoringPeriod": "1",
      "bi_hostParty": "Mongolia",
      "bi_sectoralScope": "1 - Energy industries (renewable/non-renewable sources)",
      "bi_projectedGHGReductions": "approximately 17,578 tCO2e/year average (210,933 tCO2e total over the 12-year crediting period)"
    },
    "projectActivityDetails": {
      "pa_monitoringPurpose": "This report covers monitoring period 2 of the project.",
      "projectParticipants": [
        {
          "partiesInvolved": "Mongolia",
          "projectParticipants": [
            {
              "participant": "Tenuun Gerel Construction LLC"
            }
          ]
        }
      ],
      "pa_methodology": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "pa_creditingPeriodType": "Fixed crediting period",
      "pa_projectCreditingPeriod": '$(epoch 2019-07-06)',
      "pa_projectCreditingPeriodEndDate": '$(epoch 2030-12-31)',
      "locationDetailsOfProjectActivity": [
        {
          "locationOfProjectActivity": "15MW Solar Power System, Khushigiin Khundii near New Ulaanbaatar International Airport",
          "siteNo": "MN006-01",
          "province": "Tuv",
          "district": "Sergelen",
          "city": "Khushigiin Khundii, 4th bag",
          "geographicalLocationCoordinates": "47.6211,106.7233",
          "additionalDocuments": []
        }
      ]
    },
    "implementationOfProjectActivityDetails": {
      "io_descriptionOfPA": "The project continued operation as designed with no material deviations.",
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
      "do_descriptionOfMonitoringSystem": "Net electricity generated by the solar PV system is continuously measured via an electricity meter at the project site, with pyranometer monitoring of solar irradiance."
    },
    "dataAndParameterDetails": {
      "dp_dataParameter": "EGy - net electricity generated by the solar PV system",
      "dp_dataUnit": "MWh",
      "dp_description": "Net electricity generated by the solar PV system and supplied to the grid during the monitoring period.",
      "dp_sourceOfData": "Electricity meter at the project site",
      "dp_valueApplied": "Approximately 32,032 MWh (first monitoring period, derived from the 30,312 tCO2e reduction and grid emission factor)",
      "dp_choiceOfDataOrMeasurement": "Continuous metering via calibrated electricity meter",
      "dp_purposeOfData": "Calculation of baseline emission reductions",
      "dp_comments": "Grid emission factor (0.9464 tCO2/MWh) fixed at validation.",
      "dp_implementationOfSamplingPlan": "Not applicable - full metering, no sampling required."
    },
    "calcEmissionReductions": {
      "ce_baselineEmission": "Reference emissions for monitoring period 2 (1 January 2021 - 31 December 2024): 90865 tCO2e.",
      "ce_documentUpload": [],
      "ce_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "ce_leakage": "None.",
      "netGHGEmissionReductions": {
        "description": "Net GHG emission reductions calculated for monitoring period 2.",
        "yearlyGHGEmissionReductions": [
          {
            "vintage": '"$((MN006_C2_MON_END * 1000))"',
            "baselineEmissionReductions": 90865,
            "projectEmissionReductions": 0,
            "leakageEmissionReductions": 0,
            "netEmissionReductions": 90865
          }
        ],
        "totalBaselineEmissionReductions": 90865,
        "totalProjectEmissionReductions": 0,
        "totalLeakageEmissionReductions": 0,
        "totalNetEmissionReductions": 90865,
        "totalNumberOfCreditingYears": 1,
        "avgBaselineEmissionReductions": 90865,
        "avgProjectEmissionReductions": 0,
        "avgLeakageEmissionReductions": 0,
        "avgNetEmissionReductions": 90865
      },
      "item": "Net emission reductions (ERy)",
      "valueApplied": "approximately 17,578 tCO2e/year average (210,933 tCO2e total over the 12-year crediting period)",
      "actualValues": "90865 tCO2e (actual, monitoring period 2, 1 January 2021 - 31 December 2024)",
      "ce_remarks": "Monitoring period 2 of the project'"'"'s real, publicly-filed issuance history."
    },
    "appendix": {
      "appendix": "Supporting calibration/measurement records are attached.",
      "a_uploadDoc": [],
      "mrvSourced": false
    }
  }
}')
log "Monitoring report submitted (doc id=$MN006_C2_MON_ID)"
sleep 3
log "Approving monitoring report as IC..."
verify_doc "$MN006_C2_MON_ID" "$MN006_IC_TOKEN" "IC_APPROVED" "Monitoring verified (cycle 2)"
sleep 3
log "Submitting verification report (cycle 2, 90865 tCO2e)..."
MN006_C2_VER_ID=$(add_and_capture_direct_id "$MN006_IC_TOKEN" '{
  "projectRefId": "'"$MN006_PROJECT_REF_ID"'",
  "documentType": "VERIFICATION",
  "data": {
    "basicInformation": {
      "b_projectTitle": "Introduction of 15MW Solar Power System near New Airport",
      "b_scaleOfProject": "1",
      "b_monitoringPeriodDuration": "1 January 2021 - 31 December 2024",
      "b_completionDate": '$(epoch 2026-04-01)',
      "b_versionNoOfMonitoringReport": "1",
      "b_projectDeveloper": "Tenuun Gerel Construction LLC",
      "b_appliedMethodologies": "MN_AM003, Version 2.0, Grid connected solar PV power generation system",
      "b_conditionalSectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_unfccRefNo": "Not applicable - nationally registered under the Mongolia National Carbon Registry.",
      "b_versionNoOfVerificationReport": "1",
      "b_monitoringPeriodNo": "2",
      "b_creditingPeriod": "12 years",
      "b_hostParty": "Mongolia",
      "b_mandatorySectoralScopes": "1 - Energy industries (renewable/non-renewable sources)",
      "b_estimatedGHGEmissionReduction": "approximately 17,578 tCO2e/year average (210,933 tCO2e total over the 12-year crediting period)",
      "b_certfiedGHGReductions": 90865
    },
    "ghgProjectDescription": {
      "g_projectEmissions": "Zero - solar PV generation produces no direct project emissions.",
      "g_leakageEmission": "None.",
      "estimatedNetEmissionReductions": [
        {
          "vintage": '"$((MN006_C2_MON_END * 1000))"',
          "baselineEmissionReductions": 90865,
          "projectEmissionReductions": 0,
          "leakageEmissionReductions": 0,
          "netEmissionReductions": 90865
        }
      ],
      "totalBaselineEmissionReductions": 90865,
      "totalProjectEmissionReductions": 0,
      "totalLeakageEmissionReductions": 0,
      "totalNetEmissionReductions": 90865,
      "avgBaselineEmissionReductions": 90865,
      "avgProjectEmissionReductions": 0,
      "avgLeakageEmissionReductions": 0,
      "avgNetEmissionReductions": 90865
    },
    "executiveSummary": {
      "e_executiveSummary": "Japan Management Association performed an independent verification of the monitoring report for period 2 (1 January 2021 - 31 December 2024), confirming net emission reductions of 90865 tCO2e."
    },
    "verificationTeam": {
      "verificationTeamMembers": [
        {
          "role": "TL",
          "typeOfResource": "IR",
          "lastName": "Tanaka",
          "firstName": "K.",
          "affliation": "Japan Management Association",
          "documentReview": true,
          "onsiteInspections": false,
          "interviews": false,
          "verificationFindings": true
        }
      ],
      "technicalReviews": [
        {
          "role": "verifier",
          "typeOfResource": "IR",
          "lastName": "Sato",
          "firstName": "M.",
          "affliation": "Japan Management Association"
        }
      ]
    },
    "applicationOfMateriality": {
      "materialityTable": [
        {
          "riskThatCouldLead": "Measurement error in monitored data",
          "riskLevel": "Low",
          "justification": "Monitoring equipment meets industrial standard accuracy and calibration requirements.",
          "response": "Cross-checked monitored data during report review."
        }
      ],
      "am_considerationOfMaterialityTextBox": "A materiality threshold was applied; no material discrepancies were identified between reported and verified data."
    },
    "meansOfVerification": {
      "m_meansOfVerification": "Desk review of the monitoring report and supporting measurement data.",
      "siteInspectionDurationStart": '$(epoch 2026-04-01)',
      "siteInspectionDurationEnd": '$(epoch 2026-04-01)',
      "onSiteInspection": [
        {
          "activity": "Desk-based review of monitoring period 2 data",
          "siteLocation": "15MW Solar Power System, Khushigiin Khundii near New Ulaanbaatar International Airport",
          "teamMember": "K. Tanaka",
          "activityPerformedDate": '$(epoch 2026-04-01)'
        }
      ],
      "interviewees": [
        {
          "lastName": "Munkhbat",
          "firstName": "O.",
          "affliationName": "Tenuun Gerel Construction LLC",
          "subject": "Monitoring and measurement procedures",
          "teamMember": "K. Tanaka",
          "date": '$(epoch 2026-04-01)'
        }
      ],
      "samplingApproach": "Not applicable - full monitoring data reviewed.",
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
      "iq_internalQuality": "Internal technical review completed per Japan Management Association'"'"'s QMS procedures prior to report issuance."
    },
    "verificationOpinion": {
      "verificationOpinion": "Based on the process and procedure conducted, Japan Management Association provides reasonable assurance that the emission reductions for Introduction of 15MW Solar Power System near New Airport, monitoring period 2, are free of material errors and are a fair representation of the GHG data and information, and are prepared in line with the related JCM rules, procedure, guidelines, forms and other relevant documents."
    },
    "certificationStatement": {
      "cs_certificationStatement": "Japan Management Association hereby certifies 90865 tCO2e of emission reductions for monitoring period 2 (1 January 2021 - 31 December 2024)."
    },
    "appendix1Comments": "Competence of team members summarized below.",
    "appendix1Documents": [],
    "documentsReviewed": [
      {
        "author": "Tenuun Gerel Construction LLC",
        "title": "Monitoring Report - Monitoring Period 2",
        "referenceToTheDoc": "MN_AM003 Monitoring Spreadsheet",
        "provider": "Project Developer"
      }
    ],
    "farId": "N/A",
    "farIdDate": '$(epoch 2026-04-01)',
    "sectionNo": "N/A",
    "descriptionOfFAR": "No forward action requests were raised during this verification.",
    "projectParticipantResponse": "Not applicable - no finding of this type was raised.",
    "responseDate": '$(epoch 2026-04-01)',
    "documentationProvided": "Not applicable - no finding of this type was raised.",
    "doeAssesment": "Not applicable - no finding of this type was raised.",
    "doeDate": '$(epoch 2026-04-01)'
  }
}')
log "Verification report submitted (doc id=$MN006_C2_VER_ID)"
sleep 3
log "Approving verification report as DNA (this issues 90865 credits, cycle 2)..."
verify_doc "$MN006_C2_VER_ID" "$ROOT_TOKEN" "DNA_APPROVED" "Verification approved, issue credits (cycle 2)"
sleep 4
log ""
log "=== JCM real-data seed complete (6 projects, real multi-cycle history) ==="
log "MN005 total: 1 tCO2e (1 cycle)"
log "MN001 total: 307 tCO2e (3 cycles: 50 + 118 + 139)"
log "MN002 total: 637 tCO2e (3 cycles: 107 + 208 + 322)"
log "MN003 total: 104,069 tCO2e (3 cycles: 8,880 + 35,419 + 59,770)"
log "MN004 total: 106,622 tCO2e (3 cycles: 8,947 + 44,817 + 52,858)"
log "MN006 total: 121,177 tCO2e (2 cycles: 30,312 + 90,865)"

# documentManagement/add always stamps createdTime/updatedTime as "now"
# server-side (no override field exists in any request DTO), so every
# document/activity/audit-log timestamp above just reflects when this
# script happened to run. Backdate them to real/realistically-estimated
# historical dates so the Activity Timeline and Verification Phase Forms
# on the Project Details page show a real project history instead of a
# single seeding moment — see that script's docstring for real-vs-
# estimated details.
log ""
log "Backdating displayed timestamps to real/estimated historical dates..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
python3 "$SCRIPT_DIR/backdate-jcm-dates.py"

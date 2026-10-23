import { Body, Controller, Post, Query } from "@nestjs/common";

// Mongolia NCR demo: fake KHUR (ХУР — state information exchange system,
// ESB architecture, operated by the National Data Center since 2018)
// responder. Real KHUR lets government systems pull/verify data from other
// agencies' registries through one standardized bus rather than bespoke
// point-to-point integrations. Added as a candidate national integration
// after stakeholder review of the demo.
//
// Mongolia NCR demo Phase 5: wired into company self-registration
// (KhurExchangeService) to model the two named High-priority services from
// context/Technical Requirement EN (1).docx.md §1.6 — getLegalEntityInfo
// (WS100301, legal-status check) and getLegalEntityDirectorInfo (WS100302,
// director/authorized-signatory lookup, used to prefill the beneficial-
// owner field from Chapter 8.6.2.6). See docs/DEVELOPMENT_LOG.md Phase 5. Still a
// stand-in only, no real KHUR connection — advisory, never blocks
// registration. A real integration needs National Data Center access; see
// docs/HANDOVER.md (Known limitations).
//
// In-memory registry data, reset on container restart. Registry keys are
// illustrative (real KHUR exposes many agency-specific registries, not
// just company state registration); doesn't overlap with
// scripts/seed-demo-data.sh company taxIds (5010001-5010003), for the same
// reseed-safety reason as the other fake responders.
interface RegistryRecord {
  registeredName: string;
  status: "ACTIVE" | "SUSPENDED" | "NOT_FOUND";
  registeredDate: string;
}

interface DirectorRecord {
  registeredName: string;
}

// 5010020 is the organisation registered through the public form at
// /registerCompany in the documented demo (docs/STAKEHOLDER_DEMO_GUIDE_JCM.md;
// Taishir Green Energy State-Owned JSC). It has to be in this register for the
// demo to be truthful: the
// registry claims to verify the applicant's legal identity against the
// national business register and to retrieve, not accept as typed, the
// beneficial owner. With no record here the profile showed KHUR: NOT_FOUND —
// the same shape of defect as the public list's old Status column.
//
// The number is Taishir's taxId in scripts/seed-phase-a-jcm.sh (PD_TAX_ID),
// which is what the rest of the demo already carries for it. It is
// transparently a demo identifier in the 501xxxx series rather than a claim
// about a real company's real state registration — Taishir's actual state
// registration number appears in NONE of the MN007 source documents we hold
// (PDD, validation report, verification report, summary were all searched),
// and inventing one is exactly what JCM secretariat review objected to.
//
// 5010030 / Everyday Farm LLC below is an additional sample organisation, for
// registering a second company through the same form. The earlier sole entry,
// 5010099 / "Erdenet Solar LLC", was removed when the seed was repointed at
// real JCM projects.
//
// The director record is deliberately a value the applicant never enters on
// the form, so that "retrieved, not typed" is visible in the UI rather than
// merely asserted. UserService.create only copies it into
// company.beneficialOwnerInfo when the applicant left that field BLANK, so
// leave it blank when registering this organisation.
const registries: Record<string, Record<string, RegistryRecord>> = {
  stateRegistration: {
    "5010020": {
      registeredName: "Taishir Green Energy State-Owned JSC",
      status: "ACTIVE",
      // ILLUSTRATIVE DATE. It is the completion date of MN007 Validation
      // Report ver01.0, where CL02 records the entity under its current name
      // — the most defensible real date in our sources for "this name was on
      // the register by then". It is NOT a state registration date and is not
      // claimed as one. Deliberately not 2022-11-25: that is the plant's
      // start of operation, not a registration.
      registeredDate: "2026-04-02",
    },
    "5010030": {
      registeredName: "Everyday Farm LLC",
      status: "ACTIVE",
      registeredDate: "2021-06-08",
    },
  },
};

const legalEntityDirectors: Record<string, DirectorRecord> = {
  // 5010020 — Taishir Green Energy State-Owned JSC. The company profile shows
  // a beneficial owner the applicant never typed: with beneficialOwnerInfo
  // left blank on the form, UserService.create prefills it from here.
  //
  // THE FIELD NAME AND THE USE DIVERGE HERE — do not "correct" it back to a
  // person's name. The KHUR service is getLegalEntityDirectorInfo and the
  // interface is DirectorRecord, and a director is normally a person. But what
  // the registry stores the answer in is company.beneficialOwnerInfo, and what
  // the profile presents is beneficial ownership. For a state-owned
  // entity those genuinely differ: the director is a person, the beneficial
  // owner is the State. We are populating the beneficial-owner field.
  //
  // WHY "State of Mongolia". The owner's rule is: if the beneficial owner is
  // public information, show it; if it is not, blur it. Here it is public and
  // not by inference — the company's registered legal NAME is "Taishir Green
  // Energy State-Owned JSC", and that name is the very field
  // getLegalEntityInfo returns above. Recording the State as beneficial owner
  // asserts nothing the public register does not already say, so nothing needs
  // blurring.
  //
  // Two better-sourced-looking options were rejected:
  //   "Amartuvshin Duger" — impeccably sourced (MN007 validation and
  //     verification report interviewee lists, Taishir's Managing Director),
  //     but the applicant types "A. Duger" as ADMINISTRATOR on the same
  //     form. The retrieval then reads as the same name expanded, and
  //     "retrieved, not typed" is not apparent despite perfect data.
  //   "State Property Policy and Regulation Department" — would demonstrate
  //     the retrieval, but names a specific body that appears in no MN007 source
  //     document.
  //
  // Remember this service has NO source mount: `docker compose build
  // fake-external && docker compose up -d fake-external` (never bare `up -d`)
  // or the container keeps serving the old table and looks fine.
  "5010020": {
    registeredName: "State of Mongolia",
  },
  "5010030": {
    registeredName: "B. Batbayar",
  },
};

let failureMode = false;

@Controller("khur")
export class FakeKhurController {
  // Simulates a KHUR data-exchange query. `service` names the specific
  // KHUR service being called (getLegalEntityInfo / getLegalEntityDirectorInfo)
  // per the Technical Requirement's §1.6 catalog; `registry`/`id` select the
  // record the same way as before for backward compatibility.
  @Post("query")
  query(
    @Body() body: { service?: string; registry: string; id: string }
  ) {
    if (failureMode) {
      return {
        statusCode: 503,
        error: "Simulated KHUR outage — data exchange unavailable",
      };
    }
    const id = (body.id || "").trim();
    if (body.service === "getLegalEntityDirectorInfo") {
      return legalEntityDirectors[id] ?? { status: "NOT_FOUND" };
    }
    const registry = registries[body.registry];
    const record = registry?.[id];
    return record ?? { status: "NOT_FOUND" };
  }

  // Demo control, not part of the simulated external API surface.
  @Post("_admin/toggle-failure")
  toggleFailure(@Query("fail") fail: string) {
    failureMode = fail === "true";
    return { failureMode };
  }
}

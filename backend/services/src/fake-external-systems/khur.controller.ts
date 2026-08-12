import { Body, Controller, Post, Query } from "@nestjs/common";

// Mongolia NCR demo: fake KHUR (ХУР — state information exchange system,
// ESB architecture, operated by the National Data Center since 2018)
// responder. Real KHUR lets government systems pull/verify data from other
// agencies' registries through one standardized bus rather than bespoke
// point-to-point integrations. Raised as a candidate national integration
// during COP_UPDATES.md triage (item 8) — see docs/COP_UPDATES_RESPONSE.md.
//
// Mongolia NCR demo Phase 5: wired into company self-registration
// (KhurExchangeService) to model the two named High-priority services from
// context/Technical Requirement EN (1).docx.md §1.6 — getLegalEntityInfo
// (WS100301, legal-status check) and getLegalEntityDirectorInfo (WS100302,
// director/authorized-signatory lookup, used to prefill the beneficial-
// owner field from Chapter 8.6.2.6). See docs/PLAN.md Phase 5,
// docs/TODO_KHUR-DAN.md. Still a callable stand-in only, no real KHUR
// connection — advisory, never blocks registration.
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

const registries: Record<string, Record<string, RegistryRecord>> = {
  stateRegistration: {
    "5010099": {
      registeredName: "Erdenet Solar LLC",
      status: "ACTIVE",
      registeredDate: "2019-03-14",
    },
  },
};

const legalEntityDirectors: Record<string, DirectorRecord> = {
  "5010099": {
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

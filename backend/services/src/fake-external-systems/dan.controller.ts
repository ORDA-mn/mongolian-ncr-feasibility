import { Body, Controller, Post, Query } from "@nestjs/common";

// Mongolia NCR demo: fake DAN (ДАН — Танилт нэвтрэлтийн систем / national
// identity & authentication platform) responder — stands in for the real
// service documented at developer.sso.mn, operated by the National Data
// Center. DAN provides single sign-on for citizens/companies via digital
// signature or SMS one-time password, so a real integration would let the
// registry authenticate users without ever storing its own password. Raised
// as a candidate national integration during COP_UPDATES.md triage (item 1/
// item 8) — see docs/COP_UPDATES_RESPONSE.md. Not yet wired into the
// registration/login flow; this is a callable stand-in only, so a real
// integration can be scoped and demoed without a live DAN sandbox.
//
// In-memory registry of "known to DAN" registration numbers, reset on
// container restart. Deliberately doesn't overlap with any registration
// number used by scripts/seed-demo-data.sh, for the same reseed-safety
// reason as the KYC deny-list.
const knownRegistrations: Record<string, string> = {
  "УБ12345678": "Bat-Erdene Erdenechimeg",
  "УБ87654321": "Oyunaa Narantuya",
};

let failureMode = false;

@Controller("dan")
export class FakeDanController {
  // Simulates DAN's identity-verification call: given a citizen/company
  // registration number, confirms whether DAN has a matching identity on
  // file — the first step of digital-signature or OTP-based SSO.
  @Post("verify")
  verify(@Body() body: { registrationNumber: string }) {
    if (failureMode) {
      return {
        statusCode: 503,
        error: "Simulated DAN outage — identity verification unavailable",
      };
    }
    const name = knownRegistrations[(body.registrationNumber || "").trim()];
    return {
      verified: Boolean(name),
      name: name ?? undefined,
    };
  }

  // Demo control, not part of the simulated external API surface.
  @Post("_admin/toggle-failure")
  toggleFailure(@Query("fail") fail: string) {
    failureMode = fail === "true";
    return { failureMode };
  }
}

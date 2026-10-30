import { Body, Controller, Post } from "@nestjs/common";

// Mongolia NCR demo Phase 4.4: fake KYC sanctions screening API — stands
// in for report Module 1's KYC layer / §7.3's GASR legal-entity-register
// data source. In-memory deny-list only, reset on container restart.
//
// Deliberately does NOT include any name used by scripts/seed-demo-data.sh
// (checked against the seed script's orgs) — "Sanctioned Test Holdings
// LLC" is reserved as an obviously fictional name for live-demoing the
// FLAGGED path without ever affecting the reseed-and-verify pattern every
// phase relies on.
const denyList = ["sanctioned test holdings llc"];

@Controller("kyc")
export class FakeKycController {
  @Post("screen")
  screen(@Body() body: { name: string }) {
    const match = denyList.includes((body.name || "").trim().toLowerCase());
    return {
      match,
      matchedList: match ? "Simulated Consolidated Sanctions List" : undefined,
    };
  }
}

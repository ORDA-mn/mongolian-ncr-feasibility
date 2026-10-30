import { Body, Controller, Get, Post, Query } from "@nestjs/common";

// Mongolia NCR demo Phase 4.1: fake CAD Trust v2.0 responder — stands in
// for the real CAD Trust cross-registry API (report Section 5.3, Table
// 9.1 DC-2) so the CAD Trust sync surface on the CA Register page is
// clickable end-to-end. In-memory only, reset on container restart.
//
// Seeded with a couple of pre-existing "other registry" unit events so the
// registry-view demo panel shows a real cross-registry picture, not an
// empty list.
interface UnitEvent {
  eventId: string;
  eventType: "ISSUANCE" | "TRANSFER" | "RETIREMENT";
  serialNumber: string;
  projectRefId: string;
  quantityTco2e: number;
  sourceRegistry: string;
  receivedAt: number;
}

let unitEvents: UnitEvent[] = [
  {
    eventId: "seed-verra-0001",
    eventType: "ISSUANCE",
    serialNumber: "VCS-2314-2024-0001-0500",
    projectRefId: "VCS-2314",
    quantityTco2e: 12000,
    sourceRegistry: "Verra VCS Registry",
    receivedAt: Date.parse("2025-11-04T00:00:00Z"),
  },
  {
    eventId: "seed-goldstandard-0001",
    eventType: "ISSUANCE",
    serialNumber: "GS-9042-2025-0001-0300",
    projectRefId: "GS-9042",
    quantityTco2e: 8000,
    sourceRegistry: "Gold Standard Registry",
    receivedAt: Date.parse("2026-01-20T00:00:00Z"),
  },
];

let failureMode = false;

@Controller("cadtrust")
export class FakeCadTrustController {
  // Simulates POST to CAD Trust v2.0's unit-event ingestion endpoint.
  // Mongolia's NCR calls this on each CA entry confirmation.
  @Post("unit-events")
  receiveUnitEvent(
    @Body()
    body: {
      eventType: "ISSUANCE" | "TRANSFER" | "RETIREMENT";
      serialNumber: string;
      projectRefId: string;
      quantityTco2e: number;
    }
  ) {
    if (failureMode) {
      return {
        statusCode: 503,
        error: "Simulated CAD Trust v2.0 outage — sync unavailable",
      };
    }
    const event: UnitEvent = {
      eventId: `mn-${Date.now()}`,
      eventType: body.eventType,
      serialNumber: body.serialNumber,
      projectRefId: body.projectRefId,
      quantityTco2e: body.quantityTco2e,
      sourceRegistry: "Mongolia NCR",
      receivedAt: Date.now(),
    };
    unitEvents.push(event);
    return { accepted: true, eventId: event.eventId };
  }

  // Simulates CAD Trust's cross-registry view — what a real deduplication
  // query against 12 connected registries would return.
  @Get("registry-view")
  registryView() {
    return { events: unitEvents };
  }

  // Demo control, not part of the simulated external API surface: flips
  // the responder into a simulated outage so the CA Register page's
  // "Retry Sync" / failed-state UI has something real to demo, matching
  // the report's own documented open risk (no fallback procedure defined
  // for a CAD Trust sync failure — Section 9.4.1).
  @Post("_admin/toggle-failure")
  toggleFailure(@Query("fail") fail: string) {
    failureMode = fail === "true";
    return { failureMode };
  }
}

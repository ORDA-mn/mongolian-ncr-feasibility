import { Controller, Get } from "@nestjs/common";

// Mongolia NCR demo Phase 4.3: fake NDC tracking + GHG inventory data
// feed — stands in for report §7.1's "NDC 3.0 Sectoral Targets" and
// "National GHG Inventory" domestic data sources, and Art. 8.24-25 (NDC/
// GHG Inventory Linkage). Grouped into one controller since both are
// read-only feeds into the same NdcHeadroomRegisterEntity the CA module
// (Phase 2) already exposes, with no distinct hook point of their own.
// In-memory only, reset on container restart.
@Controller("ndc-ghg")
export class FakeNdcGhgController {
  // Report §7.1: "NDC 3.0 Sectoral Targets... Target values entered as
  // fixed configuration parameters in NCR database." Real NDC 3.0 figures
  // (Government Resolution No. 91, 10 September 2025).
  @Get("ndc-sectoral-targets")
  ndcSectoralTargets() {
    return {
      source: "MECC NDC Tracking Framework",
      ndcTargetTco2e: 56_600_000,
      domesticReserveRingFenceTco2e: 24_700_000,
      sectors: [
        { sector: "Energy", targetTco2e: 32_000_000 },
        { sector: "AFOLU", targetTco2e: 14_500_000 },
        { sector: "Transport", targetTco2e: 6_100_000 },
        { sector: "Industry (IPPU)", targetTco2e: 2_600_000 },
        { sector: "Waste", targetTco2e: 1_400_000 },
      ],
    };
  }

  // Report §7.1: "National GHG Inventory (UNFCCC submissions)... Annual
  // time-series from 1990."
  @Get("ghg-inventory-baseline")
  ghgInventoryBaseline() {
    return {
      source: "MECC / NAMEM National GHG Inventory",
      baselineYear: 2015,
      baselineTco2e: 89_400_000,
      lastSubmissionYear: 2025,
    };
  }
}

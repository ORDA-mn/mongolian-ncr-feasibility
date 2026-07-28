import { Body, Controller, Get, Param, Post, Query } from "@nestjs/common";

// Mongolia NCR demo Phase 4.2: fake JCM/JCMA bilateral API responder —
// stands in for the report's Section 6 connector (Table 6.2's four data
// flows) so the International Transfers accept flow is clickable
// end-to-end against a simulated JCM Secretariat. In-memory only, reset on
// container restart.
let failureMode = false;
let confirmationSeq = 0;

const seededActivities: Record<string, { status: string; doeAccredited: boolean }> = {
  "JCM-MN-0001": { status: "Registered", doeAccredited: true },
};

@Controller("jcm")
export class FakeJcmController {
  // Table 6.2: "Credit Issuance Notification" — POST /issuances
  @Post("issuances")
  issuances(@Body() body: any) {
    if (failureMode) {
      return { statusCode: 503, error: "Simulated JCM Secretariat outage" };
    }
    return {
      accepted: true,
      confirmationRef: `JCM-ISS-${Date.now()}-${++confirmationSeq}`,
      recordedBy: "JCM Secretariat (METI)",
    };
  }

  // Table 6.2: "ITMO Transfer Record" — POST /transfers, the primary
  // bilateral accounting record. Called synchronously from
  // CreditTransactionsManagementService.internationalTransferAction's
  // ACCEPT path before the real ledger write.
  @Post("transfers")
  transfers(@Body() body: any) {
    if (failureMode) {
      return { statusCode: 503, error: "Simulated JCM Secretariat outage" };
    }
    return {
      accepted: true,
      confirmationRef: `JCM-TRF-${Date.now()}-${++confirmationSeq}`,
      recordedInArticle62Account: true,
    };
  }

  // Table 6.2: "CA Confirmation" — POST /corresponding-adjustments
  @Post("corresponding-adjustments")
  correspondingAdjustments(@Body() body: any) {
    if (failureMode) {
      return { statusCode: 503, error: "Simulated JCM Secretariat outage" };
    }
    return {
      accepted: true,
      confirmationRef: `JCM-CA-${Date.now()}-${++confirmationSeq}`,
    };
  }

  // Table 6.2: "Activity Status Query" — GET /activities/{jcm_project_id}
  @Get("activities/:jcmProjectId")
  activityStatus(@Param("jcmProjectId") jcmProjectId: string) {
    return (
      seededActivities[jcmProjectId] ?? {
        status: "Unknown",
        doeAccredited: false,
      }
    );
  }

  // Demo control, not part of the simulated external API surface — see
  // cadtrust.controller.ts's identical convention.
  @Post("_admin/toggle-failure")
  toggleFailure(@Query("fail") fail: string) {
    failureMode = fail === "true";
    return { failureMode };
  }
}

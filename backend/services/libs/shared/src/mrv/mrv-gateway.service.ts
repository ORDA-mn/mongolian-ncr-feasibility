import { Injectable, Logger } from "@nestjs/common";
import { ConfigService } from "@nestjs/config";
import axios from "axios";

// Mongolia NCR demo Phase 4.5: One-Way Cryptographic MRV Ingestion
// Gateway (report §7.1, ADB National MRV Framework Output) — see
// docs/DEVELOPMENT_LOG.md Phase 4.5. Called from DocumentManagementService.addDocument's
// MONITORING branch, only when the submitter flags the report as
// ADB-MRV-sourced (newDoc.content.mrvSourced) — most monitoring reports
// in this demo don't originate from that framework, so this is a
// verification status attached to the report, not a new approval gate.
@Injectable()
export class MrvGatewayService {
  constructor(
    private readonly configService: ConfigService,
    private readonly logger: Logger
  ) {}

  async verifyMonitoringReport(payload: string): Promise<{
    verified: boolean | null;
    source: string | null;
    checkedAt: number;
  }> {
    if (!this.configService.get("fakeExternal.mrvEnable")) {
      return { verified: null, source: null, checkedAt: Date.now() };
    }
    const baseUrl = this.configService.get("fakeExternal.baseUrl");
    try {
      // Demo-only: the fake gateway both signs (standing in for ADB's
      // real HSM signer, which doesn't exist yet) and verifies. A real
      // deployment only ever calls /verify against a signature ADB
      // already attached to the inbound feed.
      const signResp = await axios.post(`${baseUrl}/mrv/sign`, { payload });
      const verifyResp = await axios.post(`${baseUrl}/mrv/verify`, {
        payload,
        signature: signResp.data.signature,
      });
      return {
        verified: !!verifyResp.data?.verified,
        source: "ADB National MRV Framework (simulated)",
        checkedAt: Date.now(),
      };
    } catch (ex) {
      this.logger.warn(`MRV gateway verification failed: ${ex.message}`);
      return {
        verified: false,
        source: "ADB National MRV Framework (simulated)",
        checkedAt: Date.now(),
      };
    }
  }
}

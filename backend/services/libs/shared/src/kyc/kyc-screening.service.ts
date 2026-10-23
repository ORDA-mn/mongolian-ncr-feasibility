import { Injectable, Logger } from "@nestjs/common";
import { ConfigService } from "@nestjs/config";
import axios from "axios";
import { KycStatus } from "../entities/company.entity";

// Mongolia NCR demo Phase 4.4: KYC sanctions screening (report Module 1
// KYC layer, §7.3 GASR legal-entity-register data source) — see
// docs/DEVELOPMENT_LOG.md Phase 4.4. Screened once at org registration
// (UserService.create), never blocks registration itself: this call
// records CLEAR/FLAGGED for display, matching the report's own framing of
// KYC as a screening layer, not the blocking gate implemented elsewhere
// (Tier 3/Tier 4 sign-off) in this demo.
@Injectable()
export class KycScreeningService {
  constructor(
    private readonly configService: ConfigService,
    private readonly logger: Logger
  ) {}

  async screen(companyName: string): Promise<{
    kycStatus: KycStatus;
    kycScreenedAt: number;
  }> {
    if (!this.configService.get("fakeExternal.kycEnable")) {
      return { kycStatus: KycStatus.CLEAR, kycScreenedAt: Date.now() };
    }
    const baseUrl = this.configService.get("fakeExternal.baseUrl");
    try {
      const resp = await axios.post(`${baseUrl}/kyc/screen`, {
        name: companyName,
      });
      return {
        kycStatus: resp.data?.match ? KycStatus.FLAGGED : KycStatus.CLEAR,
        kycScreenedAt: Date.now(),
      };
    } catch (ex) {
      this.logger.warn(
        `KYC screening call failed for "${companyName}": ${ex.message} — defaulting to CLEAR (screening is advisory, not a registration gate).`
      );
      return { kycStatus: KycStatus.CLEAR, kycScreenedAt: Date.now() };
    }
  }
}

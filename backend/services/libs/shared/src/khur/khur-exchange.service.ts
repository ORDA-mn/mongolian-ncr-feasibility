import { Injectable, Logger } from "@nestjs/common";
import { ConfigService } from "@nestjs/config";
import axios from "axios";

// Mongolia NCR demo Phase 5: KHUR (ХУР — state information exchange
// system, ESB architecture, operated by the National Data Center) legal-
// entity lookups — see docs/PLAN.md Phase 5, docs/TODO_KHUR-DAN.md, and
// context/Technical Requirement EN (1).docx.md §1.6, which names these two
// services explicitly among 22 KHUR service codes, both High priority:
// getLegalEntityInfo (WS100301) and getLegalEntityDirectorInfo (WS100302).
// Queried once at org registration (UserService.create), same non-blocking,
// advisory shape as KycScreeningService — never blocks registration.
@Injectable()
export class KhurExchangeService {
  constructor(
    private readonly configService: ConfigService,
    private readonly logger: Logger
  ) {}

  // WS100301 — legal-status/state-registration check.
  async getLegalEntityInfo(taxId: string): Promise<{
    khurStatus: string;
    khurCheckedAt: number;
  }> {
    if (!this.configService.get("fakeExternal.khurEnable") || !taxId) {
      return { khurStatus: "NOT_FOUND", khurCheckedAt: Date.now() };
    }
    const baseUrl = this.configService.get("fakeExternal.baseUrl");
    try {
      const resp = await axios.post(`${baseUrl}/khur/query`, {
        service: "getLegalEntityInfo",
        registry: "stateRegistration",
        id: taxId,
      });
      return {
        khurStatus: resp.data?.status ?? "NOT_FOUND",
        khurCheckedAt: Date.now(),
      };
    } catch (ex) {
      this.logger.warn(
        `KHUR getLegalEntityInfo call failed for taxId "${taxId}": ${ex.message} — defaulting to NOT_FOUND (advisory, not a registration gate).`
      );
      return { khurStatus: "NOT_FOUND", khurCheckedAt: Date.now() };
    }
  }

  // WS100302 — director/authorized-signatory lookup, used to prefill the
  // beneficial-owner field (Chapter 8.6.2.6) when the applicant left it
  // blank.
  async getLegalEntityDirectorInfo(
    taxId: string
  ): Promise<{ directorInfo: string | null }> {
    if (!this.configService.get("fakeExternal.khurEnable") || !taxId) {
      return { directorInfo: null };
    }
    const baseUrl = this.configService.get("fakeExternal.baseUrl");
    try {
      const resp = await axios.post(`${baseUrl}/khur/query`, {
        service: "getLegalEntityDirectorInfo",
        registry: "legalEntityDirectors",
        id: taxId,
      });
      return { directorInfo: resp.data?.registeredName ?? null };
    } catch (ex) {
      this.logger.warn(
        `KHUR getLegalEntityDirectorInfo call failed for taxId "${taxId}": ${ex.message} — defaulting to null (advisory, not a registration gate).`
      );
      return { directorInfo: null };
    }
  }
}

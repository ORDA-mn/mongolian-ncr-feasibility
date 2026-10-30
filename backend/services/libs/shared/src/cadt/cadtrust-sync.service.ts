import { Injectable, Logger } from "@nestjs/common";
import { ConfigService } from "@nestjs/config";
import axios from "axios";
import { CadTrustSyncStatus } from "../entities/ca-register.entity";

// Mongolia NCR demo Phase 4.1: CAD Trust sync against the fake responder
// (backend/services/src/fake-external-systems/cadtrust.controller.ts) —
// see docs/DEVELOPMENT_LOG.md Phase 4.1. Deliberately a fresh service, not an extension of
// cadt.api.service.ts: that existing client is wired entirely against the
// dead legacy `Programme` entity (programmeRepo, Programme.cadtId) rather
// than the real ProjectEntity/CreditBlocksEntity/CaRegisterEntity system —
// see docs/DEVELOPMENT_LOG.md's Phase 4 correction note. Only its config-gated axios
// wrapper *shape* is reused here, not its methods.
//
// Called from CaService.reconcileEntry() right after a CaRegisterEntity
// flips PENDING_APPROVAL -> CONFIRMED — fire-and-log, not blocking: a sync
// failure must never reopen or reverse an already-confirmed CA entry. This
// matches the report's own Phase 1 "manual reconciliation" framing for CAD
// Trust (Section 5.4), as distinct from DC-3's blocking transfer-
// authorization semantics, which stays in ca.service.ts's ring-fence check.
@Injectable()
export class CadTrustSyncService {
  constructor(private readonly configService: ConfigService, private readonly logger: Logger) {}

  async syncUnitEvent(params: {
    eventType: "ISSUANCE" | "TRANSFER" | "RETIREMENT";
    serialNumber: string;
    projectRefId: string;
    quantityTco2e: number;
  }): Promise<{ status: CadTrustSyncStatus; syncedAt: number }> {
    if (!this.configService.get("fakeExternal.cadTrustEnable")) {
      return { status: CadTrustSyncStatus.PENDING, syncedAt: Date.now() };
    }

    const baseUrl = this.configService.get("fakeExternal.baseUrl");
    try {
      const resp = await axios.post(`${baseUrl}/cadtrust/unit-events`, params);
      if (resp.data?.accepted) {
        return { status: CadTrustSyncStatus.SYNCED, syncedAt: Date.now() };
      }
      this.logger.warn(
        `CAD Trust sync rejected for ${params.serialNumber}: ${JSON.stringify(resp.data)}`
      );
      return { status: CadTrustSyncStatus.FAILED, syncedAt: Date.now() };
    } catch (ex) {
      this.logger.warn(
        `CAD Trust sync failed for ${params.serialNumber}: ${ex.message}`
      );
      return { status: CadTrustSyncStatus.FAILED, syncedAt: Date.now() };
    }
  }
}

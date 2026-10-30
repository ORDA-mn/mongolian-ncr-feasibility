import { Injectable, Logger } from "@nestjs/common";
import { ConfigService } from "@nestjs/config";
import { InjectRepository } from "@nestjs/typeorm";
import { Repository } from "typeorm";
import axios from "axios";
import { JcmSyncEntity, JcmSyncStatus } from "../entities/jcm-sync.entity";

// Mongolia NCR demo Phase 4.2: JCM/JCMA bilateral connector (feasibility
// report Section 6) — see docs/DEVELOPMENT_LOG.md Phase 4.2. Calls the fake JCM responder
// (backend/services/src/fake-external-systems/jcm.controller.ts) exactly
// the way report Section 6.1 describes the real connector: synchronous,
// outbound-only, "no ITMO transfer is recorded as complete in Mongolia's
// sovereign ledger until the JCM API endpoint returns a 2xx confirmation
// response" -- EXCEPT that a failure never blocks the sovereign ledger
// write itself (the report's own fallback: "Mongolia's sovereign record
// is not held hostage to a bilateral partner's system availability"). The
// caller (CreditTransactionsManagementService) proceeds with the ledger
// write regardless of the result here; this service only records which
// outcome occurred, in the dedicated JcmSyncEntity side table.
@Injectable()
export class JcmApiService {
  constructor(
    private readonly configService: ConfigService,
    private readonly logger: Logger,
    @InjectRepository(JcmSyncEntity)
    private readonly jcmSyncRepo: Repository<JcmSyncEntity>
  ) {}

  async recordTransfer(params: {
    transactionId: string;
    projectRefId: string;
    creditBlockId: string;
    quantityTco2e: number;
  }): Promise<JcmSyncEntity> {
    let status: JcmSyncStatus;
    let jcmConfirmationRef: string | undefined;

    if (!this.configService.get("fakeExternal.jcmEnable")) {
      status = JcmSyncStatus.PENDING_BILATERAL_CONFIRMATION;
    } else {
      const baseUrl = this.configService.get("fakeExternal.baseUrl");
      try {
        const resp = await axios.post(`${baseUrl}/jcm/transfers`, {
          transactionId: params.transactionId,
          projectRefId: params.projectRefId,
          creditBlockId: params.creditBlockId,
          quantityTco2e: params.quantityTco2e,
        });
        if (resp.data?.accepted) {
          status = JcmSyncStatus.CONFIRMED;
          jcmConfirmationRef = resp.data.confirmationRef;
        } else {
          this.logger.warn(
            `JCM transfer record rejected for transaction ${params.transactionId}: ${JSON.stringify(resp.data)}`
          );
          status = JcmSyncStatus.PENDING_BILATERAL_CONFIRMATION;
        }
      } catch (ex) {
        this.logger.warn(
          `JCM transfer record failed for transaction ${params.transactionId}: ${ex.message} — recording sovereign ledger write with status PENDING_BILATERAL_CONFIRMATION for manual reconciliation.`
        );
        status = JcmSyncStatus.PENDING_BILATERAL_CONFIRMATION;
      }
    }

    const entry = this.jcmSyncRepo.create({
      transactionId: params.transactionId,
      projectRefId: params.projectRefId,
      creditBlockId: params.creditBlockId,
      quantityTco2e: params.quantityTco2e,
      status,
      jcmConfirmationRef,
    });
    await this.jcmSyncRepo.save(entry);
    return entry;
  }

  async getByTransactionId(transactionId: string) {
    return this.jcmSyncRepo.findOne({ where: { transactionId } });
  }
}

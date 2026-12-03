import { HttpException, HttpStatus, Injectable } from "@nestjs/common";
import { ConfigService } from "@nestjs/config";
import { InjectRepository } from "@nestjs/typeorm";
import { Repository } from "typeorm";
import axios from "axios";
import {
  CaRegisterEntity,
  CaEntryStatus,
  CaDirection,
} from "../entities/ca-register.entity";
import { CadTrustSyncService } from "../cadt/cadtrust-sync.service";
import {
  NdcHeadroomRegisterEntity,
  NDC_HEADROOM_SINGLETON_PERIOD_ID,
} from "../entities/ndc-headroom-register.entity";
import { ApprovalGateService } from "../approval-gate/approval-gate.service";
import { ApprovalGateTargetType } from "../entities/approval.gate.entity";
import { Company } from "../entities/company.entity";
import { User } from "../entities/user.entity";
import { Designation } from "../enum/designation.enum";
import { registryMessage } from "../util/registry-message";

// Mongolia NCR demo: Corresponding Adjustment (CA) module (feasibility
// report Section 5) — see docs/DEVELOPMENT_LOG.md Phase 2/3. Implements the report's
// non-bypassable ring-fence blocking exception: evaluateAndRegisterCaDebit
// is called synchronously from
// CreditTransactionsManagementService.internationalTransferAction's
// ACCEPT path, BEFORE the real ledger write, so a breach genuinely
// blocks the accept rather than being recorded as a best-effort side
// effect afterward.
//
// Tier 4 dual-signature confirmation reuses Phase 1's ApprovalGateService
// (targetType CA_ENTRY) rather than adding a second sign-off mechanism.
// Since ApprovalGateService has no completion callback, confirmation is
// reconciled lazily on read: every PENDING_APPROVAL entry's gate status
// is checked each time the register/headroom is listed, and flipped to
// CONFIRMED (crediting the headroom debit) the moment both signatures are
// in. This keeps Phase 1's approval-gate code completely untouched.
//
// Legal basis for the ring-fence (corrected 2026-08-14 against the enacted
// Climate Change Law of 2 July 2026, context/Climate Law last.pdf): the
// Phase 2 technical report §8.1 cites Climate Law Art. 14.2 as requiring a domestic NDC
// reserve, but enacted Art. 14.2 says close to the opposite — that NO
// corresponding adjustment is made for outcomes not authorized for
// international transfer. It is a scope limit on when a CA applies, not a
// reserve provision. What this blocking exception actually enforces:
//   - Climate Law Art. 29.1 — transferring abroad credits counted toward
//     the NDC target, without an Art. 8.3 authorization determination, is
//     prohibited.
//   - Draft NCR Reg. §8.15.1/§8.15.4 — units placed in the Government
//     account to safeguard NDC implementation may not be transferred,
//     closed, cancelled or used for voluntary-market claims.
// (§8.14's Reserve account is a separate, permanence/reversal buffer with
// its own percentage under §8.14.3. This module models the §8.15 NDC
// ring-fence only; the two are not the same reserve.)
//
// Both defaults below are ILLUSTRATIVE and editable at runtime, not
// sourced figures. The report is internally inconsistent about them: it
// gives the ring-fence as 17.15 MtCO2eq in §5.1/§7.1/§9.4.2 and as
// 24.7 MtCO2eq in §8.1/Table 9.1/§12.1, and footnote 7 derives 17.15 as
// the headroom AVAILABLE for transfer while §5.1 uses the same number as
// the NON-transferable reserve. Footnote 7 also identifies 56.6 MtCO2eq
// as the 2030 BAU cap, not a target (target ≈39.5 MtCO2eq after the 30.3%
// unconditional reduction) — so the "2035 target" label these carried
// until now was wrong on both counts. Reconcile against NDC 3.0
// (Government Resolution No. 91, 10 September 2025) before these are
// presented as anything but prototype parameters.
const DEFAULT_NDC_TARGET_TCO2E = 56_600_000; // illustrative — report §5.1 figure, provenance unreconciled (see above)
const DEFAULT_RING_FENCE_TCO2E = 24_700_000; // illustrative — report §8.1/Table 9.1 figure, contradicted by 17.15M in §5.1/§9.4.2

@Injectable()
export class CaService {
  constructor(
    @InjectRepository(CaRegisterEntity)
    private readonly caRegisterRepo: Repository<CaRegisterEntity>,
    @InjectRepository(NdcHeadroomRegisterEntity)
    private readonly headroomRepo: Repository<NdcHeadroomRegisterEntity>,
    private readonly approvalGateService: ApprovalGateService,
    private readonly cadTrustSyncService: CadTrustSyncService,
    private readonly configService: ConfigService
  ) {}

  private async getOrCreateHeadroom(): Promise<NdcHeadroomRegisterEntity> {
    let headroom = await this.headroomRepo.findOneBy({
      periodId: NDC_HEADROOM_SINGLETON_PERIOD_ID,
    });
    if (!headroom) {
      headroom = this.headroomRepo.create({
        periodId: NDC_HEADROOM_SINGLETON_PERIOD_ID,
        ndcTargetTco2e: DEFAULT_NDC_TARGET_TCO2E,
        domesticReserveRingFenceTco2e: DEFAULT_RING_FENCE_TCO2E,
        totalCaDebitsTco2e: 0,
      });
      await this.headroomRepo.save(headroom);
    }
    return headroom;
  }

  // Other in-flight CA entries (accepted but not yet CA-signed off) have
  // already claimed headroom and must count against it — otherwise several
  // transfers accepted in the same PENDING_APPROVAL window can each
  // individually pass the ring-fence check while jointly breaching it,
  // since totalCaDebitsTco2e only credits on CA sign-off (reconcileEntry).
  // CA entries have no reject/cancel path (see CaEntryStatus), so every
  // PENDING_APPROVAL entry is guaranteed to eventually become CONFIRMED
  // and is safe to reserve against now.
  private async getPendingDebitsTco2e(): Promise<number> {
    const { sum } = await this.caRegisterRepo
      .createQueryBuilder("ca")
      .select("COALESCE(SUM(ca.caQuantityTco2e), 0)", "sum")
      .where("ca.status = :status", { status: CaEntryStatus.PENDING_APPROVAL })
      .getRawOne<{ sum: string }>();
    return Number(sum);
  }

  private toHeadroomResponse(
    headroom: NdcHeadroomRegisterEntity,
    pendingDebitsTco2e: number
  ) {
    const remaining =
      Number(headroom.ndcTargetTco2e) -
      Number(headroom.totalCaDebitsTco2e) -
      pendingDebitsTco2e;
    return {
      periodId: headroom.periodId,
      ndcTargetTco2e: Number(headroom.ndcTargetTco2e),
      domesticReserveRingFenceTco2e: Number(
        headroom.domesticReserveRingFenceTco2e
      ),
      totalCaDebitsTco2e: Number(headroom.totalCaDebitsTco2e),
      pendingCaDebitsTco2e: pendingDebitsTco2e,
      remainingHeadroomTco2e: remaining,
      availableForTransferTco2e:
        remaining - Number(headroom.domesticReserveRingFenceTco2e),
      lastUpdatedTimestamp: headroom.lastUpdatedTimestamp,
      lastSyncedAt: headroom.lastSyncedAt,
      syncSource: headroom.syncSource,
    };
  }

  // Reconciles a single PENDING_APPROVAL entry against its approval gate,
  // flipping it to CONFIRMED (and crediting the headroom debit) if both
  // signatures are in. Returns the (possibly updated) entry.
  private async reconcileEntry(
    entry: CaRegisterEntity,
    headroom: NdcHeadroomRegisterEntity
  ): Promise<CaRegisterEntity> {
    if (entry.status !== CaEntryStatus.PENDING_APPROVAL) {
      return entry;
    }
    const gateStatus = await this.approvalGateService.getStatus(
      ApprovalGateTargetType.CA_ENTRY,
      entry.caEventId
    );
    if (gateStatus.ready) {
      entry.status = CaEntryStatus.CONFIRMED;
      await this.caRegisterRepo.save(entry);
      headroom.totalCaDebitsTco2e =
        Number(headroom.totalCaDebitsTco2e) + Number(entry.caQuantityTco2e);
      await this.headroomRepo.save(headroom);
      // Fire-and-log CAD Trust sync — never blocks or reverses the CA
      // entry that has just become final. See cadtrust-sync.service.ts.
      await this.syncToCadTrust(entry);
    }
    return entry;
  }

  private async syncToCadTrust(entry: CaRegisterEntity): Promise<void> {
    const result = await this.cadTrustSyncService.syncUnitEvent({
      eventType: "TRANSFER",
      serialNumber: entry.creditBlockId,
      projectRefId: entry.projectRefId,
      quantityTco2e: Number(entry.caQuantityTco2e),
    });
    entry.cadTrustSyncStatus = result.status;
    entry.cadTrustSyncedAt = result.syncedAt;
    await this.caRegisterRepo.save(entry);
  }

  // Backs the CA Register page's "Retry Sync" action on FAILED rows.
  async retryCadTrustSync(caEventId: string) {
    const entry = await this.caRegisterRepo.findOneBy({ caEventId });
    if (!entry || entry.status !== CaEntryStatus.CONFIRMED) {
      throw new HttpException(
        registryMessage(
          "ca.onlyConfirmedResync",
          "Only a CONFIRMED CA entry can be re-synced to CAD Trust"
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    await this.syncToCadTrust(entry);
    return entry;
  }

  async listRegister() {
    const headroom = await this.getOrCreateHeadroom();
    const entries = await this.caRegisterRepo.find({
      order: { caTimestamp: "DESC" },
    });
    const reconciled = [];
    for (const entry of entries) {
      reconciled.push(await this.reconcileEntry(entry, headroom));
    }
    return reconciled.map((entry) => ({
      caEventId: entry.caEventId,
      projectRefId: entry.projectRefId,
      projectName: entry.projectName,
      creditBlockId: entry.creditBlockId,
      caQuantityTco2e: Number(entry.caQuantityTco2e),
      caDirection: entry.caDirection,
      receivingPartyIso: entry.receivingPartyIso,
      fromCompanyName: entry.fromCompanyName,
      organizationName: entry.organizationName,
      status: entry.status,
      caTimestamp: entry.caTimestamp,
      cadTrustSyncStatus: entry.cadTrustSyncStatus,
      cadTrustSyncedAt: entry.cadTrustSyncedAt,
    }));
  }

  async getHeadroom() {
    const headroom = await this.getOrCreateHeadroom();
    // Reconcile any pending entries first so the figures shown are current.
    const pending = await this.caRegisterRepo.find({
      where: { status: CaEntryStatus.PENDING_APPROVAL },
    });
    for (const entry of pending) {
      await this.reconcileEntry(entry, headroom);
    }
    const refreshed = await this.getOrCreateHeadroom();
    const pendingDebits = await this.getPendingDebitsTco2e();
    return this.toHeadroomResponse(refreshed, pendingDebits);
  }

  async updateHeadroom(
    user: User,
    ndcTargetTco2e?: number,
    domesticReserveRingFenceTco2e?: number
  ) {
    if (
      user.designation !== Designation.AUTHORITY_PRIMARY &&
      user.designation !== Designation.AUTHORITY_SECONDARY
    ) {
      throw new HttpException(
        registryMessage(
          "ca.onlyAuthorityUpdate",
          "Only Registry Authority (Primary/Secondary) users can update the NDC headroom configuration"
        ),
        HttpStatus.FORBIDDEN
      );
    }
    const headroom = await this.getOrCreateHeadroom();
    if (ndcTargetTco2e !== undefined) {
      headroom.ndcTargetTco2e = ndcTargetTco2e;
    }
    if (domesticReserveRingFenceTco2e !== undefined) {
      headroom.domesticReserveRingFenceTco2e = domesticReserveRingFenceTco2e;
    }
    await this.headroomRepo.save(headroom);
    return this.toHeadroomResponse(headroom, await this.getPendingDebitsTco2e());
  }

  // Phase 4.3: fetches NDC 3.0 sectoral targets from the fake NDC
  // tracking/GHG inventory responder and populates the same fields
  // updateHeadroom edits manually — a second provenance for the same
  // config, not a parallel data model. The manual editor stays available
  // (still the only way to demo the ring-fence block at realistic demo
  // credit scale — see Phase 2).
  async syncFromNdcTracking(user: User) {
    if (
      user.designation !== Designation.AUTHORITY_PRIMARY &&
      user.designation !== Designation.AUTHORITY_SECONDARY
    ) {
      throw new HttpException(
        registryMessage(
          "ca.onlyAuthoritySync",
          "Only Registry Authority (Primary/Secondary) users can sync the NDC headroom configuration"
        ),
        HttpStatus.FORBIDDEN
      );
    }
    const baseUrl = this.configService.get("fakeExternal.baseUrl");
    const resp = await axios.get(`${baseUrl}/ndc-ghg/ndc-sectoral-targets`);
    const headroom = await this.getOrCreateHeadroom();
    headroom.ndcTargetTco2e = resp.data.ndcTargetTco2e;
    headroom.domesticReserveRingFenceTco2e =
      resp.data.domesticReserveRingFenceTco2e;
    headroom.lastSyncedAt = Date.now();
    headroom.syncSource = resp.data.source;
    await this.headroomRepo.save(headroom);
    return this.toHeadroomResponse(headroom, await this.getPendingDebitsTco2e());
  }

  // Called synchronously from internationalTransferAction's ACCEPT path,
  // BEFORE the real ledger write. Throws (blocking the accept) if the
  // ring-fence would be breached; otherwise creates the
  // PENDING_APPROVAL ca_register entry and registers its Tier 4
  // approval gate.
  async evaluateAndRegisterCaDebit(
    projectRefId: string,
    projectName: string,
    creditBlockId: string,
    amount: number,
    receivingPartyIso: string,
    fromCompany: Company,
    organizationName: string,
    initiatorUser: User
  ) {
    const headroom = await this.getOrCreateHeadroom();
    const pendingDebits = await this.getPendingDebitsTco2e();
    const remaining =
      Number(headroom.ndcTargetTco2e) -
      Number(headroom.totalCaDebitsTco2e) -
      pendingDebits;
    const available = remaining - Number(headroom.domesticReserveRingFenceTco2e);
    if (amount > available) {
      throw new HttpException(
        registryMessage(
          "ca.ringFenceBlocked",
          "Corresponding Adjustment blocked: transferring {amount} tCO2e to {party} would breach Mongolia's NDC domestic reserve ring-fence. Available headroom for transfer: {available} tCO2e (NDC target {target} tCO2e − confirmed debits {confirmed} tCO2e − pending debits {pending} tCO2e − domestic reserve ring-fence {ringFence} tCO2e).",
          {
            amount,
            party: receivingPartyIso,
            available,
            target: Number(headroom.ndcTargetTco2e),
            confirmed: Number(headroom.totalCaDebitsTco2e),
            pending: pendingDebits,
            ringFence: Number(headroom.domesticReserveRingFenceTco2e),
          }
        ),
        HttpStatus.BAD_REQUEST
      );
    }

    const entry = this.caRegisterRepo.create({
      projectRefId,
      projectName,
      creditBlockId,
      caQuantityTco2e: amount,
      caDirection: CaDirection.DEBIT,
      receivingPartyIso,
      fromCompanyId: fromCompany.companyId,
      fromCompanyName: fromCompany.name,
      organizationName,
      status: CaEntryStatus.PENDING_APPROVAL,
    });
    await this.caRegisterRepo.save(entry);

    await this.approvalGateService.register(
      ApprovalGateTargetType.CA_ENTRY,
      entry.caEventId,
      {
        project: projectName,
        fromCompany: fromCompany.name,
        organizationName,
        receivingParty: receivingPartyIso,
        quantity: `${amount} tCO2e`,
        creditBlockId,
      },
      initiatorUser
    );

    return entry;
  }
}

import {
  Column,
  Entity,
  PrimaryGeneratedColumn,
  BeforeInsert,
} from "typeorm";

// Mongolia NCR demo: Corresponding Adjustment (CA) register (feasibility
// report Section 5.1, ca_register table) — see docs/DEVELOPMENT_LOG.md Phase 2/3. Created
// when a cross-border ITMO transfer request is accepted by the DNA
// (creditTransactionsManagement/performInternationalTransferAction);
// confirmed via the same ApprovalGateService (targetType CA_ENTRY)
// Phase 1 built for dual-signature sign-off, reconciled lazily on read
// rather than via a callback — see CaService.
export enum CaEntryStatus {
  PENDING_APPROVAL = "PENDING_APPROVAL",
  CONFIRMED = "CONFIRMED",
}

export enum CaDirection {
  DEBIT = "DEBIT",
}

// Mongolia NCR demo Phase 4.1: CAD Trust sync status, set by
// CadTrustSyncService after a CA entry is CONFIRMED. Fire-and-log against
// the fake CAD Trust responder — a sync failure never reopens or reverses
// an already-CONFIRMED CA entry (see cadtrust-sync.service.ts).
export enum CadTrustSyncStatus {
  PENDING = "PENDING",
  SYNCED = "SYNCED",
  FAILED = "FAILED",
}

@Entity()
export class CaRegisterEntity {
  @PrimaryGeneratedColumn("uuid")
  caEventId: string;

  @Column({ type: "text" })
  projectRefId: string;

  @Column({ type: "text", nullable: true })
  projectName?: string;

  @Column({ type: "text" })
  creditBlockId: string;

  @Column({ type: "bigint" })
  caQuantityTco2e: number;

  @Column({
    type: "enum",
    enum: CaDirection,
    default: CaDirection.DEBIT,
  })
  caDirection: CaDirection;

  @Column({ type: "text" })
  receivingPartyIso: string;

  @Column({ type: "bigint" })
  fromCompanyId: number;

  @Column({ type: "text", nullable: true })
  fromCompanyName?: string;

  @Column({ type: "text", nullable: true })
  organizationName?: string;

  @Column({
    type: "enum",
    enum: CaEntryStatus,
    default: CaEntryStatus.PENDING_APPROVAL,
  })
  status: CaEntryStatus;

  @Column({ type: "bigint" })
  caTimestamp: number;

  @Column({
    type: "enum",
    enum: CadTrustSyncStatus,
    nullable: true,
  })
  cadTrustSyncStatus?: CadTrustSyncStatus;

  @Column({ type: "bigint", nullable: true })
  cadTrustSyncedAt?: number;

  @BeforeInsert()
  setCaTimestamp() {
    this.caTimestamp = new Date().getTime();
  }
}

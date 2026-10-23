import {
  BeforeInsert,
  Column,
  Entity,
  PrimaryGeneratedColumn,
} from "typeorm";

// Mongolia NCR demo Phase 4.2: JCM/JCMA bilateral sync record (feasibility
// report Section 6 — JCM/JCMA API Custom Connector Design Specification)
// — see docs/DEVELOPMENT_LOG.md Phase 4.2. A plain side table, not a ledger-replicated
// read model — mirrors CaRegisterEntity's own design (see ca-register
// entity.ts) so this never risks being overwritten by the async ledger
// replicator the way a column bolted onto CreditTransactionsEntity would.
//
// One row per international transfer ACCEPT action. Written synchronously
// from CreditTransactionsManagementService.internationalTransferAction,
// right before the real ledger write — matching the report's own Section
// 6.1 design ("No ITMO transfer is recorded as complete... until the JCM
// API endpoint returns a 2xx confirmation response"). On JCM failure, the
// report's own fallback applies: the sovereign ledger write still
// proceeds (Mongolia's record isn't held hostage to a bilateral partner's
// system availability) but this row is marked
// PENDING_BILATERAL_CONFIRMATION for manual reconciliation.
export enum JcmSyncStatus {
  CONFIRMED = "CONFIRMED",
  PENDING_BILATERAL_CONFIRMATION = "PENDING_BILATERAL_CONFIRMATION",
}

@Entity()
export class JcmSyncEntity {
  @PrimaryGeneratedColumn("uuid")
  jcmSyncId: string;

  @Column({ type: "text" })
  transactionId: string;

  @Column({ type: "text" })
  projectRefId: string;

  @Column({ type: "text" })
  creditBlockId: string;

  @Column({ type: "bigint" })
  quantityTco2e: number;

  @Column({
    type: "enum",
    enum: JcmSyncStatus,
  })
  status: JcmSyncStatus;

  @Column({ type: "text", nullable: true })
  jcmConfirmationRef?: string;

  @Column({ type: "bigint" })
  syncedAt: number;

  @BeforeInsert()
  setSyncedAt() {
    this.syncedAt = new Date().getTime();
  }
}

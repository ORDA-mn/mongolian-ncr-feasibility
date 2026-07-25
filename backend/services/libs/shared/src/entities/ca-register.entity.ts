import {
  Column,
  Entity,
  PrimaryGeneratedColumn,
  BeforeInsert,
} from "typeorm";

// Mongolia NCR demo: Corresponding Adjustment (CA) register (feasibility
// report Section 5.1, ca_register table) — see PLAN.md Phase 2. Created
// when a credit transfer is flagged as a first ITMO transfer
// (receivingPartyIso set on CreditTransferDto); confirmed via the same
// ApprovalGateService (targetType CA_ENTRY) Phase 1 built for dual-
// signature sign-off, reconciled lazily on read rather than via a
// callback — see CaService.
export enum CaEntryStatus {
  PENDING_APPROVAL = "PENDING_APPROVAL",
  CONFIRMED = "CONFIRMED",
}

export enum CaDirection {
  DEBIT = "DEBIT",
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

  @Column({ type: "bigint" })
  toCompanyId: number;

  @Column({ type: "text", nullable: true })
  toCompanyName?: string;

  @Column({
    type: "enum",
    enum: CaEntryStatus,
    default: CaEntryStatus.PENDING_APPROVAL,
  })
  status: CaEntryStatus;

  @Column({ type: "bigint" })
  caTimestamp: number;

  @BeforeInsert()
  setCaTimestamp() {
    this.caTimestamp = new Date().getTime();
  }
}

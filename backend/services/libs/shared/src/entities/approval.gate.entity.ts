import { Column, Entity, PrimaryGeneratedColumn, BeforeInsert } from "typeorm";

// Mongolia NCR demo: four-tier dual-signature mockup (feasibility report
// Section 4.2). Tracks Primary/Secondary Registry Authority sign-off for
// a real irreversible action, keyed by (targetType, targetId), layered on
// top of the existing documentManagement/verify and
// creditTransactionsManagement/transfer endpoints rather than replacing
// them — see docs/DEVELOPMENT_LOG.md Phase 1.
export enum ApprovalGateTargetType {
  VERIFICATION_ISSUE = "VERIFICATION_ISSUE",
  CREDIT_TRANSFER = "CREDIT_TRANSFER",
  // Tier 4 CA Entry Confirmation (feasibility report Section 5.2) — see
  // docs/DEVELOPMENT_LOG.md Phase 2. Reuses this same gate rather than a parallel
  // sign-off mechanism.
  CA_ENTRY = "CA_ENTRY",
  // Tier 3 net-transfer-volume confirmation for cross-border ITMO
  // transfers (feasibility report Section 5.2, step 2) — gates the
  // DNA's Accept action on a pending international transfer request,
  // separate from the Tier 4 CA_ENTRY gate that fires afterward.
  INTERNATIONAL_TRANSFER = "INTERNATIONAL_TRANSFER",
}

@Entity()
export class ApprovalGateEntity {
  @PrimaryGeneratedColumn()
  id: number;

  @Column({
    type: "enum",
    enum: ApprovalGateTargetType,
    array: false,
    nullable: false,
  })
  targetType: ApprovalGateTargetType;

  @Column({ nullable: false })
  targetRef: string;

  // Free-form summary of the pending action (e.g. transfer amount,
  // receiving org, block id) so an Authority user who isn't the
  // initiator can see what they're signing off on — see Pending
  // Sign-offs (docs/DEVELOPMENT_LOG.md Phase 1, "Gap resolved").
  @Column({ type: "jsonb", nullable: true })
  payload: any;

  @Column({ nullable: true })
  initiatorUserId: number;

  @Column({ nullable: true })
  primaryUserId: number;

  @Column({ type: "bigint", nullable: true })
  primarySignoffTime: number;

  @Column({ nullable: true })
  secondaryUserId: number;

  @Column({ type: "bigint", nullable: true })
  secondarySignoffTime: number;

  @Column({ type: "bigint", nullable: false })
  createdTime: number;

  @BeforeInsert()
  setCreatedTime() {
    this.createdTime = new Date().getTime();
  }
}

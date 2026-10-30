import { BeforeInsert, Column, Entity, PrimaryColumn } from "typeorm";
import { CompanyRole } from "../enum/company.role.enum";
import { CompanyState } from "../enum/company.state.enum";
import { EntitySubject } from "./entity.subject";
import { SectoralScope } from "@undp/serial-number-gen";
import { Ministry } from "../enum/ministry.enum";
import { GovDepartment } from "../enum/govDep.enum";

// Mongolia NCR demo Phase 4.4: KYC sanctions screening result (report
// Module 1 KYC layer / §7.3 GASR legal-entity-register data source) — see
// kyc-screening.service.ts. Screened once at registration, never blocks
// registration itself — this is a demo-scale screening surface, not a
// blocking KYC gate.
export enum KycStatus {
  CLEAR = "CLEAR",
  FLAGGED = "FLAGGED",
}

@Entity()
export class Company implements EntitySubject {
  @PrimaryColumn()
  companyId: number;

  @Column({ unique: true, nullable: true })
  taxId: string;

  @Column({ unique: true, nullable: true })
  paymentId: string;

  @Column()
  name: string;

  @Column({ unique: true, nullable: true })
  email: string;

  @Column({ nullable: true })
  phoneNo: string;

  @Column({ nullable: true })
  faxNo: string;

  @Column({ nullable: true })
  website: string;

  @Column({ nullable: true })
  address: string;

  @Column({ nullable: true })
  logo: string;

  // Mongolia NCR demo Phase 5: Chapter 8.6.2 registration documents — same
  // base64-upload/URL-store pattern as logo above. See docs/DEVELOPMENT_LOG.md Phase 5.
  @Column({ nullable: true })
  stateRegistrationCertificate: string;

  @Column({ nullable: true })
  charterDocument: string;

  @Column({ nullable: true })
  authorizedRepresentativeDecision: string;

  @Column({ nullable: true })
  beneficialOwnerInfo: string;

  // Mongolia NCR demo Phase 5: KHUR legal-entity lookup (getLegalEntityInfo,
  // WS100301) — screened once at registration, recorded for display, never
  // blocks registration itself. Same non-blocking shape as kycStatus below.
  @Column({ nullable: true })
  khurStatus: string;

  @Column({ type: "bigint", nullable: true })
  khurCheckedAt: number;

  @Column({ nullable: true })
  country: string;

  @Column({
    type: "enum",
    enum: CompanyRole,
    array: false,
  })
  companyRole: CompanyRole;

  @Column({
    type: "enum",
    enum: CompanyState,
    array: false,
    default: CompanyState.ACTIVE,
  })
  state: CompanyState;

  @Column("real", { nullable: true })
  creditBalance: number;

  @Column({
    type: "jsonb",
    array: false,
    nullable: true,
  })
  secondaryAccountBalance: any;

  @Column({
    type: "jsonb",
    array: false,
    nullable: true,
  })
  slcfAccountBalance: any;

  @Column("bigint", { nullable: true })
  programmeCount: number;

  @Column("bigint", { nullable: true })
  lastUpdateVersion: number;

  @Column("bigint", { nullable: true })
  creditTxTime: number;

  @Column({ nullable: true })
  remarks: string;

  @Column({ type: "bigint", nullable: true })
  createdTime: number;

  @Column({
    type: "jsonb",
    array: false,
    nullable: true,
  })
  geographicalLocationCordintes: any;

  @Column("varchar", { array: true, nullable: true })
  provinces: string[];

  @Column("varchar", { array: true, nullable: true })
  regions: string[];

  @Column({ nullable: true })
  nameOfMinister: string;

  @Column("varchar", { array: true, nullable: true })
  sectoralScope: SectoralScope[];

  @Column({ type: "bigint", nullable: true })
  omgePercentage: number;

  @Column({ type: "bigint", nullable: true })
  nationalSopValue: number;

  @Column({
    nullable: true,
    type: "enum",
    enum: Ministry,
    array: false,
  })
  ministry: Ministry;

  @Column({
    nullable: true,
    type: "enum",
    enum: GovDepartment,
    array: false,
  })
  govDep: GovDepartment;

  @Column({
    nullable: true,
    type: "enum",
    enum: KycStatus,
  })
  kycStatus?: KycStatus;

  @Column({ type: "bigint", nullable: true })
  kycScreenedAt?: number;

  @BeforeInsert()
  setDefaultState() {
    if (
      this.companyRole === CompanyRole.DESIGNATED_NATIONAL_AUTHORITY ||
      this.companyRole === CompanyRole.INDEPENDENT_CERTIFIER
    ) {
      this.programmeCount = null;
    } else if (this.companyRole === CompanyRole.PROJECT_DEVELOPER) {
      this.programmeCount = 0;
    }
    if (
      this.companyRole === CompanyRole.DESIGNATED_NATIONAL_AUTHORITY ||
      this.companyRole === CompanyRole.PROJECT_DEVELOPER
    ) {
      this.creditBalance = 0;
    } else if (this.companyRole === CompanyRole.INDEPENDENT_CERTIFIER) {
      this.creditBalance = null;
    }
    if (this.companyRole === CompanyRole.DESIGNATED_NATIONAL_AUTHORITY) {
      this.omgePercentage = 1;
    }
    if (this.companyRole === CompanyRole.DESIGNATED_NATIONAL_AUTHORITY) {
      this.nationalSopValue = 0;
    }
  }
}

import { Column, Entity, PrimaryColumn } from "typeorm";
import { GovernmentCreditAccounts } from "../enum/government.credit.accounts.enum";

@Entity()
export class RegistryAccountConfigEntity {
  @PrimaryColumn({
    type: "enum",
    enum: GovernmentCreditAccounts,
  })
  accountType: GovernmentCreditAccounts;

  @Column({ type: "decimal", precision: 5, scale: 2 })
  withholdingPercentage: number;

  @Column({ type: "bigint" })
  updatedTime: number;

  @Column({ type: "bigint" })
  updatedBy: number;
}

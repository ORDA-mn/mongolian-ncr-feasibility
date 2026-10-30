import { ViewColumn, ViewEntity } from "typeorm";
import { CreditTransactionTypesEnum } from "../enum/credit.transaction.types.enum";
import { CreditTransactionStatusEnum } from "../enum/credit.transaction.status.enum";

// Mongolia NCR demo (Phase 3.2): unfiltered credit-transaction list,
// modeled directly on CreditBlockRetirementsViewEntity's shape but
// without the type-restricting WHERE clause, so all 10
// CreditTransactionTypesEnum values are visible in one place — the
// filtered views (retirements, international transfers) intentionally
// stay as they are.
@ViewEntity({
  expression: `
      SELECT
        ct."id" AS "id",
        ct."type" AS "type",
        ct."serialNumber" AS "serialNumber",
        ct."amount" AS "creditAmount",
        ct."createTime" AS "createdDate",
        ct."status" AS "status",
        ct."projectRefId" AS "projectId",
        ct."organizationName",
        ct."remarks",
        p."title" AS "projectName",
        ct."senderId" AS "senderId",
        s."name" AS "senderName",
        s."logo" AS "senderLogo"
      FROM "credit_transactions_entity" ct
      LEFT JOIN project_entity p ON ct."projectRefId" = p."refId"
      LEFT JOIN company s ON ct."senderId" = s."companyId"
    `,
})
export class CreditTransactionsListViewEntity {
  @ViewColumn()
  id: string;

  @ViewColumn()
  type: CreditTransactionTypesEnum;

  @ViewColumn()
  serialNumber: string;

  @ViewColumn()
  creditAmount: number;

  @ViewColumn()
  createdDate: number;

  @ViewColumn()
  status: CreditTransactionStatusEnum;

  @ViewColumn()
  projectId: string;

  @ViewColumn()
  projectName: string;

  @ViewColumn()
  senderId: number;

  @ViewColumn()
  senderName: string;

  @ViewColumn()
  senderLogo: string;

  @ViewColumn()
  organizationName?: string;

  @ViewColumn()
  remarks?: string;
}

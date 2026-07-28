import { ViewColumn, ViewEntity } from "typeorm";
import { CreditLifecycleStatus } from "../enum/credit.lifecycle.status.enum";

// Mongolia NCR demo (Phase 3.3): read-only credit-block lifecycle list,
// same shape convention as the other view entities in this file — no
// existing page lists individual credit blocks today, this is a new
// surface, not a modification of any existing page.
@ViewEntity({
  expression: `
      SELECT
        cb."creditBlockId" AS "creditBlockId",
        cb."serialNumber" AS "serialNumber",
        cb."creditAmount" AS "creditAmount",
        cb."vintage" AS "vintage",
        cb."creditLifecycleStatus" AS "creditLifecycleStatus",
        cb."createTime" AS "createdDate",
        cb."projectRefId" AS "projectId",
        p."title" AS "projectName",
        cb."ownerCompanyId" AS "ownerCompanyId",
        o."name" AS "ownerCompanyName"
      FROM "credit_blocks_entity" cb
      LEFT JOIN project_entity p ON cb."projectRefId" = p."refId"
      LEFT JOIN company o ON cb."ownerCompanyId" = o."companyId"
    `,
})
export class CreditBlockStatusViewEntity {
  @ViewColumn()
  creditBlockId: string;

  @ViewColumn()
  serialNumber: string;

  @ViewColumn()
  creditAmount: number;

  @ViewColumn()
  vintage: string;

  @ViewColumn()
  creditLifecycleStatus?: CreditLifecycleStatus;

  @ViewColumn()
  createdDate: number;

  @ViewColumn()
  projectId: string;

  @ViewColumn()
  projectName: string;

  @ViewColumn()
  ownerCompanyId: number;

  @ViewColumn()
  ownerCompanyName: string;
}

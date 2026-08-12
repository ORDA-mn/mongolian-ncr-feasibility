import { ViewColumn, ViewEntity } from "typeorm";

@ViewEntity({
  expression: `
    SELECT
      COALESCE(cb."accountTag"::text, 'holding') AS "accountTag",
      cb."ownerCompanyId" AS "ownerCompanyId",
      c."name" AS "ownerName",
      SUM(cb."creditAmount" - cb."reservedCreditAmount") AS "balance"
    FROM credit_blocks_entity cb
    LEFT JOIN company c ON cb."ownerCompanyId" = c."companyId"
    WHERE cb."ownerCompanyId" != 0
    GROUP BY COALESCE(cb."accountTag"::text, 'holding'), cb."ownerCompanyId", c."name"`,
})
export class NationalAccountBalancesViewEntity {
  @ViewColumn()
  accountTag: string;

  @ViewColumn()
  ownerCompanyId: number;

  @ViewColumn()
  ownerName: string;

  @ViewColumn()
  balance: number;
}

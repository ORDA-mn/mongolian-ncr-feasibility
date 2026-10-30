import { Module } from "@nestjs/common";
import { CreditTransactionsManagementService } from "./credit-transactions-management.service";
import { UtilModule } from "../util/util.module";
import { CompanyModule } from "../company/company.module";
import { LedgerDbModule } from "../ledger-db/ledger-db.module";
import { ProgrammeLedgerModule } from "../programme-ledger/programme-ledger.module";
import { TypeOrmModule } from "@nestjs/typeorm";
import { CreditTransactionsEntity } from "../entities/credit.transactions.entity";
import { CreditBlocksEntity } from "../entities/credit.blocks.entity";
import { CreditBlockBalancesViewEntity } from "../view-entities/credit.block.balances.view.entity";
import { CreditBlockTransfersViewEntity } from "../view-entities/credit.block.transfers.view.entity";
import { CreditBlockRetirementsViewEntity } from "../view-entities/credit.block.retirements.view.entity";
import { CreditBlockInternationalTransfersViewEntity } from "../view-entities/credit.block.international.transfers.view.entity";
import { CreditTransactionsListViewEntity } from "../view-entities/credit.transactions.list.view.entity";
import { CreditBlockStatusViewEntity } from "../view-entities/credit.block.status.view.entity";
import { RegistryAccountConfigEntity } from "../entities/registry.account.config.entity";
import { NationalAccountBalancesViewEntity } from "../view-entities/national.account.balances.view.entity";
import { Company } from "../entities/company.entity";
import { DocumentManagementModule } from "../document-management/document-management.module";
import { AefReportManagementModule } from "../aef-report-management/aef-report-management.module";
import { CaModule } from "../ca/ca.module";
import { ApprovalGateModule } from "../approval-gate/approval-gate.module";
import { JcmModule } from "../jcm/jcm.module";

@Module({
  imports: [
    UtilModule,
    CompanyModule,
    ProgrammeLedgerModule,
    TypeOrmModule.forFeature([
      CreditTransactionsEntity,
      CreditBlocksEntity,
      CreditBlockBalancesViewEntity,
      CreditBlockTransfersViewEntity,
      CreditBlockRetirementsViewEntity,
      CreditBlockInternationalTransfersViewEntity,
      CreditTransactionsListViewEntity,
      CreditBlockStatusViewEntity,
      RegistryAccountConfigEntity,
      NationalAccountBalancesViewEntity,
      Company,
    ]),
    DocumentManagementModule,
    AefReportManagementModule,
    CaModule,
    ApprovalGateModule,
    JcmModule,
  ],
  providers: [CreditTransactionsManagementService],
  exports: [CreditTransactionsManagementService],
})
export class CreditTransactionsManagementModule {}

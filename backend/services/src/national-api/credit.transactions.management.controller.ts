import { JwtAuthGuard } from "@app/shared/auth/guards/jwt-auth.guard";
import { Action } from "@app/shared/casl/action.enum";
import { AppAbility } from "@app/shared/casl/casl-ability.factory";
import { CheckPolicies } from "@app/shared/casl/policy.decorator";
import { PoliciesGuard } from "@app/shared/casl/policy.guard";
import { CreditTransactionsManagementService } from "@app/shared/credit-transactions-management/credit-transactions-management.service";
import { CreditRetireActionDto } from "@app/shared/dto/credit.retire.action.dto";
import { CreditRetireRequestDto } from "@app/shared/dto/credit.retire.request.dto";
import { CreditTransferDto } from "@app/shared/dto/credit.transfer.dto";
import { CreditInternationalTransferRequestDto } from "@app/shared/dto/credit.international.transfer.request.dto";
import { CreditInternationalTransferActionDto } from "@app/shared/dto/credit.international.transfer.action.dto";
import { QueryDto } from "@app/shared/dto/query.dto";
import { ProjectEntity } from "@app/shared/entities/projects.entity";
import { Body, Controller, Request, Post, Get, UseGuards } from "@nestjs/common";
import { ApiBearerAuth } from "@nestjs/swagger";
import { GovernmentCreditAccounts } from "@app/shared/enum/government.credit.accounts.enum";

@Controller("creditTransactionsManagement")
export class CreditTransactionsManagementController {
  constructor(
    private readonly creditTransactionsManagementService: CreditTransactionsManagementService
  ) {}

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Update, ProjectEntity)
  )
  @Post("transfer")
  async transfer(@Body() creditTransferDto: CreditTransferDto, @Request() req) {
    return await this.creditTransactionsManagementService.transferCredits(
      creditTransferDto,
      req.user
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Update, ProjectEntity)
  )
  @Post("retireRequest")
  async retireRequest(
    @Body() creditRetireRequestDto: CreditRetireRequestDto,
    @Request() req
  ) {
    return await this.creditTransactionsManagementService.createRetireRequest(
      creditRetireRequestDto,
      req.user
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Update, ProjectEntity)
  )
  @Post("performRetireAction")
  async performRetireAction(
    @Body() retirementAction: CreditRetireActionDto,
    @Request() req
  ) {
    return await this.creditTransactionsManagementService.creditRetirementAction(
      retirementAction,
      req.user
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Read, ProjectEntity)
  )
  @Post("queryBalance")
  async queryBalance(@Body() queryDto: QueryDto, @Request() req): Promise<any> {
    return this.creditTransactionsManagementService.queryCreditBalances(
      queryDto,
      req.abilityCondition,
      req.user
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Read, ProjectEntity)
  )
  @Post("queryTransfers")
  async queryTransfers(
    @Body() queryDto: QueryDto,
    @Request() req
  ): Promise<any> {
    return this.creditTransactionsManagementService.queryTransfers(
      queryDto,
      req.abilityCondition,
      req.user
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Read, ProjectEntity)
  )
  @Post("queryRetirements")
  async queryRetirements(
    @Body() queryDto: QueryDto,
    @Request() req
  ): Promise<any> {
    return this.creditTransactionsManagementService.queryRetirements(
      queryDto,
      req.abilityCondition,
      req.user
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Update, ProjectEntity)
  )
  @Post("internationalTransferRequest")
  async internationalTransferRequest(
    @Body() dto: CreditInternationalTransferRequestDto,
    @Request() req
  ) {
    return await this.creditTransactionsManagementService.createInternationalTransferRequest(
      dto,
      req.user
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Update, ProjectEntity)
  )
  @Post("performInternationalTransferAction")
  async performInternationalTransferAction(
    @Body() transferAction: CreditInternationalTransferActionDto,
    @Request() req
  ) {
    return await this.creditTransactionsManagementService.internationalTransferAction(
      transferAction,
      req.user
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Read, ProjectEntity)
  )
  @Post("jcmSyncStatus")
  async jcmSyncStatus(@Body() body: { transactionId: string }) {
    return this.creditTransactionsManagementService.getJcmSyncStatus(
      body.transactionId
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Read, ProjectEntity)
  )
  @Post("queryInternationalTransfers")
  async queryInternationalTransfers(
    @Body() queryDto: QueryDto,
    @Request() req
  ): Promise<any> {
    return this.creditTransactionsManagementService.queryInternationalTransfers(
      queryDto,
      req.abilityCondition,
      req.user
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Read, ProjectEntity)
  )
  @Post("queryCreditTransactions")
  async queryCreditTransactions(
    @Body() queryDto: QueryDto,
    @Request() req
  ): Promise<any> {
    return this.creditTransactionsManagementService.queryCreditTransactions(
      queryDto,
      req.abilityCondition,
      req.user
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Read, ProjectEntity)
  )
  @Post("queryCreditBlockStatuses")
  async queryCreditBlockStatuses(
    @Body() queryDto: QueryDto,
    @Request() req
  ): Promise<any> {
    return this.creditTransactionsManagementService.queryCreditBlockStatuses(
      queryDto,
      req.abilityCondition
    );
  }

  // §8.5.2 national registry accounts (Reserve, Adaptation, Government, OMGE).
  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard, PoliciesGuard)
  @CheckPolicies((ability: AppAbility) =>
    ability.can(Action.Read, ProjectEntity)
  )
  @Get("nationalAccounts")
  async nationalAccounts(@Request() req): Promise<any> {
    return this.creditTransactionsManagementService.queryNationalAccounts(
      req.user
    );
  }

  // Unauthenticated per §8.14.6 — the Reserve account balance must be public.
  @Get("nationalAccounts/public")
  async publicNationalAccounts(): Promise<any> {
    return this.creditTransactionsManagementService.queryPublicReserveAccountBalance();
  }

  // No @CheckPolicies here: CASL only grants Action.Update on ProjectEntity
  // to DNA-role Admins, never to CompanyRole.MINISTRY — which would block
  // this endpoint's own intended actor. Authorization is enforced entirely
  // by the service-layer assertNationalAccountsAccess check (DNA or
  // Ministry), same pattern as CaService.updateHeadroom.
  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @Post("updateAccountConfig")
  async updateAccountConfig(
    @Body() body: { accountType: GovernmentCreditAccounts; withholdingPercentage: number },
    @Request() req
  ): Promise<any> {
    return this.creditTransactionsManagementService.updateAccountConfig(
      body.accountType,
      body.withholdingPercentage,
      req.user
    );
  }
}

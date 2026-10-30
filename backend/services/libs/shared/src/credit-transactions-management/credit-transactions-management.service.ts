import { HttpException, HttpStatus, Injectable } from "@nestjs/common";
import { User } from "../entities/user.entity";
import { CreditTransferDto } from "../dto/credit.transfer.dto";
import { CompanyRole } from "../enum/company.role.enum";
import { HelperService } from "../util/helpers.service";
import { CompanyService } from "../company/company.service";
import { ProgrammeLedgerService } from "../programme-ledger/programme-ledger.service";
import { InjectRepository } from "@nestjs/typeorm";
import { CreditBlocksEntity } from "../entities/credit.blocks.entity";
import { EntityManager, In, Repository } from "typeorm";
import { TxType } from "../enum/txtype.enum";
import { plainToClass } from "class-transformer";
import { CreditTransactionsEntity } from "../entities/credit.transactions.entity";
import { CreditTransactionTypesEnum } from "../enum/credit.transaction.types.enum";
import { CreditRetirementTypeEnum } from "../enum/credit.retirement.type.enum";
import { CreditTransactionStatusEnum } from "../enum/credit.transaction.status.enum";
import { CreditRetireRequestDto } from "../dto/credit.retire.request.dto";
import { CounterService } from "../util/counter.service";
import { CounterType } from "../util/counter.type.enum";
import { CreditRetireActionDto } from "../dto/credit.retire.action.dto";
import { RetirementACtionEnum } from "../enum/retirement.action.enum";
import { QueryDto } from "../dto/query.dto";
import { DataListResponseDto } from "../dto/data.list.response";
import { CreditBlockBalancesViewEntity } from "../view-entities/credit.block.balances.view.entity";
import { FilterEntry } from "../dto/filter.entry";
import { CreditBlockTransfersViewEntity } from "../view-entities/credit.block.transfers.view.entity";
import { CreditBlockRetirementsViewEntity } from "../view-entities/credit.block.retirements.view.entity";
import { DocumentManagementService } from "../document-management/document-management.service";
import { ProjectAuditLogType } from "../enum/project.audit.log.type.enum";
import { DataResponseDto } from "../dto/data.response.dto";
import { DataResponseMessageDto } from "../dto/data.response.message";
import { BasicResponseDto } from "../dto/basic.response.dto";
import { AefReportManagementService } from "../aef-report-management/aef-report-management.service";
import { Role } from "../casl/role.enum";
import { CompanyState } from "../enum/company.state.enum";
import { CaService } from "../ca/ca.service";
import { CreditInternationalTransferRequestDto } from "../dto/credit.international.transfer.request.dto";
import { CreditInternationalTransferActionDto } from "../dto/credit.international.transfer.action.dto";
import { CreditBlockInternationalTransfersViewEntity } from "../view-entities/credit.block.international.transfers.view.entity";
import { CreditTransactionsListViewEntity } from "../view-entities/credit.transactions.list.view.entity";
import { CreditBlockStatusViewEntity } from "../view-entities/credit.block.status.view.entity";
import { ApprovalGateService } from "../approval-gate/approval-gate.service";
import { CreditLifecycleStatus } from "../enum/credit.lifecycle.status.enum";
import { ApprovalGateTargetType } from "../entities/approval.gate.entity";
import { JcmApiService } from "../jcm/jcm-api.service";
import { RegistryAccountConfigEntity } from "../entities/registry.account.config.entity";
import { NationalAccountBalancesViewEntity } from "../view-entities/national.account.balances.view.entity";
import { GovernmentCreditAccounts } from "../enum/government.credit.accounts.enum";
import { Company } from "../entities/company.entity";

@Injectable()
export class CreditTransactionsManagementService {
  constructor(
    private readonly helperService: HelperService,
    private readonly companyService: CompanyService,
    private readonly programmeLedgerService: ProgrammeLedgerService,
    @InjectRepository(CreditBlocksEntity)
    private creditBlocksEntityRepository: Repository<CreditBlocksEntity>,
    private readonly counterService: CounterService,
    @InjectRepository(CreditTransactionsEntity)
    private creditTransactionsEntityRepository: Repository<CreditTransactionsEntity>,
    private readonly documentManagementService: DocumentManagementService,
    @InjectRepository(CreditBlockBalancesViewEntity)
    private creditBlockBalancesViewEntityRepository: Repository<CreditBlockBalancesViewEntity>,
    @InjectRepository(CreditBlockTransfersViewEntity)
    private creditBlockTransfersViewEntityRepository: Repository<CreditBlockTransfersViewEntity>,
    @InjectRepository(CreditBlockRetirementsViewEntity)
    private creditBlockRetirementsViewEntityRepository: Repository<CreditBlockRetirementsViewEntity>,
    @InjectRepository(CreditBlockInternationalTransfersViewEntity)
    private creditBlockInternationalTransfersViewEntityRepository: Repository<CreditBlockInternationalTransfersViewEntity>,
    @InjectRepository(CreditTransactionsListViewEntity)
    private creditTransactionsListViewEntityRepository: Repository<CreditTransactionsListViewEntity>,
    @InjectRepository(CreditBlockStatusViewEntity)
    private creditBlockStatusViewEntityRepository: Repository<CreditBlockStatusViewEntity>,
    private readonly aefReportManagementService: AefReportManagementService,
    private readonly caService: CaService,
    private readonly approvalGateService: ApprovalGateService,
    private readonly jcmApiService: JcmApiService,
    @InjectRepository(RegistryAccountConfigEntity)
    private registryAccountConfigRepository: Repository<RegistryAccountConfigEntity>,
    @InjectRepository(NationalAccountBalancesViewEntity)
    private nationalAccountBalancesViewEntityRepository: Repository<NationalAccountBalancesViewEntity>,
    @InjectRepository(Company)
    private companyRepository: Repository<Company>
  ) {}

  public async transferCredits(
    creditTransferDto: CreditTransferDto,
    user: User
  ) {
    try {
      if (
        user.companyRole != CompanyRole.PROJECT_DEVELOPER ||
        user.role != Role.Admin
      ) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.noTransferPermission",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      const companyId = user.companyId;
      const company = await this.companyService.findByCompanyId(companyId);
      if (!company) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "project.noCompanyExistingInSystem",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      const recieverCompany = await this.companyService.findByCompanyId(
        creditTransferDto.receiverOrgId
      );
      if (!recieverCompany) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "project.noRecieverCompanyExistingInSystem",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      if (recieverCompany.companyRole != CompanyRole.PROJECT_DEVELOPER) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "project.recieverNotProjectParticipant",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      if (recieverCompany.state != CompanyState.ACTIVE) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "project.recieverNotAcitiveProjectParticipant",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      const creditBlock = await this.creditBlocksEntityRepository.findOne({
        where: { creditBlockId: creditTransferDto.blockId },
      });
      if (!creditBlock) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.creditBlockNotExists",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      if (creditBlock.ownerCompanyId != companyId) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.creditBlockDoesNotOwnBySender",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      if (
        creditBlock.creditAmount - creditBlock.reservedCreditAmount <
        creditTransferDto.amount
      ) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.notEnoughCreditAmount",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      // Mongolia NCR dual sign-off: the transfer must match a request
      // both Registry Authority signatories have signed, used only once.
      const signoffRequest = await this.approvalGateService.checkTransferRequest(
        creditTransferDto.approvalGateRef,
        creditTransferDto.blockId,
        creditTransferDto.receiverOrgId,
        creditTransferDto.amount
      );
      await this.programmeLedgerService.transferCredits(
        creditTransferDto,
        creditBlock.projectRefId,
        user
      );
      await this.approvalGateService.consumeTransferRequest(signoffRequest);
      await this.documentManagementService.logProjectStage(
        creditBlock.projectRefId,
        ProjectAuditLogType.CREDIT_TRANSFERED,
        user.id,
        undefined,
        {
          amount: creditTransferDto.amount,
          toCompanyId: creditTransferDto.receiverOrgId,
          fromCompanyId: creditBlock.ownerCompanyId,
        }
      );
      return new DataResponseMessageDto(
        HttpStatus.OK,
        this.helperService.formatReqMessagesString(
          "creditTransaction.creditsTransferred",
          []
        ),
        {
          amount: creditTransferDto.amount,
          toCompanyId: creditTransferDto.receiverOrgId,
          fromCompanyId: creditBlock.ownerCompanyId,
        }
      );
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  public async createRetireRequest(
    creditRetireRequestDto: CreditRetireRequestDto,
    user: User
  ) {
    try {
      if (
        user.companyRole != CompanyRole.PROJECT_DEVELOPER ||
        user.role != Role.Admin
      ) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.noRetirePermission",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      const companyId = user.companyId;
      const company = await this.companyService.findByCompanyId(companyId);
      if (!company) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "project.noCompanyExistingInSystem",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      const creditBlock = await this.creditBlocksEntityRepository.findOne({
        where: { creditBlockId: creditRetireRequestDto.blockId },
      });
      if (!creditBlock) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.creditBlockNotExists",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      if (creditBlock.ownerCompanyId != companyId) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.creditBlockDoesNotOwnBySender",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      if (
        creditBlock.creditAmount - creditBlock.reservedCreditAmount <
        creditRetireRequestDto.amount
      ) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.notEnoughCreditAmount",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      const newRetireId = await this.counterService.incrementCount(
        CounterType.CREDIT_TRANSACTIONS,
        0
      );
      await this.programmeLedgerService.addRetireRequest(
        newRetireId,
        creditRetireRequestDto,
        user
      );

      await this.documentManagementService.logProjectStage(
        creditBlock.projectRefId,
        ProjectAuditLogType.RETIRE_REQUESTED,
        user.id,
        undefined,
        {
          amount: creditRetireRequestDto.amount,
          remarks: creditRetireRequestDto.remarks,
          retirementType: creditRetireRequestDto.retirementType,
          fromCompanyId: companyId,
        }
      );
      return new DataResponseMessageDto(
        HttpStatus.OK,
        this.helperService.formatReqMessagesString(
          "creditTransaction.retirementReqCreated",
          []
        ),
        {
          id: newRetireId,
          amount: creditRetireRequestDto.amount,
        }
      );
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  public async creditRetirementAction(
    retirementAction: CreditRetireActionDto,
    user: User
  ) {
    try {
      const creditRetireRequest =
        await this.creditTransactionsEntityRepository.findOne({
          where: { id: retirementAction.transactionId },
        });
      if (!creditRetireRequest) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "project.creditRetirementRequestNotExists",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      if (creditRetireRequest.status != CreditTransactionStatusEnum.PENDING) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "project.creditRetirementRequestNotPending",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      const projectCompany = await this.companyService.findByCompanyId(
        creditRetireRequest.senderId
      );
      if (projectCompany.state == CompanyState.SUSPENDED) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "project.companyInDeactivatedState",
            []
          ),
          HttpStatus.UNAUTHORIZED
        );
      }
      if (
        retirementAction.action == RetirementACtionEnum.ACCEPT ||
        retirementAction.action == RetirementACtionEnum.REJECT
      ) {
        if (
          user.companyRole != CompanyRole.DESIGNATED_NATIONAL_AUTHORITY ||
          ![Role.Admin, Role.Root].includes(user.role)
        ) {
          throw new HttpException(
            this.helperService.formatReqMessagesString(
              "creditTransaction.noRetireActionPermission",
              []
            ),
            HttpStatus.BAD_REQUEST
          );
        }
      } else if (retirementAction.action == RetirementACtionEnum.CANCEL) {
        if (
          user.companyRole != CompanyRole.PROJECT_DEVELOPER ||
          user.role != Role.Admin
        ) {
          throw new HttpException(
            this.helperService.formatReqMessagesString(
              "project.notAuthorizedProjectParticipant",
              []
            ),
            HttpStatus.BAD_REQUEST
          );
        }
        if (user.companyId != creditRetireRequest.senderId) {
          throw new HttpException(
            this.helperService.formatReqMessagesString(
              "project.notOwnRetirementRequest",
              []
            ),
            HttpStatus.BAD_REQUEST
          );
        }
      }
      await this.programmeLedgerService.retirementRequestAction(
        creditRetireRequest,
        retirementAction,
        user
      );

      const auditLogTypes: Record<RetirementACtionEnum, ProjectAuditLogType> = {
        [RetirementACtionEnum.ACCEPT]: ProjectAuditLogType.RETIRE_APPROVED,
        [RetirementACtionEnum.REJECT]: ProjectAuditLogType.RETIRE_REJECTED,
        [RetirementACtionEnum.CANCEL]: ProjectAuditLogType.RETIRE_CANCELLED,
      };

      const logType = auditLogTypes[retirementAction.action];

      await this.documentManagementService.logProjectStage(
        creditRetireRequest.projectRefId,
        logType,
        user.id,
        undefined,
        {
          amount: creditRetireRequest.amount,
          remarks: retirementAction.remarks,
          retirementType: creditRetireRequest.retirementType,
          fromCompanyId: creditRetireRequest.senderId,
        }
      );
      return new DataResponseMessageDto(
        HttpStatus.OK,
        this.helperService.formatReqMessagesString(
          "creditTransaction.creditRetirementReqAction",
          [retirementAction.action.toLowerCase()]
        ),
        {
          amount: creditRetireRequest.amount,
        }
      );
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  // Mongolia NCR demo: cross-border ITMO transfer — modeled closely on
  // createRetireRequest/creditRetirementAction above (same PD-request →
  // DNA-accept/reject/PD-cancel shape), but kept as a distinct event: a
  // live credit leaving Mongolia's domestic stock via a bilateral
  // Article 6.2 transfer, not a permanent cancellation. See docs/DEVELOPMENT_LOG.md's
  // Corresponding Adjustment correction note.
  public async createInternationalTransferRequest(
    dto: CreditInternationalTransferRequestDto,
    user: User
  ) {
    try {
      if (
        user.companyRole != CompanyRole.PROJECT_DEVELOPER ||
        user.role != Role.Admin
      ) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.noTransferPermission",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      const companyId = user.companyId;
      const company = await this.companyService.findByCompanyId(companyId);
      if (!company) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "project.noCompanyExistingInSystem",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      const creditBlock = await this.creditBlocksEntityRepository.findOne({
        where: { creditBlockId: dto.blockId },
      });
      if (!creditBlock) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.creditBlockNotExists",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      if (creditBlock.ownerCompanyId != companyId) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.creditBlockDoesNotOwnBySender",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      if (
        creditBlock.creditAmount - creditBlock.reservedCreditAmount <
        dto.amount
      ) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.notEnoughCreditAmount",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      const newTransferId = await this.counterService.incrementCount(
        CounterType.CREDIT_TRANSACTIONS,
        0
      );
      await this.programmeLedgerService.addInternationalTransferRequest(
        newTransferId,
        dto,
        user
      );

      // Tier 3 (report Section 5.2, step 2): make this request visible to
      // Authority users for net-transfer-volume sign-off — same
      // register/Pending-Sign-offs pattern the existing domestic
      // transfer already uses.
      await this.approvalGateService.register(
        ApprovalGateTargetType.INTERNATIONAL_TRANSFER,
        newTransferId,
        {
          fromCompany: company.name,
          receivingParty: dto.country,
          organizationName: dto.organizationName,
          amount: `${dto.amount} tCO2e`,
          blockId: dto.blockId,
        },
        user
      );

      await this.documentManagementService.logProjectStage(
        creditBlock.projectRefId,
        ProjectAuditLogType.INTERNATIONAL_TRANSFER_REQUESTED,
        user.id,
        undefined,
        {
          amount: dto.amount,
          remarks: dto.remarks,
          country: dto.country,
          organizationName: dto.organizationName,
          fromCompanyId: companyId,
        }
      );
      return new DataResponseMessageDto(
        HttpStatus.OK,
        this.helperService.formatReqMessagesString(
          "creditTransaction.internationalTransferReqCreated",
          []
        ),
        {
          id: newTransferId,
          amount: dto.amount,
        }
      );
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  public async internationalTransferAction(
    transferAction: CreditInternationalTransferActionDto,
    user: User
  ) {
    try {
      const internationalTransferRequest =
        await this.creditTransactionsEntityRepository.findOne({
          where: { id: transferAction.transactionId },
        });
      if (!internationalTransferRequest) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "project.creditRetirementRequestNotExists",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      if (
        internationalTransferRequest.status !=
        CreditTransactionStatusEnum.PENDING
      ) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "project.creditRetirementRequestNotPending",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
      const senderCompany = await this.companyService.findByCompanyId(
        internationalTransferRequest.senderId
      );
      if (senderCompany.state == CompanyState.SUSPENDED) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "project.companyInDeactivatedState",
            []
          ),
          HttpStatus.UNAUTHORIZED
        );
      }
      if (
        transferAction.action == RetirementACtionEnum.ACCEPT ||
        transferAction.action == RetirementACtionEnum.REJECT
      ) {
        if (
          user.companyRole != CompanyRole.DESIGNATED_NATIONAL_AUTHORITY ||
          ![Role.Admin, Role.Root].includes(user.role)
        ) {
          throw new HttpException(
            this.helperService.formatReqMessagesString(
              "creditTransaction.noRetireActionPermission",
              []
            ),
            HttpStatus.BAD_REQUEST
          );
        }
      } else if (transferAction.action == RetirementACtionEnum.CANCEL) {
        if (
          user.companyRole != CompanyRole.PROJECT_DEVELOPER ||
          user.role != Role.Admin
        ) {
          throw new HttpException(
            this.helperService.formatReqMessagesString(
              "project.notAuthorizedProjectParticipant",
              []
            ),
            HttpStatus.BAD_REQUEST
          );
        }
        if (user.companyId != internationalTransferRequest.senderId) {
          throw new HttpException(
            this.helperService.formatReqMessagesString(
              "project.notOwnRetirementRequest",
              []
            ),
            HttpStatus.BAD_REQUEST
          );
        }
      }

      if (transferAction.action == RetirementACtionEnum.ACCEPT) {
        // Tier 3 (report Section 5.2, step 2): the DNA cannot accept
        // until Registry Authority Primary + Secondary have both
        // confirmed the net transfer volume.
        const gateStatus = await this.approvalGateService.getStatus(
          ApprovalGateTargetType.INTERNATIONAL_TRANSFER,
          transferAction.transactionId
        );
        if (!gateStatus.ready) {
          throw new HttpException(
            "This international transfer requires Registry Authority Primary and Secondary sign-off (Tier 3) before it can be accepted.",
            HttpStatus.BAD_REQUEST
          );
        }

        // Tier 4 (report Section 5.2, steps 3-4): CA/ring-fence check —
        // runs BEFORE the real ledger write below, so a breach genuinely
        // blocks the accept rather than being recorded afterward.
        await this.caService.evaluateAndRegisterCaDebit(
          internationalTransferRequest.projectRefId,
          undefined,
          internationalTransferRequest.creditBlockId,
          internationalTransferRequest.amount,
          internationalTransferRequest.country,
          senderCompany,
          internationalTransferRequest.organizationName,
          user
        );

        // JCM/JCMA bilateral connector (report Section 6.1): "no ITMO
        // transfer is recorded as complete... until the JCM API endpoint
        // returns a 2xx confirmation response" -- but per the report's
        // own fallback, a JCM failure does NOT block the sovereign ledger
        // write below; it only marks the sync PENDING_BILATERAL_
        // CONFIRMATION for manual reconciliation (see jcm-api.service.ts).
        await this.jcmApiService.recordTransfer({
          transactionId: internationalTransferRequest.id,
          projectRefId: internationalTransferRequest.projectRefId,
          creditBlockId: internationalTransferRequest.creditBlockId,
          quantityTco2e: internationalTransferRequest.amount,
        });
      }

      await this.programmeLedgerService.internationalTransferRequestAction(
        internationalTransferRequest,
        transferAction,
        user
      );

      const auditLogTypes: Record<RetirementACtionEnum, ProjectAuditLogType> = {
        [RetirementACtionEnum.ACCEPT]:
          ProjectAuditLogType.INTERNATIONAL_TRANSFER_APPROVED,
        [RetirementACtionEnum.REJECT]:
          ProjectAuditLogType.INTERNATIONAL_TRANSFER_REJECTED,
        [RetirementACtionEnum.CANCEL]:
          ProjectAuditLogType.INTERNATIONAL_TRANSFER_CANCELLED,
      };

      const logType = auditLogTypes[transferAction.action];

      await this.documentManagementService.logProjectStage(
        internationalTransferRequest.projectRefId,
        logType,
        user.id,
        undefined,
        {
          amount: internationalTransferRequest.amount,
          remarks: transferAction.remarks,
          country: internationalTransferRequest.country,
          organizationName: internationalTransferRequest.organizationName,
          fromCompanyId: internationalTransferRequest.senderId,
        }
      );
      return new DataResponseMessageDto(
        HttpStatus.OK,
        this.helperService.formatReqMessagesString(
          "creditTransaction.internationalTransferReqAction",
          [transferAction.action.toLowerCase()]
        ),
        {
          amount: internationalTransferRequest.amount,
        }
      );
    } catch (error) {
      throw new HttpException(error.message, HttpStatus.BAD_REQUEST);
    }
  }

  // Phase 4.2: backs the "JCM Secretariat Response" panel on the
  // International Transfers page — read-only lookup of the sync record
  // written by jcmApiService.recordTransfer during ACCEPT.
  public async getJcmSyncStatus(transactionId: string) {
    return this.jcmApiService.getByTransactionId(transactionId);
  }

  public async queryInternationalTransfers(
    query: QueryDto,
    abilityCondition: string,
    user: User
  ): Promise<DataListResponseDto> {
    if (user.companyRole == CompanyRole.PROJECT_DEVELOPER) {
      const onlyOwn: FilterEntry = {
        key: "senderId",
        value: user.companyId,
        operation: "=",
      };
      query.filterAnd
        ? query.filterAnd.push(onlyOwn)
        : (query.filterAnd = [onlyOwn]);
    } else if (user.companyRole == CompanyRole.INDEPENDENT_CERTIFIER) {
      throw new HttpException(
        this.helperService.formatReqMessagesString(
          "creditTransaction.unauthorized",
          []
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    const resp = await this.creditBlockInternationalTransfersViewEntityRepository
      .createQueryBuilder("creditTx")
      .where(this.helperService.generateWhereSQL(query, abilityCondition))
      .orderBy(
        query?.sort?.key && query.sort.key == "status"
          ? `"${query.sort.key}"::text`
          : `"${query.sort.key}"`,
        query?.sort?.order,
        query?.sort?.nullFirst !== undefined
          ? query?.sort?.nullFirst === true
            ? "NULLS FIRST"
            : "NULLS LAST"
          : undefined
      )
      .skip(query.size * query.page - query.size)
      .take(query.size)
      .getManyAndCount();
    return new DataListResponseDto(
      resp.length > 0 ? resp[0] : undefined,
      resp.length > 1 ? resp[1] : undefined
    );
  }

  // Mongolia NCR demo (Phase 3.2): unfiltered credit-transaction list —
  // surfaces all 10 CreditTransactionTypesEnum values in one place,
  // modeled on queryInternationalTransfers above.
  public async queryCreditTransactions(
    query: QueryDto,
    abilityCondition: string,
    user: User
  ): Promise<DataListResponseDto> {
    if (user.companyRole == CompanyRole.PROJECT_DEVELOPER) {
      const onlyOwn: FilterEntry = {
        key: "senderId",
        value: user.companyId,
        operation: "=",
      };
      query.filterAnd
        ? query.filterAnd.push(onlyOwn)
        : (query.filterAnd = [onlyOwn]);
    } else if (user.companyRole == CompanyRole.INDEPENDENT_CERTIFIER) {
      throw new HttpException(
        this.helperService.formatReqMessagesString(
          "creditTransaction.unauthorized",
          []
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    const resp = await this.creditTransactionsListViewEntityRepository
      .createQueryBuilder("creditTx")
      .where(this.helperService.generateWhereSQL(query, abilityCondition))
      .orderBy(
        query?.sort?.key && query.sort.key == "status"
          ? `"${query.sort.key}"::text`
          : `"${query.sort.key}"`,
        query?.sort?.order,
        query?.sort?.nullFirst !== undefined
          ? query?.sort?.nullFirst === true
            ? "NULLS FIRST"
            : "NULLS LAST"
          : undefined
      )
      .skip(query.size * query.page - query.size)
      .take(query.size)
      .getManyAndCount();
    return new DataListResponseDto(
      resp.length > 0 ? resp[0] : undefined,
      resp.length > 1 ? resp[1] : undefined
    );
  }

  // Mongolia NCR demo (Phase 3.3): read-only credit-block lifecycle
  // list. No PROJECT_DEVELOPER/IC ownership restriction is applied here
  // (unlike the transaction-list queries above) — a credit block's
  // lifecycle status is a registry-wide audit view, not a company-scoped
  // transaction list, so it relies purely on abilityCondition (CASL).
  public async queryCreditBlockStatuses(
    query: QueryDto,
    abilityCondition: string
  ): Promise<DataListResponseDto> {
    const resp = await this.creditBlockStatusViewEntityRepository
      .createQueryBuilder("creditBlock")
      .where(this.helperService.generateWhereSQL(query, abilityCondition))
      .orderBy(
        query?.sort?.key && `"${query?.sort?.key}"`,
        query?.sort?.order,
        query?.sort?.nullFirst !== undefined
          ? query?.sort?.nullFirst === true
            ? "NULLS FIRST"
            : "NULLS LAST"
          : undefined
      )
      .skip(query.size * query.page - query.size)
      .take(query.size)
      .getManyAndCount();
    return new DataListResponseDto(
      resp.length > 0 ? resp[0] : undefined,
      resp.length > 1 ? resp[1] : undefined
    );
  }

  // §8.5.2 national registry accounts — full breakdown across all tagged
  // government accounts (Reserve, Adaptation, Government/OMGE, etc.),
  // plus the current withholding-percentage configuration.
  private assertNationalAccountsAccess(user: User): void {
    if (
      user.companyRole !== CompanyRole.MINISTRY &&
      user.companyRole !== CompanyRole.DESIGNATED_NATIONAL_AUTHORITY
    ) {
      throw new HttpException(
        this.helperService.formatReqMessagesString(
          "creditTransaction.nationalAccountsUnauthorized",
          []
        ),
        HttpStatus.FORBIDDEN
      );
    }
  }

  public async queryNationalAccounts(
    user: User
  ): Promise<{
    balances: NationalAccountBalancesViewEntity[];
    config: RegistryAccountConfigEntity[];
  }> {
    this.assertNationalAccountsAccess(user);
    // node-postgres returns bigint/SUM() columns as strings (ownerCompanyId
    // is `bigint` on CreditBlocksEntity, balance is a SUM()), so raw rows
    // come back as e.g. {ownerCompanyId: "10", balance: "450"} despite
    // both being typed `number` here — coerce both, same as
    // queryPublicReserveAccountBalance already does for balance, so
    // callers don't get a mix of string (real rows) and number
    // (placeholder rows) values for the same field.
    const existingBalances = (
      await this.nationalAccountBalancesViewEntityRepository
        .createQueryBuilder("account")
        .where("account.accountTag != :holding", { holding: "holding" })
        .getMany()
    ).map((row) => ({
      ...row,
      ownerCompanyId: Number(row.ownerCompanyId),
      balance: Number(row.balance),
    }));
    // §8.5.2 names 9 government-scoped account types (Holding is excluded —
    // it's per-participant, already shown via Credit Balance). Only Reserve,
    // Adaptation, and Government currently have any real activity; show the
    // rest at a real zero balance rather than hiding them, so the full
    // taxonomy stays visible even before the remaining account types are
    // wired up — no transaction routes credits into them yet (see
    // docs/HANDOVER.md, Known limitations).
    const existingTags = new Set(existingBalances.map((b) => b.accountTag));
    const ministryCompany = await this.companyRepository.findOne({
      where: { companyRole: CompanyRole.MINISTRY },
    });
    const placeholders = Object.values(GovernmentCreditAccounts)
      .filter((accountType) => !existingTags.has(accountType))
      .map((accountType) =>
        plainToClass(NationalAccountBalancesViewEntity, {
          accountTag: accountType,
          ownerCompanyId: ministryCompany?.companyId ?? null,
          ownerName: ministryCompany?.name ?? "Unassigned",
          balance: 0,
        })
      );
    const balances = [...existingBalances, ...placeholders];
    const config = await this.registryAccountConfigRepository.find();
    return { balances, config };
  }

  // Unauthenticated, per §8.14.6 — only the Reserve account's aggregate
  // balance is disclosed here, not the full national-accounts breakdown.
  public async queryPublicReserveAccountBalance(): Promise<{
    accountType: GovernmentCreditAccounts;
    balance: number;
  }> {
    const reserveRows = await this.nationalAccountBalancesViewEntityRepository
      .createQueryBuilder("account")
      .where("account.accountTag = :reserve", {
        reserve: GovernmentCreditAccounts.RESERVE,
      })
      .getMany();
    const balance = reserveRows.reduce(
      (sum, row) => sum + Number(row.balance),
      0
    );
    return { accountType: GovernmentCreditAccounts.RESERVE, balance };
  }

  // Only Reserve and Adaptation are deducted together at issuance
  // (programme-ledger.service.ts issueCredits) — their combined withholding
  // must not exceed 100% of the verified amount, or netAmount goes negative.
  private readonly WITHHOLDING_ACCOUNT_TYPES = [
    GovernmentCreditAccounts.RESERVE,
    GovernmentCreditAccounts.ADAPTATION,
    GovernmentCreditAccounts.LOCAL,
  ];

  public async updateAccountConfig(
    accountType: GovernmentCreditAccounts,
    withholdingPercentage: number,
    user: User
  ): Promise<RegistryAccountConfigEntity> {
    this.assertNationalAccountsAccess(user);
    if (withholdingPercentage < 0 || withholdingPercentage > 100) {
      throw new HttpException(
        this.helperService.formatReqMessagesString(
          "creditTransaction.invalidWithholdingPercentage",
          []
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    if (this.WITHHOLDING_ACCOUNT_TYPES.includes(accountType)) {
      const otherAccountTypes = this.WITHHOLDING_ACCOUNT_TYPES.filter(
        (type) => type !== accountType
      );
      const otherConfigs = await this.registryAccountConfigRepository.find({
        where: { accountType: In(otherAccountTypes) },
      });
      const otherPercentageTotal = otherConfigs.reduce(
        (sum, config) => sum + Number(config.withholdingPercentage),
        0
      );
      if (withholdingPercentage + otherPercentageTotal > 100) {
        throw new HttpException(
          this.helperService.formatReqMessagesString(
            "creditTransaction.combinedWithholdingPercentageExceeds100",
            []
          ),
          HttpStatus.BAD_REQUEST
        );
      }
    }
    const config = plainToClass(RegistryAccountConfigEntity, {
      accountType,
      withholdingPercentage,
      updatedTime: new Date().getTime(),
      updatedBy: user.id,
    });
    return this.registryAccountConfigRepository.save(config);
  }

  public async handleTransactionRecords(
    creditBlock: CreditBlocksEntity,
    em: EntityManager
  ) {
    if (creditBlock.txType == TxType.ISSUE) {
      const id = await this.counterService.incrementCount(
        CounterType.CREDIT_TRANSACTIONS,
        0
      );
      const newIssueRecord = plainToClass(CreditTransactionsEntity, {
        id: id,
        senderId: creditBlock.previousOwnerCompanyId,
        recieverId: creditBlock.ownerCompanyId,
        type: CreditTransactionTypesEnum.ISSUED,
        status: CreditTransactionStatusEnum.COMPLETED,
        creditBlockId: creditBlock.creditBlockId,
        serialNumber: creditBlock.serialNumber,
        amount: creditBlock.creditAmount,
        projectRefId: creditBlock.projectRefId,
      });
      await em.save(CreditTransactionsEntity, newIssueRecord);
      await em.update(
        CreditBlocksEntity,
        { creditBlockId: creditBlock.creditBlockId },
        { creditLifecycleStatus: CreditLifecycleStatus.ISSUED }
      );
    } else if (creditBlock.txType == TxType.TRANSFER) {
      const id = await this.counterService.incrementCount(
        CounterType.CREDIT_TRANSACTIONS,
        0
      );
      const newTranferRecord = plainToClass(CreditTransactionsEntity, {
        id: id,
        senderId: creditBlock.previousOwnerCompanyId,
        recieverId: creditBlock.ownerCompanyId,
        type: CreditTransactionTypesEnum.TRANSFERED,
        status: CreditTransactionStatusEnum.COMPLETED,
        creditBlockId: creditBlock.creditBlockId,
        serialNumber: creditBlock.serialNumber,
        amount: creditBlock.creditAmount,
        projectRefId: creditBlock.projectRefId,
      });
      await em.save(CreditTransactionsEntity, newTranferRecord);
      await em.update(
        CreditBlocksEntity,
        { creditBlockId: creditBlock.creditBlockId },
        { creditLifecycleStatus: CreditLifecycleStatus.TRANSFERRED }
      );
    } else if (creditBlock.txType == TxType.RETIRE_REQ) {
      const newRetireReq =
        creditBlock.transactionRecords[
          creditBlock.transactionRecords.length - 1
        ];
      const txData: CreditRetireRequestDto = creditBlock.txData;
      const newTranferRecord = plainToClass(CreditTransactionsEntity, {
        id: newRetireReq.id,
        senderId: creditBlock.ownerCompanyId,
        recieverId: 0,
        type:
          txData.retirementType === CreditRetirementTypeEnum.VOLUNTARY_CANCELLATIONS
            ? CreditTransactionTypesEnum.VOLUNTARY_CANCELLATION
            : CreditTransactionTypesEnum.RETIRED,
        status: CreditTransactionStatusEnum.PENDING,
        creditBlockId: creditBlock.creditBlockId,
        serialNumber: creditBlock.serialNumber,
        amount: txData.amount,
        projectRefId: creditBlock.projectRefId,
        retirementType: txData.retirementType,
        remarks: txData.remarks,
        country: txData.country,
        organizationName: txData.organizationName,
      });
      await em.save(CreditTransactionsEntity, newTranferRecord);
      await em.update(
        CreditBlocksEntity,
        { creditBlockId: creditBlock.creditBlockId },
        { creditLifecycleStatus: CreditLifecycleStatus.RETIREMENT_REQUESTED }
      );
    } else if (creditBlock.txType == TxType.RETIRE) {
      const txData: CreditRetireActionDto = creditBlock.txData;
      const transactionRecordIndex = creditBlock.transactionRecords.findIndex(
        (e) => e.id == txData.transactionId
      );
      const retireRequestRecord =
        creditBlock.transactionRecords[transactionRecordIndex];
      let updatedTranferRecord: CreditTransactionsEntity;
      if (retireRequestRecord.status == CreditTransactionStatusEnum.COMPLETED) {
        updatedTranferRecord = plainToClass(CreditTransactionsEntity, {
          status: retireRequestRecord.status,
          creditBlockId: creditBlock.creditBlockId,
          serialNumber: creditBlock.serialNumber,
        });
      } else {
        updatedTranferRecord = plainToClass(CreditTransactionsEntity, {
          status: retireRequestRecord.status,
        });
      }
      await em.update(
        CreditTransactionsEntity,
        { id: txData.transactionId },
        updatedTranferRecord
      );
      const isVoluntaryCancellation =
        retireRequestRecord.type === CreditTransactionTypesEnum.VOLUNTARY_CANCELLATION;
      const retireLifecycleStatusMap: Partial<
        Record<CreditTransactionStatusEnum, CreditLifecycleStatus>
      > = {
        [CreditTransactionStatusEnum.COMPLETED]: isVoluntaryCancellation
          ? CreditLifecycleStatus.CANCELLED
          : CreditLifecycleStatus.RETIRED,
        [CreditTransactionStatusEnum.REJECTED]:
          CreditLifecycleStatus.RETIREMENT_REJECTED,
        [CreditTransactionStatusEnum.CANCELLED]:
          CreditLifecycleStatus.RETIREMENT_CANCELLED,
      };
      const retireLifecycleStatus =
        retireLifecycleStatusMap[retireRequestRecord.status];
      if (retireLifecycleStatus) {
        await em.update(
          CreditBlocksEntity,
          { creditBlockId: creditBlock.creditBlockId },
          { creditLifecycleStatus: retireLifecycleStatus }
        );
      }
    } else if (creditBlock.txType == TxType.TRANSFER_INTL_REQ) {
      const newTransferReq =
        creditBlock.transactionRecords[
          creditBlock.transactionRecords.length - 1
        ];
      const txData: CreditInternationalTransferRequestDto =
        creditBlock.txData;
      const newTranferRecord = plainToClass(CreditTransactionsEntity, {
        id: newTransferReq.id,
        senderId: creditBlock.ownerCompanyId,
        recieverId: 0,
        type: CreditTransactionTypesEnum.INTERNATIONAL_TRANSFER,
        status: CreditTransactionStatusEnum.PENDING,
        creditBlockId: creditBlock.creditBlockId,
        serialNumber: creditBlock.serialNumber,
        amount: txData.amount,
        projectRefId: creditBlock.projectRefId,
        remarks: txData.remarks,
        country: txData.country,
        organizationName: txData.organizationName,
      });
      await em.save(CreditTransactionsEntity, newTranferRecord);
      await em.update(
        CreditBlocksEntity,
        { creditBlockId: creditBlock.creditBlockId },
        {
          creditLifecycleStatus:
            CreditLifecycleStatus.INTERNATIONAL_TRANSFER_REQUESTED,
        }
      );
    } else if (creditBlock.txType == TxType.TRANSFER_INTL) {
      const txData: CreditInternationalTransferActionDto = creditBlock.txData;
      const transactionRecordIndex = creditBlock.transactionRecords.findIndex(
        (e) => e.id == txData.transactionId
      );
      const transferRequestRecord =
        creditBlock.transactionRecords[transactionRecordIndex];
      let updatedTranferRecord: CreditTransactionsEntity;
      if (
        transferRequestRecord.status == CreditTransactionStatusEnum.COMPLETED
      ) {
        updatedTranferRecord = plainToClass(CreditTransactionsEntity, {
          status: transferRequestRecord.status,
          creditBlockId: creditBlock.creditBlockId,
          serialNumber: creditBlock.serialNumber,
        });
      } else {
        updatedTranferRecord = plainToClass(CreditTransactionsEntity, {
          status: transferRequestRecord.status,
        });
      }
      await em.update(
        CreditTransactionsEntity,
        { id: txData.transactionId },
        updatedTranferRecord
      );
      const internationalTransferLifecycleStatusMap: Partial<
        Record<CreditTransactionStatusEnum, CreditLifecycleStatus>
      > = {
        [CreditTransactionStatusEnum.COMPLETED]:
          CreditLifecycleStatus.INTERNATIONALLY_TRANSFERRED,
        [CreditTransactionStatusEnum.REJECTED]:
          CreditLifecycleStatus.INTERNATIONAL_TRANSFER_REJECTED,
        [CreditTransactionStatusEnum.CANCELLED]:
          CreditLifecycleStatus.INTERNATIONAL_TRANSFER_CANCELLED,
      };
      const internationalTransferLifecycleStatus =
        internationalTransferLifecycleStatusMap[transferRequestRecord.status];
      if (internationalTransferLifecycleStatus) {
        await em.update(
          CreditBlocksEntity,
          { creditBlockId: creditBlock.creditBlockId },
          { creditLifecycleStatus: internationalTransferLifecycleStatus }
        );
      }
    } else if (creditBlock.txType == TxType.CREDIT_BLOCK_SPLIT) {
      await em.update(
        CreditBlocksEntity,
        { creditBlockId: creditBlock.creditBlockId },
        { creditLifecycleStatus: CreditLifecycleStatus.SPLIT }
      );
    }
    await this.aefReportManagementService.handleAefRecord(creditBlock, em);
  }

  public async queryCreditBalances(
    query: QueryDto,
    abilityCondition: string,
    user: User
  ): Promise<DataListResponseDto> {
    if (user.companyRole == CompanyRole.PROJECT_DEVELOPER) {
      const onlyOwn: FilterEntry = {
        key: "receiverId",
        value: user.companyId,
        operation: "=",
      };
      query.filterAnd
        ? query.filterAnd.push(onlyOwn)
        : (query.filterAnd = [onlyOwn]);
    } else if (user.companyRole == CompanyRole.INDEPENDENT_CERTIFIER) {
      throw new HttpException(
        this.helperService.formatReqMessagesString(
          "creditTransaction.unauthorized",
          []
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    const resp = await this.creditBlockBalancesViewEntityRepository
      .createQueryBuilder("creditBlock")
      .where(this.helperService.generateWhereSQL(query, abilityCondition))
      .orderBy(
        query?.sort?.key && `"${query?.sort?.key}"`,
        query?.sort?.order,
        query?.sort?.nullFirst !== undefined
          ? query?.sort?.nullFirst === true
            ? "NULLS FIRST"
            : "NULLS LAST"
          : undefined
      )
      .skip(query.size * query.page - query.size)
      .take(query.size)
      .getManyAndCount();
    return new DataListResponseDto(
      resp.length > 0 ? resp[0] : undefined,
      resp.length > 1 ? resp[1] : undefined
    );
  }

  public async queryTransfers(
    query: QueryDto,
    abilityCondition: string,
    user: User
  ): Promise<DataListResponseDto> {
    if (user.companyRole == CompanyRole.PROJECT_DEVELOPER) {
      const ownTransfers: FilterEntry[] = [
        { key: "senderId", value: user.companyId, operation: "=" },
        { key: "recieverId", value: user.companyId, operation: "=" },
      ];
      query.filterOr
        ? query.filterOr.push(...ownTransfers)
        : (query.filterOr = ownTransfers);
    } else if (user.companyRole == CompanyRole.INDEPENDENT_CERTIFIER) {
      throw new HttpException(
        this.helperService.formatReqMessagesString(
          "creditTransaction.unauthorized",
          []
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    const resp = await this.creditBlockTransfersViewEntityRepository
      .createQueryBuilder("creditTx")
      .where(this.helperService.generateWhereSQL(query, abilityCondition))
      .orderBy(
        query?.sort?.key && `"${query?.sort?.key}"`,
        query?.sort?.order,
        query?.sort?.nullFirst !== undefined
          ? query?.sort?.nullFirst === true
            ? "NULLS FIRST"
            : "NULLS LAST"
          : undefined
      )
      .skip(query.size * query.page - query.size)
      .take(query.size)
      .getManyAndCount();
    return new DataListResponseDto(
      resp.length > 0 ? resp[0] : undefined,
      resp.length > 1 ? resp[1] : undefined
    );
  }

  public async queryRetirements(
    query: QueryDto,
    abilityCondition: string,
    user: User
  ): Promise<DataListResponseDto> {
    if (user.companyRole == CompanyRole.PROJECT_DEVELOPER) {
      const onlyOwn: FilterEntry = {
        key: "senderId",
        value: user.companyId,
        operation: "=",
      };
      query.filterAnd
        ? query.filterAnd.push(onlyOwn)
        : (query.filterAnd = [onlyOwn]);
    } else if (user.companyRole == CompanyRole.INDEPENDENT_CERTIFIER) {
      throw new HttpException(
        this.helperService.formatReqMessagesString(
          "creditTransaction.unauthorized",
          []
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    const resp = await this.creditBlockRetirementsViewEntityRepository
      .createQueryBuilder("creditTx")
      .where(this.helperService.generateWhereSQL(query, abilityCondition))
      .orderBy(
        query?.sort?.key && query.sort.key == "status"
          ? `"${query.sort.key}"::text`
          : `"${query.sort.key}"`,
        query?.sort?.order,
        query?.sort?.nullFirst !== undefined
          ? query?.sort?.nullFirst === true
            ? "NULLS FIRST"
            : "NULLS LAST"
          : undefined
      )
      .skip(query.size * query.page - query.size)
      .take(query.size)
      .getManyAndCount();
    return new DataListResponseDto(
      resp.length > 0 ? resp[0] : undefined,
      resp.length > 1 ? resp[1] : undefined
    );
  }
}

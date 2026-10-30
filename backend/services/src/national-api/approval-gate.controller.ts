import { JwtAuthGuard } from "@app/shared/auth/guards/jwt-auth.guard";
import { ApprovalGateService } from "@app/shared/approval-gate/approval-gate.service";
import {
  ApprovalGateRegisterDto,
  ApprovalGateSignoffDto,
  ApprovalGateStatusDto,
  ApprovalGateTransferRequestsDto,
} from "@app/shared/dto/approval.gate.signoff.dto";
import { Body, Controller, Post, Request, UseGuards } from "@nestjs/common";
import { ApiBearerAuth } from "@nestjs/swagger";

// Mongolia NCR demo: four-tier dual-signature mockup — see docs/DEVELOPMENT_LOG.md
// Phase 1. Gates a signoff record; does not replace or guard the real
// documentManagement/verify or creditTransactionsManagement/transfer
// endpoints, which the frontend calls separately once `ready` is true.
@Controller("approvalGate")
export class ApprovalGateController {
  constructor(private readonly approvalGateService: ApprovalGateService) {}

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @Post("status")
  async status(@Body() dto: ApprovalGateStatusDto) {
    return this.approvalGateService.getStatus(dto.targetType, dto.targetRef);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @Post("signoff")
  async signoff(@Body() dto: ApprovalGateSignoffDto, @Request() req) {
    return this.approvalGateService.signoff(
      dto.targetType,
      dto.targetRef,
      dto.signoffRole,
      req.user
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @Post("register")
  async register(@Body() dto: ApprovalGateRegisterDto, @Request() req) {
    return this.approvalGateService.register(
      dto.targetType,
      dto.targetRef,
      dto.payload,
      req.user
    );
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @Post("transferRequests")
  async transferRequests(@Body() dto: ApprovalGateTransferRequestsDto) {
    return this.approvalGateService.listOpenTransferRequests(dto.blockId);
  }

  @ApiBearerAuth()
  @UseGuards(JwtAuthGuard)
  @Post("pending")
  async pending(@Request() req) {
    return this.approvalGateService.listPending(req.user);
  }
}

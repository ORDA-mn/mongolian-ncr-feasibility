import { HttpException, HttpStatus, Injectable } from "@nestjs/common";
import { InjectRepository } from "@nestjs/typeorm";
import { Repository } from "typeorm";
import {
  ApprovalGateEntity,
  ApprovalGateTargetType,
} from "../entities/approval.gate.entity";
import { Designation } from "../enum/designation.enum";
import { User } from "../entities/user.entity";

export enum SignoffRole {
  PRIMARY = "PRIMARY",
  SECONDARY = "SECONDARY",
}

// Mongolia NCR demo: four-tier dual-signature mockup — see PLAN.md
// Phase 1. This gates a signoff record, not the real action itself: the
// frontend checks `ready` before calling the existing
// documentManagement/verify or creditTransactionsManagement/transfer
// endpoints, which are otherwise untouched.
@Injectable()
export class ApprovalGateService {
  constructor(
    @InjectRepository(ApprovalGateEntity)
    private readonly approvalGateRepo: Repository<ApprovalGateEntity>
  ) {}

  private toResponse(gate: ApprovalGateEntity) {
    return {
      targetType: gate.targetType,
      targetRef: gate.targetRef,
      primarySigned: !!gate.primaryUserId,
      secondarySigned: !!gate.secondaryUserId,
      ready: !!gate.primaryUserId && !!gate.secondaryUserId,
    };
  }

  async getStatus(targetType: ApprovalGateTargetType, targetRef: string) {
    const gate = await this.approvalGateRepo.findOneBy({
      targetType,
      targetRef,
    });
    if (!gate) {
      return {
        targetType,
        targetRef,
        primarySigned: false,
        secondarySigned: false,
        ready: false,
      };
    }
    return this.toResponse(gate);
  }

  async signoff(
    targetType: ApprovalGateTargetType,
    targetRef: string,
    signoffRole: SignoffRole,
    user: User
  ) {
    const expectedDesignation =
      signoffRole === SignoffRole.PRIMARY
        ? Designation.AUTHORITY_PRIMARY
        : Designation.AUTHORITY_SECONDARY;

    if (user.designation !== expectedDesignation) {
      throw new HttpException(
        `Only a user with the ${expectedDesignation} designation can sign off as ${signoffRole}`,
        HttpStatus.FORBIDDEN
      );
    }

    let gate = await this.approvalGateRepo.findOneBy({
      targetType,
      targetRef,
    });
    if (!gate) {
      gate = this.approvalGateRepo.create({ targetType, targetRef });
    }

    if (signoffRole === SignoffRole.PRIMARY) {
      gate.primaryUserId = user.id;
      gate.primarySignoffTime = new Date().getTime();
    } else {
      gate.secondaryUserId = user.id;
      gate.secondarySignoffTime = new Date().getTime();
    }

    await this.approvalGateRepo.save(gate);
    return this.toResponse(gate);
  }
}

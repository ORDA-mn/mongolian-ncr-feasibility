import { HttpException, HttpStatus, Injectable } from "@nestjs/common";
import { InjectRepository } from "@nestjs/typeorm";
import { Like, Repository } from "typeorm";
import {
  ApprovalGateEntity,
  ApprovalGateTargetType,
} from "../entities/approval.gate.entity";
import { Designation } from "../enum/designation.enum";
import { User } from "../entities/user.entity";
import { registryMessage } from "../util/registry-message";

export enum SignoffRole {
  PRIMARY = "PRIMARY",
  SECONDARY = "SECONDARY",
}

// Mongolia NCR demo: four-tier dual-signature mockup — see docs/DEVELOPMENT_LOG.md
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
      payload: gate.payload,
      primarySigned: !!gate.primaryUserId,
      secondarySigned: !!gate.secondaryUserId,
      ready: !!gate.primaryUserId && !!gate.secondaryUserId,
    };
  }

  // Called by the initiator (e.g. the Project Developer opening the
  // transfer modal) to make the pending action visible to Authority
  // users who have no other way to reach it — see Pending Sign-offs.
  // Upserts: safe to call repeatedly (e.g. on every modal render) without
  // clobbering signatures already collected.
  async register(
    targetType: ApprovalGateTargetType,
    targetRef: string,
    payload: any,
    user: User
  ) {
    let gate = await this.approvalGateRepo.findOneBy({
      targetType,
      targetRef,
    });
    if (!gate) {
      gate = this.approvalGateRepo.create({
        targetType,
        targetRef,
        initiatorUserId: user.id,
      });
    } else if (
      targetType === ApprovalGateTargetType.CREDIT_TRANSFER &&
      (gate.primaryUserId || gate.secondaryUserId)
    ) {
      // A signature covers the recipient and amount it was given.
      throw new HttpException(
        registryMessage(
          "signoff.alreadySigned",
          "This transfer request has already been signed and can't be changed. Request sign-off for a new transfer instead."
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    gate.payload = payload;
    await this.approvalGateRepo.save(gate);
    return this.toResponse(gate);
  }

  async listPending(user: User) {
    if (
      user.designation !== Designation.AUTHORITY_PRIMARY &&
      user.designation !== Designation.AUTHORITY_SECONDARY
    ) {
      return [];
    }
    const gates = await this.approvalGateRepo.find({
      order: { createdTime: "DESC" },
    });
    return gates
      .filter((gate) => {
        if (
          gate.targetType === ApprovalGateTargetType.CREDIT_TRANSFER &&
          !gate.targetRef.includes(":")
        ) {
          return false; // keyed by block only, from before per-request refs
        }
        if (gate.primaryUserId && gate.secondaryUserId) {
          return false; // already fully signed
        }
        return user.designation === Designation.AUTHORITY_PRIMARY
          ? !gate.primaryUserId
          : !gate.secondaryUserId;
      })
      .map((gate) => this.toResponse(gate));
  }

  // A domestic transfer's sign-off requests are keyed "<blockId>:<request>",
  // one per request, so several can be open on a block at once. Returns
  // the ones not yet used by a transfer.
  async listOpenTransferRequests(blockId: string) {
    const gates = await this.approvalGateRepo.find({
      where: {
        targetType: ApprovalGateTargetType.CREDIT_TRANSFER,
        targetRef: Like(`${blockId}:%`),
      },
      order: { createdTime: "DESC" },
    });
    return gates
      .filter((gate) => !gate.payload?.consumedTime)
      .map((gate) => this.toResponse(gate));
  }

  // Checks that a domestic transfer matches a fully signed, unused request
  // for the same block, recipient and amount. Call `consumeTransferRequest`
  // once the transfer has gone through, so the signatures can't be reused.
  async checkTransferRequest(
    targetRef: string | undefined,
    blockId: string,
    receiverOrgId: number,
    amount: number
  ) {
    const gate = targetRef
      ? await this.approvalGateRepo.findOneBy({
          targetType: ApprovalGateTargetType.CREDIT_TRANSFER,
          targetRef,
        })
      : null;
    if (!gate || !targetRef.startsWith(`${blockId}:`)) {
      throw new HttpException(
        registryMessage(
          "signoff.needsSignoff",
          "A domestic transfer needs Registry Authority Primary and Secondary sign-off. Request sign-off first."
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    if (!gate.primaryUserId || !gate.secondaryUserId) {
      throw new HttpException(
        registryMessage(
          "signoff.stillWaiting",
          "This transfer request is still waiting for Primary and Secondary sign-off."
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    if (gate.payload?.consumedTime) {
      throw new HttpException(
        registryMessage(
          "signoff.alreadyUsed",
          "This transfer request has already been used. Request sign-off for a new transfer."
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    if (
      Number(gate.payload?._toCompanyId) !== Number(receiverOrgId) ||
      Number(gate.payload?.amount) !== Number(amount)
    ) {
      throw new HttpException(
        registryMessage(
          "signoff.mismatch",
          "The recipient or amount differs from what was signed off."
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    return gate;
  }

  async consumeTransferRequest(gate: ApprovalGateEntity) {
    gate.payload = { ...gate.payload, consumedTime: new Date().getTime() };
    await this.approvalGateRepo.save(gate);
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
        registryMessage(
          "signoff.wrongDesignation",
          "Only a user with the {designation} designation can sign off as {role}",
          { designation: expectedDesignation, role: signoffRole }
        ),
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

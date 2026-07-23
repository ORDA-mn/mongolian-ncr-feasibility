import { Module } from "@nestjs/common";
import { TypeOrmModule } from "@nestjs/typeorm";
import { ApprovalGateEntity } from "../entities/approval.gate.entity";
import { ApprovalGateService } from "./approval-gate.service";

@Module({
  imports: [TypeOrmModule.forFeature([ApprovalGateEntity])],
  providers: [ApprovalGateService],
  exports: [ApprovalGateService],
})
export class ApprovalGateModule {}

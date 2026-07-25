import { Module } from "@nestjs/common";
import { TypeOrmModule } from "@nestjs/typeorm";
import { CaRegisterEntity } from "../entities/ca-register.entity";
import { NdcHeadroomRegisterEntity } from "../entities/ndc-headroom-register.entity";
import { CaService } from "./ca.service";
import { ApprovalGateModule } from "../approval-gate/approval-gate.module";

@Module({
  imports: [
    TypeOrmModule.forFeature([CaRegisterEntity, NdcHeadroomRegisterEntity]),
    ApprovalGateModule,
  ],
  providers: [CaService],
  exports: [CaService],
})
export class CaModule {}

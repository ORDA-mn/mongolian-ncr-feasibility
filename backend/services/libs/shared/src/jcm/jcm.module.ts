import { Logger, Module } from "@nestjs/common";
import { TypeOrmModule } from "@nestjs/typeorm";
import { JcmSyncEntity } from "../entities/jcm-sync.entity";
import { JcmApiService } from "./jcm-api.service";

@Module({
  imports: [TypeOrmModule.forFeature([JcmSyncEntity])],
  providers: [JcmApiService, Logger],
  exports: [JcmApiService],
})
export class JcmModule {}

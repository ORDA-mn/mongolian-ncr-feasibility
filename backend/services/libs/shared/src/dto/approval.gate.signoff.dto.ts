import { ApiProperty } from "@nestjs/swagger";
import { IsEnum, IsNotEmpty, IsString } from "class-validator";
import { ApprovalGateTargetType } from "../entities/approval.gate.entity";
import { SignoffRole } from "../approval-gate/approval-gate.service";

export class ApprovalGateSignoffDto {
  @ApiProperty({ enum: ApprovalGateTargetType })
  @IsEnum(ApprovalGateTargetType)
  @IsNotEmpty()
  targetType: ApprovalGateTargetType;

  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  targetRef: string;

  @ApiProperty({ enum: SignoffRole })
  @IsEnum(SignoffRole)
  @IsNotEmpty()
  signoffRole: SignoffRole;
}

export class ApprovalGateStatusDto {
  @ApiProperty({ enum: ApprovalGateTargetType })
  @IsEnum(ApprovalGateTargetType)
  @IsNotEmpty()
  targetType: ApprovalGateTargetType;

  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  targetRef: string;
}

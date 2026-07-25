import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import { IsEnum, IsNotEmpty, IsString, ValidateIf } from "class-validator";
import { RetirementACtionEnum } from "../enum/retirement.action.enum";

// Mirrors CreditRetireActionDto exactly — same ACCEPT/REJECT/CANCEL
// shape, reused as-is for the international transfer flow.
export class CreditInternationalTransferActionDto {
  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  transactionId: string;

  @ApiProperty({ enum: RetirementACtionEnum })
  @IsEnum(RetirementACtionEnum)
  @IsNotEmpty()
  action: RetirementACtionEnum;

  @ApiPropertyOptional()
  @ValidateIf(
    (o) =>
      o.action === RetirementACtionEnum.CANCEL ||
      o.action === RetirementACtionEnum.REJECT
  )
  @IsString()
  @IsNotEmpty()
  remarks?: string;
}

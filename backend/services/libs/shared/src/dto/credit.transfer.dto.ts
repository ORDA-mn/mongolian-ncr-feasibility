import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import {
  IsIn,
  IsInt,
  IsNotEmpty,
  IsOptional,
  IsPositive,
  IsString,
} from "class-validator";

export class CreditTransferDto {
  @ApiProperty()
  @IsInt()
  @IsPositive()
  @IsNotEmpty()
  receiverOrgId: number;

  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  blockId: string;

  @ApiProperty()
  @IsInt()
  @IsPositive()
  @IsNotEmpty()
  amount: number;

  // Mongolia NCR demo: when set, this transfer is treated as a first
  // ITMO transfer to a bilateral partner, triggering the Corresponding
  // Adjustment chain (feasibility report Section 5) — see PLAN.md Phase
  // 2. Left unset, a transfer is domestic and CA is not triggered.
  @ApiPropertyOptional()
  @IsOptional()
  @IsIn(["JP", "SG", "CH"])
  receivingPartyIso?: string;
}

import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import {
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

  // The signed sign-off request this transfer carries out (Mongolia NCR
  // dual sign-off). Checked and used up in transferCredits.
  @ApiPropertyOptional()
  @IsString()
  @IsOptional()
  approvalGateRef?: string;
}

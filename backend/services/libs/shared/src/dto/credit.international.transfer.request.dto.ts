import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import {
  IsInt,
  IsPositive,
  IsString,
  IsNotEmpty,
  IsOptional,
} from "class-validator";

// Mongolia NCR demo: cross-border ITMO transfer request — modeled on
// CreditRetireRequestDto's cross-border shape (free-text country/
// organizationName), but always cross-border (no retirementType gate)
// since this DTO represents a distinct event from retirement — see
// docs/DEVELOPMENT_LOG.md's Corresponding Adjustment correction note.
export class CreditInternationalTransferRequestDto {
  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  blockId: string;

  @ApiProperty()
  @IsPositive()
  @IsInt()
  @IsNotEmpty()
  amount: number;

  @ApiPropertyOptional()
  @IsOptional()
  @IsString()
  remarks?: string;

  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  country: string;

  @ApiProperty()
  @IsString()
  @IsNotEmpty()
  organizationName: string;
}

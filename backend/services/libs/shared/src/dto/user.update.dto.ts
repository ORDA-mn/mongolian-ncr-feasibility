import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import {
  IsEnum,
  IsNotEmpty,
  IsNumber,
  IsOptional,
  IsPhoneNumber,
  IsString,
} from "class-validator";
import { Designation } from "../enum/designation.enum";

export class UserUpdateDto {
  @IsNotEmpty()
  @IsNumber()
  @ApiProperty()
  id: number;

  @IsNotEmpty()
  @IsString()
  @IsOptional()
  @ApiProperty()
  name: string;

  @IsString()
  @IsOptional()
  @IsPhoneNumber(null)
  @ApiPropertyOptional()
  phoneNo: string;

  // Mongolia NCR demo: eight-role RBAC mockup — see docs/DEVELOPMENT_LOG.md Phase 1.
  @IsEnum(Designation)
  @IsOptional()
  @ApiPropertyOptional({ enum: Designation })
  designation: Designation;
}

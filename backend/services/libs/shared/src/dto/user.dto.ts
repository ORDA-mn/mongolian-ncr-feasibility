import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import { Type } from "class-transformer";
import {
  IsEmail,
  IsEnum,
  IsNotEmpty,
  IsNotEmptyObject,
  IsNumber,
  IsOptional,
  IsPhoneNumber,
  IsString,
  ValidateNested,
} from "class-validator";
import { Role } from "../casl/role.enum";
import MutuallyExclusive from "../decorators/mutualexclusive.decorator";
import { OrganisationDto } from "./organisation.dto";
import { Designation } from "../enum/designation.enum";

export class UserDto {
  @IsNotEmpty()
  @IsEmail()
  @ApiProperty()
  email: string;

  @IsNotEmpty()
  @ApiProperty({ enum: Role })
  @IsEnum(Role, {
    message: "Invalid role. Supported following roles:" + Object.values(Role),
  })
  role: Role;

  @IsNotEmpty()
  @IsString()
  @ApiProperty()
  name: string;

  @IsOptional()
  @IsString()
  @IsPhoneNumber(null)
  @ApiPropertyOptional()
  phoneNo: string;

  @IsNotEmptyObject()
  @ApiPropertyOptional()
  @IsOptional()
  @ValidateNested()
  @Type(() => OrganisationDto)
  @MutuallyExclusive("company")
  company: OrganisationDto;

  @IsNumber()
  @ApiPropertyOptional()
  @IsNotEmpty()
  @IsOptional()
  @MutuallyExclusive("company")
  companyId: number;

  password: string;

  apiKey?: string;

  // Mongolia NCR demo: eight-role RBAC mockup — see docs/PLAN.md Phase 1.
  @IsEnum(Designation)
  @IsOptional()
  @ApiPropertyOptional({ enum: Designation })
  designation?: Designation;
}

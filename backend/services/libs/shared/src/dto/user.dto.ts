import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import { Type } from "class-transformer";
import {
  IsBoolean,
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

  // Chapter 8.6.2.5 of the draft NCR regulation
  // (context/БҮЛЭГ 8. ҮНДЭСНИЙ НҮҮРСТӨРӨГЧИЙН БҮРТГЭЛ (1).docx.md) requires
  // the registering admin's position alongside name and contact info.
  // Required only for self-registration — enforced in UserService.create,
  // not here, since UserDto is also used for non-registration /user/add
  // calls where a position doesn't apply. See docs/DEVELOPMENT_LOG.md Phase 5.
  @IsOptional()
  @IsString()
  @ApiPropertyOptional()
  position?: string;

  // §8.6.2.7-9: AML/sanctions/fraud/corruption declaration, conflict-of-
  // interest declaration, data-protection/terms-of-use acceptance. Required
  // (and must be true) only on the self-registration path — see
  // UserService.create.
  @IsOptional()
  @IsBoolean()
  @ApiPropertyOptional()
  amlDeclarationAccepted?: boolean;

  @IsOptional()
  @IsBoolean()
  @ApiPropertyOptional()
  conflictOfInterestAccepted?: boolean;

  @IsOptional()
  @IsBoolean()
  @ApiPropertyOptional()
  termsAccepted?: boolean;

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

  // Mongolia NCR demo: eight-role RBAC mockup — see docs/DEVELOPMENT_LOG.md Phase 1.
  @IsEnum(Designation)
  @IsOptional()
  @ApiPropertyOptional({ enum: Designation })
  designation?: Designation;
}

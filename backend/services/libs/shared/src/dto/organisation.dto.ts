import { ApiProperty, ApiPropertyOptional } from "@nestjs/swagger";
import {
  IsArray,
  ArrayMinSize,
  IsEmail,
  IsEnum,
  IsNotEmpty,
  IsOptional,
  IsString,
  IsUrl,
  MaxLength,
  ValidateIf,
  IsPhoneNumber,
} from "class-validator";
import { CompanyRole } from "../enum/company.role.enum";
import { IsValidCountry } from "../decorators/validcountry.decorator";
import { SectoralScope } from "@undp/serial-number-gen";
import { CompanyState } from "../enum/company.state.enum";
import { GovDepartment } from "../enum/govDep.enum";
import { Ministry } from "../enum/ministry.enum";
import { KycStatus } from "../entities/company.entity";
import { IsValidProvince } from "../decorators/validProvince.decorator";

export class OrganisationDto {
  companyId: number;

  @ValidateIf(
    (c) =>
      ![
        CompanyRole.DESIGNATED_NATIONAL_AUTHORITY,
        CompanyRole.API,
        CompanyRole.MINISTRY,
      ].includes(c.companyRole)
  )
  @IsNotEmpty()
  @IsString()
  @ApiProperty()
  taxId: string;

  @ValidateIf(
    (c) =>
      ![
        CompanyRole.DESIGNATED_NATIONAL_AUTHORITY,
        CompanyRole.API,
        CompanyRole.MINISTRY,
      ].includes(c.companyRole)
  )
  @IsNotEmpty()
  @IsString()
  @ApiProperty()
  paymentId: string;

  @IsNotEmpty()
  @IsString()
  @ApiProperty()
  name: string;

  @ValidateIf(
    (c) =>
      ![CompanyRole.DESIGNATED_NATIONAL_AUTHORITY, CompanyRole.API].includes(
        c.companyRole
      )
  )
  @IsNotEmpty()
  @IsEmail()
  @ApiProperty()
  email: string;

  @ApiPropertyOptional()
  @IsArray()
  @ArrayMinSize(1)
  @MaxLength(100, { each: true })
  @IsNotEmpty({ each: true })
  @IsOptional()
  regions: string[];

  @ApiPropertyOptional()
  @IsArray()
  @MaxLength(100, { each: true })
  @IsNotEmpty({ each: true })
  @IsOptional()
  @IsValidProvince()
  provinces: string[];

  @ValidateIf(
    (c) =>
      ![CompanyRole.DESIGNATED_NATIONAL_AUTHORITY, CompanyRole.API].includes(
        c.companyRole
      )
  )
  @IsPhoneNumber(null)
  @IsNotEmpty()
  @IsString()
  @ApiPropertyOptional()
  phoneNo: string;

  @IsString()
  @ApiPropertyOptional()
  @IsNotEmpty()
  @IsOptional()
  @IsPhoneNumber(null)
  faxNo: string;

  @ValidateIf(
    (c) =>
      ![CompanyRole.DESIGNATED_NATIONAL_AUTHORITY, CompanyRole.API].includes(
        c.companyRole
      )
  )
  @IsUrl()
  @IsOptional()
  @ApiPropertyOptional()
  website: string;

  @ValidateIf(
    (c) =>
      ![CompanyRole.DESIGNATED_NATIONAL_AUTHORITY, CompanyRole.API].includes(
        c.companyRole
      )
  )
  @IsNotEmpty()
  @IsString()
  @ApiPropertyOptional()
  address: string;

  @IsOptional()
  @IsString()
  @ApiPropertyOptional()
  @MaxLength(1048576, { message: "Logo cannot exceed 1MB" })
  logo: string;

  // Chapter 8.6.2 of the draft NCR regulation
  // (context/БҮЛЭГ 8. ҮНДЭСНИЙ НҮҮРСТӨРӨГЧИЙН БҮРТГЭЛ (1).docx.md) registration
  // document uploads — same base64-in/URL-out pattern as logo above, see
  // docs/DEVELOPMENT_LOG.md Phase 5.
  @IsOptional()
  @IsString()
  @ApiPropertyOptional()
  @MaxLength(5242880, { message: "Document cannot exceed 5MB" })
  stateRegistrationCertificate?: string;

  @IsOptional()
  @IsString()
  @ApiPropertyOptional()
  @MaxLength(5242880, { message: "Document cannot exceed 5MB" })
  charterDocument?: string;

  @IsOptional()
  @IsString()
  @ApiPropertyOptional()
  @MaxLength(5242880, { message: "Document cannot exceed 5MB" })
  authorizedRepresentativeDecision?: string;

  // §8.6.2.6: "хэрэв шаардлагатай бол" (if required) — optional free text.
  @IsOptional()
  @IsString()
  @MaxLength(1000)
  @ApiPropertyOptional()
  beneficialOwnerInfo?: string;

  // Server-set only by UserService.create from KhurExchangeService, never
  // client-supplied — same pattern as kycStatus/kycScreenedAt above.
  khurStatus?: string;

  khurCheckedAt?: number;

  @IsValidCountry()
  @IsOptional()
  @ApiPropertyOptional()
  country: string;

  @IsNotEmpty()
  @ApiProperty({ enum: CompanyRole })
  @IsEnum(CompanyRole, {
    message:
      "Invalid role. Supported following roles:" + Object.values(CompanyRole),
  })
  companyRole: CompanyRole;

  @ValidateIf((c) => c.companyRole === CompanyRole.MINISTRY)
  @IsNotEmpty()
  @IsString()
  @ApiProperty()
  nameOfMinister: string;

  @ValidateIf((c) => c.companyRole === CompanyRole.MINISTRY)
  @ApiProperty({ enum: GovDepartment })
  @IsNotEmpty()
  @IsEnum(GovDepartment, {
    message:
      "Invalid Government Department. Supported following Departments:" +
      Object.values(GovDepartment),
  })
  govDep: GovDepartment;

  @ValidateIf((c) => c.companyRole === CompanyRole.MINISTRY)
  @ApiProperty({ enum: Ministry })
  @IsNotEmpty()
  @IsEnum(Ministry, {
    message:
      "Invalid sector. Supported following sector:" + Object.values(Ministry),
  })
  ministry: Ministry;

  @ValidateIf((c) => c.companyRole === CompanyRole.MINISTRY)
  @IsArray()
  @ArrayMinSize(1)
  @MaxLength(100, { each: true })
  @IsNotEmpty({ each: true })
  @IsEnum(SectoralScope, {
    each: true,
    message:
      "Invalid sectoral scope. Supported following sectoral scope:" +
      Object.values(SectoralScope),
  })
  @ApiProperty({
    type: [String],
    enum: Object.values(SectoralScope),
  })
  sectoralScope: SectoralScope[];

  createdTime: number;

  geographicalLocationCordintes?: any;

  // Phase 4.4: set server-side by UserService.create from
  // KycScreeningService, never client-supplied — same pattern as
  // createdTime/geographicalLocationCordintes above.
  kycStatus?: KycStatus;

  kycScreenedAt?: number;

  @IsOptional()
  @IsEnum(CompanyState, {
    message:
      "Invalid state. Supported following roles:" + Object.values(CompanyState),
  })
  state: CompanyState;
}

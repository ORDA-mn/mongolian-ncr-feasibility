import { HttpException, HttpStatus, Injectable } from "@nestjs/common";
import { ConfigService } from "@nestjs/config";
import { HelperService } from "../util/helpers.service";
import { CreditSerialUseCode } from "../enum/credit.serial.use.code.enum";

@Injectable()
export class SerialNumberManagementService {
  constructor(
    private readonly configService: ConfigService,
    private readonly helperService: HelperService
  ) {}

  public getProjectSerialNumber(projectId: number): string {
    if (
      projectId < 1 ||
      projectId > this.configService.get("serialNumber.maxProjectId")
    ) {
      throw new HttpException(
        this.helperService.formatReqMessagesString(
          "serialNumber.projectIdOutOfRange",
          []
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    const creditIdentifier = this.configService.get(
      "serialNumber.creditIdentifier"
    );
    const originatingPartyId = this.configService.get("systemCountry");
    const firstTransferringPartyId = this.configService.get(
      "serialNumber.firstTransferringPartyId"
    );
    const sep = this.configService.get("serialNumber.seperator");
    return `${creditIdentifier}${sep}${originatingPartyId}${sep}${firstTransferringPartyId}${sep}${projectId}`;
  }

  public getCreditBlockSerialNumber(
    serialNumberPrefix: string,
    creditAmount: number,
    vintage: string,
    alreadyIssuedCreditAmount?: number,
    useCode: CreditSerialUseCode = CreditSerialUseCode.DOMESTIC
  ): string {
    const blockStart = alreadyIssuedCreditAmount
      ? alreadyIssuedCreditAmount + 1
      : 1;
    const blockEnd = blockStart + creditAmount - 1;
    const sep = this.configService.get("serialNumber.seperator");
    return (
      serialNumberPrefix +
      `${sep}${blockStart}${sep}${blockEnd}${sep}${vintage}${sep}${useCode}`
    );
  }

  public splitCreditBlockSerialNumber(
    serialNumber: string,
    transferingAmount: number
  ) {
    const currentBlockStart = this.getBlockStart(serialNumber);
    const currentBlockEnd = this.getBlockEnd(serialNumber);
    const totalCreditsInBlock = currentBlockEnd - currentBlockStart + 1;
    if (transferingAmount >= totalCreditsInBlock) {
      throw new HttpException(
        this.helperService.formatReqMessagesString(
          "serialNumber.transferAmountExceedsCreditBlockSize",
          []
        ),
        HttpStatus.BAD_REQUEST
      );
    }
    const firstBlocStart = currentBlockStart;
    const firstBlockEnd = currentBlockEnd - transferingAmount;
    const secondBlockStart = currentBlockEnd - transferingAmount + 1;
    const secondBlockEnd = currentBlockEnd;

    const vintage = this.getVintage(serialNumber);
    const projectSerialNumberPrefix =
      this.getProjectSerailNumberPerfix(serialNumber);
    const sep = this.configService.get("serialNumber.seperator");
    // A split describes the block's size/range changing, not a disposition
    // event — both halves carry the use code forward unchanged. Callers
    // that split as part of a disposition (transfer/retirement accept)
    // should rewrite the disposed half's use code via withUseCode.
    const useCode = this.getUseCode(serialNumber);
    const useCodeSuffix = useCode ? `${sep}${useCode}` : "";
    return {
      firstSerialNumber:
        projectSerialNumberPrefix +
        `${sep}${firstBlocStart}${sep}${firstBlockEnd}${sep}${vintage}${useCodeSuffix}`,
      secondSerialNumber:
        projectSerialNumberPrefix +
        `${sep}${secondBlockStart}${sep}${secondBlockEnd}${sep}${vintage}${useCodeSuffix}`,
    };
  }

  public getUseCode(serialNumber: string): CreditSerialUseCode | undefined {
    const sep = this.configService.get("serialNumber.seperator");
    return serialNumber.split(sep)[7] as CreditSerialUseCode | undefined;
  }

  // Rewrites (or adds, for legacy 7-component serials) the 8th use-code
  // component only — components 1-7 (identifiers, block range, vintage)
  // are left untouched. Used at disposition time (transfer/retirement
  // accept), not at issuance.
  public withUseCode(
    serialNumber: string,
    useCode: CreditSerialUseCode
  ): string {
    const sep = this.configService.get("serialNumber.seperator");
    const parts = serialNumber.split(sep);
    parts[7] = useCode;
    return parts.slice(0, 8).join(sep);
  }

  private getBlockStart(serailNumber: string): number {
    const sep = this.configService.get("serialNumber.seperator");
    return Number(serailNumber.split(sep)[4]);
  }

  private getBlockEnd(serailNumber: string): number {
    const sep = this.configService.get("serialNumber.seperator");
    return Number(serailNumber.split(sep)[5]);
  }

  public getVintage(serailNumber: string): string {
    const sep = this.configService.get("serialNumber.seperator");
    return serailNumber.split(sep)[6];
  }

  private getProjectSerailNumberPerfix(serialNumber: string): string {
    const sep = this.configService.get("serialNumber.seperator");
    const parts = serialNumber.split(sep);
    return parts.slice(0, 4).join(sep);
  }

  public getCreditBlockId(serialNumber: string): string {
    const sep = this.configService.get("serialNumber.seperator");
    const parts = serialNumber.split(sep);
    return parts.slice(0, 5).join(sep);
  }

  public getBlockStartId(serialNumber: string) {
    const projectSerialNumberPrefix =
      this.getProjectSerailNumberPerfix(serialNumber);
    const vintage = this.getVintage(serialNumber);
    const blockStart = this.getBlockStart(serialNumber);
    const sep = this.configService.get("serialNumber.seperator");
    return (
      projectSerialNumberPrefix +
      `${sep}${blockStart}${sep}${blockStart}${sep}${vintage}`
    );
  }

  public getBlockEndId(serialNumber: string) {
    const projectSerialNumberPrefix =
      this.getProjectSerailNumberPerfix(serialNumber);
    const vintage = this.getVintage(serialNumber);
    const blockEnd = this.getBlockEnd(serialNumber);
    const sep = this.configService.get("serialNumber.seperator");
    return (
      projectSerialNumberPrefix +
      `${sep}${blockEnd}${sep}${blockEnd}${sep}${vintage}`
    );
  }

  public getAuthorizationId(projectId: string, authTime: number) {
    const date = new Date(authTime);
    const day = String(date.getDate()).padStart(2, "0");
    const month = String(date.getMonth() + 1).padStart(2, "0"); // Months are 0-based
    const year = String(date.getFullYear()).slice(-2);
    const dateFormat = `${day}${month}${year}`;
    return `${dateFormat}${this.configService.get(
      "systemCountryCode"
    )}${projectId}`;
  }
}

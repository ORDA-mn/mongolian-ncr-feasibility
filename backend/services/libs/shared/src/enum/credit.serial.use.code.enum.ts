// Art 8.9 serial number's 8th ("use code") component. Fixed at disposition
// (transfer/retirement accept), not at issuance — see
// serial-number-management.service.ts's withUseCode/getUseCode and their
// call sites in programme-ledger.service.ts for the rationale: at issuance
// a credit is generic and doesn't yet know how it will be used.
export enum CreditSerialUseCode {
  DOMESTIC = "D",
  ARTICLE_6_2 = "T62",
  ARTICLE_6_4 = "T64",
  VOLUNTARY = "V",
}

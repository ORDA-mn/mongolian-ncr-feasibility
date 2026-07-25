export enum CreditTransactionTypesEnum {
  ISSUED = "Issued",
  TRANSFERED = "Transfered",
  RETIRED = "Retired",
  // Mongolia NCR demo: distinct from TRANSFERED (domestic) and RETIRED
  // (permanent cancellation) — a live credit leaving Mongolia's
  // domestic stock via a bilateral Article 6.2 ITMO transfer.
  INTERNATIONAL_TRANSFER = "InternationalTransfer",
}

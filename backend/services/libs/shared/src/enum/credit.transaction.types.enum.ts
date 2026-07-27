export enum CreditTransactionTypesEnum {
  ISSUED = "Issued",
  TRANSFERED = "Transfered",
  RETIRED = "Retired",
  // Mongolia NCR demo: distinct from TRANSFERED (domestic) and RETIRED
  // (permanent cancellation) — a live credit leaving Mongolia's
  // domestic stock via a bilateral Article 6.2 ITMO transfer.
  INTERNATIONAL_TRANSFER = "InternationalTransfer",
  // Splits CreditRetirementTypeEnum.VOLUNTARY_CANCELLATIONS out of RETIRED
  // into its own top-level type — live, wired in addRetireRequest.
  VOLUNTARY_CANCELLATION = "VoluntaryCancellation",
  // Taxonomy-complete per the report's 10-type target; no live
  // create-endpoint yet (no Art 6.4 crediting-mechanism flow exists).
  ARTICLE_6_4_TRANSFER = "Article64Transfer",
  // Taxonomy-only — non-Art.6 voluntary-market export, no live create-endpoint yet.
  VOLUNTARY_MARKET_TRANSFER = "VoluntaryMarketTransfer",
  // Taxonomy-only — surfaces a CaRegisterEntity debit in-list; no live wiring yet.
  CORRESPONDING_ADJUSTMENT_DEBIT = "CorrespondingAdjustmentDebit",
  // Taxonomy-only — exposes the existing silent TxType.CREDIT_BLOCK_SPLIT
  // ledger event; no live wiring yet.
  CREDIT_BLOCK_SPLIT = "CreditBlockSplit",
  // Taxonomy-only — admin correction of a previously COMPLETED row; no live wiring yet.
  REVERSAL = "Reversal",
}

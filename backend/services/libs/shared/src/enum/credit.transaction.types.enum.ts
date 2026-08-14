// Mongolia NCR demo transfer-type taxonomy.
//
// CAVEAT (corrected 2026-08-14): this was built against the feasibility
// report's gloss of draft NCR Reg. §8.12.1 — "bilateral ITMO, domestic,
// OMGE cancellation, adaptation levy, reserve, retirement, reversal" —
// which turns out to misdescribe the regulation. §8.12.1.1's actual ten
// types are: (1) domestic inter-account; (2) international first transfer;
// (3) to the receiving Party's registry; (4) to the Article 6 international
// registry; (5) for other international mitigation purposes; (6) to the
// Cancellation account; (7) to the Closure account; (8) to the Reserve
// account; (9) to the Government account; (10) correction transfer.
// OMGE and the adaptation share are issuance-stage deductions under
// §8.10.4.1.6-.7, not transfer types at all.
//
// So this enum does NOT implement §8.12.1.1. Gaps: no transfer-to-Reserve
// or transfer-to-Government type, and no split between (3) and (4). Extra:
// CORRESPONDING_ADJUSTMENT_DEBIT and CREDIT_BLOCK_SPLIT are ledger events,
// not regulatory transfer types.
//
// Deliberately NOT realigned: UNDP HQ has the real transfer-type taxonomy
// in development for the next open-source release (docs/UNDP-team-comments.md),
// so rebuilding to match §8.12.1.1 now risks work that gets torn out.
// Revisit once their release lands.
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
  // Taxonomy-only — no live create-endpoint yet (no Art 6.4
  // crediting-mechanism flow exists). Closest §8.12.1.1 analogue is
  // (4), transfer to the Article 6 international registry.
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

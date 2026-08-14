// Mongolia NCR demo: credit-transaction taxonomy, aligned to draft NCR
// Regulation §8.12.1.1 (2026-08-14).
//
// Background: this was originally built against the feasibility report's
// gloss of §8.12.1 — "bilateral ITMO, domestic, OMGE cancellation,
// adaptation levy, reserve, retirement, reversal" — which misdescribes
// the regulation. OMGE and the adaptation share are issuance-stage
// deductions under §8.10.4.1.6-.7, not transfer types at all, and there
// is no "reversal" type (there is a *correction* transfer). See the
// CORRECTION blocks in the annotated technical report, Table 2.2.
//
// Note this enum is broader than §8.12.1: it is a *transaction* type
// enum, so ISSUED (an issuance) and CREDIT_BLOCK_SPLIT /
// CORRESPONDING_ADJUSTMENT_DEBIT (ledger events) have no §8.12.1
// counterpart and are not transfers. Only the ten marked below map to
// §8.12.1.1.
//
// Coverage of §8.12.1.1's ten types:
//   .1  domestic inter-account ................ TRANSFERED
//   .2  international first transfer ........... INTERNATIONAL_TRANSFER
//   .3  to receiving Party's registry .......... INTERNATIONAL_TRANSFER (merged, see below)
//   .4  to Article 6 international registry .... ARTICLE_6_4_TRANSFER
//   .5  other international mitigation purposes  OTHER_INTERNATIONAL_MITIGATION_PURPOSE
//   .6  to Cancellation account ................ VOLUNTARY_CANCELLATION
//   .7  to Closure account ..................... RETIRED
//   .8  to Reserve account ..................... TRANSFER_TO_RESERVE_ACCOUNT
//   .9  to Government account .................. TRANSFER_TO_GOVERNMENT_ACCOUNT
//   .10 correction transfer .................... CORRECTION_TRANSFER
//
// .2 and .3 are deliberately modelled as one value: in Mongolia's
// bilateral context the international first transfer IS the transfer into
// the receiving Party's registry, and splitting them would create a
// distinction with no operational difference to demonstrate. Revisit if a
// multilateral flow ever separates them.
//
// ISSUED / TRANSFERED / RETIRED are UPSTREAM values — their string values
// are deliberately left untouched so this file stays mergeable with
// UNDP's releases. They are surfaced under their §8.12.1.1 names at the
// display layer instead (web/src/Pages/CreditPages/Components/
// creditTransactionsTable.tsx, TYPE_LABELS).
//
// UNDP HQ has its own transfer-type taxonomy in development for the next
// open-source release (docs/UNDP-team-comments.md). Expect to reconcile
// against it rather than carrying this indefinitely.
export enum CreditTransactionTypesEnum {
  // --- Upstream values: do not rename. Display labels carry the
  // --- §8.12.1.1 wording; see TYPE_LABELS in creditTransactionsTable.tsx.
  ISSUED = "Issued", // not a §8.12.1 transfer type — issuance
  TRANSFERED = "Transfered", // §8.12.1.1.1 domestic inter-account transfer
  RETIRED = "Retired", // §8.12.1.1.7 transfer to the Closure account

  // --- Mongolia demo additions ---
  // §8.12.1.1.2/.3 — international first transfer into the receiving
  // Party's registry. Distinct from TRANSFERED (domestic) and RETIRED
  // (permanent cancellation): a live credit leaving Mongolia's domestic
  // stock via a bilateral Article 6.2 ITMO transfer. Live-wired.
  INTERNATIONAL_TRANSFER = "InternationalTransfer",
  // §8.12.1.1.6 — transfer to the Cancellation account. Splits
  // CreditRetirementTypeEnum.VOLUNTARY_CANCELLATIONS out of RETIRED into
  // its own top-level type. Live, wired in addRetireRequest.
  VOLUNTARY_CANCELLATION = "VoluntaryCancellation",
  // §8.12.1.1.4 — transfer to the Article 6 international registry.
  // Taxonomy-only: no live create-endpoint (no Art. 6.4
  // crediting-mechanism flow exists in this codebase).
  ARTICLE_6_4_TRANSFER = "Article64Transfer",
  // §8.12.1.1.5 — transfer for other international mitigation purposes
  // (OIMP): authorized use outside the receiving Party's NDC, e.g. CORSIA
  // or voluntary international claims. Taxonomy-only.
  // Renamed 2026-08-14 from VOLUNTARY_MARKET_TRANSFER, which described a
  // non-Art.6 voluntary-market export — not what §8.12.1.1.5 covers.
  OTHER_INTERNATIONAL_MITIGATION_PURPOSE = "OtherInternationalMitigationPurpose",
  // §8.12.1.1.8 — transfer to the Reserve account (§8.14): the
  // permanence/reversal buffer, drawn down under §8.14.4 for reversals,
  // over-issuance and CA corrections. Taxonomy-only.
  // Added 2026-08-14 — previously missing from this enum entirely.
  TRANSFER_TO_RESERVE_ACCOUNT = "TransferToReserveAccount",
  // §8.12.1.1.9 — transfer to the Government account (§8.15): national
  // share and policy reserve, including the NDC ring-fence enforced by
  // CaService. Distinct from the Reserve account above — different
  // purpose, different drawdown conditions, different percentage.
  // Taxonomy-only. Added 2026-08-14 — previously missing entirely.
  TRANSFER_TO_GOVERNMENT_ACCOUNT = "TransferToGovernmentAccount",
  // §8.12.1.1.10 — correction transfer: administrative correction of a
  // previously COMPLETED row, per §8.23 (registry disputes and
  // corrections). Taxonomy-only.
  // Renamed 2026-08-14 from REVERSAL — §8.12.1.1.10 is a *correction*
  // transfer; "reversal" in Chapter 8 means a sequestration reversal
  // (§8.8.2.1.14, §8.14.4.1), which is a different concept entirely.
  CORRECTION_TRANSFER = "CorrectionTransfer",

  // --- Ledger events, not §8.12.1 transfer types ---
  // Surfaces a CaRegisterEntity debit in-list; no live wiring yet.
  CORRESPONDING_ADJUSTMENT_DEBIT = "CorrespondingAdjustmentDebit",
  // Exposes the existing silent TxType.CREDIT_BLOCK_SPLIT ledger event;
  // no live wiring yet.
  CREDIT_BLOCK_SPLIT = "CreditBlockSplit",
}

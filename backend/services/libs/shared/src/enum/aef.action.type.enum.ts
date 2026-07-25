export enum AefActionTypeEnum {
  AUTHORIZATION = "authorization",
  TRANSFER = "transfer",
  RETIRE = "retire",
  CROSS_BOARDER_TRANSFER = "crossBoarderTransfer",
  // Mongolia NCR demo: distinct from CROSS_BOARDER_TRANSFER, which is
  // cross-border retirement's AEF action type — this is a live-credit
  // ITMO transfer, not a permanent cancellation.
  INTERNATIONAL_TRANSFER = "internationalTransfer",
}

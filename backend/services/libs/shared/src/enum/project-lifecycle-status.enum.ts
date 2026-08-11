// Draft NCR Regulation Article 8.7.2 — 14-status activity lifecycle sequence.
// Member order and names follow the regulation's own numbering (8.7.2.1-14).
export enum ProjectLifecycleStatus {
  PROPOSED = "PROPOSED", // 8.7.2.1 - Санал болгосон
  NO_OBJECTION_LETTER_ISSUED = "NO_OBJECTION_LETTER_ISSUED", // 8.7.2.2 - Татгалзалгүй тухай бичиг олгосон
  UNDER_VALIDATION = "UNDER_VALIDATION", // 8.7.2.3 - Магадлах шатанд байгаа
  VALIDATION_COMPLETED = "VALIDATION_COMPLETED", // 8.7.2.4 - Магадалгаа дууссан
  // 8.7.2.5 - Зөвшөөрөл хүссэн
  // TODO: no field marks this window today - data jumps straight from
  // VALIDATION_COMPLETED to AUTHORIZED. Needs a distinct "authorization
  // requested" timestamp/state before deriveProjectLifecycleStatus can return
  // this value. See docs/TODO.md.
  AUTHORIZATION_REQUESTED = "AUTHORIZATION_REQUESTED",
  AUTHORIZED = "AUTHORIZED", // 8.7.2.6 - Зөвшөөрсөн
  // 8.7.2.7 - Бүртгэсэн
  // TODO: no field distinguishes "registered in the National Carbon
  // Registry" from "authorized" today. Needs a new registeredAt/registration
  // field before deriveProjectLifecycleStatus can return this value. See
  // docs/TODO.md.
  REGISTERED = "REGISTERED",
  IMPLEMENTING = "IMPLEMENTING", // 8.7.2.8 - Хэрэгжиж байгаа
  VERIFICATION_COMPLETED = "VERIFICATION_COMPLETED", // 8.7.2.9 - Нотолгоо дууссан
  CREDIT_ISSUANCE_IN_PROGRESS = "CREDIT_ISSUANCE_IN_PROGRESS", // 8.7.2.10 - Кредит олгох шатанд байгаа
  TRANSFER_IN_PROGRESS = "TRANSFER_IN_PROGRESS", // 8.7.2.11 - Шилжүүлгийн шатанд байгаа
  // 8.7.2.12 - Түдгэлзүүлсэн
  // TODO: no project-level suspend field/action exists today (only
  // CompanyState.SUSPENDED, a different entity). Needs a new
  // suspendedAt/suspensionReason field plus an admin/authority-triggered
  // action before deriveProjectLifecycleStatus can return this value. See
  // docs/TODO.md.
  SUSPENDED = "SUSPENDED",
  CLOSED = "CLOSED", // 8.7.2.13 - Хаасан
  // 8.7.2.14 - Цуцалсан эсхүл хүчингүй болгосон
  // TODO: no project-level cancel/invalidate field/action exists today
  // (only dead legacy Programme.revokedCertifierId and an unrelated
  // credit-transaction-level CANCELLED). Needs a new
  // cancelledAt/cancellationReason field plus an admin/authority-triggered
  // action before deriveProjectLifecycleStatus can return this value. See
  // docs/TODO.md.
  CANCELLED_OR_INVALIDATED = "CANCELLED_OR_INVALIDATED",
}

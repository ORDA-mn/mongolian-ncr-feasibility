# Mongolia NCR Feasibility Demo — Development Log

> The phase-by-phase plan and log kept while the demo was built, kept as a
> record of design decisions and corrections. It is historical: it refers in
> places to working notes (`TODO.md`, `TODO_KHUR-DAN.md`,
> `TODO_LIFECYCLE_ROUTING.md`, `COP_UPDATES_RESPONSE.md`) that are not part of
> the handover, and to the development branch it was written on. Their open
> items are collected in `docs/HANDOVER.md`, which takes precedence where the
> two differ. For the current status of each feature, see
> `docs/CUSTOM_FEATURES.md`.
>
> Two demo guides named here have since been consolidated: the guide built
> on fictional organisations (`docs/STAKEHOLDER_DEMO_GUIDE.md` as it was
> then) was removed, and `docs/STAKEHOLDER_DEMO_GUIDE_JCM.md` was renamed
> to `docs/STAKEHOLDER_DEMO_GUIDE.md`.

## Context

MECC/UNDP commissioned a Phase 2 feasibility report
(the Phase 2 Technical Report, June 2026) recommending
the UNDP DPG v2.0 open-source carbon registry (this codebase) as the basis
for Mongolia's National Carbon Registry. The report finds the platform
covers 7 of 13 mandatory NCR modules natively, with 10 requiring custom
development (most notably: the Corresponding Adjustment module, the
14-status activity lifecycle, the 15-status credit lifecycle, dual-
signature approval, and Mongolian Cyrillic localization).

We now need a **demo, not a production build**: something MECC/UNDP
stakeholders can click through to see (a) what already works out of the
box, mapped to Mongolia's institutional context, and (b) a convincing
mockup of the custom-build items that don't exist yet, so they can
evaluate feasibility before committing to the multi-year, multi-phase real
implementation the report describes (real go-live isn't targeted until
2028, gated on Climate Law enactment, CU establishment, etc.).

This plan resolves the original open question — mock data first, or
workflows first? — with research, not assumption: there is no bulk-data
mechanism in this codebase today (confirmed by exploration; only single-
record creation via API), so the two aren't actually separable the way the
question implied. The resolution is tier-by-tier, confirmed with the project team:

1. **Native features** (orgs, projects, credit issuance/transfer, AEF
   reporting) already work end-to-end — seed realistic Mongolia-context
   data through the existing API first. Fast, zero code risk, immediately
   demoable.
2. **Custom-build mockups** (RBAC/dual-sig, CA module, lifecycle
   expansion) don't have anywhere to put data until the screens/fields
   exist — so for these, build the thin workflow and its demo data
   together, one mockup at a time.
3. **External-dependency items** (JCM/JCMA bilateral API, CAD Trust, GHG/
   NDC integration, KYC, MRV gateway) get fake-responder mocks so their
   connectors are clickable end-to-end, without needing real credentials
   Mongolia doesn't have yet.

**Explicitly out of scope for this round** (confirmed with the project team): Mongolian
Cyrillic localization. It's cheap to add later (i18n loader is language-
agnostic; mainly file-copying + one line in the language switcher — see
`TODO.md` if this should be picked up next), but wasn't selected as a
priority mockup this round.

**Non-negotiable constraint across every phase**: nothing here may break
the already-working native baseline (project creation, authorize/issue/
transfer, AEF reporting, the existing 5-status `ProgrammeStage`). Every
addition below is additive — new nullable columns/tables/endpoints
layered on top of existing ones, never replacing or rewriting them.

**Branching**: staying on the current `feat/feasibility-demo` branch, one
commit (or a few) per phase — phases are additive/sequential, not
independent, so separate branches would just need merging back together
before the demo works as a whole anyway. Revisit only if a phase turns out
risky/half-finished and needs to be excluded from a given demo session.

**Codebase orientation**: this is UNDP's DPG v2.0 platform — a NestJS
backend (`backend/services/`) that boots as one of 5 modules via
`RUN_MODULE` (`national-api` on `/national`, `analytics-api` on `/stats`,
`replicator`, `async-operations-handler`, `data-importer`), backed by
shared libs in `backend/services/libs/{core,shared}`, plus a React/Vite
frontend (`web/src/`). Core domain: `Company`+`CompanyRole`, `User`+
`Role`, `Programme`+`ProgrammeStage` (5 values), `ProgrammeTransfer`, a
config-driven serial-number service, and a Postgres-backed append-only
ledger. Frontend already has a richer ~25-value `ProjectActivityStage`
enum than the backend's 5 — a head start for Phase 3. No bulk data-
loading mechanism exists, confirming Phase 0's approach of scripting the
existing single-record API.

---

## Phase 0 — Seed realistic Mongolia-context demo data

No bulk-import mechanism exists for programmes/credits/transfers (the
`data-importer` module is disabled and pulls from an external API, not
CSV; `users.csv`/`organisations.csv` only create Users/Companies). Build a
small seed script that scripts the existing single-record API endpoints in
sequence, reusing the exact field patterns already documented in
`testing/api/*.csv` (e.g. `create_project_7.csv`, `credit_transfer_1.csv`):

- Organisations: NAMEM (DNA), a couple of sample Project Developer orgs, an
  Independent Certifier, matching the report's institutional names where
  known (see `TODO.md` placeholders for anything not yet confirmed).
- Projects: 2-3 sample activities modeled on the report's real bilateral
  context (a JCM-style Japan project, a Singapore-IA-style project),
  carried through create → authorize → issue.
- Credits/transfers: at least one full issue → transfer → (optionally)
  retire cycle, so the AEF Holdings/Actions reports have real rows to
  display.
- Serial numbers: use the current format as-is for this phase (the 8-
  component Art. 8.9 format upgrade is bundled into Phase 3, not blocking
  this seed pass).

**Verification**: `docker compose up -d --build`, log in as root, confirm
dashboard/project list/AEF reports show the seeded data with correct
Mongolia branding (already done in prior work) and no errors in
`docker logs`.

### Status: DONE, then rebuilt — see CORRECTION below

First version of `scripts/seed-demo-data.sh` seeded 2 Project Developer
orgs, 1 Independent Certifier org, one authorised programme carried all
the way through credit issuance (4500 ITMO, real `MN-...` serial number,
real Orkhon aimag location), and one completed domestic transfer. Verified
reproducible across 3 independent fresh-reseed runs. Root's temp password
must be passed via `ROOT_PASSWORD` (regenerated on every
`docker compose down -v`).

**This version turned out to seed the wrong (legacy) system — see the
CORRECTION section below.** Left the notes on the real create-to-issue
sequence in place since the underlying document-approval-chain shape
(design/methodology doc → NDC-equivalent → monitoring → verification)
turned out to closely mirror the real system's INF → PDD → Validation →
Monitoring → Verification chain — same shape, different (correct) entity.

Getting there surfaced the real create → issue call sequence, which is
considerably more involved than "create → authorize → issue": a
programme needs a design document (accepted) → a methodology document
(auto-accepted + auto-authorizes, if uploaded by the DNA) → an NDC
mitigation action → a monitoring report tied to that action → a
verification report tied to that action, before `issue` will accept any
credit amount for that action. This whole chain is now proven and encoded
in the seed script — useful context for Phase 3's lifecycle-expansion
work, which builds directly on top of this same chain.

Two real bugs were found and fixed along the way (both already committed,
independent of the rebrand/plan work):
- `addNDCAction` read from the async-replicated read-model table instead
  of the ledger (the pattern every other mutating method uses), causing
  a real "Project does not exist" failure on a freshly authorised
  programme. Fixed to match the ledger-read pattern used everywhere else.
- The AEF Reports page hardcoded `host={"Sri Lanka"}` in the frontend,
  bypassing the backend's `AEF.party` config entirely (which already said
  "Mongolia"). Fixed to read `VITE_APP_COUNTRY_NAME`.
- `regions.csv` (validates `geographicalLocation` on programme creation)
  had zero Mongolian entries — same class of leftover Nigeria-template
  data as `GovDepartment`. Added 9 real aimags.

### CORRECTION (superseded the "blocker" analysis above) — Phase 0 seeded the wrong system

Initial read was backwards. Re-investigated and confirmed against the
codebase's own documentation before rebuilding anything further:

- **`CHANGES.md`** (v2.0, 2024-03-26): *"Programmes has been renamed to
  Project."* — explicit, first-party confirmation that `Programme`
  (`programme.controller.ts`, `libs/shared/src/programme/`) is **pre-rename
  legacy code**, not a parallel current system.
- **`documention/cadtrust_alignment.md`**: actively tracks CAD Trust field
  alignment against `ProjectEntity` (`projects.entity.ts`) by name — this
  is the system being wired to the report's CAD Trust integration
  requirement.
- **`README.md`** (lines 26, 78): describes *the* project lifecycle as
  "Initial Notification form submission, Project Design Document
  submission, Validation Report submission, and final Authorization...
  Monitoring and Verification reports... credits are issued" — this is
  `documentManagement` → `ProjectEntity`/`ActivityEntity`/
  `CreditBlocksEntity`, not `Programme`.
- **Live confirmation**: seeded a project via `POST
  national/documentManagement/add` (`documentType: "INF"`) and it
  immediately, correctly appeared in Dashboard ("Total Projects: 1", a
  live "My Pending Tasks: Approve/Reject the INF" item) and the Project
  Details page — via the same ledger → background-replicator → Postgres
  pipeline already confirmed working in Phase 0.

**Conclusion**: `Programme` is dead/legacy code that happens to still be
reachable via its own controller, sharing some utility services (serial
number generation, config) with the real system but otherwise a dead end
— nothing in the frontend reads it except the orphaned, unrouted
`Components/Programme/ProgrammeManagement/programmeManagementComponent.tsx`.
The real system for everything — Dashboard, Project Details, Credits,
Transfers, Retirements, and (per earlier investigation) AEF Reports — is
`documentManagement` writing through the ledger to `ProjectEntity` /
`ActivityEntity` / `CreditBlocksEntity`.

**Action items**:
1. ~~Phase 0's seed script needs to be rebuilt against `documentManagement`~~
   **Done.** `scripts/seed-demo-data.sh` now scripts the real chain: INF
   (PD) → DNA approval → PDD (PD) → IC approval → DNA approval →
   Validation report (IC) → DNA approval (authorises the project,
   generates the LoA, assigns the real serial number) → Monitoring report
   (PD) → IC approval → Verification report (IC) → DNA approval (this is
   what actually issues the `CreditBlocksEntity` credits) → domestic
   transfer via `creditTransactionsManagement/transfer`. Verified
   end-to-end across 2 independent fresh-reseed runs; confirmed Dashboard,
   Project Details, Credit Balance, and AEF Reports (Actions Report) all
   show the seeded project/credits correctly. One fragility to know about:
   `documentManagement/verify` needs the numeric `DocumentEntity.id`
   (hardcoded 1-5 in the script), so it only works against a freshly
   reseeded stack — documented in the script header and
   `README_feasibility.md`.
2. `programme.controller.ts` / `libs/shared/src/programme/` and its
   orphaned frontend component are candidates for deletion once the demo
   no longer depends on them — not doing this now (out of scope, and the
   Phase 0 script/docs still reference the old sequence for context), but
   worth flagging in `TODO.md` as a real cleanup opportunity to mention if
   this ever goes back upstream.

---

## Phase 1 — Eight-role RBAC + four-tier dual-signature mockup

The architectural centerpiece per report Section 4. Today: `CompanyRole`
(IC/PD/API/DNA/Ministry/ClimateFund/ExecutiveCommittee) × `Role`
(Root/Admin/Manager/ViewOnly) — no dual-signature concept anywhere.

**Corrected hook points** (updated after the Phase 0 Programme-vs-Project
finding — the irreversible actions this attaches to are real
`documentManagement`/`creditTransactionsManagement` calls, not the dead
`Programme` controller's `issue`/`transferApprove`):
- **Tier 3 (credit issuance)**: DNA approving a `VERIFICATION` document
  via `documentManagement/verify` (`action: DNA_APPROVED`) —
  `performVerificationAction` in `document-management.service.ts` is what
  actually creates `CreditBlocksEntity` records.
- **Tier 4 (ITMO transfer)**: `creditTransactionsManagement/transfer`.

**Approach** (additive, no CASL rewrite):
- New nullable `designation` enum column on `User`
  (`libs/shared/src/entities/user.entity.ts`): `REGISTRY_ADMIN`,
  `A6_COMPLIANCE_OFFICER`, `DATA_REPORTING_OFFICER`, `IT_SECURITY_OFFICER`,
  `AUTHORITY_PRIMARY`, `AUTHORITY_SECONDARY`, `PROJECT_PARTICIPANT`,
  `VERIFIER` — existing users unaffected (defaults null).
- New `approval_gate` table + module (`src/national-api/approval-
  gate.controller.ts`/`.service.ts`): tracks Primary/Secondary sign-off
  keyed by `(targetType, targetId)` — `targetType` = `VERIFICATION_ISSUE`
  (targetId = the `DocumentEntity.id` of the VERIFICATION doc) or
  `CREDIT_TRANSFER` (targetId = a client-supplied reference, since
  `creditTransactionsManagement/transfer` doesn't pre-create a pending
  record to attach to) — independent of the existing `verify`/`transfer`
  endpoints, which are untouched.
- Frontend: a `DesignationBadge` next to existing role badges, and a Dual
  Sign-off panel on the Project Details view (for verification-report
  approval) and the credit transfer flow (two buttons, enabled only for
  the signed-in user's matching designation) that must both fire before
  the existing DNA-approve/transfer button is enabled.

**Must keep working**: existing single-DNA-approver flows for INF/PDD/
Validation/Monitoring approvals, and all non-Authority company roles,
unchanged — the gate is opt-in per action type, not a replacement of
`documentManagement/verify` or `creditTransactionsManagement/transfer`.

**Files**: `libs/shared/src/entities/user.entity.ts`, new
`libs/shared/src/entities/approval-gate.entity.ts`, new
`src/national-api/approval-gate.{controller,service}.ts`,
`web/src/Casl/ability.ts` (badge display only), new
`web/src/Components/.../DualSignoffPanel.tsx`.

### Status: DONE

Backend: `Designation` enum + nullable column on `User` (settable via
`user/add`, `user/update`, and the Add/Edit User form's new "Designation"
dropdown); `ApprovalGateEntity` + module/controller/service exposing
`approvalGate/status` and `approvalGate/signoff`, gated by designation
match. `designation` now flows through the JWT (added to `JWTPayload`,
`jwt.strategy.ts`, and `getUserCredentials`'s
explicit column whitelist, which silently dropped it from the login
response until fixed).

Verified end-to-end via direct API calls: wrong-designation signoff
attempts get 403; correct Primary + Secondary signoffs flip `ready` to
`true`; status persists correctly keyed by `(targetType, targetRef)`.

Frontend: `DualSignoffPanel` (reusable, self-contained — fetches status,
renders Primary/Secondary state, shows sign buttons only to the
matching-designation user) wired into both real hook points — the credit
transfer modal (`creditActionModal.tsx`, gating the Transfer button) and
the Verification-report DNA-approval screen
(`VerificationReport/AppendixStep.tsx`, gating the Approve button).
Visually confirmed in the transfer modal: panel renders, both rows show
"Pending", Transfer button correctly disabled.

**Gap resolved**: the credit-transfer modal is only reachable by the
transfer-initiating Project Developer (from their own Credit Balance
row's action menu) — but the users who actually click the sign-off
buttons are DNA-designated `AUTHORITY_PRIMARY`/`AUTHORITY_SECONDARY`
officers, who have no credit-block ownership and therefore no path to
open that same modal. Fixed by adding `register`/`pending` endpoints to
`ApprovalGateService` (`approval-gate.service.ts`) — the PD's
`DualSignoffPanel` now registers a gate with a display payload
(from/to company, amount, block id, project name) whenever the transfer
modal is opened (`registerPayload` prop, wired in `creditActionModal.tsx`
via `Form.useWatch`), and Authority-designated users see all their
in-flight gates on a dedicated **Pending Sign-offs** page
(`web/src/Pages/PendingSignoffsPage/pendingSignoffsPage.tsx`), reachable
via a top-level nav item (visible only to `AUTHORITY_PRIMARY`/
`AUTHORITY_SECONDARY`, positioned right after Dashboard) and also
surfaced in the Dashboard's "My Pending Tasks" panel. Verified end-to-end
in-browser: PD registers a transfer → appears in both Primary's and
Secondary's Pending Sign-offs list and dashboard task list → signing
clears it from that user's view → `ready: true` once both have signed.
The Verification-report flow doesn't have this problem (the DNA is
already the one on that approval screen), so it wasn't touched.

---

## Phase 2 — Corresponding Adjustment (CA) module mockup

The report's single most-emphasized custom-build item. Today:
`article62trade`/`mvcAdjust`/`mvcUnadjusted` are inert booleans with zero
logic; the corresponding form fields are commented out in
`programmeCreationComponent.tsx`.

**Approach**: new standalone module, hooked as a non-blocking side effect
after `transferApprove` succeeds — never inside its transaction.
- New tables: `ca_register` (activity id, transfer id, CA quantity,
  direction, receiving-party ISO, status) and a singleton
  `ndc_headroom_register` row (NDC target, total debits, domestic reserve
  ring-fence, remaining headroom). Skip the full audit-log table — not
  needed for a demo.
- New `src/national-api/ca.module.ts`/`.service.ts`/`.controller.ts`; one
  added line at the end of the existing `transferApprove` flow in
  `programme.service.ts`, wrapped in try/catch so a CA-recording failure
  never blocks the real transfer.
- New frontend page (`web/src/Pages/CorrespondingAdjustment/
  CARegisterPage.tsx`): an NDC headroom gauge/progress bar and a CA
  register table linking back to the originating programme/transfer.

**Must keep working**: `transferApprove`'s existing behavior and return
value unchanged for all callers, including the Phase 0 seed script and
`testing/api` flows.

**Files**: new `libs/shared/src/entities/{ca-register,ndc-headroom-
register}.entity.ts`, new `src/national-api/ca.*`, one-line hook in
`programme.service.ts`, new `web/src/Pages/CorrespondingAdjustment/*`.

### Status: DONE

The approach above was written before this session's research corrected
a key assumption: `transferApprove`/`programme.service.ts` is part of the
dead legacy `Programme` system (see Phase 0's correction). The real,
single-shot transfer path is `creditTransactionsManagement/transfer` →
`CreditTransactionsManagementService.transferCredits`
(`credit-transactions-management.service.ts`) — the same method Phase 1's
dual-signature mockup already gates — so that's where the CA hook
actually landed.

**Backend**: `CaRegisterEntity` (`caEventId` uuid PK, `projectRefId`,
`creditBlockId`, `caQuantityTco2e`, `caDirection` (fixed `DEBIT`),
`receivingPartyIso`, denormalized from/to company names, `status`:
`PENDING_APPROVAL`/`CONFIRMED` — deliberately not implementing the
report's full `SUBMITTED_TO_CARP`/`REVERSED` states since nothing drives
them yet, avoiding the exact "schema fields only, no logic" gap the
report calls out about `article62trade` et al.) and a singleton
`NdcHeadroomRegisterEntity` (`ndcTargetTco2e`, `domesticReserveRingFenceTco2e`,
`totalCaDebitsTco2e`, `remainingHeadroomTco2e` computed on read). New
`libs/shared/src/ca/{ca.module,ca.service}.ts` + `src/national-api/
ca.controller.ts`, registered into `shared.module.ts` and
`national.api.module.ts` following the exact two-layer pattern Phase 1
established for `ApprovalGateModule`.

`CreditTransferDto` gained an optional `receivingPartyIso` field
(`JP`/`SG`/`CH` — the report's three active bilateral partners). When
set, `transferCredits` calls `CaService.evaluateAndRegisterCaDebit(...)`
**synchronously, before** the real ledger write
(`programmeLedgerService.transferCredits`) — a genuine blocking
pre-condition, not an after-the-fact side effect: if the transfer would
breach `ndcTarget - confirmedDebits - domesticReserveRingFence`, it
throws and the transfer never touches the ledger. Verified via direct API
calls: an oversized transfer is rejected with a descriptive error and
leaves zero trace in `ca_register_entity` or the credit block's balance;
a within-headroom transfer succeeds and creates a `PENDING_APPROVAL` row.

Tier 4 CA confirmation reuses Phase 1's `ApprovalGateService` outright
(`ApprovalGateTargetType.CA_ENTRY`, one new enum value) rather than a
parallel sign-off mechanism. Since `ApprovalGateService` has no
completion callback, confirmation is reconciled **lazily on read**:
`CaService.listRegister()`/`getHeadroom()` check each `PENDING_APPROVAL`
entry's gate status and flip it to `CONFIRMED` (crediting the headroom
debit) the moment both signatures are in. This meant zero changes to
Phase 1's `approval-gate.service.ts`/`DualSignoffPanel.tsx` — CA entries
just show up on the existing Pending Sign-offs page and dashboard task
panel for free, since those already render `payload` generically.

**Demo-scale problem**: the report's real NDC 3.0 figures (56.6M / 24.7M
tCO2e) are ~6 orders of magnitude larger than any realistic seeded
transfer, so the ring-fence block can't trigger naturally at demo scale.
Resolved by keeping the real figures as the default (labeled "Prototype
Configuration Parameter" in the UI) while making them editable via a
`ca/headroom/update` endpoint (Authority-only) — this doubles as the
live-demo mechanism for showing the block: temporarily lower the target,
attempt a transfer that now exceeds it, show the rejection, restore the
default. Documented in `README_feasibility.md`.

**Frontend**: `web/src/Pages/CorrespondingAdjustment/caRegisterPage.tsx`
— an NDC headroom progress bar (target/confirmed debits/ring-fence/
available), an Authority-only inline config editor, and a read-only CA
register table (no sign-off UI here; that's the Pending Sign-offs page).
Routed at `/correspondingAdjustment`, nav item gated the same way as
Pending Sign-offs (`AUTHORITY_PRIMARY`/`AUTHORITY_SECONDARY`). The
transfer modal (`creditActionModal.tsx`) gained an optional "Receiving
Party (ITMO Transfer)" select, defaulting to "Domestic transfer" so
ordinary transfers are completely unaffected.

**Seed data**: `scripts/seed-demo-data.sh` now sets root's
`AUTHORITY_PRIMARY` designation via `psql` (previously only set manually,
a real out-of-the-box demo gap) and submits one international ITMO
transfer (500 credits to Japan) after the existing domestic transfer,
left `PENDING_APPROVAL` since the script has no Secondary-designated user
to complete the dual-sign-off with — that final step is demoed live via
the Pending Sign-offs page instead (see README_feasibility.md for the
manual step that adds the Ministry Secondary user).

**Incidental fix**: `OrganisationDto.logo` was `@IsNotEmpty()` with no
`@IsOptional()`, despite being annotated `@ApiPropertyOptional()` — a
latent bug from an earlier change (the one that
stopped seeding a placeholder logo string) that blocked org registration
entirely once nothing populated the field. Fixed to match its own
documented-optional intent.

### CORRECTION — the `receivingPartyIso`-on-domestic-transfer design above modeled the wrong event

Follow-up review surfaced a real semantic problem with the design above:
the "To" company in a `receivingPartyIso`-tagged transfer is always a
second *domestic* Mongolian Project Developer (the platform has no way to
register a real foreign buyer), which doesn't represent what actually
happens under Article 6.2 — a transfer of a *live* credit to another
Party's registry, not a transaction between two Mongolian companies. The
report itself keeps "ITMO Transfer" and "Retirement" as distinct CAD
Trust unit-event types (Section 5.3) — conflating a domestic transfer
with an international one, even just via a bolted-on ISO flag, doesn't
match either.

Investigating the existing **cross-border retirement** flow
(`CreditRetirementTypeEnum.CROSS_BORDER_TRANSACTIONS`) found it already
has almost everything a real cross-border event needs: free-text
`country` (validated against a real `Country` reference table) and
`organizationName` fields, and a genuine **two-step PD-request →
DNA-approve** state machine — much closer to the report's DC-3
"Authorization Lock on First Transfer" language ("the corresponding
adjustment debit fires simultaneously with the transfer authorization,
making CA and transfer authorization inseparable workflow steps") than
domestic transfer's single-shot, ungated call. But retirement
permanently cancels a credit; a transfer moves a live one abroad — reusing
retirement's code path directly would have been modeling the wrong event
again, just more conveniently.

**Resolution**: built a new, parallel "cross-border ITMO transfer" flow
modeled closely on retirement's *shape* (two-step request/accept,
free-text country/org, its own `TxType`/`CreditTransactionTypesEnum`/
`AefActionTypeEnum` values so it's never confused with either domestic
transfer or retirement in ledger data or AEF reports) without sharing
code with retirement's actual methods, so retirement itself is provably
unaffected. The old `receivingPartyIso` mechanism (DTO field, transfer-
modal dropdown, the `transferCredits` CA hook) was removed entirely.

**New backend surface**, all additive:
- `TxType.TRANSFER_INTL_REQ`/`TRANSFER_INTL`, `CreditTransactionTypesEnum
  .INTERNATIONAL_TRANSFER`, `AefActionTypeEnum.INTERNATIONAL_TRANSFER`
  (distinct from retirement's `CROSS_BOARDER_TRANSFER`, which stays
  retirement's), `ApprovalGateTargetType.INTERNATIONAL_TRANSFER` (Tier 3).
- `CreditInternationalTransferRequestDto`/`ActionDto` (new
  `dto/credit.international.transfer.{request,action}.dto.ts`), mirroring
  `CreditRetireRequestDto`/`CreditRetireActionDto`'s cross-border shape.
- `ProgrammeLedgerService.addInternationalTransferRequest`/
  `internationalTransferRequestAction` — modeled on
  `addRetireRequest`/`retirementRequestAction`'s reservation and
  whole-block-burn/split mechanics, but bump the project's
  `creditTransferred` aggregate (not `creditRetired`) on accept, since
  this is a transfer, not a cancellation.
- `CreditTransactionsManagementService.createInternationalTransferRequest`/
  `internationalTransferAction` — the ACCEPT path has two genuine
  blocking preconditions, in order, both before any ledger write: (1)
  `ApprovalGateService.getStatus(INTERNATIONAL_TRANSFER, ...).ready` —
  Tier 3, Registry Authority Primary + Secondary confirming the net
  transfer volume (report Section 5.2, step 2), reusing Phase 1's
  infrastructure with a new target type; (2)
  `CaService.evaluateAndRegisterCaDebit(...)` — Tier 4, the ring-fence
  check, unchanged in design from the original Phase 2 write-up above
  except its `toCompany` parameter became `organizationName` (free text,
  not a domestic company).
- New `CreditBlockInternationalTransfersViewEntity`, modeled on
  `CreditBlockRetirementsViewEntity`'s SQL shape, and matching
  `queryInternationalTransfers`/controller endpoints
  (`internationalTransferRequest`, `performInternationalTransferAction`,
  `queryInternationalTransfers`).
- `AefReportManagementService.handleAefRecord` gained a
  `TxType.TRANSFER_INTL` branch, populating `aquiringParty` from the
  transfer's `country` field — the same live-AEF-reporting pattern
  retirement's cross-border branch already uses.

**Frontend**: rather than extending the already-multi-purpose
`creditActionModal.tsx` with a third mode, built two small dedicated
components — `internationalTransferRequestModal.tsx` (PD-facing, opened
from a new "International Transfer" action on Credit Balance, alongside
Transfer/Retire) and `internationalTransferActionModal.tsx` (DNA-facing
accept/reject, PD-facing cancel — embeds a `DualSignoffPanel` gating
Accept on Tier 3). New dedicated page
`web/src/Pages/CreditPages/creditInternationalTransfersPage.tsx` +
`Components/creditInternationalTransfersTable.tsx`, copy-adapted from
`creditRetirementsTable.tsx` (own component, not shared/modified), routed
at `/credits/internationalTransfers`, new Credits submenu item. The CA
Register page's "To" column (a domestic company that never made sense for
this event) was replaced with "Foreign Organization"
(`organizationName`) — the confusion this correction exists to fix.

**Verified end-to-end**: full chain (PD request → Tier 3 Primary+
Secondary sign-off → DNA Accept → Tier 3 gate checked server-side → Tier
4 CA/ring-fence check → ledger split/burn, `creditTransferred` bumped →
CA entry `PENDING_APPROVAL` → Tier 4 sign-off → `CONFIRMED`, headroom
debited); Tier 3 not-yet-signed correctly blocks Accept; an
over-headroom Accept is correctly rejected even with Tier 3 fully signed,
leaving the transaction `Pending` and no CA entry created (zero
side effects on a blocked accept); retirement and domestic transfer
confirmed unaffected (no shared code paths).

**Incidental fixes found during this pass**: the seed script's Tier 3
Primary sign-off was silently failing — root's JWT (minted at the very
top of the script, before the script sets the `AUTHORITY_PRIMARY`
designation via `psql`) carried a stale `designation: null` claim, since
designation flows through the JWT payload rather than a live DB lookup
per request. Fixed by re-logging in after the designation update. Also
fixed: the script was piping that signoff call to `/dev/null` without
checking its result, masking the failure — now checked like every other
step.

---

## Phase 3 — Lifecycle expansion (14-status activity / 15-status credit / 10-type transfers)

Today's backend `ProgrammeStage` has only 5 values, but the **frontend
already has a 25-value `ProjectActivityStage` enum and a status-timeline
component** (`programmeStatusTimelineComponent.tsx`) driven ad hoc from
report-submission side effects — a real head start on this item.

**Approach**: additive shadow fields, not enum replacement (replacing
`ProgrammeStage` outright would touch CASL guards, AEF gating, and MRV
workflows — high blast radius, explicitly avoided):
- `programme.entity.ts`: new nullable `regulatoryStatus` column (14-value
  target enum), populated by a small mapping service alongside — not
  instead of — the existing `currentStage` write.
- `programme.transfer.ts`: new nullable `transferType` column (10-value
  taxonomy) alongside the existing `retirementType`/`isRetirement`/
  `omgePercentage` fields.
- New lightweight `creditStatus` column (15-value target enum) attached to
  the transfer/issuance record as the demo proxy for a credit-lifecycle
  state.
- Frontend: extend the existing `programmeStage.enum.ts` mapping to read
  the new `regulatoryStatus` field when present, falling back to today's
  derivation when absent — backward compatible with already-seeded
  Phase 0 records.

Bundle the **serial number format upgrade** here too, since it's the same
"extend, don't replace" pattern: `serial-number-management.service.ts`
already emits 7 of the 8 target Art. 8.9 components (reordering + adding
a Use Code alongside the already-existing-but-unused `getAuthorizationId`
helper is a small, additive change, not a rewrite).

**Must keep working**: all existing reads/writes of `ProgrammeStage`,
`TransferStatus`, `CreditTransactionStatusEnum`/
`CreditTransactionTypesEnum`, and the current serial number format for any
already-issued Phase 0 demo credits.

**Files**: `libs/shared/src/entities/{programme,programme.transfer}.ts`,
new `libs/shared/src/enum/{regulatory-status,transfer-type,credit-
status}.enum.ts`, new `libs/shared/src/lifecycle-status-
mapper.service.ts`, `serial-number-management.service.ts`,
`web/src/Definitions/Enums/programmeStage.enum.ts`,
`programmeStatusTimelineComponent.tsx`.

**Mockup indicator**: any new Phase 3 page's top-level container should
be wrapped in `<MockupBadge label="...">`
(`web/src/Components/MockupBadge/mockupBadge.tsx`) — the same
translucent "Custom Build" pill (hover for full context) already
applied to Phase 1/2 surfaces, toggleable via
`VITE_APP_ENABLE_MOCKUP_BADGES` (default on).

### Status: DONE (3.1-3.4), naming diverged from the design above — see below

What actually got built uses different names than the `regulatoryStatus`/
`programme.entity.ts` design sketched above (that design predates the
Phase 0 Programme-vs-Project correction — `programme.entity.ts` is the dead
legacy path, see `TODO.md`'s "Programme...dead code" entry). The real
implementation lives on the live `Project`/`Activity` system: `ActivityEntity`
(6-value `ActivityStateEnum`), `ProjectLifecycleStatus` (14 values, computed
on read by `deriveProjectLifecycleStatus`), a credit-lifecycle mockup enum,
and a 10-type transfer taxonomy — see the Technical Report's Section 2.1.2/
2.2/8.7-8.12 correction notes for the full before/after and the exact enum
file paths.

**Phase 3.5 — expand the collapsed Post-Authorisation timeline step into a
repeating per-cycle view.** Follow-up prompted by a stakeholder demo
question ("will we see more stages beyond the collapsed 5th step?").
Investigation found the post-authorisation flow isn't linear — a project
accumulates one `ActivityEntity` per monitoring period (a new one starts
once the prior cycle finishes verification, `document-management.service.ts:
567-599`), so a single collapsed step with a changing badge doesn't scale
past one cycle. Also surfaced a real bug: `deriveProjectLifecycleStatus`
permanently switches to a cumulative credit-disposition branch once
`creditIssued > 0` and never re-checks the activity list, so the enum goes
stale once a second cycle starts (flagged, not fixed — see `TODO.md`).

- Replaced the single "Post-Authorisation" `<Steps>` item's content with a
  `Collapse` accordion of cycles (most-recent first, current cycle expanded)
  plus a non-repeating credit-disposition summary — both derived client-side
  from the existing `activities[]` array and cumulative credit fields
  already present in the project-details payload, sidestepping the stale
  enum rather than fixing it.
- Factored the per-activity Monitoring/Verification/Issuance icon+status
  logic (previously inlined in `VerificationPhaseForms.tsx`) into a shared
  `activityCycleSteps.util.tsx`, consumed by both that component and the new
  accordion.
- Backend: additive-only — added `version` and `creditIssued` as extra
  `SELECT`/`@ViewColumn()`s on `ActivityViewEntity` so cycles can be labeled
  by vintage year and per-cycle issued amount. No changes to
  `deriveProjectLifecycleStatus` or any write path.

**Files**: `programmeStatusTimelineComponent.{tsx,scss}`,
`VerificationPhaseForms.tsx`, new `activityCycleSteps.util.tsx`,
`activity.view.entity.ts`.

---

## Phase 4 — Fake external-system responders

For items gated on real external credentials/systems Mongolia doesn't
have yet (JCM/JCMA bilateral API, CAD Trust, GHG inventory integration,
NDC tracking integration, KYC sanctions API, MRV cryptographic gateway):
build a small fake responder service standing in for each external system,
so the corresponding connector screens are clickable end-to-end with
simulated bilateral data, rather than static "coming soon" placeholders.

**Architecture**: a 6th `RUN_MODULE` value, `fake-external-systems`,
following the exact `analytics-api` pattern in `backend/services/src/
main.ts` (same shared `Dockerfile`, no new toolchain, own port) — a new
`fake-external` container in `docker-compose.yml` (port 3200), separate
from the 5 real containers. One controller per external system, added
incrementally per subphase, all sharing this one module/container. Real-
side client services hit `http://fake-external:3200/fake-external/...`
over genuine HTTP, giving the demo an actual network boundary to cross for
showing retry/failure/fallback behavior the report itself describes.

**Correction found during Phase 4 design** (same class of mistake this
project has hit twice already — see Phase 0/Phase 2's CORRECTION notes):
`CadtApiService` (`backend/services/libs/shared/src/cadt/
cadt.api.service.ts`) — the codebase's one existing "real outbound sync"
client, structurally the obvious thing to extend for a CAD Trust
responder — turned out to be wired entirely against the **dead legacy
`Programme` entity** (`programmeRepo`, `Programme.cadtId`,
`Programme.blockBounds`, `programmeManagement/view` links), not the real
`ProjectEntity`/`CreditBlocksEntity`/`documentManagement` system. Confirmed
via `CadtModule` (its only consumer) not being imported anywhere in the
live module graph — genuinely dead code, not a partially-built integration
to extend. Phase 4.1 built a fresh CAD Trust sync path against the real
`CaRegisterEntity` instead, reusing only `CadtApiService`'s config-gated
axios wrapper *shape*, not its methods. `CadtApiService` itself is
untouched; flagged in `TODO.md` as a second dead-code cleanup candidate
alongside the `Programme` system.

### Phase 4.1 — CAD Trust fake responder: Status DONE

Demonstrates report Section 5.3 (Unit Events) and Table 9.1's DC-2 control
(cross-registry deduplication), plus the report's own documented Open Risk
(Section 9.4.1: no fallback procedure defined for a CAD Trust sync
failure).

**Backend**: `FakeExternalModule` (`backend/services/src/
fake-external-systems/fake-external.module.ts`) wired into `main.ts` as
`RUN_MODULE=fake-external-systems`, serving `/fake-external`. Its first
controller, `FakeCadTrustController` (`cadtrust.controller.ts`), simulates
CAD Trust v2.0's unit-event ingestion (`POST /cadtrust/unit-events`) and
cross-registry view (`GET /cadtrust/registry-view`) — in-memory only,
seeded with two "other registry" entries (a Verra and a Gold Standard
project) so the cross-registry view demo isn't empty. A demo-only admin
toggle (`POST /cadtrust/_admin/toggle-failure?fail=true`) simulates a CAD
Trust outage.

Real side: new `CadTrustSyncService` (`libs/shared/src/cadt/
cadtrust-sync.service.ts`, fresh file, `cadt.api.service.ts` untouched),
config-gated via `fakeExternal.cadTrustEnable` (new config block in
`configuration.ts`, mirroring the existing `cadTrust.enable` pattern).
Called from `CaService.reconcileEntry()` (`ca.service.ts`) immediately
after a `CaRegisterEntity` flips `PENDING_APPROVAL` → `CONFIRMED` — the
exact moment a CA entry becomes final in this codebase's existing design.
Fire-and-log, not blocking: a sync failure never reopens or reverses an
already-CONFIRMED entry, matching the report's own Phase 1 "manual
reconciliation" framing for CAD Trust (Section 5.4), as distinct from the
Tier 4 ring-fence check's genuinely blocking semantics (unchanged from
Phase 2). New nullable `cadTrustSyncStatus`/`cadTrustSyncedAt` columns on
`CaRegisterEntity`; a new `ca/register/:caEventId/retryCadTrustSync`
endpoint (`ca.controller.ts`) backs a manual retry action, directly
addressing the report's own Section 9.4.1 Open Risk (no documented
recovery procedure for a sync failure).

Verified end-to-end via direct API calls and in-browser: signing off the
seeded Japan CA entry's Tier 4 gate flips it to CONFIRMED and fires a real
HTTP call to the fake responder, landing in its in-memory registry view
(confirmed via `GET .../registry-view`); toggling the responder's failure
mode and retrying shows FAILED → SYNCED live, with no ledger/CA-status side
effects from the failure itself.

**Frontend**: `caRegisterPage.tsx` gained a **CAD Trust Sync** column
(Synced/Pending/Failed tags, `<MockupBadge>` context via the existing
outer wrapper) with a **Retry Sync** button on FAILED rows. Verified via
browser click-through in both the happy-path (Synced) and failure
(Failed + working Retry Sync) states.

### Phase 4.2 — JCM/JCMA bilateral connector: Status DONE

Demonstrates report Section 6 (JCM/JCMA API Custom Connector Design
Specification), specifically Table 6.2's "ITMO Transfer Record" flow and
Section 6.1's retry/fallback design.

**Backend**: `FakeJcmController` (`fake-external-systems/jcm.controller.ts`)
added to the shared `fake-external` container, simulating all four Table
6.2 data flows (`POST /issuances`, `/transfers`,
`/corresponding-adjustments`, `GET /activities/:jcmProjectId`) plus a
demo-only failure toggle, matching `cadtrust.controller.ts`'s convention.

Real side: new `JcmSyncEntity` (`libs/shared/src/entities/
jcm-sync.entity.ts`) — deliberately a **plain side table**, not a column
bolted onto `CreditTransactionsEntity`, because that entity is a
ledger-replicated read model (populated asynchronously by the background
replicator from ledger events); an out-of-band column on it would risk
being silently overwritten on the next replication cycle. Mirrors
`CaRegisterEntity`'s own design for the same reason. New `JcmApiService`
(`libs/shared/src/jcm/jcm-api.service.ts`), config-gated via
`fakeExternal.jcmEnable`, called from
`CreditTransactionsManagementService.internationalTransferAction`'s ACCEPT
branch — synchronously, immediately after the Tier 4 CA/ring-fence check
and before `programmeLedgerService.internationalTransferRequestAction`
(the real ledger write) — matching report Section 6.1's design exactly:
"No ITMO transfer is recorded as complete... until the JCM API endpoint
returns a 2xx confirmation response," **except** that a JCM failure never
blocks the ledger write itself, only the sync record — implementing the
report's own next sentence just as literally: "Mongolia's sovereign
record is not held hostage to a bilateral partner's system availability."
New `creditTransactionsManagement/jcmSyncStatus` read endpoint backs the
frontend lookup.

Verified end-to-end via direct API calls: submitted two new international
transfer requests through the full Tier 3 sign-off → DNA Accept chain —
one with the fake responder healthy (JCM sync recorded `CONFIRMED` with a
real confirmation ref returned from the fake responder), one with it
toggled into failure mode (JCM sync recorded
`PENDING_BILATERAL_CONFIRMATION`, ledger accept still succeeded
identically in both cases — confirmed via `jcmSyncStatus` lookups and
`docker logs`, only a `Warn`-level log line for the failure case, no
transaction-blocking side effects).

**Frontend**: `creditInternationalTransfersTable.tsx` gained a **JCM
Sync** column (new `jcmSyncTag.tsx` component, lazily fetched per
COMPLETED row only) showing **Confirmed (Bilateral)** or **Pending
Bilateral Confirmation**. Verified via browser click-through: both new
rows render their correct tag; the pre-existing seeded Phase 2 transfer
(predating this hook) correctly shows no tag — confirmed backward
compatible, no regression on already-completed transfers.

### Phase 4.3 — NDC tracking + GHG inventory sync: Status DONE

Demonstrates report §7.1 (NDC 3.0 Sectoral Targets, National GHG
Inventory as domestic data sources) and Art. 8.24-25 (NDC/GHG Inventory
Linkage) — grouped, per the plan above, since both are read-only feeds
into the same `NdcHeadroomRegisterEntity` Phase 2 already exposes, with
no distinct hook point of their own.

**Backend**: `FakeNdcGhgController` (`fake-external-systems/
ndc-ghg.controller.ts`) added to the shared container — `GET
/ndc-ghg/ndc-sectoral-targets` (real NDC 3.0 figures plus a sector
breakdown) and `GET /ndc-ghg/ghg-inventory-baseline`.

Real side: new `CaService.syncFromNdcTracking(user)` (`ca.service.ts`),
Authority-only like the existing `updateHeadroom`, fetches from the fake
responder and writes the same `ndcTargetTco2e`/
`domesticReserveRingFenceTco2e` fields `updateHeadroom` edits manually —
a second provenance for the same configuration, not a parallel data
model. New nullable `lastSyncedAt`/`syncSource` columns on
`NdcHeadroomRegisterEntity`, deliberately distinct from the existing
`lastUpdatedTimestamp` (which also bumps on manual edits) so the UI can
show where the current figures came from. New `ca/headroom/
syncFromNdcTracking` endpoint (`ca.controller.ts`); the existing manual
`ca/headroom/update` endpoint from Phase 2 is untouched and still the only
way to demo the ring-fence block at demo credit scale.

Verified via direct API call and in-browser: sync call returns the real
NDC 3.0 figures with a fresh `lastSyncedAt`; clicking the button live
updates the "Last synced" line with no page reload.

**Frontend**: the NDC Headroom card on `caRegisterPage.tsx` gained a
**Sync from NDC Tracking System** button (Authority-only, next to the
existing **Edit configuration** button) and a "Last synced: ... ·
source: ..." line shown whenever `lastSyncedAt` is set. Verified via
browser click-through: clicking the button refreshes the figures and
timestamp live.

### Phase 4.4 — KYC sanctions screening: Status DONE

Demonstrates report Module 1's KYC layer and §7.3's GASR legal-entity-
register data source (Tier 1 domestic data asset).

**Backend**: `FakeKycController` (`fake-external-systems/kyc.controller.ts`)
added to the shared container — `POST /kyc/screen` against a small
in-memory deny-list (`"sanctioned test holdings llc"`, explicitly checked
against `scripts/seed-demo-data.sh`'s org names to confirm no collision).

Real side: new `KycStatus` enum + nullable `kycStatus`/`kycScreenedAt`
columns on `Company` (`entities/company.entity.ts`), and matching fields
on `OrganisationDto` (server-set only, same pattern as the DTO's existing
`createdTime`/`geographicalLocationCordintes`). New `KycScreeningService`
(`libs/shared/src/kyc/kyc-screening.service.ts`), config-gated via
`fakeExternal.kycEnable`, called from `UserService.create` — once, at the
point a new `Company` object is fully assembled but before it's persisted
in the same transaction as the new `User` — for every new-organisation
registration path (self-registration and admin-created orgs alike).
Screening never blocks registration: a FLAGGED result is recorded for
display only, matching the report's own framing of KYC as a screening
layer rather than the blocking gates already implemented elsewhere in this
demo (Tier 3/Tier 4 sign-off).

Verified via direct API calls: registered one clean org (`Clean Test Org
LLC`, recorded `CLEAR`) and one matching the fake deny-list (`Sanctioned
Test Holdings LLC`, recorded `FLAGGED`) — both registrations succeeded
identically; confirmed via direct DB query that the correct status/
timestamp landed on each `Company` row.

**Frontend**: new `KycStatusBadge` component
(`Components/IconComponents/KycStatusBadge/`, modeled directly on Phase
1's `DesignationBadge` — a pure nullable display badge, no dedicated
mockup wrapper since it slots into the native, non-mockup Organisation
Profile screen), rendered on `companyProfileComponent.tsx` next to the
existing `OrganisationStatus` badge. Verified via browser click-through:
both test orgs show their correct badge (Clear/Flagged with a screening-
timestamp tooltip); a pre-existing seeded organisation (Erdenet Solar LLC,
predating this hook) correctly shows no badge — confirmed backward
compatible.

### Phase 4.5 — MRV cryptographic gateway: Status DONE

Demonstrates the report's "One-Way Cryptographic MRV Ingestion Gateway"
(§7.1, ADB National MRV Framework Output).

**Backend**: `FakeMrvGatewayController` (`fake-external-systems/
mrv.controller.ts`) added to the shared container — `POST /mrv/sign`
(HMAC-based, standing in for ADB's real HSM signer, which doesn't exist
yet) and `POST /mrv/verify`, plus the same demo-only failure toggle
pattern as the other fake responders.

Real side: new `MrvGatewayService` (`libs/shared/src/mrv/
mrv-gateway.service.ts`), config-gated via `fakeExternal.mrvEnable`,
called from `DocumentManagementService.addDocument`'s `MONITORING` branch
— but only when the submitter flags `newDoc.content.mrvSourced`, since
most monitoring reports in this demo (and in a real deployment) don't
originate from the ADB MRV framework specifically. Result stored directly
in the document's existing `content` jsonb column
(`mrvGatewayVerification: {verified, source, checkedAt}`) — no schema
migration needed, and no new approval gate: an unverified/N/A report is
still submitted normally, matching the report's framing of the gateway as
a data-ingestion aid, not a blocking workflow step.

Verified end-to-end via direct API calls: submitted a real monitoring
report with `mrvSourced: true` through
`documentManagement/add` and confirmed `mrvGatewayVerification.verified:
true` landed correctly in Postgres; confirmed the fake gateway's `/verify`
correctly rejects a mismatched signature directly.

**Frontend**: `AppendixStep.tsx` (Monitoring Report's last wizard step)
gained a **"Sourced from ADB MRV Framework"** checkbox (CREATE/EDIT mode)
and an **MRV Gateway Verification** badge (Verified/Failed/N/A, all
non-CREATE modes). **Bug found and fixed during verification**: the badge
was first wired via `Form.useWatch('mrvGatewayVerification', form)`, which
returned `undefined` even though `form.getFieldsValue(true)` showed the
value was correctly present in the form's store — `Form.useWatch` does
not reliably pick up a value that was never associated with any rendered
`Form.Item` anywhere in the form (only the `mrvSourced` checkbox has one;
`mrvGatewayVerification` never does, since it's server-set and read-only).
Fixed by threading the value down as a plain prop
(`StepperComponent.tsx` state → `CustomStepsProps.mrvGatewayVerification`)
instead of reading it through the form at all. Verified via full
browser click-through as the project's Independent Certifier: submitted a
real monitoring report via direct API with `mrvSourced: true`, opened it
through Project Details → VERIFY → Appendix step, confirmed the badge
correctly renders **Verified**.

---

## Phase 5 — Chapter 8.6 registration alignment + KHUR wiring: Status DONE

Demonstrates §8.6 ("Account Opening and Participant Registration") of the
draft NCR regulation (`context/БҮЛЭГ 8. ... .docx.md`), which turned
`docs/COP_UPDATES_RESPONSE.md` item 1's earlier "not worth building" call
into a concrete spec — see that doc's updated item 1 and item 8 for the
full reasoning, including how `context/Technical Requirement EN
(1).docx.md` §1.6 sharpened KHUR's shape and changed DAN's status
(`docs/TODO_KHUR-DAN.md`).

**Real side (registration fields)**: §8.6.2 requires, beyond what
registration already collected, three supporting documents (state
registration certificate, charter/founding documents, authorized
representative's decision — new `stateRegistrationCertificate`/
`charterDocument`/`authorizedRepresentativeDecision` columns on `Company`,
uploaded via the same `FileHandlerInterface.uploadFile()` base64 pattern
already used for `logo`), the registering admin's position (`position` on
`User`, required only on the self-registration path), beneficial-owner
information (`beneficialOwnerInfo` on `Company`, optional per §8.6.2.6),
and three declarations — AML/sanctions/fraud/corruption,
conflict-of-interest, and terms-of-use/data-protection acceptance
(`amlDeclarationAccepted`/`conflictOfInterestAccepted`/`termsAccepted` on
`UserDto`, validated as required in `UserService.create`'s
`isRegistrationValue` branch and recorded as a single
`User.declarationsAcceptedAt` timestamp — audit-trail-friendly per §8.19,
rather than three separate booleans). No migration needed —
`synchronize: true` auto-syncs schema, same as Phase 4.4.

**Real side (KHUR)**: new `KhurExchangeService`
(`libs/shared/src/khur/khur-exchange.service.ts`), config-gated via
`fakeExternal.khurEnable`, called from `UserService.create` right after
the existing KYC screening call — same non-blocking, advisory shape.
Following `context/Technical Requirement EN (1).docx.md` §1.6, which names
22 specific KHUR service codes, two High-priority ones are modeled
explicitly: `getLegalEntityInfo` (WS100301, legal-status check → new
`Company.khurStatus`/`khurCheckedAt` columns) and
`getLegalEntityDirectorInfo` (WS100302, director/authorized-signatory
lookup, used to prefill `beneficialOwnerInfo` when the applicant left it
blank). `FakeKhurController` (`fake-external-systems/khur.controller.ts`)
extended with a `service` discriminator on `POST /khur/query` and a second
in-memory map (`legalEntityDirectors`); demo taxId key changed from
`"1234567"` to `"5010099"` (unused by `scripts/seed-demo-data.sh`'s
`5010001`-`5010003`).

Verified via direct API calls: registered one company with taxId
`5010099` (recorded `khurStatus: ACTIVE`, `beneficialOwnerInfo` prefilled
from the fake director lookup) and one with an unmatched taxId (recorded
`khurStatus: NOT_FOUND`, `beneficialOwnerInfo` left blank) — both
registrations succeeded identically; confirmed via direct DB query that
the correct values landed on each `Company`/`User` row. Confirmed
registration is rejected with a clear error when any of the three
declarations is missing/false, and when position is blank, on the
self-registration path only (non-registration `/user/add` unaffected).

**Frontend**: `addNewCompanyComponent.tsx` — Step 1
(`CompanyDetailsForm`) gained three document `Upload` fields (same
`beforeUpload => false` pattern as the existing logo upload, base64-encoded
in `onFinishStepTwo`) and an optional beneficial-owner text area, all
gated on `!isUpdate` since they're registration-only. Step 2
(`CompanyAdminDetailsForm`) gained a required `position` field and three
required declaration checkboxes (terms checkbox links to the existing
`/terms` route), also `!isUpdate`-gated, each failing form validation if
unchecked. `companyDetailsComponent.tsx` gained field rows for beneficial
owner and document download links (rendered only when present, so
pre-existing seeded companies show nothing — same backward-compatible
approach as Phase 4.4's KYC badge). `companyProfileComponent.tsx` gained a
`position` row on the existing admin-details card and a new
`KhurStatusBadge` (`Components/IconComponents/KhurStatusBadge/`, modeled
directly on Phase 4.4's `KycStatusBadge`) next to the KYC badge. Verified
via browser click-through: registered a new company through the full
wizard, confirmed submit is blocked until all three checkboxes are
checked, and confirmed the DNA admin's pending-company review view shows
the uploaded documents, beneficial owner, position, and KHUR badge before
approve/reject.

**Bug found and fixed during verification**: `scripts/seed-demo-data.sh`,
`scripts/seed-demo-data-jcm.sh`, and `scripts/seed-phase-a-jcm.sh` all call
`POST user/register` (the self-registration endpoint) directly to seed
demo orgs — none of them supplied `position` or the three declaration
flags, so the new required-field validation broke all three scripts.
Fixed by adding demo-appropriate defaults (`position: "Admin"`, all three
declarations `true`) to each script's `register_org`/`register_and_approve`
helper. `docs/STAKEHOLDER_DEMO_GUIDE.md` and
`docs/STAKEHOLDER_DEMO_GUIDE_JCM.md`'s live `/registerCompany` click-
through sections were also updated with the new required fields (document
uploads, position, declaration checkboxes) and a note on the KHUR/
beneficial-owner badge now shown after approval.

---

## Phase 6 — DNA identity correction: NAMEM, not MECC: Status DONE

Corrected an institutional-mapping assumption made during the initial
config sweep (`docs/TODO.md` "Mongolia rebrand"): the root/bootstrap
company created with `CompanyRole.DESIGNATED_NATIONAL_AUTHORITY` at
startup (`backend/services/libs/shared/src/setup/handler.ts`, driven by
the `national` service's `name` env var) had been named "Ministry of
Environment and Climate Change (MECC)". MECC is the policy ministry that
Climate Law Art. 8.3 grants Article 6/carbon-market authorization powers
to functionally, but the DNA is now confirmed to be the **National Agency
for Meteorology and Environmental Monitoring (NAMEM)** — an agency
operating under MECC's portfolio, not MECC itself.

Changed the `name` env var (`docker-compose.yml`, `docker-compose-image.yml`)
that seeds the root DNA company from "Ministry of Environment and Climate
Change" to "National Agency for Meteorology and Environmental Monitoring
(NAMEM)", and updated `MINISTER_NAME_AND_DESIGNATION` / the unused
`VITE_APP_GOVERNMENT_MINISTRY` build arg to match (title changed from
"Minister" to "Director General", since NAMEM is an agency, not a
ministry). Left the `Ministry: "Environment"` sectoral-classification env
var as-is — NAMEM still sits within the environment portfolio, so that
field is still accurate. Updated demo/stakeholder docs
(`docs/STAKEHOLDER_DEMO_GUIDE.md`, `docs/STAKEHOLDER_DEMO_GUIDE_JCM.md`,
`docs/README_feasibility.md`, `docs/DEVELOPMENT_LOG.md` Phase 0) that named the DNA
company as MECC in prose or credential tables.

This is a config-only + docs-only change — no entity/schema/endpoint
changes, since `CompanyRole.DESIGNATED_NATIONAL_AUTHORITY` was already the
correct role; only the display name attached to that root company changes.
Landed on its own branch (off `dev`, separate from any other in-flight
work) given the request to isolate this correction for review before
merging, since it changes the identity of the DNA actor referenced
throughout the demo guides.

**Follow-up correction — `AUTHORITY_SECONDARY` belongs on the Ministry
org, not NAMEM.** After the rename above, `scripts/seed-demo-data.sh`'s
`AUTHORITY_SECONDARY` demo officer (Narantsetseg) was briefly moved to a
`d.narantsetseg@namem.gov.mn` address on the theory that she's a second
admin of root's own DNA/NAMEM company. Rechecking Climate Law Art. 11.1
and Chapter 8 draft §8.3.1-8.3.5/§8.19.3 shows that's wrong: Art. 11.1
defines NAMEM as the registry **operator** (day-to-day operations), while
§8.3.4 reserves legal decisions on high-risk actions (credit issuance,
transfer, cancellation, corresponding adjustment — exactly what §8.19.3's
two-level authorization gates) to "the эрх бүхий төрийн байгууллага" —
the Ministry per Art. 8.3, explicitly distinct from the operator. Two
officers under the same reporting line (both NAMEM) don't give that
dual-control check real independence either. Reverted her to the
**Ministry (MECC)** company: `scripts/seed-demo-data.sh` now calls
`user/add` with the Ministry admin's token (`s.bold@mecc.gov.mn`), not
root's, so she lands on that company; her email is back to
`d.narantsetseg@mecc.gov.mn` (this is the correct domain for her now —
she's genuinely a Ministry officer). `docs/README_feasibility.md` and
`docs/DEMO_GUIDE.md` updated to match.

---

## Phase 7 — §8.5.2 national registry accounts (Reserve/Adaptation withholding): Status DONE

Demonstrates §8.5.2 ("Types of registry accounts") of the draft NCR
regulation (`context/БҮЛЭГ 8. ... .docx.md`), which turned
`docs/COP_UPDATES_RESPONSE.md` item 6's earlier "not built, no legal basis
yet" call into a concrete, government-drafted account taxonomy — see that
doc's updated item 6 for the full reasoning and scope decision.

**Correction that shaped this phase**: before writing any code, planning
surfaced that the composite-key account-tag system already in the codebase
(`GovernmentCreditAccounts`, `OrganisationCreditAccounts` enums,
`companyId#accountTag` ledger keys) belongs to the **dead Programme/NDC
system** (`docs/COP_UPDATES_RESPONSE.md` item 2 already confirms
`programme.controller.ts` is dead code from the Programme→Project rename).
`GovernmentCreditAccounts.OMGE` is wired end-to-end only inside that dead
path — a naming precedent, not working infrastructure. The actual **live**
issuance path is `ProgrammeLedgerService.issueCredits`
(`backend/services/libs/shared/src/programme-ledger/programme-ledger.service.ts`),
called from `document-management.service.ts` when a verification report is
DNA-approved — confusingly named (a holdover from the Programme era) but
real and actively used. Future readers: don't assume the composite-key
system is live just because it looks complete; check what actually calls
it.

**Scope decision** (agreed with the project team before implementation):
data model + display, plus issuance-time withholding math — not full
lifecycle routing of transfer/retirement/dispute through explicit account
destinations. That remainder is written up in
`docs/TODO_LIFECYCLE_ROUTING.md`.

**Real side (accounts + withholding)**: `GovernmentCreditAccounts`
(`enum/government.credit.accounts.enum.ts`) gained `RESERVE`, `ADAPTATION`,
`CANCELLATION`, `CLOSURE`, `SUSPENSE`, `PENDING` alongside the existing
`INTERNATIONAL`/`LOCAL`/`OMGE`. New `RegistryAccountConfigEntity`
(`entities/registry.account.config.entity.ts`) holds one admin-editable
withholding percentage per account type — a DB row rather than a static
constant, because §8.14.3 ties the Reserve percentage to an evolving risk
methodology and §8.14.6 requires it be publicly disclosed. `CreditBlocksEntity`
gained a nullable `accountTag` column. `issueCredits` now: computes
`reserveAmount`/`adaptationAmount` from the configured percentages before
creating credit blocks (via new `CreditBlocksManagementService.
getNewWithheldCreditBlock`, a sibling to `getNewCreditBlock`), issues the
net amount to the participant and the withheld amounts as blocks owned by
the Ministry company (`CompanyRole.MINISTRY`), and — this was the subtle
part — updates the ledger-replicated `company.creditBalance` field using
the **net**, not gross, total, so it stays consistent with what the
participant's credit blocks actually hold; `project.creditIssued`/
`creditBalance` still reflect the **gross** verified amount per §8.10.4.1.1
bookkeeping. v1 uses one global percentage per account type, not
per-activity-category (§8.14.2 lists categories) — a known simplification,
not silently dropped.

**Real side (display)**: new `NationalAccountBalancesViewEntity`
aggregates `credit_blocks_entity` by `accountTag`. New endpoints on
`CreditTransactionsManagementController`: `GET nationalAccounts`
(authenticated, full breakdown + config), `GET nationalAccounts/public`
(no guard — §8.14.6 requires the Reserve balance be public, same
no-guard pattern as `GET projectManagement/public` from item 3), `POST
updateAccountConfig` (admin, edits withholding percentages).

**Frontend**: new `NationalAccountsPage`/`NationalAccountsTableComponent`
(`web/src/Pages/CreditPages/`), routed at `/credits/nationalAccounts`,
nav entry alongside the other credit pages. New `PublicReserveAccount`
component on the homepage, next to `PublicProjects`, sourced from the
public endpoint via plain `axios` (same unauthenticated-fetch pattern as
`PublicProjects.tsx`).

**Verification performed**: backend (`yarn build`, `node:20-alpine`) and
frontend (`tsc -b && vite build`) both compile cleanly with the new
entities/enums/services/endpoints/pages; new i18n JSON files parse.
**Not yet run in this pass**: a live docker-compose stack exercise
(issuance against seeded data with a configured withholding percentage,
hitting the new endpoints, browser click-through of the new page and
homepage stat card) — the local Node toolchain outside Docker was broken
in the environment this phase was built in, and a full compose stack
spin-up/seed/click-through was out of scope for this session. Whoever
verifies live should follow this phase's `DEMO_GUIDE.md` section, which
notes the Ministry-company prerequisite for withholding to take effect.
(Verified live in Phase 9.)

**Post-review fixup**: a code review of the branch found 2 correctness bugs and 2 authorization gaps, all fixed:
- Combined Reserve+Adaptation withholding could exceed 100% (each was only
  validated 0–100 independently), producing a negative `netAmount` and a
  credit block with negative `creditAmount`. Fixed with a combined-total
  check in `updateAccountConfig` plus a defensive cap in `issueCredits`.
- New `accountType.*` i18n keys were unreachable — siblings of an existing
  flat `"accountType"` string key in the same JSON object, which i18next's
  dot-based key traversal can't descend into. Renamed to a nested
  `accountTypeLabel` object.
- `updateAccountConfig` and `GET nationalAccounts` were gated by
  `Action.Update`/`Action.Read` on `ProjectEntity` — permissions most
  company-admin roles hold, not just Ministry. Added a service-layer
  `assertNationalAccountsAccess` check (Ministry or DNA/root only),
  following the existing role-check-inside-the-service pattern from
  `CaService.updateHeadroom` (`Designation.AUTHORITY_PRIMARY/SECONDARY`)
  rather than borrowing that unrelated demo-mockup enum.
- `getNewWithheldCreditBlock` duplicated nearly all of `getNewCreditBlock`.
  Merged into one method with optional `ownerCompanyId`/`accountTag`
  parameters.

**Post-review follow-up (requested while testing)**: the question was
whether all 10 §8.5.2 account types are visible in the demo. They weren't —
`accountTag` was only ever set for Reserve/Adaptation, and
`NationalAccountBalancesViewEntity`'s `GROUP BY` meant untouched tags never
appeared, not even as zero rows. Addressed two ways:
- **Government/`LOCAL` wired to real withholding**, alongside Reserve/
  Adaptation (§8.15's national/policy share) — same pattern, third
  `RegistryAccountConfigEntity` row, third withheld block per issuance. The
  combined-percentage cap and the defensive over-100% guard in
  `issueCredits` were extended to three values, capped in §8.10.4.1's
  deduction order (Reserve → Adaptation → Government).
- **`queryNationalAccounts` now enumerates all 9 `GovernmentCreditAccounts`
  values** (INTERNATIONAL, LOCAL, OMGE, RESERVE, ADAPTATION, CANCELLATION,
  CLOSURE, SUSPENSE, PENDING) and synthesizes a real zero-balance
  placeholder (owned by the Ministry company) for any type with no
  `credit_blocks_entity` rows yet, instead of omitting it. 3 of 10 account
  types now carry real regulatory math and real balances (Reserve,
  Adaptation, Government); the other 6 government-scoped types are visible
  at zero; Holding (item 1) is intentionally excluded from this table since
  it's already shown on Credit Balance. The remaining behavior gap —
  Cancellation/Closure/OMGE/Suspense/Pending needing real retirement/
  transfer/dispute routing to ever be non-zero — is unchanged in
  `docs/TODO_LIFECYCLE_ROUTING.md`.

---

## Phase 8 — Seed the missing Ministry (MECC) company: Status DONE

Closed the gap Phase 7 flagged but didn't fix: no seeded company ever held
`CompanyRole.MINISTRY`, so Reserve/Adaptation/Government withholding
(Phase 7) silently computed to 0% on every issuance in a freshly-seeded
stack — `issueCredits`'s `ministryCompany &&` guards zeroed all three
percentages whenever `companyRepo.findOne({ where: { companyRole:
CompanyRole.MINISTRY } })` came back empty, and the National Accounts
page's placeholder rows fell back to showing "Unassigned" as the owner.
Found by live-testing after Phase 6 (the DNA correction) — confirmed via
direct DB query that no company had `companyRole = 'Ministry'` in the
seeded data; the closest-named company, "Ministry of Environment and
Climate Change," turned out to be the DNA company (role `DNA`, now named
NAMEM per Phase 6), not a `Ministry`-role company at all.

`scripts/seed-demo-data.sh` gained a `register_ministry()` helper (a
`register_org()`-shaped function, but with the different required-field
set `organisation.dto.ts` demands for `CompanyRole.MINISTRY`:
`nameOfMinister`/`govDep`/`ministry`/`sectoralScope` instead of
`taxId`/`paymentId`) and now registers + approves Ministry of Environment
and Climate Change (MECC) — admin `s.bold@mecc.gov.mn` — as part of the
standard org setup, alongside the existing PD/IC orgs. `govDep`/
`sectoralScope` use placeholder enum values (`GovDepartment`/
`SectoralScope` are unlocalized template enums carried over from the
platform's original country context — no Mongolia-specific values exist
for either), same "known placeholder, not silently wrong" treatment as
the other `docs/TODO.md` TBD fields. `docs/DEMO_GUIDE.md` Phase 7's
prerequisite note updated to point at this seeded company instead of
describing it as something the operator must create by hand.

**Two more pre-existing seed-script bugs found and fixed while verifying
this end-to-end against a fresh stack** (unrelated to the Ministry work
itself, but both blocked verifying it):
- `register_org()`/the new `register_ministry()` were failing every
  registration with `missingRegistrationDocument` — the Chapter
  8.6 alignment change added a hard requirement for three document-upload fields
  (`stateRegistrationCertificate`/`charterDocument`/
  `authorizedRepresentativeDecision`) on the self-registration path, but
  the later "fix seed scripts" pass only patched the
  position/declaration fields that change itself had broken, missing this
  one. Fixed by adding a placeholder base64 value (`DEMO_DOC_B64`) to both
  registration helpers. `scripts/seed-demo-data-jcm.sh` /
  `scripts/seed-phase-a-jcm.sh` have their own separate `register_org()`
  copies with the same gap — not fixed here, out of scope for this phase
  (since fixed).
- The AUTHORITY_PRIMARY designation grant hardcoded `docker exec db psql`
  instead of using the script's own `$DB_CONTAINER`/`$DB_USER`/`$DB_NAME`
  variables (every other DB call in the script uses them). Harmless
  against the container's actual own compose stack, where the db container
  really is named `db` — but it silently breaks isolation for anyone
  running the script against a differently-named/parallel stack (e.g. a
  verification run in a separate Docker Compose project). Fixed to use the
  configured variables like the rest of the script.

MECC (Ministry) and NAMEM (DNA) are now both present and distinct in
seeded data, matching Phase 6's institutional correction: MECC holds the
policy-ministry role Climate Law Art. 8.3 assigns Article 6 authorization
power to functionally, NAMEM holds the DNA role that actually exercises
it, and Phase 7's withholding accounts are owned by MECC as
`CompanyRole.MINISTRY` intends.

---

## Phase 9 — Configure illustrative withholding percentages in the seed script: Status DONE

Closed the last gap in the Phase 7/8 loop: MECC now exists (Phase 8), but
`RegistryAccountConfigEntity` starts empty, so `issueCredits` still
withholds 0% by default — National Accounts showed every balance at zero
even with MECC seeded, since no percentage was ever configured. Found when
testing why balances were still zero after Phase 8.

Checked both source documents for a real number to use before picking
one. Neither has one: §8.14.3 defers the Reserve percentage to a future
risk-assessment methodology ("activity risk, permanence, uncertainty,
reversal risk, MRV capacity"), and the Phase 2 Technical Report defers it
to "Art. 8.3.5 subsidiary instruments" not yet drafted. §8.15 (Government/
Adaptation account) specifies no percentage at all. The only concrete
percentages anywhere in the context docs — 5% adaptation levy, 2% OMGE
deduction — are Singapore's specific bilateral Implementation Agreement
parameters for cross-border ITMO transfers, not a domestic issuance-
withholding rate; using them here would misrepresent a bilateral-transfer-
specific number as Mongolia's general policy. Raised this with the project
team rather than picking a number unilaterally.

**Decided**: set illustrative placeholder percentages (Reserve 10%,
Adaptation 5%, Government/`local` 5% — well under the 100% combined cap)
in `scripts/seed-demo-data.sh`, clearly documented as made-up demo values,
not sourced figures. Added right after the MECC/PD/IC orgs are registered
and approved, before the project pipeline starts, via three
`updateAccountConfig` calls as `ROOT_TOKEN` (DNA has the same access as
Ministry per `assertNationalAccountsAccess`). `docs/DEMO_GUIDE.md`'s
Phase 7 section updated to reflect that this is now pre-configured by the
seed script, with the manual `curl` steps kept for anyone who wants to
change the percentages.

**Verified end-to-end** against a fresh isolated Docker Compose stack
(separate compose project, remapped ports, so the running demo stack
wasn't touched): full seed run completes, then `GET nationalAccounts`
confirmed — on a 4500-credit verification, Reserve 450 / Adaptation 225 /
Government 225 (10%/5%/5%), all owned by MECC (`companyId` 10), the other
6 government-scoped types still at honest zero.

---

## Verification (every phase)

1. `docker compose build` + `docker compose up -d` — confirm all 6
   containers healthy (`docker compose ps`), matching the working pattern
   established in prior sessions.
2. Re-run the Phase 0 seed script (or confirm existing seeded data still
   loads) after each phase to catch backward-compat breaks early.
3. Browser click-through for each new screen, logged in as root and as at least one
   non-Authority role, to confirm existing flows are untouched.
4. Check `docker logs` on `national`/`stats` for new errors after each
   phase, the same way the earlier `stats` DI crash and CA logging gaps
   were caught in this session.

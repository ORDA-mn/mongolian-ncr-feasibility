# Custom Features vs. Upstream UNDP DPG v2.0

This catalogs every feature in this fork that is **not** in the upstream
UNDP DPG v2.0 open-source carbon registry (`main` as commissioned) — i.e.
everything built for the Mongolia NCR feasibility demo. It mirrors the
"What Must Be Custom-Built for Mongolia" comparison table in the
Phase 2 Technical Report (June 2026, §2.2), updated
with actual build status. Full build narrative, corrections, and file-level
detail live in `docs/DEVELOPMENT_LOG.md`; this is the index/summary.

**Read this alongside the caveat that governs the whole demo**: everything
below is a *feasibility mockup*, not a production implementation — most
custom modules stub out validation states the report specifies (e.g. CA's
`SUBMITTED_TO_CARP`/`REVERSED`) because nothing in this codebase drives them
yet. Where a row below says "DONE," it means *demoable end-to-end*, not
production-hardened.

---

## Summary table

| # | Component | Report Classification | Description | Status | Where |
|---|---|---|---|---|---|
| 1 | Corresponding Adjustment (CA) Module | Custom Development | Tracks Article 6.2 corresponding-adjustment debits against Mongolia's live NDC headroom: a CA register keyed to each international transfer, a singleton NDC headroom register (target / confirmed debits / domestic reserve ring-fence / remaining headroom), and a hard blocking check that rejects any transfer that would breach the ring-fence before the ledger write happens. | **DONE** — CA register, NDC headroom ring-fence (blocking), lazy dual-sign reconciliation | Phase 2 |
| 2 | Activity Lifecycle State Machine (14-status) | Custom Development | A 14-value regulatory lifecycle status computed on read from the existing project/activity data, extending the frontend's pre-existing 25-value status enum so the timeline UI shows the full regulatory sequence instead of the backend's native 5 stages. | **DONE** — `ProjectLifecycleStatus`, computed on read | Phase 3 |
| 3 | Credit Lifecycle State Machine (15 statuses) | Custom Development | A credit-block-level state machine (issued → held → split/transferred → retired/internationally-transferred → cancelled, etc.) — the platform natively has no equivalent state tracking at the credit-block level at all. | **DONE**, naming diverged from report's OMGE/Adaptation vocabulary — see the correction in `docs/DEVELOPMENT_LOG.md` | Phase 3 |
| 4 | Transfer Type Taxonomy (10 types) | Custom Development | A 10-type transfer classification (domestic, international, retirement, cancellation, split, reversal, etc.) replacing the platform's native generic single transfer type. | **DONE**, taxonomy complete but only 5/10 have a live create-flow (ISSUED, TRANSFERED, INTERNATIONAL_TRANSFER, RETIRED, VOLUNTARY_CANCELLATION); OMGE cancellation, adaptation-levy, reserve transfer flows still unbuilt | Phase 3 |
| 5 | Dual-Level Approval / four-tier sign-off (NCR Reg. §8.19.3) | Custom Development | Requires two designated officers (Primary + Secondary Registry Authority) to both sign off before a high-risk action — credit issuance or an ITMO transfer — completes, on top of the platform's native single-approver model. | **DONE** — `ApprovalGateEntity`, gates credit issuance (Tier 3) and ITMO transfer (Tier 3+4) | Phase 1 |
| 6 | Pre-Transfer Validation Workflow | Custom Development | A chain of pre-conditions (credit eligibility, dual sign-off, CA/ring-fence adequacy) that must all pass before an international transfer is allowed to proceed, replacing the platform's native no-pre-check transfer path. | **PARTIAL** — Tier 3 sign-off + Tier 4 CA/ring-fence check block international transfer; OMGE confirmation and reserve-adequacy checks not yet distinct gates | Phase 1/2 |
| 7 | NDC Tracking System Integration (8.24) | Custom Development | A connector that pulls Mongolia's NDC 3.0 sectoral targets from MECC's (simulated) NDC tracking system and writes them into the NDC headroom register, as a second provenance alongside manual entry — the platform has no NDC integration natively. | **DONE** (fake responder) — read-only sync into `ndc_headroom_register` | Phase 4.3 |
| 8 | GHG Inventory System Integration (8.25) | Custom Development | A connector that pulls national GHG inventory baseline figures from CCRCC's (simulated) system into the registry — zero native coverage on the platform. | **DONE** (fake responder) — read-only baseline feed | Phase 4.3 |
| 9 | One-Way Cryptographic MRV Ingestion Gateway | Custom Development | Verifies the cryptographic signature on monitoring-report data sourced from ADB's National MRV Framework before it's accepted into a Monitoring report, standing in for the real HSM-backed signer that doesn't exist yet. | **DONE** (fake responder, HMAC-based) — verify badge on Monitoring reports | Phase 4.5 |
| 10 | KYC Sanctions Screening API | Custom Development | Screens new organisations against a sanctions deny-list at registration time, per Art. 8.6.3 — the platform has no KYC/sanctions-screening layer natively. | **DONE** (fake responder) — advisory, non-blocking on org registration | Phase 4.4 |
| 11 | Mongolian Cyrillic Localization | Custom Development | Full UI, notifications, and public-portal translation into Mongolian Cyrillic script. | **NOT DONE** — explicitly out of scope this round (i18n loader is language-agnostic; see `docs/HANDOVER.md`, Known limitations) | — |
| 12 | OMGE / Adaptation Levy Gates | Configuration | Hard validation gates enforcing the 2% Overall Mitigation in Global Emissions cancellation and the (Singapore IA) 5% adaptation levy on qualifying transfers. | **PARTIAL** — Reserve/Adaptation/Government withholding computed at issuance; OMGE 2% cancellation and Singapore adaptation-levy hard gates not built | Phase 6 |
| 13 | Reserve Account Percentage | Configuration | An admin-editable buffer-reserve withholding percentage applied at credit issuance, with the resulting Reserve balance publicly disclosed per §8.14.6 — the platform has no buffer/reserve concept natively. | **DONE** — admin-editable withholding %, public disclosure endpoint | Phase 6 |
| 14 | JCM/JCMA Bilateral API Connector | Configuration | Reports issuances, transfers, and corresponding adjustments to Japan's JCM/JCMA bilateral partner system, and pulls activity status back — the platform has no bilateral-partner API integration natively. | **DONE** (fake responder) — issuance/transfer/CA/activity sync, non-blocking on failure | Phase 4.2 |
| 15 | CAD Trust Integration Sync | Configuration | Syncs confirmed CA entries to the CAD Trust cross-registry ledger for double-counting prevention, with a manual retry path for sync failures. | **DONE** (fake responder) — fire-and-log sync + manual retry on CA confirmation; upstream `CadtModule`/`CadtApiService` found dead (wired to legacy `Programme`), bypassed rather than extended | Phase 4.1 |
| 16 | PDPL Consent Management | Configuration | Captures AML/sanctions, conflict-of-interest, and terms-of-use/data-protection consent at registration per Mongolia's Personal Data Protection Law Art. 14.1 — the platform has no consent-capture step natively. | **DONE** — AML/conflict-of-interest/terms declarations recorded at registration | Phase 5 |

Beyond the report's original 16-item list, two more items emerged from
later government-drafted regulation text (`context/БҮЛЭГ 8. ... .docx.md`)
and were also custom-built:

| # | Component | Driving spec | Description | Status | Where |
|---|---|---|---|---|---|
| 17 | §8.6 registration alignment (KYC docs, position, beneficial owner, 3 declarations) | Draft NCR Reg. §8.6.2 | Adds the supporting documents, admin position, beneficial-owner info, and three legal declarations §8.6.2 requires beyond what native registration collects. | **DONE** | Phase 5 |
| 18 | KHUR (Mongolian state legal-entity registry) integration | Technical Requirement EN §1.6 | Looks up a registering company's legal status and authorized signatory/director against Mongolia's KHUR state registry, prefilling beneficial-owner info when left blank — no equivalent exists on the platform. | **DONE** (fake responder) — legal-entity + director lookup, prefills beneficial owner | Phase 5 |
| 19 | §8.5.2 national registry accounts (Reserve/Adaptation/Government withholding, 10-type account taxonomy, public balance) | Draft NCR Reg. §8.5.2 | Models the government-drafted 10-type national account taxonomy (Reserve, Adaptation, Government, Cancellation, Closure, Suspense, Pending, etc.) with real withholding math computed at issuance for 3 of the 10 — the platform has no national-account concept natively. | **DONE**, partial — see gap below | Phase 6 |

---

## Native baseline (out-of-the-box, unmodified from upstream)

Per the report's own gap assessment (§2.1), 7 of 13 mandatory NCR modules
work natively and needed no custom build. The table below is the full
picture: everything upstream's own README (`undp/undp-national-carbon-
registry#features-and-user-flow` and surrounding sections) documents as a
native feature, whether or not it was already called out above. "Status in
this fork" distinguishes untouched-and-used, untouched-and-unused, and
extended-on-top — nothing in this table was rewritten or replaced (see
the additive-only constraint in `docs/DEVELOPMENT_LOG.md`).

| Feature | Description | Status in this fork |
|---|---|---|
| Organisation/company onboarding | Pending → Active/Rejected approval workflow | Untouched |
| RBAC roles (Root, DNA/Company Admin/Manager/ViewOnly cascade; 7 `CompanyRole` values — IC, PD, API, DNA, Ministry, ClimateFund, ExecutiveCommittee) | Native permission hierarchy | Untouched; #5 above (`Designation`) layers an 8th-role split on top, doesn't replace it |
| Project/activity lifecycle (`documentManagement`) | Design doc → methodology → validation → monitoring → verification → authorization chain | Untouched; #2/#3 above add a 14-status regulatory view computed on read |
| Credit issuance & serialization | UNFCCC Decision 6/CMA.4-aligned serial numbers, full/partial block splits on transfer | Untouched; the Art. 8.9 8-component format upgrade was scoped into Phase 3 but its completion isn't independently confirmed — verify before demoing |
| Credit transfer / retirement | Domestic transfer, retirement (including cross-border retirement's request/accept shape) | Untouched; that request/accept shape was reused as the model for #4/#19's international-transfer flow |
| AEF (Art. 6.2) reporting | Auto-generates reports in the Agreed Electronic Format | Untouched; #1/#19 add new branches (international transfer, cross-border events) |
| Ledger (project ledger + credit-blocks ledger) | Immutable append-only record of every project/credit event | Untouched — every custom addition writes through it, none bypass it |
| Async replicator service | Replicates ledger events into the queryable Postgres operational DB | Untouched — new entities (CA register, approval gates, national accounts) all follow this same read pattern |
| Analytics/Stats service | Serves dashboard statistics from the operational DB | Untouched |
| Dashboard | Interactive visualization of issued/transferred credits, active projects | Untouched; #5 above adds a "Pending Sign-offs" task-panel entry |
| Interoperable data model (CAD Trust alignment, ITMO Registry Standard Connection Platform, Open REST API) | Data shapes aligned to external standards | Partially dead: `CadtApiService`/`CadtModule` found wired to the legacy `Programme` entity, not the live system — bypassed by a fresh sync path (#15) rather than extended |
| **UNDP ITMO Voluntary Bilateral Cooperation Platform sync** (`data-importer` module) | Real (not mocked) daily sync of projects/credits with UNDP's own bilateral platform, `carboncooperation.undp.org` | **Not evaluated this pass** — disabled by default, distinct from the Japan-specific JCM/JCMA fake responder built in #14; worth an explicit decision on whether Mongolia should wire this too |
| Pluggable ledger backend (`LEDGER_TYPE`: QLDB or PostgreSQL) | Ledger interface abstraction | Untouched — PGSQL is what's live |
| Pluggable Geo Location Service (`LOCATION_SERVICE`: File or Mapbox) | Region/coordinate lookups | Untouched interface; we only populated the file-based `regions.csv` with real Mongolian aimags (Phase 0) |
| Pluggable File Service (`FILE_SERVICE`: Local or S3) | Static file/document hosting | Untouched — reused as-is for #17/#18's KYC document uploads |
| Container deployment (`docker-compose.yml`) | Per-service Docker containers | Untouched — this is the deployment path used/verified after every phase |
| Serverless/AWS Lambda deployment (`serverless.yml`) | Alternative FaaS deployment option | **Not evaluated this pass** — only the container path has been run |
| User onboarding hierarchy | Root → DNA Admin → Company Admin → Manager/ViewOnly cascade | Untouched; #5's Designation split sits alongside it, not instead of it |
| Localization framework (`web/public/locales/`) | i18n scaffolding — English native; French/Spanish in progress upstream | Untouched, unused — Mongolian Cyrillic explicitly out of scope this round |
| Swagger API docs (`/national`, `/stats`) | Auto-generated REST API reference | Untouched |
| Customization Framework (config/enum/DTO extension points, documented in upstream README) | Meta-documentation for country-specific forks | Not itself a feature — it's the reason every addition above could stay additive-only instead of forking core files |

---

## Known gaps / explicitly deferred

- **Mongolian Cyrillic localization** (#11) — out of scope for this phase;
  the i18n architecture already supports it.
- **Full account-lifecycle routing for §8.5.2** (#19) — only Reserve,
  Adaptation, and Government accounts carry real withholding math; the
  other 6 government-scoped account types (Cancellation, Closure, OMGE,
  Suspense, Pending, International) show as real zero-balance rows but have
  no flow that ever populates them. Suspense-account dispute freezing has
  no dispute entity to hang off yet. Details: `docs/HANDOVER.md`, Known limitations.
- **OMGE 2% / adaptation-levy 5% hard gates** (#12) — taxonomy exists
  (#4) but no enforcement path.
- **Dead code found, not removed**: the legacy `Programme` entity/
  controller (pre-rename from `Programme` → `Project`, per `CHANGES.md`
  v2.0) and upstream's `CadtApiService`/`CadtModule` are both unreachable
  from the live system but still present — candidates for cleanup if this
  goes back upstream. See `docs/HANDOVER.md`, Known limitations.

---

## Architecture note: how the custom pieces are wired in

To keep the native baseline provably unbroken, every custom module follows
the same shape:

- **Additive only** — new nullable columns/tables/enums, never a rewrite of
  an existing entity or endpoint.
- **Fake external responders** (#7–10, #14–15, #18) live in one new 6th
  `RUN_MODULE=fake-external-systems` container (`backend/services/src/
  fake-external-systems/`), each behind a `fakeExternal.*Enable` config
  flag, each with a demo-only failure toggle so retry/fallback behavior is
  demoable, not just described.
- **Blocking vs. advisory is deliberate per spec, not uniform**: Tier 3/4
  sign-off and the CA ring-fence check (#5, #6, #1) are genuine
  transaction-blocking preconditions; KYC, MRV verification, CAD Trust
  sync, and JCM sync (#10, #9, #15, #14) are fire-and-log/advisory,
  matching the report's own framing of which of these are legally binding
  gates vs. informational layers.
- **Mockup UI is marked**: any screen for a not-yet-legally-enacted
  feature is wrapped in `<MockupBadge>` (`web/src/Components/MockupBadge/`),
  toggleable via `VITE_APP_ENABLE_MOCKUP_BADGES`.

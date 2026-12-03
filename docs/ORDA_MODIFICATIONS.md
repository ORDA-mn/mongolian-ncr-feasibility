# ORDA modifications to the UNDP National Carbon Registry

This document identifies every component and module that ORDA added to,
modified in, or removed from UNDP's open-source National Carbon Registry
while building the Mongolia National Carbon Registry feasibility demo. It
is written for the reviewers named in the TOR: the UNDP Headquarters
expert responsible for the Carbon Credit Registry System, and the Ministry
of Environment and Climate Change (MECC).

This document says where each feature lives in the code, file by file.
What each feature does and how complete it is: `docs/CUSTOM_FEATURES.md`.
The root `README.md` lists the rest of the documentation.

## Baseline

| | |
|---|---|
| Upstream repository | https://github.com/undp/undp-national-carbon-registry |
| Upstream commit this fork starts from | `771b7ce7d6c2e052cd2f8ad5ef9446ce624de02b` (`main`, 27 May 2026; after tag `v2.0`, before `v2.1.0-beta.1`) |
| Modified by | ORDA, July–December 2026 |
| Licence | GNU Affero General Public License v3.0, unchanged (`LICENSE`, `NOTICE`) |

The repository contains upstream's full history up to the baseline, then
ORDA's commits on top. The baseline is tagged `upstream-771b7ce7d` (and kept as
branch `upstream-baseline`), so no network access is needed to check any file:

```bash
git log --stat upstream-771b7ce7d..HEAD             # ORDA's commits, oldest last
git diff --stat upstream-771b7ce7d HEAD             # every changed file
git diff upstream-771b7ce7d HEAD -- <path>          # one file's changes
```

In a clone without the tag, use the commit id `771b7ce7d` instead.

Some modified files show whole-file diffs because of line-ending changes.
Add `-w --ignore-cr-at-eol` to see only the substantive lines.

### Licence notice

This is a modified version of the UNDP National Carbon Registry, as
required by section 5(a) of the AGPL-3.0. ORDA modified it between July
and December 2026; the changes are the ones listed in this document. The
AGPL's section 13 also applies to anyone who runs a modified version as
a network service: its users must be offered the corresponding source
code.

## Summary

| | Files |
|---|---|
| Added by ORDA | 355 |
| Upstream files modified by ORDA | 166 |
| Upstream files removed by ORDA | 15 |

Of the added files, 183 are reference documents in `context/`
(public JCM project filings, the Climate Change Law, the draft NCR
regulation chapter and requirement memos). They are not code.

ORDA's code follows one rule throughout: **add, don't rewrite**. New
features are new modules, entities, columns and enum values. Most
modifications to upstream files wire those in (registering a module,
adding a route, calling a new service at the right step). The rest are
Mongolian branding and place data, and security and bug fixes to upstream
code, each listed below.

## Components added by ORDA

Numbers in the **Feature** column refer to the tables in
`docs/CUSTOM_FEATURES.md`.

### Backend (`backend/services/`)

| Component | Feature | Files |
|---|---|---|
| Dual sign-off (approval gates) | 5, 6 | `libs/shared/src/approval-gate/` (module, service), `entities/approval.gate.entity.ts`, `dto/approval.gate.signoff.dto.ts`, `enum/designation.enum.ts`, `src/national-api/approval-gate.controller.ts` |
| Corresponding Adjustment register and NDC headroom ring-fence | 1, 6 | `libs/shared/src/ca/` (module, service), `entities/ca-register.entity.ts`, `entities/ndc-headroom-register.entity.ts`, `dto/ca.headroom.update.dto.ts`, `src/national-api/ca.controller.ts` |
| International (ITMO) transfer flow | 4, 6 | `dto/credit.international.transfer.request.dto.ts`, `dto/credit.international.transfer.action.dto.ts`, `view-entities/credit.block.international.transfers.view.entity.ts` |
| Credit lifecycle and transaction views | 3, 4 | `enum/credit.lifecycle.status.enum.ts`, `view-entities/credit.block.status.view.entity.ts`, `view-entities/credit.transactions.list.view.entity.ts` |
| Project lifecycle (14 statuses, computed on read) | 2 | `enum/project-lifecycle-status.enum.ts`, `project-management/project-lifecycle-status.util.ts` |
| Art. 8.9 serial number use code | 3 | `enum/credit.serial.use.code.enum.ts` |
| National registry accounts (§8.5.2) and reserve withholding | 13, 19 | `entities/registry.account.config.entity.ts`, `view-entities/national.account.balances.view.entity.ts` |
| CAD Trust sync | 15 | `libs/shared/src/cadt/cadtrust-sync.service.ts` |
| JCM/JCMA bilateral connector | 14 | `libs/shared/src/jcm/` (module, service), `entities/jcm-sync.entity.ts` |
| KHUR legal-entity lookup | 18 | `libs/shared/src/khur/khur-exchange.service.ts` |
| KYC sanctions screening | 10 | `libs/shared/src/kyc/kyc-screening.service.ts` |
| MRV signature verification | 9 | `libs/shared/src/mrv/mrv-gateway.service.ts` |
| Simulated external systems (a sixth service, `RUN_MODULE=fake-external-systems`) | 7–10, 14, 15, 18 | `src/fake-external-systems/` — one controller each for CAD Trust, DAN, JCM, KHUR, KYC, MRV, and NDC/GHG inventory, plus the module |

`libs/shared/src/` is abbreviated to its subfolder in the rows after the
first mention.

### Web (`web/src/`)

| Component | Feature | Files |
|---|---|---|
| Pending sign-offs page and sign-off panel | 5 | `Pages/PendingSignoffsPage/`, `Components/DualSignoffPanel/` |
| Corresponding Adjustment register page | 1 | `Pages/CorrespondingAdjustment/caRegisterPage.tsx`, `.scss` |
| Authorisation chain page | 2, 5 | `Pages/Authorisation/authorisationChainPage.tsx` |
| International transfers (request, approve, list) | 4, 6, 14 | `Pages/CreditPages/creditInternationalTransfersPage.tsx`, `Components/internationalTransferRequestModal.tsx`, `Components/internationalTransferActionModal.tsx`, `Components/creditInternationalTransfersTable.tsx`, `Components/jcmSyncTag.tsx`, `Interfaces/internationalTransfer.interface.ts` |
| Credit block status and transaction pages | 3, 4 | `Pages/CreditPages/creditBlockStatusPage.tsx`, `creditTransactionsPage.tsx`, their tables and interfaces |
| National accounts page and public reserve disclosure | 13, 19 | `Pages/CreditPages/nationalAccountsPage.tsx`, `Components/nationalAccountsTable.tsx`, `Interfaces/nationalAccount.interface.ts`, `Components/Homepage/PublicReserveAccount.tsx` |
| Public project list on the homepage | — | `Components/Homepage/PublicProjects.tsx` |
| Project lifecycle display | 2 | `Components/ProjectDetailsView/activityCycleSteps.util.tsx`, `postAuthorisationStatus.util.tsx` |
| Crediting pathway selection | — | `Definitions/Enums/creditingPathway.enum.ts` |
| KHUR and KYC status badges | 10, 18 | `Components/IconComponents/KhurStatusBadge/`, `KycStatusBadge/` |
| Demo labelling | — | `Components/MockupBadge/` (marks screens for features not yet in law), `Components/FeasibilityBanner/`, `Components/DemoOverride/` (display overrides, off unless `VITE_APP_ENABLE_DEMO_OVERRIDES=true`) |
| Mongolian imagery | — | `Assets/Images/mongolia_night_sky.jpg`, `.webp` |
| Mongolian interface (machine translation; English default) | — | `Definitions/Constants/languages.ts` (offered languages, antd/moment locale), `Components/Internationalization/i18n.ts`, `Components/LanguageSelection/`, `Pages/Login/login.tsx` (selector), `Context/ConnectionContext/connectionContext.tsx` (`Accept-Language`), `App.tsx` (`ConfigProvider`); `web/public/locales/i18n/*/mn.json` (all namespaces), `web/public/locales/i18n/registry/` (strings of ORDA's own screens, previously hard-coded); backend `libs/shared/src/i18n/mn/`, `util/helpers.service.ts` (request language); `web/scripts/check-i18n.mjs`; `docs/i18n/glossary-mn.md` |

### Scripts, documentation and reference material

| Path | Purpose |
|---|---|
| `scripts/seed-all.sh`, `seed-demo-data.sh`, `seed-demo-data-jcm.sh`, `seed-phase-a-jcm.sh`, `backdate-jcm-dates.py` | Load the demo data set (five real JCM Mongolia projects, MN002–MN006, and the demo organisations) through the public API |
| `scripts/deploy.sh`, `deploy-and-seed.sh` | Update and restart a running demo server |
| `scripts/make-deploy-bundle.sh` | Build an offline install bundle for a server without internet access |
| `docs/` | Handover note, feature catalogue, this document, run instructions, demo guides, development log, architecture diagram |
| `context/` | Reference documents the requirements came from |

## Upstream files modified or removed by ORDA

Each row says what changed and why. **Feature** gives the item number in
`docs/CUSTOM_FEATURES.md`, or one of these tags: **branding** (Mongolia
names, images and text in place of upstream's demo country), **data**
(Mongolian place names), **localisation** (Mongolian defaults for country,
map and phone), **terminology** ("Independent Certifier" renamed
"Third-Party Verifier" at stakeholder request), **demo** (behaviour for
the demo only), **security** and **fix** (corrections to upstream code),
**infra** (build, deploy and CI). Rows marked (D) are files ORDA removed.

### Repo root / CI

| File | Change | Feature # |
|---|---|---|
| `.github/dependabot.yml` (D) | Removed. It looked for a `package.json` at the repo root, where there is none, so every run failed. Dependency upgrades are the maintainers' call. | infra |
| `.github/workflows/contributors.yml` (D) | Removed. It auto-generated a contributors list via upstream's bot. | infra |
| `.github/workflows/deployment-demo.yml` (D) | Removed. It deployed to UNDP's AWS EC2/ECR with secrets this fork doesn't have. | infra |
| `.github/workflows/deployment-test.yml` (D) | Removed for the same reason (UNDP AWS test deploy). | infra |
| `.github/workflows/repoHygieneCheck.yml` (D) | Removed upstream's repolinter hygiene check. | infra |
| `.github/workflows/gitleaks.yml` | Scans only the commits a push or PR adds. Upstream's history has findings, so a full scan fails every time. | infra/security |
| `.gitleaksignore` (added) | Marks one gitleaks false positive: a table column key in `caRegisterPage.tsx`. | infra/security |
| `.gitignore` | Ignores `.env`, `*.tsbuildinfo` and offline install bundles (`dist-deploy/`). | infra |
| `CHANGES.md` | ORDA's changes come first: the upstream baseline, git commands to list every change, and what v1.0 and v1.1 contain. Upstream's changelog kept below. | docs |
| `COMMUNITY.md` | Contributors link now points at the upstream UNDP repo, not the removed workflow. | infra |
| `README.md` | Adds a fork section and a quick start; upstream README kept below its own heading. | docs |
| `docker-compose.yml` | Covers secrets, ports and the new service: <ul><li>Secrets come from `.env` and are required, including the DB password and JWT secrets.</li><li>Postgres binds to loopback only.</li><li>Adds a `DB_SYNCHRONIZE` switch.</li><li>The replicator restarts on failure, so a first boot recovers on its own.</li><li>Mongolian country, ministry and serial values.</li><li>Adds the `fake-external` service.</li><li>Web build args renamed from `REACT_APP_*` to `VITE_*`.</li></ul> | infra, branding, 7–10/14/15/18 |

### web build files

| File | Change | Feature # |
|---|---|---|
| `web/.env` (D) | Removed a committed env file with CountryX/UNDP demo values; config now comes from compose build args. | infra |
| `web/.env-cmdrc` | Turns mockup badges on in local dev env. | infra (MockupBadge) |
| `web/Dockerfile` | Adds `--frozen-lockfile` and passes the STAT_URL, REGISTRY_NAME, file-size, mockup-badge and demo-override build args. | infra |
| `web/index.html` | Mongolia title and OG/Twitter meta; removed UNDP's hardcoded Hotjar tracker. | branding/privacy |
| `web/package.json` | Adds `yarn i18n:check`: every English string must have a Mongolian counterpart with the same placeholders. | 11 |
| `web/yarn.lock` | Yarn normalised the lockfile and dropped the unused `fill-range` 7.0.1 entry; everything resolves to 7.1.1. | infra |

### backend/services (root files)

| File | Change | Feature # |
|---|---|---|
| `.env.dev` | Blanked a leaked AWS SMTP access key ID (`AKIA…`). | security |
| `.env.prod` | Blanked the same leaked AWS SMTP access key ID. | security |
| `package.json` | Package renamed from `…-namibia` to `…-mongolia`. | branding |
| `provinces.csv` | Replaced Sri Lankan provinces with 22 Mongolian aimags plus Ulaanbaatar. | data |
| `regions.csv` | Appended 10 Mongolian regions; upstream's Nigerian rows kept. | data |
| `cities.csv` | Replaced Sri Lankan cities with 339 Mongolian soums/districts. | data |
| `districts.csv` | Replaced Sri Lankan districts with 339 Mongolian soums/districts. | data |
| `postalCodes.csv` | Replaced Sri Lankan postal codes with 339 Mongolian postal codes. | data |

### backend/services/libs/core

| File | Change | Feature # |
|---|---|---|
| `app-config/configuration.ts` | Covers secrets, defaults and the fake-external config: <ul><li>JWT secrets are required; there are no guessable defaults.</li><li>Schema sync is opt-in via `DB_SYNCHRONIZE`.</li><li>MN/MECC defaults.</li><li>Removed leaked SMTP and CAD Trust defaults.</li><li>Adds the `fakeExternal` config block.</li></ul> | infra/security, branding, 7–10/14/15/18 |

### backend/services/libs/shared — services

| File | Change | Feature # |
|---|---|---|
| `aef-report-management/aef-report-management.service.ts` | Writes an `INTERNATIONAL_TRANSFER` AEF record when an international transfer is accepted. | 1, 4 |
| `annualreport/annual.report.gen.ts` | Two raw SQL string interpolations parameterised (SQL-injection fix). | security fix |
| `async-operations/async-operations-database.service.ts` | Logs the email payload when email is disabled, so the demo shows what would send. | infra |
| `auth/auth.service.ts` | Carries the user's `designation` into the JWT and the login response. | 5 |
| `auth/strategies/jwt.strategy.ts` | Reads `designation` from the JWT onto the request user. | 5 |
| `credit-blocks-management/credit-blocks-management.service.ts` | Issuance blocks take an owner override, an account tag and the domestic serial use code. | 3, 13, 19 |
| `credit-transactions-management/credit-transactions-management.module.ts` | Registers new views/entities plus the CA, ApprovalGate and JCM modules. | 1, 3, 4, 5, 14, 19 |
| `credit-transactions-management/credit-transactions-management.service.ts` | Domestic transfer checked against a signed, single-use sign-off request; international ITMO transfer request/accept with sign-off, CA ring-fence and JCM sync; transactions and lifecycle queries; national accounts and withholding config. | 1, 3, 4, 5, 6, 13, 14, 19 |
| `document-management/document-management.module.ts` | Provides `MrvGatewayService` to document management. | 9 |
| `document-management/document-management.service.ts` | Two changes: <ul><li>MRV signature check on monitoring reports flagged as MRV-sourced.</li><li>The authorisation step now generates the actual Letter of Authorisation, not the developer's request letter.</li></ul> | 9, bug fix |
| `programme-ledger/programme-ledger.module.ts` | Registers the `RegistryAccountConfig` and `Company` repositories with the ledger module. | 13, 19 |
| `programme-ledger/programme-ledger.service.ts` | Issuance withholds Reserve/Adaptation/Government shares; adds the international-transfer request/accept ledger writes; rewrites the serial use code. | 1, 3, 4, 13, 19 |
| `programme/programme.service.ts` | `addNDCAction` now reads the programme from the ledger, not the stale read model. | bug fix |
| `project-management/project-management.service.ts` | Adds a public project list; project details include a computed lifecycle status. | 2, public portal |
| `serial-number-management/serial-number-management.service.ts` | Adds an 8th serial component (use code); splits preserve it; `getUseCode` and `withUseCode` helpers. | 3 (Art. 8.9 serial) |
| `shared.module.ts` | Registers and exports `ApprovalGateModule` and `CaModule`. | 1, 5 |
| `user/user.module.ts` | Provides the KYC screening and KHUR exchange services to the user module. | 10, 18 |
| `user/user.service.ts` | Covers registration rules and screening: <ul><li>Self-registration requires position, the three declarations and the KYC documents.</li><li>Runs KYC and KHUR screening (non-blocking).</li><li>Saves the designation.</li></ul> | 5, 10, 16, 17, 18 |
| `util/helpers.service.ts` | Passes the request's language to nestjs-i18n; without it every API message came back in English. | 11 |

### backend/services/libs/shared — document generators

| File | Change | Feature # |
|---|---|---|
| `authorisation.letter.gen.ts` | Ministry name now comes from config (MECC) instead of the hardcoded Namibian ministry. Fixed the developer's name appearing as the ministry. | branding, bug fix |
| `letter.of.authorisation.request.gen.ts` | Addressee is the configured ministry instead of the Namibian ministry. | branding |
| `letter.of.intent.request.gen.ts` | Addressee is the configured ministry instead of the Namibian ministry. | branding |
| `letter.of.intent.response.gen.ts` | All four ministry mentions now come from config (MECC). | branding |
| `no.objection.letter.gen.ts` | "Carbon Transparency website" changed to "Mongolia National Carbon Registry". | branding |
| `objection.letter.gen.ts` | The same website-name change. | branding |

### backend/services/libs/shared — DTOs

| File | Change | Feature # |
|---|---|---|
| `dto/credit.transfer.dto.ts` | Optional `approvalGateRef` naming the signed sign-off request; removed an unused `IsIn` import. | 1, cleanup |
| `dto/jwt.payload.ts` | Adds an optional `dsg` (designation) claim. | 5 |
| `dto/organisation.dto.ts` | Adds the three registration document uploads and beneficial owner; server-set KYC/KHUR fields. | 10, 17, 18 |
| `dto/project.create.dto.ts` | Adds optional `startDate` and `estimatedProjectCost`. | 2 / demo data |
| `dto/user.dto.ts` | Adds position, the three declaration booleans and `designation`. | 5, 16, 17 |
| `dto/user.update.dto.ts` | Adds an optional `designation`. | 5 |

### backend/services/libs/shared — entities, enums, views, i18n

| File | Change | Feature # |
|---|---|---|
| `entities/company.entity.ts` | Adds nullable columns for registration documents, beneficial owner, KHUR status and the KYC status enum. | 10, 17, 18 |
| `entities/credit.blocks.entity.ts` | Adds nullable `creditLifecycleStatus` and `accountTag` columns. | 3, 19 |
| `entities/projects.entity.ts` | Adds `startDate`, `estimatedProjectCost` and `creditInternationallyTransferred`. | 1, 4, demo data |
| `entities/user.entity.ts` | Adds `position`, `declarationsAcceptedAt` and the `designation` enum column. | 5, 16, 17 |
| `enum/aef.action.type.enum.ts` | Adds the `INTERNATIONAL_TRANSFER` AEF action type. | 1, 4 |
| `enum/credit.transaction.types.enum.ts` | Expanded to the §8.12.1 taxonomy: international, voluntary cancellation, 6.4, OIMP, reserve, government, correction, CA debit, split. | 4 |
| `enum/government.credit.accounts.enum.ts` | Adds the Reserve, Adaptation, Cancellation, Closure, Suspense and Pending accounts. | 19 |
| `enum/project.audit.log.type.enum.ts` | Adds four international-transfer audit events. | 4 |
| `enum/txtype.enum.ts` | Adds the `TRANSFER_INTL_REQ` and `TRANSFER_INTL` ledger tx types. | 4 |
| `i18n/en/creditTransaction.json` | Messages for international transfer, withholding validation and national accounts access. | 4, 13, 19 |
| `i18n/en/user.json` | Registration validation messages: position, declarations, documents. | 16, 17 |
| `view-entities/activity.view.entity.ts` | Exposes the activity `version` and `creditIssued` columns. | 2 |
| `view-entities/credit.block.retirements.view.entity.ts` | Retirements view also includes `VoluntaryCancellation` transactions. | 4 |
| `view-entities/project.view.entity.ts` | Exposes `creditIssued`. | public portal |
| `view-entities/projectDetails.view.entity.ts` | Exposes international-transferred credits, credits issued, start date and estimated cost. | 1, 4 |

### backend/services/src

| File | Change | Feature # |
|---|---|---|
| `analytics-api/analytics.api.module.ts` | Imports upstream's existing `NationalAccountingModule`, which upstream defined but never registered. | fix |
| `main.ts` | Adds `RUN_MODULE=fake-external-systems`, served at `/fake-external`. | 7–10, 14, 15, 18 |
| `national-api/company.controller.ts` | `getMinistries` now requires a JWT; it was unauthenticated. | security |
| `national-api/credit.transactions.management.controller.ts` | Adds endpoints: <ul><li>International transfer request and action.</li><li>JCM sync status.</li><li>Transactions and block-status queries.</li><li>National accounts, plus a public view.</li><li>Account config update.</li></ul> | 3, 4, 13, 14, 19 |
| `national-api/national.api.module.ts` | Registers the `ApprovalGateController` and `CaController`. | 1, 5 |
| `national-api/project-management.controller.ts` | Adds a guarded `GET /projects/public` project list. | public portal |

### web/public

| File | Change | Feature # |
|---|---|---|
| web/public/favicon.png | Replaced with Mongolia NCR icon. | branding |
| web/public/manifest.json | App name "Mongolia National Carbon Registry"; icon list points at favicon.png. | branding |

### web/public/locales/i18n (English unless noted)

| File | Change | Feature # |
|---|---|---|
| PDD/en.json | "Certify" → "Validate" wording; typo fix ("aciton"). | terminology, fix |
| addCompany/en.json | Labels for 3 registration documents, position, beneficial owner, AML/COI/terms declarations. | 16, 17 |
| addProgramme/en.json | Province/District → "(Aimag)"/"(Soum)"; certifier → verifier. | localisation, terminology |
| company/en.json | Certifier → Third-Party Verifier. | terminology |
| companyDetails/en.json | Beneficial owner and registration-document labels. | 17 |
| companyProfile/en.json | Adds "adminPosition" label. | 17 |
| companyRoles/en.json | Certifier → Third-Party Verifier. | terminology |
| creditPages/en.json | Keys for international transfer, transactions, block lifecycle, national accounts and account types. | 3, 4, 19 |
| creditTransfer/en.json | Certifier → Third-Party Verifier. | terminology |
| dashboard/en.json | Certifier → Third-Party Verifier in PDD status labels. | terminology |
| homepage/en.json | Rewritten for Mongolia: heading, vision, about, FAQ; UNDP/D4C partnership text blanked. | branding |
| login/en.json | Login headings "Mongolia National Carbon Registry". | branding |
| nav/en.json | Menu items: Pending Sign-offs, CA, International Transfers, Transactions, Block Lifecycle, National Accounts. | 1, 3, 4, 5, 19 |
| nav/es.json | Adds Spanish "pendingSignoffs" key. | 5 |
| nav/fr.json | Adds French "pendingSignoffs" key. | 5 |
| ndc/en.json | NDC column label "Programmes" → "National Plan Objectives". | fix |
| programme/en.json | Certifier → Third-Party Verifier. | terminology |
| projectDetailsView/en.json | Certifier → Third-Party Verifier in status labels. | terminology |
| projectList/en.json | Certifier → Third-Party Verifier. | terminology |
| slcfProgrammeTimeline/en.json | Verifier rename; fixes "Validation Report Approved" text that said "Rejected". | terminology, fix |
| slcfRoadmapTimeline/en.json | Certifier → Third-Party Verifier. | terminology |
| user/en.json | Certifier → Third-Party Verifier. | terminology |
| validationReport/en.json | Certifier → Third-Party Verifier. | terminology |
| view/en.json | Certifier → Third-Party Verifier. | terminology |

### web/src (root, Assets, Casl, Config, Context, Definitions, locales)

| File | Change | Feature # |
|---|---|---|
| web/src/App.tsx | Routes for new pages: international transfers, transactions, block statuses, national accounts, sign-offs, CA, authorisation chain. | 1, 3, 4, 5, 19, demo |
| web/src/Assets/Images/homepage_img*.png (3) | Homepage carousel images replaced with Mongolian imagery. | branding |
| web/src/Assets/Images/logo-slider.png | Logo replaced. | branding |
| web/src/Assets/Images/sigiriya.jpg / .webp (D) | Sri Lanka login background removed (replaced by mongolia_night_sky). | branding |
| web/src/Casl/ability.ts | Comment-only: removed "Added for Zimbabwe Registry Permission" remarks; no rule changes. | cleanup |
| web/src/Config/apiConfig.ts | API paths for approval gate, CA register/headroom, public projects, international transfer, lifecycle views. | 1, 3, 4, 5, 7, 13, 14, 19 |
| web/src/Config/uiRoutingConfig.ts | Adds PENDING_SIGNOFFS route. | 5 |
| web/src/Context/ConnectionContext/connectionContext.tsx | Sends `Accept-Language` with every API request, so backend messages follow the language selector. | 11 |
| web/src/Context/UserInformationContext/userInformationContext.tsx | Stores the user's sign-off designation in context/localStorage. | 5 |
| web/src/Definitions/Definitions/programme.definitions.tsx | Display-only normalisation of placeholder serial "CA0NNN-MN-XX" in stored serial numbers. | demo |
| web/src/Definitions/Definitions/userInformationContext.definitions.tsx | Adds optional `designation` field. | 5 |
| web/src/Definitions/Enums/programmeStage.enum.ts | Adds 14-value ProjectLifecycleStatus enum mirroring the backend. | 2 |
| web/src/locales/i18n/homepage/en.json | certifiersTitle → "Third-Party Verifiers". | terminology |

### web/src/Components

| File | Change | Feature # |
|---|---|---|
| AddNewProgramme/ProgrammeCreationComponent.tsx | Crediting-pathway selector (display only, not persisted); MN phone default; fax optional; cost coerced to number. | demo, localisation, fix |
| CoBenifits/assessment.tsx | Phone default country LK → MN. | localisation |
| Company/AddNewCompany/addNewCompanyComponent.scss | Wider buttons; wrapping text for longer labels. | 17 |
| Company/AddNewCompany/addNewCompanyComponent.tsx | §8.6 registration: 3 required document uploads, position, beneficial owner, 3 declarations. | 16, 17 |
| Company/CompanyDetails/companyDetailsComponent.tsx | Shows beneficial owner and registration-document links (http(s) only). | 17 |
| Company/CompanyProfile/companyProfileComponent.scss | Placeholder icon style when no logo. | branding |
| Company/CompanyProfile/companyProfileComponent.tsx | KYC and KHUR status badges (mockup-badged), admin position, placeholder logo. | 10, 17, 18 |
| Dashboard/DashboardViewComponent.tsx | Fetches pending sign-off gates (authority users) and pending organisations (DNA) into pending actions. | 5, demo |
| Dashboard/pendingActionsComponent.tsx | Renders pending sign-off and pending-organisation items alongside project tasks. | 5 |
| Footer/layout.footer.scss | Footer logo/title layout fix (logo no longer overlaps title). | branding, fix |
| Footer/layout.footer.tsx | Footer shows country name + "National Carbon Registry". | branding |
| Header/layout.header.scss | Styles for user chip and logo placeholder. | demo |
| Header/layout.header.tsx | Shows acting role/name/org; optional display-only org override behind VITE_APP_ENABLE_DEMO_OVERRIDES. | demo |
| Homepage/DemoSite.tsx | Removed UNDP contact text, GitHub link and demo video embed. | branding |
| Homepage/DigitalPublic.tsx | Body now plain Mongolia text; DPG/GitHub links removed. | branding |
| IconComponents/ProfileIcon/profile.icon.tsx | Falls back to initial letter when image fails to load. | fix |
| Internationalization/i18n.ts | Offers English and Mongolian only; English on first visit; adds the `registry` namespace; React already escapes output, so i18next doesn't. | 11 |
| LanguageSelection/languageSelection.tsx | Uses the shared list of offered languages (English, Монгол). | 11 |
| Layout/layout.tsx | Adds FeasibilityBanner to signed-in layout. | demo |
| Maps/GetLocationMapComponent.tsx | Default map centre Sri Lanka → Mongolia. | localisation |
| Maps/GetMultipleLocationsMapComponent.tsx | Default map centre Sri Lanka → Mongolia. | localisation |
| MonitoringReport/AppendixStep.tsx | "Sourced from MRV framework" checkbox and MRV gateway verified/unverified badge. | 9 |
| MonitoringReport/BasicInformation.tsx | Phone default country LK → MN. | localisation |
| MonitoringReport/ProjectActivityStep.tsx | Removed Sri Lanka "Community" location field. | localisation |
| MonitoringReport/StepProps.tsx | Adds mrvGatewayVerification prop type. | 9 |
| MonitoringReport/StepperComponent.tsx | Loads MRV verification result; per-section try/catch so one bad section doesn't blank report. | 9, fix |
| PDD/Appendix.tsx | "Certify" → "Validate"/"approve" messages; MN phone default. | terminology, localisation |
| PDD/DescriptionOfProjectActivity.tsx | Removed Sri Lanka "Community" location field. | localisation |
| PDD/StepperComponent.tsx | Per-section try/catch when mapping saved data. | fix |
| ProjectDetailsView/ProjectDetailsViewComponent.tsx | Map centres on project coordinates (Mongolia fallback); full-width lifecycle row; "verified" wording; null-safe labels. | 2, localisation, fix |
| ProjectDetailsView/programmeHistory/programmeHistoryStepComponent.tsx | Optional display-only audit-trail actor override behind VITE_APP_ENABLE_DEMO_OVERRIDES, tagged when active. | demo |
| ProjectDetailsView/programmeStatusTimeline/programmeStatusTimelineComponent.scss | Styles for post-authorisation step and per-cycle accordion. | 2 |
| ProjectDetailsView/programmeStatusTimeline/programmeStatusTimelineComponent.tsx | Post-authorisation lifecycle step, per-cycle accordion with vintage/disposition tags (mockup-badged). | 2, 3 |
| ProjectDetailsView/projectForms/VerificationPhaseForms.tsx | Step icons/state moved into shared activityCycleSteps util. | 2 |
| ProjectDetailsView/verificationPhaseStatus/verificationPhaseStatus.scss | Restyled as horizontal lifecycle stepper. | 2 |
| ProjectDetailsView/verificationPhaseStatus/verificationPhaseStatus.tsx | Rewritten: shows 14-status project lifecycle instead of latest monitoring/verification state. | 2 |
| Reporting/ReportingComponent.tsx | AEF host country from VITE_APP_COUNTRY_NAME instead of hardcoded "Sri Lanka". | localisation |
| Sider/layout.sider.tsx | New menu items (sign-offs, CA, authorisation chain, credit sub-pages); menu order changed. | 1, 5, 19, demo |
| User/AddNewUser/addNewUserComponent.tsx | "Designation" select (Primary/Secondary authority etc., mockup-badged); MN phone default. | 5, localisation |
| User/UserProfile/userProfileComponent.scss | Placeholder icon style when no logo. | branding |
| User/UserProfile/userProfileComponent.tsx | Placeholder icon when organisation has no logo. | branding |
| ValidationReport/BasicInformation.tsx | Removed Sri Lanka "Community" location field. | localisation |
| ValidationReport/MeansOfValidation.tsx | "Clarification others" and some numeric fields made optional. | fix |
| ValidationReport/StepperComponent.tsx | Per-section try/catch when mapping saved data. | fix |
| ValidationReport/viewDataMap.ts | Null-safe array handling (crash fix). | fix |
| VerificationReport/AppendixStep.tsx | DualSignoffPanel gates DNA approval that issues credits. | 5 |
| VerificationReport/BasicInformationStep.tsx | Phone default country LK → MN. | localisation |
| VerificationReport/StepperComponent.tsx | Per-section try/catch when mapping saved data. | fix |

### web/src/Pages

| File | Change | Feature # |
|---|---|---|
| Company/registerNewCompany.tsx | Title "National Carbon Registry". | branding |
| CreditPages/Components/creditActionModal.tsx | DualSignoffPanel gates credit transfers (not retirement). | 5, 6 |
| CreditPages/Components/creditBalanceTable.tsx | "International Transfer" row action and request modal submission. | 4, 6 |
| Homepage/homepage.tsx | Mongolia hero; map animation, partners, developer-resources removed; public projects and reserve sections added. | branding, 13, 19 |
| Login/login.scss | Background image Sigiriya → Mongolian night sky. | branding |
| Login/login.tsx | FeasibilityBanner; stores designation from login response. | 5, demo |

### Other removed files

| File | Why |
|---|---|
| `deployment/aws-formation.yml`, `deployment/aws-formation-all-systems.yml` | AWS CloudFormation templates for UNDP's own infrastructure |
| `docker-compose-image.yml` | Compose file that pulls UNDP's published images instead of building this code |
| `repolinter.json` | Configuration for the removed repository hygiene check |
| `yarn.lock` (repository root) | Empty file; each package has its own lockfile |
| `web/tsconfig.tsbuildinfo` | TypeScript build cache, now ignored |
| `.CONTRIBUTING.md.swp` | Editor swap file committed by mistake upstream |

## Relationship to upstream v2.1

UNDP released `v2.1.0-beta.1` on 21 September 2026, after this fork's
baseline. It adds Article 6.2 functionality of its own, several parts of
which overlap with what ORDA built for the demo:

| Upstream v2.1 adds | Overlapping ORDA component |
|---|---|
| Corresponding Adjustments (`corresponding-adjustment/`, `Pages/CorrespondingAdjustment/caManagement.tsx` and others), NDC targets, cooperative approaches, initial reports | CA register and NDC headroom (feature 1); NDC tracking feed (7) |
| ITMO authorisation and ITMO serial numbers, ITMO account types | International transfer flow (4, 6); national accounts (19) |
| A full CAD Trust v2 sync (`libs/cadtrust/`, `cadtrust-sync/`) | CAD Trust sync against a simulated responder (15) |
| AEF v2 reporting (`libs/aef-v2/`) | ORDA's additions to the v2.0 AEF report |
| TypeORM migrations (`src/migrations/`) for schema changes | ORDA's entities rely on `DB_SYNCHRONIZE` to create their tables |

Upstream v2.1 does not cover these ORDA components: dual sign-off (5),
the NDC headroom ring-fence check (part of 1), reserve, adaptation and
government withholding (13, 19), the 14-status project lifecycle (2),
KHUR (18), KYC screening (10), MRV signature verification (9), the
JCM/JCMA connector (14), and the §8.6 registration and consent changes
(16, 17).

**Recommendation for further development.** Rebase onto upstream v2.1
rather than continuing from this fork's baseline. Adopt upstream's
Corresponding Adjustment, ITMO and CAD Trust modules in place of ORDA's
demo versions, then port the Mongolia-specific components listed in the
previous paragraph on top, adding TypeORM migrations for their tables.
66 files were changed by both ORDA and upstream since the
baseline; those are where the rebase will need manual merging.

## Appendix: every file ORDA added

Except the 183 reference documents in `context/`.

```
.gitleaksignore
NOTICE
backend/services/libs/shared/src/approval-gate/approval-gate.module.ts
backend/services/libs/shared/src/approval-gate/approval-gate.service.ts
backend/services/libs/shared/src/ca/ca.module.ts
backend/services/libs/shared/src/ca/ca.service.ts
backend/services/libs/shared/src/cadt/cadtrust-sync.service.ts
backend/services/libs/shared/src/dto/approval.gate.signoff.dto.ts
backend/services/libs/shared/src/dto/ca.headroom.update.dto.ts
backend/services/libs/shared/src/dto/credit.international.transfer.action.dto.ts
backend/services/libs/shared/src/dto/credit.international.transfer.request.dto.ts
backend/services/libs/shared/src/entities/approval.gate.entity.ts
backend/services/libs/shared/src/entities/ca-register.entity.ts
backend/services/libs/shared/src/entities/jcm-sync.entity.ts
backend/services/libs/shared/src/entities/ndc-headroom-register.entity.ts
backend/services/libs/shared/src/entities/registry.account.config.entity.ts
backend/services/libs/shared/src/enum/credit.lifecycle.status.enum.ts
backend/services/libs/shared/src/enum/credit.serial.use.code.enum.ts
backend/services/libs/shared/src/enum/designation.enum.ts
backend/services/libs/shared/src/enum/project-lifecycle-status.enum.ts
backend/services/libs/shared/src/i18n/en/registry.json
backend/services/libs/shared/src/i18n/mn/aef.json
backend/services/libs/shared/src/i18n/mn/common.json
backend/services/libs/shared/src/i18n/mn/company.json
backend/services/libs/shared/src/i18n/mn/companyExport.json
backend/services/libs/shared/src/i18n/mn/creditBlocks.json
backend/services/libs/shared/src/i18n/mn/creditCertification.json
backend/services/libs/shared/src/i18n/mn/creditRetirement.json
backend/services/libs/shared/src/i18n/mn/creditRetirementSl.json
backend/services/libs/shared/src/i18n/mn/creditTransaction.json
backend/services/libs/shared/src/i18n/mn/creditTransfers.json
backend/services/libs/shared/src/i18n/mn/ghgInventory.json
backend/services/libs/shared/src/i18n/mn/investmentExport.json
backend/services/libs/shared/src/i18n/mn/ndcActionExport.json
backend/services/libs/shared/src/i18n/mn/programme.json
backend/services/libs/shared/src/i18n/mn/programmeExport.json
backend/services/libs/shared/src/i18n/mn/programmeSl.json
backend/services/libs/shared/src/i18n/mn/project.json
backend/services/libs/shared/src/i18n/mn/registry.json
backend/services/libs/shared/src/i18n/mn/serialNumber.json
backend/services/libs/shared/src/i18n/mn/transferExport.json
backend/services/libs/shared/src/i18n/mn/user.json
backend/services/libs/shared/src/i18n/mn/userExport.json
backend/services/libs/shared/src/i18n/mn/verification.json
backend/services/libs/shared/src/jcm/jcm-api.service.ts
backend/services/libs/shared/src/jcm/jcm.module.ts
backend/services/libs/shared/src/khur/khur-exchange.service.ts
backend/services/libs/shared/src/kyc/kyc-screening.service.ts
backend/services/libs/shared/src/mrv/mrv-gateway.service.ts
backend/services/libs/shared/src/project-management/project-lifecycle-status.util.ts
backend/services/libs/shared/src/util/registry-message.ts
backend/services/libs/shared/src/view-entities/credit.block.international.transfers.view.entity.ts
backend/services/libs/shared/src/view-entities/credit.block.status.view.entity.ts
backend/services/libs/shared/src/view-entities/credit.transactions.list.view.entity.ts
backend/services/libs/shared/src/view-entities/national.account.balances.view.entity.ts
backend/services/src/fake-external-systems/cadtrust.controller.ts
backend/services/src/fake-external-systems/dan.controller.ts
backend/services/src/fake-external-systems/fake-external.module.ts
backend/services/src/fake-external-systems/jcm.controller.ts
backend/services/src/fake-external-systems/khur.controller.ts
backend/services/src/fake-external-systems/kyc.controller.ts
backend/services/src/fake-external-systems/mrv.controller.ts
backend/services/src/fake-external-systems/ndc-ghg.controller.ts
backend/services/src/national-api/approval-gate.controller.ts
backend/services/src/national-api/ca.controller.ts
docs/CUSTOM_FEATURES.md
docs/Carbon Registry Architecture (with external systems).drawio
docs/DEMO_GUIDE.md
docs/DEVELOPMENT_LOG.md
docs/HANDOVER.md
docs/ORDA_MODIFICATIONS.md
docs/README_feasibility.md
docs/STAKEHOLDER_DEMO_GUIDE.md
docs/i18n/glossary-mn.md
scripts/backdate-jcm-dates.py
scripts/deploy-and-seed.sh
scripts/deploy.sh
scripts/make-deploy-bundle.sh
scripts/seed-all.sh
scripts/seed-demo-data-jcm.sh
scripts/seed-demo-data.sh
scripts/seed-phase-a-jcm.sh
web/public/locales/i18n/PDD/mn.json
web/public/locales/i18n/addCompany/mn.json
web/public/locales/i18n/addProgramme/mn.json
web/public/locales/i18n/addUser/mn.json
web/public/locales/i18n/coBenifits/mn.json
web/public/locales/i18n/common/mn.json
web/public/locales/i18n/company/mn.json
web/public/locales/i18n/companyDetails/mn.json
web/public/locales/i18n/companyProfile/mn.json
web/public/locales/i18n/companyRoles/mn.json
web/public/locales/i18n/costQuotation/mn.json
web/public/locales/i18n/creditPages/mn.json
web/public/locales/i18n/creditTransfer/mn.json
web/public/locales/i18n/dashboard/mn.json
web/public/locales/i18n/economic/mn.json
web/public/locales/i18n/environment/mn.json
web/public/locales/i18n/forgotPassword/mn.json
web/public/locales/i18n/genderParity/mn.json
web/public/locales/i18n/ghgInventory/mn.json
web/public/locales/i18n/homepage/mn.json
web/public/locales/i18n/login/mn.json
web/public/locales/i18n/monitoringReport/mn.json
web/public/locales/i18n/mrvdashboard/mn.json
web/public/locales/i18n/nationalAccounting/mn.json
web/public/locales/i18n/nav/mn.json
web/public/locales/i18n/ndc/mn.json
web/public/locales/i18n/ndcAction/mn.json
web/public/locales/i18n/passwordReset/mn.json
web/public/locales/i18n/programme/mn.json
web/public/locales/i18n/projectDetailsView/mn.json
web/public/locales/i18n/projectList/mn.json
web/public/locales/i18n/projectProposal/mn.json
web/public/locales/i18n/registry/en.json
web/public/locales/i18n/registry/mn.json
web/public/locales/i18n/reporting/mn.json
web/public/locales/i18n/resetPassword/mn.json
web/public/locales/i18n/safeguards/mn.json
web/public/locales/i18n/settings/mn.json
web/public/locales/i18n/siteVisitCheckList/mn.json
web/public/locales/i18n/slcfProgrammeTimeline/mn.json
web/public/locales/i18n/slcfRoadmapTimeline/mn.json
web/public/locales/i18n/social/mn.json
web/public/locales/i18n/socialEnvironmentalRisk/mn.json
web/public/locales/i18n/unfcccSdTool/mn.json
web/public/locales/i18n/user/mn.json
web/public/locales/i18n/userProfile/mn.json
web/public/locales/i18n/validationAgreement/mn.json
web/public/locales/i18n/validationReport/mn.json
web/public/locales/i18n/verificationReport/mn.json
web/public/locales/i18n/view/mn.json
web/scripts/check-i18n.mjs
web/src/Assets/Images/mongolia_night_sky.jpg
web/src/Assets/Images/mongolia_night_sky.webp
web/src/Components/DemoOverride/demoOverride.tsx
web/src/Components/DualSignoffPanel/dualSignoffPanel.scss
web/src/Components/DualSignoffPanel/dualSignoffPanel.tsx
web/src/Components/FeasibilityBanner/feasibilityBanner.scss
web/src/Components/FeasibilityBanner/feasibilityBanner.tsx
web/src/Components/Homepage/PublicProjects.scss
web/src/Components/Homepage/PublicProjects.tsx
web/src/Components/Homepage/PublicReserveAccount.scss
web/src/Components/Homepage/PublicReserveAccount.tsx
web/src/Components/IconComponents/KhurStatusBadge/khurStatusBadge.tsx
web/src/Components/IconComponents/KycStatusBadge/kycStatusBadge.tsx
web/src/Components/MockupBadge/mockupBadge.scss
web/src/Components/MockupBadge/mockupBadge.tsx
web/src/Components/ProjectDetailsView/activityCycleSteps.util.tsx
web/src/Components/ProjectDetailsView/postAuthorisationStatus.util.tsx
web/src/Definitions/Constants/languages.ts
web/src/Definitions/Enums/creditingPathway.enum.ts
web/src/Pages/Authorisation/authorisationChainPage.tsx
web/src/Pages/CorrespondingAdjustment/caRegisterPage.scss
web/src/Pages/CorrespondingAdjustment/caRegisterPage.tsx
web/src/Pages/CreditPages/Components/creditBlockStatusTable.tsx
web/src/Pages/CreditPages/Components/creditInternationalTransfersTable.tsx
web/src/Pages/CreditPages/Components/creditTransactionsTable.tsx
web/src/Pages/CreditPages/Components/internationalTransferActionModal.tsx
web/src/Pages/CreditPages/Components/internationalTransferRequestModal.tsx
web/src/Pages/CreditPages/Components/jcmSyncTag.tsx
web/src/Pages/CreditPages/Components/nationalAccountsTable.tsx
web/src/Pages/CreditPages/Interfaces/creditBlockStatus.interface.ts
web/src/Pages/CreditPages/Interfaces/creditTransaction.interface.ts
web/src/Pages/CreditPages/Interfaces/internationalTransfer.interface.ts
web/src/Pages/CreditPages/Interfaces/nationalAccount.interface.ts
web/src/Pages/CreditPages/creditBlockStatusPage.tsx
web/src/Pages/CreditPages/creditInternationalTransfersPage.tsx
web/src/Pages/CreditPages/creditTransactionsPage.tsx
web/src/Pages/CreditPages/nationalAccountsPage.tsx
web/src/Pages/PendingSignoffsPage/pendingSignoffsPage.scss
web/src/Pages/PendingSignoffsPage/pendingSignoffsPage.tsx
```

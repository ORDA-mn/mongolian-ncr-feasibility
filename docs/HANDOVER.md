# Handover Note

This repository is the code deliverable of a **feasibility study** for
Mongolia's National Carbon Registry (NCR), prepared by ORDA for UNDP
Mongolia and the Ministry of Environment and Climate Change (MECC). It is a
working demo, not a production system.

## What's in this repository

- **A fork of UNDP's National Carbon Registry (DPG v2.0).** The upstream
  platform is used as-is wherever it already met the requirement; custom
  work was added on top, additively (new tables, columns, enums, modules,
  pages) rather than by rewriting upstream code.
- **Documentation:** the root `README.md` lists every document. UNDP has
  since released v2.1, which overlaps several custom features;
  `docs/ORDA_MODIFICATIONS.md`, "Relationship to upstream v2.1", recommends
  how to continue from it. Custom features cite the Phase 2 Technical
  Report (June 2026; delivered separately, not in this repository).
- **Deployment:** `docs/README_feasibility.md` covers running the stack,
  deploying to a server, and an offline install for a server without
  internet access (`scripts/make-deploy-bundle.sh`).
- **`context/`** — reference material used to build the demo:
  - `jcm-mongolia-projects/` — cached public filings for the seven JCM
    Mongolia projects (PDDs, monitoring plans, monitoring/verification
    reports, text extractions), per-project summaries, and fact-checks of
    the seed data against those filings. See its `README.md`.
  - `Climate Law last.pdf` — Mongolia's Law on Climate Change.
  - `БҮЛЭГ 8. ҮНДЭСНИЙ НҮҮРСТӨРӨГЧИЙН БҮРТГЭЛ (1).docx.md` — Chapter 8
    (National Carbon Registry) of the draft NCR regulation. **DRAFT — the
    client's text, not for redistribution.**
  - `Technical Requirement EN (1).docx.md`, `Data Requirement EN_MN
    (1).docx.md` — earlier requirement memos (integration requirements for
    KHUR/DAN, data requirements).

## Simulated vs real

Everything runs locally in Docker; no real external system is called.

- **`fake-external` service** (`backend/services/src/fake-external-systems/`,
  port 3200, bound to `127.0.0.1`) stands in for every external system:
  - CAD Trust (Climate Action Data Trust) registry sync
  - JCM / JCMA bilateral transfer sync (Japan)
  - NDC tracking / GHG inventory sync
  - KYC sanctions screening
  - MRV cryptographic signing gateway
  - KHUR (state data exchange) legal-entity and director lookups — called
    from company self-registration, advisory only
  - DAN (national identity / SSO) — callable stand-in only, not wired
    into any login or registration flow

  Most (CAD Trust, JCM, MRV, KHUR, DAN) have an `_admin/toggle-failure`
  endpoint to demo failure handling.
  Replacing one with a real integration means pointing its client at the
  real endpoint (e.g. `CADTRUST_ENDPOINT`, `MRV_ENDPOINT`) with real
  credentials, and in most cases adapting the request/response shapes.
- **"Custom Build" badges** (`MockupBadge`) mark every custom surface in
  the UI. They are controlled by the web build arg
  `VITE_APP_ENABLE_MOCKUP_BADGES` (default `true`).
- **"Feasibility Prototype" banner** (`FeasibilityBanner`) is shown on the
  login page, home page and app layout. It is not flag-controlled (a
  viewer can dismiss it per session). Don't remove or hide one of these
  on its own: if the badges are switched off, keep the banner, and vice
  versa. Together they are the only on-screen signal that the system is a
  prototype with simulated parts.
- **Demo display overrides** (`web/src/Components/DemoOverride/`) let a
  browser-side value rewrite what a few screens show (the header's acting
  body, audit-trail entries, the authorisation chain's starting stage).
  They are off unless the web build sets
  `VITE_APP_ENABLE_DEMO_OVERRIDES="true"`, and when on, every overridden
  value carries a "Display override active" tag. Leave this off outside a
  demo.
- **Seed data** is illustrative except where it reproduces public JCM
  filings (see "Demo credentials and data" below).

## Values the client must supply before real use

These print on generated letters and documents, or configure the system.
All are in `docker-compose.yml` unless noted. The `.env` mechanics are in
`docs/README_feasibility.md`, "Running the stack".

| Key | Current value | Notes |
| --- | --- | --- |
| `DB_PASSWORD` (`.env`) | — | Required; compose will not start without it. |
| `USER_JWT_SECRET`, `REFRESH_TOKEN_JWT_SECRET`, `ADMIN_JWT_SECRET` (`.env`) | — | Required; backend throws at startup without them. |
| `MAPBOX_ACCESS_TOKEN` (`.env`) | — | Map picker on the INF form. |
| `countryClimateFundName` | `[Mongolia Climate Fund - TBD]` | No national climate-fund body identified yet; confirm whether this role applies. |
| `climateFundName`, `exComName`, `cfAdminEmail`, `exComAdminEmail` | `[… - TBD]` names, `*@localhost.test` emails | Currently unused: the setup code that would create the Climate Fund and Executive Committee organisations is commented out (`backend/services/libs/shared/src/setup/handler.ts`). Set them only if that code is re-enabled. |
| `CONTACT_EMAIL` | `registry-contact@example.mn` | Printed on the letter of intent response. |
| `MINISTER_NAME_AND_DESIGNATION` | the office: "State Secretary, Ministry of Environment and Climate Change" | Signs every generated letter. Confirm the signatory. |
| `MINISTRY_NAME` | `Ministry of Environment and Climate Change` | Named on generated letters. |
| `CREDIT_IDENTIFIER` | `MNCR` | Serial-number component; confirm against the regulation. |
| `FIRST_TRANSFERRING_PARTY_ID` | `01` | Serial-number component. |
| `SOURCE_EMAIL` | not set (defaults to empty) | Not in compose; add to the `national` service. Sender address; needed once email is enabled (`IS_EMAIL_DISABLED` is `true`). |
| `SMTP_ENDPOINT`, `SMTP_USERNAME`, `SMTP_PASSWORD` | upstream AWS SES endpoint, empty credentials | Replace with the registry's own mail service. |
| `CADTRUST_ENDPOINT`, `MRV_ENDPOINT` | empty | Real endpoints when integrations go live. `CADTRUST_ENDPOINT` is not in compose; add it to the `national` service. |
| `rootEmail` | `root@localhost.test` | Real administrator address. |
| `logoBase64` | empty | Optional organisation logo for the root (NAMEM) company. |
| `HOST`, `BACKEND_HOST`, `VITE_APP_BACKEND`, `VITE_APP_STAT_URL` | `localhost` URLs | Real domain once assigned. |

**Upstream defaults to review** in
`backend/services/libs/core/src/app-config/configuration.ts`: these fall
back to UNDP's own infrastructure when the variable is unset — SMTP
endpoint (`SMTP_ENDPOINT`), async SQS queue (`ASYNC_QUEUE_NAME`), ITMO
platform endpoint (`ITMO_ENDPOINT`), registry sync endpoint
(`SYNC_ENDPOINT`), `HOST` (`https://test.carbreg.org`), and the hardcoded
`liveChat` link. Set or remove each before real use.

Also placeholder in the web app: `og:url` (`https://ncr.example.mn/`) and
the social-share image in `web/index.html`; the Privacy Policy and Terms of
Use pages are upstream **sample** legal text naming "CountryX" and need
real, legally reviewed replacements rather than a find-and-replace.

## Demo credentials and data

- The seed scripts (`scripts/seed-all.sh` and the three scripts it runs)
  set every seeded user's password, root included, to a shared demo
  password (`DEMO_PASSWORD`, default `Demo1234!`).
- Passwords are stored unencoded: `ENCODE_PASSWORD` is unset in
  `docker-compose.yml`, and the seed scripts write passwords directly into
  Postgres. The Postgres user is `root`.
- Seeded people and most organisations are illustrative personas, not
  real officials. The JCM projects reproduce public filings from
  jcm.go.jp; `context/jcm-mongolia-projects/*/fact-check.md` records
  where seeded values were checked against those filings and which
  discrepancies remain.
- Known differences between the seeded JCM projects and the filings:
  - Every seeded project shows as **Authorised**. The platform accepts
    monitoring and verification reports only after that step, so a
    project with credits has to pass it. The JCM filings record no
    Article 6 authorisation.
  - MN004's validator is seeded as Lloyd's Register Quality Assurance;
    the filings name Japan Management Association.
  - Each project has one verifier for every monitoring period. In the
    filings the verifier changed for MN002, MN003 and MN004.
- Upstream's sample data also loads at startup from
  `backend/services/organisations.csv` and `users.csv`: organisations
  named "Org 2", "Org 3", "Org 4" and "Cert 2" (with upstream developer
  email addresses) appear in the recipient and verifier dropdowns.
- **Before any real use:** set `ENCODE_PASSWORD`, remove or replace all
  seeded users and organisations (including the upstream sample ones
  above, by emptying those two CSV files), and generate fresh database
  and JWT secrets.

## Secrets in git history (upstream)

The repository history is inherited from upstream UNDP and contains
credentials committed in 2023 and earlier:

- an AWS SES SMTP username/password pair (an old `docker-compose.yml`);
- an ITMO platform API key;
- Mapbox public tokens (old `web/.env-cmdrc`, `MapboxComponent.tsx`,
  `Dashboard/config.json`);
- AWS access key IDs (`AKIA…`) in old `backend/services/.env.dev`,
  `.env.prod` and `configuration.ts`.

The current tree still contains `backend/services/.env.dev` and
`backend/services/.env.prod`. They are upstream files loaded only on the
upstream serverless path (`app-config.module.ts`, selected by `NODE_ENV`);
the Docker stack runs with `NODE_ENV=production` and does not read them.
They point at UNDP infrastructure. Their `SMTP_USERNAME` held an AWS
access key ID; it has been blanked in the tree but remains in history.
`backend/services/serverless.yml` (upstream's AWS Lambda
deployment) is likewise not used by this fork.

**Recommendation:** UNDP should confirm that all of these credentials have
been revoked. History was not rewritten, so as not to break the fork's
relationship with upstream. For the same reason the gitleaks CI check
(`.github/workflows/gitleaks.yml`) scans only new commits; it would
otherwise fail on the inherited history.

## Known limitations

**Scope and quality**

- The Mongolian interface is a machine translation offered for convenience.
  It has not been reviewed by a professional translator and may contain
  errors; English is the default and authoritative version. A few upstream
  messages are assembled in English word order and read awkwardly in
  Mongolian (`docs/i18n/glossary-mn.md`, Known limitations).
- The fork's new services have no automated tests, and upstream's backend
  specs largely fail in this setup. The web lint run reports pre-existing
  errors.
- All external integrations are simulated (see above).
- No TLS, reverse proxy or login rate-limiting beyond upstream's
  per-endpoint limits. The demo serves plain HTTP; acceptable for a
  controlled demo audience with throwaway credentials, not for real user
  data.
- First boot needs `DB_SYNCHRONIZE=true`; there are no migrations. On a
  first boot the replicator starts before the schema exists and exits;
  `docker-compose.yml` restarts it on failure until the tables are there.
  The seed scripts also restart it once, for a related case where its
  loop stops while the container stays up.

**Data model and logic**

- *Project lifecycle status goes stale after first issuance.*
  `deriveProjectLifecycleStatus`
  (`backend/services/libs/shared/src/project-management/project-lifecycle-status.util.ts`)
  switches to a credit-disposition branch once `creditIssued > 0` and
  stops looking at later monitoring cycles. The project timeline UI works
  around this by reading `activities[]` directly; other consumers of
  `projectLifecycleStatus` should be checked.
- *Project lifecycle status steps backwards during validation.* The same
  function maps a DNA-approved PDD to `VALIDATION_COMPLETED`, then a
  submitted validation report to `UNDER_VALIDATION`, so the lifecycle bar
  moves back a step between PDD approval and authorisation.
- *Dual sign-off on verification-report approval is checked only in the
  web UI,* so a direct API call bypasses it. Domestic and international
  transfers are checked server-side: a domestic transfer must match a
  signed request's recipient and amount, and each request covers one
  transfer.
- *A signed domestic transfer doesn't run by itself.* After both
  signatures the developer reopens the form and clicks Transfer, and the
  credits aren't held while a request waits, so the block can run short
  in the meantime (the transfer then fails with a balance error). A
  production version would record the transfer as pending in the ledger,
  reserve the credits, and execute it on the second signature.
- *The Letter of Authorisation isn't linked in the UI.* It is generated
  on authorisation and stored in `letterOfAuthorizationUrl`, as upstream
  does, but the project page lists only the No Objection Letter.
- *Four of the 14 Art. 8.7.2 statuses have no backing data:*
  `AUTHORIZATION_REQUESTED`, `REGISTERED`, `SUSPENDED`,
  `CANCELLED_OR_INVALIDATED`. They exist in the enum but are never
  derived. Each needs new fields (and, for suspension/cancellation, an
  authority-triggered action); they should not be inferred from unrelated
  fields.
- *Registry account routing (§8.5.2) is partial.* Only the Reserve,
  Adaptation and Government accounts receive credits (percentage
  withholding at issuance). Not yet built: Cancellation vs. Closure vs.
  OMGE-cancellation as distinct retirement destinations (§8.13); OMGE
  percentage deduction on the live retirement path (it exists only in the
  dead `Programme` code); Pending-account staging of newly issued credits;
  Suspense-account freezing for disputes (no dispute entity exists, §8.23);
  non-transferability of NDC-earmarked Government credits (§8.15); public
  disclosure of accounts beyond Reserve (§8.20).
- *DNA dashboard summary panels* (status summary, status breakdown,
  by-sector and by-sectoral-scope charts) derive current project status
  from the latest `audit_entity` row rather than
  `ProjectEntity.projectProposalStage`. The two can drift, and rows sharing
  a millisecond timestamp can double-count a project. The pending-actions
  panel and credit summaries are not affected.
- *DAN SSO is not implemented.* The intended design is a standard OIDC
  authorisation-code flow ("Sign in with DAN" on login and registration).
  It needs DAN's discovery endpoint, issuer and staging client
  credentials, plus a joint test against the KHUR sandbox.

**Leftovers from upstream and earlier country deployments**

- Legacy code: the `Programme` entity/controller and
  `CadtApiService`/`CadtModule` are not used by the live project and
  credit flows. One `Programme` path, `addNDCAction`, is still reachable
  from the NDC actions page. The live project system is
  `documentManagement` → `ProjectEntity`/`ActivityEntity`/`CreditBlocksEntity`.
- `SLCF` ("Sri Lanka Climate Fund") naming for the Climate Fund role runs
  through many backend and frontend identifiers.
- `GovDepartment` enum (`backend/services/libs/shared/src/enum/govDep.enum.ts`)
  is a fixed list of Nigerian agencies; `Department` is left empty.
- The PDD, Monitoring Report and Validation Report location blocks carry
  Sri Lankan `dsDivision`/`community` fields. `community` was removed
  from all three forms, but the stored data shapes still carry both
  fields; decide whether to repurpose `community` as a Mongolian *bag*
  field or delete both throughout.
- The "Request Credits" button on Project Details opens the Monitoring
  Report form; the label is inherited upstream copy and may warrant
  renaming.
- The web UI uses precompiled `antd.css`; switching to `antd.less` would
  activate the existing `less.modifyVars` theme block in
  `web/vite.config.ts` and allow cleanup of many `!important` overrides in
  `app.scss`.

**Possible upstream contributions**

Several local-development fixes in this fork are generic (compose YAML
quoting and paths, stale `REACT_APP_*` build args, a missing module import
that crash-looped the `stats` service, logging of emails when email is
disabled). They could be offered back to the UNDP repository as small,
separate pull requests; check each against upstream v2.1 first, since some
may already be fixed there.

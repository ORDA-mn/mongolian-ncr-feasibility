# Feasibility Demo — Working Notes

This is our own running notes file for the Mongolia NCR feasibility demo
work — operational info (credentials, commands) that doesn't belong in
the upstream `README.md`. See also:

- **`PLAN.md`** — the phased build plan (Phase 0 seed data and Phase 1
  RBAC/dual-sig and Phase 2 CA module are done; Phase 3 is the lifecycle-
  expansion mockup; Phase 4 is the fake external-system responders). Read
  the Phase 0
  correction note before touching anything project/credit-related: the
  real system is `documentManagement` (INF → PDD → Validation →
  Authorisation → Monitoring → Verification → credit issuance), not the
  `programme.controller.ts` system, which is confirmed dead code left
  over from a "Programmes renamed to Project" rename.
- **`TODO.md`** — tracked lists: contributing the Docker/local-dev fixes
  back to upstream, remaining Mongolia-rebrand placeholders (Climate Fund
  body, Executive Committee, minister name, contact email, social share
  assets), and a flagged cleanup candidate (the dead `Programme` system).
- **`DEMO_GUIDE.md`** — click-through steps for demoing the Phase 1
  (RBAC/dual-sig) and Phase 2 (Corresponding Adjustment) mockups.
- **`context/Mongolia_NCR_Phase2_Technical_Report_0618.docx.md`** — the
  source feasibility report this whole demo is based on.

Branch: `feat/feasibility-demo`, one commit (or a few) per phase — see
PLAN.md for why we're not splitting phases into separate branches.

## Running the stack

Requires a root `.env` file (gitignored, not committed) with a Mapbox
token, used to render the Project Location map picker on the INF form:

```
MAPBOX_ACCESS_TOKEN=<your mapbox.com public token, starts with pk.>
```

Without it, `docker-compose.yml` still builds and runs fine, but
`VITE_APP_MAPBOXGL_ACCESS_TOKEN` resolves empty and the map picker
silently renders as a blank box instead of an error.

Also required as of the item-5 security fixes (see
`docs/COP_UPDATES_RESPONSE.md`): `USER_JWT_SECRET`,
`REFRESH_TOKEN_JWT_SECRET`, `ADMIN_JWT_SECRET`. `configuration.ts` used to
silently fall back to hardcoded literal secrets (`"1324"` etc.) if these
were unset — anyone could forge valid auth tokens — so it now throws at
startup instead. All four backend containers (`national`, `stats`,
`replicator`, `fake-external`) load the same shared config module, so all
four need these set or none of them will boot. Generate with
`python3 -c "import secrets; print(secrets.token_hex(32))"` (run three
times) and rotate before any real deployment.

`BACKEND_HOST` (also in `.env`, optional) defaults to
`http://localhost:3000` if unset. It's baked into every uploaded file's
URL at upload time (org logos, etc. — see `LocalFileHandlerService`), so
only override it with this machine's current LAN IP
(`http://192.168.1.x:3000`) if a second device needs to load those files
on demo day. Don't leave an override set long-term — it goes stale the
moment this machine's IP changes (network switch, DHCP renewal,
sleep/wake), and every file uploaded while it's stale breaks silently
(broken image icon, no error) until it's corrected and re-uploaded.

```bash
docker compose up -d --build
```

All 5 containers (`db`, `national`, `stats`, `replicator`, `web`) should
come up healthy. Web UI: http://localhost:3030. National API:
http://localhost:3000/national. Stats API: http://localhost:3100/stats.

OrbStack must be running for `docker` to be on PATH in a fresh shell
(`export PATH="$HOME/.orbstack/bin:$PATH"` if it isn't yet).

**Known flake**: occasionally after `docker compose up -d`, the
`replicator` container starts querying the ledger database
(`carbondevEvents`) before `national` has finished creating its tables,
hits repeated `relation "..." does not exist` errors, and its replication
loop dies (the container stays "Up" since `async-operations-handler`
shares the same container). This is a genuine pre-existing
startup-ordering bug, not something any script here causes — it can show
up on any restart, not just a reseed. Symptoms: the app looks like it's
missing data that should be there (e.g. Dashboard/Project Details not
reflecting recent writes), or `scripts/seed-demo-data.sh` fails partway
through with `"documentNotInICApprovedState"` or `"not in a suitable
stage to proceed"`, because reads that depend on replication never catch
up. Fix: `docker exec db psql -U root -d carbondevEvents -c '\dt'` to
check the ledger tables exist, then `docker compose restart replicator`
if anything looks stale or the seed script fails early.

## Faster frontend iteration: Vite on the host, everything else in Docker

The `web` container does a full production build (`yarn build` + nginx)
on every image rebuild — no hot reload, so any frontend change means a
full `docker compose build web` + restart. For active frontend work, skip
that container and run Vite directly on the host instead, pointed at the
already-running dockerized backend:

```bash
docker compose stop web   # free up port 3030 (optional — Vite can use a different port instead)
cd web
yarn install               # one-time
yarn dev
```

No code changes are required for this to work:

- **CORS**: `backend/services/src/server.ts` calls `nestApp.enableCors()`
  with no origin restriction, so it already accepts requests from Vite's
  dev server regardless of what port it's on.
- **Backend URLs**: `web/.env` already sets `VITE_APP_BACKEND=http://
  localhost:3000`, and `VITE_APP_STAT_URL` falls back to
  `http://localhost:3100` when unset (`web/src/App.tsx`) — both match the
  ports `docker-compose.yml` already publishes to the host for `national`
  and `stats`. `national`, `stats`, and `db` stay in Docker; only `web`
  moves to the host.

This gets you instant HMR on save instead of a multi-minute rebuild loop.
Only rebuild the `web` container when you specifically need to verify the
production nginx build itself:

```bash
docker compose build web && docker compose up -d --no-deps web
```

## Rebuilding a single container

All backend-side services (`national`, `stats`, `replicator`,
`fake-external`) build from the same `backend/services/Dockerfile` and
source tree — if you rebuild one after a code change, rebuild all of
them, or they'll drift onto different compiled schemas/entities and can
corrupt shared database objects (seen once: an out-of-date `replicator`
resynchronized `activity_view_entity` with an older column set right
after a fresh `national` build had created it correctly — no volume wipe
needed to fix it, just `docker compose build` + `up -d --no-deps` for all
four):

```bash
docker compose build national stats replicator fake-external
docker compose up -d --no-deps national stats replicator fake-external
```

## Resetting to a clean database

```bash
docker compose down -v && docker compose up -d
```

This wipes all seeded data (orgs, programmes, credits) and re-runs the
national-api setup handler, which recreates the root user with a new
random temporary password every time.

## Passwords are fixed, not scraped from logs

`/user/register` always generates a random server-side password (there's
no API to set one directly), and emails are disabled in this dev setup
(`IS_EMAIL_DISABLED=true`) so that random password would normally only be
recoverable from the national container's console log. Instead, each seed
script immediately overwrites every user's password (root included)
directly in Postgres — passwords are stored in plaintext in this dev
stack (`ENCODE_PASSWORD` unset) — with a fixed value, `DEMO_PASSWORD`
(default `Demo1234!`). This keeps credentials stable across
`docker compose down -v` reseeds, so they don't need to be re-extracted
or re-sent to stakeholders after every redeploy. Override the default via
`DEMO_PASSWORD='...' ./scripts/seed-demo-data.sh`.

## Seeding demo data

```bash
./scripts/seed-demo-data.sh
```

Populates: 2 Project Developer orgs, 1 Independent Certifier org, one
project carried through the full real approval chain via
`documentManagement` (INF → DNA approval → PDD → IC+DNA approval →
Validation report → DNA approval/authorisation → Monitoring report → IC
approval → Verification report → DNA approval/credit issuance), one
completed domestic transfer via `creditTransactionsManagement`, a Ministry
(AUTHORITY_SECONDARY) user added to root's DNA company via `user/add`,
and one cross-border ITMO transfer request
(`internationalTransferRequest`, 500 credits to Japan) with Tier 3 Primary
sign-off already applied — see `DEMO_GUIDE.md` for completing it live as
the Ministry user. Verified end-to-end across multiple fresh-reseed runs
to correctly populate Dashboard, Project Details, Credits, and AEF
Reports — see `scripts/seed-demo-data.sh` for the exact sequence and why
each step is there.

**Must be run against a freshly reseeded stack** — the script's
`documentManagement/verify` calls use hardcoded document ids (1-5) that
only line up on the first project/document sequence since the last wipe.

**Known flake**: see the replicator startup-ordering flake noted under
"Running the stack" above — it's the most common cause of the seed
script failing partway through with `"documentNotInICApprovedState"` or
`"not in a suitable stage to proceed"`.

## Seeding real JCM project data

```bash
./scripts/seed-demo-data-jcm.sh
```

**Run this after `seed-demo-data.sh`, against the same stack** — it's
additive, not a replacement. Seeds 6 real, publicly-published JCM
Mongolia projects (sourced from https://www.jcm.go.jp/jc/mn-projects/,
cached locally under `context/jcm-mongolia-projects/`) through the same
real `documentManagement` chain, each carried through its **full real,
multi-cycle issuance history** (not just one monitoring period —
post-authorisation projects can take repeat MONITORING→VERIFICATION
cycles, one per real JCM monitoring period on record) to
real-world-matching cumulative credit totals: MN005 (1 tCO2e, 1 cycle),
MN001 (307 tCO2e, 3 cycles), MN002 (637 tCO2e, 3 cycles), MN003 (104,069
tCO2e, 3 cycles), MN004 (106,622 tCO2e, 3 cycles), MN006 (121,177 tCO2e,
2 cycles). Unlike `seed-demo-data.sh`, it does not hardcode
`documentManagement/verify` refIds — each document's id is captured
dynamically from its own `add` response, so it's safe to run after other
seeding has already happened. MN007 (the newest JCM Mongolia project) is
deliberately **not** seeded here — it's the real-data worked example in
`STAKEHOLDER_DEMO_GUIDE_JCM.md` instead.

The script's last step automatically runs `scripts/backdate-jcm-dates.py`
— every `documentManagement/add` call always stamps `createdTime`/
`updatedTime` as "now" server-side (no override field exists in any
request DTO), so without this the Project Details page's Activity
Timeline and Verification Phase Forms would show the moment the seed
script happened to run, not realistic historical dates. That script does
a direct SQL pass (`document_entity`, `activity_entity`, `audit_entity`,
`project_entity`) using each project's real PDD/Validation/Monitoring/
Verification completion dates (same ones already in each document's
content fields) plus small, realistic offsets for platform-specific
steps that have no real JCM equivalent (e.g. INF submission, IC/DNA
approval turnaround) — see its docstring for exactly which dates are
real vs. estimated. It self-verifies row counts per project before
writing anything and is safe to re-run standalone
(`python3 scripts/backdate-jcm-dates.py`) any time after a fresh
`seed-demo-data-jcm.sh` run.

## Pre-seeding Phase A for the time-constrained demo

```bash
./scripts/seed-phase-a-jcm.sh
```

Seeds the two orgs `STAKEHOLDER_DEMO_GUIDE_JCM.md`'s Phase A/B walk
through live — Taishir Green Energy State-Owned JSC (MN007's real PD)
and Japan Quality Assurance Organization (MN007's real IC/TPE), both
already DNA-approved, plus their first Admin logins (A. Duger and
S. Hashizume respectively, sharing the fixed `DEMO_PASSWORD`). Use this
before the **~20 min** demo variant so you can skip the ~5-7 min live
`/registerCompany` click-through and jump straight into Phase B with an
Active PD org ready to submit the INF against and the IC already
selectable from its dropdown — still do Phase A step 6 (Users → Add
User) live on the PD org, since that's the short UI moment worth
keeping. Safe to run
any time after `provinces.csv` includes Zavkhan (see that file's git
history if the province dropdown seems short — Zavkhan and 11 other
aimags were missing until this was fixed).

## Current credentials

Every seeded user's password is fixed to `DEMO_PASSWORD` (default
`Demo1234!`, override at seed time — see "Passwords are fixed, not
scraped from logs" above). This is stable across reseeds, so the table
below stays accurate even after a `docker compose down -v`, as long as
`DEMO_PASSWORD` wasn't overridden to something else at seed time.

| Account | Email | Designation |
| --- | --- | --- |
| Root (DNA/NAMEM) | `root@localhost.test` | `AUTHORITY_PRIMARY` |
| Erdenet Solar LLC (PD) | `bat-erdene@erdenetsolar.mn` | — |
| Khangai Energy Partners LLC (PD) | `n.oyunaa@khangaienergy.mn` | — |
| Steppe Verification Services (IC) | `tuya@steppeverify.mn` | — |
| Ministry of Environment and Climate Change (Ministry) | `s.bold@mecc.gov.mn` | — |
| Ministry of Environment and Climate Change (Ministry) | `d.narantsetseg@mecc.gov.mn` | `AUTHORITY_SECONDARY` |

### Real JCM project orgs (from `seed-demo-data-jcm.sh`)

Each project now carries its real, publicly-filed multi-cycle issuance
history (not just a single monitoring period) — see the script's closing
summary log for per-project cycle counts and totals.

| Account | Email | Project(s) |
| --- | --- | --- |
| National Power Transmission Grid State-Owned Stock Company (PD) | `b.ganbold@nptg.mn` | MN005 |
| Lloyd's Register Quality Assurance Limited (IC) | `m.chiba@lrqa.com` | MN005, MN004 |
| ANU-SERVICE CO.,LTD. (PD) | `d.batbold@anu-service.mn` | MN001, MN002 |
| National Renewable Energy Center (IC) | `g.bold@nrec.mn` | MN001, MN002 |
| Bridge LLC (PD) | `t.erdene@bridge.mn` | MN003 |
| Japan Management Association (IC) | `k.tanaka@jma.or.jp` | MN003, MN006 |
| Solar Power International LLC (PD) | `n.bayarmaa@solarpower.mn` | MN004 |
| Tenuun Gerel Construction LLC (PD) | `o.munkhbat@tenuungerel.mn` | MN006 |

### Phase A pre-seeded orgs (from `seed-phase-a-jcm.sh`)

| Account | Email | Project(s) |
| --- | --- | --- |
| Taishir Green Energy State-Owned JSC (PD, companyId=18) | `a.duger@taishirenergy.mn` | MN007 |
| Japan Quality Assurance Organization (IC, companyId=19) | `s.hashizume@jqa.jp` | MN007 |

The seed script sets root's `AUTHORITY_PRIMARY` designation itself
(directly via `psql`, since there's still no API-level support for
assigning `designation` on registration — see `Designation` enum in
`user.entity.ts`). The Ministry secondary (Narantsetseg) user **is**
created by the seed script, added onto the **Ministry (MECC)** company —
not root's NAMEM company — via `user/add` called with the Ministry
admin's own token (`s.bold@mecc.gov.mn`) so the new user lands on that
company, with `designation: AUTHORITY_SECONDARY` (this endpoint does
support `designation` directly, unlike `user/register`).

Primary and Secondary are deliberately two **different** orgs, not two
admins of the same one: Climate Law Art. 11.1 defines NAMEM as the
registry *operator* (it runs day-to-day registry operations), while
Chapter 8 draft §8.3.4 reserves legal decisions on exactly this class of
high-risk action (credit issuance, transfer, cancellation, corresponding
adjustment) to "the эрх бүхий төрийн байгууллага" — the Ministry, per
Art. 8.3 — distinct from the operator. §8.19.3's "two-level authorized
confirmation" for those same actions reads as one level from each body,
which also gives the dual-control check real independence (two officers
under the same reporting line don't provide that):

```bash
curl -X POST http://localhost:3000/national/user/add \
  -H "Authorization: Bearer $MECC_TOKEN" -H "Content-Type: application/json" \
  -d '{"email":"d.narantsetseg@mecc.gov.mn","role":"Admin","name":"D. Narantsetseg","phoneNo":"+97611000010","designation":"AUTHORITY_SECONDARY"}'
```

Her password is fixed to `DEMO_PASSWORD` the same way as every other seeded
user's — the seed script does this automatically.

## Demoing Phase 1 / Phase 2 features

For click-through demo steps (dual sign-off, the Corresponding
Adjustment register, the NDC ring-fence block), see **`DEMO_GUIDE.md`**
— this file stays focused on environment/operational notes.

## Deploying to a DigitalOcean droplet

`dev` is the deploy branch (not `main`, which tracks `upstream/main`).
Same `docker-compose.yml` as local dev, just with the frontend build args
and `BACKEND_HOST` pointed at the droplet's public IP instead of
`localhost` — both are already parameterized via `.env`:

```
MAPBOX_ACCESS_TOKEN=<token>
BACKEND_HOST=http://<droplet-ip>:3000
VITE_APP_BACKEND=http://<droplet-ip>:3000
VITE_APP_STAT_URL=http://<droplet-ip>:3100
```

Set `BACKEND_HOST`/`VITE_APP_BACKEND` correctly *before* the first file
upload or frontend build — both get baked in (uploaded-file URLs and the
Vite build respectively) and are painful to change retroactively (see
"Running the stack" above for why).

1. Droplet: 8GB/4vCPU, DO's "Docker" Marketplace image (Ubuntu +
   Docker/Compose preinstalled).
2. DO Cloud Firewall: allow inbound `22` (SSH), `3030` (web), `3000`
   (national API — the browser hits this directly, no reverse proxy yet),
   `3100` (stats API). Do **not** open `5432` — `docker-compose.yml` maps
   Postgres to the host for local-dev convenience; on a droplet that's
   only safe because the firewall blocks it, not because of anything in
   the compose file itself.
3. Clone the repo, checkout `dev`, create `.env` as above.
4. `docker compose up -d --build`, then check for the replicator
   startup-ordering flake (see "Running the stack" above) before trusting
   the Dashboard.
5. Redeploy: `git pull origin dev && docker compose up -d --build` —
   rebuild all backend containers together (`national`, `stats`,
   `replicator`, `fake-external`), never just one, per the "Rebuilding a
   single container" note above.

**No TLS yet** — this serves plain HTTP off the droplet's IP. Note this
stack also stores passwords in plaintext (`ENCODE_PASSWORD` unset, see
"Passwords are fixed, not scraped from logs" above) and has no login
rate-limiting beyond the per-endpoint limits already in
`docker-compose.yml` — acceptable for a controlled demo audience with
throwaway credentials, but don't point real user data or a public sign-up
flow at this until a domain + reverse-proxy TLS pass happens and password
storage is revisited.

The old `.github/workflows/deployment-demo.yml` /
`deployment-test.yml` are disabled (`workflow_dispatch` only) on `dev` —
they targeted UNDP's own AWS EC2/ECR via secrets this fork doesn't have.
Left untouched on `main` so future `upstream/main` merges stay clean.

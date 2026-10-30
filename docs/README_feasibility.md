# Feasibility Demo — Operating Notes

Operational notes for running the Mongolia NCR feasibility demo built on
this fork: environment setup, seeding, credentials and deployment. The
root `README.md` lists the rest of the documentation.

Before touching anything project- or credit-related: the live project
system is `documentManagement` (INF → PDD → Validation → Authorisation →
Monitoring → Verification → credit issuance), not the legacy
`programme.controller.ts` system (see `docs/HANDOVER.md`, Known
limitations).

## Running the stack

Requires a root `.env` file (gitignored, not committed):

```
DB_PASSWORD=<postgres password>                 # required
USER_JWT_SECRET=<random hex>                    # required
REFRESH_TOKEN_JWT_SECRET=<random hex>           # required
ADMIN_JWT_SECRET=<random hex>                   # required
MAPBOX_ACCESS_TOKEN=<mapbox.com public token, starts with pk.>
```

- **`DB_PASSWORD`** — `docker-compose.yml` refuses to start without it
  (`${DB_PASSWORD:?...}`); it sets the Postgres password and is passed to
  every backend service.
- **JWT secrets** — `configuration.ts` throws at startup if any of the
  three is unset (it used to fall back to hardcoded literals, which let
  anyone forge auth tokens). All four backend containers (`national`,
  `stats`, `replicator`, `fake-external`) load the same config module, so
  none of them boots without these. Generate each with
  `python3 -c "import secrets; print(secrets.token_hex(32))"`.
- **`MAPBOX_ACCESS_TOKEN`** — renders the Project Location map picker on
  the INF form. Without it the stack still runs, but the map picker
  renders as a blank box instead of an error.

`BACKEND_HOST` (also in `.env`, optional) defaults to
`http://localhost:3000` if unset. It's baked into every uploaded file's
URL at upload time (org logos, etc. — see `LocalFileHandlerService`), so
only override it with this machine's current LAN IP
(`http://192.168.1.x:3000`) if a second device needs to load those files
during a demo. Don't leave an override set long-term — it goes stale the
moment this machine's IP changes (network switch, DHCP renewal,
sleep/wake), and every file uploaded while it's stale breaks silently
(broken image icon, no error) until it's corrected and re-uploaded.

**First boot against an empty database** has to build the schema. TypeORM
schema sync is off by default (`DB_SYNCHRONIZE`, read by `national` only),
so start the first time with it on:

```bash
DB_SYNCHRONIZE=true docker compose up -d --build
```

Without it the backend fails with `relation "counter" does not exist`.
Later starts against an existing database volume use plain
`docker compose up -d --build`.

All 6 services (`db`, `national`, `stats`, `replicator`, `fake-external`,
`web`) should come up healthy. Postgres is bound to `127.0.0.1:5432` and
`fake-external` to `127.0.0.1:3200`, so neither is reachable from other
machines. Web UI: http://localhost:3030. National API:
http://localhost:3000/national. Stats API: http://localhost:3100/stats.

Docker (Docker Desktop, OrbStack or Docker Engine) must be running.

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
- **Backend URLs**: `web/src/App.tsx` falls back to
  `http://localhost:3000` and `http://localhost:3100` when
  `VITE_APP_BACKEND`/`VITE_APP_STAT_URL` are unset (`web/.env-cmdrc` sets
  dev values) — both match the ports `docker-compose.yml` already
  publishes to the host for `national` and `stats`. `national`, `stats`, and `db` stay in Docker; only `web`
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
docker compose down -v && DB_SYNCHRONIZE=true docker compose up -d
```

`down -v` deletes the database volume, so this is a first boot again:
`DB_SYNCHRONIZE=true` is needed, and `DB_PASSWORD` must still be set in
`.env`. This wipes all seeded data (orgs, projects, credits) and re-runs
the national-api setup handler, which recreates the root user with a new
random temporary password (the seed scripts then fix it, see below).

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
`DEMO_PASSWORD='...' ./scripts/seed-all.sh`.

`Demo1234!` is published in this repository. What to change before any
real use is listed in `docs/HANDOVER.md`, "Demo credentials and data".

## Seeding demo data

To run all three seed scripts in the required order:

```bash
./scripts/seed-all.sh
```

That runs `seed-demo-data.sh`, then `seed-demo-data-jcm.sh`, then
`seed-phase-a-jcm.sh` (each described below). Run it against a freshly
reset stack: organisation registration rejects duplicate tax IDs and admin
emails, so a second run against a populated database fails at the first
registration. `scripts/deploy-and-seed.sh` does the reset, first boot and
seeding in one step.

### Base data: `seed-demo-data.sh`

Seeds 1 Project Developer org (Khangai Energy Partners LLC), 1
Third-Party Verifier org (Steppe Verification Services), two Ministry
orgs (MECC, then Ministry of Economy and Development — MECC must be
registered first, see the script), the §8.5.2 withholding percentages,
root's `AUTHORITY_PRIMARY` designation, and a Ministry
(`AUTHORITY_SECONDARY`) user for the Tier 3 dual-signature demo. **No
projects are seeded here**; every project comes from the JCM seed below,
and the domestic and cross-border transfers are replayed there against
MN006.

**Known flake**: see the replicator startup-ordering flake noted under
"Running the stack" above — it's the most common cause of a seed script
failing partway through with `"documentNotInICApprovedState"` or
`"not in a suitable stage to proceed"`.

### Real JCM project data: `seed-demo-data-jcm.sh`

```bash
./scripts/seed-demo-data-jcm.sh
```

**Run this after `seed-demo-data.sh`, against the same stack** — it's
additive, not a replacement. Seeds 5 real, publicly-published JCM
Mongolia projects (sourced from https://www.jcm.go.jp/jc/mn-projects/,
cached locally under `context/jcm-mongolia-projects/`) through the same
real `documentManagement` chain, each carried through its **full real,
multi-cycle issuance history** (not just one monitoring period —
post-authorisation projects can take repeat MONITORING→VERIFICATION
cycles, one per real JCM monitoring period on record) to
real-world-matching cumulative credit totals: MN005 (1 tCO2e, 1 cycle),
MN002 (637 tCO2e, 3 cycles), MN003 (104,069
tCO2e, 3 cycles), MN004 (106,622 tCO2e, 3 cycles), MN006 (121,177 tCO2e,
2 cycles). MN001 is not seeded (removed at the JCM secretariat's
request). Each document's id is captured dynamically from its own `add`
response rather than hardcoded. MN007 (the newest JCM Mongolia project) is
deliberately **not** seeded here — it's the real-data worked example in
`STAKEHOLDER_DEMO_GUIDE.md` instead.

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

### Phase A pre-seed: `seed-phase-a-jcm.sh`

```bash
./scripts/seed-phase-a-jcm.sh
```

Seeds the two orgs `STAKEHOLDER_DEMO_GUIDE.md`'s Phase A/B walk
through live — Taishir Green Energy State-Owned JSC (MN007's real PD)
and Japan Quality Assurance Organization (MN007's real IC/TPE), both
already DNA-approved, plus their first Admin logins (A. Duger and
S. Hashizume respectively, sharing the fixed `DEMO_PASSWORD`). Use this
before the **~20 min** demo variant so you can skip the ~5-7 min live
`/registerCompany` click-through and jump straight into Phase B with an
Active PD org ready to submit the INF against and the IC already
selectable from its dropdown — still do Phase A step 6 (Users → Add
User) live on the PD org, since that's the short UI moment worth
keeping.

## Current credentials

Every seeded user's password is fixed to `DEMO_PASSWORD` (default
`Demo1234!`, override at seed time — see "Passwords are fixed, not
scraped from logs" above). This is stable across reseeds, so the table
below stays accurate even after a `docker compose down -v`, as long as
`DEMO_PASSWORD` wasn't overridden to something else at seed time.

| Account | Email | Designation |
| --- | --- | --- |
| Root (DNA/NAMEM) | `root@localhost.test` | `AUTHORITY_PRIMARY` |
| Khangai Energy Partners LLC (PD) | `n.oyunaa@khangaienergy.mn` | — |
| Steppe Verification Services (Third-Party Verifier) | `tuya@steppeverify.mn` | — |
| Ministry of Environment and Climate Change (Ministry) | `s.bold@mecc.gov.mn` | — |
| Ministry of Environment and Climate Change (Ministry) | `d.narantsetseg@mecc.gov.mn` | `AUTHORITY_SECONDARY` |
| Ministry of Economy and Development (Ministry) | `b.tsogtbaatar@moed.gov.mn` | — |

These are illustrative personas, not real officials. **Rotate before any
real use** — see `docs/HANDOVER.md`, "Demo credentials and data".

### Real JCM project orgs (from `seed-demo-data-jcm.sh`)

Each project now carries its real, publicly-filed multi-cycle issuance
history (not just a single monitoring period) — see the script's closing
summary log for per-project cycle counts and totals.

| Account | Email | Project(s) |
| --- | --- | --- |
| National Power Transmission Grid State-Owned Stock Company (PD) | `b.ganbold@nptg.mn` | MN005 |
| Lloyd's Register Quality Assurance Limited (IC) | `m.chiba@lrqa.com` | MN005, MN004 |
| ANU-SERVICE CO.,LTD. (PD) | `d.batbold@anu-service.mn` | MN002 |
| National Renewable Energy Center (IC) | `g.bold@nrec.mn` | MN002 |
| Bridge LLC (PD) | `t.erdene@bridge.mn` | MN003 |
| Japan Management Association (IC) | `k.tanaka@jma.or.jp` | MN003, MN006 |
| Solar Power International LLC (PD) | `n.bayarmaa@solarpower.mn` | MN004 |
| Tenuun Gerel Construction LLC (PD) | `o.munkhbat@tenuungerel.mn` | MN006 |

### Phase A pre-seeded orgs (from `seed-phase-a-jcm.sh`)

| Account | Email | Project(s) |
| --- | --- | --- |
| Taishir Green Energy State-Owned JSC (PD) | `a.duger@taishirenergy.mn` | MN007 |
| Japan Quality Assurance Organization (IC) | `s.hashizume@jqa.jp` | MN007 |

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

## Click-through demos

For click-through demo steps (dual sign-off, the Corresponding
Adjustment register, the NDC ring-fence block), see **`DEMO_GUIDE.md`**
— this file stays focused on environment/operational notes.

## Deploying to a server

The same `docker-compose.yml` as local dev, with the frontend build args
and `BACKEND_HOST` pointed at the server's public address instead of
`localhost` — all parameterised via `.env`. Start from the `.env` in
"Running the stack" above and add:

```
BACKEND_HOST=http://<server-address>:3000
VITE_APP_BACKEND=http://<server-address>:3000
VITE_APP_STAT_URL=http://<server-address>:3100
```

Set `BACKEND_HOST`/`VITE_APP_BACKEND` correctly *before* the first file
upload or frontend build — both get baked in (uploaded-file URLs and the
Vite build respectively) and are painful to change retroactively (see
"Running the stack" above for why).

1. Server: a Linux host with Docker and Docker Compose; 8 GB RAM / 4 vCPU
   was sufficient for the demo.
2. Firewall: allow inbound `22` (SSH), `3030` (web), `3000` (national API
   — the browser calls it directly, there is no reverse proxy), `3100`
   (stats API). Postgres (`5432`) and `fake-external` (`3200`) are bound
   to `127.0.0.1` in `docker-compose.yml` and are not exposed.
3. Clone the repository, check out the branch to deploy, create `.env` as
   above.
4. First deploy (empty database): `DB_SYNCHRONIZE=true
   ./scripts/deploy.sh`, or `./scripts/deploy-and-seed.sh` to also seed.
   Then check for the replicator startup-ordering flake (see "Running the
   stack" above) before trusting the Dashboard.

### Redeploy

- Code-only update, keeps data: `./scripts/deploy.sh` — pulls
  `${BRANCH:-main}` (e.g. `BRANCH=dev ./scripts/deploy.sh`) and rebuilds
  all containers together, per the "Rebuilding a single container" note
  above.
- Fresh reseed, **wipes all data**: `./scripts/deploy-and-seed.sh` — pulls,
  runs `docker compose down -v`, boots with `DB_SYNCHRONIZE=true`, restarts
  the replicator and runs `scripts/seed-all.sh`.

### Offline install (server without internet access)

`scripts/make-deploy-bundle.sh` builds one compressed file to copy onto a
server that can't reach Docker Hub or the npm registry. Run it on a
machine that can, from the repository root, with `.env` already in place:

```bash
./scripts/make-deploy-bundle.sh --host <server-address>
```

- **Output:** `dist-deploy/ncr-<mode>-<date>.tar.gz` (`--out` to change
  the directory). It contains the compose file, `.env` (copied from this
  machine, so it carries the same secrets), the files compose bind-mounts,
  `up.sh` and `DEPLOY.txt` with the server-side steps.
- **`.env` check:** the script stops if `DB_PASSWORD` or any of the three
  JWT secrets is missing or empty, so the problem shows up here rather
  than on the server.
- **`--mode offline`** (default): builds the images here and saves them
  into the bundle. The server needs only Docker. Several hundred MB (an
  arm64 build was 587 MB).
  **`--mode source`**: ships the build context only (about 20 MB); the
  server builds the images itself and needs internet access to do it.
- **`--platform`** (offline mode): saved images only run on the CPU
  architecture they were built for. The default is `linux/amd64`; pass
  `--platform linux/arm64` for an ARM server. Check the server with
  `uname -m` (`x86_64` → amd64, `aarch64` → arm64).
- **`--host`**: the address browsers will use. The web UI has the backend
  URL baked in at build time, so without it the UI calls
  `localhost:3000`, which only works in a browser on the server itself.
  Editing `.env` on the server can't fix this afterwards.

On the server, extract the file and run `./up.sh` (see `DEPLOY.txt`). On
the first start it sees there is no database volume yet, starts once with
`DB_SYNCHRONIZE=true` to build the schema, waits for the backend, then
restarts with it off. Later runs of `./up.sh` just start the stack.

**No TLS** — this serves plain HTTP. See `docs/HANDOVER.md`, Known
limitations, before pointing real users at it.
